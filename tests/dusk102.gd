extends SceneTree
func _initialize():call_deferred("run")
func run():
	var s=preload("res://main.tscn").instantiate()
	root.add_child(s)
	s.resume()
	s.pad.hide()
	s.events.next_event=99999.
	var p=s.player
	p.set_physics_process(false)
	p.position=Vector3(1.,.02,13.)
	s.cfg.set_value("video","Качество",2)
	s.cfg.set_value("video","Время",3)
	s.cfg.set_value("video","Погода",3)
	s.apply()
	s.winter.calendar.lock_hour=17.36
	s.winter.sync_world(s,5.)
	var cam=Camera3D.new()
	s.add_child(cam)
	cam.current=true
	cam.fov=52.
	var car=s.driving.car
	car.start()
	car.lights=true
	car.update_lights()
	car.winter_fx.update(car)
	var images=[
		[Vector3(-1.,1.4,17.),Vector3(2.,1.83,6.)],
		[Vector3(.1,1.14,5.25),Vector3(3.43,.93,10.4)],
		[Vector3(.1,1.14,5.25),Vector3(3.43,.93,10.4)],
		[Vector3(1.,1.7,6.),Vector3(5.2,2.4,5.28)],
		[Vector3(1.,1.7,6.),Vector3(5.2,2.4,5.28)],
		[Vector3(1.7,1.5,15.),Vector3(3.55,.97,12.)]]
	for i in images.size():
		cam.position=images[i][0]
		cam.look_at(images[i][1])
		if i==2:
			s.street.garage.impact({"car":car.glazing,"pane":-1,"wheel":-1,"position":car.to_global(Vector3(-.68,.765,-2.36))})
		if i==4:
			for b in s.street.breakables:
				if b.kind=="signal" and b.position.x>0. and b.position.z>0.:b.burst(Vector3.LEFT)
		if i==5:
			car.fittings.toggle(1)
			car.fittings.tick(.75,.35)
		for frame in (14 if i==0 else 3):await physics_frame
		await RenderingServer.frame_post_draw
		print("CAPTURE ",i)
		if root.get_texture().get_image().save_png("res://out/Dusk%d.png"%i)!=OK:quit(1)
	RenderingServer.force_sync()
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
	RenderingServer.force_sync()
	print("DUSK COMPLETE")
	quit()
