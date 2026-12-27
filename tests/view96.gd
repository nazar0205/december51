extends SceneTree
func _initialize():call_deferred("run")
func run():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.resume()
	scene.pad.hide()
	scene.winter.calendar.lock_hour=15.4
	var cam=Camera3D.new()
	scene.add_child(cam)
	cam.fov=57.
	cam.current=true
	var h=scene.street.fixtures.filter(func(n):return n.water and n.position.x>0.)[0]
	cam.position=h.position+Vector3(-1.32,2.01,4.91)
	cam.look_at(h.position+Vector3.UP*2.15)
	for i in 6:await process_frame
	h.burst(Vector3.LEFT)
	for i in 27:await process_frame
	await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	if pic.save_png("res://out/ViewWater.png")!=OK:quit(1)
	await process_frame
	scene.pause_game()
	scene.city.hush()
	scene.driving.car.park()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.queue_free()
	for i in 5:await process_frame
	print("TOUR COMPLETE")
	quit()
