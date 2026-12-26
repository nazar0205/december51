extends Node3D
var private_car
const CURB=5.28
const CORNER=8.38
const END=41.
var junction=preload("res://junction.gd").new()
var traffic=preload("res://traffic.gd").new()
var walkers=[]
var player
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

class Walker:
	var visual
	var line:int
	var index:int
	var axis:Vector3
	var lateral:Vector3
	var sign_dir:float
	var s:float
	var lane:float
	var pace:float
	var speed=0.
	var shift=0.
	var look=0.
	var wait=0.
	var visit=0.
	var in_road=false
	var reacting=false
	var next_step=.4
	var clearance=100.
	var blocked_corner=false
	var recovery=0.
	var impulse=Vector3.ZERO
	var fall=0.
	var push=0.
	var hits=0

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
		w.line=i%4
		w.axis=Vector3.BACK if w.line<2 else Vector3.RIGHT
		w.lateral=Vector3.RIGHT if w.line<2 else Vector3.BACK
		w.lane=6.56 if i%2==0 else -6.56
		w.s=[9.4,-12.,24.,-30.,37.][i/4]*(-1. if i%2 else 1.)+(.8 if w.line>=2 else 0.)
		w.sign_dir=-signf(w.s) if i<12 else signf(w.s)
		w.pace=1.16+.065*((i*3)%7)
		w.visit=3.+i%9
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

func point(w):
	return w.axis*w.s+w.lateral*(w.lane+w.sign_dir*.29+w.shift)

func crossing():
	for w in walkers:
		if w.in_road:return true
	return false

func think(w):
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
	w.blocked_corner=false
	for other in walkers:
		if other==w or other.recovery>0.:continue
		if other.line==w.line:
			var diff=(other.s-w.s)*w.sign_dir
			if diff>0. and other.sign_dir==w.sign_dir:
				w.clearance=minf(w.clearance,diff-.94)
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
	var count_hits=0
	for w in walkers:
		if w.recovery>0. or w.visual.position.distance_squared_to(car.position)>12.:continue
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
		# Transfer a limited impulse. No brake or steering override.
		car.velocity*=1.-.048*w.fall
	if count_hits:car.sound(preload("res://audio/latch.wav"),-12.)
	return count_hits

func recover(w,dt):
	var age=.92+2.55*w.fall-w.recovery
	var root=w.visual
	var amount=smoothstep(0.,.39,age)*smoothstep(0.,.86,w.recovery)
	if age<.95:
		var step=w.impulse*dt
		var start=root.position+Vector3.UP*.56
		var q=PhysicsRayQueryParameters3D.create(start,start+step.normalized()*(step.length()+.28),1)
		if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():w.impulse=Vector3.ZERO
		else:root.position+=step
		w.impulse*=exp(-2.95*dt)
	root.visible=root.position.distance_squared_to(player.position)<radius*radius
	root.fall_pose(amount,w.fall,w.push)
	if w.recovery<.85 and private_car!=null:
		var local=private_car.to_local(root.position)
		if absf(local.x)<1.42 and absf(local.z)<2.9:return
	w.recovery=maxf(0.,w.recovery-dt)
	if w.recovery==0.:
		root.fall_pose(0.,0.,w.push)
		w.s=clampf(root.position.dot(w.axis),-END,END)
		w.shift=root.position.dot(w.lateral)-w.lane-w.sign_dir*.29
		w.in_road=absf(w.s)<CURB
		w.visual.next_pose=0.
		w.clearance=100.
		w.blocked_corner=false

func walk(w,dt):
	if w.recovery>0.:
		recover(w,dt)
		return
	var dist=w.visual.position.distance_to(player.position)
	if frame%5==w.index%5 or frame==1:think(w)
	var target=w.pace
	var shift=0.
	var progress=w.s*w.sign_dir
	if w.in_road:
		target=1.66
		if progress>=CURB:
			w.in_road=false
			crossings+=1
	elif progress>=END:
		w.speed=0.
		for other in walkers:
			if other!=w and other.line==w.line and other.sign_dir!=w.sign_dir and absf(other.s-w.s)<1.12:
				return
		w.shift+=.58*w.sign_dir
		w.sign_dir=-w.sign_dir
		w.wait=1.1
		w.clearance=100.
		progress=-progress
	elif progress< -CURB and progress> -CORNER:
		if junction.stage!=junction.WALK:
			target=minf(target,maxf(0.,(-CURB-progress)*3.))
			w.look=.48*sin(time*2.6+w.index)
	elif absf(w.s)>10.:
		w.visit-=dt
		if w.visit<=0.:
			w.wait=1.6+.47*(w.index%5)
			w.visit=13.+w.index%7
			visits+=1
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
			urgency=3.45
			if absf(w.axis.dot(forward))>.6:
				shift=1.35*(1. if rel.dot(w.lateral)>=0 else -1.)
				target=maxf(1.7,target)
			elif rel.dot(w.axis)*w.sign_dir>0.:
				target=2.84
			elif not w.in_road:target=0.
	w.shift=move_toward(w.shift,shift,dt*urgency)
	w.speed=move_toward(w.speed,target,dt*4.3)
	var travel=w.speed*dt
	if not w.in_road and w.blocked_corner:travel=0.
	if not w.in_road and progress<=-CURB and progress+travel> -CURB:
		if junction.stage==junction.WALK:w.in_road=true
		else:
			travel=maxf(0.,-CURB-progress)
			w.speed=0.
	w.s+=travel*w.sign_dir
	w.visual.position=point(w)
	w.visual.visible=dist<radius
	var heading=w.axis*w.sign_dir
	var angle=atan2(-heading.x,-heading.z)
	if w.wait>.2 and absf(w.s)<END:angle+=w.look*.74
	w.visual.rotation.y=rotate_toward(w.visual.rotation.y,angle,dt*4.)
	w.visual.animate(dt,w.speed,w.look,time,dist)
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
