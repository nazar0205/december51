extends SceneTree
func _initialize():call_deferred("run")
func shot(n):
	await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	if pic.save_png("res://out/road%03d.png"%n)!=OK:quit(1)
func run():
	var s=preload("res://main.tscn").instantiate()
	root.add_child(s)
	s.cfg.set_value("video","Качество",2)
	s.cfg.set_value("video","Время",2)
	s.cfg.set_value("video","Погода",1)
	s.apply()
	s.resume()
	s.pad.hide()
	s.events.next_event=99999.
	var d=s.driving
	var car=d.car
	var cam=Camera3D.new()
	s.add_child(cam)
	cam.fov=39.
	cam.current=true
	for i in 8:await physics_frame
	var at=car.transform
	s.city.traffic.hide()
	s.player.hide()
	for k in 6:
		if k>0:
			var slot=s.street.parking[k-1]
			var other=slot.state.node.transform
			d.take(slot)
			slot.state.node.transform=other
			slot.hull.transform=other.translated(Vector3.UP*.61)
			car.transform=at
		if car.model_type!=k:quit(1)
		for j in 18:
			var t=lerpf(.54,2.52,float(j)/17.)
			cam.position=car.position+Vector3(-sin(t)*6.,2.05,cos(t)*6.)
			cam.look_at(car.position+Vector3.UP*.85)
			await process_frame
			await shot(k*18+j)
	cam.current=false
	s.city.traffic.show()
	s.player.show()
	s.player.arm.get_child(0).make_current()
	d.action("enter")
	for i in 190:
		await physics_frame
		if d.mode==d.DRIVE:break
	if d.mode!=d.DRIVE:
		print("FAIL board")
		quit(1)
		return
	d.cabin(true)
	d.held[2]="gas"
	for j in 60:
		if j==32:d.cabin(false)
		if j==43:d.held[3]="left"
		if j==51:
			d.held.clear()
			d.held[4]="brake"
		for i in 4:await physics_frame
		await shot(108+j)
	print("SHOW COMPLETE ",d.distance)
	s.pause_game()
	s.city.hush()
	car.park()
	s.queue_free()
	for i in 5:await process_frame
	quit()
