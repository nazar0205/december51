extends RefCounted
# Driver profiles: calm, impatient, learner, cautious.
const PACE=[1.,1.14,.91,.94]
const HEADWAY=[1.28,.94,1.66,1.85]
const PATIENCE=[2.6,1.45,3.8,3.3]
const UP=Vector3.UP
var style:int
var index:int
var hold=0.
var shift=0.
var angle=0.
var mode="drive"
var retry=0.
var due=0.
var duration=0.
var exit_dir=Vector3.ZERO
var actor
var query=PhysicsShapeQueryParameters3D.new()
var gap=INF
var avoided=0
var reverse_left=0.
var pass_end=0.
var pass_offset=0.
var damage=0.
var turn_start:Vector3
var last_s=0.

func _init(id):
	index=id
	style=(id*7)%4
	due=14.+id*6.7
	query.shape=BoxShape3D.new()
	query.collision_mask=1|2|4|8|64

func free_box(q,v,p,size,heading):
	query.exclude=[v.body.get_rid()]
	query.shape.size=size
	query.transform=Transform3D(Basis.looking_at(heading),p+UP*.83)
	if not q.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():return false
	for w in q.walkers:
		if w.route>=0 and w.visual.position.distance_squared_to(p)<(size.length()*.5+.35)**2:return false
	return true

func leave(q,v,reason):
	if actor or not v.body.visible:return false
	for d in [1.,-1.]:
		var side:Vector3=v.dir.cross(UP)*d
		if not free_box(q,v,v.body.position+side*1.94,Vector3(1.62,1.56,2.1),v.dir):continue
		for model in q.drivers:
			if model.visible:continue
			actor=model
			exit_dir=side
			actor.position=v.body.position+side*1.12
			actor.show()
			mode=reason
			duration=0.
			v.speed=0.
			return true
	return false

func outside(q,v,dt):
	duration+=dt
	var argue=mode=="argue"
	var stay=6.5 if mode=="park" else 4.4
	if v.alert>2.:duration=maxf(duration,stay)
	var t=clampf(minf(duration,stay+1.35-duration)/1.35,0.,1.)
	var at=v.body.position+exit_dir*(1.12+t*1.23)+v.dir*t*.67
	var movement=at-actor.position
	actor.position=at
	var target=v.body.position
	if argue:
		var closest=100.
		target=q.city.player.position
		for other in q.vans:
			if other==v or not other.ai.actor:continue
			var d=other.body.position.distance_squared_to(at)
			if d<closest:
				closest=d
				target=other.ai.actor.position
	actor.activity=("argue" if argue else "inspect") if t>.8 and mode!="park" else ""
	actor.speaking=float(argue and t==1.)
	var dir=movement if movement.length_squared()>.000001 else target-at
	actor.rotation.y=rotate_toward(actor.rotation.y,atan2(-dir.x,-dir.z),dt*6.)
	actor.animate(dt,movement.length()/dt,0.,q.city.time,at.distance_to(q.city.player.position))
	if duration>stay+1.35 or not v.body.visible:
		actor.activity=""
		actor.hide()
		actor.speaking=0.
		actor=null
		mode="merge"
		due=q.activity_clock+84.+index*3.
		retry=0.

func hazard(q,v):
	var limit=INF
	var pos:Vector3=v.body.position
	var side:Vector3=v.dir.cross(UP)
	for group in [q.walkers,q.city.walkers]:
		for w in group:
			if w.hp<=0 or not w.visual.visible:continue
			var diff=w.visual.position-pos
			var ahead=diff.dot(v.dir)
			if ahead<=0. or ahead>19.:continue
			var future=diff+w.axis*w.sign_dir*w.stride*clampf((ahead-2.6)/maxf(v.speed,1.),0.,1.45)
			if diff.dot(side)*future.dot(side)<=0. or minf(absf(diff.dot(side)),absf(future.dot(side)))<1.6:
				limit=minf(limit,ahead-3.85)
	for a in q.locals:
		if a.id<0 or not a.actor.visible:continue
		var d=a.actor.position-pos
		if d.dot(v.dir)>0. and absf(d.dot(side))<1.46:limit=minf(limit,d.dot(v.dir)-3.9)
	for c in q.vans:
		if c==v:continue
		var diff=c.body.position-pos
		var ahead=diff.dot(v.dir)
		if ahead<=0. or ahead>28. or absf(diff.dot(side))>2.12  :continue
		if c.dir.dot(v.dir)==0.:
			if absf(diff.dot(side)+c.dir.dot(side)*c.speed*ahead/maxf(v.speed,1.))<2.1:limit=minf(limit,ahead-5.8)
			continue
		var closing=maxf(0.,v.speed-c.speed*v.dir.dot(c.dir))
		limit=minf(limit,ahead-5.8-closing*.32)
	for node in q.debris:
		if not is_instance_valid(node) or not node.collision_layer:continue
		var diff=node.global_position-pos
		if diff.dot(v.dir)>0. and absf(diff.dot(side))<1.9:limit=minf(limit,diff.dot(v.dir)-4.5)
	return limit

func passing_offset(q,v):
	var side:Vector3=v.dir.cross(UP)
	var offset=2.92
	for obstacle in [q.city.player,q.city.private_car]+q.city.traffic.left_cars:
		if obstacle==null:continue
		var delta=obstacle.position-v.body.position
		var longitudinal=delta.dot(v.dir)
		if longitudinal<0. or longitudinal>12.:continue
		var across=delta.dot(side)
		var width=1.86 if obstacle==q.city.player else 2.45+1.4*absf(obstacle.basis.z.dot(side))
		if absf(across)<width:offset=maxf(offset,width-across)
	# A car must fit between the obstacle and the opposite kerb.
	var roads=preload("res://chassis.gd")
	var street=[0,1,3,4][(index/2)%4]
	var width=roads.WIDTH_X[street] if v.dir.x==0. else roads.WIDTH_Z[street]
	if offset>1.48+width*.5-1.11:return 0.
	for other in q.vans:
		if other==v:continue
		var d=other.body.position-v.body.position
		if absf(d.dot(side))>5. or d.dot(v.dir)< -4. or d.dot(v.dir)>18.:continue
		if other.ai.mode in ["bypass","turn","merge"] or absf(d.dot(side)+offset)<2.35:return 0.
	return offset

func clear_opposite(q,v,distance):
	for group in [q.vans,q.city.traffic.cars]:
		for car in group:
			if car.body==v.body:continue
			var diff=car.body.position-v.body.position
			if absf(diff.dot(v.dir.cross(UP)))>5.:continue
			var ahead=diff.dot(v.dir)
			if ahead> -9. and ahead<distance and car.dir!=v.dir:return false
	return true

func update(q,v,dt,limit,pace):
	var before=shift
	var side:Vector3=v.dir.cross(UP)
	var pos:Vector3=v.body.position
	var now=q.activity_clock
	v.alert=maxf(0.,v.alert-dt)
	if actor:
		outside(q,v,dt)
		return
	if mode=="turn":
		var alpha=minf(PI,angle+dt*1.03)
		var heading=v.dir.rotated(UP,alpha)
		var at=turn_start+v.dir*sin(alpha)*1.48-side*1.48*(1.-cos(alpha))
		if not free_box(q,v,at,Vector3(1.93,1.34,4.87),heading):
			if angle==0.:
				mode="drive"
				retry=now+2.
			return
		angle=alpha
		v.body.position=at
		v.body.rotation.y=atan2(-heading.x,-heading.z)
		if angle>=PI:
			v.dir=-v.dir
			v.s=-v.s
			v.base=at-v.dir*v.s
			mode="drive"
			retry=now+9.
			hold=0.
		return
	if mode=="reverse":
		var step=minf(dt*1.35,reverse_left)
		if free_box(q,v,pos-v.dir*step,Vector3(2.,1.35,5.1),v.dir) and reverse_left>.001:
			v.s-=step
			reverse_left-=step
			v.body.position=v.base+v.dir*v.s
			return
		mode="drive"
		if clear_opposite(q,v,32.) and free_box(q,v,v.body.position-side*1.48,Vector3(8.1,1.4,8.7),v.dir):
			mode="turn"
			turn_start=v.body.position
			angle=0.
		retry=now+4.
		hold=0.
		return
	if v.body.visible:
		if (q.tick+index)%5==0 or v.s<last_s:gap=hazard(q,v)
		else:gap-=maxf(0.,v.s-last_s)
		last_s=v.s
		limit=minf(limit,gap)
		if v.alert>2. and v.incident<=0.:pace*=1.21
		var segment=absf(v.s)
		var straight=minf(segment,minf(absf(segment-52.),absf(segment-106.)))>11. and segment<132.
		if mode=="drive" and q.get_parent().events.district_van!=v and v.incident>0. and v.speed<.18 and now>retry:
			retry=now+8.
			if leave(q,v,"argue" if style==1 else "inspect"):return
		if mode=="drive" and straight and now>due and v.incident<=0. and now>retry and v.alert<=0. and limit>11.:
			retry=now+3.
			if free_box(q,v,pos+side*1.43+v.dir*2.7,Vector3(2.28,1.38,11.),v.dir):
				mode="pull"
				pass_end=v.s+5.
		if mode=="pull":
			limit=minf(limit,pass_end-v.s)
			shift=move_toward(shift,1.35,dt*1.03)
			if v.speed<.13 and shift>=1.34:
				if leave(q,v,"park"):return
				mode="merge"
				due=now+20.
		if mode=="merge":
			if shift<0. and not clear_opposite(q,v,15.):pace=minf(pace,2.)
			if free_box(q,v,v.base+v.dir*(v.s-1.),Vector3(2.25,1.32,7.6),v.dir):
				shift=move_toward(shift,0.,dt*1.2)
				if shift==0.:mode="drive"
			else:limit=0.
		hold=hold+dt if limit<.32 and v.speed<.25 else 0.
		if mode=="drive" and straight and now>retry and hold>PATIENCE[style] and v.incident<=0.:
			retry=now+2.
			pass_offset=passing_offset(q,v)
			if pass_offset>0. and clear_opposite(q,v,59.) and free_box(q,v,pos-side*pass_offset+v.dir*6.,Vector3(2.3,1.42,18.),v.dir):
				mode="bypass"
				pass_end=v.s+11.
				avoided+=1
			elif free_box(q,v,pos-v.dir*1.35,Vector3(2.,1.34,7.6),v.dir):
				mode="reverse"
				reverse_left=2.6
				v.speed=0.
				return
		if mode=="bypass":
			pace=minf(3.9,pace)
			shift=move_toward(shift,-pass_offset,dt*1.48)
			if absf(shift+pass_offset)>.2:limit=0.
			if v.s>=pass_end or hold>6.:
				mode="merge"
				hold=0.
				retry=now+1.5
	else:
		gap=INF
		if mode!="drive":
			shift=0.
			mode="drive"
	pace*=PACE[style]
	if v.state.wear>damage+.12:
		damage=v.state.wear
		due=minf(due,now+2.)
	var target=minf(pace,minf(sqrt(8.7*maxf(0.,limit)),maxf(0.,limit)/(.85 if mode=="pull" else HEADWAY[style])))
	v.speed=move_toward(v.speed,target,dt*(6.4 if target<v.speed else 3.5))
	v.s+=minf(maxf(0.,limit),dt*v.speed)
	if v.s>143. and not v.body.visible and (v.base-v.dir*143.).distance_to(q.city.player.position)>q.city.traffic.distance_limit:v.s=-143.
	var next_position:Vector3=v.base+v.dir*v.s+side*shift
	if pos!=next_position:v.body.position=next_position
	var yaw=atan2(-v.dir.x,-v.dir.z)-clampf(atan2(shift-before,maxf(.035,dt*v.speed)),-.31,.31)
	var rotation:Vector3=v.body.rotation
	rotation.y=rotate_toward(rotation.y,yaw,dt*1.35)
	if v.body.rotation!=rotation:v.body.rotation=rotation
