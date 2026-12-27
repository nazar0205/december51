extends SceneTree
func _initialize():call_deferred("run")
func run():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.resume()
	scene.events.next_event=99999.
	scene.player.set_physics_process(false)
	var q=scene.quarters
	var city=scene.city
	q.set_physics_process(false)
	city.set_physics_process(false)
	scene.winter.calendar.hour=14.
	scene.winter.calendar.lock_hour=14.
	for i in 6:await physics_frame
	for pos in [Vector3(5,.01,18),Vector3(52,.01,26),Vector3(-106,.01,-52)]:
		scene.player.position=pos
		var times=PackedInt64Array()
		for i in 1080:
			var start=Time.get_ticks_usec()
			city._physics_process(1./60.)
			q._physics_process(1./60.)
			if i>=80:times.append(Time.get_ticks_usec()-start)
		times.sort()
		print("LOGIC ",pos," median_us=",times[500]," p95_us=",times[950]," rigs=",q.walkers.filter(func(w):return w.visual.visible).size()+city.walkers.filter(func(w):return w.visual.visible).size())
	scene.pause_game()
	city.hush()
	scene.driving.car.park()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.free()
	quit()
