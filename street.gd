extends Node3D
const SNOW="dae5ee"
const IRON="243041"
const STONE="af9d89"
const WOOD="614334"
const BRICK=["854f41","70463e","916052","67504a","826958"]
const GLASS=["eabe83","ffce8c","ba8053","394151","263345"]
const BULBS=["ffc379","ff654c","fff0ac"]
const SHOPS=["БАНК ЭШФОРДА","КВАРТИРЫ","АВТОСЕРВИС","РИАЛЬТО","КАФЕ","АПТЕКА","БЛЮЗ","АТЕЛЬЕ","ПЕКАРНЯ","РЕСТОРАН"]
const FRONT=10.5
const PARK_X=4.02
const DESIGN=preload("res://architecture121.gd")
var fittings=preload("res://fittings123.gd").new()
var micro=load("res://pores123.res") if ResourceLoader.exists("res://pores123.res") else null
var streets=preload("res://streets122.gd").new()
var district=preload("res://districts.gd").new()
var batches={}
# Keep a single tile over the avenue instead of cutting each crossing in four.
# Thin static groups use a wider cell. Dense details retain fine bounds.
func tile(p:Vector3,width:float)->Vector2i:
	return Vector2i(floori(p.x/width+.5),floori(p.z/width+.5))

var collision_shapes:Dictionary[Vector3,BoxShape3D]={}
const SURFACES={1:preload("res://surface_brick.gdshader"),2:preload("res://surface_road.gdshader"),3:preload("res://surface_snow.gdshader"),5:preload("res://surface_wood.gdshader"),6:preload("res://surface_metal.gdshader"),7:preload("res://surface_stone.gdshader")}
var physical_materials:Array[ShaderMaterial]=[]
var materials={}
var rng=RandomNumberGenerator.new()
var trees=[]
var sedan
var fixtures=[]
var stacks=[]
var storefronts=[]
var doors=[]
var parking=[]
var windows=[]
var breakables=[]
var capturing=null
var central=true
var venues=[]
var phones=[]
var pumps=[Vector3(5.66,0,69.),Vector3(-5.66,0,-74.)]
var storefront=""
var garage=preload("res://glazing92.gd").new()
var grain=preload("res://grit.png")
var detail=false
var detail_groups=[]
var street_groups=[]
var lights=[]
var tree_groups=[]
var beads=ShaderMaterial.new()
var contact=ShaderMaterial.new()
var contact_planes:Dictionary[Vector2,PlaneMesh]={}
var batch_meshes:Dictionary[String,PrimitiveMesh]={}
var shadow_meshes:Dictionary[Mesh,ArrayMesh]={}

func surface(color):
	if materials.has(color):return materials[color]
	var kind=0
	if color in BRICK:kind=1
	elif color=="66788c":kind=2
	elif color==SNOW:kind=3
	elif color in GLASS.slice(0,3):kind=4
	elif color==WOOD:kind=5
	elif color==IRON:kind=6
	elif color in [STONE,"858896","6b5150"]:kind=7
	var mat
	if color=="shelves":
		mat=ShaderMaterial.new()
		mat.shader=preload("res://display92.gdshader")
		mat.set_shader_parameter("shelves",preload("res://shop92.jpg"))
	elif color=="halo":
		mat=ShaderMaterial.new()
		mat.shader=preload("res://corona.gdshader")
	elif color=="window_pane":
		mat=ShaderMaterial.new()
		mat.shader=preload("res://glazing.gdshader")
		mat.set_shader_parameter("city",preload("res://avenue.png"))
		mat.set_shader_parameter("grain",grain)
	elif kind==4:
		mat=ShaderMaterial.new()
		mat.shader=preload("res://apartment.gdshader")
		mat.set_shader_parameter("rooms",preload("res://interiors.png"))
	elif kind:
		mat=ShaderMaterial.new()
		mat.shader=SURFACES[kind]
		physical_materials.append(mat)
		if micro:mat.set_shader_parameter("pores",micro)
		mat.set_shader_parameter("flecks",preload("res://road_grain.png"))
		mat.set_shader_parameter("tint",Color(color))
		mat.set_shader_parameter("grain",grain)
		mat.set_shader_parameter("spill",preload("res://dusk.png"))
		mat.set_shader_parameter("district_light",preload("res://spill94.png"))
		mat.set_shader_parameter("relief",preload("res://brick.png") if kind==1 else (preload("res://aggregate.png") if kind in [2,3] else grain))
	else:
		mat=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.vertex_color_is_srgb=true
		if color in BULBS:
			mat.emission_enabled=true
			mat.emission=Color(color)
			mat.emission_energy_multiplier=1.28
		if color in GLASS or color=="c0c7ca":
			mat.metallic=.32
			mat.roughness=.22
	materials[color]=mat
	return mat

func solid_box(p,s,layer=1):
	var body=StaticBody3D.new()
	body.collision_layer=layer
	var col=CollisionShape3D.new()
	if not collision_shapes.has(s):
		var box=BoxShape3D.new()
		box.size=s
		collision_shapes[s]=box
	col.shape=collision_shapes[s]
	body.add_child(col)
	add_child(body)
	body.position=p
	return body

func block(p,s,color,solid=false,shape="box",rot=Basis.IDENTITY):
	# Keep all sash quads in one batch. Black marks an unlit room.
	var dark_pane=shape=="pane" and GLASS.find(color)>=3
	if dark_pane:color=GLASS[0]
	var material=surface(color)
	var plain=material is StandardMaterial3D
	var family=color
	if plain:
		if color in GLASS or color=="c0c7ca":family="unlit_glass"
		elif not color in BULBS:family="paint"
	elif color in BRICK:family="masonry"
	elif color in GLASS:family="lit_glass"
	var bead=shape=="oval" and color in BULBS and s.x<.19
	if bead:
		material=beads
		family="beads"
		shape="pane"
	if shape=="round" and s.x<.095:shape="wire"
	var large=s.length()>80
	var width:=52. if detail or family in ["paint","masonry",WOOD,IRON,"lit_glass"] else 76.
	# Sparse luminous quads share a wider cluster. Wires and tree crowns
	# stay in the smaller cells because their triangle cost dominates.
	if family in ["beads","halo","unlit_glass"] or color in BULBS:width=96.
	var sector:=Vector2i.ZERO if large else tile(p,width)
	var key=family+shape+str(sector)+str(detail)+str(large)
	if not batches.has(key):
		# Geometry and material are immutable after construction. Keep separate
		# instance buffers and bounds for culling and destructible objects.
		var mesh_key=family+shape
		var mesh=batch_meshes.get(mesh_key)
		if mesh==null:
			mesh=primitive(shape,material,color)
			batch_meshes[mesh_key]=mesh
		batches[key]=[mesh,[],0 if large else (40 if detail else 112),family in ["masonry",STONE,WOOD,"6b5150"]]
	var tint=Color(color) if plain or color in BRICK or color in GLASS else Color.WHITE
	batches[key][1].append([Transform3D(rot.scaled_local(s),p),Color.BLACK if dark_pane else tint])
	if color=="window_pane":
		var glass=preload("res://shopglass.gd").new()
		glass.prepare(s,storefront)
		glass.transform=Transform3D(rot,p)
		glass.index=batches[key][1].size()-1
		batches[key][1].back().append(glass)
		windows.append(glass)
		add_child(glass)
	if capturing!=null:
		batches[key][1].back().append(capturing)
	elif solid:solid_box(p,s)

func primitive(shape,material,color):
	var mesh
	match shape:
		"box":mesh=BoxMesh.new()
		"pane":mesh=QuadMesh.new()
		"oval":
			mesh=SphereMesh.new()
			mesh.radial_segments=6 if color in BULBS else 10
			mesh.rings=2 if color in BULBS else 4
		_:
			mesh=CylinderMesh.new()
			mesh.rings=0
			mesh.height=1
			mesh.top_radius=.16 if shape=="cap" else .5
			mesh.radial_segments=5 if shape=="wire" else 10
			if shape=="wire":
				mesh.cap_top=false
				mesh.cap_bottom=false
	mesh.material=material
	return mesh

func rod(a,b,r,c):
	var y=(b-a).normalized()
	var x=y.cross(Vector3.FORWARD if abs(y.z)<.95 else Vector3.RIGHT).normalized()
	block((a+b)*.5,Vector3(r,a.distance_to(b),r),c,false,"round",Basis(x,y,x.cross(y)))

# Cluster LOD: keep the original decagon and switch the index buffer
# only when the projected error fits the current viewport LOD budget.
func distant_round(src:CylinderMesh)->Mesh:
	var a:=src.get_mesh_arrays()
	if src.radial_segments!=10 or src.rings!=0 or a[Mesh.ARRAY_VERTEX].size()!=46:return src
	var indices:=PackedInt32Array()
	for i in range(0,10,2):
		indices.append_array(PackedInt32Array([i,i+2,i+11,i+2,i+13,i+11,22,i+25,i+23,34,i+35,i+37]))
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{.0955:indices})
	result.surface_set_material(0,src.material)
	return result

# Opaque architecture casts the exact same silhouette with only unique
# position vertices. No normals, UVs, colors or material reads in depth pass.
func box_shadow(source:BoxMesh):
	if shadow_meshes.has(source):return
	var arrays:=source.get_mesh_arrays()
	var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var old:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var unique:=PackedVector3Array()
	var index:=PackedInt32Array()
	var remap:Dictionary[Vector3,int]={}
	for i in old:
		var point:=points[i]
		if not remap.has(point):
			remap[point]=unique.size()
			unique.append(point)
		index.append(remap[point])
	var depth_arrays=[]
	depth_arrays.resize(Mesh.ARRAY_MAX)
	depth_arrays[Mesh.ARRAY_VERTEX]=unique
	depth_arrays[Mesh.ARRAY_INDEX]=index
	var depth:=ArrayMesh.new()
	depth.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,depth_arrays)
	shadow_meshes[source]=depth
	RenderingServer.mesh_set_shadow_mesh(source.get_rid(),depth.get_rid())

func flush():
	var simplified:Dictionary[Mesh,Mesh]={}
	for group in batches.values():
		var inst=MultiMeshInstance3D.new()
		var m=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.use_colors=true
		m.mesh=group[0]
		m.instance_count=group[1].size()
		# Upload large instance arrays in one call. Keep indices stable for doors and damage.
		var bulk=m.instance_count>=32 and DisplayServer.get_name()!="headless"
		var packed=PackedFloat32Array()
		if bulk:packed.resize(16*m.instance_count)
		for i in m.instance_count:
			var t:Transform3D=group[1][i][0]
			var c:Color=group[1][i][1]
			if bulk:
				var j=i*16
				for axis in 3:
					packed[j]=t.basis.x[axis]
					packed[j+1]=t.basis.y[axis]
					packed[j+2]=t.basis.z[axis]
					packed[j+3]=t.origin[axis]
					j+=4
				packed[j]=c.r
				packed[j+1]=c.g
				packed[j+2]=c.b
				packed[j+3]=c.a
			else:
				m.set_instance_transform(i,t)
				m.set_instance_color(i,c)
			if group[1][i].size()==3:
				var owner=group[1][i][2]
				if owner.has_method("burst") or owner.has_method("swing"):owner.pieces.append([m,i,group[1][i][0],group[1][i][1]])
				else:owner.batch=m
		if bulk:m.buffer=packed
		inst.multimesh=m
		# Large batches include the ground plane and roads. Keep them out
		# of the mirror, along with fine props, foliage and transparent halos.
		if group[2]==112 and m.mesh is PrimitiveMesh and m.mesh.material!=materials.get("halo") and m.mesh.material!=materials.get("66788c"):
			inst.layers|=preload("res://planar123.gd").LAYER
		inst.visibility_range_end=group[2]
		if group[2]:
			inst.visibility_range_end_margin=4
		if group[2]==40:detail_groups.append(inst)
		if group[2]==112 and m.mesh is PrimitiveMesh and not group[3]:
			street_groups.append(inst)
			inst.visibility_range_end=74
		if m.mesh is ArrayMesh:tree_groups.append(inst)
		if group[2]==40 or (m.mesh is PrimitiveMesh and (not group[3] or not m.mesh is BoxMesh)):
			inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m.mesh is BoxMesh and inst.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			box_shadow(m.mesh)
		if m.mesh is CylinderMesh and m.mesh.radial_segments==10:
			var source:Mesh=m.mesh
			if not simplified.has(source):simplified[source]=distant_round(source)
			m.mesh=simplified[source]
		add_child(inst)
	batches.clear()
	batch_meshes.clear()
	collision_shapes.clear()

func fir(p,h,type=0):
	var key="tree%d"%type+str(tile(p,52.))
	if not batches.has(key):batches[key]=[trees[type],[],105]
	var basis=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*h)
	batches[key][1].append([Transform3D(basis,p),Color.WHITE])
	if h>2:
		if absf(p.x)<48. and absf(p.z)<48.:solid_box(p+Vector3.UP*h*.58,Vector3(h*.36,h*.64,h*.36),16)
		solid_box(p+Vector3.UP*h*.15,Vector3(.48,h*.3,.48))
		contact_patch(p+Vector3.UP*.017,1.35,1.35)

func christmas():
	var p=Vector3(0,0,-13)
	fir(p,9)
	for i in 168:
		var t=i/168.
		var a=t*TAU*7
		var r=2.18*(1.-t)+.19
		var pos=p+Vector3(cos(a)*r,1.42+6.93*t+.13*sin(5*a),sin(a)*r)
		block(pos,Vector3.ONE*(.16 if i%4==0 else .084),BULBS[i%3],false,"oval")
	# Ten alternating points form a lit star. Both axes carry a matching outline.
	for axis in [Vector3.RIGHT,Vector3.BACK]:
		var tip=p+Vector3.UP*9.34
		var prev=tip+Vector3.UP*.58
		for i in range(1,11):
			var a=TAU*i/10.
			var r=.245 if i%2 else .58
			var point=tip+(axis*sin(a)+Vector3.UP*cos(a))*r
			rod(prev,point,.068,"fff0ac")
			prev=point
	detail=true
	for i in 34:
		var t=i/34.
		var r=2.27-1.83*t
		var a=TAU*4.6*t+.7
		var center=p+Vector3(cos(a)*r,1.84+t*5.94,sin(a)*r)
		block(center,Vector3.ONE*.21,"a12729" if i%2 else "cd9e54",false,"oval")
		block(center+Vector3.UP*.11,Vector3(.06,.046,.06),"e1b870")
	detail=false
	for i in 8:
		gift(p+Vector3(.94,0,0).rotated(Vector3.UP,i*TAU/8),.4+i%3*.15,i)

func gift(p,w,i):
	var center=p+Vector3.UP*w*.42
	block(center,Vector3(w,w*.84,w),["952e32","225249","a67b42"][i%3])
	for size in [Vector3(w+.01,w*.86,.06),Vector3(.06,w*.87,w+.01)]:
		block(center,size,"e5c27b")

func _ready():
	rng.seed=1951
	beads.shader=preload("res://bulb.gdshader")
	contact.shader=preload("res://contact.gdshader")
	for i in 3:trees.append(preload("res://grove.gd").new().build(i))
	var asset=preload("res://sedan.glb").instantiate()
	garage.prepare(asset.find_children("*","MeshInstance3D",true,false)[0].mesh)
	sedan=garage.opaque
	asset.free()
	block(Vector3(0,-.51,0),Vector3(300,1,300),SNOW,true)
	var roads=preload("res://chassis.gd")
	for i in 5:
		var axis=roads.SPINES[i]
		block(Vector3(axis,0,0),Vector3(roads.WIDTH_X[i],.016,300),"66788c")
		block(Vector3(0,.001,axis),Vector3(300,.018,roads.WIDTH_Z[i]),"66788c")
	for side in [-1,1]:
		block(Vector3(149*side,1,0),Vector3(2,3,300),"6b5150",true)
		block(Vector3(0,1,149*side),Vector3(300,3,2),"6b5150",true)
		for j in 10:
			var z=j*9-40
			if abs(z)<8:continue
			front(side,z,j)
			if j%2==0:fir(Vector3(side*5.26,0,z-.28),rng.randf_range(3.9,5.4),2 if j%4 else 0)
			lamp(Vector3(side*5.42,0,z+3))
			prop(Vector3(side*5.39,0,z-2.1),(j+side+1)%8)
	for z in [-38,-20,-2,16,34]:
		for i in 61:
			var x=(i-30)*.28
			var pos=Vector3(x,5+x*x*.025,z)
			block(pos,Vector3.ONE*.083,BULBS[i%3],false,"oval")
			if i:rod(pos,Vector3(x-.28,5+(x-.28)*(x-.28)*.025,z),.017,IRON)
	christmas()
	cross_street()
	utilities()
	newsstand(Vector3(-5.46,0,19.5),-1)
	newsstand(Vector3(5.46,0,-17.1),1)
	central=false
	district.build(self)
	central=true
	for pump in pumps:
		filling_station(pump)
		for j in 3:
			var at=pump+Vector3(signf(pump.x)*(1.6+j*.92),.39,4.4)
			capturing=breakable(at,Vector3(.74,.78,.72),"crate")
			block(at,Vector3(.74,.78,.72),WOOD)
			for h in [-.29,.29]:block(at+Vector3.UP*h,Vector3(.78,.075,.76),"af8053")
			capturing=null
		var rail_at=pump+Vector3(signf(pump.x)*4.1,.43,4.8)
		capturing=breakable(rail_at,Vector3(.16,.86,1.8),"fence")
		for z in [-.75,0.,.75]:block(rail_at+Vector3(0,0,z),Vector3(.12,.86,.12),IRON)
		for y in [-.21,.28]:block(rail_at+Vector3.UP*y,Vector3(.11,.08,1.8),IRON)
		capturing=null
	civic_square()
	row_houses()
	for side in [-1,1]:
		for section in [-1,1]:
			for along_x in [true,false]:
				add_child(preload("res://banks.gd").make(side,section,along_x,surface(SNOW)))
	for sign_x in [-1,1]:
		for sign_z in [-1,1]:
			solid_box(Vector3(5.08*sign_x,.038,24.*sign_z),Vector3(.21,.14,37.),32)
			solid_box(Vector3(24.*sign_x,.041,5.12*sign_z),Vector3(37.,.16,.28),32)
	for i in range(-14,15):
		var z=i*3
		if abs(z)<6:continue
		for side in [-1,1]:
			block(Vector3(side*5.08,.038,z),Vector3(.21,.14,2.98),"858896")
			if i%6==0:
				var pos=Vector3(side*2.99,.013,z)
				block(pos,Vector3(.78,.009,.78),IRON,false,"round")
				for k in 6:block(pos+Vector3(.085*k-.21,.006,0),Vector3(.035,.007,.43),"858896")
	for z in [-35,-26,14,27,39]:
		car(Vector3(PARK_X,0,17.4 if z==14 else z),false)
		car(Vector3(-PARK_X,0,z-3),true)
	streets.avenue(self)
	streets.terminal()
	streets.finish()
	fittings.build(self)
	flush()

func polished(shader):
	var m=ShaderMaterial.new()
	m.shader=shader
	m.set_shader_parameter("avenue",preload("res://avenue.png"))
	m.set_shader_parameter("salt",grain)
	return m

func car(p,reverse):
	var shadow=shade(p+Vector3.UP*.021,2.94,6.18)
	var instance=MeshInstance3D.new()
	instance.mesh=sedan
	instance.lod_bias=.59
	instance.position=p
	if reverse:
		instance.rotation.y=PI
	var paint=polished(preload("res://coach.gdshader"))
	paint.set_shader_parameter("paint",Color(["193841","59232b","354450","705839"][posmod(roundi(p.z),4)]))
	paint.set_shader_parameter("lamps",0.)
	instance.material_override=paint
	instance.visibility_range_end=69
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	var hull=solid_box(p+Vector3.UP*.61,Vector3(1.86,.94,4.72))
	var state=garage.register(instance,hull,paint)
	var caster=MeshInstance3D.new()
	caster.mesh=BoxMesh.new()
	caster.mesh.size=Vector3(1.77,1.02,4.43)
	caster.position=p+Vector3.UP*.77
	caster.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	caster.visibility_range_end=35
	add_child(caster)
	shadow.reparent(instance,true)
	caster.reparent(instance,true)
	parking.append({"state":state,"hull":hull,"owned":false,"damage":0.,"dents":[0.,0.,0.,0.],"broken":[false,false],"plate":510+parking.size()})

func reveal(p,normal,w,h,variant):
	var along=normal.cross(Vector3.UP)
	var up=Vector3.UP
	var rotation=Basis(up,atan2(normal.x,normal.z))
	block(p+normal*.092,Vector3(w,h,1.),GLASS[variant],false,"pane",rotation)
	detail=true
	var wide=normal.x==0
	var sill=Vector3(w+.24,.129,.312) if wide else Vector3(.312,.129,w+.24)
	block(p+normal*.138-up*(h*.5),sill,STONE)
	block(p+normal*.154-up*(h*.5-.084),sill*Vector3(1,.51,1),SNOW)
	block(p+normal*.12+up*(h*.5),sill,STONE)
	for j in [-1,1]:
		block(p+normal*.08+along*w*.506*j,Vector3(.138,h,.138),WOOD)
	detail=false

func occlude(center,size):
	var occ=OccluderInstance3D.new()
	occ.occluder=BoxOccluder3D.new()
	occ.occluder.size=size-Vector3.ONE*.2
	occ.position=center
	add_child(occ)

func label(p,side,title,size):
	var sign=Label3D.new()
	sign.text=title
	sign.position=p
	sign.rotation.y=-side*PI/2
	sign.font_size=68
	sign.pixel_size=size/68.
	sign.modulate=Color("ffdaa0")
	sign.outline_size=5
	sign.visibility_range_end=48
	add_child(sign)
	return sign

func front(side,z,j):
	var index=(j+(3 if side<0 else 0))%10
	storefront="центр %d %d"%[side,j]
	if index in [1,2,4,6,7,9] and not (side==1 and j==6):venues.append({"kind":{1:"flat",2:"garage",9:"restaurant",4:"cafe",6:"bar",7:"clothes"}[index],"at":Vector3(side*(FRONT-.35),0,z)})
	var cinema=index==3
	var bank=index==0
	var h=DESIGN.height(side,j)
	var wall=STONE if bank else BRICK[(index+2*side+5)%5]
	var trim=[STONE,"c4af97","948271"][index%3]
	var paint=["1e3c36","63272b","283748","77412b"][index%4]
	var out=Vector3(-side,0,0)
	var base=Vector3(side*FRONT,0,z)
	facade(base,side,h,index,trim,paint)
	roofline(base,out,h,index,trim,paint)
	DESIGN.frontage(self,base,out,h,index,j,paint,trim)
	contact_patch(base+Vector3.UP*.003,2.5,10)
	var up=Vector3.UP
	var along=Vector3.BACK
	occlude(base-out*4.15+up*h*.5,Vector3(5.7,h,8.96))
	# A recessed shop behind a freestanding row of piers.
	block(base-out*4.15+up*2,Vector3(5.7,4,8.96),WOOD,true)
	block(base-out*3.5+up*(h+4)*.5,Vector3(7,h-4,8.96),wall,true)
	stacks.append(base-out*5+up*(h+1.4)+along*3)
	detail=true
	for i in 17:
		var length=.12+.34*absf(sin(i*12.61+z))
		block(base+up*(h-.5*length)+out*.245+along*(i-8)*.49,Vector3(.061,length,.061),"bdd3e1",false,"cap",Basis(Vector3.RIGHT,PI))
	detail=false
	block(base-out*3.5+up*(h+.08),Vector3(7.38,.22,9),SNOW)
	for k in [-1,1]:
		var edge=base+along*k*4.22
		block(edge-out*.54+up*2,Vector3(1.47,4,.5),trim,true)
		block(edge+up*(h+4)*.5,Vector3(.18,h-4,.39),trim)
		block(base-out*5+up*(h+.57)+along*k*3,Vector3(.91,1.31,.78),wall)
		block(base-out*5+up*(h+1.27)+along*k*3,Vector3(1.04,.16,.94),IRON)
		if (z==-13 and k==1) or (z==14 and k==-1) or (z==-40 and k==-1) or (z==41 and k==1):
			var flank=base-out*3.5+along*k*4.5
			for floor_y in [0.26,4,h]:
				block(flank+up*floor_y,Vector3(7,.24,.46),trim)
			for level in range(0,h-1,3):
				for bay in [-2.27,0,2.27]:
					side_window(flank+out*bay+up*(level+2.01),k)
			for bay in [-3.29,-1.14,1.14,3.29]:
				block(flank+out*bay+up*h*.5,Vector3(.32,h,.31),trim)
	# Recessed entrance surround, transom and stone plinths.
	for k in [-1,1]:
		var pier=base+along*k*.95
		block(pier+up*1.51,Vector3(.42,3.02,.198),paint)
		for y in [.21,2.83]:
			block(pier+up*y,Vector3(.57,.32,.32),trim)
		block(base+along*k*4.23+up*.37,Vector3(.81,.74,.548),STONE)
		for layer in [2.91,3.04,4.32]:
			block(base+up*layer+along*k*2.52+out*.25,Vector3(.55,.079,3.11),trim)
	if index in [1,3,6,8]:
		for offset in [3.21,3.882]:
			block(base+out*.368+up*offset,Vector3(.046,.036,7.86),"ffc379")
	rod(base+out*.27+along*4.07,base+out*.27+along*4.07+up*h,.118,IRON)
	for y in [4.1,h-.45,h]:
		block(base+up*y,Vector3(.65,.24,9),trim)
		block(base+up*(y+.15),Vector3(.73,.09,9),SNOW)
	for y in range(5,h,3):
		var bays=DESIGN.bays(side,j)
		for i in bays:
			var center=base+up*(y+.65)+along*((i+.5)/bays-.5)*8.18
			DESIGN.sash(self,center,out,index,i,bays,y,h,trim,paint)
			var w=1.94 if bays==2 else (1.54 if bays==3 else 1.24)
			block(center,Vector3(.19,2.13,w+.22),trim)
			block(center+out*.145,Vector3(w,1.92,1.),GLASS[rng.randi()%5],false,"pane",Basis(up,-side*PI/2))
			detail=true
			for k in [-1,0,1]:
				block(center+out*.17+along*k*w*.47,Vector3(.09,1.94,.057),WOOD)
			for k in [-.89,.23,.89]:
				block(center+out*.175+up*k,Vector3(.08,.069,w),WOOD)
			block(center-up+out*.15,Vector3(.52,.13,w+.38),trim)
			block(center-up*.899+out*.22,Vector3(.42,.083,w+.31),SNOW)
			if index in [0,3,7]:
				# Splayed lintels and a projecting keystone on the street elevation.
				for edge in [-1,1]:
					block(center+up*1.065+along*edge*w*.36+out*.14,Vector3(.24,.17,w*.57),trim,false,"box",Basis(Vector3.RIGHT,edge*.16))
				block(center+up*1.1+out*.17,Vector3(.31,.31,.23),"d4bfa1")
			elif index%2:block(center+up*1.06,Vector3(.41,.19,w+.35),trim)
			detail=false
		if index in [1,5,7,9]:
			var deck=base+up*(y-.52)+out*.77+along*1.99
			block(deck,Vector3(1.48,.093,3.8),IRON)
			rod(deck+out*.69+up-along*1.89,deck+out*.69+up+along*1.89,.05,IRON)
			for i in 16:
				var a=deck+out*.69+along*(i*.25-1.88)
				rod(a,a+up,.037,IRON)
				if y<h-3:block(deck+up*i*.1875+along*(i*.17-1.3),Vector3(.78,.059,.19),IRON)
	solid_box(base+up*3.18+out*.59,Vector3(1.6,1.56,8.85),16)
	var sign_depth=1.58 if cinema else .32
	capturing=breakable(base+up*3.54+out*sign_depth*.5,Vector3(sign_depth+.12,1.,8.08),"awning")
	block(base+up*3.54+out*sign_depth*.5,Vector3(sign_depth,1,8.04),paint)
	capturing.visual_label=label(base+out*(sign_depth+.025)+up*3.55,side,"ДОМ АРТУРА" if side==1 and j==6 else SHOPS[index],.74 if cinema else .49)
	for y in [3.11,3.97]:
		block(base+up*y+out*sign_depth,Vector3(.095,.059,8.1),"cb9e60")
		if cinema:
			for i in 32:block(base+up*y+out*1.65+along*(i*.25-3.875),Vector3.ONE*.083,"fff0ac",false,"oval")
	capturing=null
	if cinema:label(base+out*1.61+up*2.83,side,"СЕГОДНЯ     •     НА ЗАПАД",.188)
	var entry=preload("res://entrance.gd").new()
	entry.setup(base,out)
	add_child(entry)
	doors.append(entry)
	capturing=entry
	block(base+up*1.5-out*.49,Vector3(.16,3,1.73),WOOD,true)
	capturing=null
	for k in [-1,1]:
		capturing=entry
		var door=base-out*.38+along*k*.382
		block(door+up*1.69,Vector3(.09,1.76,.626),GLASS[3])
		block(door+up*1.19+out*.08-along*k*.23,Vector3(.07,.36,.044),"cb9e60")
		capturing=null
		var shop=base+along*k*2.45
		DESIGN.display(self,shop,out,index,k,paint)
		detail=true
		block(shop+up*1.72+out*.019,Vector3(3.01,2.29,1),"window_pane",false,"pane",Basis(up,-side*PI/2))
		detail=false
		storefronts.append(windows.back())
		if k==1:
			var bottle=shop+out*.27+up*.86+along*.74
			capturing=breakable(bottle,Vector3(.148,.36,.148),"bottle")
			block(bottle-up*.045,Vector3(.122,.256,.122),"284939",false,"round")
			block(bottle+up*.112,Vector3(.055,.122,.055),"284939",false,"round")
			block(bottle,Vector3(.125,.081,.125),"e7d5ab",false,"round")
			capturing=null
		block(shop-out*.51+up*.29,Vector3(1.39,.58,3.14),paint,true)
		block(shop-out*1.11+up*1.79,Vector3(3.09,2.46,1.),"shelves",false,"pane",Basis(up,-side*PI/2))
		detail=true
		if not cinema:
			# Separate depth planes for a fabric valance, brass rail and pendants.
			var rail=shop-out*.44+up*2.7
			block(rail,Vector3(.065,.065,2.79),"be945f")
			for end in [-1,1]:
				var drape=rail+along*end*1.18
				for fold in 3:
					block(drape+along*end*(fold-1)*.134-out*(.065*(fold%2))-up*.41,Vector3(.115,.87+.12*fold,.143),paint if fold!=1 else "49312c")
				var stem=rail+along*end*.69
				block(stem-up*.21,Vector3(.032,.42,.032),"be945f")
				block(stem-up*.44,Vector3(.28,.11,.28),"e6c490")
		for edge in [-1,1]:
			var casing=shop+along*edge*1.41
			block(casing+out*.05+up*1.66,Vector3(.13,2.32,.052),"cb9e60")
			block(casing-out*.56+up*1.71,Vector3(1.02,2.27,.048),WOOD)
		block(shop+out*.072+up*.601,Vector3(.35,.069,3.02),trim)
		block(shop+out*.121+up*.649,Vector3(.25,.037,2.98),SNOW)
		detail=false
		block(shop-out*.55+up*2.94,Vector3(1.42,.15,3.21),trim)
		for i in [-1,0,1]:
			var post=shop+along*i*1.511
			block(post+up*1.72,Vector3(.16,2.54,.103),paint)
		block(shop+up*2.37,Vector3(.18,.108,3.12),paint)
		if cinema:
			for m in [-1,1]:
				var poster=shop-out*.19+up*1.52+along*m*.74
				block(poster,Vector3(.06,1.56,1.08),"d5b87e")
				block(poster+out*.05,Vector3(.06,1.49,1.01),"832e21" if m>0 else "1e3848")
				var sun=poster+out*.093+up*.06
				block(sun,Vector3(.03,.61,.61),"e7b577",false,"oval")
				for tower in 7:
					var height=.19+.41*abs(sin(tower*4.12))
					var b=poster+out*.13+along*(tower-3)*.131
					block(b+up*(height*.5-.48),Vector3(.03,height,.138),IRON)
				label(poster+out*.16+up*.53,side,"НА ЗАПАД",.118)
				label(poster+out*.16-up*.6,side,"В ПРОКАТЕ",.105)
		for i in (0 if cinema else 6):
			var display=shop-out*rng.randf_range(.27,.75)+up*.59+along*(i*.436-1.08)
			if index==8:
				block(display+up*.18,Vector3(.39,.36,.41),WOOD)
				for layer in [0,1]:
					block(display+up*(.44+layer*.123),Vector3(.28,.158,.39),"ba783e" if layer else "94542d",false,"oval")
			elif index in [2,9]:gift(display,rng.randf_range(.21,.41),i)
			elif index==6:
				block(display+up*.29,Vector3(.35,.58,.41),WOOD)
				rod(display+up*.84,display+up*.84+out*.036,.397,"181c20")
				rod(display+up*.84+out*.04,display+up*.84+out*.051,.148,"bd6944")
			else:
				block(display+up*.34,Vector3(.2,.68,.19),WOOD,false,"round")
				block(display+up*.79,Vector3(.5,.31,.51),"ffc379",false,"cap")
		if bank:
			block(shop+out*.38+up*1.53,Vector3(.55,3.06,.55),STONE,true,"round")
			for y in [.18,2.88]:block(shop+out*.38+up*y,Vector3(.78,.32,.78),trim)
		elif index%2==0:
			for i in 12:
				var a=shop+along*(i*.263-1.445)+up*2.79+out*.54
				block(a,Vector3(1.36,.1,.264),paint if i%2 else "c3ad90",false,"box",Basis(along,side*.38))
				block(a+out*.61-up*.321,Vector3(.06,.19,.264),paint if i%2 else "c3ad90")
	if index in [1,6,9]:
		for i in 33:
			var height=2.91-.29*abs(sin(i*PI/16.))
			var p=base+up*height+along*(i-16)*.24+out*.22
			block(p,Vector3(.23,.18,.36),"1c4238",false,"oval")
			if i%2==0:block(p+out*.122-up*.06,Vector3.ONE*.083,BULBS[i%3],false,"oval")
	for i in 22:
		var a=i*TAU/22
		block(base-out*.197+up*(2.08+.36*cos(a))+along*.36*sin(a),Vector3.ONE*.155,"99252b" if i%5==0 else "214535",false,"oval")
	detail=true
	for i in 13:
		block(base+up*(h-.211)+out*.148+along*(i*.72-4.32),Vector3(.31,.21,.18),trim)
	detail=false

func breakable(at,dims,type):
	var item=preload("res://destruct98.gd").new()
	item.configure(at,dims,type)
	add_child(item)
	breakables.append(item)
	return item

func lamp(p):
	var bulb=breakable(p+Vector3.UP*3.86,Vector3(.45,.65,.45),"lamp")
	capturing=bulb
	block(p+Vector3.UP*3.86,Vector3(3.21,3.21,1.),"halo",false,"pane")
	capturing=null
	contact_patch(p+Vector3.UP*.004,1.08,1.08)
	var pole=solid_box(p+Vector3.UP*1.81,Vector3(.113,3.62,.113))
	pole.set_meta("bulb",bulb)
	block(p+Vector3.UP*1.81,Vector3(.113,3.62,.113),IRON,false,"round")
	block(p+Vector3.UP*.19,Vector3(.32,.38,.32),IRON,false,"round")
	for y in [.16,.42,3.51,4.19]:
		block(p+Vector3.UP*y,Vector3(.38,.28,.38),IRON,false,"cap")
	capturing=bulb
	block(p+Vector3.UP*3.85,Vector3(.41,.54,.41),"fff0ac",false,"oval")
	capturing=null
	block(p+Vector3.UP*4.29,Vector3(.36,.086,.36),SNOW,false,"oval")
	block(p+Vector3.UP*4.16,Vector3(.63,.29,.63),IRON,false,"cap")
	for i in 4:
		var a=p+Vector3(.207,3.58,0).rotated(Vector3.UP,i*PI/2)
		rod(a,a+Vector3.UP*.54,.032,IRON)
	if abs(p.z)<26 and abs(p.x)<10:
		var light=OmniLight3D.new()
		lights.append(light)
		if bulb:bulb.light=light
		add_child(light)
		light.position=p+Vector3.UP*3.67
		light.light_color=Color("ffb762")
		light.omni_range=7.6
		light.light_energy=2.65
		light.distance_fade_enabled=true
		light.distance_fade_begin=18
		light.distance_fade_length=6

func fixture(p,water):
	var item=preload("res://street_hit.gd").new()
	item.position=p
	item.setup(water)
	add_child(item)
	fixtures.append(item)

func prop(p,i):
	var up=Vector3.UP
	var red="982a22"
	match i:
		0:
			block(p+up*.39,Vector3(.33,.78,.33),red,false,"round")
			fixture(p,true)
			for h in [.12,.66]:block(p+up*h,Vector3(.43 if h<.9 else .12,.075,.43 if h<.9 else .12),red,false,"round")
			for k in [-1,1]:
				rod(p+up*.55+Vector3.RIGHT*k*.29,p+up*.55+Vector3.RIGHT*k*.36,.235,IRON)
			rod(p+up*.55-Vector3.RIGHT*.32,p+up*.55+Vector3.RIGHT*.32,.19,red)
		1:
			capturing=breakable(p+up*.48,Vector3(.62,.96,2.),"bench")
			for k in [-1,1]:
				block(p+Vector3(0,.27,k*.77),Vector3(.52,.48,.079),IRON,true)
			for j in 4:
				block(p+Vector3(j*.12-.18,.49,0),Vector3(.11,.06,1.97),WOOD)
				block(p+Vector3(-sign(p.x)*.24,.55+j*.12,0),Vector3(.073,.111,1.97),WOOD)
		2:
			phones.append(p)
			block(p+up*1.17,Vector3(.94,2.34,.97),"283844",true)
			for k in [-1,1]:
				for j in range(4):
					block(p+Vector3(0,.71+j*.37,k*.49),Vector3(.81,.324,.04),"ba8053")
					block(p+Vector3(k*.475,.71+j*.37,0),Vector3(.04,.324,.82),"ba8053")
			block(p+up*2.38,Vector3(1.06,.15,1.11),SNOW)
			for k in [-1,1]:
				for a in [-.32,0,.32]:
					block(p+Vector3(a,1.26,k*.516),Vector3(.035,1.53,.036),WOOD)
					block(p+Vector3(k*.506,1.26,a),Vector3(.032,1.53,.04),WOOD)
			label(p+up*2.18-Vector3.RIGHT*sign(p.x)*.485,sign(p.x),"ТЕЛЕФОН",.118)
		3:
			block(p+up*.56,Vector3(.56,1.12,.62),"26384b",false)
			fixture(p,false)
			block(p+up*1.11,Vector3(.56,.47,.62),"26384b",false,"oval")
			block(p+up*.98,Vector3(.59,.077,.44),IRON)
		4:
			rod(p,p+up*3.2,.11,IRON)
			rod(p+up*3-Vector3.RIGHT*.12,p+up*3+Vector3.RIGHT*.12,.91,IRON)
			for k in [-1,1]:
				var c=p+up*3+Vector3.RIGHT*k*.13
				rod(c,c+Vector3.RIGHT*k*.015,.79,"fff0ac")
				c+=Vector3.RIGHT*k*.025
				rod(c,c+Vector3(.0,.239,.157),.041,IRON)
				rod(c,c+Vector3(0,-.183,0),.043,IRON)
		5:
			capturing=breakable(p+up*.48,Vector3(.65,.96,.65),"barrel")
			block(p+up*.45,Vector3(.61,.9,.61),"566255",true,"round")
			for y in [.08,.84,.96]:block(p+up*y,Vector3(.65,.07,.65),IRON,false,"round")
		6:
			for k in [-1,0,1]:
				fir(p+Vector3.BACK*k*.52,1.14 if k else 1.53,0)
		7:
			capturing=breakable(p+up*1.44,Vector3(.95,2.88,.12),"sign")
			rod(p,p+up*2.78,.084,IRON)
			block(p+up*2.46,Vector3(.95,.83,.079),red)
			var sign_text=label(p+up*2.46+Vector3.BACK*.056,0,"СТОП",.306)
			if capturing:capturing.visual_label=sign_text
	capturing=null

func contact_patch(p,w,d):
	var key="contact"+str(tile(p,52.))
	if not batches.has(key):
		var plane=batch_meshes.get("contact")
		if plane==null:
			plane=PlaneMesh.new()
			plane.size=Vector2.ONE
			plane.material=contact
			batch_meshes["contact"]=plane
		batches[key]=[plane,[],38,false]
	batches[key][1].append([Transform3D(Basis.from_scale(Vector3(w,1,d)),p),Color.WHITE])

func shade(p,w,d):
	var node=MeshInstance3D.new()
	var size:=Vector2(w,d)
	if not contact_planes.has(size):
		var plane:=PlaneMesh.new()
		plane.size=size
		plane.material=contact
		contact_planes[size]=plane
	node.mesh=contact_planes[size]
	node.position=p
	node.cast_shadow=0
	node.visibility_range_end=38
	add_child(node)
	return node

func side_window(p,side):
	var n=Vector3.BACK*side
	block(p,Vector3(1.43,1.87,.17),STONE)
	block(p+n*.147,Vector3(1.22,1.64,1.),GLASS[rng.randi()%5],false,"pane",Basis(Vector3.UP,0. if side==1 else PI))
	detail=true
	block(p+n*.17,Vector3(.06,1.65,.06),IRON)
	block(p+n*.17+Vector3.UP*.16,Vector3(1.22,.07,.07),IRON)
	block(p+n*.13-Vector3.UP*.91,Vector3(1.58,.15,.39),SNOW)
	detail=false

func cross_street():
	for side in [-1,1]:
		for k in [-1,1]:
			for i in 3:
				var p=Vector3(side*(12+i*13),0,k*5.42)
				lamp(p)
				var shift=9.6 if i==1 and k==side else 4.
				fir(p+Vector3.RIGHT*side*shift,5.4+i,2 if i%2 else 1)
			var corner=Vector3(side*5.21,0,k*5.28)
			capturing=breakable(corner+Vector3.UP*1.76,Vector3(.51,3.52,.51),"signal")
			rod(corner,corner+Vector3.UP*3.39,.097,IRON)
			block(corner+Vector3.UP*3,Vector3(.39,.99,.39),IRON)
			block(corner+Vector3.UP*2.07,Vector3(.31,.44,.31),IRON)
			for i in 3:
				var hood=corner+Vector3.UP*(2.822+.3*i)
				block(hood+Vector3(0,0,-k*.246),Vector3(.29,.036,.242),IRON)
				block(hood+Vector3(-side*.246,0,0),Vector3(.242,.036,.29),IRON)
			capturing=null
			# The road shader paints the worn crossing and stop lines.
			for j in 17:
				var x=side*(8+j*2.35)
				block(Vector3(x,.041,k*5.12),Vector3(2.33,.16,.28),"858896")


func newsstand(p,side):
	var out=Vector3(-side,0,0)
	var up=Vector3.UP
	var along=Vector3.BACK
	block(p+up*.48,Vector3(1.02,.96,2.1),WOOD,true)
	block(p+up*2.15,Vector3(1.44,.32,2.42),"204139")
	block(p+up*2.36,Vector3(1.53,.13,2.5),SNOW)
	label(p+up*2.15+out*.735,side,"ВЕСТНИК ЭШФОРДА",.171)
	for k in [-1,1]:
		block(p+along*k*.96+up*1.41,Vector3(.92,1.22,.095),WOOD)
	block(p-out*.41+up*1.44,Vector3(.12,1.12,2.06),IRON)
	for i in 5:
		var paper=p+along*(i*.36-.72)+up*1.22
		block(paper,Vector3(.11,.46,.315),"d5c7aa")
		for j in 4:
			block(paper+out*.061+up*(.157-j*.078),Vector3(.016,.034 if j==0 else .015,.255),IRON)
	for i in 3:
		block(p+up*1.73+along*(i*.54-.54),Vector3(.16,.42,.394),["834635","c9a268","455b69"][i])
		label(p+up*1.76+out*.091+along*(i*.54-.54),side,["ДЖАЗ","ГОРОД","ЛЫЖИ"][i],.11)

func utilities():
	for side in [-1,1]:
		var last=Vector3.ZERO
		for i in 5:
			var top=Vector3(side*6.11,7.36,65+i*18)
			block(top-Vector3.UP*3.68,Vector3(.231,7.36,.231),WOOD,true,"round")
			block(top,Vector3(2.12,.15,.15),WOOD)
			for k in [-1,1]:
				var pin=top+Vector3(k*.88,.19,0)
				block(pin,Vector3(.13,.25,.13),"688380",false,"round")
				if i==0:continue
				last=pin
				for j in range(1,9):
					var t=j/8.
					var end=pin+Vector3(0,-2.14*t*(1.-t),-18*t)
					rod(last,end,.027,IRON)
					last=end

# West of the crossroads, the pedestrian forecourt replaces a full block.
func civic_square():
	var origin=Vector3(-30,0,-21.5)
	var up=Vector3.UP
	var brass="ad8754"
	var copper="31534f"
	block(origin+up*6,Vector3(5.4,12,5.4),BRICK[1],true)
	occlude(origin+up*6,Vector3(5.4,12,5.4))
	for h in [.42,3.98,7.92,11.86]:
		block(origin+up*h,Vector3(6,.38,6),STONE)
		block(origin+up*(h+.23),Vector3(6.08,.12,6.08),SNOW)
	for k in 4:
		var rot=Basis(up,k*PI*.5)
		var n=rot.z
		var across=rot.x
		var center=origin+n*2.75
		for j in [-1,1]:
			block(center+up*6+across*j*2.37,Vector3(.34,11.46,.33),STONE)
		var dial=center+up*9.97
		rod(dial,dial+n*.24,3.12,IRON)
		rod(dial+n*.24,dial+n*.29,2.77,"ffc379")
		dial+=n*.32
		for tick in 12:
			var v=up.rotated(n,tick*PI/6)
			rod(dial+v*1.04,dial+v*1.25,.094,IRON)
		rod(dial,dial+up.rotated(n,-PI*.37)*.79,.15,IRON)
		rod(dial,dial+up.rotated(n,PI*.32)*1.07,.086,IRON)
		for j in range(-2,3):
			block(center+up*6+across*j*.74,Vector3(.52,2.59,.18),"eabe83",false,"box",rot)
	block(origin+up*1.74+Vector3.BACK*2.79,Vector3(2.64,3.5,.32),WOOD)
	for j in [-1,1]:
		block(origin+Vector3(.62*j,2.23,3),Vector3(1.05,1.81,.12),"ba8053")
	label(origin+Vector3(0,3.5,3.05),0,"ЭШФОРД   •   1894",.24)
	block(origin+up*13.53,Vector3(7,3.14,7),copper,false,"cap")
	block(origin+up*15.25,Vector3(2.48,.31,2.48),SNOW,false,"round")
	block(origin+up*15.92,Vector3(1.5,1.15,1.5),"ffce8c",false,"round")
	block(origin+up*16.95,Vector3(2.33,1.14,2.33),copper,false,"cap")
	rod(origin+up*17,origin+up*19,.114,brass)
	block(origin+up*19,Vector3.ONE*.39,brass,false,"oval")
	for side in [-1,1]:
		var wing=origin+Vector3(side*6.73,0,0)
		block(wing+up*2.7,Vector3(7.96,5.4,5.25),BRICK[0],true)
		occlude(wing+up*2.7,Vector3(7.96,5.4,5.25))
		for k in [-1,1]:
			var slope=Basis(Vector3.RIGHT,k*.43)
			block(wing+Vector3(0,6.07,k*1.42),Vector3(8.43,.22,3.25),copper,false,"box",slope)
			block(wing+Vector3(0,6.24,k*1.42),Vector3(8.49,.15,3.29),SNOW,false,"box",slope)
			for j in [-1,0,1]:
				side_window(wing+Vector3(j*2.27,2.91,k*2.625),k)
		for i in 3:
			var p=origin+Vector3(side*8.46,0,5+i*3.4)
			fir(p,6.7-i*.59,0 if i%2 else 2)
			prop(p-Vector3.RIGHT*side*1.77,1)
		lamp(origin+Vector3(side*3.64,0,8))
		for i in 2:
			var bed=origin+Vector3(side*5.12,0,5.67+i*5.65)
			block(bed+up*.29,Vector3(1.51,.58,3.53),STONE,true)
			block(bed+up*.59,Vector3(1.55,.18,3.58),SNOW)
			for j in [-1,0,1]:
				fir(bed+Vector3(0,.61,j),1.37+.34*abs(j))
	for side in [-1,1]:
		var start=origin+Vector3(side*3.63,0,13.43)
		rail(start,start+Vector3.RIGHT*side*6.92)
		rail(start+Vector3.RIGHT*side*6.92,start+Vector3.RIGHT*side*6.92+Vector3.FORWARD*7.6)
	for i in 6:
		var p=origin+Vector3(0,.002,3.46+i*2.09)
		for side in [-1,1]:
			block(p+Vector3.RIGHT*side*2.78,Vector3(.13,.027,2.04),"858896")

func row_houses():
	# Detached end walls leave two north/south passages into the courtyard.
	for i in 3:
		var p=Vector3(21.57+8.41*i,0,16.3+i%2*1.62)
		var h=6.38+i%2*.91
		block(p+Vector3.UP*h*.5,Vector3(6.65,h,9),BRICK[2+i],true)
		occlude(p+Vector3.UP*h*.5,Vector3(6.65,h,9))
		for side in [-1,1]:
			var rot=Basis(Vector3.RIGHT,side*.48)
			var roof=p+Vector3(0,h+1.15,side*2.37)
			block(roof,Vector3(7.27,.25,5.44),WOOD,false,"box",rot)
			block(roof+Vector3.UP*.187,Vector3(7.33,.16,5.51),SNOW,false,"box",rot)
			for k in 6:
				if side==1:block(p+Vector3(0,h+.19+k*.39,0),Vector3(6.63,.405,8.54-k*1.46),WOOD)
			for level in [1.73,h-1.6]:
				for j in [-1,1]:side_window(p+Vector3(j*2.04,level,side*4.5),side)
		block(p+Vector3(2.37,h+2.25,1.31),Vector3(.78,2.54,.87),BRICK[0])
		var door=p+Vector3.FORWARD*4.55
		block(door+Vector3.UP*1.33,Vector3(1.43,2.65,.21),WOOD)
		block(door+Vector3(0,1.84,-.13),Vector3(.93,1.04,.135),"eabe83")
		for side in [-1,1]:
			block(door+Vector3(side*.96,1.48,-1.34),Vector3(.16,2.96,.16),STONE,true)
		block(door+Vector3(0,2.94,-.77),Vector3(2.46,.21,1.9),WOOD)
		block(door+Vector3(0,3.08,-.77),Vector3(2.53,.1,1.93),SNOW)
		fir(door+Vector3(-2.51,0,-1.85),3.29)
		for side in [-1,1]:
			var edge=Vector3(p.x+side*1.12,0,8.43)
			rail(edge,edge+Vector3.RIGHT*side*2.08)
			rod(door+Vector3(side*3.08,.24,-.05),door+Vector3(side*3.08,h,-.05),.096,IRON)
		for k in 23:
			var x=(k-11)*.103
			var y=2.79+.15*x*x
			block(door+Vector3(x,y,-1.76),Vector3.ONE*.064,BULBS[k%3],false,"oval")

func rail(a,b):
	var up=Vector3.UP
	var length=a.distance_to(b)
	if length<.1:return
	if not central:capturing=breakable((a+b)*.5+up*.48,(a-b).abs()+Vector3(.09,.96,.09),"fence")
	else:solid_box((a+b)*.5+up*.48,(a-b).abs()+Vector3(.09,.96,.09))
	for h in [.22,.88]:rod(a+up*h,b+up*h,.058,IRON)
	rod(a+up*.936,b+up*.936,.075,SNOW)
	var count=ceili(length/.24)
	for i in count+1:
		var p=a.lerp(b,float(i)/count)
		var post=i%7==0 or i==count
		rod(p,p+up*(1.14 if post else .98),.094 if post else .032,IRON)
		if post:block(p+up*1.13,Vector3.ONE*.143,"ad8754",false,"oval")
	capturing=null

func quality(level):
	for mat in physical_materials:
		mat.set_shader_parameter("micro_detail",level>=2 and micro!=null)
	surface("66788c").set_shader_parameter("rich",level>=2)
	for group in street_groups:
		group.visibility_range_end=[49,58,68,84][level]
	for group in detail_groups:
		group.visibility_range_end=[19,23,29,36][level]
	for tree in tree_groups:
		tree.visibility_range_end=[66,78,88,102][level]
		tree.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if level==3 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for light in lights:
		light.distance_fade_begin=[6,8,10,13][level]
		light.distance_fade_length=5

func roofline(base,out,h,index,trim,paint):
	var u=Vector3.UP
	var z=Vector3.BACK
	var apex=base+u*h
	if index in [1,5,7]:
		# Stepped end gables with recessed painted panels.
		for k in [-1,1]:
			var pier=apex+z*k*3.23
			for i in 3:
				block(pier+u*(.21+.34*i),Vector3(.68,.4,2.38-i*.62),trim)
			block(pier+out*.355+u*.36,Vector3(.055,.54,1.02),paint)
			block(pier+u*1.14,Vector3(.78,.13,1.32),SNOW)
		block(apex+u*.27,Vector3(.46,.51,4.62),trim)
		block(apex+u*.55,Vector3(.56,.11,4.69),SNOW)
	if index in [1,9]:
		var tank=apex-out*3.35-z*1.35
		for i in [-1,1]:
			for j in [-1,1]:
				var foot=tank+out*i*.83+z*j*.83
				block(foot+u*.93,Vector3(.15,1.86,.15),IRON)
				rod(foot+u*.2,foot+u*1.76-z*j*1.66,.08,IRON)
		block(tank+u*1.88,Vector3(2.94,.18,2.94),IRON)
		block(tank+u*3.22,Vector3(2.74,2.54,2.74),WOOD,false,"round")
		for y in [2.12,3.21,4.32]:
			block(tank+u*y,Vector3(2.8,.085,2.8),IRON,false,"round")
		block(tank+u*4.74,Vector3(3.21,.67,3.21),SNOW,false,"cap")
	if index in [0,3,7,9]:
		# Projecting marquee with staggered bulbs and a snow-covered canopy.
		var canopy=base+out*.78+u*3.08
		block(canopy,Vector3(1.81,.22,4.02),paint)
		block(canopy+u*.155,Vector3(1.87,.11,4.09),SNOW)
		block(canopy+out*.92,Vector3(.075,.21,4.08),"b99860")
		for k in [-1,1]:
			rod(canopy+z*k*1.83+out*.78,base+z*k*1.83+u*4.16,.045,IRON)
		for j in 17:
			block(canopy+out*.98+z*(j-8)*.238,Vector3.ONE*.115,BULBS[2 if j%3 else 0],false,"oval")
	detail=true
	for i in [-1,1]:
		var corner=base+z*i*4.2
		for j in range(9,int(h*2)-1,2):
			block(corner+out*.12+u*(j*.5),Vector3(.16,.41,.59),trim)
	detail=false

func facade(base,side,h,index,trim,paint):
	var out=Vector3(-side,0,0)
	var up=Vector3.UP
	var along=Vector3.BACK
	var brass="c19a60"
	detail=true
	# Pipe straps, vented basement grilles and a snow lip, in the existing paint batch.
	for level in range(1,h,3):
		block(base+out*.27+along*4.07+up*level,Vector3(.16,.095,.16),"987356")
	for end in [-1,1]:
		var vent=base+along*end*3.13+up*.285+out*.205
		block(vent,Vector3(.06,.32,.82),"191f27")
		for slat in 4:
			block(vent+out*.04+up*(slat-1.5)*.068,Vector3(.064,.034,.79),"596067")
		block(vent+up*.184,Vector3(.19,.055,.9),"d3dce2")
	detail=false
	if index in [0,3,6,9]:
		# Stepped Art Deco parapets.
		for i in 3:
			var p=base+up*(h+.16+i*.35)
			block(p,Vector3(.53,.36,7.88-i*2.08),trim)
			block(p+up*.22,Vector3(.62,.085,7.96-i*2.08),SNOW)
		for k in [-1,1]:
			for j in 3:
				block(base+along*k*(3.74+j*.15)+up*(h*.5+2.35)+out*.18,Vector3(.27,h-3.23-j*.24,.12),trim)
	elif index in [4,8,2]:
		var rot=Basis(along,side*.73)
		block(base-out*.62+up*(h+.69),Vector3(2.16,.19,8.94),"324b4a",false,"box",rot)
		block(base-out*.62+up*(h+.83),Vector3(2.21,.13,8.98),SNOW,false,"box",rot)
		block(base-out*1.41+up*(h+.74),Vector3(.28,1.51,8.93),WOOD)
		for k in [-1,0,1]:
			var p=base+along*k*2.64+up*(h+.74)
			block(p,Vector3(1.,1.24,1.29),trim)
			block(p+out*.52,Vector3(.1,.95,1.02),GLASS[(k+index)%5])
			block(p+out*.59,Vector3(.07,.96,.06),paint)
			block(p+up*.68,Vector3(1.37,.14,1.62),SNOW)
	if index in [4,6,8]:
		var deck=base+out*.61+up*4.52
		block(deck,Vector3(1.24,.17,6.99),trim)
		block(deck+up*.115,Vector3(1.26,.069,7.),SNOW)
		detail=true
		for k in [-1,1]:
			rod(deck+along*k*3.46-out*.57+up,deck+along*k*3.46+out*.57+up,.056,IRON)
		for offset in [.31,.96]:
			rod(deck+out*.57-along*3.46+up*offset,deck+out*.57+along*3.46+up*offset,.057,IRON)
		for i in 29:
			var p=deck+along*(i-14)*.247+out*.57
			rod(p,p+up,.041,IRON)
		detail=false
	if index in [1,3,5,6]:
		var word={1:"СОСНЫ",3:"РИАЛЬТО",5:"АПТЕКА",6:"ДЖАЗ"}[index]
		var mount=base+out*1.24+along*(-3.27 if index in [1,5] else -3.27*side)+up*6.66
		var length=word.length()*.68+.51
		for k in [-1,1]:
			rod(mount-out*1.31+up*k*1.35,mount+up*k*1.35,.098,IRON)
		block(mount,Vector3(1.19,length,.26),paint)
		for k in [-1,1]:
			var face=mount+along*k*.144
			var rows=PackedStringArray()
			for i in word.length():rows.append(word[i])
			var sign_node=label(face,0,"\n".join(rows),.52)
			sign_node.rotation.y=PI if k<0 else 0
			for edge in [-1,1]:
				block(face+out*edge*.56,Vector3(.042,length,.04),"ffc379")
			block(face-up*(length*.5),Vector3(1.26,.12,.08),brass)
		block(mount+up*(length*.5+.09),Vector3(1.33,.16,.41),SNOW)

var last_night=-1.
func illumination(night):
	if absf(night-last_night)<.008:return
	last_night=night
	for light in lights:
		light.visible=night>.015 and not light.has_meta("broken")
		light.light_energy=3.36*night
	for mat in materials.values():
		if mat is ShaderMaterial and (mat in physical_materials or mat.shader in [preload("res://apartment.gdshader"),preload("res://display92.gdshader")]):
			mat.set_shader_parameter("night",night)
		elif mat is StandardMaterial3D and mat.emission_enabled:
			mat.emission_energy_multiplier=night*1.28
	surface("halo").set_shader_parameter("night",night)
	beads.set_shader_parameter("night",night)

func filling_station(p):
	var face=-signf(p.x)
	var out=Vector3.RIGHT*face
	var up=Vector3.UP
	var along=Vector3.BACK
	for side in [-1,1]:
		var post=p+along*side*1.86
		block(post+up*1.72,Vector3(.13,3.44,.13),IRON,true)
		var unit=p+along*side*.87
		block(unit+up*.58,Vector3(.69,1.16,.65),"9d2922",true)
		block(unit+up*1.32,Vector3(.74,.59,.68),"e7d5ab")
		block(unit+up*1.33+out*.378,Vector3(.04,.28,.53),IRON)
		label(unit+up*1.32+out*.411,-face,"5 л",.125)
		block(unit+up*1.76,Vector3.ONE*.34,"fff0ac",false,"oval")
		for i in 9:
			var a=i*PI/9.
			var b=(i+1)*PI/9.
			var start=unit+out*.24+along*side*.33
			rod(start+along*side*sin(a)*.33+up*(.88+.52*cos(a)),start+along*side*sin(b)*.33+up*(.88+.52*cos(b)),.052,IRON)
	block(p+up*3.41+out*.42,Vector3(2.59,.48,4.52),"96291f")
	block(p+up*3.69+out*.42,Vector3(2.67,.09,4.58),SNOW)
	block(p+up*3.12+out*.68,Vector3(.26,.08,3.41),"fff0ac")
	label(p+up*3.39+out*1.74,-face,"БЕНЗИН   •   25¢",.29)
	for side in [-1,1]:
		var tag=label(p+up*3.4+out*.45+along*2.28*side,0,"АЗС",.34)
		tag.rotation.y=0. if side==1 else PI
