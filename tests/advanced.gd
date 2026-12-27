extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func check(ok,label):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)
func run():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.resume()
	scene.events.next_event=99999.
	var p=scene.player
	p.set_physics_process(false)
	p.position=Vector3(52,.01,23)
	var q=scene.quarters
	var b=q.brain
	for i in 12:await physics_frame
	q.set_physics_process(false)
	scene.city.set_physics_process(false)
	print("POPULATION ",b.population.size()," graph ",b.graph.get_point_count()," shops ",b.stores.size())
	check(b.stores.size()>5 and b.population.size()==336,"address graph and persistent residents")
	var r=b.population[12]
	r.prev=12
	r.hunger=1.
	r.style=1
	r.energy=1.
	r.social=0.
	b.choose(r,12.,1.)
	check(r.task=="shop" and b.stores.has(r.target),"open store wins for hungry shopper")
	r.hunger=0.
	b.choose(r,2.,1.)
	check(r.task=="home" and r.target==r.home,"night return")
	var edge=b.crossings.keys()[0]
	r.prev=edge.x
	r.next=edge.y
	r.target=edge.y
	b.route(r,12.,2.,true)
	check(r.next!=edge.y and b.graph.are_points_connected(edge.x,edge.y),"detour without poisoning shared graph")
	check(b.conflict(Vector3(-5,0,0),Vector3(5,0,0),Vector3(1,0,-12),Vector3(0,0,7)) and not b.conflict(Vector3(-5,0,0),Vector3(5,0,0),Vector3(1,0,-12),Vector3(0,0,-7)),"crossing approach vs receding vehicle")
	var w=q.walkers.filter(func(x):return x.route>=0)[0]
	var record=b.population[w.route]
	scene.fight.panic(w.visual.position,18.)
	check(record.memory>q.activity_clock and w.fear>0. and b.events.back().kind=="shot","witness memory")
	var v=q.vans[5]
	v.s=24.
	v.body.position=v.base+v.dir*v.s
	v.body.show()
	v.speed=4.
	w.visual.position=v.body.position+v.dir*8.+v.dir.cross(Vector3.UP)*2.
	w.axis=-v.dir.cross(Vector3.UP)
	w.sign_dir=1.
	w.stride=2.
	w.visual.show()
	check(v.ai.hazard(q,v)<5.,"driver predicts pedestrian entering lane")
	var moved=0
	for i in 2000:b.background(1.+i/60.,13.)
	for m in b.population:
		if m.trips>0:moved+=1
	check(moved>=250 and b.distant_steps>5000,"background trips beyond rendered districts")
	for i in 30:b.remember(Vector3.ZERO,"fight",i,2.)
	check(b.events.size()==16,"bounded memory")
	for a in q.walkers:
		a.route=-1
		a.visual.hide()
	p.position=v.body.position+v.dir.cross(Vector3.UP)*5.
	v.alert=0.
	v.speed=0.
	v.ai.due=0.
	v.ai.retry=0.
	v.ai.gap=INF
	var parked=false
	var returned=false
	for i in 870:
		q.tick+=1
		q.activity_clock+=1./60.
		v.ai.update(q,v,1./60.,60.,6.)
		if v.ai.actor and v.ai.mode=="park":parked=true
		if parked and v.ai.mode=="drive" and v.speed>.4:returned=true
	check(parked and returned,"parking, visible exit and merge")
	# A person straddling both nominal lanes previously caused endless braking.
	v.s=20.
	v.speed=0.
	v.ai.due=INF
	v.ai.retry=0.
	v.body.position=v.base+v.dir*v.s
	p.position=Vector3(52.,.01,26.)
	var oncoming=q.vans[4]
	check(not v.ai.clear_opposite(q,v,59.),"defer manoeuvre while opposing traffic approaches")
	oncoming.s=-105.
	oncoming.body.position=oncoming.base+oncoming.dir*oncoming.s
	var closest=INF
	var bypassed=false
	for i in 800:
		q.tick+=1
		q.activity_clock+=1./60.
		q.roll(v,1./60.)
		if v.ai.mode=="bypass":bypassed=true
		closest=minf(closest,v.body.position.distance_to(p.position))
	print("BYPASS ",v.s," clearance ",closest," mode ",v.ai.mode)
	check(bypassed and v.s>32. and closest>1.7 and v.ai.mode=="drive","safe bypass of player on centre line")
	p.position=v.base+v.dir*25.+v.dir.cross(Vector3.UP)*5.
	v.s=25.
	v.body.position=v.base+v.dir*v.s
	v.ai.retry=0.
	v.incident=4.
	v.speed=0.
	v.ai.update(q,v,1./60.,0.,0.)
	check(v.ai.actor and v.ai.mode=="inspect","collision inspection")
	var u=q.vans[9]
	u.body.show()
	u.s=24.
	u.body.position=u.base+u.dir*u.s
	u.speed=0.
	var old_direction=u.dir
	u.ai.mode="reverse"
	u.ai.reverse_left=2.6
	var start=u.body.position
	var backed=0.
	for i in 340:
		q.activity_clock+=1./60.
		u.ai.update(q,u,1./60.,60.,6.)
		backed=maxf(backed,(start-u.body.position).dot(old_direction))
	print("REVERSE ",backed," ",u.ai.mode," heading ",u.dir)
	check(backed>2.5 and u.dir==-old_direction and u.ai.mode=="drive","reverse then turn around on empty street")
	var t=scene.city.traffic
	var old=t.cars
	t.cars=old.slice(0,2)
	var fast=t.cars[0]
	var slow=t.cars[1]
	for c in t.cars:
		c.lane=2
		c.dir=Vector3.RIGHT
		c.lateral=c.dir.cross(Vector3.UP)
		c.axis=1
		c.alarm=0.
		c.entry=false
		c.s=64. if c==fast else 82.
		c.cruise=7.6 if c==fast else 1.4
		c.speed=c.cruise
		t.locate(c)
	t.relink()
	var clearance=INF
	var overtakes=t.overtakes
	for i in 470:
		t.drive(1./60.)
		clearance=minf(clearance,fast.body.position.distance_to(slow.body.position))
	print("OVERTAKE ",t.overtakes-overtakes," closest ",clearance," s ",fast.s," ",slow.s)
	check(t.overtakes>overtakes and clearance>2.45 and fast.s>slow.s and not fast.passing,"AI passes slow traffic and returns safely")
	t.cars=old
	scene.pause_game()
	scene.city.hush()
	scene.driving.car.park()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.free()
	print("ADVANCED FAILURES ",failures)
	quit(failures)
