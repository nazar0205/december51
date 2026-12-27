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
	var pump=scene.street.pumps[0]
	var pane=scene.street.windows[0]
	scene.player.position=pump-Vector3.RIGHT*2.
	scene.driving.car.position=pump-Vector3.RIGHT*2.7
	for i in 4:await process_frame
	for i in 2:
		if i==0:
			cam.position=pump+Vector3(-6.3,2.38,6.1)
			cam.look_at(pump+Vector3.UP*1.72)
		else:
			pane.shatter()
			cam.position=pane.position+Vector3(4.,.23,1.56)
			cam.look_at(pane.position)
		for j in 3:await process_frame
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png("res://out/View%d.png"%i)!=OK:quit(1)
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
