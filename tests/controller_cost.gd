extends SceneTree
# Measure controller work only. Excludes rendering, world and physics server stepping.
func _initialize():call_deferred("run")

func run():
	var p=preload("res://player.gd").new()
	var body=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(10,1,400)
	body.position.y=-.5
	body.add_child(shape)
	root.add_child(body)
	root.add_child(p)
	p.set_physics_process(false)
	p.position=Vector3(0,.01,105)
	p.move=Vector2.UP
	for i in 5:await physics_frame
	var costs=[]
	for i in 3000:
		p.sprint=i%600>=300
		var start=Time.get_ticks_usec()
		p._physics_process(1./60.)
		if i>=120:costs.append(Time.get_ticks_usec()-start)
	costs.sort()
	print("CONTROLLER Linux CPU microseconds median=",costs[1440]," p95=",costs[2736]," distance=",105.-p.position.z)
	p.free()
	body.free()
	quit()
