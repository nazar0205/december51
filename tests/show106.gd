extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func check(ok,label):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)
func run():
	var film=DisplayServer.get_name()!="headless"
	var s=preload("res://main.tscn").instantiate()
	root.add_child(s)
	s.cfg.set_value("video","Качество",2)
	s.cfg.set_value("video","Время",2)
	s.cfg.set_value("video","Погода",1)
	s.apply()
	s.resume()
	s.pad.hide()
	s.events.next_event=99999.
	for i in 6:await physics_frame
	var c=s.city
	var traffic=c.traffic
	check(traffic.conflict_gap(Vector3(4,0,-12),Vector3.FORWARD,9.,Vector3.LEFT*3.)<9.,"forecast crossing")
	check(is_inf(traffic.conflict_gap(Vector3(4,0,-12),Vector3.FORWARD,9.,Vector3.RIGHT*3.)),"ignore departing runner")
	var cam=Camera3D.new()
	s.add_child(cam)
	cam.fov=38.
	cam.current=true
	s.player.hide()
	s.player.set_physics_process(false)
	var a=c.walkers[4]
	var b=c.walkers[8]
	var mid=Vector3(6.54,0,13.)
	s.player.position=mid+Vector3.LEFT*3.
	c.set_physics_process(false)
	for w in [a,b]:
		w.visual.position=mid+Vector3.BACK*(.435 if w==a else -.435)
		w.visual.rotation.y=0. if w==a else PI
		w.visual.show()
		w.visual.next_pose=0.
		w.visual.fear=0.
	c.chat(a,b)
	var best=INF
	var states={}
	for i in 180:
		var t=i/15.
		c.time+=1./15.
		traffic.drive(1./15.)
		var section=i/45
		var clock=(i%45)/15.
		var focus=mid+Vector3.UP*1.11
		if section==0:
			cam.position=mid+Vector3(-3.1,1.39,-.64+.42*t)
			a.visual.speaking=float(t>1.5)
			b.visual.speaking=1.-a.visual.speaking
		else:
			b.visual.hide()
			a.visual.rotation.y=PI*.5
			a.visual.speaking=0.
			a.visual.activity=["","warm","drink","slip"][section]
			if section==3 and clock>1.1:a.visual.activity="duck"
			focus=a.visual.position+Vector3.UP*(1.23 if section!=3 else .98)
			cam.position=focus+Vector3(-2.05 if section!=3 else -3.2,.19,.85*sin(t*.9))
		cam.look_at(focus)
		for w in [a,b]:
			if w.visual.visible:w.visual.animate(1./15.,0.,.08*sin(t),c.time,3.)
		if section==0:
			c.handshake(a,b,t)
			if t>.57 and t<1.12:
				var x=a.visual.sk
				var y=b.visual.sk
				best=minf(best,x.to_global(x.get_bone_global_pose(a.visual.bones.HandR).origin).distance_to(y.to_global(y.get_bone_global_pose(b.visual.bones.HandR).origin)))
		elif a.visual.performance.strength>.8:states[a.visual.performance.state]=true
		if film:
			await process_frame
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png("res://out/road%03d.png"%i)!=OK:quit(1)
	print("HAND GAP ",best," ACTIONS ",states)
	check(best<.09,"synchronized handshake")
	check(states.has("warm") and states.has("drink") and states.has("duck") and states.has("slip"),"layered gestures")
	check(a.visual.performance.cup!=null and not a.visual.performance.cup.visible,"prop released")
	c.leave_chat(a)
	c.bump(a,Vector3.LEFT,2.1,true)
	check(a.memory_until>c.time,"remember hostile shove")
	s.pause_game()
	c.hush()
	s.driving.car.park()
	s.life.latch.stop()
	s.life.music.stop()
	for child in s.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(500)
	s.free()
	print("SHOW COMPLETE ",failures)
	quit(failures)
