extends SceneTree
func _initialize():call_deferred("run")
func run():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.resume()
	scene.pad.hide()
	scene.player.set_physics_process(false)
	scene.events.next_event=99999.
	scene.winter.calendar.lock_hour=14.
	var p=scene.player
	scene.winter.calendar.hour=14.
	p.position=Vector3(52,.02,23.)
	var q=scene.quarters
	for i in 12:await physics_frame
	var cam=Camera3D.new()
	scene.add_child(cam)
	cam.current=true
	cam.fov=52.
	var f=scene.fight
	var w=q.walkers.filter(func(a):return a.route>=0 and a.visual.position.distance_to(p.position)<24.)[0]
	w.leisure_kind=1
	w.leisure_until=q.activity_clock+8.
	w.visual.leisure=1
	w.visual.reading(true)
	var v=q.vans[4]
	var props=scene.street.breakables.filter(func(a):return a.kind=="bench" and maxf(absf(a.position.x),absf(a.position.z))>49.)
	props.sort_custom(func(a,b):return a.position.distance_squared_to(p.position)<b.position.distance_squared_to(p.position))
	var b=props[0]
	var j=0
	for i in 360:
		await physics_frame
		if i<120:
			var at=w.visual.position
			cam.position=at+Vector3(2.8,1.7,2.6-i*.007)
			cam.look_at(at+Vector3.UP*.95)
		elif i<240:
			if i==120:
				p.position=b.position+Vector3(3.,-.48,0.)
			var at=b.position
			cam.position=at+Vector3(2.5,1.55,3.8)
			cam.look_at(at+Vector3.UP*.15)
			if i==154:
				b.burst(Vector3(-.5,0.,-.5))
				f.panic(b.position,8.)
		else:
			if i==240:
				v.s=25.
				v.incident=8.
				v.speed=0.
				p.position=v.base+v.dir*25.+Vector3.RIGHT*2.9
			var at=v.body.position
			cam.position=at+Vector3(4.6,2.,-3.8+(i-240)*.006)
			cam.look_at(at+Vector3.UP*.96)
			if i==265:scene.street.garage.dent(v.state,.72,Vector3(0.,.5,-2.4))
			if i==310:scene.street.garage.dent(v.state,.22,Vector3(1.,.8,0.))
		if i%3==0:
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png("res://out/sandbox%03d.png"%j)!=OK:quit(1)
			j+=1
	scene.pause_game()
	scene.city.hush()
	scene.driving.car.park()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	for a in f.players:a.stop()
	OS.delay_msec(350)
	scene.queue_free()
	for i in 5:await process_frame
	print("FILM COMPLETE")
	quit()
