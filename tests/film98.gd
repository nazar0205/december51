extends SceneTree
func _initialize():call_deferred("run")
func run():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.resume()
	scene.pad.hide()
	scene.events.next_event=99999.
	scene.winter.calendar.lock_hour=15.4
	var b=scene.street.breakables.filter(func(n):return n.kind=="crate")[0]
	var p=scene.player
	var x=signf(b.position.x)
	p.position=b.position+Vector3(-x*1.65,-.36,-1.7)
	for i in 12:await physics_frame
	var camera=Camera3D.new()
	scene.add_child(camera)
	camera.current=true
	camera.fov=52.
	var j=0
	for i in 360:
		await physics_frame
		if i<132:
			camera.position=b.position+Vector3(-x*3.0,1.8,2.4)
			camera.look_at(b.position+Vector3(0,.35,0))
			if i==28:b.burst(Vector3(x,0,-.8))
		elif i<252:
			if i==132:
				var shop=scene.street.venues.filter(func(v):return v.kind=="cafe")[0]
				p.position=shop.at-Vector3.RIGHT*signf(shop.at.x)
				scene.life.use("venue:"+str(scene.street.venues.find(shop)))
			if i==181:
				p.position=scene.life.ORIGIN+Vector3(0,.02,.8)
				scene.life.use("meal98")
			camera.position=scene.life.ORIGIN+Vector3(-2.2,2.25,3.5)
			camera.look_at(scene.life.ORIGIN+Vector3(.1,1.3,-1.2))
		else:
			if i==252:
				p.position=scene.life.ORIGIN+Vector3(0,.02,2.95)
				scene.life.use("exit")
			var c=scene.driving.car
			if i==297:
				c.position=Vector3(3.28,0,66.4)
				p.position=Vector3(5.4,.02,64.)
				c.dynamics.damage=.96
				c.fire.timer=6.5
			camera.position=Vector3(5.8,2.0,62.)
			camera.look_at(c.position+Vector3.UP*.8)
		if i%3==0:
			# do not record frames during transitions to the interior / exterior
			if i in range(132,177) or i in range(252,297):continue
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
