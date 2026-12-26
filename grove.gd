extends RefCounted
# Build one shared mesh per species. Fine and coarse indices share vertices.
var vertices=PackedVector3Array()
var colors=PackedColorArray()
var normals=PackedVector3Array()
var full=PackedInt32Array()
var far_indices=PackedInt32Array()
var rng=RandomNumberGenerator.new()
const BARK=Color("4e403b")
const ICE=Color("c4d4e5")

func face(a,b,c,color,coarse=true):
	var i=vertices.size()
	var n=(c-a).cross(b-a).normalized()
	if n.y<0:n=-n
	for v in [a,b,c]:
		vertices.append(v)
		colors.append(color)
		normals.append(n)
		full.append(i)
		if coarse:far_indices.append(i)
		i+=1

func twig(a,b,r,s,col,coarse=true):
	var axis=(b-a).normalized()
	var u=axis.cross(Vector3.RIGHT if abs(axis.x)<.9 else Vector3.UP).normalized()
	for i in 5:
		var v=u.rotated(axis,TAU/5)
		face(a+u*r,a+v*r,b+u*s,col,coarse)
		face(b+u*s,a+v*r,b+v*s,col,coarse)
		u=v

func bare(a,b,r,depth):
	twig(a,b,r,r*.62,BARK,depth>0)
	if depth==0:return
	var d=b-a
	if abs(d.normalized().y)<.9:
		twig(a+Vector3.UP*r,b+Vector3.UP*r*.65,r*.47,r*.29,ICE,depth>1)
	for i in 3:
		var t=rng.randf_range(.53,1.)
		var stem=a+d*t
		var offset=Vector3(.51,rng.randf_range(.12,.58),0).rotated(Vector3.UP,i*2.1+rng.randf())
		bare(stem,stem+d*.44+offset*d.length(),r*.52,depth-1)

func build(species):
	rng.seed=451+species
	twig(Vector3.ZERO,Vector3.UP,.027,.003,BARK)
	if species==2:
		for i in 10:
			var a=Vector3.UP*(.27+i*.061)
			bare(a,a+Vector3(.27-i*.016,.21,0).rotated(Vector3.UP,2.4*i),.014-i*.00081,2)
	else:
		var pine=species==1
		for j in 13:
			var y=(.39 if pine else .15)+j*(.046 if pine else .067)
			for i in 10:
				var dir=Vector3.RIGHT.rotated(Vector3.UP,i*.628+j*2.4+rng.randf()*.18)
				var side=dir.cross(Vector3.UP)
				var length=(1.03-y)*rng.randf_range(.24,.34)
				var a=Vector3.UP*y
				var b=a+dir*length+Vector3.UP*(.04-length*.29)
				var w=side*length*.31
				var mid=a.lerp(b,.55)
				var green=Color("24473f").lightened(rng.randf()*.062)
				face(a-w*.45,b,a+w*.45,green)
				face(mid-w,b,mid+w,green)
				var up=Vector3.UP*.009
				if rng.randf()<.82:face(mid-w*.88+up,b+up,mid+w*.81+up,ICE)
				for k in 6:
					var root=a.lerp(b,.17+.11*k)
					var tip=root+dir*length*.32+w*(1 if k%2 else -1)+up*rng.randf_range(-2.,1.7)
					face(root,tip,root+dir*length*.33,green,false)
					if k%3:face(root+up,tip+up,root+dir*length*.22+up,ICE,false)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=full
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.006:far_indices})
	var m=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0,m)
	return mesh
