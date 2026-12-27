extends SceneTree
func _initialize():call_deferred("run")
func run():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	var q=scene.quarters
	scene.resume()
	scene.player.set_physics_process(false)
	q.set_physics_process(false)
	scene.player.position=Vector3(52,.01,26)
	scene.winter.calendar.hour=2.
	for j in 6:await physics_frame
	var times=[]
	for i in 650:
		var start=Time.get_ticks_usec()
		q._physics_process(1./60.)
		scene.city.time+=1./60.
		if i>=50:times.append(Time.get_ticks_usec()-start)
	times.sort()
	print("DISTRICT median_us=",times[300]," p95_us=",times[570]," visible=",q.locals.filter(func(a):return a.actor.visible).size()+scene.city.walkers.filter(func(w):return w.visual.visible).size()+(q.walkers.filter(func(w):return w.visual.visible).size() if q.get("walkers")!=null else 0))
	scene.city.hush()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.free()
	quit()
