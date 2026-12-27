extends Node
var scene
var clock=0.
var next_event=22.
var active=""
var remaining=0.
var driver
var helper
var rival
var event_age=0.
var location=Vector3.ZERO
var reward=0
var count=0
var rng=RandomNumberGenerator.new()
var marker=Label3D.new()
var district_van=null
var roadside_actor
var roadside_start=Vector3.ZERO
var roadside_end=Vector3.ZERO
func setup(world):
	scene=world
	process_mode=Node.PROCESS_MODE_PAUSABLE
	rng.randomize()
	marker.font_size=42
	marker.pixel_size=.007
	marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	marker.no_depth_test=false
	marker.modulate=Color("f9d28c")
	marker.outline_size=8
	marker.hide()
	scene.street.add_child(marker)
	roadside_actor=preload("res://resident.gd").new()
	scene.add_child(roadside_actor)
	roadside_actor.outfit(53,scene.street)
	roadside_actor.hide()
func start_event(kind):
	if active!="":return false
	var at=scene.player.position
	event_age=0.
	if kind=="Остановка в районе":return district_stop()
	if kind=="Ссора прохожих":
		for a in scene.city.walkers:
			if a.hp<100 or a.engaged or a.in_road or a.fear>0. or a.visual.position.distance_squared_to(at)>625.:continue
			for b in scene.city.walkers:
				if a==b or b.hp<100 or b.engaged or b.in_road or b.fear>0. or b.visual.position.distance_squared_to(a.visual.position)>3.1:continue
				helper=a
				rival=b
				location=(a.visual.position+b.visual.position)*.5
				active=kind
				remaining=12.
				reward=0
				count+=1
				return true
		return false
	var choices=scene.city.traffic.cars.filter(func(c):return c.body.visible and not c.entry and not c.stage and not c.passing and absf(c.s)>15. and absf(c.s)<39. and c.body.position.distance_squared_to(at)<1600.)
	if choices.is_empty():return false
	driver=choices[rng.randi_range(0,choices.size()-1)]
	location=driver.body.position
	active=kind
	remaining=38.
	driver.incident=remaining
	driver.caution=remaining
	driver.alarm=1.
	reward=0
	var people=scene.city.walkers.filter(func(w):return w.hp>0 and not w.engaged and not w.in_road and w.fear<=0. and w.visual.position.distance_squared_to(location)<200.)
	helper=people[0] if not people.is_empty() else null
	if helper:
		helper.wait=5.
		helper.visit=10.
	count+=1
	return true
# Only start on a clear stretch, and reserve the car until its driver returns.
func district_stop():
	var at=scene.player.position
	var space=scene.get_world_3d().direct_space_state
	for v in scene.quarters.vans:
		if not v.body.visible or v.incident>0. or v.state.wear>.7 or v.speed<.5:continue
		if v.body.position.distance_squared_to(at)>900.:continue
		var along=v.body.position.dot(v.dir)
		if minf(absf(along),minf(absf(absf(along)-52.),absf(absf(along)-106.)))<10.:continue
		var lateral=v.dir.cross(Vector3.UP)
		var start=v.body.position+lateral*1.14-v.dir*.65
		var end=start+lateral*1.5
		var query=PhysicsShapeQueryParameters3D.new()
		query.shape=CapsuleShape3D.new()
		query.shape.radius=.28
		query.shape.height=1.6
		query.collision_mask=13
		query.exclude=[v.body.get_rid()]
		var clear=true
		for i in 4:
			query.transform=Transform3D(Basis.IDENTITY,start.lerp(end,i/3.)+Vector3.UP*.9)
			if not space.intersect_shape(query,1).is_empty():clear=false
		if not clear:continue
		if v.ai.mode!="drive":continue
		district_van=v
		roadside_start=start
		roadside_end=end
		location=v.body.position
		v.speed=0.
		v.incident=16.
		active="Остановка в районе"
		remaining=15.
		reward=0
		count+=1
		roadside_actor.position=start
		roadside_actor.show()
		return true
	return false

func commands():
	if active=="" or reward>0 or scene.player.position.distance_squared_to(location)>24. or scene.driving.mode!=scene.driving.WALK:return []
	return [["assist98","Разнять прохожих • 50¢" if rival else "Помочь водителю • 50¢"]]
func assist():
	if commands().is_empty():return false
	reward=50
	scene.life.earnings+=reward
	scene.life.wallet+=reward
	scene.life.show_note("Спасибо за помощь! +50¢")
	scene.life.checkpoint_file()
	remaining=minf(remaining,3.)
	return true
func finish():
	if driver and scene.city.traffic.cars.has(driver):driver.incident=0.
	if district_van:
		district_van.incident=0.
		district_van=null
	roadside_actor.hide()
	active=""
	driver=null
	if helper and rival:
		helper.wait=0.
		rival.wait=0.
	helper=null
	rival=null
	marker.hide()
	next_event=clock+rng.randf_range(24.,42.)
func _physics_process(dt):
	if scene.life.inside or not scene.city.is_physics_processing():return
	clock+=dt
	if active=="":
		if clock>next_event:
			if not start_event(["Поломка автомобиля","Аварийная остановка","Ссора прохожих","Остановка в районе"][rng.randi_range(0,3)]):next_event=clock+5.
		return
	remaining-=dt
	event_age+=dt
	if district_van:
		if not district_van.body.visible or district_van.state.wear>.85:
			finish()
			return
		var phase=minf(smoothstep(0.,1.4,event_age),smoothstep(0.,1.4,remaining))
		var next=roadside_start.lerp(roadside_end,phase)
		var motion=next-roadside_actor.position
		if motion.length_squared()>.00001:roadside_actor.rotation.y=atan2(-motion.x,-motion.z)
		roadside_actor.position=next
		roadside_actor.animate(dt,motion.length()/dt,0.,scene.city.time,next.distance_to(scene.player.position))
		location=district_van.body.position
	elif rival:
		if helper.hp<100 or rival.hp<100 or helper.fear>0. or rival.fear>0. or reward>0:
			finish()
			return
		for i in 2:
			var actor=helper if i==0 else rival
			var other=rival if i==0 else helper
			actor.wait=.3
			actor.speed=0.
			var v=other.visual.position-actor.visual.position
			actor.visual.rotation.y=atan2(-v.x,-v.z)
			if v.length_squared()<3.2:
				var strike=pow(maxf(0.,sin(event_age*4.4+i*PI)),4.)
				actor.visual.pose("Chest",.12+.27*strike)
				actor.visual.pose("ArmR",-.64-1.08*strike,0,.2)
				actor.visual.pose("ElbowR",-1.02+.91*strike)
		location=(helper.visual.position+rival.visual.position)*.5
	else:
		if not scene.city.traffic.cars.has(driver):
			finish()
			return
		location=driver.body.position
	marker.position=location+Vector3.UP*2.7
	marker.text=active if reward==0 else "Помощь оказана"
	marker.visible=scene.player.position.distance_squared_to(location)<900.
	if remaining<=0.:finish()
