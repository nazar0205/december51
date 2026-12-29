extends Node3D
# Partition only the controllable shell, once. Keep the original material slots,
# vertices and normals, and build the ballistic mesh after separation.
var panels=[]
var hinges=[Vector3(0,1.05,-1.04),Vector3(0,1.04,1.54)]
var opened=[false,false,false,false]
var missing=0
var damage=Vector4.ZERO
var car
var leak=0.
var grime=.08
var snow=.25
var mist=0.
var wipe_mode=0
var wipe=0.
var blades=[]
var snow_mat
var losses=Vector4.ZERO
var timer=0.

var wells_list=[]
# Split triangles along the lid seams, interpolating their smooth normals.
# The two cut halves use identical edge vertices to avoid cracks when closed.
func clip_face(poly,axis,offset,groups):
	var keep=[]
	var last=poly.back()
	var prev=last[0].dot(axis)-offset
	for point in poly:
		var d=point[0].dot(axis)-offset
		if (d<0.)!=(prev<0.):
			var t=prev/(prev-d)
			var cut=[last[0].lerp(point[0],t),last[1].lerp(point[1],t).normalized()]
			keep.append(cut)
			groups.append(cut)
		if d>=0.:keep.append(point)
		else:groups.append(point)
		last=point
		prev=d
	return keep

func emit_face(data,face):
	for k in range(1,face.size()-1):
		for index in [0,k,k+1]:
			data[0].append(face[index][0])
			data[1].append(face[index][1])

func separate(a):
	var groups=[]
	for i in 3:groups.append([PackedVector3Array(),PackedVector3Array()])
	var ids=a[Mesh.ARRAY_INDEX]
	for j in range(0,ids.size(),3):
		var face=[]
		for k in 3:
			var id=ids[j+k]
			face.append([a[Mesh.ARRAY_VERTEX][id],a[Mesh.ARRAY_NORMAL][id]])
		var center=(face[0][0]+face[1][0]+face[2][0])/3.
		if center.y<.74 or center.y>1.18 or (center.z>-.92 and center.z<1.46):
			emit_face(groups[0],face)
			continue
		var front=center.z<0.
		var planes=[[Vector3.RIGHT,-.534],[Vector3.LEFT,-.534],[Vector3.UP,.875],[Vector3.FORWARD if front else Vector3.BACK,1.05 if front else 1.57]]
		for plane in planes:
			var outside=[]
			face=clip_face(face,plane[0],plane[1],outside)
			emit_face(groups[0],outside)
			if face.size()<3:break
		if face.size()>=3:emit_face(groups[1 if front else 2],face)
	return groups

func lining(parent,at,dims,color):
	var block=MeshInstance3D.new()
	block.mesh=BoxMesh.new()
	block.mesh.size=dims
	block.position=at
	block.mesh.material=StandardMaterial3D.new()
	block.mesh.material.albedo_color=Color(color)
	block.mesh.material.roughness=.59
	block.mesh.material.metallic=.43
	block.cast_shadow=0
	block.visibility_range_end=13.
	parent.add_child(block)
	return block

func wells():
	for i in 2:
		var z=-1.63 if i==0 else 1.93
		var length=1.19 if i==0 else .76
		var well=lining(self,Vector3(0,.71,z),Vector3(1.09,.12,length),"191d20")
		for side in [-1,1]:
			lining(well,Vector3(.52*side,.107,0),Vector3(.039,.24,length),"282627")
			lining(well,Vector3(0,.1,length*.48*side),Vector3(1.04,.21,.036),"302826")
		if i==0:
			lining(well,Vector3(0,.117,0),Vector3(.51,.135,.81),"424948")
			for n in 5:lining(well,Vector3(0,.195,n*.12-.25),Vector3(.46,.018,.02),"66645c")
		else:
			lining(well,Vector3(-.14,.095,0),Vector3(.54,.117,.34),"643d29")
		# Interior trim follows the same hinge as the painted skin.
		var inset=lining(panels[i],Vector3(0,.963,z),Vector3(1.01,.026,length*.93),"263d37")
		inset.hide()
		inset.rotation.x=-.105 if i==0 else .13
		for side in [-1,1]:
			lining(inset,Vector3(.32*side,-.026,0),Vector3(.039,.038,length*.81),"374644")
		well.hide()
		wells_list.append(well)

func setup(vehicle):
	car=vehicle
	var body=car.body
	var src=body.mesh
	var base=ArrayMesh.new()
	var overrides=[]
	for h in hinges:
		var part=MeshInstance3D.new()
		part.mesh=ArrayMesh.new()
		part.cast_shadow=0
		add_child(part)
		panels.append(part)
	for i in src.get_surface_count():
		var a=src.surface_get_arrays(i)
		var mat=src.surface_get_material(i)
		var override=body.get_surface_override_material(i)
		if mat.resource_name=="Snow":snow_mat=override
		if mat.resource_name not in ["Oxide","Snow"]:
			base.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
			base.surface_set_material(base.get_surface_count()-1,mat)
			overrides.append(override)
			continue
		var groups=separate(a)
		for k in 3:
			if groups[k][0].is_empty():continue
			var data=[]
			data.resize(Mesh.ARRAY_MAX)
			data[Mesh.ARRAY_VERTEX]=groups[k][0]
			data[Mesh.ARRAY_NORMAL]=groups[k][1]
			var mesh=base if k==0 else panels[k-1].mesh
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
			mesh.surface_set_material(mesh.get_surface_count()-1,mat if k==0 or not override else override)
			if k==0:overrides.append(override)
	wells()
	body.mesh=base
	for i in overrides.size():body.set_surface_override_material(i,overrides[i])
	for key in ["DoorL","DoorR"]:panels.append(car.shell.get_node(key))
	for side in [-1,1]:
		var blade=MeshInstance3D.new()
		blade.mesh=BoxMesh.new()
		blade.mesh.size=Vector3(.013,.014,.39)
		blade.mesh.material=StandardMaterial3D.new()
		blade.mesh.material.albedo_color=Color("20242a")
		blade.cast_shadow=0
		add_child(blade)
		blades.append(blade)
	tick(0.,0.)

func toggle(i):
	if missing & (1<<i):return false
	opened[i]=not opened[i]
	return true

func strike(local,amount):
	var side=0 if local.z< -1.29 else (1 if local.z>1.4 else (2 if local.x<0. else 3))
	damage[side]=minf(1.,damage[side]+amount)
	if side==1 and local.y<.89:leak=minf(.46,leak+amount*.48)
	if damage[side]>=.82 and not (missing & (1<<side)):
		missing|=1<<side
		opened[side]=false
		var panel=panels[side]
		panel.hide()
		if side>=2:
			car.glazing.holes|=1<<side
			car.glazing.tint.set_shader_parameter("broken",car.glazing.holes)
		var loose=RigidBody3D.new()
		loose.mass=21.
		loose.collision_layer=0
		loose.collision_mask=1
		var col=CollisionShape3D.new()
		col.shape=BoxShape3D.new()
		col.shape.size=Vector3(1.19,.12,1.) if side<2 else Vector3(.13,.74,1.16)
		loose.add_child(col)
		var copy=panel.duplicate()
		if side<2:copy.get_child(0).show()
		copy.show()
		loose.add_child(copy)
		var center=Vector3(0,1.,-1.6 if side==0 else 1.94) if side<2 else Vector3(0,.82,.59)
		copy.transform=Transform3D(Basis.IDENTITY,-center)
		car.get_parent().add_child(loose)
		loose.global_transform=panel.global_transform.translated_local(center)
		loose.linear_velocity=car.velocity*.6+Vector3.UP*2.+car.global_basis*local.normalized()*2.
		loose.angular_velocity=Vector3(2.,.7,-.85)
		get_tree().create_timer(10.,false).timeout.connect(loose.queue_free)

func reset():
	missing=0
	damage=Vector4.ZERO
	leak=0.
	grime=0.
	losses=Vector4.ZERO
	for i in 4:
		opened[i]=false
		panels[i].show()
		panels[i].rotation=Vector3.ZERO
		if i<2:
			panels[i].position=Vector3.ZERO
			wells_list[i].hide()
			panels[i].get_child(0).hide()

var last_wipe:=-1.
var last_clear:=false
func tick(dt,flakes):
	var speed=car.velocity.length()
	var pull=0.
	var deflated=0.
	for i in 4:
		if car.flat[i]:
			losses[i]=minf(1.,losses[i]+dt*.22)
			var radius=1.-losses[i]*.216
			car.wheels[i].scale=Vector3(1.+losses[i]*.07,radius,radius)
			pull+=losses[i]*(1. if i%2 else -1.)*(1. if i<2 else .37)
			deflated+=losses[i]
		var panel=panels[i]
		if i<2:
			var angle=(1.03 if i==0 else -1.18) if opened[i] else 0.
			if panel.rotation.x==angle and wells_list[i].visible==bool(missing & (1<<i)) and angle==0.:continue
			panel.rotation.x=move_toward(panel.rotation.x,angle,dt*1.95)
			panel.position=hinges[i]-panel.basis*hinges[i]
			wells_list[i].visible=absf(panel.rotation.x)>.01 or bool(missing & (1<<i))
			panel.get_child(0).visible=absf(panel.rotation.x)>.01
	car.dynamics.pull=pull
	car.dynamics.pressure_loss=deflated
	if deflated and not car.occupied:car.pose()
	var wiping=car.occupied and (wipe_mode==1 or (wipe_mode==0 and flakes>.18)) and not (car.glazing and car.glazing.holes & 1)
	if wiping:wipe=fposmod(wipe+dt*4.6,TAU)
	else:wipe=0.
	var clear:bool=not car.glazing or not (car.glazing.holes & 1)
	if wipe!=last_wipe or clear!=last_clear:
		last_wipe=wipe
		last_clear=clear
		var angle=.09+.84*(1.-cos(wipe))
		var axis=Vector3(-cos(angle),.66*sin(angle),.75*sin(angle)).normalized()
		var orientation=Basis.looking_at(axis)
		for i in 2:
			var blade=blades[i]
			blade.visible=clear
			blade.position=Vector3(.02 if i==0 else .63,1.09,-1.012)+axis*.24
			blade.basis=orientation
	timer+=dt
	if timer<.16:return
	grime=minf(1.,grime+speed*timer*.0022)
	snow=clampf(snow+timer*(flakes*.021-speed*.004-.003),0.,1.)
	mist=move_toward(mist,.83 if car.occupied and not car.glazing.holes else 0.,timer*.08)
	car.glazing.tint.set_shader_parameter("mist",mist)
	car.glazing.tint.set_shader_parameter("wiping",wiping)
	car.paint.set_shader_parameter("grime",grime)
	car.paint.set_shader_parameter("powder",snow)
	if snow_mat:snow_mat.set_shader_parameter("powder",snow)
	timer=0.
