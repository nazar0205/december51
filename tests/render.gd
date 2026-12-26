extends SceneTree
var frame_index=-1

func record_step(_pos,_yaw,foot):
	if frame_index>=0:
		print("STEP ",frame_index," ",foot.stream.resource_path.get_file()," ",foot.pitch_scale," ",foot.volume_db)

func _initialize():
	call_deferred("capture")

func save_frame(path):
	var frame=root.get_texture().get_image()
	if frame==null or frame.save_png(path)!=OK:
		push_error("Missing frame "+path)
		quit(1)

func capture():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	# Fixed scales isolate scene cost from the automatic controller.
	var ultra="--ultra" in OS.get_cmdline_user_args()
	scene.cfg.set_value("video","Качество",3 if ultra else 2)
	scene.cfg.set_value("video","Масштаб",2 if ultra else 1)
	scene.cfg.set_value("video","Тени",1)
	scene.cfg.set_value("video","Снег",2)
	scene.apply()
	print("PROFILE ",scene.setting("Качество")," fixed scale ",root.scaling_3d_scale)
	scene.resume()
	scene.pad.hide()
	var p=scene.player
	p.position=Vector3(6.32,.01,17)
	p.set_physics_process(false)
	var cam=p.arm.get_child(0)
	for j in 8:
		p.position=Vector3(0,.01,0) if j==1 or j==2 else Vector3(6.32,.01,17)
		p.pivot.rotation.y=[.18,PI,PI/2,PI-.24,-1.02,.81,0.,PI][j]
		p.pivot.rotation.x=-.14 if j==0 else 0.0
		p.pivot.position.y=[1.62,.948,.948,1.68,1.66,1.55,1.72,1.65][j]
		cam.h_offset=.32 if j==0 else 0
		p.arm.spring_length=[4.2,3.02,3.02,.88,4.2,4.2,4.2,4.2][j]
		if j>=4:
			p.position=Vector3(0,.01,8)
			p.model.rotation.y=0.
			p.pivot.position.y=[.93,.90,1.4,1.69][j-4]
			p.pivot.rotation.y=[PI/2,-1.23,.36,PI+.31][j-4]
			p.arm.spring_length=[3.65,4.12,2.4,.91][j-4]
			scene.pad.running=j==5
			scene.pad.axis=Vector2.UP.rotated(p.pivot.rotation.y) if j<7 else Vector2.ZERO
			p.set_physics_process(j<7)
			if j==7:
				p.equip("Fedora",false)
				p.motion.tick(.016,Vector2.ZERO,0.,0.)
				for k in 20:p.motion.tick(.016,Vector2.ZERO,0.,0.)
		for i in (12 if j==7 else 5): await process_frame
		await RenderingServer.frame_post_draw
		print("VIEW ",j," draw ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," objects ",Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)," triangles ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		save_frame("res://out/street%d.png"%j)
	p.equip("Fedora",true)
	scene.pad.running=false
	cam.fov=44
	p.pivot.rotation=Vector3(-.14,0,0)
	p.pivot.position.y=1.62
	p.arm.spring_length=4.2
	cam.h_offset=.32
	p.position=Vector3(6.52,.03,23)
	p.set_physics_process(true)
	for i in 5: await process_frame
	p.footfall.connect(record_step.bind(scene.sound.foot))
	for i in (0 if "--stills" in OS.get_cmdline_user_args() else 240):
		frame_index=i
		scene.pad.axis=Vector2.ZERO
		if i<48:
			scene.pad.axis=Vector2.UP
		if i==48:
			p.position=Vector3(0,.01,22)
			p.pivot.rotation=Vector3(0,PI/2,0)
			p.pivot.position.y=.95
			p.arm.spring_length=4.05
			scene.pad.running=true
		if i>=48 and i<96:
			scene.pad.axis=Vector2.RIGHT
		if i==96:
			p.pivot.rotation=Vector3(-.12,0,0)
			p.pivot.position.y=1.58
			p.arm.spring_length=4.2
			scene.begin_run()
		if i>=96 and i<146:
			scene.pad.axis=Vector2.UP if i<108 else Vector2.DOWN
		if i==146:
			scene.end_run()
			scene.pad.running=false
		if i>=155 and i<217:
			p.look(Vector2(-TAU/62/.004,0))
		if i>=217:
			p.pivot.position.y=lerpf(p.pivot.position.y,1.68,.22)
			p.arm.spring_length=lerpf(p.arm.spring_length,1.18,.15)
		await RenderingServer.frame_post_draw
		save_frame("res://out/frame%03d.png"%i)
	frame_index=-1
	if "--hud" in OS.get_cmdline_user_args():
		scene.cfg.set_value("video","Интерфейс",1)
		scene.cfg.set_value("video","Метрики",0)
		scene.apply()
		scene.pad.show()
		for i in 12:await process_frame
		await RenderingServer.frame_post_draw
		save_frame("res://out/HUD.png")
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D: child.stop()
	scene.free()
	OS.delay_msec(300)
	quit()
