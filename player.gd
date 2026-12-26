extends CharacterBody3D
var pivot=Node3D.new()
var arm=SpringArm3D.new()
var model=Node3D.new()
var move=Vector2.ZERO
var sprint=false
signal footfall(pos,yaw)
var sensitivity=1.0
var pending=Vector2.ZERO
var distance=0.0
var gait=0.0
var phase=0.0
var limbs=[]

func part(p,s,c):
	var item=MeshInstance3D.new()
	item.mesh=CylinderMesh.new()
	item.mesh.radial_segments=12
	item.mesh.top_radius=.36 if s.y>.5 else .46
	item.mesh.height=1
	item.scale=s
	item.position=p
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(c)
	item.material_override=mat
	model.add_child(item)
	return item

func _ready():
	collision_layer=2
	var col=CollisionShape3D.new()
	col.shape=CapsuleShape3D.new()
	col.shape.radius=.34
	col.shape.height=1.88
	col.position.y=.94
	add_child(col)
	add_child(model)
	for i in [-1,1]:
		limbs.append(part(Vector3(i*.14,.42,0),Vector3(.22,.85,.25),"292736"))
		limbs.append(part(Vector3(i*.33,1.1,0),Vector3(.2,.72,.24),"403b39"))
	part(Vector3.UP*.98,Vector3(.72,1.08,.46),"403b39")
	part(Vector3.UP*1.5,Vector3(.48,.16,.46),"a03929")
	part(Vector3.UP*1.7,Vector3(.33,.32,.34),"bc8766")
	part(Vector3.UP*1.84,Vector3(.51,.05,.55),"201f26")
	part(Vector3.UP*1.92,Vector3(.36,.16,.39),"27252b")
	part(Vector3.UP*1.12,Vector3(.65,.069,.468),"231e21")
	part(Vector3.UP*1.44,Vector3(.65,.16,.46),"352e2b")
	for side in [-1,1]:
		part(Vector3(side*.139,.094,-.054),Vector3(.234,.185,.39),"19181c")
		part(Vector3(side*.333,.754,0),Vector3(.153,.2,.17),"272128")
		for y in [.87,1.02,1.22,1.34]:
			part(Vector3(side*.09,y,-.19),Vector3.ONE*.044,"caa363")
	var steam=CPUParticles3D.new()
	steam.position=Vector3(0,1.69,-.26)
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
	camera.fov=55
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
	var speed=6 if sprint or Input.is_key_pressed(KEY_SHIFT) else 3
	velocity=Vector3(dir.x*speed,velocity.y-20*dt,dir.z*speed)
	var before=position
	move_and_slide()
	var travel=Vector2(position.x-before.x,position.z-before.z).length()
	var stride=.82 if speed==3 else 1.17
	distance+=travel
	if distance>=stride:
		distance-=stride
		footfall.emit(position,model.rotation.y)
	gait=move_toward(gait,clampf(travel/dt/4.,0,1),dt*6)
	model.position.y=.012*sin(Time.get_ticks_msec()*.003)+abs(sin(phase))*.048*gait
	if axis.length()>.05:
		model.rotation.y=lerp_angle(model.rotation.y,atan2(-dir.x,-dir.z),minf(1,dt*13))
	phase+=travel*PI/stride
	for i in 4:
		var swing=sin(phase)*gait*(1 if i in [0,3] else -1)
		limbs[i].rotation.x=.44*swing
		limbs[i].position.z=-.16*swing
		var tip=model.get_child(11+int(i/2)*6+i%2)
		tip.position.z=limbs[i].position.z*2.0-(.06 if i%2==0 else 0.)
		tip.position.y=(.09 if i%2==0 else .75)+maxf(0,cos(phase)*(1 if i<2 else -1))*.13*gait
