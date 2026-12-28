extends StaticBody3D
signal splintered(pane)
var batch
var index=0
var shop=""
var broken=false
var width=0.
var height=0.
var fragment
func prepare(size,id):
	collision_layer=128
	collision_mask=0
	shop=id
	width=size.x
	height=size.y
	var col=CollisionShape3D.new()
	col.shape=BoxShape3D.new()
	col.shape.size=Vector3(width,height,.038)
	add_child(col)

func shatter():
	if broken:return
	broken=true
	splintered.emit(self)
	collision_layer=0
	batch.set_instance_transform(index,Transform3D(Basis.from_scale(Vector3.ONE*.0001),Vector3(0,-4,0)))
	# Leave individual saw-tooth edges in the frame.
	fragment=MeshInstance3D.new()
	var mesh=ImmediateMesh.new()
	var mat=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color=Color(.68,.87,1.,.60)
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.08
	mat.emission_enabled=true
	mat.emission=Color(.09,.13,.16)
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
	var rng=RandomNumberGenerator.new()
	rng.seed=177+index
	for side in [-1,1]:
		for i in 16:
			var x=width*(i/16.-.5)
			var y=height*.5*side
			for v in [Vector3(x,y,0),Vector3(x+width/16.,y,0),Vector3(x+rng.randf_range(-.04,.18),y-side*rng.randf_range(.04,.31),.015)]:
				mesh.surface_set_normal(Vector3.BACK)
				mesh.surface_add_vertex(v)
	mesh.surface_end()
	fragment.mesh=mesh
	fragment.cast_shadow=0
	fragment.visibility_range_end=24.
	add_child(fragment)
