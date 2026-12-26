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
	var city=scene.get("city")
	var cam=p.arm.get_child(0)
	var shots=[
		[6.53,17.,.24,-.14,4.2],
		[6.6,7.6,.94,-.09,3.8],
		[-6.56,-8.,-2.27,-.18,4.2],
		[6.43,11.,.19,-.09,3.3],
		[9.,-6.57,2.1,-.12,3.9],
		[-7.7,6.43,-1.23,-.19,4.2],
		[6.61,7.5,.84,-.14,4.2],
		[-6.51,8.,-.52,-.1,3.9]
	]
	for j in 8:
		var shot=shots[j]
		p.position=Vector3(shot[0],.01,shot[1])
		p.model.rotation.y=shot[2]
		p.pivot.rotation=Vector3(shot[3],shot[2],0)
		p.arm.spring_length=shot[4]
		if city:
			# Advance the simulation between shots without drawing the intervening frames.
			var until=[0.,1.4,3.,5.,12.8,15.4,25.,27.3][j]
			while city.time<until:city._physics_process(1./60.)
		for i in 6:await process_frame
		await RenderingServer.frame_post_draw
		if city:
			var box=city.junction
			for n in box.lamps.size():
				var actual=box.batch.get_instance_color(n)
				if absf(actual.g-box.lens_colors[n].g)>.03:
					push_error("Wrong signal color "+str(actual))
					quit(1)
					return
			print("SIGNAL ",j," phase ",box.stage," passed ",city.traffic.passages," crossed ",city.crossings)
		print("VIEW ",j," draw ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," objects ",Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)," triangles ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		save_frame("res://out/street%d.png"%j)
	p.position=Vector3(6.51,.01,21.)
	p.model.rotation.y=0.
	p.pivot.rotation=Vector3(-.14,.16,0)
	p.arm.spring_length=4.2
	for i in 5:await process_frame
	p.footfall.connect(record_step.bind(scene.sound.foot))
	for i in (0 if "--stills" in OS.get_cmdline_user_args() else 240):
		frame_index=i
		scene.pad.axis=Vector2.ZERO
		if i<68:scene.pad.axis=Vector2.UP.rotated(p.pivot.rotation.y)
		if i>=59 and i<85:p.look(Vector2(-.029/.004,0))
		if i==94:
			p.position=Vector3(-6.54,.01,-7.2)
			p.model.rotation.y=-2.31
			p.pivot.rotation=Vector3(-.12,-2.31,0)
			p.pending=Vector2.ZERO
		if i==159:
			p.position=Vector3(6.6,.01,7.6)
			p.model.rotation.y=.84
			p.pivot.rotation=Vector3(-.14,.84,0)
			while city.junction.stage!=city.junction.WALK and city.time<90.:city._physics_process(1./60.)
		if i>=165:p.look(Vector2(.0045/.004,0))
		await RenderingServer.frame_post_draw
		if city:
			for car in city.traffic.cars:
				if car.audible:
					print("MOTOR ",i," ",car.index," ",car.motor.pitch_scale," ",car.motor.volume_db," ",cam.global_position.distance_to(car.body.position))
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
	if city:city.hush()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D: child.stop()
	OS.delay_msec(350)
	scene.free()
	quit()
