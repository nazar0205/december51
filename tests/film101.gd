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
	var v=q.vans[5]
	var j=0
	p.position=Vector3(0.,.01,23.)
	p.set_physics_process(true)
	scene.pad.axis=Vector2(0.,-.48)
	var witness=null
	var offset=Vector3.ZERO
	for i in 420:
		await physics_frame
		if i<150:
			if i==80:scene.pad.running=true
			var at=p.position
			cam.position=at+Vector3(-1.32+i*.018,1.49,-2.14-i*.012)
			cam.look_at(at+Vector3.UP*1.08)
		elif i<285:
			if i==150:
				p.set_physics_process(false)
				scene.pad.axis=Vector2.ZERO
				p.position=Vector3(52,.02,23.)
			var at=Vector3(52.,.02,23.)
			if i>=165 and witness==null:
				var nearest=INF
				for w in q.walkers:
					if w.route<0 or w.stride<.1:continue
					var d=w.visual.position.distance_to(at)
					if d<nearest:
						witness=w
						nearest=d
				if witness:
					offset=Vector3(signf(52.-witness.visual.position.x)*2.65,1.55,3.8*signf(witness.axis.z))
			if witness:
				at=witness.visual.position
				cam.position=at+offset
				cam.look_at(at+Vector3.UP)
			else:
				cam.position=at+Vector3(-3.1,1.75,4.7)
				cam.look_at(at+Vector3(3.1,1.05,-2.))
			if i==201:f.panic(at+offset,18.)
		else:
			if i==285:
				v.s=24.
				v.body.position=v.base+v.dir*v.s
				v.body.show()
				v.speed=0.
				v.incident=6.
				v.ai.retry=0.
				v.ai.mode="drive"
				p.position=v.body.position+Vector3(0,0,-6.)
				q.report(v.body.position,"crash",13.)
			var at=v.body.position
			cam.position=at+Vector3(-4.65,1.66,4.76-(i-285)*.013)
			cam.look_at(at+Vector3(-.74,.94,0.))
		if i%3==0:
			if DisplayServer.get_name()=="headless":continue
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
