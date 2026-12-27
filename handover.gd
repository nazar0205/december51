extends Node3D
# Poses and paths are expressed in the stopped vehicle's local frame.
const DURATION=2.26
var rider=preload("res://resident.gd").new()
var released=false
var elapsed=0.
var actor
var angle=0.
var clearance
var reach_error=0.
var hand_samples=0
var previous=0.
var resistance=0.
var struggle=0.

func setup(d,index):
	process_mode=Node.PROCESS_MODE_PAUSABLE
	transform=d.car.transform
	angle=rotation.y
	resistance=float(index%3) * .5
	add_child(rider)
	rider.outfit(20+index,d.scene.street)
	rider.fear=.86
	actor=rider.get_child(0)
	rider.get_child(1).hide()
	clearance=PhysicsRayQueryParameters3D.new()
	clearance.collision_mask=13
	set_physics_process(false)
	pose(0.)

func pose(t):
	var swivel=smoothstep(.43,1.08,t)
	var drag=smoothstep(.91,1.59,t)
	var slide=smoothstep(1.33,1.87,t)
	var fold=sin(PI*smoothstep(.76,1.68,t))
	var brace=sin(PI*smoothstep(.55,1.14,t))*resistance
	var stumble=sin(PI*smoothstep(1.49,2.16,t))
	var lift=smoothstep(1.11,1.71,t)
	var start=Vector3(-.355,-.22,-.02)
	rider.position=start+Vector3(-.46*swivel-.85*drag-.52*slide,.22*lift-.01*fold-.21*stumble,.11*swivel+.34*drag+1.24*slide)
	rider.rotation.y=1.42*swivel+.93*drag-1.35*slide
	actor.scale=Vector3.ONE*(.90+.10*lift)
	rider.get_child(1).visible=lift>.9
	rider.sk.set_bone_pose_position(rider.bones.Hips,Vector3(0,.945,0))
	rider.pose("Chest",.16+.55*fold+.42*stumble-.21*drag,-.26*swivel+.33*slide,.24*stumble)
	rider.pose("Head",-.08-.24*fold+.22*stumble,.66*smoothstep(.08,.51,t)-.53*swivel-.55*slide)
	rider.fabric.set_shader_parameter("expression",Vector2(.6*fold,.85))
	for k in 2:
		var suffix=["L","R"][k]
		var sign_side=1.-2.*k
		var plant=smoothstep(1.07+.24*k,1.54+.24*k,t)
		var knee=1.28*(1.-plant)+stumble*(.91-.33*sign_side)
		var thigh=-1.42*(1.-plant)-.48*fold-.56*stumble*sign_side
		rider.pose("Thigh"+suffix,thigh,.13*fold*sign_side,.13*stumble*sign_side)
		rider.pose("Shin"+suffix,knee)
		rider.pose("Foot"+suffix,-.57*(knee+thigh))
		rider.pose("Tail"+suffix,.74*thigh)
		rider.pose("Arm"+suffix,-.96+.77*drag-.47*fold-.34*brace,0,sign_side*(.19+.57*fold+.99*stumble))
		rider.pose("Elbow"+suffix,-.51-.79*swivel+.97*drag-.55*brace)

func play(d,t,dt):
	var p=d.p
	var car=d.car
	var opening=smoothstep(.17,.61,t)
	var flinch=sin(PI*smoothstep(.54,.87,t))
	var grab=smoothstep(.56,.97,t)
	var pull=smoothstep(1.,1.54,t)
	var clear=smoothstep(1.47,2.21,t)
	var effort=sin(PI*smoothstep(.73,1.43,t))
	var door=car.shell.get_node("DoorL")
	struggle=resistance*sin(PI*smoothstep(.45,1.06,t))
	opening*=1.-.21*struggle
	door.rotation.y=-1.18*opening-.055*flinch+.05*clear
	car.glazing.tint.set_shader_parameter("doors",Vector2(door.rotation.y,0))
	pose(t)
	var before=p.position
	var local=Vector3(-1.67+.52*grab-.61*pull,.01,.07+.54*opening-.45*grab+.74*pull)
	actor.position.y=.065*effort
	p.model.position.y=-.12*(grab-clear)
	local=local.lerp(Vector3(-1.67,.01,.07),clear)
	p.position=to_global(local)
	p.model.rotation.y=rotate_toward(p.model.rotation.y,angle-1.12+.43*grab-.86*pull+.79*clear,dt*8.)
	var travel=before.distance_to(p.position)
	p.motion.tick(dt,Vector2(0,travel/dt),0.,travel)
	var sk=p.skeleton
	var lean=.21*opening+.5*effort-.32*pull+.11*clear
	sk.set_bone_pose_rotation(sk.find_bone("Chest"),Quaternion.from_euler(Vector3(lean,.37*grab-.75*pull+.38*clear,-.17*effort)))
	sk.set_bone_pose_rotation(sk.find_bone("Head"),Quaternion.from_euler(Vector3(.19-.22*effort,-.32+.58*pull,0)))
	var grip=smoothstep(.74,1.05,t)*(1.-smoothstep(1.34,1.59,t))
	var handle=door.to_global(Vector3(-.06,.935,.91))
	for i in 2:
		var bone=rider.bones.ArmL if i==0 else rider.bones.ArmR
		var shoulder=rider.sk.to_global(rider.sk.get_bone_global_pose(bone).origin)
		var socket=shoulder.lerp(rider.sk.to_global(rider.sk.get_bone_global_pose(rider.bones.Chest).origin),.23)
		if i==0 and struggle>.12:rider.pose("ArmL",-.92-.65*struggle,0,.32)
		var weight=grip
		if i==1:
			weight=maxf(weight,smoothstep(.01,.17,t)*(1.-smoothstep(.59,.87,t)))
			socket=handle.lerp(socket,smoothstep(.56,.85,t))
		d.reach(i,socket,weight)
		if grip>.96:
			hand_samples+=1
			reach_error+=sk.to_global(sk.get_bone_global_pose(p.feet.legs[i][6]).origin).distance_to(socket)
	var cue=[.17,.92,1.46,1.73]
	for i in cue.size():
		if previous<cue[i] and t>=cue[i]:
			car.sound([preload("res://audio/latch.wav"),preload("res://audio/shift.wav"),preload("res://audio/heel.wav"),preload("res://audio/slush.wav")][i],-7.)
	previous=t
	var arc=smoothstep(.15,1.84,t)
	var camera=p.arm.get_child(0)
	var blend=1.-exp(-dt*8.)
	p.pivot.rotation.y=lerp_angle(p.pivot.rotation.y,angle-.59-.6*arc,blend)
	p.pivot.rotation.x=lerpf(p.pivot.rotation.x,-.13-.09*pull,blend)
	p.pivot.position.y=lerpf(p.pivot.position.y,1.18-.17*effort,blend)
	p.arm.spring_length=lerpf(p.arm.spring_length,3.8-.64*effort+.27*clear,blend)
	camera.fov=lerpf(camera.fov,45.+6.*effort,blend)
	if t>=DURATION:
		released=true
		set_physics_process(true)

func _physics_process(dt):
	elapsed+=dt
	var speed=smoothstep(.12,.77,elapsed)*2.65
	var dir=Vector3(-.19,0,.98)
	clearance.from=rider.global_position+Vector3.UP*.8
	clearance.to=clearance.from+global_basis*dir*.76
	if not get_world_3d().direct_space_state.intersect_ray(clearance).is_empty():speed=0.
	rider.position+=dir*speed*dt
	rider.rotation.y=rotate_toward(rider.rotation.y,2.95,dt*4.2)
	rider.animate(dt,speed,.75*(1.-smoothstep(.3,1.4,elapsed)),elapsed,2.)
	if elapsed>7.:queue_free()
