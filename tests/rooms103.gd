extends SceneTree
func _initialize():call_deferred("run")
func run():
	var s=preload("res://main.tscn").instantiate()
	root.add_child(s)
	s.resume()
	s.pad.hide()
	s.events.next_event=99999.
	var p=s.player
	p.set_physics_process(false)
	p.position=Vector3(1.,.02,13.)
	s.cfg.set_value("video","Качество",2)
	s.cfg.set_value("video","Время",3)
	s.cfg.set_value("video","Погода",3)
	s.apply()
	s.winter.calendar.lock_hour=17.36
	s.winter.sync_world(s,5.)
	var cam=Camera3D.new()
	s.add_child(cam)
	cam.current=true
	cam.fov=52.
	var car=s.driving.car
	cam.environment=s.life.env
	cam.fov=65.
	s.cfg.set_value("video","Масштаб",2)
	s.apply()
	cam.environment=null
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	var views=[Vector3(-.6,2.95,19.),Vector3(-3.2,1.45,4.),Vector3(5.72,2.38,16.3)]
	var targets=[Vector3(0.,.1,1.),Vector3(-8.,3.,-10.),Vector3(8.,2.,11.)]
	for i in views.size():
		cam.position=views[i]
		cam.look_at(targets[i])
		for j in 4:await RenderingServer.frame_post_draw
		var start:=Time.get_ticks_usec()
		for j in 8:await RenderingServer.frame_post_draw
		print("RENDER sample ",i," mean_wall_ms=",(Time.get_ticks_usec()-start)/8000.," viewport_cpu_ms=",RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()))
		print("STREET ",i," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," triangles=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," gpu_ms=",RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())," static=",OS.get_static_memory_usage())
		if root.get_texture().get_image().save_png("res://out/Street%d.png"%i)!=OK:
			quit(1)
			return
	# Detail cameras share the same world, weather and exposure as the benchmarks.
	var shots=[
		["Arthur",p.position+Vector3(-.32,1.66,-1.06),p.position+Vector3(0,1.55,0),43.],
		["Sedan",car.position+car.basis*Vector3(-3.1,1.21,-4.89),car.position+Vector3.UP*.88,51.],
		["Roof",Vector3(-2.,6.4,8.),Vector3(8.5,8.,19.),69.],
		["Tree",Vector3(-2.2,3.8,-3.6),Vector3(0,4.7,-13.),63.]]
	for shot in shots:
		cam.fov=shot[3]
		cam.position=shot[1]
		cam.look_at(shot[2])
		for j in 4:await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png("res://out/%s.png"%shot[0])!=OK:
			quit(1)
			return
	# Street-level night pass, facing the projecting restaurant sign.
	p.position=Vector3(-7.52,.012,21.8)
	p.model.rotation.y=0.
	s.winter.calendar.lock_hour=19.45
	s.winter.sync_world(s,5.)
	for frame in 6:await physics_frame
	cam.fov=50.
	cam.position=Vector3(-7.14,1.68,25.17)
	cam.look_at(Vector3(-6.31,2.1,14.))
	for frame in 5:await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png("res://out/Avenue.png")!=OK:quit(1)
	cam.position=Vector3(-1.32,4.36,20.)
	cam.look_at(Vector3(-10.5,6.42,12.))
	for frame in 3:await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png("res://out/Frontage.png")!=OK:quit(1)
	s.winter.calendar.lock_hour=17.36
	s.winter.sync_world(s,5.)
	cam.fov=65.
	for detail in [
		["Market",Vector3(-6.34,1.71,21.),Vector3(-8.66,1.56,16.3)],
		["Station",Vector3(-12.,2.15,103.),Vector3(-20.,1.61,112.)],
		["Arcade",Vector3(6.76,1.64,17.),Vector3(8.7,2.1,25.)]]:
		# The station and arcade look north. Keep the player behind every lens.
		p.position=detail[1]+(detail[1]-detail[2]).slide(Vector3.UP).normalized()*1.7
		p.position.y=.02
		s.crowd.refresh()
		cam.position=detail[1]
		cam.fov=61.
		cam.look_at(detail[2])
		for j in 5:await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png("res://out/%s.png"%detail[0])!=OK:quit(1)
	# Verify the actual Mobile passes, including transitions, at runtime.
	p.position=Vector3(1.,.02,13.)
	s.cfg.set_value("video","Качество",3)
	s.cfg.set_value("video","Снег",2)
	s.apply()
	var mobile=RenderingServer.get_current_rendering_method()=="mobile"
	for shot in [
		["Wet",Vector3(-2.31,.78,21.3),Vector3(-1.6,1.51,7.),17.36,3],
		["Wreath",Vector3(-7.95,2.18,10.38),Vector3(-10.14,1.98,9.74),17.02,3],
		["Clouds",Vector3(0,12.6,23.),Vector3(6.,16.,-9.),16.74,2],
		["Lantern",Vector3(-1.25,2.14,21.82),Vector3(-5.4,2.4,16.9),19.7,4],
		["Day",Vector3(-.6,2.95,19.),Vector3(0.,.1,1.),12.,0]]:
		s.winter.calendar.lock_hour=shot[3]
		s.winter.calendar.configure(3,shot[4])
		s.winter.sync_world(s,16.)
		cam.fov=61.
		cam.position=shot[1]
		cam.look_at(shot[2])
		s.planar.timer=0.
		for j in 6:await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png("res://out/%s.png"%shot[0])!=OK:quit(1)
		if shot[0]=="Wet" and mobile:
			var capture=s.planar.buffer.get_texture().get_image()
			if capture==null or capture.is_empty() or capture.save_png("res://out/Reflection.png")!=OK:
				push_error("Missing planar buffer")
				quit(1)
				return
			print("ULTRA mirror=",capture.get_size()," frames=",s.planar.frames," snow=",s.winter.gpu.amount," integrated=",s.district_fx.atmosphere.integrated)
			if not (s.planar.active and s.planar.frames>0 and s.winter.gpu.emitting and not s.winter.snow.visible and s.district_fx.atmosphere.integrated):
				push_error("Inactive Ultra pass")
			# One controlled pair, retaining the same lens, exposure, pose and weather.
			paused=true
			var road=s.street.surface("66788c")
			var wet=root.get_texture().get_image()
			road.set_shader_parameter("planar",false)
			for j in 2:await RenderingServer.frame_post_draw
			var dry=root.get_texture().get_image()
			if dry.save_png("res://out/WetControl.png")!=OK:quit(1)
			var affected=0
			for y in range(wet.get_height()*2/3,wet.get_height(),2):
				for x in range(wet.get_width()/4,wet.get_width()*3/4,2):
					if absf(wet.get_pixel(x,y).get_luminance()-dry.get_pixel(x,y).get_luminance())>.025:affected+=1
			print("PLANAR changed road samples=",affected)
			if affected<60:push_error("Mirror has no visible contribution on the road")
			road.set_shader_parameter("planar",true)
			paused=false
	if s.winter.gpu.emitting or s.winter.snow.emitting:push_error("Clear sky emission")
	s.cfg.set_value("video","Качество",0)
	s.apply()
	for j in 2:await RenderingServer.frame_post_draw
	if s.planar.buffer or s.winter.use_gpu:push_error("Low should release the mirror and use CPU flakes")
	s.cfg.set_value("video","Качество",2)
	s.cfg.set_value("video","Снег",1)
	s.cfg.set_value("video","Погода",3)
	s.winter.calendar.lock_hour=17.36
	s.apply()
	s.winter.sync_world(s,16.)
	cam.environment=s.life.env
	var kinds=["restaurant","garage","clothes","flat","bar","cafe"]
	for i in kinds.size():
		if s.life.inside:s.life.place(0)
		for shop in s.street.venues:
			if shop.kind!=kinds[i]:continue
			s.life.venue=shop
			s.life.place(3)
			break
		p.position=s.life.ORIGIN+Vector3(.4,.02,1.24)
		cam.position=s.life.ORIGIN+Vector3(-1.6,1.9,3.54)
		cam.look_at(s.life.ORIGIN+Vector3(.55,1.23,-1.2))
		for frame in (14 if i==0 else 3):await physics_frame
		await RenderingServer.frame_post_draw
		print("CAPTURE ",i," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		if root.get_texture().get_image().save_png("res://out/Dusk%d.png"%i)!=OK:quit(1)
	RenderingServer.force_sync()
	s.pause_game()
	s.city.hush()
	car.park()
	s.life.latch.stop()
	s.life.music.stop()
	for a in s.sound.get_children():
		if a is AudioStreamPlayer3D:a.stop()
	OS.delay_msec(350)
	s.queue_free()
	for i in 5:await process_frame
	RenderingServer.force_sync()
	print("DUSK COMPLETE")
	quit()
