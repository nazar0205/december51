extends SceneTree
# Silent, fixed-step in-engine capture. Never mix simulation cadence with device fps.
func _initialize():call_deferred("run")

func run():
	var s=preload("res://main.tscn").instantiate()
	root.add_child(s)
	s.cfg.set_value("video","Качество",3)
	s.cfg.set_value("video","Масштаб",2)
	s.cfg.set_value("video","Снег",2)
	s.cfg.set_value("video","Погода",3)
	s.apply()
	s.resume()
	s.pad.hide()
	s.events.next_event=99999.
	var cam=Camera3D.new()
	s.add_child(cam)
	cam.current=true
	s.player.set_physics_process(false)
	var shots=[
		[Vector3(-1.6,1.04,23.),Vector3(-.6,1.67,18.),Vector3(-.3,1.9,1.),17.36,62.,Vector3(1.,.02,13.)],
		[Vector3(-6.43,1.7,22.),Vector3(-6.71,1.57,19.),Vector3(-8.72,1.83,15.2),18.15,59.,Vector3(-7.,.02,15.)],
		[Vector3(-1.2,6.8,9.),Vector3(.32,8.5,12.),Vector3(8.7,9.,19.),16.7,66.,Vector3(2.,.02,16.)],
		[Vector3(-1.2,2.1,-3.),Vector3(-1.9,3.8,-6.),Vector3(.12,4.2,-13.),18.7,66.,Vector3(1.,.02,-8.)]]
	var frame=0
	for shot in shots:
		s.winter.calendar.lock_hour=shot[3]
		s.winter.sync_world(s,16.)
		s.player.position=shot[5]
		cam.fov=shot[4]
		cam.position=shot[0]
		cam.look_at(shot[2])
		s.planar.timer=0.
		for pre in 4:await RenderingServer.frame_post_draw
		for i in 36:
			cam.position=shot[0].lerp(shot[1],float(i)/35.)
			cam.look_at(shot[2])
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png("res://out/road%03d.png"%frame)!=OK:
				quit(1)
				return
			frame+=1
	s.pause_game()
	s.city.hush()
	s.driving.car.park()
	for child in s.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	s.queue_free()
	for i in 5:await process_frame
	print("REEL frames=",frame)
	quit()
