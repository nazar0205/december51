extends Node3D
signal provoked(walker)
var meetings=0
var errands=0
var venues=[]
var reservations={}
var shoves=0
var replans=0
var ordered:Array[Walker]=[]
var priorities:Array[Callable]
signal conversation(where:Vector3)
var daylight:=.35
var storm:=0.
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
var junction:=preload("res://junction.gd").new()
var traffic:=preload("res://traffic.gd").new()
var extras:Array[Walker]=[]
var walkers:Array[Walker]=[]
var player:CharacterBody3D
var calendar
var time:=0.
var frame:=0
var crossings=0
var reactions=0
var visits=0
var evasions=0
var radius:=44.
var steps=[]
var step_slot=0
var last_step=-1.
var count=20

const Resident=preload("res://resident.gd")
class Walker:
	var sort_x:float
	var body:CharacterBody3D
	var hello=-10.
	var last_friend=-1
	var trust=0.
	var next_stop=10.
	var visit_at=null
	var route:=-1
	var deferred_time:=0.
	var leisure_until=0.
	var leisure_next=0.
	var leisure_kind=0
	var zone="body"
	var anger:=0.
	var contact_until:=0.
	var lean:=Vector3.ZERO
	var spin:=Vector3.ZERO
	var drift:=Vector3.ZERO
	var stalled:=0.
	var yield_car:=false
	var stride:=0.
	var bypass_until:=0.
	var bypass:=0.
	var avoid_until:=0.
	var escape_side:=1.
	var danger:=Vector3.ZERO
	var alert_until:=0.
	var intent:="walk"
	var engaged:=false
	var hp:=100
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
	var leader:=-1
	var blocked_corner:=false
	var recovery:=0.
	var impulse=Vector3.ZERO
	var fall:=0.
	var push:=0.
	var hits:=0
	var style:=0 # commuter, shopper, neighbour, stroller
	var destination="walk"
	var hunger:=0.
	var fatigue:=0.
	var goal:=41.
	var decision:=false
	var partner:=-1
	var cooldown:=0.
	var fear:=0.
	var memory_until:=0.
	var memory_position:=Vector3.ZERO
	var obstacle:=0.
	var rig
	var random=RandomNumberGenerator.new()
	var probe:=PhysicsRayQueryParameters3D.new()

func setup(street,p):
	process_mode=Node.PROCESS_MODE_PAUSABLE
	player=p
	venues=street.venues
	priorities=[escape_threat,detour,respond]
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
		w.probe.collision_mask=13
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
		w.body=CharacterBody3D.new()
		w.body.collision_layer=64
		w.body.collision_mask=13
		w.body.motion_mode=CharacterBody3D.MOTION_MODE_FLOATING
		var shape=CollisionShape3D.new()
		shape.shape=CapsuleShape3D.new()
		shape.shape.radius=.29
		shape.shape.height=1.62
		shape.position.y=.99
		w.body.add_child(shape)
		add_child(w.body)
		w.body.position=w.visual.position
		ordered.append(w)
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
	w.hello=time
	other.hello=time
	if w.last_friend==other.index:w.trust=minf(1.,w.trust+.35)
	w.last_friend=other.index
	other.last_friend=w.index
	w.partner=other.index
	other.partner=w.index
	w.wait=w.random.randf_range(2.6,4.7)
	w.wait+=w.trust
	other.wait=w.wait
	w.cooldown=23.
	other.cooldown=23.
	talks+=1
	conversation.emit((other.visual.position+w.visual.position)*.5)

# Each corner connects both sidewalks. Pick a shop on the adjacent street,
# or stay in this lane and use the crosswalk at the next pedestrian phase.
func destination(w):
	var night=calendar and (calendar.hour<6. or calendar.hour>21.+w.style*.45)
	var home=(1. if night else .14)+w.fatigue
	var food=w.hunger+(.31 if w.style==1 else 0.)
	var company=(.6 if w.style==2 else .26)+w.random.randf()*.36
	if home>=maxf(food,company):
		w.destination="home"
		w.fatigue=0.
		return 32.+w.index%10
	if food>company:
		w.destination="shop"
		w.hunger=0.
		return 20.+(w.index*7)%16
	w.destination="walk"
	return w.random.randf_range(23.+6.*daylight,END)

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
	w.goal=destination(w)
	w.clearance=100.
	w.leader=-1
	w.blocked_corner=false
	turns+=1

# Sample both shoulders, including the near edge of a parked bumper.
const SHOULDERS=[0.,-.31,.31]
const BYPASS_WIDTHS=[.68,1.08]
func clear_strip(w:Walker,base:Vector3,direction:Vector3,length:float)->bool:
	var space:=get_world_3d().direct_space_state
	var probe:PhysicsRayQueryParameters3D=w.probe
	var step:=direction*length
	for offset:float in SHOULDERS:
		var start:=base+w.lateral*offset
		probe.from=start
		probe.to=start+step
		if not space.intersect_ray(probe).is_empty():return false
	return true

func avoid_obstacle(w:Walker,direction:Vector3):
	w.yield_car=false
	w.obstacle=w.bypass if time<w.bypass_until else 0.
	var base:=w.visual.position+Vector3.UP*.78
	var center:=base-w.lateral*w.shift
	var reach:=clampf(.96+.52*w.speed,1.42,2.72)
	if clear_strip(w,center,direction,reach) and (center==base or clear_strip(w,base,direction,reach)):return
	var first:=signf(w.bypass) if time<w.bypass_until else signf(w.lane)
	for turn in 2:
		var side:=first if turn==0 else -first
		for width:float in BYPASS_WIDTHS:
			var offset:=side*width
			var edge:=center+w.lateral*offset
			if absf(edge.dot(w.lateral))<5.14:continue
			if not clear_strip(w,edge,direction,reach+.35):continue
			w.bypass=offset
			w.obstacle=offset
			w.bypass_until=time+.85
			w.yield_car=absf(w.shift-offset)>.22
			detours+=1
			return
	w.yield_car=true
	w.clearance=0.

# Priority selector: immediate danger, failed plan, social response, normal itinerary.
# The same observation may lead to flight or confrontation depending on temperament.
func decide(w:Walker,gap:Vector3):
	for branch in priorities:
		if branch.call(w,gap):return
	w.intent="walk"

func escape_threat(w:Walker,_gap:Vector3):
	var threat=maxf(w.fear,minf(1.,w.alert_until-time))
	if threat>0.:
		w.intent="escape"
		if w.alert_until>time and not w.in_road and absf(w.s)>10.:
			var away=signf((w.visual.position-w.danger).dot(w.axis))
			if away*w.sign_dir<0. and absf(w.s)<END-2.:reverse_route(w)
		return true
	return false

func detour(w:Walker,_gap:Vector3):
	if w.avoid_until>time:
		w.intent="detour"
		w.obstacle=.76*w.escape_side
		return true
	return false

func respond(w:Walker,gap:Vector3):
	if w.anger<=0. or w.in_road:return false
	var assertiveness=[.73,.26,1.25,.11][w.style]
	var social=w.anger*clampf(1.6-gap.length()*.38,0.,1.)
	var protest=social*(.64+.24*assertiveness)
	var retaliate=social*assertiveness*(w.hp/100.)-.65
	w.intent="walk"
	if maxf(retaliate,protest)<.33:return false
	if retaliate>protest and w.fall<.5:
		w.intent="fight"
		w.anger=0.
		provoked.emit(w)
	elif assertiveness<.4:
		w.intent="yield"
		w.obstacle=.73*signf(-gap.dot(w.lateral))
	else:
		w.intent="protest"
		w.wait=maxf(w.wait,.28)
	return true

func reverse_route(w:Walker):
	w.shift+=.58*w.sign_dir
	w.sign_dir=-w.sign_dir
	w.clearance=100.
	w.leader=-1
	w.decision=false
	w.goal=END

func think(w:Walker):
	var origin:=w.visual.position
	var gap:=player.position-origin
	var corner:=absf(absf(w.s)-6.56)<2.7
	var direction:=w.sign_dir*w.axis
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
	if w.visual.visible:avoid_obstacle(w,direction)
	else:
		w.obstacle=0.
		w.yield_car=false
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
		elif corner and other.line/2!=w.line/2:
			var delta:=other.visual.position-origin
			var approach:=delta.dot(direction)
			var theirs:=-delta.dot(other.axis*other.sign_dir)
			# Yield to someone already crossing the same corner. Use index for ties.
			if approach>0. and approach<1.6 and absf(theirs)<1.32:
				if theirs<.42 or approach>theirs+.14 or (absf(approach-theirs)<=.14 and w.index>other.index):
					w.blocked_corner=true

		# A nearby frightened witness passes on a first-hand danger location once.
		if other.fear>2. and other.alert_until>time and w.fear<=0. and w.alert_until<=time and other.visual.position.distance_squared_to(w.visual.position)<10.:
			w.danger=other.danger
			w.alert_until=time+1.6
			frighten(w,1.3)
	decide(w,gap)

func car_contacts(before,car):
	# A swept bumper in car space. The same contact cannot fire again while the person is down.
	var speed=car.velocity.length()
	if speed<.4:return 0
	var inverse=car.basis.transposed()
	var motion=inverse*(car.position-before)
	var count_hits:=0
	for w in walkers+extras:
		if (w.route>=0 and not w.visual.visible) or w.hp==0 or w.recovery>0. or w.visual.position.distance_squared_to(car.position)>12.:continue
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
			w.rig.start(w.visual,w.impulse,true)
			w.rig.strike("ThighL" if local.x>0. else "ThighR",car.velocity.limit_length(3.1))
			busy_rigs+=1
		for witness in walkers:
			if witness.hp>0 and witness!=w and witness.recovery<=0. and witness.visual.position.distance_squared_to(w.visual.position)<81.:
				witness.danger=car.position
				witness.alert_until=time+4.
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
		if w.recovery<.92:
			var fold=sin(PI*w.recovery/.92)
			root.pose("Chest",.58*fold,.27*w.push*fold)
			root.pose("Head",-.34*fold)
			root.pose("ThighL",-1.19*fold)
			root.pose("ShinL",1.33*fold)
			root.pose("ThighR",-.71*fold)
			root.pose("ShinR",1.49*fold)
			root.pose("ArmR",-1.08*fold)
			root.pose("ElbowR",-.56*fold)
			root.sk.set_bone_pose_position(root.bones.Hips,Vector3(0,.94-.36*fold,0))
		w.rig.pose(smoothstep(0.,.92,w.recovery))
	else:root.fall_pose(amount,w.fall,w.push)
	if w.recovery<.85 and private_car!=null:
		var local=private_car.to_local(root.position)
		if absf(local.x)<1.42 and absf(local.z)<2.9:return
	w.recovery=maxf(0.,w.recovery-dt)
	if w.recovery==0.:
		w.fall=0.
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
	if w.zone=="leg":root.pose("ShinL",.48+.85*jerk)
	var bend=.095+.0013*(100-w.hp)
	root.pose("Chest",bend+.078*limp-.39*jerk,.28*jerk*w.push,(.056+.056*brace)*w.push)
	root.pose("Head",.065-(.68 if w.zone=="head" else .32)*jerk,.128*w.push*jerk,-.091*w.push*brace)
	var side="R" if w.push>0 else "L"
	root.pose("Arm"+side,-.31-.23*brace-.17*jerk,.45*w.push*brace)
	root.pose("Elbow"+side,-.75-.76*brace)

func walk(w:Walker,dt:float):
	if w.visit_at!=null and (w.hp<100 or w.engaged or w.fear>0. or w.wait<=0.):
		reservations.erase(w.visit_at.at)
		w.visit_at=null
		w.visual.activity=""
	if w.hp==0:
		w.visual.reading(false)
		settle(w,dt)
		return
	if w.engaged and w.recovery<=0.:
		w.visual.reading(false)
		return
	if w.recovery>0.:
		w.visual.reading(false)
		recover(w,dt)
		return
	var dist:=w.visual.position.distance_to(player.position)
	w.cooldown=maxf(0.,w.cooldown-dt)
	w.fear=maxf(0.,w.fear-dt)
	if w.memory_until>time and w.visual.position.distance_squared_to(player.position)<12. and not w.in_road:
		w.danger=player.position
		w.alert_until=maxf(w.alert_until,time+.55)
		w.fear=maxf(w.fear,.7)
	if w.partner>=0 and (w.wait<=0. or storm>.76):leave_chat(w)
	var interval=5 if dist<16. or absf(w.s)<10. else (10 if dist<radius else 17)
	w.anger=maxf(0.,w.anger-dt*.42)
	w.fatigue=minf(.9,w.fatigue+dt*.005)
	w.hunger=minf(1.,w.hunger+dt*.011)
	if frame%interval==w.index%interval or frame==1:
		think(w)
		if w.engaged:return
	var target=w.pace*(1.+.21*storm+.09*(1.-daylight))
	var shift=w.obstacle
	if w.line<2 and w.visit_at==null and not w.in_road and w.partner<0 and w.hp==100 and w.fear<=0. and time>w.next_stop and w.wait<=0. and absf(w.s)>10.:
		w.next_stop=time+.35
		for place in venues:
			if place.kind not in ["cafe","bar","restaurant","clothes"] or reservations.has(place.at):continue
			if signf(place.at.x)!=signf(w.lane) or absf(place.at.z-w.s)>.62:continue
			var hour=calendar.hour if calendar else 14.
			if hour<7. or (place.kind=="bar" and hour<15.) or (hour>21. and place.kind!="bar"):continue
			if w.hunger<.19 and w.style!=2 and place.kind!="clothes":continue
			w.visit_at=place
			reservations[place.at]=w.index
			w.wait=3.7+.3*w.style
			w.next_stop=time+46.
			w.hunger=0.
			errands+=1
			break
	if w.visit_at!=null:
		shift=.66*signf(w.lane)
		w.visual.activity="push" if w.wait>3. else ("collar" if w.visit_at.kind=="clothes" else "drink")
	var progress:=w.s*w.sign_dir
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
		w.goal=destination(w)
		w.clearance=100.
		progress=-progress
	elif progress< -CURB and progress> -CORNER:
		if not junction.may_cross():
			target=minf(target,maxf(0.,(-CURB-progress)*3.))
			w.look=.48*sin(time*2.6+w.index)
	elif absf(w.s)>10.:
		w.visit-=dt if w.partner<0 and w.fear<=0. else 0.
		if w.visit<=0.:
			w.wait=(.74+.61*w.style)*(1.-storm*.64)
			w.visit=w.random.randf_range(11.,19.)+5.*(1.-daylight)
			visits+=1
	if w.intent=="escape" and (progress< -10. or progress>8.):target=3.38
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
	if dist<13. and private_car!=null and private_car.occupied and private_car.velocity.length_squared()>.16:
		var rel:Vector3=w.visual.position-private_car.position
		var car_basis:Basis=private_car.basis
		var velocity:Vector3=private_car.velocity
		var forward:Vector3=-car_basis.z
		if velocity.dot(forward)<0:forward=-forward
		var ahead=rel.dot(forward)
		var across=rel.dot(car_basis.x)
		if ahead> -2.35 and ahead<3.6+velocity.length()*.9 and absf(across)<1.87:
			evasions+=1
			if velocity.length_squared()>4.:frighten(w,2.1)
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
	if time<w.bypass_until:
		shift=w.bypass
		urgency=maxf(urgency,2.3)
	if w.yield_car:
		if time>=w.bypass_until:shift=w.shift
		target=0.
		w.speed=0.
	w.shift=move_toward(w.shift,shift,dt*urgency)
	w.speed=move_toward(w.speed,target,dt*4.3)
	var travel:=w.speed*dt
	if not w.in_road and w.blocked_corner:travel=0.
	if w.leader>=0:
		var ahead:=walkers[w.leader]
		if ahead.hp>0 and ahead.line==w.line and ahead.sign_dir==w.sign_dir and ahead.recovery<=0.:
			var gap=(ahead.s-w.s)*w.sign_dir
			if gap>0.:travel=minf(travel,maxf(0.,gap-.61))
	if not w.in_road and progress<0. and progress+travel> -CURB:
		if junction.may_cross():w.in_road=true
		else:
			travel=maxf(0.,-CURB-progress)
			w.speed=0.
	w.s+=travel*w.sign_dir
	var from:=w.visual.position
	var wish:=point(w)
	var stepping=w.drift.length_squared()>.0001
	if stepping:
		wish+=w.drift*dt
		w.drift*=exp(-5.4*dt)
	if not wish.is_equal_approx(from):
		sweep(w,wish-from)
		if w.s*w.sign_dir< -CURB-.01:w.in_road=false
	var actual:=(w.visual.position-from).slide(Vector3.UP)
	travel=minf(actual.length(),dt*3.5) if not stepping else 0.
	w.stride=travel/maxf(dt,.00001)
	if not w.in_road and (absf(w.s)>9. or w.yield_car) and w.wait<=0. and w.partner<0 and (w.visual.position-from).dot(w.axis)*w.sign_dir<dt*.11:
		w.stalled+=dt
		if w.stalled>1.1 and w.avoid_until<=time:
			w.escape_side=-w.escape_side
			w.avoid_until=time+1.15
			replans+=1
			if w.stalled>3.4 or w.yield_car and w.stalled>1.8:
				reverse_route(w)
				w.bypass_until=0.
				w.yield_car=false
				w.stalled=0.
	else:w.stalled=0.
	if w.visual.visible!=(dist<radius):w.visual.visible=dist<radius
	if not w.visual.visible:return
	var heading=actual.normalized() if w.stride>.24 else w.axis*w.sign_dir
	var angle=atan2(-heading.x,-heading.z)
	if w.wait>.2 and absf(w.s)<END:angle+=w.look*.74
	if w.visit_at!=null:angle=-signf(w.lane)*PI*.5
	if w.intent=="protest":
		var toward=player.position-w.visual.position
		angle=atan2(-toward.x,-toward.z)
	if w.partner>=0:
		var face=walkers[w.partner].visual.position-w.visual.position
		angle=atan2(-face.x,-face.z)
		w.look=.15*sin(time*2.7+w.index)
	w.visual.rotation.y=rotate_toward(w.visual.rotation.y,angle,dt*4.)
	if w.visual.visible:
		w.visual.speaking=float(w.intent=="protest" or w.partner>=0 and (int(time*1.4)%2==0)==(w.partner>w.index))
		if not w.visit_at:
			w.visual.activity="argue" if w.intent=="protest" else ("slip" if w.spin.length_squared()>.3 else "")
		w.visual.cold=storm
		w.visual.fear=minf(1.,w.fear)
		if w.lean.length_squared()+w.spin.length_squared()>.00001:
			w.visual.next_pose=0.
			w.spin-=dt*(w.lean*96.+w.spin*12.)
			w.lean=(w.lean+w.spin*dt).limit_length(.46)
			w.visual.animate(dt,w.stride,w.look,time,dist)
			w.visual.balance(w.visual.basis.inverse()*w.lean)
		else:w.visual.animate(dt,w.stride,w.look,time,dist)
		w.visual.reading(w.visit_at==null and w.wait>.2 and w.partner<0 and w.fear<=0. and not w.in_road and w.hp==100 and dist<16. and w.style==2)
		if w.visit_at==null and w.wait>.2 and w.partner<0 and w.fear<=0. and not w.in_road and w.hp==100 and dist<16.:
			if w.style==2:
				w.visual.pose("Head",.27)
				w.visual.pose("ArmL",-.58,0,.24)
				w.visual.pose("ElbowL",-1.27)
			elif w.style==3:
				w.visual.pose("ElbowR",-1.23-.13*sin(time*2.))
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

# Kinematic sweep including a tangent retry. Never write the requested
# displacement back into the route if the world stopped the capsule.
func sweep(w:Walker,step:Vector3)->Vector3:
	var start:=w.visual.position
	if w.body.position!=start:w.body.position=start
	var hit:=w.body.move_and_collide(step.slide(Vector3.UP))
	if hit:
		var tangent=hit.get_remainder().slide(hit.get_normal()).slide(Vector3.UP)
		if tangent.length_squared()>.000001:w.body.move_and_collide(tangent)
	var pos:=w.body.position.slide(Vector3.UP)
	if pos!=start:w.visual.position=pos
	w.s=pos.dot(w.axis)
	w.shift=pos.dot(w.lateral)-w.lane-w.sign_dir*.29
	return pos-start

func bump(w:Walker,n:Vector3,force:float,hero:bool):
	if time<w.contact_until or force<.68 or w.engaged:return
	w.contact_until=time+.58
	w.spin=(w.spin+n*force*1.35).limit_length(7.)
	w.drift=(n*force*.51+w.lateral*signf(n.dot(w.lateral))*.38).limit_length(3.)
	w.visual.next_pose=0.
	leave_chat(w)
	if hero:
		shoves+=1
		w.anger=minf(5.,w.anger+.36*force)
		if force>1.8:w.memory_until=maxf(w.memory_until,time+6.+2.*w.style)
	if force>5.6:
		w.fall=clampf(force*.13,0.,1.)
		w.recovery=.92+2.55*w.fall
		w.impulse=n*minf(3.2,force*.48)
		w.push=1. if n.dot(w.visual.basis.x)>=0. else -1.
		w.speed=0.
		w.drift=Vector3.ZERO
		w.lean=Vector3.ZERO
		w.spin=Vector3.ZERO
		if busy_rigs<MAX_RIGS:
			w.rig=preload("res://impact_rig.gd").new() if free_rigs.is_empty() else free_rigs.pop_back()
			w.rig.start(w.visual,w.impulse,true)
			w.rig.strike("ArmL" if w.push>0 else "ArmR",n*minf(2.6,.38*force))
			busy_rigs+=1

func left_of(a:Walker,b:Walker):
	return a.sort_x<b.sort_x

func contacts():
	# Most ticks preserve the previous sweep order.
	var previous:=-INF
	var dirty:=false
	for w in ordered:
		w.sort_x=w.visual.position.x
		if w.sort_x<previous:dirty=true
		previous=w.sort_x
	if dirty:ordered.sort_custom(left_of)
	var on_foot:=player.collision_layer!=0
	for pass_id in 3:
		var touched=false
		for i in ordered.size():
			var w:Walker=ordered[i]
			var pos:=w.visual.position
			if w.hp<=0 or w.recovery>0.:
				if w.body.position!=pos:w.body.position=pos
				if on_foot and pos.distance_squared_to(player.position)<.31:
					var sep=(player.position-pos).slide(Vector3.UP)
					if sep.length_squared()>.00001:player.move_and_collide(sep.normalized()*maxf(0.,.55-sep.length()))
				continue
			if on_foot and pos.distance_squared_to(player.position)<.49:
				var away=(pos-player.position).slide(Vector3.UP)
				var d=away.length()
				if d<.6399:
					var n=away/d if d>.0001 else w.lateral
					var speed=maxf(0.,player.velocity.dot(n))
					var depth=.64-d
					var moved=sweep(w,n*depth*(.72 if speed>1. else .37))
					player.move_and_collide(-n*maxf(0.,depth-moved.dot(n)))
					bump(w,n,speed,true)
					pos=w.visual.position
					touched=true
			for k in range(i+1,ordered.size()):
				var u:Walker=ordered[k]
				var diff:=u.visual.position-pos
				if diff.x>.72:break
				if diff.length_squared()>=.3599:continue
				var d=diff.length()
				var n=diff/d if d>.0001 else w.lateral
				if u.hp<=0 or u.recovery>0.:
					sweep(w,-n*(.6-d))
					continue
				var force=(w.axis*w.sign_dir*w.speed-u.axis*u.sign_dir*u.speed).dot(n)
				var moved=sweep(w,-n*(.6-d)*.5)
				sweep(u,n*maxf(0.,.6-d+moved.dot(n)))
				bump(w,-n,force*.5,false)
				bump(u,n,force*.5,false)
				touched=true
				pos=w.visual.position
		if not touched:break

func _physics_process(dt):
	time+=dt
	frame+=1
	junction.advance(dt,traffic.occupied(),crossing())
	traffic.pedestrians.clear()
	for w in walkers:
		var pos:=w.visual.position
		if minf(absf(pos.x),absf(pos.z))<4.2 and not w.in_road:
			traffic.pedestrians.append(pos)
	for w in extras:
		if w.route>=0 and w.hp>0 and w.in_road and minf(absf(w.visual.position.x),absf(w.visual.position.z))<5.4:
			traffic.pedestrians.append(w.visual.position+w.axis*w.stride*.4)
	traffic.drive(dt)
	# Never decimate a crossing, a collision response, or a nearby actor.
	var viewer:=player.position
	var far_sq:float=(radius+5.)*(radius+5.)
	for w in walkers:
		var far:=w.visual.position.distance_squared_to(viewer)>far_sq
		if far and absf(w.s)>13. and not w.in_road and not w.engaged and w.hp==100 and w.recovery<=0. and w.fear<=0. and w.partner<0 and w.drift.length_squared()<.0001 and not w.yield_car:
			if (frame+w.index)%3!=0 and w.deferred_time+dt<.048:
				w.deferred_time+=dt
				continue
		walk(w,dt+w.deferred_time)
		w.deferred_time=0.
	contacts()
	for w in walkers:
		if w.partner>w.index and time-w.hello<1.6:handshake(w,walkers[w.partner],time-w.hello)

func handshake(a,b,t):
	var x=a.visual
	var y=b.visual
	if not x.visible or not y.visible or x.position.distance_squared_to(player.position)>144.:return
	var gap=y.position-x.position
	if gap.length()>1.24 or gap.length()<.58:return
	var weight=smoothstep(.15,.55,t)*(1.-smoothstep(1.13,1.56,t))
	if weight<.001:return
	var goal=(x.position+y.position)*.5+Vector3.UP*(1.09+.047*sin(t*16.))
	for r in [x,y]:
		preload("res://performance106.gd").solve(r,"R",goal,weight)
	meetings+=1

func hush():
	traffic.hush()
	for s in steps:s.stop()

func _exit_tree():
	for s in steps:s.stop()
