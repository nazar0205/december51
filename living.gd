extends Node3D
signal conversation(where:Vector3)
var daylight=.35
var storm=0.
var talks=0
var turns=0
var panics=0
var detours=0
var busy_rigs=0
var free_rigs=[]
const MAX_RIGS=3
var private_car
const CURB=5.28
const CORNER=8.38
const END=41.
var junction=preload("res://junction.gd").new()
var traffic=preload("res://traffic.gd").new()
var walkers:Array[Walker]=[]
var player:CharacterBody3D
var time=0.
var frame=0
var crossings=0
var reactions=0
var visits=0
var evasions=0
var radius=44.
var steps=[]
var step_slot=0
var last_step=-1.
var count=20

const Resident=preload("res://resident.gd")
class Walker:
	var engaged=false
	var hp=100
	var wound=0.
	var death=0.
	var merchant=false
	var visual:Resident
	var line:int
	var index:int
	var axis:Vector3
	var lateral:Vector3
	var sign_dir:float
	var s:float
	var lane:float
	var pace:float
	var speed:=0.
	var shift:=0.
	var look:=0.
	var wait:=0.
	var visit:=0.
	var in_road:=false
	var reacting:=false
	var next_step:=.4
	var clearance:=100.
	var leader=-1
	var blocked_corner:=false
	var recovery:=0.
	var impulse=Vector3.ZERO
	var fall:=0.
	var push:=0.
	var hits:=0
	var style=0 # commuter, shopper, neighbour, stroller
	var goal:=41.
	var decision:=false
	var partner=-1
	var cooldown:=0.
	var fear:=0.
	var obstacle:=0.
	var rig
	var random=RandomNumberGenerator.new()
	var probe=PhysicsRayQueryParameters3D.new()

func setup(street,p):
	process_mode=Node.PROCESS_MODE_PAUSABLE
	player=p
	add_child(junction)
	add_child(traffic)
	traffic.setup(street,p,junction)
	for i in 3:
		var step=AudioStreamPlayer3D.new()
		step.stream=preload("res://audio/slush.wav")
		step.unit_size=2.
		step.volume_db=-18.
		step.max_distance=9.
		add_child(step)
		steps.append(step)
	for i in count:
		var w=Walker.new()
		w.index=i
		w.random.seed=195107+i*119
		w.style=(i/4+i)%4
		w.probe.collision_mask=1
		w.goal=w.random.randf_range(32.,END)
		w.line=i%4
		w.axis=Vector3.BACK if w.line<2 else Vector3.RIGHT
		w.lateral=Vector3.RIGHT if w.line<2 else Vector3.BACK
		w.lane=6.56 if i%2==0 else -6.56
		w.s=[9.4,-12.,24.,-30.,37.][i/4]*(-1. if i%2 else 1.)+(.8 if w.line>=2 else 0.)
		w.sign_dir=-signf(w.s) if i<12 else signf(w.s)
		w.pace=[1.54,1.19,1.27,1.04][w.style]+w.random.randf_range(-.07,.08)
		w.visit=3.+i%9
		# Two neighbours approach one another near the shop at the opening.
		if i==8:w.s=18.
		if i==4:
			w.s=13.
			w.sign_dir=1.
		w.visual=preload("res://resident.gd").new()
		add_child(w.visual)
		w.visual.outfit(i,street)
		w.visual.position=point(w)
		var heading=w.axis*w.sign_dir
		w.visual.rotation.y=atan2(-heading.x,-heading.z)
		walkers.append(w)

func quality(level):
	radius=[24.,32.,41.,51.][level]
	traffic.distance_limit=[38.,48.,61.,74.][level]
	traffic.motor_range=[14.,17.,21.,25.][level]

func point(w:Walker)->Vector3:
	return w.axis*w.s+w.lateral*(w.lane+w.sign_dir*.29+w.shift)

func crossing():
	for w in walkers:
		if w.hp>0 and w.in_road:return true
	return false

func leave_chat(w:Walker):
	if w.partner<0:return
	var other=walkers[w.partner]
	other.partner=-1
	other.wait=0.
	w.partner=-1
	w.wait=0.

func frighten(w:Walker,duration):
	if w.fear<=0.:panics+=1
	w.fear=maxf(w.fear,duration)
	leave_chat(w)
	w.wait=0.

func chat(w:Walker,other):
	w.partner=other.index
	other.partner=w.index
	w.wait=w.random.randf_range(2.6,4.7)
	other.wait=w.wait
	w.cooldown=23.
	other.cooldown=23.
	talks+=1
	conversation.emit((other.visual.position+w.visual.position)*.5)

# Each corner connects both sidewalks. Pick a shop on the adjacent street,
# or stay in this lane and use the crosswalk at the next pedestrian phase.
func choose_route(w:Walker):
	w.decision=true
	if w.style==0 or (w.style!=2 and w.random.randf()>.42+.32*daylight):return
	var new_s=w.visual.position.dot(w.lateral)
	var new_dir=signf(new_s)
	var new_lane=signf(w.s)*6.56
	var id=(2 if w.line<2 else 0)+(1 if new_lane<0. else 0)
	for other in walkers:
		if other.hp>0 and other!=w and other.line==id and absf(other.s-new_s)<1.17:return
	var prev=w.axis
	w.axis=w.lateral
	w.lateral=prev
	w.line=id
	w.lane=new_lane
	w.shift=w.s-new_lane-new_dir*.29
	w.s=new_s
	w.sign_dir=new_dir
	w.goal=w.random.randf_range(19.,END)
	w.clearance=100.
	w.leader=-1
	w.blocked_corner=false
	turns+=1

func avoid_obstacle(w:Walker,direction):
	w.obstacle=0.
	var space=get_world_3d().direct_space_state
	var base=w.visual.position+Vector3.UP*.75
	w.probe.from=base
	w.probe.to=base+direction*1.35
	if space.intersect_ray(w.probe).is_empty():return
	for side in [1.,-1.]:
		var move=w.lateral*(side*.66*w.sign_dir-w.shift)
		w.probe.from=base+move
		w.probe.to=base+move+direction*1.65
		if space.intersect_ray(w.probe).is_empty():
			w.obstacle=side*.66*w.sign_dir
			detours+=1
			return
	w.clearance=0.
	if w.s*w.sign_dir>11.:w.goal=absf(w.s)

func think(w:Walker):
	var gap=player.position-w.visual.position
	var direction=w.sign_dir*w.axis
	var ahead=gap.dot(direction)
	var near=gap.length_squared()<7.3
	if near and not w.reacting:reactions+=1
	w.reacting=near
	w.look=0.
	if near:
		w.look=clampf(atan2(-gap.dot(direction.cross(Vector3.UP)),maxf(.22,ahead)),-.84,.84)
	elif w.wait>0.:
		w.look=signf(w.lane)*signf(w.axis.z-w.axis.x)*w.sign_dir*.69
	w.clearance=100.
	w.leader=-1
	w.blocked_corner=false
	if absf(w.s)>9. and w.visual.visible:avoid_obstacle(w,direction)
	else:w.obstacle=0.
	for other in walkers:
		if other==w or other.hp==0 or other.engaged or other.recovery>0.:continue
		if other.line==w.line:
			var diff=(other.s-w.s)*w.sign_dir
			if diff>.76 and diff<1.38 and other.sign_dir!=w.sign_dir and w.style!=0 and other.style!=0 and absf(w.s)>12. and absf(w.s)<38. and w.cooldown<=0. and other.cooldown<=0. and w.wait<=0. and other.wait<=0. and w.fear<=0. and other.fear<=0. and storm<.76:
				chat(w,other)
			if diff>0. and other.sign_dir==w.sign_dir:
				if diff-.94<w.clearance:
					w.clearance=diff-.94
					w.leader=other.index
				# Keep the path across the corner clear for the other sidewalk.
				if w.s*w.sign_dir< -7.6 and other.s*w.sign_dir< -5. and other.s*w.sign_dir> -8.:
					w.clearance=minf(w.clearance,-8.07-w.s*w.sign_dir)
		elif absf(absf(w.s)-6.56)<2.7 and other.line/2!=w.line/2:
			var approach=(other.visual.position-w.visual.position).dot(direction)
			var theirs=(w.visual.position-other.visual.position).dot(other.axis*other.sign_dir)
			# Yield to someone already crossing the same corner. Use index for ties.
			if approach>0. and approach<1.6 and absf(theirs)<1.32:
				if theirs<.42 or approach>theirs+.14 or (absf(approach-theirs)<=.14 and w.index>other.index):
					w.blocked_corner=true

func car_contacts(before,car):
	# A swept bumper in car space. The same contact cannot fire again while the person is down.
	var speed=car.velocity.length()
	if speed<.4:return 0
	var inverse=car.basis.transposed()
	var motion=inverse*(car.position-before)
	var count_hits:=0
	for w in walkers:
		if w.hp==0 or w.recovery>0. or w.visual.position.distance_squared_to(car.position)>12.:continue
		var point=inverse*(w.visual.position-before)
		var t=clampf(point.dot(motion)/maxf(.000001,motion.length_squared()),0.,1.)
		var local=point-motion*t
		if absf(local.x)>1.24 or absf(local.z)>2.7:continue
		if point.dot(motion)<0. and absf(point.z)>2.44:continue
		w.hits+=1
		count_hits+=1
		w.push=1. if local.x>=0. else -1.
		w.fall=smoothstep(1.3,4.4,speed)
		w.recovery=.92+2.55*w.fall
		w.impulse=car.velocity.normalized()*minf(4.5,speed*.73)+car.basis.x*w.push*(1.9+w.fall*2.)
		w.speed=0.
		w.wait=0.
		w.visual.next_pose=0.
		leave_chat(w)
		if w.fall>.54 and busy_rigs<MAX_RIGS and w.visual.position.distance_squared_to(player.position)<256.:
			w.rig=preload("res://impact_rig.gd").new() if free_rigs.is_empty() else free_rigs.pop_back()
			w.rig.start(w.visual,w.impulse)
			busy_rigs+=1
		for witness in walkers:
			if witness.hp>0 and witness!=w and witness.recovery<=0. and witness.visual.position.distance_squared_to(w.visual.position)<81.:
				frighten(witness,witness.random.randf_range(2.,4.6))
		# Transfer a limited impulse. No brake or steering override.
		car.velocity*=1.-.048*w.fall
	if count_hits:car.sound(preload("res://audio/latch.wav"),-12.)
	return count_hits

func recover(w:Walker,dt):
	var age=.92+2.55*w.fall-w.recovery
	var root=w.visual
	var amount=smoothstep(0.,.39,age)*smoothstep(0.,.86,w.recovery)
	if w.rig!=null:
		var n=maxi(1,ceili(dt*60.))
		for k in n:w.rig.advance(dt/n)
	elif age<.95:
		var step=w.impulse*dt
		var start=root.position+Vector3.UP*.56
		var q=PhysicsRayQueryParameters3D.create(start,start+step.normalized()*(step.length()+.28),1)
		if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():w.impulse=Vector3.ZERO
		else:root.position+=step
		w.impulse*=exp(-2.95*dt)
	root.visible=root.position.distance_squared_to(player.position)<radius*radius
	if w.rig!=null:
		root.fall_pose(0.,0.,w.push)
		w.rig.pose(smoothstep(0.,.92,w.recovery))
	else:root.fall_pose(amount,w.fall,w.push)
	if w.recovery<.85 and private_car!=null:
		var local=private_car.to_local(root.position)
		if absf(local.x)<1.42 and absf(local.z)<2.9:return
	w.recovery=maxf(0.,w.recovery-dt)
	if w.recovery==0.:
		if w.rig!=null:
			w.rig.actor=null
			free_rigs.append(w.rig)
			w.rig=null
			busy_rigs-=1
		root.fall_pose(0.,0.,w.push)
		w.s=clampf(root.position.dot(w.axis),-END,END)
		w.shift=root.position.dot(w.lateral)-w.lane-w.sign_dir*.29
		w.in_road=absf(w.s)<CURB
		w.visual.next_pose=0.
		w.clearance=100.
		w.blocked_corner=false

func settle(w,dt):
	var root=w.visual
	if not w.merchant:root.visible=root.position.distance_squared_to(player.position)<radius*radius
	if w.death>=1.86:return
	w.death+=dt
	if w.rig:
		w.rig.advance(dt)
		w.rig.pose(smoothstep(0.,.14,w.death))
		if w.death>=1.86:
			w.rig.actor=null
			free_rigs.append(w.rig)
			w.rig=null
			busy_rigs-=1
	else:
		var t=smoothstep(0.,.93,w.death)
		root.fall_pose(smoothstep(0.,.54,w.death),t,w.push)

func injury(w,dt):
	w.wound=maxf(0.,w.wound-dt)
	var root=w.visual
	if not root.visible:return
	# The shoulders take the impact first. The head follows as the arm
	# closes over the injured side. Keep the live gait on the lower body.
	var t=1.-w.wound/.55
	var jerk=smoothstep(.0,.18,t)*(1.-smoothstep(.18,.69,t))
	var brace=smoothstep(.18,.77,t)
	var limp=sin(root.phase*TAU)*root.weight
	var bend=.095+.0013*(100-w.hp)
	root.pose("Chest",bend+.078*limp-.39*jerk,.28*jerk*w.push,(.056+.056*brace)*w.push)
	root.pose("Head",.065-.32*jerk,.128*w.push*jerk,-.091*w.push*brace)
	var side="R" if w.push>0 else "L"
	root.pose("Arm"+side,-.31-.23*brace-.17*jerk,.45*w.push*brace)
	root.pose("Elbow"+side,-.75-.76*brace)

func walk(w:Walker,dt:float):
	if w.hp==0:
		settle(w,dt)
		return
	if w.engaged and w.recovery<=0.:return
	if w.recovery>0.:
		recover(w,dt)
		return
	var dist=w.visual.position.distance_to(player.position)
	w.cooldown=maxf(0.,w.cooldown-dt)
	w.fear=maxf(0.,w.fear-dt)
	if w.partner>=0 and (w.wait<=0. or storm>.76):leave_chat(w)
	var interval=5 if dist<16. or absf(w.s)<10. else (10 if dist<radius else 17)
	if frame%interval==w.index%interval or frame==1:think(w)
	var target=w.pace*(1.+.21*storm+.09*(1.-daylight))
	var shift=w.obstacle
	var progress=w.s*w.sign_dir
	if not w.decision and not w.in_road and progress>=-6.92 and progress< -6.55 and w.fear<=0.:
		choose_route(w)
		progress=w.s*w.sign_dir
	if w.in_road:
		# A walker on the crossing may catch a queue still clearing the exit.
		target=clampf(w.clearance*3.,0.,1.66)
		if progress>=CURB:
			w.in_road=false
			crossings+=1
	elif progress>=w.goal:
		w.speed=0.
		for other in walkers:
			if other.hp>0 and other!=w and other.line==w.line and other.sign_dir!=w.sign_dir and absf(other.s-w.s)<1.12:
				return
		w.shift+=.58*w.sign_dir
		w.sign_dir=-w.sign_dir
		leave_chat(w)
		w.wait=.62+w.style*.21
		w.decision=false
		w.goal=w.random.randf_range(23.+6.*daylight,END)
		w.clearance=100.
		progress=-progress
	elif progress< -CURB and progress> -CORNER:
		if junction.stage!=junction.WALK:
			target=minf(target,maxf(0.,(-CURB-progress)*3.))
			w.look=.48*sin(time*2.6+w.index)
	elif absf(w.s)>10.:
		w.visit-=dt if w.partner<0 and w.fear<=0. else 0.
		if w.visit<=0.:
			w.wait=(.74+.61*w.style)*(1.-storm*.64)
			w.visit=w.random.randf_range(11.,19.)+5.*(1.-daylight)
			visits+=1
	if w.fear>0. and (progress< -10. or progress>8.):target=3.38
	if not w.in_road:
		w.wait=maxf(0.,w.wait-dt)
		if w.wait>0. or w.blocked_corner:target=0.
		target=minf(target,maxf(0.,w.clearance*2.))
	if w.reacting:
		var rel=player.position-w.visual.position
		var forward=rel.dot(w.axis)*w.sign_dir
		var side=rel.dot(w.lateral)
		if forward>-.6 and absf(side+w.shift)<.88 and absf(absf(w.s)-6.56)>1.65:
			shift=.48*w.sign_dir
			if not w.in_road and forward>0. and forward<1.38 and absf(side)<.62:target=0.
		elif not w.in_road and forward>0. and forward<1.22 and absf(side)<.63:
			target=0.
	var urgency=1.65
	if private_car!=null and private_car.occupied and dist<13.:
		var rel=w.visual.position-private_car.position
		var forward=-private_car.basis.z
		if private_car.velocity.dot(forward)<0:forward=-forward
		var ahead=rel.dot(forward)
		var across=rel.dot(private_car.basis.x)
		if ahead> -2.35 and ahead<3.6+private_car.velocity.length()*.9 and absf(across)<1.87:
			evasions+=1
			if private_car.velocity.length_squared()>4.:frighten(w,2.1)
			urgency=3.45
			if absf(w.axis.dot(forward))>.6:
				shift=1.35*(1. if rel.dot(w.lateral)>=0 else -1.)
				target=maxf(1.7,target)
			elif rel.dot(w.axis)*w.sign_dir>0.:
				target=2.84
			elif not w.in_road:target=0.
	if w.hp<100:
		target*=.69+.14*cos(TAU*w.visual.phase)
		if w.wound>.25:target=0.
	w.shift=move_toward(w.shift,shift,dt*urgency)
	w.speed=move_toward(w.speed,target,dt*4.3)
	var travel=w.speed*dt
	if not w.in_road and w.blocked_corner:travel=0.
	if w.leader>=0:
		var ahead=walkers[w.leader]
		if ahead.hp>0 and ahead.line==w.line and ahead.sign_dir==w.sign_dir and ahead.recovery<=0.:
			var gap=(ahead.s-w.s)*w.sign_dir
			if gap>0.:travel=minf(travel,maxf(0.,gap-.61))
	if not w.in_road and progress<=-CURB and progress+travel> -CURB:
		if junction.stage==junction.WALK:w.in_road=true
		else:
			travel=maxf(0.,-CURB-progress)
			w.speed=0.
	w.s+=travel*w.sign_dir
	w.visual.position=point(w)
	if w.visual.visible!=(dist<radius):w.visual.visible=dist<radius
	if not w.visual.visible:return
	var heading=w.axis*w.sign_dir
	var angle=atan2(-heading.x,-heading.z)
	if w.wait>.2 and absf(w.s)<END:angle+=w.look*.74
	if w.partner>=0:
		var face=walkers[w.partner].visual.position-w.visual.position
		angle=atan2(-face.x,-face.z)
		w.look=.15*sin(time*2.7+w.index)
	w.visual.rotation.y=rotate_toward(w.visual.rotation.y,angle,dt*4.)
	if w.visual.visible:
		w.visual.speaking=float(w.partner>=0 and (int(time*1.4)%2==0)==(w.partner>w.index))
		w.visual.cold=storm
		w.visual.fear=minf(1.,w.fear)
		w.visual.animate(dt,w.speed,w.look,time,dist)
		if w.hp<100 and (w.wound>0. or dist<14. or frame%4==w.index%4):injury(w,dt)
	w.next_step-=travel
	if w.next_step<=0.:
		w.next_step+=.685*w.visual.height
		if dist<8. and time-last_step>.17:
			last_step=time
			var foot=steps[step_slot]
			step_slot=(step_slot+1)%steps.size()
			foot.position=w.visual.position
			foot.pitch_scale=.88+.05*(w.index%6)
			if traffic.audio_on:foot.play()

func _physics_process(dt):
	time+=dt
	frame+=1
	junction.advance(dt,traffic.occupied(),crossing())
	traffic.drive(dt)
	for w in walkers:walk(w,dt)

func hush():
	traffic.hush()
	for s in steps:s.stop()

func _exit_tree():
	for s in steps:s.stop()
