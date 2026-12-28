extends SceneTree
# Isolate new simulation callbacks from rendering, frame pacing and animation.
func _initialize():call_deferred("run")
func run():
	var s=preload("res://main.tscn").instantiate()
	root.add_child(s)
	s.resume()
	s.events.next_event=99999.
	var fx=s.district_fx
	var car=s.driving.car
	s.winter.calendar.configure(4,5)
	s.winter.sync_world(s,12.)
	for i in 6:await physics_frame
	for level in [0,2,3]:
		s.cfg.set_value("video","Качество",level)
		s.apply()
		var times=PackedInt64Array()
		for i in 1280:
			if i%120==0:fx.scatter(Vector3(0,1.5,9.),Vector3.UP,8)
			var start=Time.get_ticks_usec()
			fx._physics_process(1./60.)
			fx.atmosphere._physics_process(1./60.)
			car.fittings.tick(1./60.,1.)
			if i>=80:times.append(Time.get_ticks_usec()-start)
		times.sort()
		print("FX CPU tier=",level," median_us=",times[600]," p95_us=",times[1140]," p99_us=",times[1188]," pool=",fx.chips.size())
	s.pause_game()
	s.city.hush()
	car.park()
	for a in s.sound.get_children():
		if a is AudioStreamPlayer3D:a.stop()
	OS.delay_msec(350)
	s.queue_free()
	for i in 5:await process_frame
	quit()
