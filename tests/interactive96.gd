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
	var d=scene.driving
	var p=scene.player
	var street=scene.street
	for i in 4:await physics_frame
	var taps=street.fixtures.filter(func(h):return h.water)
	var mail=street.fixtures.filter(func(h):return not h.water)
	print("FIXTURES ",taps.size()," ",mail.size())
	check(taps.size()>=3 and mail.size()>=2,"hydrants and boxes")
	var h=taps[0]
	check(not h.broken and h.jet==null,"no particles on intact objects")
	var target=h.position+Vector3.UP*.54
	p.position=h.position+Vector3(-.57,.02,3.2)
	for i in 24:
		var v=target-p.pivot.global_position
		var distance=v.slide(Vector3.UP).length()
		var offset=p.arm.get_child(0).h_offset
		p.pivot.rotation.y=atan2(-v.x,-v.z)+asin(offset/distance)
		p.pivot.rotation.x=atan2(v.y,sqrt(distance*distance-offset*offset))
		await physics_frame
	var eye=scene.fight.cam.project_ray_origin(root.get_visible_rect().size*.5)
	var hit=scene.fight.bullet_wall(eye,eye-scene.fight.cam.global_basis.z*57.)
	check(hit and hit.collider==h,"clear line of sight to hydrant")
	scene.fight.action("gun")
	for i in 35:await physics_frame
	print("AIM ",target," ",p.position," shots ",scene.fight.shots)
	check(h.broken and h.jet.emitting and h.pool.scale.x>.3,"aimed shot launches jet and puddle")
	if h.broken:
		check(not h.burst(Vector3.RIGHT),"repeat hit cannot duplicate stream")
		h._process(19.)
		check(not h.jet.emitting,"pressure fades")
	check(mail[0].burst(Vector3.RIGHT) and not mail[0].burst(Vector3.RIGHT),"letters burst once")
	scene.fight.reset()
	var selectable=0
	for candidate in street.parking:
		p.position=candidate.state.node.to_global(Vector3(1.7,.01,.07))
		if d.nearest()==candidate:selectable+=1
	check(selectable==10,"all ten parked cars selectable")
	var slot=street.parking[0]
	var state=slot.state
	var home=d.car.transform
	var goal=state.node.transform
	var paint=state.coating.get_shader_parameter("paint")
	street.garage.impact({"car":state,"wheel":1,"pane":-1})
	street.garage.impact({"car":state,"wheel":-1,"pane":2})
	p.position=goal*Vector3(1.7,.01,.07)
	for i in 7:await physics_frame
	d.refresh()
	check(d.widgets.enter.text=="Угнать" and d.widgets.enter.visible,"theft button at parked sedan")
	d.action("enter")
	for i in 136:await physics_frame
	check(d.mode==d.DRIVE and d.car.occupied and d.car.position.distance_to(goal.origin)<.2,"board another sedan")
	check(state.node.transform.is_equal_approx(home) and slot.hull.position.distance_to(home.origin+Vector3.UP*.61)<.001,"old car keeps its parking place")
	check(d.car.paint.get_shader_parameter("paint")==paint and d.car.glazing.holes==4 and d.car.flat[1],"paint, glass and puncture follow car")
	if d.mode==d.DRIVE:
		d.held[8]="gas"
		for i in 32:await physics_frame
		check(d.car.position.distance_to(goal.origin)>.1,"drive stolen vehicle")
		d.held.clear()
		d.car.velocity=Vector3.ZERO
		d.action("exit")
		for i in 108:await physics_frame
		check(d.mode==d.WALK,"exit stolen vehicle")
		p.position=home*Vector3(1.67,.01,.07)
		for i in 8:await physics_frame
		d.action("enter")
		check(d.current_plate==406 and not d.car.flat[1] and d.car.glazing.holes==0,"return to undamaged original car")
	scene.pause_game()
	scene.city.hush()
	d.car.park()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.queue_free()
	for i in 5:await process_frame
	print("INTERACTIVE FAILURES ",failures)
	quit(failures)
