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
	var l=scene.life
	var street=scene.street
	var d=scene.driving
	var p=scene.player
	var f=scene.fight
	l.path="user://blocks97-test.cfg"
	l.enabled=true
	for i in 4:await physics_frame
	print("COUNTS ",street.windows.size()," phones=",street.phones.size()," pumps=",street.pumps)
	l.use("call")
	check(l.job==-1,"no remote contracts")
	p.position=street.phones[0]+Vector3.RIGHT*1.12
	l.use("call")
	var goal=l.job
	check(goal>=0,"accept telephone delivery")
	l.use("deliver")
	check(l.wallet==500,"no remote reward")
	p.position=street.pumps[goal]+Vector3.RIGHT
	d.car.position=street.pumps[goal]-Vector3.RIGHT*3.4
	l.use("deliver")
	l.use("deliver")
	check(l.wallet==700 and l.job==-1,"one reward at station")
	l.use("fill")
	l.use("fill")
	check(l.wallet==675 and d.fuel==37.,"pay once within tank capacity")
	var win=street.windows[0]
	p.position=win.position.slide(Vector3.UP)+win.basis.z*2.7
	p.position.y=.02
	for i in 22:
		var v=win.position-p.pivot.global_position
		var distance=v.slide(Vector3.UP).length()
		var offset=p.arm.get_child(0).h_offset
		p.pivot.rotation.y=atan2(-v.x,-v.z)+asin(offset/distance)
		p.pivot.rotation.x=atan2(v.y,sqrt(distance*distance-offset*offset))
		await physics_frame
	var eye=f.cam.project_ray_origin(root.get_visible_rect().size*.5)
	var hit=f.bullet_wall(eye,eye-f.cam.global_basis.z*36.)
	print("PANE ",win.position," ",hit," expected=",win)
	f.action("gun")
	for i in 20:await physics_frame
	check(win.broken and win.collision_layer==0 and win.fragment!=null,"shoot storefront through reticle")
	check(not street.windows[1].broken,"independent glass")
	f.reset()
	p.position=win.position.slide(Vector3.UP)+win.basis.z*1.18
	l.scan_glass()
	l.use("rob")
	check(l.robbery==win,"reach broken display")
	p.position=Vector3.ZERO
	l._physics_process(.1)
	check(l.wallet==675 and not l.robbery,"moving cancels robbery")
	p.position=win.position.slide(Vector3.UP)+win.basis.z*1.18
	l.scan_glass()
	l.use("rob")
	for i in 155:l._physics_process(1./60.)
	check(l.wallet==800 and l.stolen.has(win.shop),"timed robbery")
	l.use("rob")
	check(l.robbery==null,"no duplicate cash")
	l.wallet=0
	check(l.restore() and l.wallet==800 and l.stolen.has(win.shop),"save new earnings")
	DirAccess.remove_absolute(l.path)
	scene.pause_game()
	scene.city.hush()
	d.car.park()
	l.latch.stop()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.queue_free()
	for i in 5:await process_frame
	print("BLOCKS FAILURES ",failures)
	quit(failures)
