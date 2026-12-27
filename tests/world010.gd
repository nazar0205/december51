extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func check(ok,title):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",title)
func run():
	var s=preload("res://main.tscn").instantiate()
	root.add_child(s)
	s.resume()
	s.events.next_event=99999.
	s.player.set_physics_process(false)
	var q=s.quarters
	var g=s.street.garage
	var p=s.player
	p.position=Vector3(52.,.02,26.)
	for i in 12:await physics_frame
	var props=s.street.breakables.filter(func(b):return maxf(absf(b.position.x),absf(b.position.z))>49.)
	check(props.size()>32,"breakables distributed beyond main street")
	print("LIVING010 district breakables ",props.size()," all ",s.street.breakables.size())
	var bench=props.filter(func(b):return b.kind=="bench")[0]
	check(bench.burst(Vector3.RIGHT) and not bench.burst(Vector3.RIGHT),"district bench breaks once")
	for i in 3:await physics_frame
	check(bench.collision_layer==0 and get_nodes_in_group("world_debris").size()>=3,"debris and fragments")
	var w=q.walkers.filter(func(a):return a.route>=0 and a.visual.position.distance_to(p.position)<24.)[0]
	w.leisure_next=0.
	q.patrol(w,1./60.)
	check(w.leisure_until>0. and w.stride==0.,"district leisure stops walking")
	s.fight.panic(w.visual.position,5.)
	q.patrol(w,1./60.)
	check(w.leisure_until==0. and w.visual.leisure==0 and w.fear>0.,"leisure interrupted by danger")
	q.set_physics_process(false)
	var v=q.vans[4]
	v.body.show()
	g.dent(v.state,.4,Vector3(-1.,.8,0.))
	check(v.state.damage_panels.z>.39 and v.state.damage_panels.x==0.,"side damage does not dent front")
	g.dent(v.state,.75,Vector3(0.,.5,2.4))
	check(v.state.damage_panels.y>.7 and v.state.detached==2,"rear impact releases bumper")
	for i in 3:await physics_frame
	check(v.state.engine_fx!=null,"severe wear triggers engine effect")
	var started=false
	for candidate in q.vans:
		if candidate.state.wear>.7:continue
		candidate.body.position=candidate.base+candidate.dir*25.
		candidate.body.show()
		candidate.speed=3.
		candidate.incident=0.
		p.position=candidate.body.position+candidate.dir.cross(Vector3.UP)*4.5
		for i in 2:await physics_frame
		if s.events.start_event("Остановка в районе"):
			started=true
			break
	check(started and s.events.roadside_actor.visible,"district roadside event with driver")
	if started:
		s.events.finish()
		check(not s.events.roadside_actor.visible and s.events.district_van==null,"driver event cleans up")
	var d=preload("res://chassis.gd").new()
	var clean=preload("res://chassis.gd").new()
	d.damage=.85
	for i in 120:
		d.suspend(1./60.,[0.,0.,0.,0.])
		clean.suspend(1./60.,[0.,0.,0.,0.])
	check(d.heave<clean.heave-.015,"damaged suspension sags")
	s.pause_game()
	s.city.hush()
	s.driving.car.park()
	for child in s.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	s.queue_free()
	for i in 5:await process_frame
	print("WORLD010 FAILURES ",failures)
	quit(failures)
