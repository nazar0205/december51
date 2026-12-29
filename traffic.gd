extends Node3D
var private_car
var storm:=0.
var daylight:=0.
var predictions=0
static func conflict_gap(diff:Vector3,dir:Vector3,speed:float,velocity:Vector3)->float:
	var ahead:float=diff.dot(dir)
	if ahead<1. or ahead>26.:return INF
	var across:Vector3=dir.cross(Vector3.UP)
	var lateral:float=diff.dot(across)
	var crossing:float=velocity.dot(across)
	if absf(crossing)<.25 or lateral*crossing>=0.:return INF
	var arrival:float=-lateral/crossing
	if arrival>2.6:return INF
	var remaining:float=ahead+(velocity.dot(dir)-speed)*arrival
	if absf(remaining)>4.4:return INF
	return maxf(0.,ahead+minf(0.,velocity.dot(dir)*arrival)-4.1)

var turns=0
var overtakes=0
var peak_queue=0
var detours=0
var night=true
# Direction nodes of the central road graph, outgoing edges straight/right/left.
const HEADINGS=[Vector3.FORWARD,Vector3.BACK,Vector3.RIGHT,Vector3.LEFT]
const EXITS=[[0,2,3],[1,3,2],[2,1,0],[3,0,1]]
const ARC=5.1
const PALETTE=["284550","855331","485342","4d3141","786754","323340"]
const LIMIT=143.
const STOP=-11.2
const LANE=1.34
const GAP=6.32
const REACTION=[.53,.32,.71,.83]
const ICE_LOSS=[1.9,1.55,2.1,2.3]
const THROTTLE=[2.85,3.2,2.52,2.7]
const CRUISE=7.6
var cars:Array[Vehicle]=[]
var signal_box
var player:CharacterBody3D
var distance_limit:=60.
var motor_range:=22.
var horn=AudioStreamPlayer3D.new()
var cooldown=0.
var brakes=0
var passages=0
var horns=0
var audio_on=DisplayServer.get_name()!="headless"
var cycle_tick:=0
var priority_car
var release_time=0.
var reversals=0
var escapes=0
var manoeuvres:Array[Vehicle]=[]
var district_cars=[]
var crossing_cars:Array[Vector3]=[]
var left_cars=[]
var pedestrians:Array[Vector3]=[]
const RADIUS=3.8
const LOCK=acos((1.+LANE/RADIUS)*.5)

const Ride=preload("res://ride105.gd")
class Vehicle:
	var body:AnimatableBody3D
	var mesh:MeshInstance3D
	var ride:Ride
	var motor:AudioStreamPlayer3D
	var axis:int
	var index:int
	var dir:Vector3
	var lateral:Vector3
	var s:float
	var speed:float
	var alarm:=0.
	var incident:=0.
	var cruise:float
	var entry:=false
	var stop_light:=false
	var stopped:=0.
	var blocked:=false
	var delay:=0.
	var material:ShaderMaterial
	var lead:Vehicle
	var initial:=false
	var audible:=false
	var lane:=0
	var origin:=0
	var planned:=-1
	var turn:=0
	var journeys:=0
	var passing:=false
	var passed_body:Node3D
	var flee=0.
	var start_pass:=0.
	var end_pass:=0.
	var shift:=0.
	var indicator:=0
	var blink_time:=0.
	var stage:=0
	var anchor:=0.
	var angle:=0.
	var backing:=0.
	var retry:=0.
	var clearance_query:PhysicsShapeQueryParameters3D
	var caution:=0.
	var blocked_time:=0.


func setup(street,p,junction):
	player=p
	signal_box=junction
	horn.stream=preload("res://audio/honk.wav")
	horn.max_distance=28
	horn.unit_size=4
	horn.volume_db=-14.
	add_child(horn)
	var motor_clip=preload("res://audio/motor.wav")
	motor_clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
	motor_clip.loop_end=motor_clip.get_length()*motor_clip.mix_rate
	var sedan=street.garage.moving
	for lane in 4:
		var first=cars.size()
		for j in 4:
			var c=Vehicle.new()
			c.index=cars.size()
			c.ride=preload("res://ride105.gd").new(c.index%6)
			c.axis=lane/2
			c.origin=lane
			c.lane=lane
			c.dir=HEADINGS[lane]
			c.lateral=c.dir.cross(Vector3.UP)
			c.s=[-24.,-35.,-15.,-26.][lane]-j*71.
			if c.s< -LIMIT:c.s+=2.*LIMIT
			c.cruise=CRUISE+.35*(c.index%4)
			c.speed=c.cruise if c.axis==0 or c.s< -25. or c.s>0 else 0.
			c.body=AnimatableBody3D.new()
			c.body.sync_to_physics=false
			c.body.collision_layer=4
			c.body.collision_mask=0
			c.body.set_meta("driver_index",c.index)
			add_child(c.body)
			var col=CollisionShape3D.new()
			col.shape=BoxShape3D.new()
			col.shape.size=Vector3(1.86,1.34,4.78)
			col.position.y=.745
			c.body.add_child(col)
			c.mesh=MeshInstance3D.new()
			c.mesh.mesh=sedan
			c.mesh.cast_shadow=0
			c.mesh.lod_bias=.56
			c.body.add_child(c.mesh)
			c.material=street.polished(preload("res://coach.gdshader"))
			c.material.set_shader_parameter("paint",Color(PALETTE[c.index%6]))
			c.mesh.material_override=c.material
			street.garage.register(c.mesh,c.body,c.material,null,c)
			var patch=street.shade(Vector3.UP*.021,2.95,6.12)
			patch.reparent(c.body,false)
			c.motor=AudioStreamPlayer3D.new()
			c.motor.stream=motor_clip
			c.motor.unit_size=5
			c.motor.max_distance=30.
			c.motor.volume_db=-17.
			c.body.add_child(c.motor)
			cars.append(c)
			locate(c)
		for j in 4:cars[first+j].lead=cars[first+(j+3)%4]

func lane_at(c:Vehicle,s:float)->float:
	# A short chicane around the tree and presents at z=-13.
	if c.dir.z==0.:return LANE
	return LANE+1.12*(1.-smoothstep(2.6,6.4,absf(c.dir.z*s+13.)))

func offset(c:Vehicle)->float:return lane_at(c,c.s)+c.shift

# Rebuild the four ordered rings only on lane transfers.
func relink():
	var lines=[[],[],[],[]]
	for v in cars:lines[v.lane].append(v)
	for line in lines:
		line.sort_custom(func(a,b):return a.s<b.s)
		for i in line.size():line[i].lead=line[(i+1)%line.size()]

func change_lane(c:Vehicle,lane):
	c.lane=lane
	c.dir=HEADINGS[lane]
	c.lateral=c.dir.cross(Vector3.UP)
	relink()

func indicate(c:Vehicle,side):
	if side==c.indicator:return
	c.indicator=side
	c.blink_time=0.
	c.material.set_shader_parameter("signal_side",float(side))

func plan(c:Vehicle):
	# Two through services per approach. Other drivers vary destinations each trip.
	var choice:=0
	if c.index%4>=2:choice=1+(c.index+c.journeys)%2
	c.planned=EXITS[c.lane][choice]
	c.turn=[0,1,-1][choice]
	indicate(c,c.turn)

func obstructed(lane):
	var axis=HEADINGS[lane]
	var right=axis.cross(Vector3.UP)
	var along:float=player.position.dot(axis)
	if along>0. and along<15. and absf(player.position.dot(right)-LANE)<1.31:return true
	if private_car!=null:
		along=private_car.position.dot(axis)
		var width=2.44*absf(private_car.basis.z.dot(right))+.99*absf(private_car.basis.z.dot(axis))
		if along>0. and along<17. and absf(private_car.position.dot(right)-LANE)<1.09+width:return true
	return false

func reroute(c:Vehicle):
	# A turning service may select the other branch or carry straight on
	# before committing. Never change destinations while inside the lights.
	if c.planned<0:return
	if c.turn==0:
		if not obstructed(c.planned) and c.blocked_time<4.:return
		var best=-INF
		for option in [1,2]:
			var lane=EXITS[c.lane][option]
			if obstructed(lane):continue
			var score=1. if option==1 else .78
			for v in cars:
				if v!=c and v.lane==lane and v.s>0. and v.s<42.:score-=1.-v.s/42.
			if score>best:
				best=score
				c.planned=lane
				c.turn=1 if option==1 else -1
		if best>-INF:
			indicate(c,c.turn)
			detours+=1
		return
	if not obstructed(c.planned):return
	var alternate=EXITS[c.lane][2 if c.turn==1 else 1]
	if not obstructed(alternate):
		c.planned=alternate
		c.turn=-c.turn
	elif not obstructed(c.lane):
		c.planned=c.lane
		c.turn=0
	else:return
	indicate(c,c.turn)
	detours+=1

func exit_clear(c:Vehicle):
	for other in cars:
		if other==c:continue
		if other.entry:
			# Only opposing through or non-conflicting right movements run together.
			if c.turn<0 or other.turn<0 or (c.planned==other.planned and c.turn!=0):return false
		if other.lane==c.planned and other.s>=0. and other.s<17.5:return false
	return not obstructed(c.planned)

# A rolling pass of the player's parked or slow sedan uses the opposite lane.
# Reserve enough clear asphalt for both lane changes. Never pass at the square.
func try_pass(c:Vehicle,projected,transverse,car=null,leader=false):
	if car==null:car=private_car
	if car==null:return
	if c.passing or c.entry or (private_car and private_car.boarding!=null):return
	if (c.s<54. and c.s> -90.) or c.s>94.:return
	if projected<13. or projected>21. or transverse<1. or transverse>2.42:return
	if absf(car.basis.z.dot(c.dir))<.96:return
	var pace=car.velocity.dot(c.dir) if car is CharacterBody3D else 0.
	if pace<-.1 or pace>2. or c.speed<4. or storm>.65:return
	if leader:
		if c.lead.speed>1.85 or c.lead.passing or c.lead.stage or c.lead.blocked:return
		if c.lead.lead!=c and fposmod(c.lead.lead.s-c.s,LIMIT*2.)<48.:return
		if absf(c.s)<61. or absf(c.s)>85. or c.lead.cruise>2.2 and c.lead.incident<=3.:return
		for v in district_cars:
			if v.body.position.distance_squared_to(c.body.position)<24.*24.:return
	elif c.lead.s>c.s and c.lead.s-c.s<44.:return
	for other in cars:
		if other==c:continue
		var longitudinal:float=(other.body.position-c.body.position).dot(c.dir)
		if other.dir==-c.dir:longitudinal=fposmod(longitudinal+9.,LIMIT*2.)-9.
		if longitudinal> -9. and longitudinal<90. and (other.dir==-c.dir or other.passing):return
	c.passed_body=car
	c.passing=true
	c.start_pass=c.s
	c.end_pass=c.s+projected+7.
	indicate(c,-1)

func pass_step(c:Vehicle):
	var projected=c.passed_body.position.dot(c.dir) if is_instance_valid(c.passed_body) else c.end_pass-7.
	if absf(projected-c.s)<24.:c.end_pass=maxf(c.end_pass,projected+7.)
	var amount=smoothstep(c.start_pass,c.start_pass+9.,c.s)
	if c.s>=c.end_pass:
		indicate(c,1)
		amount*=1.-smoothstep(c.end_pass,c.end_pass+9.,c.s)
		if amount<=0.:
			c.passing=false
			overtakes+=1
			indicate(c,0)
	c.shift=-2.68*amount

func locate(c:Vehicle):
	if c.entry and c.turn!=0 and c.planned!=c.lane and c.s>=-ARC:
		var out=HEADINGS[c.planned]
		var start=-ARC*c.dir+c.lateral*LANE
		var finish=ARC*out+out.cross(Vector3.UP)*LANE
		var control=start+c.dir*(ARC-LANE*c.turn)
		var t=clampf((c.s+ARC)/(2.*ARC),0.,1.)
		var a=start.lerp(control,t)
		var b=control.lerp(finish,t)
		c.body.position=a.lerp(b,t)
		c.body.rotation.y=atan2(a.x-b.x,a.z-b.z)
		return
	var lateral:float=offset(c)
	var location:Vector3=c.dir*c.s+c.lateral*lateral
	if c.body.position!=location:c.body.position=location
	var slope:=0.
	if c.dir.z!=0.:
		var z=c.dir.z*c.s+13.
		var t=clampf((absf(z)-2.6)/3.8,0.,1.)
		slope=-signf(z)*c.dir.z*1.12*6.*t*(1.-t)/3.8
	if c.passing:
		var t=clampf((c.s-(c.start_pass if c.s<c.end_pass else c.end_pass))/9.,0.,1.)
		slope=(-1. if c.s<c.end_pass else 1.)*2.68*6.*t*(1.-t)/9.
	var direction:Vector3=c.dir+c.lateral*slope
	var yaw:=atan2(-direction.x,-direction.z)
	if c.body.rotation.y!=yaw:c.body.rotation.y=yaw

func occupied():
	for c in cars:
		if c.entry:return true
	return false

func crash(body,severity):
	if not body or not body.has_meta("driver_index"):return
	var matches=cars.filter(func(c):return c.body==body)
	if matches.is_empty():return
	var driver=matches[0]
	driver.alarm=maxf(driver.alarm,minf(2.4,.4+severity*.14))
	driver.cruise=maxf(1.6,driver.cruise*(1.-minf(.42,.025*severity)))
	for v in cars:
		if v.body.position.distance_squared_to(body.position)<225.:v.caution=4.

# A reserved three-point turn on clear stretches. At full lock the two
# outside arcs and the reverse arc give exactly two lane widths of offset.
func reserve(c:Vehicle):
	if c.entry or c.passing or absf(c.s)<23. or absf(c.s)>124.:return
	if private_car!=null and private_car.boarding!=null:return
	for v in cars:
		if v==c:continue
		var gap=(v.body.position-c.body.position).dot(c.dir)
		if v.dir==c.dir and gap> -12. and gap<6.:return
		if v.dir==-c.dir and gap> -12. and gap<26.:return
	var center=c.dir*(c.s-2.8)
	var query=PhysicsShapeQueryParameters3D.new()
	query.shape=BoxShape3D.new()
	query.shape.size=Vector3(7.7,1.15,11.8)
	query.transform=Transform3D(c.body.basis,center+Vector3.UP*.78)
	query.collision_mask=1|8|2|64
	if get_world_3d().direct_space_state.intersect_shape(query,1):return
	c.stage=1
	c.angle=0.
	c.anchor=c.s
	c.backing=0.
	c.speed=0.
	c.stop_light=true
	c.material.set_shader_parameter("braking",1.)
	indicate(c,-1)
	manoeuvres.append(c)
	reversals+=1

func turn_step(c:Vehicle,dt):
	if c.alarm>0.:
		c.alarm=maxf(0.,c.alarm-dt)
		return
	var angle=c.angle
	var pos=c.body.position
	var back=c.backing
	if c.stage==1:
		back=minf(2.8,back+dt*1.6)
		pos-=c.dir*(back-c.backing)
	else:
		var end=[0.,0.,LOCK,PI-LOCK,PI][c.stage]
		angle=minf(end,c.angle+dt*.51)
		var arc=RADIUS*(-1. if c.stage==3 else 1.)
		pos+=arc*(c.dir*(sin(angle)-sin(c.angle))+c.lateral*(cos(angle)-cos(c.angle)))
	var axis=c.dir.rotated(Vector3.UP,angle)
	var basis=Basis(Vector3.UP,atan2(-axis.x,-axis.z))
	if c.clearance_query==null:
		c.clearance_query=PhysicsShapeQueryParameters3D.new()
		c.clearance_query.shape=c.body.get_child(0).shape
		c.clearance_query.collision_mask=1|2|4|8|64
		c.clearance_query.exclude=[c.body.get_rid()]
	var q=c.clearance_query
	q.transform=Transform3D(basis,pos+Vector3.UP*.745)
	if get_world_3d().direct_space_state.intersect_shape(q,1):return
	c.body.transform=Transform3D(basis,pos)
	c.angle=angle
	c.backing=back
	c.s=pos.dot(c.dir)
	if c.stage==1 and back>=2.8 or c.stage==2 and angle>=LOCK or c.stage==3 and angle>=PI-LOCK:
		c.stage+=1
	elif c.stage==4 and angle>=PI:
		c.stage=0
		manoeuvres.erase(c)
		c.s=-c.s
		c.turn=0
		c.planned=-1
		c.delay=0.
		c.retry=12.
		change_lane(c,c.lane^1)
		indicate(c,0)
		escapes+=1

# Only stopped drivers with a clear exit compete. Never grant a second
# approach until the rear of the last car or the pedestrian group is clear.
func arbitrate(dt):
	release_time-=dt
	if occupied() or signal_box.walking or (signal_box.requested and signal_box.next_walk<=0.) or get_parent().crossing():
		priority_car=null
		return
	var candidate=null
	for c in cars:
		if c.entry or c.stage or absf(c.s-STOP)>.35 or c.speed>.4:
			c.stopped=0.
			continue
		c.stopped+=dt
		if c.alarm>0. or c.incident>0. or c.stopped<.58 or c.cruise<=0. or not exit_clear(c):continue
		if c==priority_car and release_time>0.:return
		if candidate==null or c.stopped>candidate.stopped or (c.stopped==candidate.stopped and c.index<candidate.index):
			candidate=c
	if priority_car and release_time<=0.:priority_car.stopped=0.
	priority_car=candidate
	release_time=1.6

func drive(dt:float):
	if signal_box.outage:arbitrate(dt)
	cooldown=maxf(0.,cooldown-dt)
	# District bodies only move outside this drive pass.
	crossing_cars.clear()
	for van in district_cars:
		if absf(van.s)<5.65 and van.body.visible:
			crossing_cars.append(van.body.position)
			crossing_cars.append(van.dir)
	cycle_tick+=1
	var hero:=player.position
	var velocity:=player.velocity
	var hero_moving:=velocity.length_squared()>.16
	var on_foot:=player.collision_layer!=0
	var queued:=0
	var lights:bool=daylight<.44 or storm>.54
	if lights!=night:
		night=lights
		for v in cars:v.material.set_shader_parameter("lamps",float(night))
	for c in cars:
		if c.stage:
			turn_step(c,dt)
			continue
		c.retry=maxf(0.,c.retry-dt)
		if c.planned<0 and c.s> -28. and c.s<=STOP:plan(c)
		if not c.entry and c.planned>=0 and c.s<=STOP and cycle_tick%30==c.index%30:reroute(c)
		if c.indicator!=0:
			c.blink_time+=dt
			if c.blink_time>=.35:
				c.blink_time-=.35
				var previous=c.material.get_shader_parameter("signal_side")
				c.material.set_shader_parameter("signal_side",float(c.indicator) if previous==0. else 0.)
		if c.passing:pass_step(c)
		var ahead:=fposmod(c.lead.s-c.s,2.*LIMIT)-GAP if c.lead!=c else INF
		if c.lead!=c and not c.passing and ahead>6. and ahead<15. and cycle_tick%5==c.index%5:
			try_pass(c,ahead+GAP,offset(c.lead),c.lead.body,true)
		if c.passing and c.lead.body==c.passed_body:
			if c.lead.s<c.s:
				relink()
				ahead=fposmod(c.lead.s-c.s,2.*LIMIT)-GAP
			elif c.lead.s-c.s>7. or absf(c.shift)>2.24:
				ahead=INF
		var room:float=ahead
		var profile:=c.index%4
		var origin:=c.body.position
		if on_foot and hero.distance_squared_to(origin)<784.:
			var projected_gap:float=conflict_gap(hero-origin,c.dir,c.speed,velocity)
			if projected_gap<room:
				room=projected_gap
				predictions+=1
		if ahead<23. and ahead>0. and c.lead!=c:
			var closing:float=maxf(0.,c.speed-c.lead.speed)
			var buffer=closing*REACTION[profile]+.12*closing*closing
			room=maxf(0.,ahead-buffer)
		if c.lead!=c and c.lead.blocked and ahead>0.:room=maxf(0.,ahead-6.2)
		for v in manoeuvres:
			if c.axis!=v.axis:continue
			var distance=v.anchor*v.dir.dot(c.dir)-c.s
			if distance>0.:room=minf(room,distance-11.)
		# Queue offstage until the far end of this lane is free.
		if c.s>130.:
			var start=HEADINGS[c.origin]
			var spawn=-start*LIMIT+start.cross(Vector3.UP)*LANE
			if hero.distance_squared_to(spawn)<81.:
				room=minf(room,LIMIT-c.s)
			if c.origin!=c.lane:
				for v in cars:
					if v.lane==c.origin and absf(v.s)>LIMIT-GAP-.2:
						room=minf(room,LIMIT-c.s)
						break
		var allowed=c==priority_car if signal_box.outage else signal_box.open(c.axis)
		if not c.entry and c.s<=STOP and (not allowed or (c.s> -22. and not exit_clear(c))):
			room=minf(room,STOP-c.s)
		var hero_axis:=hero.dot(c.dir)
		var longitudinal:=hero_axis-c.s
		var lane_offset:=offset(c)
		var danger:=absf(hero.dot(c.lateral)-lane_offset)<1.31
		if not danger and hero_moving:
			var predicted:=hero+velocity*clampf(longitudinal/8.,0.,.48)
			danger=absf(predicted.dot(c.lateral)-lane_offset)<1.52
		# Do not enter with a blocked exit. Keep the centre available to the other street.
		if not c.entry and c.s<=STOP and c.s> -26.:
			var exit_s=hero_axis
			if (danger and exit_s>STOP and (exit_s<ARC or (c.turn==0 and exit_s<14.8))) or ahead+c.s<10.95:
				room=minf(room,STOP-c.s)
		var person:bool=longitudinal>0 and longitudinal<17 and danger and (private_car==null or not private_car.occupied)
		var obstacle:bool=person
		var obstruction:float=longitudinal if person else INF
		for pos in pedestrians:
			var along:float=pos.dot(c.dir)-c.s
			if along>0. and along<20. and absf(pos.dot(c.lateral)-lane_offset)<1.56:
				obstacle=true
				obstruction=minf(obstruction,along)
				room=minf(room,along-3.85)
		# Side streets yield until they enter the junction. Once committed,
		# reserve the whole width until the rear bumper clears the second lane.
		if absf(c.s)>27. and c.body.visible:
			for i in range(0,crossing_cars.size(),2):
				if crossing_cars[i+1].dot(c.dir)!=0.:continue
				var distance:float=(crossing_cars[i]-origin).dot(c.dir)
				if distance>0. and distance<19.:
					room=minf(room,distance-5.3)
		# A former player car may now be parked across a lane.
		for parked in left_cars:
			var gap=parked.position-origin
			var ahead_static=gap.dot(c.dir)
			if ahead_static<=0. or ahead_static>23.:continue
			var width=absf(parked.basis.z.dot(c.lateral))*2.4+absf(parked.basis.x.dot(c.lateral))
			if absf(gap.dot(c.lateral))<1.12+width:
				if not c.passing and cycle_tick%5==c.index%5:try_pass(c,ahead_static,parked.position.dot(c.lateral),parked)
				if c.passing and c.passed_body==parked and ahead_static>7.:continue
				room=minf(room,ahead_static-6.)
				obstacle=true
				obstruction=minf(obstruction,ahead_static)
		# Project the private sedan onto the approaching lane, including sideways slides.
		if private_car!=null and absf(private_car.position.dot(c.dir)-c.s)<34.:
			var relative:Vector3=private_car.position-origin
			var projected:=relative.dot(c.dir)
			if projected>0. and projected<23.:
				var body_axis=private_car.basis.z
				var half_length=2.44*absf(body_axis.dot(c.dir))+.99*absf(body_axis.dot(c.lateral))
				var half_width=2.44*absf(body_axis.dot(c.lateral))+.99*absf(body_axis.dot(c.dir))
				var road_pos=private_car.position.dot(c.dir)
				var transverse=private_car.position.dot(c.lateral)
				var horizon=clampf((projected-half_length-2.4)/maxf(1.,c.speed-private_car.velocity.dot(c.dir)),0.,1.15)
				var side_now=relative.dot(c.lateral)
				var side_next=side_now+private_car.velocity.dot(c.lateral)*horizon
				var reserved=minf(absf(side_now),absf(side_next))<1.09+half_width or side_now*side_next<0.
				if not c.passing and c.axis==0:
					# Reserve the full curved swept path before the lead bumper reaches the tree.
					for delta in [-4.,0.,4.]:
						if absf(transverse-lane_at(c,road_pos+delta))<1.09+half_width:
							reserved=true
				if private_car.boarding!=null:
					var doorstep=private_car.boarding-origin
					reserved=reserved or absf(doorstep.dot(c.lateral))<1.56
				if reserved:
					if not c.passing and cycle_tick%5==c.index%5:try_pass(c,projected,transverse)
					if c.passing and c.passed_body==private_car and projected>7.:reserved=false
				if reserved:
					room=minf(room,projected-3.54-half_length)
					obstacle=true
					obstruction=minf(obstruction,projected)
					if not c.entry and c.s<=STOP and projected+c.s<(14. if c.turn==0 else ARC)+half_length:
						room=minf(room,STOP-c.s)
		if obstacle:
			if person:room=minf(room,longitudinal-3.85)
			if not c.blocked:brakes+=1
			c.delay+=dt
			if c.delay>1.3 and c.speed<.5 and obstruction<7 and cooldown<=0:
				horn.position=origin
				if audio_on:horn.play()
				horns+=1
				cooldown=7.
		else:c.delay=0.
		c.blocked=obstacle
		c.blocked_time=c.blocked_time+dt if room<.3 and c.speed<.2 and signal_box.open(c.axis) else 0.
		if c.incident<=0. and (c.delay>3.5+.24*(c.index%4) or (c.blocked_time>7.5 and c.lead!=c and c.lead.blocked)) and c.speed<.1 and c.retry<=0. and c.alarm<=0.:
			c.retry=1.
			reserve(c)
			if c.stage:continue
		var cruise:float=c.cruise*(1.-.33*storm)*(.94+.06*daylight)
		if signal_box.outage and absf(c.s)<19.:cruise=minf(cruise,4.4)
		if c.flee>0.:
			c.flee=maxf(0.,c.flee-dt)
			if c.alarm<=0.:cruise*=1.14
		elif c.caution>0.:
			c.caution=maxf(0.,c.caution-dt)
			cruise*=.64
		if c.turn!=0 and absf(c.s)<8.:cruise=minf(cruise,5.6)
		var ice:=0. if storm==0. else smoothstep(.58,.88,sin(.22*origin.x+.074*origin.z)*cos(.19*origin.z-.09*origin.x))
		var slick:=storm*(.35+.65*ice)
		var deceleration:float=4.2-slick*ICE_LOSS[profile]
		var target:float=minf(cruise*(1.-.14*slick),sqrt(2.*deceleration*maxf(0.,room)))
		if c.incident>0.:
			c.incident=maxf(0.,c.incident-dt)
			target=0.
		if c.alarm>0.:
			c.caution=2.8
			c.alarm=maxf(0.,c.alarm-dt)
			target=0.
		if c.speed<.2 and room<1.:queued+=1
		var slow=target<c.speed-.03 or target<.3
		if slow!=c.stop_light:
			c.stop_light=slow
			c.material.set_shader_parameter("braking",float(slow))
		c.speed=move_toward(c.speed,target,dt*(6.7 if obstacle else 4.65 if slow else THROTTLE[profile]))
		var delta=minf(c.speed*dt,maxf(0.,room))
		if delta<c.speed*dt:c.speed=delta/dt
		if c.s<=STOP and c.s+delta>STOP:c.entry=true
		c.s+=delta
		if c.entry and c.s>=ARC and c.turn!=0 and c.lane!=c.planned:
			change_lane(c,c.planned)
			turns+=1
			indicate(c,0)
		if c.entry and c.s>10.9:
			c.entry=false
			c.axis=c.lane/2
			c.turn=0
			passages+=1
		if c.s>LIMIT:
			c.s-=2.*LIMIT
			c.journeys+=1
			c.planned=-1
			c.turn=0
			c.shift=0.
			c.passing=false
			indicate(c,0)
			if c.origin!=c.lane:
				change_lane(c,c.origin)
				c.axis=c.lane/2
			c.initial=false
		locate(c)
		c.ride.motion(c.mesh,c.body,c.speed,hero,dt)
		if cycle_tick%6==c.index%6 or not c.initial:
			c.initial=true
			var distance=hero.distance_to(c.body.position)
			var drawn:bool=distance<distance_limit and absf(c.s)<139.
			if c.body.visible!=drawn:c.body.visible=drawn
			var layer:=4 if drawn else 0
			if c.body.collision_layer!=layer:c.body.collision_layer=layer
			c.audible=distance<motor_range and c.body.visible
			if c.audible:
				if audio_on and not c.motor.playing:c.motor.play(.12*c.index)
				c.motor.pitch_scale=(.74+c.ride.d.rpm*.00021 if c.ride.live else .73+.068*c.speed)+.018*(c.index%4)
				c.motor.volume_db=-19.+.52*c.speed-(7. if private_car and private_car.cockpit.enabled else 0.)
			elif c.motor.playing:c.motor.stop()

	peak_queue=maxi(peak_queue,queued)

func hush():
	audio_on=false
	horn.stop()
	for c in cars:c.motor.stop()

func _exit_tree():
	hush()
	for c in cars:
		c.lead=null
