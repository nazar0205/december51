extends SceneTree
func _initialize():call_deferred("run")
func run():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.resume()
	scene.pad.hide()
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
	var w=q.walkers.filter(func(a):return a.route>=0)[0]
	w.visual.position=Vector3(52,0,21.94)
	w.body.position=w.visual.position
	p.pivot.rotation.y=0.
	p.model.rotation.y=0.
	f.action("block")
	f.enlist(w,0)
	var v=q.vans[4]
	var j=0
	for i in 300:
		await physics_frame
		if i<147:
			cam.position=Vector3(48.9,1.72,23.4-i*.007)
			cam.look_at(Vector3(52,.98,22.2))
			if i==18:f.action("grab")
		else:
			if i==147:
				f.reset()
				v.s=25.
				v.incident=8.
				v.speed=0.
				p.position=v.base+v.dir*25.+Vector3.RIGHT*2.9
			var at=v.body.position
			cam.position=at+Vector3(4.6,2.,-3.8+i*.003)
			cam.look_at(at+Vector3.UP*.96)
			if i in [180,225]:
				var node=v.state.node
				var hit=scene.street.garage.trace(node.to_global(Vector3(1.7,1.29,.85)),node.to_global(Vector3(-1.7,1.29,.85)))
				if hit:scene.street.garage.impact(hit)
				f.effects.mark(node,node.to_global(Vector3(.94,.83,.3)),node.global_basis.x,true)
				q.crash(v.body,6.)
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
