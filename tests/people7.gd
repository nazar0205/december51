extends SceneTree
var failures=0
var heard=0

func _initialize():call_deferred("run")

func check(ok,label):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)

func run():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	var city=scene.city
	var p=scene.player
	var car=scene.driving.car
	var w=city.walkers[0]
	var friend=city.walkers[4]
	city.conversation.connect(func(_where):heard+=1)
	for i in 4:await physics_frame
	# Keep the environment clock stationary during independent crowd simulation.
	city.daylight=.6
	city.storm=0.
	for i in 4200:city._physics_process(1./60.)
	print("PEOPLE turns=",city.turns," chats=",city.talks," visits=",city.visits," crossings=",city.crossings)
	check(city.turns>0 and city.crossings>0,"dynamic sidewalk routing and crossings")
	check(heard>0 and heard==city.talks,"autonomous conversations emit spatial events")
	check(city.walkers.all(func(a):return a.partner<0 or city.walkers[a.partner].partner==a.index),"symmetric pairs")
	check(city.walkers.any(func(a):return a.style==3 and a.pace<w.pace),"different personalities and pace")
	for actor in [w,friend]:
		city.leave_chat(actor)
		actor.axis=Vector3.BACK
		actor.lateral=Vector3.RIGHT
		actor.line=0
		actor.lane=6.56
		actor.sign_dir=1.
		actor.s=17. if actor==w else 19.
		actor.in_road=false
		actor.shift=0.
		actor.visual.position=city.point(actor)
		actor.visual.visible=true
	var obstacle=StaticBody3D.new()
	var col=CollisionShape3D.new()
	col.shape=BoxShape3D.new()
	col.shape.size=Vector3(.58,1.8,.43)
	obstacle.add_child(col)
	city.add_child(obstacle)
	obstacle.position=w.visual.position+Vector3(0,.9,.81)
	await physics_frame
	await physics_frame
	city.avoid_obstacle(w,w.axis)
	check(absf(w.obstacle)>.5,"static obstacle sidestep")
	obstacle.free()
	w.visual.position=Vector3(52,0,70)
	friend.visual.position=Vector3(54,0,71)
	p.position=w.visual.position
	car.position=w.visual.position-Vector3.FORWARD*2.59
	car.velocity=Vector3.FORWARD*8.6
	car.rotation.y=0.
	city.car_contacts(car.position-Vector3.FORWARD*.11,car)
	check(w.rig!=null and w.rig.points.size()==18,"articulated impact rig near player")
	check(friend.fear>0. and friend.partner<0,"witness flees collision")
	car.position=Vector3(52,0,85)
	var valid=true
	var peak_error=0.
	for tick in 115:
		city.walk(w,1./60.)
		if w.rig==null:
			valid=false
			break
		for i in w.rig.points.size():
			var v=w.rig.points[i]
			if not v.is_finite() or v.y<.03:valid=false
		for i in w.rig.LINKS.size():
			var pair=w.rig.LINKS[i]
			var actual=w.rig.points[pair[0]].distance_to(w.rig.points[pair[1]])
			peak_error=maxf(peak_error,absf(actual-w.rig.lengths[i]))
	print("RIG max segment error m=",peak_error," pelvis=",w.visual.sk.get_bone_pose_position(w.visual.bones.Hips))
	check(valid and peak_error<.06 and w.visual.sk.get_bone_pose_position(w.visual.bones.Hips).y<.38,"bounded physics and ground contact")
	for tick in 123:city.walk(w,1./60.)
	check(w.rig==null and w.recovery==0. and city.busy_rigs==0 and city.free_rigs.size()==1,"recovery recycles physics rig")
	city.hush()
	car.park()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.free()
	print("PEOPLE FAILURES ",failures)
	quit(failures)
