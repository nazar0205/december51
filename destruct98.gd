extends StaticBody3D
signal shattered(at)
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
	shattered.emit(global_position)
	set_deferred("collision_layer",0)
	if light:
		light.set_meta("broken",true)
		light.hide()
	if kind=="signal":return true
	if kind=="lamp" or kind=="bottle":
		for item in pieces:item[0].set_instance_transform(item[1],Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.0001),position))
		return true
	var loose=RigidBody3D.new()
	loose.name="Debris"
	loose.mass=18. if kind=="bench" else 7.
	loose.add_to_group("world_debris")
	# Bound physics and draw cost even when every prop is destroyed.
	var debris=get_tree().get_nodes_in_group("world_debris")
	if debris.size()>=24:debris[0].queue_free()
	loose.collision_layer=0 if kind=="awning" else 1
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
	if kind=="sign":
		for part in loose.get_children():
			if part is MeshInstance3D and part.position.y>.65:part.rotation.z+=.24
		loose.angular_velocity*=2.
	if kind=="awning":loose.angular_velocity=Vector3(.18,.06,.86)
	get_tree().create_timer(24.,false).timeout.connect(func():
		if is_instance_valid(loose):loose.queue_free())
	# Two small physical fragments; the main assembly retains its collision.
	if kind in ["bench","crate","fence"] and debris.size()<18:
		for j in 2:fragment(dir,j)
	return true

func fragment(dir,j):
	var shard=RigidBody3D.new()
	shard.add_to_group("world_debris")
	shard.mass=.4
	shard.collision_layer=0
	shard.collision_mask=1
	var dims=Vector3(.12,.08,.28+float(j)*.12)
	var mesh=MeshInstance3D.new()
	mesh.mesh=BoxMesh.new()
	mesh.mesh.size=dims
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color("635344" if kind!="fence" else "424957")
	mesh.material_override=mat
	shard.add_child(mesh)
	var col=CollisionShape3D.new()
	col.shape=BoxShape3D.new()
	col.shape.size=dims
	shard.add_child(col)
	get_parent().add_child.call_deferred(shard)
	shard.position=position+Vector3.UP*.2+Vector3.RIGHT*(j-.5)*.24
	shard.linear_velocity=dir.normalized()*1.8+Vector3(j-.5,1.8,.4)
	shard.angular_velocity=Vector3(3.,-2.,4.)
	get_tree().create_timer(12.,false).timeout.connect(func():
		if is_instance_valid(shard):shard.queue_free())
