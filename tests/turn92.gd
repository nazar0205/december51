extends SceneTree
# Same inputs for both builds, physics ticks at 60 Hz. Measure settling time
# and the largest change of heading speed between successive ticks.
func _initialize():call_deferred("run")
func run():
	var p=preload("res://player.gd").new()
	root.add_child(p)
	p.set_physics_process(false)
	var floor_body=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(40,1,80)
	floor_body.add_child(shape)
	floor_body.position.y=-.5
	root.add_child(floor_body)
	await physics_frame
	await physics_frame
	var dt=1./60.
	for deg in [90,180]:
		p.model.rotation.y=0.
		p.velocity=Vector3.ZERO
		p.move=Vector2.ZERO
		for i in 35:p._physics_process(dt)
		p.move=Vector2.RIGHT if deg==90 else Vector2.DOWN
		var goal=-PI/2 if deg==90 else PI
		var max_delta=0.
		var old_rate=0.
		var first=0.
		var tick=0
		var peak=0.
		for i in 50:
			var before=p.model.rotation.y
			p._physics_process(dt)
			var rate=angle_difference(before,p.model.rotation.y)/dt
			if i==0:first=rate
			max_delta=maxf(max_delta,absf(rate-old_rate))
			peak=maxf(peak,absf(rate))
			old_rate=rate
			if tick==0 and absf(angle_difference(p.model.rotation.y,goal))<.035:tick=i+1
		print("TURN degrees=",deg," ticks=",tick," first=",first," peak=",peak," max_delta=",max_delta)
	p.position=Vector3(0,.01,8)
	p.move=Vector2.UP
	for i in 80:p._physics_process(dt)
	var low=10.
	var high=-10.
	var last_y=0.
	var old_step=0.
	var jerk=0.
	for i in 180:
		p._physics_process(dt)
		var y=p.skeleton.get_bone_pose_position(p.feet.hips).y
		var step=y-last_y
		if i>1:jerk=maxf(jerk,absf(step-old_step))
		low=minf(low,y)
		high=maxf(high,y)
		last_y=y
		old_step=step
	print("WALK vertical_range_mm=",(high-low)*1000.," peak_second_difference_mm=",jerk*1000.)
	p.free()
	floor_body.free()
	quit()
