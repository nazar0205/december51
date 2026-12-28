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
	cam.environment=s.life.env
	cam.fov=65.
	var kinds=["restaurant","garage","clothes","flat","bar","cafe"]
	for i in kinds.size():
		if s.life.inside:s.life.place(0)
		for shop in s.street.venues:
			if shop.kind!=kinds[i]:continue
			s.life.venue=shop
			s.life.place(3)
			break
		p.position=s.life.ORIGIN+Vector3(.4,.02,1.24)
		cam.position=s.life.ORIGIN+Vector3(-1.6,1.9,3.54)
		cam.look_at(s.life.ORIGIN+Vector3(.55,1.23,-1.2))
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
