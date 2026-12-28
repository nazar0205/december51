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
	var mid=Vector3(6.54,0,11.)
	s.driving.car.hide()
	traffic.hide()
	s.player.position=mid+Vector3.LEFT*3.
	c.set_physics_process(false)
	for w in [a,b]:
		w.visual.position=mid+Vector3.BACK*(.435 if w==a else -.435)
		w.visual.rotation.y=0. if w==a else PI
		w.visual.show()
		w.visual.next_pose=0.
		w.visual.fear=0.
	c.chat(a,b)
	a.visual.activity="talk"
	b.visual.activity="talk"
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
			cam.position=mid+Vector3(-3.1,1.39,-.42+.23*t)
			a.visual.speaking=float(t>1.5)
			b.visual.speaking=1.-a.visual.speaking
		else:
			b.visual.hide()
			a.visual.rotation.y=PI*.5
			a.visual.speaking=0.
			a.visual.activity=["","warm","drink","slip"][section]
			if section==3 and clock>1.1:a.visual.activity="duck"
			focus=a.visual.position+Vector3.UP*(1.23 if section!=3 else .98)
			cam.position=focus+Vector3(-2.05 if section!=3 else -3.2,.19,.42*sin(t*.9))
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
	for place in s.street.venues:
		if place.kind!="cafe" or absf(place.at.z)<=10.:continue
		c.calendar.hour=14.
		a.lane=6.56*signf(place.at.x)
		a.s=place.at.z
		a.visual.position=Vector3(a.lane,0.,a.s)
		a.hunger=1.
		a.next_stop=0.
		a.wait=0.
		a.fear=0.
		a.in_road=false
		a.anger=0.
		c.walk(a,1./60.)
		check(a.visit_at==place and c.reservations.has(place.at),"select available cafe")
		a.wait=0.
		c.walk(a,1./60.)
		check(not c.reservations.has(place.at),"release cafe reservation")
		break
	for shop in s.street.venues:
		if shop.kind=="cafe":
			s.life.venue=shop
			s.life.place(3)
			break
	s.player.position=s.life.ORIGIN+Vector3(.1,.02,2.4)
	cam.environment=s.life.env
	cam.position=s.life.ORIGIN+Vector3(-1.22,1.48,.57)
	cam.look_at(s.life.ORIGIN+Vector3(-3.31,1.,1.83))
	cam.fov=52.
	var room=s.life.room
	s.life.set_physics_process(false)
	var guest=room.guests[0].actor
	var low=10.
	for i in 90:
		room.update(1./15.,Vector3.ZERO,1.)
		low=minf(low,guest.sk.get_bone_pose_position(guest.bones.Hips).y)
		if film:
			await process_frame
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png("res://out/road%03d.png"%(180+i))!=OK:quit(1)
	check(low<.76 and guest.performance.state=="drink" and guest.performance.cup.visible,"cafe seat and drink")
	for i in 165:room.update(1./15.,Vector3.ZERO,1.)
	check(guest.position.x> -2. and not guest.performance.cup.visible,"stand and leave table")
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
