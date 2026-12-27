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
	scene.set_physics_process(false)
	scene.city.set_physics_process(false)
	scene.quarters.set_physics_process(false)
	await physics_frame
	await physics_frame
	var q=scene.quarters
	var city=scene.city
	var car=scene.driving.car
	var w=city.walkers[0]
	var latin=RegEx.new()
	latin.compile("[a-zA-Z]")
	var bad=[]
	for label in scene.street.find_children("*","Label3D",true,false):
		if latin.search(label.text):bad.append(label.text)
	print("UNTRANSLATED ",bad)
	check(bad.is_empty(),"Russian street signs")
	check(q.trims.size()==6 and q.vans.size()==16,"six coachworks, eight secondary streets")
	scene.player.position=Vector3(72.,0.,52.)
	scene.winter.calendar.hour=12.
	for i in 1200:q._physics_process(1./60.)
	print("VISITS ",q.visits)
	check(q.visits>0,"daytime shop visits")
	scene.player.position=Vector3(12,0,85)
	w.axis=Vector3.BACK
	w.lateral=Vector3.RIGHT
	w.lane=6.56
	w.sign_dir=1.
	w.s=76.
	w.visual.position=city.point(w)
	w.body.position=w.visual.position
	w.goal=110.
	w.speed=2.
	w.wait=0.
	car.position=w.visual.position+Vector3.BACK*2.
	car.rotation.y=PI/2.
	car.occupied=false
	await physics_frame
	await physics_frame
	var start=w.body.position
	var worst=0.
	var idle=false
	for i in 180:
		city.frame+=1
		city.time+=1./60.
		city.walk(w,1./60.)
		if i>25 and w.sign_dir>0.:
			worst=maxf(worst,w.stride)
			if w.visual.weight<.03:idle=true
	print("BLOCK ",start," -> ",w.body.position," speed ",worst)
	check(worst<.1 and idle,"stopped capsule settles to idle before parked car")
	check(w.sign_dir<0. and w.body.position.z<start.z,"reverse out of blocked sidewalk")
	var d=1e6
	var samples=0
	for axis in [-106.,-52.,52.,106.]:
		scene.player.position=Vector3(axis+6,0,6)
		for j in 2400:
			city.traffic.drive(1./30.)
			for v in q.vans:q.roll(v,1./30.)
			for a in q.vans:
				if not a.body.visible:continue
				for b in city.traffic.cars:
					if a.dir.dot(b.dir)!=0. or not b.body.visible:continue
					var gap=a.body.position-b.body.position
					d=minf(d,maxf(absf(gap.x),absf(gap.z)))
					samples+=1
	print("JUNCTION samples=",samples," minimum=",d)
	check(samples>0 and d>3.34,"secondary traffic yields at main roads")
	scene.pause_game()
	city.hush()
	car.park()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.queue_free()
	for i in 5:await process_frame
	print("STREETS FAILURES ",failures)
	quit(failures)
