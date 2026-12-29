extends SceneTree
# Same source is run against both revisions. Wall time is real (not the
# simulated fixed timestep); software Vulkan is not a phone benchmark.
const DT=1./60.
func _initialize():call_deferred("run")

func stats(values:Array)->String:
	values.sort()
	var total=0.
	for value in values:total+=value
	return "mean=%.3f median=%.3f p95=%.3f n=%d"%[total/values.size(),values[values.size()/2],values[mini(values.size()-1,ceili(values.size()*.95)-1)],values.size()]

func sample(label:String,s,frames:int):
	var wall=[]
	var gpu=[]
	var cpu=[]
	var draws=[]
	var triangles=[]
	for i in 6:await RenderingServer.frame_post_draw
	var last=Time.get_ticks_usec()
	for i in frames:
		await RenderingServer.frame_post_draw
		var now=Time.get_ticks_usec()
		wall.append((now-last)*.001)
		last=now
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()))
		draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		triangles.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	for pair in [["wall_ms",wall],["viewport_gpu_ms",gpu],["viewport_cpu_ms",cpu],["draws",draws],["triangles",triangles]]:
		print("PERF ",label," ",pair[0]," ",stats(pair[1]))

func cpu_pass(s,tier:int):
	s.cfg.set_value("video","Качество",tier)
	s.apply()
	Engine.max_fps=0
	var systems=[s,s.city,s.quarters,s.crowd,s.district_fx.atmosphere,s.driving]
	var names=["world_weather_audio","city_traffic_contacts","district","street_crowd","atmosphere","driving"]
	var times=[]
	for node in systems:
		node.set_physics_process(false)
		times.append([])
	for i in 260:
		await physics_frame
		for j in systems.size():
			var start=Time.get_ticks_usec()
			systems[j]._physics_process(DT)
			var cost=(Time.get_ticks_usec()-start)*.001
			if i>=20:times[j].append(cost)
	for j in systems.size():
		print("PERF CPU tier=",tier," ",names[j]," ms ",stats(times[j]))
		systems[j].set_physics_process(true)

func run():
	var s=preload("res://main.tscn").instantiate()
	root.add_child(s)
	s.resume()
	Engine.max_fps=0
	s.pad.hide()
	s.events.next_event=99999.
	s.player.set_physics_process(false)
	s.player.position=Vector3(1.,.02,13.)
	s.cfg.set_value("video","Масштаб",2)
	s.cfg.set_value("video","Тени",1)
	s.cfg.set_value("video","Снег",2)
	s.cfg.set_value("video","Время",3)
	s.cfg.set_value("video","Погода",4)
	s.cfg.set_value("video","Цвет",1)
	s.apply()
	s.winter.calendar.lock_hour=17.36
	s.winter.sync_world(s,16.)
	if DisplayServer.get_name()=="headless":
		for tier in [2,3]:await cpu_pass(s,tier)
	else:
		var cam=Camera3D.new()
		s.add_child(cam)
		cam.current=true
		cam.fov=65.
		cam.position=Vector3(-.6,2.95,19.)
		cam.look_at(Vector3(0.,.1,1.))
		var env=s.winter.get_child(0).environment
		for tier in [2,3]:
			s.cfg.set_value("video","Качество",tier)
			s.apply()
			RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
			print("CONFIG tier=",tier," viewport=",root.size," scale=",root.scaling_3d_scale," msaa=",root.msaa_3d," shadow=",s.winter.sun.directional_shadow_max_distance," flakes=",s.winter.gpu.amount)
			await sample("tier%d/full"%tier,s,20)
			if root.get_texture().get_image().save_png("res://out/Perf%d.png"%tier)!=OK:
				quit(1)
				return
			# One-factor diagnostics only. Every shipping setting is restored.
			s.winter.sun.shadow_enabled=false
			await sample("tier%d/no_shadows"%tier,s,10)
			s.winter.sun.shadow_enabled=true
			var glow:bool=env.glow_enabled
			env.glow_enabled=false
			await sample("tier%d/no_bloom"%tier,s,10)
			env.glow_enabled=glow
			s.winter.flakes_enabled=false
			s.winter.gpu.hide()
			s.winter.gpu.emitting=false
			s.winter.snow.hide()
			s.winter.snow.emitting=false
			await sample("tier%d/no_snow"%tier,s,10)
			s.winter.flakes_enabled=true
			var air=s.district_fx.atmosphere
			air.set_physics_process(false)
			var cones=air.heads+air.shafts+air.windows
			var flags=[]
			for cone in cones:
				flags.append(cone.visible)
				cone.hide()
			await sample("tier%d/no_volume"%tier,s,10)
			for i in cones.size():cones[i].visible=flags[i]
			air.set_physics_process(true)
			if tier==3 and s.planar.buffer:
				s.planar.set_process(false)
				s.planar.stop()
				await sample("tier3/no_planar",s,10)
				s.planar.set_process(true)
			await sample("tier%d/restored"%tier,s,12)
	s.city.hush()
	s.driving.car.park()
	for a in s.sound.get_children():
		if a is AudioStreamPlayer3D:a.stop()
	OS.delay_msec(350)
	s.free()
	print("PERF COMPLETE")
	quit()
