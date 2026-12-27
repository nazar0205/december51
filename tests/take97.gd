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
	var t=scene.city.traffic
	scene.city.set_physics_process(false)
	var c=t.cars[0]
	c.s=-20.
	t.locate(c)
	c.body.show()
	c.body.collision_layer=4
	p.position=c.body.to_global(Vector3(-1.68,.012,.14))
	p.pivot.rotation.y=-.63
	for i in 6:await physics_frame
	c.speed=4.
	check(not d.can_enter(),"moving driver stays in control")
	c.speed=0.
	d.refresh()
	check(d.widgets.enter.text=="Высадить","stopped driver prompt")
	d.action("enter")
	var take=d.handover
	check(take!=null and t.cars.size()==15 and t.cars.all(func(v):return t.cars.has(v.lead)),"handoff unlinks traffic")
	var film="--film" in OS.get_cmdline_user_args()
	if film:scene.pad.hide()
	var peak=0.
	var before=p.position
	var initial=d.car.position
	for i in 240:
		await physics_frame
		peak=maxf(peak,before.distance_to(p.position))
		before=p.position
		if i==70:
			scene.pause_game()
			var stamp=d.clock
			for j in 3:await process_frame
			check(d.clock==stamp,"pause during extraction")
			scene.resume()
			if film:scene.pad.hide()
		if film and i%3==0:
			await RenderingServer.frame_post_draw
			var pic=root.get_texture().get_image()
			if pic.save_png("res://out/shot%03d.png"%(i/3))!=OK:quit(1)
	if take:
		print("IK ",take.reach_error/maxi(1,take.hand_samples)," STEP ",peak," DRIVER ",take.rider.position)
		check(take.hand_samples>24 and take.reach_error/take.hand_samples<.06,"both hands track the driver")
		check(take.released and take.rider.position.x< -1.65,"driver clears seat")
	check(d.mode==d.DRIVE and d.car.occupied and peak<.2,"smooth approach and drive")
	d.held[8]="gas"
	for j in 33:await physics_frame
	check(initial.distance_to(d.car.position)>.12 and d.fuel<40.,"drive seized car")
	scene.pause_game()
	scene.city.hush()
	d.car.park()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.queue_free()
	for i in 5:await process_frame
	print("TAKE FAILURES ",failures)
	quit(failures)
