extends RefCounted
# Build one shared mesh per species. Fine and coarse indices share vertices.
var uv=PackedVector2Array()
var vertices=PackedVector3Array()
var colors=PackedColorArray()
var normals=PackedVector3Array()
var full=PackedInt32Array()
var silhouette=PackedInt32Array()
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
		uv.append(Vector2(.5,.32))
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
	var d=b-a
	if depth==0:
		# Tapered forks for the thin ends of deciduous branches.
		var axis=d.normalized()
		var lateral=axis.cross(Vector3.UP).normalized()
		var normal=axis.cross(lateral)
		face(a+lateral*r,a-lateral*r,b,BARK)
		face(a+normal*r,a-normal*r,b,BARK)
		for k in [-1,1]:
			var stem=a+d*(.56+.12*k)
			var tip=b+lateral*d.length()*.38*k+Vector3.UP*d.length()*.31
			face(stem+normal*r*.68,stem-normal*r*.68,tip,BARK,false)
			face(stem+lateral*r*.68,stem-lateral*r*.68,tip,BARK,false)
		return
	twig(a,b,r,r*.62,BARK)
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
	silhouette.append_array(far_indices)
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
				var droop=length*(.28+.17*sin(j*.7+i*2.35))
				var b=a+dir*length+side*length*.14*cos(i+j)+Vector3.UP*(.035-droop)
				if length>.086 and i%2==0:
					# Woody spurs are omitted from the far index buffer.
					var elbow=a.lerp(b,.73)-Vector3.UP*length*.113
					twig(a,elbow,.0056,.0023,BARK,false)
					face(elbow+side*.002,elbow-side*.002,b,BARK,false)
				var w=side*length*.46
				var ridge=Vector3.UP*(.023+length*.16)
				var tint=Color("bccdd5").lerp(Color.WHITE,smoothstep(.17,.88,y)).darkened(rng.randf_range(.04,.31))
				var first=full.size()
				for k in [-1,1]:
					var offset=w*k-ridge
					var far_branch=i%2==0
					face(a,b,b+offset,tint,far_branch)
					face(a,b+offset,a+offset,tint,far_branch)
					var u=.5+k*.5
					uv[-6]=Vector2(.5,0)
					uv[-5]=Vector2(.5,1)
					uv[-4]=Vector2(u,1)
					uv[-3]=Vector2(.5,0)
					uv[-2]=Vector2(u,1)
					uv[-1]=Vector2(u,0)
				if i%2==0 and j%2==0:silhouette.append_array(full.slice(first))
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=full
	var mesh=ArrayMesh.new()
	var lod={.006:far_indices}
	if species!=2:lod[.028]=silhouette
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lod)
	var m=StandardMaterial3D.new()
	if species!=2:
		# Keep snow readable in shaded streets without illuminating the trunks.
		m.albedo_texture=preload("res://spruce.png")
		m.emission_enabled=true
		m.emission_texture=m.albedo_texture
		m.emission=Color("acc8ec")
		m.emission_energy_multiplier=.23
		m.backlight_enabled=true
		m.backlight=Color("496276")
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold=.43
	m.roughness=.91
	m.metallic_specular=.22
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0,m)
	return mesh
