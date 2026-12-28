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
	var p=s.player
	var detail=p.skeleton.get_node("Anatomy/WinterTailoring")
	check(detail.get_node(detail.skeleton)==p.skeleton and detail.skin==p.skeleton.get_node("Anatomy").skin,"shared hero skeleton")
	for model in 6:
		var near=preload("res://tailor107.gd").get_mesh(model)
		var arrays=near.surface_get_arrays(0)
		var weights=arrays[Mesh.ARRAY_WEIGHTS]
		var bones=arrays[Mesh.ARRAY_BONES]
		var valid=weights.size()==4*arrays[0].size()
		for j in range(0,weights.size(),4):
			if bones[j]>=17 or absf(weights[j]+weights[j+1]+weights[j+2]+weights[j+3]-1.)>.005:valid=false
		check(valid,"skin weights and binds %d"%model)
	var cam=Camera3D.new()
	s.add_child(cam)
	cam.fov=36.
	cam.current=true
	p.set_physics_process(false)
	c.set_physics_process(false)
	c.traffic.hide()
	s.driving.car.hide()
	s.driving.car.position=Vector3(3.55,0,29.)
	var mid=Vector3(6.54,0,11.)
	p.position=mid
	p.model.rotation.y=PI*.5
	p.steam.emitting=false
	var a=c.walkers[3]
	var b=c.walkers[4]
	var w=c.walkers[1]
	for u in c.walkers:u.visual.hide()
	for u in [a,b,w]:
		var r=u.visual
		r.position=mid
		r.rotation.y=PI*.5
		r.next_pose=0.
		r.fear=0.
		r.activity="scan"
		r.show()
		r.animate(.05,0.,0.,c.time,2.)
		check(r.portrait and r.surface.mesh.surface_get_array_len(0)>12000,"close geometry %d"%r.variant)
		var m=r.surface.mesh
		r.next_pose=0.
		r.animate(.05,0.,0.,c.time,5.1)
		check(r.surface.mesh==m,"stable in transition band")
		r.next_pose=0.
		r.animate(.05,0.,0.,c.time,10.)
		check(not r.portrait and r.surface.mesh==r.base_mesh,"restore street LOD")
		r.hide()
	var blink=0.
	var fall_height=1.
	var low=INF
	var first=0.
	var dt=1./15.
	for i in 210:
		c.time+=dt
		var t=i*dt
		var focus=mid+Vector3.UP*1.56
		var offset=Vector3(-.91,.068,.36*sin(t*1.2))
		if i<42:
			p.motion.tick(dt,Vector2.ZERO,0.,0.)
			p.feet.apply(dt,p.motion.cycle,0.,p.motion.stride,0.,true,false)
			p.knit.set_shader_parameter("eyes",preload("res://tailor107.gd").eyes(t,51,sin(t),0.))
			p.knit.set_shader_parameter("drape",Vector2(.016*sin(t*3.),.004))
			offset.x-=.33*t
		elif i<120:
			p.hide()
			var r=a.visual if i<81 else b.visual
			a.visual.visible=i<81
			b.visual.visible=i>=81
			r.activity="scan" if i<81 else "warm"
			r.animate(dt,0.,sin(t*2.)*.19,c.time,1.)
			focus=mid+Vector3.UP*(1.584*r.height)
			blink=maxf(blink,r.iris_pose.z)
			offset=Vector3(-.99-.28*cos(t*2.),.035,.23*sin(t))
		else:
			b.visual.hide()
			var r=w.visual
			r.show()
			if i<150:
				r.rotation.y=PI
				r.position=Vector3(2.2,0,9.)+Vector3.BACK*(i-150)*dt*1.4
				r.activity="walk"
				r.animate(dt,1.4,0.,c.time,3.)
			elif i==150:
				w.contact_until=0.
				w.engaged=false
				c.bump(w,Vector3.BACK,6.1,false)
				check(w.rig and w.rig.active,"active support")
				if w.rig:first=w.rig.support
			if i>=150:
				for step in 4:
					if w.recovery>0.:c.recover(w,dt*.25)
					else:r.animate(dt*.25,0.,0.,c.time+step*.0167,3.)
				fall_height=r.sk.get_bone_pose_position(r.bones.Hips).y
				low=minf(low,fall_height)
			focus=r.position+Vector3.UP*(.74+.23*fall_height)
			offset=Vector3(-3.55,.63,-.52)
		cam.position=focus+offset
		cam.look_at(focus)
		if film:
			await process_frame
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png("res://out/road%03d.png"%i)!=OK:quit(1)
	print("BALANCE ",first," minimum ",low," standing ",fall_height," blink ",blink)
	check(low<.44 and fall_height>.82 and not w.rig,"fall to standing")
	check(blink>.5,"blink seen")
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
