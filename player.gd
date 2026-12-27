extends CharacterBody3D
var pivot=Node3D.new()
var arm=SpringArm3D.new()
var model=Node3D.new()
var move=Vector2.ZERO
var sprint=false
var dash=false
var stance=false
var slip=Vector3.ZERO
var immobilized=false
var steam=CPUParticles3D.new()
var feet
var camera_distance=4.2
signal footfall(pos,yaw)
var sensitivity=1.0
var pending=Vector2.ZERO
var motion=preload("res://locomotion.gd").new()
var actor=preload("res://hero/Arthur.glb").instantiate()
var skeleton:Skeleton3D

func equip(slot:String,enabled:bool):
	if slot in ["Fedora","Overcoat","Boots","Trousers"]:
		skeleton.get_node(slot).visible=enabled

func _ready():
	collision_layer=2
	collision_mask=13
	var col=CollisionShape3D.new()
	col.shape=CapsuleShape3D.new()
	col.shape.radius=.34
	col.shape.height=1.88
	col.position.y=.94
	add_child(col)
	add_child(model)
	model.add_child(actor)
	actor.rotation.y=PI
	skeleton=actor.get_node("Ashford/Skeleton3D")
	dress()
	add_child(motion)
	motion.build(actor)
	feet=preload("res://footwork.gd").new(skeleton)
	steam.position=Vector3(0,1.62,-.195)
	steam.amount=14
	steam.lifetime=1.9
	steam.explosiveness=.72
	steam.gravity=Vector3(.12,.33,-.57)
	steam.mesh=SphereMesh.new()
	steam.mesh.radial_segments=6
	steam.mesh.rings=3
	steam.scale_amount_min=.05
	steam.scale_amount_max=.18
	var mist=StandardMaterial3D.new()
	mist.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mist.albedo_color=Color(1,1,1,.08)
	steam.mesh.material=mist
	model.add_child(steam)
	add_child(pivot)
	pivot.position.y=1.62
	pivot.rotation.x=-.14
	pivot.add_child(arm)
	arm.spring_length=4.2
	arm.collision_mask=13
	arm.margin=.16
	var camera=Camera3D.new()
	camera.near=.08
	camera.fov=44
	camera.h_offset=.32
	arm.shape=SphereShape3D.new()
	arm.shape.radius=.42
	arm.add_child(camera)

func look(delta):
	pending+=delta*sensitivity

func rotate_camera(dt):
	var delta=pending*(1-exp(-22*dt))
	pending-=delta
	pivot.rotation.y-=delta.x*.004
	pivot.rotation.x=clampf(pivot.rotation.x-delta.y*.004,-1.05,.48)

func _physics_process(dt):
	rotate_camera(dt)
	var axis=move+Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	axis=axis.limit_length()
	var dir=Vector3(axis.x,0,axis.y).rotated(Vector3.UP,pivot.rotation.y)
	# The camera only defines the input frame. Releasing the stick locks heading.
	var heading=model.rotation.y
	var wanted_speed=0.0
	if stance:
		model.rotation.y=rotate_toward(heading,pivot.rotation.y,dt*13.)
	elif axis.length()>.065:
		var target=atan2(-dir.x,-dir.z)
		var gap=angle_difference(heading,target)
		var limit=minf(11.0,absf(gap)*18.0)*dt
		model.rotation.y=rotate_toward(heading,target,limit)
		var remaining=absf(angle_difference(model.rotation.y,target))
		var pace=7.4 if dash or Input.is_key_pressed(KEY_CTRL) else (6.0 if sprint or Input.is_key_pressed(KEY_SHIFT) else 3.0)
		wanted_speed=pace*axis.length()*(1.-smoothstep(.10,.99,remaining))
	var forward=-model.basis.z
	var speed=maxf(velocity.dot(forward),0.)
	speed=move_toward(speed,wanted_speed,dt*(38. if speed>wanted_speed else 31.))
	velocity=forward*speed+Vector3.UP*(velocity.y-20*dt)
	if stance:
		var step=dir*(6. if sprint else 3.)+slip
		velocity=velocity.y*Vector3.UP+step
	if immobilized:velocity=Vector3.UP*velocity.y
	var before=position
	move_and_slide()
	var travel=(position-before).slide(Vector3.UP).length()
	var yaw_rate=angle_difference(heading,model.rotation.y)/dt
	var impact=motion.tick(dt,Vector2(velocity.dot(model.basis.x),velocity.dot(forward)).limit_length(travel/dt) if stance else Vector2(0,travel/dt),yaw_rate,travel)
	feet.apply(dt,motion.cycle,travel/dt,motion.stride,yaw_rate,is_on_floor(),impact)
	if feet.contact_side>=0:
		footfall.emit(feet.contact_point,model.rotation.y)
	var camera=arm.get_child(0)
	var distance=arm.get_hit_length()
	camera_distance=minf(distance,lerpf(camera_distance,distance,1.-exp(-9.*dt)))
	camera.position.z=camera_distance
	camera.h_offset=.32*smoothstep(.32,1.82,camera_distance)
	camera.fov=lerpf(camera.fov,44.+smoothstep(3.,7.4,travel/dt)*5.,1.-exp(-5.*dt))

func dress():
	var cloth={"Overcoat":"453e39","Trousers":"302f31","Fedora":"322e31","Boots":"522e23"}
	for part in skeleton.get_children():
		for i in part.mesh.get_surface_count():
			var source=part.mesh.surface_get_material(i)
			if source.resource_name in ["Herringbone","Cordovan"] or (part.name=="Trousers" and source.resource_name=="Flannel"):
				var fabric=ShaderMaterial.new()
				fabric.shader=preload("res://cloth.gdshader")
				fabric.set_shader_parameter("weave",preload("res://hero/twill.png"))
				fabric.set_shader_parameter("pigment",Color(cloth[String(part.name)]))
				fabric.set_shader_parameter("leather",float(part.name=="Boots"))
				part.set_surface_override_material(i,fabric)
			elif source.resource_name=="Aksel":
				var skin=source.duplicate()
				skin.roughness=.72
				skin.normal_scale=.82
				skin.albedo_color=Color("f6e5dc")
				part.set_surface_override_material(i,skin)
