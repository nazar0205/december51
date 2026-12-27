extends StaticBody3D
var broken=false
var water=false # compatible with fixture collision dispatch
var pieces=[]
var light
var kind=""
var size=Vector3.ONE
var visual_label
func configure(at,dims,type):
	position=at
	size=dims
	kind=type
	collision_layer=1
	collision_mask=0
	var col=CollisionShape3D.new()
	col.shape=BoxShape3D.new()
	col.shape.size=dims
	add_child(col)
func burst(dir):
	if broken:return false
	broken=true
	set_deferred("collision_layer",0)
	if light:
		light.set_meta("broken",true)
		light.hide()
	if kind=="lamp":
		for item in pieces:item[0].set_instance_transform(item[1],Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.0001),position))
		return true
	var loose=RigidBody3D.new()
	loose.name="Debris"
	loose.mass=18. if kind=="bench" else 7.
	loose.collision_layer=1
	loose.collision_mask=1|4|8
	loose.linear_damp=.65
	loose.angular_damp=.7
	var col=CollisionShape3D.new()
	col.shape=BoxShape3D.new()
	col.shape.size=size
	loose.add_child(col)
	get_parent().add_child.call_deferred(loose)
	loose.position=position
	for item in pieces:
		var mesh=MeshInstance3D.new()
		mesh.mesh=item[0].mesh
		var material=mesh.mesh.material
		if material is StandardMaterial3D:
			material=material.duplicate()
			material.vertex_color_use_as_albedo=false
			material.albedo_color=item[3]
			mesh.material_override=material
		mesh.transform=item[2]
		mesh.position-=position
		mesh.cast_shadow=0
		loose.add_child(mesh)
		item[0].set_instance_transform(item[1],Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.0001),position))
	if visual_label:
		var copy=visual_label.duplicate()
		copy.position=visual_label.position-position
		loose.add_child(copy)
		visual_label.hide()
	loose.linear_velocity=(dir.slide(Vector3.UP).normalized()*2.2+Vector3.UP*.8).limit_length(3.)
	loose.angular_velocity=Vector3(1.7,.8,-1.2)
	return true
