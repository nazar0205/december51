extends SceneTree

func _initialize():call_deferred("run")

func run():
	var s=preload("res://main.tscn").instantiate()
	root.add_child(s)
	s.cfg.set_value("video","Качество",2)
	s.cfg.set_value("video","Масштаб",2)
	s.cfg.set_value("video","Погода",3)
	s.apply()
	s.resume()
	s.pad.hide()
	s.events.next_event=99999.
	var cam=Camera3D.new()
	s.add_child(cam)
	cam.current=true
	cam.fov=61.
	var shots=[
		[Vector3(-.6,2.95,23),Vector3(-.6,2.1,14),Vector3(0,1.9,0),17.36],
		[Vector3(5.72,2.44,16.3),Vector3(5.85,2.21,12),Vector3(8.7,1.8,11),19.],
		[Vector3(-2,1.5,4),Vector3(1,2.75,1),Vector3(-8,5,-15),15.8],
		[Vector3(.4,2.34,-26),Vector3(.4,2.22,-16),Vector3(0,2,2),18.6]]
	for i in 210:
		var shot=shots[mini(i/53,3)]
		if i%53==0:
			s.winter.calendar.lock_hour=shot[3]
			s.winter.sync_world(s,5.)
		cam.position=shot[0].lerp(shot[1],float(i%53)/52.)
		cam.look_at(shot[2])
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png("res://out/road%03d.png"%i)!=OK:
			quit(1)
			return
	s.pause_game()
	s.city.hush()
	s.driving.car.park()
	for child in s.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	s.free()
	print("SHOW COMPLETE")
	quit()
