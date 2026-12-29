extends Node3D
# Neighbourhood residents share a pool of rigs. Each visit follows a real
# shopfront, so the turn into a doorway is independent of the street grid.
var shops=[]
var locals=[]
var drivers=[]
var debris=[]
class DistrictCar:
	const Ride=preload("res://ride105.gd")
	var ride:Ride
	const Driver=preload("res://motorist.gd")
	var ai:Driver
	var body:AnimatableBody3D
	var mat:ShaderMaterial
	var state
	var base:Vector3
	var dir:Vector3
	var s:float
	var speed:=0.
	var incident:=0.
	var alert:=0.

var vans:Array[DistrictCar]=[]
var across_x:Array[DistrictCar]=[]
var across_z:Array[DistrictCar]=[]
var spawn_query:=PhysicsShapeQueryParameters3D.new()
var town
var clock
const City=preload("res://living.gd")
var city:City
var trims=[]
var tick=0
var routes=[]
var previous_zone=Vector3.INF
var walkers:Array[City.Walker]=[]
var brain=preload("res://city_ai.gd").new()
var visits=0
var leisure_count=0
var activity_clock=0.
const UP=Vector3.UP
const R=Vector3.RIGHT
const B=Vector3.BACK

func setup(scene):
	town=scene.street
	scene.driving.car.collision_alert.connect(crash)
	city=scene.city
	build_routes()
	clock=scene.winter.calendar
	shops=town.district.doors
	brain.setup(routes,shops)
	city.calendar=clock
	for prop in town.breakables:
		if prop.has_signal("shattered"):prop.shattered.connect(report.bind("debris",9.))
	city.traffic.district_cars=vans
	for i in 6:trims.append(coachwork(i))
	for slot in town.parking:
		slot.model_type=(slot.plate-509)%6
		if slot.model_type==0:slot.state.coating.set_shader_parameter("paint",Color("de9129"))
		slot.custom_trim=fit(slot.state.node,slot.model_type,slot.state.coating)
	for c in city.traffic.cars:fit(c.mesh,c.index%6,c.material)
	for i in 3:
		var driver=preload("res://resident.gd").new()
		add_child(driver)
		driver.outfit(50+i,town)
		driver.hide()
		drivers.append(driver)
	for i in 12:
		var actor=preload("res://resident.gd").new()
		add_child(actor)
		actor.outfit(i+20,town)
		actor.hide()
		var body=CharacterBody3D.new()
		body.motion_mode=CharacterBody3D.MOTION_MODE_FLOATING
		body.collision_mask=13
		body.collision_layer=0
		add_child(body)
		var capsule=CollisionShape3D.new()
		capsule.shape=CapsuleShape3D.new()
		capsule.shape.radius=.29
		capsule.shape.height=1.6
		capsule.position.y=.99
		body.add_child(capsule)
		locals.append({"actor":actor,"body":body,"id":-1,"stage":0,"delay":0.,"blocked":0.})
	for i in 8:
		for side in [-1,1]:
			var dir=(R if i>=4 else B)*side
			var base=(B if i>=4 else R)*[-106.,-52.,52.,106.][i%4]+dir.cross(UP)*1.48
			var body=AnimatableBody3D.new()
			body.sync_to_physics=false
			body.collision_layer=0
			body.collision_mask=0
			body.rotation.y=atan2(-dir.x,-dir.z)
			body.hide()
			add_child(body)
			var box=CollisionShape3D.new()
			box.shape=BoxShape3D.new()
			box.shape.size=Vector3(1.86,1.34,4.78)
			box.position.y=.745
			body.add_child(box)
			var model=MeshInstance3D.new()
			model.mesh=town.garage.moving
			model.cast_shadow=0
			var mat=town.polished(preload("res://coach.gdshader"))
			var k=vans.size()%6
			mat.set_shader_parameter("paint",Color(city.traffic.PALETTE[k]))
			model.material_override=mat
			body.add_child(model)
			fit(model,k,mat)
			var state=town.garage.register(model,body,mat)
			town.garage.fleet.erase(state)
			town.garage.district.append(state)
			town.shade(UP*.021,2.95,6.12).reparent(body,false)
			var start=fposmod(i*67.+side*49.,258.)-129.
			body.position=base+dir*start
			var van:=DistrictCar.new()
			van.ride=preload("res://ride105.gd").new(k)
			van.ai=preload("res://motorist.gd").new(vans.size())
			van.body=body
			van.mat=mat
			van.state=state
			van.base=base
			van.dir=dir
			if dir.x==0.:across_x.append(van)
			else:across_z.append(van)
			van.s=start
			vans.append(van)

func fit(parent,k,mat):
	var trim=MeshInstance3D.new()
	trim.mesh=trims[k]
	trim.material_override=mat
	trim.cast_shadow=0
	trim.visibility_range_end=66.
	parent.add_child(trim)
	return trim

# Six coachbuilt configurations on the same wheelbase. Colour slots match coach.gdshader.
func piece(st,p,size,key,angle=0.):
	var box=BoxMesh.new()
	box.size=size
	var data=box.get_mesh_arrays()
	var basis=Basis(R,angle)
	for i in data[Mesh.ARRAY_INDEX]:
		st.set_color(Color(key*.1,0.,0.))
		st.set_normal(basis*data[Mesh.ARRAY_NORMAL][i])
		st.add_vertex(p+basis*data[Mesh.ARRAY_VERTEX][i])

func coachwork(k):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for d in [-1,1]:
		piece(st,Vector3(d*.37,1.01,.26),Vector3(.32,.16,.13),3)
		piece(st,Vector3(d*.34,1.02,1.16),Vector3(.57,.14,.12),3)
		piece(st,Vector3(d*.89,1.09,-.77),Vector3(.15,.105,.07),1)
	piece(st,Vector3(0,1.03,-.74),Vector3(1.42,.09,.19),3)
	preload("res://coach105.gd").build(st,k,self)
	st.index()
	return st.commit()

func assign():
	var here=city.player.position
	for i in shops.size():
		var shop=shops[i]
		var distance=shop.door.distance_squared_to(here)
		var a=shop.guest
		if a!=null:
			if distance>pow(city.radius+10.,2):
				a.actor.hide()
				a.id=-1
				shop.guest=null
			continue
		if distance>city.radius*city.radius:continue
		for slot in locals:
			if slot.id>=0:continue
			slot.id=i
			shop.guest=slot
			slot.stage=0
			slot.delay=0.
			slot.blocked=0.
			slot.body.position=shop.path[0]
			slot.actor.position=slot.body.position
			slot.actor.show()
			break

func visit(a,dt):
	var shop=shops[a.id]
	var actor=a.actor
	var body=a.body
	var speed=0.
	var open=clock.hour>=shop.opens and clock.hour<shop.closes
	if a.delay>0.:
		a.delay-=dt
		if a.delay<=0.:
			actor.show()
	elif not open and a.stage==0:
		actor.hide()
		a.delay=8.
	else:
		var gap=shop.path[a.stage]-body.position
		if gap.length()<.13:
			if a.stage==2 and open:
				visits+=1
				actor.hide()
				a.delay=6.+a.id%9
			elif a.stage==4:a.delay=1.+a.id%5
			a.stage=(a.stage+1)%5
		else:
			var dir=gap.normalized()
			actor.rotation.y=rotate_toward(actor.rotation.y,atan2(-dir.x,-dir.z),dt*4.4)
			var step=dir*dt*(actor.fear*1.54+1.07+.08*(a.id%5)+city.storm*.21)
			var before=body.position
			if before.distance_squared_to(city.player.position)>.84 or dir.dot(city.player.position-before)<0.:
				body.move_and_collide(step)
			speed=body.position.distance_to(before)/dt
			a.blocked=a.blocked+dt if speed<.1 else 0.
			if a.blocked>1.3:
				a.stage=4 if a.stage<3 else 0
				a.blocked=0.
				a.delay=.7
			actor.position=body.position
	if actor.visible:
		actor.activity="push" if a.stage==2 and body.position.distance_to(shop.path[2])<.84 else ""
		actor.cold=city.storm
		actor.fear=maxf(0.,actor.fear-dt*.42)
		actor.animate(dt,speed,0.,city.time,actor.position.distance_to(city.player.position))

func roll(v:DistrictCar,dt:float):
	var pos:Vector3=v.body.position
	var observer:Vector3=city.player.position
	var side:Vector3=v.dir.cross(UP)
	var near:bool=pos.distance_squared_to(observer)<city.traffic.distance_limit**2
	if near!=v.body.visible:
		v.body.visible=near
		v.body.collision_layer=4 if near else 0
	v.incident=maxf(0.,v.incident-dt)
	var pace=(6.2-city.storm*1.9)*(1.-v.state.wear*.65)
	if v.state.flats:pace=minf(2.2,pace)
	if v.incident>0. or v.state.wear>=.94:pace=0.
	var limit=145.-v.s
	if near:
		for obstacle in [city.player,city.private_car]:
			if obstacle==null:continue
			var gap=obstacle.position-pos
			if gap.dot(v.dir)>0. and absf(gap.dot(side))<(1.58 if obstacle==city.player else 2.19+1.4*absf(obstacle.basis.z.dot(side))):
				limit=minf(limit,gap.dot(v.dir)-5.9)
		for parked in city.traffic.left_cars:
			var gap=parked.position-pos
			if gap.dot(v.dir)>0. and absf(gap.dot(side))<2.19+1.4*absf(parked.basis.z.dot(side)):
				limit=minf(limit,gap.dot(v.dir)-5.9)
		if v.s>=-23. and v.s<=-5.65:
			for c in city.traffic.cars:
				if c.dir.dot(v.dir)!=0.:continue
				var approach=(pos-c.body.position).dot(c.dir)
				if approach> -5. and approach<16.:
					limit=minf(limit,-6.8-v.s)
		var heading:Vector3=v.dir
		for other in (across_x if heading.x!=0. else across_z):
			var direction:Vector3=other.dir
			var other_body:Node3D=other.body
			var gap:=other_body.position-pos
			var ahead:=gap.dot(heading)
			if ahead<=0. or ahead>=14.:continue
			var theirs:=-gap.dot(direction)
			if theirs> -4.8 and theirs<12. and (theirs<ahead or (theirs==ahead and v.dir.x==0.)):
				limit=minf(limit,ahead-5.8)
		if tick%12==0:
			v.mat.set_shader_parameter("braking",float(limit<6.))
			v.mat.set_shader_parameter("lamps",float(city.traffic.night))
	v.ai.update(self,v,dt,limit,pace)
	v.ride.motion(v.state.node,v.body,v.speed,observer,dt)

func _physics_process(dt):
	tick+=1
	activity_clock+=dt
	brain.background(activity_clock,clock.hour)
	if tick%24==2:debris=get_tree().get_nodes_in_group("world_debris")
	if tick%15==1:
		assign()
		distribute()
	var observer:=city.player.position
	var active_range:=(city.traffic.distance_limit+4.)**2
	for w in walkers:
		if w.route<0:continue
		var rate:=1
		if not w.in_road and not w.engaged and w.hp==100 and w.fear<=0. and w.recovery<=0.:
			var d:=w.visual.position.distance_squared_to(observer)
			rate=4 if d>784. else (2 if d>196. else 1)
		if (w.index+tick)%rate==0:patrol(w,dt*rate)
	check_engines(town.garage.district,dt,observer)
	check_engines(town.garage.fleet,dt,observer)
	for a in locals:
		if a.id>=0:visit(a,dt)
	for v in vans:
		if v.body.visible or v.ai.actor or v.body.position.distance_squared_to(observer)<active_range:
			roll(v,dt)
		elif (tick+v.ai.index)%6==0:
			roll(v,dt*6.)
	incidents(dt)

func check_engines(group:Array,dt:float,observer:Vector3):
	for state in group:
		if not state.engine_fx or (state.wear<.7 and not state.engine_fx.dirty):continue
		if state.engine_fx and state.engine_fx.tick(dt,state.wear,state.node.is_visible_in_tree() and state.node.global_position.distance_squared_to(observer)<900.):
			state.coating.set_shader_parameter("paint",Color("292725"))
			get_parent().fight.panic(state.node.global_position,14.,"fire")

func _exit_tree():
	for shop in shops:shop.guest=null
	if is_instance_valid(city):city.traffic.district_cars=[]
	town=null
	clock=null
	city=null

# Short sidewalk segments between intersections, valid around the clock.
func build_routes():
	var roads=preload("res://chassis.gd")
	var cuts=[-146.,-106.,-52.,0.,52.,106.,146.]
	for axis in 2:
		var along=B if axis==0 else R
		var across=R if axis==0 else B
		for i in 5:
			var width=roads.WIDTH_X[i] if axis==0 else roads.WIDTH_Z[i]
			for j in 6:
				if i==2 and j in [2,3]:continue
				for sign_side in [-1,1]:
					var center=across*(roads.SPINES[i]+sign_side*(width*.5+1.36))
					routes.append([center+along*(cuts[j]+8.),center+along*(cuts[j+1]-8.)])
	for i in 16:
		var w=preload("res://living.gd").Walker.new()
		w.index=32+i
		w.style=i%4
		w.body=CharacterBody3D.new()
		w.body.collision_layer=0
		w.body.collision_mask=13
		w.body.motion_mode=CharacterBody3D.MOTION_MODE_FLOATING
		var c=CollisionShape3D.new()
		c.shape=CapsuleShape3D.new()
		c.shape.height=1.65
		c.shape.radius=.29
		c.position.y=.9
		w.body.add_child(c)
		add_child(w.body)
		w.visual=preload("res://resident.gd").new()
		add_child(w.visual)
		w.visual.outfit(w.index,town)
		w.visual.hide()
		walkers.append(w)
	city.extras=walkers

func distribute():
	if tick%120!=1 and city.player.position.distance_squared_to(previous_zone)<9.:return
	previous_zone=city.player.position
	var here=city.player.position
	for w in walkers:
		if w.route<0:continue
		if w.visual.position.distance_squared_to(here)>(city.radius+14.)**2 and not w.engaged and not w.rig:
			w.visual.hide()
			var record=brain.population[w.route]
			record.active=false
			record.hp=w.hp
			record.last_seen=w.memory_until
			record.pos=w.visual.position
			w.route=-1
	var free_index:=0
	while free_index<walkers.size() and walkers[free_index].route>=0:free_index+=1
	if free_index==walkers.size():return
	var near=[]
	for record in brain.population:
		if record.active or record.hp<=0:continue
		var distance=record.pos.distance_squared_to(here)
		if distance<city.radius**2 and distance>=3.:near.append([distance,record.id])
	near.sort_custom(func(a,b):return a[0]<b[0])
	for n in near:
		var id=n[1]
		var record=brain.population[id]
		var pos=record.pos
		var q=spawn_query
		q.shape=walkers[0].body.get_child(0).shape
		q.collision_mask=13
		q.transform=Transform3D(Basis.IDENTITY,pos+UP*.9)
		if not get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():continue
		var w:=walkers[free_index]
		w.route=id
		record.active=true
		w.style=record.style
		w.in_road=false
		w.axis=(brain.graph.get_point_position(record.next)-pos).normalized()
		w.lateral=w.axis.cross(UP)
		w.sign_dir=1.
		w.hp=record.hp
		w.death=0.
		w.recovery=0.
		w.wound=0.
		w.fear=0.
		w.anger=0.
		w.drift=Vector3.ZERO
		w.danger=record.threat
		w.memory_until=record.last_seen
		w.stalled=0.
		w.leisure_until=0.
		w.leisure_next=activity_clock+8.+float(id%11)
		w.visual.reading(false)
		w.visual.leisure=0
		w.visual.speaking=0.
		w.visual.position=pos
		w.body.position=pos
		w.visual.show()
		free_index+=1
		while free_index<walkers.size() and walkers[free_index].route>=0:free_index+=1
		if free_index==walkers.size():return

func patrol(w:City.Walker,dt:float):
	if w.hp<=0:
		clear_leisure(w)
		city.settle(w,dt)
		return
	if w.recovery>0.:
		clear_leisure(w)
		city.recover(w,dt)
		return
	if w.engaged:
		clear_leisure(w)
		return
	var mind=brain.population[w.route]
	var pos:=w.visual.position
	var dist=pos.distance_to(city.player.position)
	w.fear=maxf(0.,w.fear-dt)
	if dist<3. and city.time<w.memory_until:
		w.fear=1.
		w.danger=city.player.position
	if w.fear>0.:
		clear_leisure(w)
		if not w.in_road and (brain.graph.get_point_position(mind.next)-pos).dot(pos-w.danger)<0. and mind.prev!=mind.next:
			mind.next=mind.prev
			mind.plan.clear()
			mind.target=-1
	elif not w.in_road and dist<24. and w.leisure_next<=activity_clock and w.leisure_until<=0.:
		w.leisure_kind=1+w.route%3
		w.leisure_until=activity_clock+4.+float(w.route%4)
		w.visual.leisure=w.leisure_kind
		w.visual.reading(w.leisure_kind==1)
		# Two nearby free walkers can stop for a short conversation.
		for other in walkers:
			if other==w or other.in_road or other.route<0 or other.engaged or other.hp<100 or other.fear>0. or other.recovery>0. or other.leisure_until>0.:continue
			var gap=other.visual.position-pos
			if gap.length_squared()<.65 or gap.length_squared()>4.:continue
			mind.social=0.
			brain.population[other.route].social=0.
			city.conversation.emit(pos)
			w.leisure_kind=4
			other.leisure_kind=4
			other.leisure_until=w.leisure_until
			for member in [w,other]:
				member.visual.leisure=0
				member.visual.reading(false)
				member.visual.speaking=.8
			w.visual.rotation.y=atan2(-gap.x,-gap.z)
			other.visual.rotation.y=atan2(gap.x,gap.z)
			break
		leisure_count+=1
	if w.leisure_until>0.:
		if activity_clock>=w.leisure_until or dist>28.:clear_leisure(w)
		else:
			w.stride=0.
			w.visual.fear=0.
			w.visual.animate(dt,0.,0.,city.time,dist)
			return
	var dir:Vector3=brain.guide(w,mind,dt,activity_clock,clock.hour,city,vans)
	if dir.is_zero_approx():
		w.stride=0.
		w.visual.animate(dt,0.,0.,city.time,dist)
		return
	var pace=2.95 if w.fear>0 else 1.06+.11*w.style
	if dist<.94 and dir.dot(city.player.position-pos)>0.:pace=0.
	for other in walkers:
		if other==w or other.route<0:continue
		var delta:=other.visual.position-pos
		if delta.length_squared()<1.6 and delta.dot(dir)>.05:dir=(dir+dir.cross(UP)*.85).normalized()
	var step:=city.sweep(w,dir*dt*pace)
	w.stride=step.length()/dt
	w.stalled=w.stalled+dt if w.stride<.1 else 0.
	w.visual.rotation.y=rotate_toward(w.visual.rotation.y,atan2(-dir.x,-dir.z),dt*5.)
	w.visual.fear=minf(1.,w.fear)
	w.visual.animate(dt,w.stride,0.,city.time,dist)
	if w.hp<100:city.injury(w,dt)

func clear_leisure(w):
	if w.leisure_until<=0. and w.visual.leisure==0:return
	w.leisure_until=0.
	w.leisure_next=activity_clock+13.+float(w.route%7)
	w.visual.leisure=0
	w.visual.reading(false)
	w.visual.speaking=0.

func report(pos,kind,radius):
	brain.remember(pos,kind,activity_clock,radius)
	for v in vans:
		if v.body.position.distance_squared_to(pos)<radius*radius:
			v.alert=4. if kind=="shot" else 1.4
	for a in locals:
		if a.id>=0 and a.actor.position.distance_squared_to(pos)<radius*radius:
			a.actor.fear=1.
			a.stage=2 if a.stage in [1,2] else 4
	for w in city.walkers+walkers:
		if w.hp<=0 or w.engaged or w.visual.position.distance_squared_to(pos)>radius*radius:continue
		if kind=="crash" and w.style in [2,3] and not w.in_road and w.visual.position.distance_squared_to(pos)>16.:
			w.fear=0.
			w.memory_until=0.
			w.wait=2.3
			if w.route>=0:
				clear_leisure(w)
				brain.population[w.route].stop=activity_clock+2.3
				w.visual.look_at(Vector3(pos.x,w.visual.position.y,pos.z))
		elif kind in ["debris","crash"]:
			w.danger=pos
			city.frighten(w,2.4)

func crash(body,severity):
	if body and severity>2.:report(body.global_position,"crash",14.)
	for v in vans:
		if v.body==body:
			v.incident=3.
			town.garage.dent(v.state,severity*.085,v.state.node.to_local(get_parent().driving.car.position))
			return
	for state in town.garage.fleet:
		if state.lane and state.lane.body==body:
			town.garage.dent(state,severity*.085,state.node.to_local(get_parent().driving.car.position))
			return
	for slot in town.parking:
		if slot.hull==body:
			town.garage.dent(slot.state,severity*.085,slot.state.node.to_local(get_parent().driving.car.position))
			return

# A side impact requires physical contact, not just concurrent reservations.
var cooldown99=0.
var collisions99=0
func incidents(dt):
	cooldown99=maxf(0.,cooldown99-dt)
	if cooldown99>0.:return
	for a in vans:
		if not a.body.visible or a.speed<2.5:continue
		for b in (across_x if a.dir.x!=0. else across_z):
			if not b.body.visible:continue
			var gap:=b.body.position-a.body.position
			if absf(gap.x)>3.31 or absf(gap.z)>3.31:continue
			if gap.dot(a.dir*a.speed-b.dir*b.speed)<=0.:continue
			for v in [a,b]:
				town.garage.dent(v.state,.37,v.state.node.to_local((a.body.position+b.body.position)*.5))
				v.incident=4.
				v.speed=0.
			report(a.body.position,"crash",16.)
			collisions99+=1
			cooldown99=9.
			return
