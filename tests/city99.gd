extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func check(ok,title):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",title)
func run():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.resume()
	scene.events.next_event=99999.
	var q=scene.quarters
	var p=scene.player
	var g=scene.street.garage
	p.set_physics_process(false)
	scene.winter.calendar.lock_hour=2.
	for axis in 2:
		for k in [-106.,-52.,52.,106.]:
			p.position=Vector3(k,.01,26.) if axis==0 else Vector3(26.,.01,k)
			for i in 22:await physics_frame
			var count=0
			for w in q.walkers:
				if w.visual.visible and w.visual.position.distance_to(p.position)<27. and w.stride>.1:count+=1
			check(count>=2,"night walkers %d %d = %d"%[axis,k,count])
	q.set_physics_process(false)
	for v in q.vans:
		v.body.show()
		var car=v.state
		var node=car.node
		var hit=g.trace(node.to_global(Vector3(1.7,1.29,.85)),node.to_global(Vector3(-1.7,1.29,.85)))
		check(hit and hit.car==car and g.impact(hit)=="glass","district window "+str(q.vans.find(v)))
		hit=g.trace(node.to_global(Vector3(1.23,.24,1.74)),node.to_global(Vector3(.78,.24,1.74)))
		check(hit and hit.car==car and g.impact(hit)=="tyre","district wheel "+str(q.vans.find(v)))
		scene.driving.car.collision_alert.emit(v.body,10.)
		check(car.wear>.7 and car.engine_fx!=null,"collision damage "+str(q.vans.find(v)))
	var f=scene.fight
	var w=q.walkers.filter(func(a):return a.route>=0)[0]
	w.visual.position=Vector3(52,0,23)
	w.body.position=w.visual.position
	p.position=w.visual.position+Vector3.BACK
	f.action("block")
	f.enlist(w,0)
	f.action("grab")
	check(f.grapple>0.,"grapple across districts")
	for i in 40:await physics_frame
	check(w.recovery>0. and not w.engaged,"release and shove")
	f.reset()
	scene.pause_game()
	scene.city.hush()
	scene.driving.car.park()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.queue_free()
	for i in 5:await process_frame
	print("CITY99 FAILURES ",failures)
	quit(failures)
