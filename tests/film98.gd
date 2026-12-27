extends SceneTree
func _initialize():call_deferred("run")
func run():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.resume()
	scene.pad.hide()
	scene.events.next_event=99999.
	scene.winter.calendar.lock_hour=17.4
	var b=scene.street.breakables.filter(func(n):return n.kind=="bench")[0]
	var p=scene.player
	p.position=b.position.slide(Vector3.UP)+Vector3(-signf(b.position.x)*1.8,.02,3.)
	for i in 8:await physics_frame
	var camera=Camera3D.new()
	scene.add_child(camera)
	camera.current=true
	camera.fov=52.
	var j=0
	for i in 288:
		await physics_frame
		if i<144:
			camera.position=b.position+Vector3(-signf(b.position.x)*4.7,1.3,4.0)
			camera.look_at(b.position+Vector3.UP*.45)
			if i==18:b.burst(Vector3(-signf(b.position.x),0,-.8))
		else:
			if i==144:
				var shop=scene.street.venues.filter(func(v):return v.kind=="cafe")[0]
				scene.life.venue=shop
				scene.life.place(3)
				p.position=scene.life.ORIGIN+Vector3(0,.02,1.1)
			camera.position=scene.life.ORIGIN+Vector3(-2.2,2.25,3.5)
			camera.look_at(scene.life.ORIGIN+Vector3(.1,1.3,-1.2))
			if i==205:scene.life.use("meal98")
		if i%3==0:
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png("res://out/sandbox%03d.png"%j)!=OK:quit(1)
			j+=1
	scene.pause_game()
	scene.city.hush()
	scene.life.latch.stop()
	scene.life.music.stop()
	scene.driving.car.park()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.queue_free()
	for i in 5:await process_frame
	print("FILM COMPLETE")
	quit()
