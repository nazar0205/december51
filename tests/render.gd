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
	var driving=scene.get("driving")
	var stills="--stills" in OS.get_cmdline_user_args()
	p.pivot.rotation=Vector3(-.2,-2.25,0)
	p.model.rotation.y=-2.25
	p.footfall.connect(record_step.bind(scene.sound.foot))
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	capture_view(0)
	if driving:
		var car=driving.car
		var shots=[-1,24,30,36,77,99,150,156]
		var upgrade=driving.has_method("cabin")
		driving.use()
		for i in ((157 if upgrade else 78) if stills else 240):
			frame_index=i
			if driving.mode==driving.WALK and i<30:driving.use()
			if i==49:
				if driving.mode!=driving.DRIVE:
					push_error("Entry failed: "+driving.notice)
					quit(1)
					return
				driving.held[1]="gas"
			if i==86 and upgrade:driving.action("view")
			if i==94:driving.held[1]="brake"
			if i==112 and upgrade:driving.action("view")
			if i==121:driving.held[1]="hand"
			if i==137:
				scene.winter.calendar.configure(0,0)
				scene.winter.sync_world(scene,14.)
			if i==137:
				# Second take. Park on the eastern street to frame the driver's door.
				car.position=Vector3(53.3,0,85.)
				car.velocity=Vector3.ZERO
				car.rotation.y=0.
				p.pivot.rotation.y=-1.05
				driving.orbit=-1.05
				driving.reset()
			if i==142:driving.use()
			if i==170 and driving.mode!=driving.WALK:
				push_error("Exit failed")
				quit(1)
				return
			if i==171:
				p.position=Vector3(6.42,.03,22.)
				p.pivot.rotation=Vector3(-.09,0,0)
				scene.winter.calendar.configure(2,0)
			if i>=171 and i<209:scene.pad.axis=Vector2.UP
			if i==209:scene.pad.axis=Vector2.ZERO
			if i==197:scene.winter.calendar.configure(3,4)
			if i==218:scene.winter.calendar.configure(4,5)
			if i>=191:p.look(Vector2(-.018/.004,0))
			await RenderingServer.frame_post_draw
			if i in shots:
				print("DRIVE ",i," mode ",driving.mode," pos ",car.position," velocity ",car.velocity.length()," gear ",car.dynamics.gear," impacts ",car.impacts)
				capture_view(shots.find(i))
			if i==82 and "--hud" in OS.get_cmdline_user_args():
				scene.cfg.set_value("video","Интерфейс",1)
				scene.cfg.set_value("video","Метрики",0)
				scene.apply()
				scene.pad.show()
				await process_frame
				await RenderingServer.frame_post_draw
				save_frame("res://out/HUD.png")
				scene.pad.hide()
			if not stills:
				for c in city.traffic.cars:
					if c.audible:
						print("MOTOR ",i," ",c.index," ",c.motor.pitch_scale," ",c.motor.volume_db," ",cam.global_position.distance_to(c.body.position))
				if car.occupied:
					print("MOTOR ",i," 16 ",car.engine.pitch_scale," ",car.engine.volume_db," 5")
					if car.skid.playing:print("MOTOR ",i," 17 1.0 ",car.skid.volume_db," 5")
				save_frame("res://out/frame%03d.png"%i)
		frame_index=-1
		car.park()
		car.effect.stop()
	p.position=Vector3(6.43,.03,20.)
	p.pivot.rotation=Vector3(-.11,.23,0)
	for j in 4:
		scene.winter.calendar.configure([0,2,3,4][j],[6,0,4,5][j])
		scene.winter.sync_world(scene,18.)
		for k in 6:await process_frame
		await RenderingServer.frame_post_draw
		capture_view(8+j)
	# Interior takes use the same interaction and item checks as gameplay.
	var life=scene.life
	life.enabled=false
	scene.cfg.set_value("video","Интерфейс",1)
	scene.cfg.set_value("video","Метрики",0)
	scene.apply()
	scene.pad.show()
	scene.winter.calendar.configure(3,3)
	scene.winter.sync_world(scene,10.)
	for i in 160:
		frame_index=240+i
		if i==0 or i==77:
			if life.inside:life.place(0)
			p.position=Vector3(7.11,.03,32 if i==0 else 14)
			p.pivot.rotation=Vector3(-.06,-PI/2,0)
			p.model.rotation.y=-PI/2
		if i==9:life.use("shop")
		if i==21 or i==103:scene.pad.axis=Vector2.UP
		if i==27 or i==110:scene.pad.axis=Vector2.ZERO
		if i==33:life.use("bread")
		if i==43:life.use("roll")
		if i==51:
			p.position=life.ORIGIN+Vector3(-2.2,.03,.87)
			p.pivot.rotation.y=-.63
		if i==85:life.use("home")
		if i==112:p.pivot.rotation.y=.72
		if i==129:
			p.position=life.ORIGIN+Vector3(1.69,.035,.23)
			p.pivot.rotation.y=-1.52
		if i==141:life.use("eat1")
		await RenderingServer.frame_post_draw
		var shots8=[6,30,45,65,99,124,138,152]
		if i in shots8:
			print("LIFE ",i," room ",life.inside," bag ",life.bag," cash ",life.wallet)
			capture_view(12+shots8.find(i))
		if not stills:save_frame("res://out/frame%03d.png"%frame_index)
	if life.wallet!=475 or life.bag!=[1,0] or life.inside!=1:
		push_error("Interior interaction failed")
		quit(1)
		return
	life.latch.stop()
	life.music.stop()
	if city:city.hush()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D: child.stop()
	OS.delay_msec(350)
	scene.free()
	quit()

func capture_view(j):
	print("VIEW ",j," draw ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," objects ",Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)," triangles ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	save_frame("res://out/street%d.png"%j)
