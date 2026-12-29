extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func check(ok,label):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)

func run():
	var s=preload("res://main.tscn").instantiate()
	root.add_child(s)
	s.resume()
	s.events.next_event=99999.
	var fx=s.district_fx
	var d=s.driving
	var car=d.car
	var fittings=car.fittings
	var t=s.city.traffic
	var j=s.city.junction
	var p=s.player
	var g=s.street.garage
	p.set_physics_process(false)
	for i in 6:await physics_frame
	var pole=s.street.breakables.filter(func(b):return b.kind=="signal")[0]
	var hit=s.fight.bullet_wall(Vector3(0,1.55,0),pole.position+Vector3.UP*1.35)
	check(hit and hit.collider==pole,"signal housing in gun ray")
	pole.burst(Vector3.LEFT)
	check(j.outage and not j.open(0) and not j.open(1) and j.lens_colors.count(j.colors[3])==40,"all approaches dark")
	check(not pole.burst(Vector3.LEFT),"pole trips once")
	s.city.set_physics_process(false)
	s.quarters.set_physics_process(false)
	p.position=Vector3(26,.01,26)
	var conflicts=0
	var before=t.passages
	var crossing=false
	var entries=0
	for i in 5400:
		if i==1000:j.may_cross()
		j.advance(1./60.,t.occupied(),false)
		t.drive(1./60.)
		if j.walking:crossing=true
		var n=0
		for c in t.cars:
			if c.entry:n+=1
		entries=maxi(n,entries)
		if n>1 or (j.walking and n>0):conflicts+=1
	print("OUTAGE crossings=",t.passages-before," simultaneous=",entries," conflicts=",conflicts)
	check(t.passages-before>=6 and conflicts==0 and crossing,"traffic and pedestrians clear under all-way stop")
	p.position=Vector3(9.21,0.,32.)
	fx.search()
	s.life.use("entry")
	for i in 35:await physics_frame
	check(fx.door and absf(fx.door.angle)>.9,"bakery door hinge and collider")
	s.life.use("entry")
	for i in 35:await physics_frame
	check(fx.door and is_zero_approx(fx.door.angle),"door closes")
	var tap=s.street.fixtures.filter(func(h):return h.water)[0]
	tap.burst(Vector3.UP)
	tap._process(16.)
	for i in 2:await physics_frame
	car.dynamics.advance(.016,Vector3.ZERO,Basis.IDENTITY,tap.position,0.,0.,0.,false)
	check(fx.frozen.has(tap) and car.dynamics.mu<.14,"hydrant freezes and reduces grip")
	var bottle=fx.interactive.filter(func(b):return b.kind=="bottle")[0]
	p.position=bottle.position.slide(Vector3.UP)+Vector3.RIGHT*signf(-bottle.position.x)*.46
	fx.search()
	check(fx.focus==bottle,"bottle in reach")
	s.life.use("pick")
	check(fx.carry and bottle.collision_layer==0,"pickup removes obstacle")
	s.life.use("put")
	check(not fx.carry and bottle.collision_layer==1 and bottle.position.y<.3,"put down in world")
	bottle.burst(Vector3.LEFT)
	s.street.windows[0].shatter()
	check(fx.chips.size()==20 and fx.chips.filter(func(v):return not v[0].freeze).size()==13,"pooled physical shards")
	var bench=fx.interactive.filter(func(b):return b.kind=="bench")[1]
	p.position=bench.position.slide(Vector3.UP)+Vector3.RIGHT*signf(bench.position.x)*.72
	fx.action_delay=0.
	fx.search()
	s.life.use("sit")
	for i in 44:await physics_frame
	s.life.use("smoke")
	await physics_frame
	check(fx.smoke.emitting and fx.cigarette.visible,"seated gesture")
	check(fx.seat==bench and fx.seated==1.,"bench and seated pose")
	bench.burst(Vector3.RIGHT)
	for i in 3:await physics_frame
	check(not fx.seat and p.model.position==Vector3.ZERO,"damaged bench releases Arthur")
	for i in 18:await physics_frame
	var w=s.city.walkers[0]
	w.visual.show()
	w.visual.position=p.position+Vector3.BACK*.6
	w.hp=100
	w.fear=0.
	w.in_road=false
	fx.search()
	s.life.use("hello")
	check(fx.greeted==w and w.wait>0.,"greeting pauses passer-by")
	s.life.place(1)
	p.position=s.life.ORIGIN+Vector3(-3.,.01,-2.8)
	s.life.use("window0")
	for i in 60:await physics_frame
	check(absf(s.life.room.frames[0].rotation.y)>.9,"apartment window swings")
	s.life.place(0)
	car.lights=true
	car.start()
	var start=car.to_global(Vector3(-.68,.765,-4.))
	var end=car.to_global(Vector3(-.68,.765,-2.))
	var lens=g.trace(start,end)
	check(lens and g.impact(lens)=="lens" and car.broken[0] and not car.broken[1] and car.beams[1].visible and not car.beams[0].visible,"ballistic hit breaks only left headlight")
	check(car.winter_fx.road.get_shader_parameter("intact")==Vector2(0,1),"asymmetric road reflection")
	d.action("boot")
	d.action("hood")
	var fuel=d.fuel
	fittings.strike(Vector3(0,.64,2.),.31)
	for i in 82:await physics_frame
	check(d.fuel<fuel and fittings.leak>0.,"rear damage drains fuel")
	check(fittings.panels[0].rotation.x>.9 and fittings.panels[1].rotation.x< -.9,"independent hinged panels")
	check(fittings.wells_list[1].visible and fittings.panels[1].get_child(0).visible,"lining and compartment under open lid")
	for i in 2:
		var bounds=fittings.panels[i].mesh.get_aabb()
		check(bounds.size.x>1. and bounds.size.x<1.08 and bounds.size.z>.68 and bounds.position.y>.87,"clipped panel geometry "+str(i))
	fittings.strike(Vector3(.9,.65,.1),.92)
	check(not fittings.panels[3].visible and car.glazing.holes & 8,"door and attached pane detached")
	d.service()
	check(car.beams[0].visible and not fittings.missing and fittings.leak==0. and fittings.panels[3].visible,"service restores damage")
	var parked=s.street.parking[0]
	var state=parked.state
	var point=state.node.to_global(Vector3(.68,.77,-2.36))
	check(g.impact({"car":state,"pane":-1,"wheel":-1,"position":point})=="lens","parked right lens")
	car.park()
	d.take(parked)
	check(car.broken==[false,true],"headlamp state on vehicle change")
	d.take(parked)
	check(car.broken==[false,false] and state.blown==2,"damage stays on correct car")
	for i in 148:await physics_frame
	check(fx.chips.all(func(v):return v[0].freeze and not v[0].visible),"shard pool goes to sleep")
	s.pause_game()
	s.city.hush()
	car.park()
	s.life.latch.stop()
	s.life.music.stop()
	for a in s.sound.get_children():
		if a is AudioStreamPlayer3D:a.stop()
	OS.delay_msec(350)
	s.queue_free()
	for i in 5:await process_frame
	print("IMMERSIVE FAILURES ",failures)
	quit(failures)
