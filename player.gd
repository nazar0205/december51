extends CharacterBody3D
var pivot=Node3D.new()
var arm=SpringArm3D.new()
var model=Node3D.new()
var move=Vector2.ZERO
var sprint=false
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
	add_child(motion)
	motion.build(actor)
	var steam=CPUParticles3D.new()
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
	arm.collision_mask=1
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
	if axis.length()>.065:
		var target=atan2(-dir.x,-dir.z)
		var gap=angle_difference(heading,target)
		var limit=minf(11.0,absf(gap)*18.0)*dt
		model.rotation.y=rotate_toward(heading,target,limit)
		var remaining=absf(angle_difference(model.rotation.y,target))
		var pace=6.0 if sprint or Input.is_key_pressed(KEY_SHIFT) else 3.0
		wanted_speed=pace*axis.length()*(1.-smoothstep(.10,.99,remaining))
	var forward=-model.basis.z
	var speed=maxf(velocity.dot(forward),0.)
	speed=move_toward(speed,wanted_speed,dt*(38. if speed>wanted_speed else 31.))
	velocity=forward*speed+Vector3.UP*(velocity.y-20*dt)
	var before=position
	move_and_slide()
	var travel=(position-before).slide(Vector3.UP).length()
	var yaw_rate=angle_difference(heading,model.rotation.y)/dt
	if motion.tick(dt,Vector2(0,travel/dt),yaw_rate,travel):
		footfall.emit(position,model.rotation.y)
