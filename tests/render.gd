extends SceneTree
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
	scene.resume()
	scene.pad.hide()
	var p=scene.player
	p.position=Vector3(6.32,.01,17)
	p.set_physics_process(false)
	var cam=p.arm.get_child(0)
	for j in 6:
		p.position=Vector3(0,.01,0) if j==1 or j==2 else Vector3(6.32,.01,17)
		p.pivot.rotation.y=[.18,PI,PI/2,PI-.24,-1.02,.81][j]
		p.pivot.rotation.x=-.14 if j==0 else 0.0
		p.pivot.position.y=[1.62,.948,.948,1.68,1.66,1.55][j]
		cam.h_offset=.32 if j==0 else 0
		p.arm.spring_length=[4.2,3.02,3.02,.88,4.2,4.2][j]
		if j==4: p.position=Vector3(2,.01,-8.4)
		if j==5: p.position=Vector3(-1,.01,4)
		for i in 5: await process_frame
		await RenderingServer.frame_post_draw
		print("VIEW ",j," draw ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," objects ",Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)," triangles ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		save_frame("res://out/street%d.png"%j)
	p.pivot.rotation=Vector3(-.14,0,0)
	p.pivot.position.y=1.62
	p.arm.spring_length=4.2
	cam.h_offset=.32
	p.position=Vector3(0,.03,2)
	p.set_physics_process(true)
	for i in 5: await process_frame
	for i in (0 if "--stills" in OS.get_cmdline_user_args() else 122):
		scene.pad.axis=Vector2.ZERO
		if i<18: scene.pad.axis=Vector2.UP
		elif i<38: scene.pad.axis=Vector2.DOWN
		elif i<50: scene.pad.axis=Vector2.RIGHT
		if i>=61 and i<80: p.look(Vector2(-PI/19/.004,0))
		if i>=98 and i<117: p.look(Vector2(-PI/19/.004,0))
		await RenderingServer.frame_post_draw
		save_frame("res://out/frame%03d.png"%i)
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D: child.stop()
	scene.free()
	OS.delay_msec(300)
	quit()
