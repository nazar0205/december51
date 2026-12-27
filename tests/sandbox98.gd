extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func check(ok,title):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",title)
func run():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.resume()
	var street=scene.street
	var l=scene.life
	var d=scene.driving
	var p=scene.player
	var e=scene.events
	e.next_event=99999.
	e.rng.seed=1951
	for i in 4:await physics_frame
	var lamps=street.breakables.filter(func(b):return b.kind=="lamp")
	var bench=street.breakables.filter(func(b):return b.kind=="bench")
	print("SANDBOX counts ",street.breakables.size()," venues ",street.venues.size())
	check(lamps.size()>8 and bench.size()>0,"street hitboxes")
	var bulb=lamps.filter(func(b):return b.light!=null)[0]
	check(bulb.burst(Vector3.RIGHT) and not bulb.burst(Vector3.RIGHT),"lamp only breaks once")
	street.illumination(.95)
	check(not bulb.light.visible and bulb.light.has_meta("broken"),"damaged light remains out")
	var b=bench[0]
	check(b.burst(Vector3.RIGHT),"bench reacts")
	for i in 10:await physics_frame
	check(street.get_node_or_null("Debris")!=null and b.collision_layer==0,"dynamic debris replaces static obstacle")
	var shop=street.venues.filter(func(v):return v.kind=="cafe")[0]
	p.position=shop.at-Vector3.RIGHT*signf(shop.at.x)
	var cmd="venue:"+str(street.venues.find(shop))
	check(l.nearby().any(func(v):return v[0]==cmd),"cafe door available")
	l.use(cmd)
	for i in 45:await physics_frame
	check(l.inside==3 and l.room.type=="cafe","enter new interior")
	p.position=l.ORIGIN+Vector3(0,.01,.8)
	var before=l.wallet
	l.use("meal98")
	check(l.wallet==before-35,"meal deducts cash")
	p.position=l.ORIGIN+Vector3(0,.01,2.95)
	l.use("exit")
	for i in 45:await physics_frame
	check(l.inside==0 and p.position.distance_to(shop.at)<2.,"return to correct street")
	p.position=street.pumps[0]+Vector3.RIGHT
	d.car.position=street.pumps[0]-Vector3.RIGHT*3.4
	d.car.dynamics.damage=.8
	d.car.puncture(1)
	before=l.wallet
	l.use("repair98")
	check(l.wallet==before-100 and d.car.dynamics.damage==0. and d.car.dynamics.punctures==0,"repair purchase")
	check(not d.car.fire.exploded,"repair clears engine fire")
	d.car.dynamics.damage=.97
	check(d.car.fire.tick(7.1,.97,true) and not d.car.fire.tick(.1,.97,true),"critical damage explodes once")
	d.service()
	var original=d.car.dynamics.engine_factor
	d.take(street.parking[0])
	check(d.car.model_type==0 or d.car.dynamics.engine_factor!=original,"vehicle variants tune engine")
	var candidate=scene.city.traffic.cars[0]
	candidate.s=-24.
	candidate.body.show()
	scene.city.traffic.locate(candidate)
	p.position=candidate.body.position+Vector3.RIGHT*3.8
	check(e.start_event("Поломка автомобиля"),"roadside event starts")
	if e.active!="":
		p.position=e.location+Vector3.RIGHT*2.
		before=l.wallet
		check(e.assist() and not e.assist() and l.wallet==before+50,"event payment once")
		e.finish()
		check(e.active=="" and candidate.incident==0.,"event clears")
	scene.pause_game()
	scene.city.hush()
	l.latch.stop()
	l.music.stop()
	d.car.park()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.queue_free()
	for i in 5:await process_frame
	print("SANDBOX FAILURES ",failures)
	quit(failures)
