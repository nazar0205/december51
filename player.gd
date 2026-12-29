extends CharacterBody3D
var pivot=Node3D.new()
var arm=SpringArm3D.new()
var model=Node3D.new()
var move=Vector2.ZERO
var angular=0.
var moving_age=0.
var braking_age=0.
var sprint=false
var dash=false
var stance=false
var slip=Vector3.ZERO
var immobilized=false
var steam=CPUParticles3D.new()
var feet
var knit=ShaderMaterial.new()
var scarf=Vector2.ZERO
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
	var trim=MeshInstance3D.new()
	trim.name="WinterTailoring"
	trim.mesh=preload("res://tailor107.gd").get_mesh(5)
	trim.skin=skeleton.get_node("Anatomy").skin
	knit.shader=preload("res://resident.gdshader")
	knit.set_shader_parameter("close_view",true)
	knit.set_shader_parameter("weave",preload("res://hero/twill.png"))
	knit.set_shader_parameter("complexion",preload("res://hero/Arthur_diffuse.jpg"))
	knit.set_shader_parameter("scarf",Color("862f27"))
	knit.set_shader_parameter("hair",Color("3b251f"))
	knit.set_shader_parameter("skin",Color("d79d75"))
	trim.material_override=knit
	trim.skeleton=NodePath("../..")
	skeleton.get_node("Anatomy").add_child(trim)
	add_child(motion)
	motion.build(actor)
	feet=preload("res://footwork.gd").new(skeleton)
	steam.position=Vector3(0,1.62,-.195)
	steam.amount=14
	steam.lifetime=1.9
	steam.explosiveness=.72
	steam.gravity=Vector3(.19,.21,-.57)
	steam.direction=Vector3(0,.05,-1)
	steam.initial_velocity_min=.19
	steam.initial_velocity_max=.34
	steam.spread=14.
	var fading=Gradient.new()
	fading.offsets=PackedFloat32Array([0.,.16,.41,1.])
	fading.colors=PackedColorArray([Color(1,1,1,.08),Color.WHITE,Color(1,1,1,.53),Color(1,1,1,0.)])
	steam.color_ramp=fading
	steam.mesh=SphereMesh.new()
	steam.mesh.radial_segments=6
	steam.mesh.rings=3
	steam.scale_amount_min=.05
	steam.scale_amount_max=.18
	var mist=StandardMaterial3D.new()
	mist.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mist.vertex_color_use_as_albedo=true
	mist.albedo_color=Color(.92,.96,1,.048)
	steam.mesh.material=mist
	model.add_child(steam)
	add_child(pivot)
	pivot.position.y=1.62
	pivot.rotation.x=-.14
	pivot.add_child(arm)
	arm.spring_length=4.2
	arm.collision_mask=29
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
	if stance or axis.length()>.065:
		var target=pivot.rotation.y if stance else atan2(-dir.x,-dir.z)
		var gap=angle_difference(heading,target)
		# Commit to one shoulder through the ambiguous half-turn.
		if absf(gap)>3.04 and absf(angular)>.1:gap=absf(gap)*signf(angular)
		var rate=minf(12. if stance else 10.8,minf(18.*absf(gap),sqrt(2.*89.*absf(gap))))
		angular=move_toward(angular,signf(gap)*rate,dt*102.)
		var step_angle=clampf(angular*dt,-absf(gap),absf(gap))
		model.rotation.y=heading+step_angle
		if absf(gap-step_angle)<.001:angular=0.
	else:angular=0.
	if not stance and axis.length()>.065:
		var remaining=absf(angle_difference(model.rotation.y,atan2(-dir.x,-dir.z)))
		var pace=7.4 if dash or Input.is_key_pressed(KEY_CTRL) else (6.0 if sprint or Input.is_key_pressed(KEY_SHIFT) else 3.0)
		wanted_speed=pace*axis.length()*(1.-smoothstep(.10,.99,remaining))
	var forward=-model.basis.z
	var speed=maxf(velocity.dot(forward),0.)
	moving_age=moving_age+dt if wanted_speed>.05 else 0.
	braking_age=braking_age+dt if wanted_speed<speed else 0.
	var stopping=braking_age>0.
	var ramp=smoothstep(0.,.079,braking_age if stopping else moving_age)
	var limit=(40. if stopping else 34.)*(.25+.75*ramp)
	# Ease the last part of the stop without a long low-speed slide.
	var error=absf(wanted_speed-speed)
	var brake_end=sqrt(2.*370.*error) if stopping else limit
	speed=move_toward(speed,wanted_speed,dt*minf(limit,brake_end))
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
	knit.set_shader_parameter("eyes",preload("res://tailor107.gd").eyes(feet.clock,51,feet.yaw_lag,0.))
	scarf=scarf.lerp(Vector2(.044*feet.yaw_lag+.009*sin(feet.clock*3.),.004*feet.last_speed+.01*sin(motion.cycle*TAU)),1.-exp(-9.*dt))
	knit.set_shader_parameter("drape",scarf)
	if feet.contact_side>=0:
		footfall.emit(feet.contact_point,model.rotation.y)
	var camera=arm.get_child(0)
	var distance=arm.get_hit_length()
	camera_distance=minf(distance,lerpf(camera_distance,distance,1.-exp(-9.*dt)))
	camera.position.z=camera_distance
	camera.h_offset=.32*smoothstep(.15,.83,camera_distance)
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
				var skin=ShaderMaterial.new()
				skin.shader=preload("res://skin123.gdshader")
				skin.set_shader_parameter("skin_color",source.albedo_texture)
				skin.set_shader_parameter("skin_normal",source.normal_texture)
				part.set_surface_override_material(i,skin)

func recolor(which):
	knit.set_shader_parameter("scarf",Color(["862f27","b88b49","315655"][which]))
	var part=skeleton.get_node("Overcoat")
	for i in part.mesh.get_surface_count():
		var mat=part.get_surface_override_material(i)
		if mat is ShaderMaterial and mat.shader==preload("res://cloth.gdshader"):
			mat.set_shader_parameter("pigment",Color(["453e39","243a4b","72563e"][which]))

