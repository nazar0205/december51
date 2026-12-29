extends RefCounted
# Build the six close meshes once. Android loads the baked resources.
static var cache={}
var pos=PackedVector3Array()
var normals=PackedVector3Array()
var ids=PackedInt32Array()
var weights=PackedFloat32Array()
var colors=PackedColorArray()
var uv=PackedVector2Array()
var faces=PackedInt32Array()

static func get_mesh(k):
	if cache.has(k):return cache[k]
	var path="res://winter107_%d.res"%k
	if ResourceLoader.exists(path):cache[k]=load(path)
	else:cache[k]=new().build(k)
	return cache[k]

func vertex(p,n,b,key,tex):
	pos.append(p)
	normals.append(n.normalized())
	ids.append_array(PackedInt32Array([b,0,0,0]))
	weights.append_array(PackedFloat32Array([1.,0.,0.,0.]))
	colors.append(Color(key/20.,.9,0.))
	uv.append(tex)

func oval(center,size,b,key,tilt=0.,segments=10,rings=6):
	var start=pos.size()
	var basis=Basis(Vector3.BACK,tilt)
	for i in rings+1:
		var lat=PI*(float(i)/rings-.5)
		for j in segments:
			var angle=TAU*j/segments
			var q=Vector3(sin(angle)*cos(lat),sin(lat),cos(angle)*cos(lat))
			vertex(center+basis*(q*size),basis*(q/size),b,key,Vector2(.5+q.x*.5,.5+q.y*.5))
			if i==0:continue
			var a=start+(i-1)*segments+j
			var c=start+(i-1)*segments+(j+1)%segments
			if i>1:faces.append_array(PackedInt32Array([a,a+segments,c]))
			if i<rings:faces.append_array(PackedInt32Array([c,a+segments,c+segments]))

func tube(points,radius,b,key):
	var start=pos.size()
	for i in points.size():
		var axis=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		var up=Vector3.BACK if absf(axis.z)<.92 else Vector3.UP
		var right=axis.cross(up).normalized()
		for j in 6:
			var normal=right.rotated(axis,TAU*j/6.)
			vertex(points[i]+radius*normal,normal,b,key,Vector2(i*.23,j/6.))
			if i==0:continue
			var a=start+(i-1)*6+j
			var c=start+(i-1)*6+(j+1)%6
			faces.append_array(PackedInt32Array([a,a+6,c,c,a+6,c+6]))

func copy_surface(data,base,k):
	var lookup=PackedInt32Array()
	lookup.resize(data[0].size())
	lookup.fill(-1)
	for i in lookup.size():
		var p=data[0][i]
		var bone=data[10][i*4]
		var key=roundi(data[3][i].r*10.) if base else (1 if bone==2 else 6)
		if base:
			if key==1 and bone==2 or key==5 and bone==2 or bone in [5,8] and key==6:continue
		elif bone not in [2,5,8]:continue
		if not base and bone==2:
			var jaw=(1.-smoothstep(1.59,1.688,p.y))*smoothstep(1.53,1.57,p.y)
			# Keep the eye line fixed; vary cheekbones, chin, nose and forehead.
			var cheek=smoothstep(.018,.056,absf(p.x))*(1.-smoothstep(.0,.046,absf(p.y-1.654)))
			var bridge=(1.-smoothstep(.004,.024,absf(p.x)))*smoothstep(.128,.16,p.z)
			p.z+=bridge*(1.-smoothstep(.012,.05,absf(p.y-1.651)))*[.004,-.002,.001,-.003,.006][k]
			p.x*=1.+cheek*[.032,-.049,.051,.011,-.022][k]
			p.x*=1.+jaw*[.06,.02,-.09,-.065,.12][k]
			p.z+=jaw*[.002,.0,-.004,-.003,.005][k]
		if not base and bone!=2:
			p.x*=1.017
			p.y=.9+(p.y-.9)*.95
		lookup[i]=pos.size()
		vertex(p,data[1][i],bone,key,data[4][i])
		if base:
			var col=data[3][i]
			colors[-1]=Color(key/20.,col.g,col.b)
			for j in 4:
				ids[ids.size()-4+j]=data[10][4*i+j]
				weights[weights.size()-4+j]=data[11][4*i+j]
	for i in range(0,data[12].size(),3):
		var a=lookup[data[12][i]]
		var b=lookup[data[12][i+1]]
		var c=lookup[data[12][i+2]]
		if mini(a,mini(b,c))>=0:faces.append_array(PackedInt32Array([a,b,c]))

func build(k):
	if k!=5:
		var base=load("res://hero/Resident%d.glb"%k).instantiate()
		var sk=base.find_children("*","Skeleton3D",true,false)[0]
		copy_surface(sk.get_child(0).mesh.surface_get_arrays(0),true,k)
		base.free()
		var fine=preload("res://hero/Arthur.glb").instantiate()
		copy_surface(fine.get_node("Ashford/Skeleton3D/Anatomy").mesh.surface_get_arrays(0),false,k)
		fine.free()
	for side in [-1.,1.]:
		var brow=.00165 if k in [2,3] else .00235
		oval(Vector3(.031*side,1.689,.147),Vector3(.015,.0078,.006),2,11,.055*side,18,10)
		var arc=[]
		for j in 8:
			var f=j/7.
			arc.append(Vector3(side*(.013+.041*f),1.703+.004*sin(PI*f)-.002*f,.162-.012*f*f))
		tube(arc,brow,2,7)
		# Curved sideburns taper toward the cheek, bound to the head.
		for strand in 3:
			var start=Vector3(side*(.071+.002*strand),1.724,.102-.006*strand)
			tube([start,start+Vector3(side*.008,-.034,-.008),start+Vector3(side*.009,-.058-.003*(k%3),-.016)],.0033,2,7)
		# Short hair along the temple.
		for j in 4:
			oval(Vector3(side*(.075+.002*j),1.681+j*.005,.093-.006*j),Vector3(.006,.026,.008),2,7,-side*.08,6,4)
		if k==4:
			var wire=[]
			for i in 25:
				var a=i*TAU/24.
				wire.append(Vector3(side*(.034+cos(a)*.026),1.688+.021*sin(a),.177-.008*cos(a)))
			tube(wire,.0019,2,8)
			tube([Vector3(side*.06,1.688,.169),Vector3(side*.088,1.69,.097),Vector3(side*.089,1.69,.04)],.0019,2,8)
		if k==1:
			tube([Vector3(.003*side,1.614,.175),Vector3(.014*side,1.613,.171),Vector3(.026*side,1.609,.163)],.0026,2,7)
		if k!=5:
			oval(Vector3(side*.296,.914,.034),Vector3(.055,.027,.063),4 if side>0. else 7,6)
	# Ribbed scarf wrap, long knitted end, brass clasp.
	if k==4:tube([Vector3(-.009,1.69,.185),Vector3(0,1.696,.186),Vector3(.009,1.69,.185)],.0017,2,8)
	for i in 3:
		oval(Vector3(0,1.493+.018*i,.029),Vector3(.144-.006*i,.041,.178-.007*i),1,4,.065*sin(k+i*.37),20,6)
	var x=-.072 if k%2 else .072
	for j in 8:
		var path=[]
		for i in 11:
			var u=i*.1
			path.append(Vector3(x+.009*j-.025*u,1.49-.32*u,.183+.017*sin(PI*u)-.007*u))
		tube(path,.0059,1,12)
		tube([path[-1],path[-1]+Vector3(.003,-.032-.006*(j%3),.006)],.0024,1,12)
	oval(Vector3(x+.023,1.38,.21),Vector3(.029,.006,.007),1,8,.12)
	# Double stitched edges and button row on the long scarf.
	for edge in [0,7]:
		var seam=[]
		for j in 9:
			var v=j*.125
			seam.append(Vector3(x+.009*edge-.025*v,1.49-.32*v,.187+.017*sin(PI*v)-.007*v))
		tube(seam,.002,1,12)
	for j in 3:
		oval(Vector3(x+.031-.009*j,1.339-.052*j,.202-.004*j),Vector3(.008,.008,.004),1,8,0.,8,4)
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[0]=pos
	data[1]=normals
	data[3]=colors
	data[4]=uv
	data[10]=ids
	data[11]=weights
	data[12]=faces
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh

static func eyes(t,seed_value,look,stress):
	var period=3.1+.19*(seed_value%7)
	var phase=fposmod(t+.47*seed_value,period)
	var lid=smoothstep(.0,.065,phase)*(1.-smoothstep(.076,.175,phase))
	var glance=sin(t*1.79+seed_value)
	return Vector3(clampf(-look*.29+.08*glance,-.29,.29),.055*cos(t*1.41),maxf(lid,stress*.24))
