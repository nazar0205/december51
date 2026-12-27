extends RefCounted
# The imported rigs have a single rigid joint per hand. Bend the finger
# vertices around the knuckles in bind space, once per mesh variant.
var cache={}
var original={}
func close(sk):
	var mesh_node=sk.get_node_or_null("Anatomy")
	if not mesh_node:mesh_node=sk.get_child(0)
	if original.has(sk):return
	var src=mesh_node.mesh
	original[sk]=[mesh_node,src]
	if not cache.has(src):
		var dst=ArrayMesh.new()
		var right=sk.find_bone("HandR")
		var left=sk.find_bone("HandL")
		for i in src.get_surface_count():
			var a=src.surface_get_arrays(i)
			var vertices=a[Mesh.ARRAY_VERTEX]
			var normals=a[Mesh.ARRAY_NORMAL]
			var bones=a[Mesh.ARRAY_BONES]
			for j in vertices.size():
				var joint=bones[4*j]
				if joint!=left and joint!=right:continue
				var v=vertices[j]
				var d=1. if joint==left else -1.
				var depth=maxf(0.,.826-v.y)
				if depth<=0.:continue
				var angle=minf(3.41,depth/.033)
				var offset=v.x*d-.308
				var radius=.035+offset*.67
				v.x=(.273+radius*cos(angle))*d
				v.y=.826-radius*sin(angle)
				v.z-=depth*.18
				vertices[j]=v
				normals[j]=normals[j].rotated(Vector3.BACK,-angle*d)
			a[Mesh.ARRAY_VERTEX]=vertices
			a[Mesh.ARRAY_NORMAL]=normals
			dst.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
			dst.surface_set_material(i,src.surface_get_material(i))
		cache[src]=dst
	mesh_node.mesh=cache[src]

func restore(sk):
	if original.has(sk):
		original[sk][0].mesh=original[sk][1]
		original.erase(sk)
