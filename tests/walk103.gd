extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func check(ok,label):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)
func run():
	var s=preload("res://main.tscn").instantiate()
	root.add_child(s)
	s.resume()
	s.events.next_event=99999.
	var l=s.life
	var p=s.player
	var car=s.driving.car
	for i in 5:await physics_frame
	for shop in s.street.venues+[{"at":l.ENTRIES[1],"kind":"home"},{"at":l.ENTRIES[2],"kind":"bakery"}]:
		var side=signf(shop.at.x)
		p.position=Vector3(9.14*side,.025,shop.at.z)
		p.velocity=Vector3.ZERO
		p.pivot.rotation.y=-PI/2*side
		p.model.rotation.y=p.pivot.rotation.y
		s.pad.axis=Vector2.ZERO
		for i in 6:await physics_frame
		s.district_fx.search()
		l.use("entry")
		for i in 38:await physics_frame
		s.pad.axis=Vector2.UP
		for i in 60:
			await physics_frame
			if l.inside:break
		s.pad.axis=Vector2.ZERO
		check(l.inside!=0,shop.kind+" walk in "+str(p.position))
		if l.inside:
			s.pad.axis=Vector2.DOWN
			for i in 96:
				await physics_frame
				if not l.inside:break
			s.pad.axis=Vector2.ZERO
			check(not l.inside,shop.kind+" walk out "+str(p.position))
			if l.inside:l.place(0)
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
	print("WALK FAILURES ",failures)
	quit(failures)
