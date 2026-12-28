extends SceneTree
var failures=0
func check(ok,label):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)
func _initialize():call_deferred("run")

func aim_at(p,point):
	p.pending=Vector2.ZERO
	var v=point-p.pivot.global_position
	var d=v.slide(Vector3.UP).length()
	var offset=p.arm.get_child(0).h_offset
	p.pivot.rotation.y=atan2(-v.x,-v.z)+asin(offset/d)
	p.pivot.rotation.x=atan2(v.y,sqrt(d*d-offset*offset))

func geometry(g,car,label):
	var node=car.node
	node.show()
	for i in 6:
		var q=g.PANELS[i]
		var center=(q[0]+q[1]+q[2]+q[3])*.25
		# Both windscreens have metal dividers. Aim inside a clear half.
		if i<2:center.x=.28
		var n=(q[1]-q[0]).cross(q[2]-q[0]).normalized()
		if n.dot(center-Vector3(0,1.24,.25))<0.:n=-n
		var hit=g.trace(node.to_global(center+n*.96),node.to_global(center-n*.09))
		check(hit and hit.car==car and hit.pane==i,label+" pane "+str(i))
	for i in 4:
		var side=1. if i%2 else -1.
		var z=(-1.52 if i<2 else 1.52)+.23
		var hit=g.trace(node.to_global(Vector3(side*1.23,.23,z)),node.to_global(Vector3(side*.78,.23,z)))
		check(hit and hit.car==car and hit.wheel==i,label+" tyre "+str(i))
	var a=node.to_global(Vector3(1.7,1.29,.85))
	var b=node.to_global(Vector3(-1.7,1.29,.85))
	if not car.driver:
		var hit=g.trace(a,b)
		check(hit and g.impact(hit)=="glass" and g.impact(hit)=="" and car.holes==32,label+" independent pane")
		hit=g.trace(a,b)
		check(hit and hit.pane==4,label+" far pane through opening")
		hit=g.trace(node.to_global(Vector3(1.23,.24,1.74)),node.to_global(Vector3(.78,.24,1.74)))
		check(hit and g.impact(hit)=="tyre" and g.impact(hit)=="" and car.flats==8,label+" puncture once")
		if car.lane:check(car.lane.cruise<=2.4,"traffic speed capped")
	var door=g.trace(node.to_global(Vector3(1.7,.75,.9)),node.to_global(Vector3(-1.7,.75,.9)))
	check(door and door.pane==-1 and door.wheel==-1,label+" solid door")

func run():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.resume()
	for i in 5:await physics_frame
	var g=scene.street.garage
	var parked=g.fleet.filter(func(c):return not c.driver and not c.lane)
	var traffic=g.fleet.filter(func(c):return c.lane!=null)
	var car=scene.driving.car.glazing
	check(g.fleet.size()==27 and parked.size()==10 and traffic.size()==16,"fleet 10 parked 16 traffic 1 playable")
	check(g.fleet.all(func(c):return c.glass.mesh==g.glass_mesh and c.shapes.size()>0),"shared glazing and collision mesh")
	geometry(g,car,"playable")
	geometry(g,parked[0],"parked")
	geometry(g,traffic[0],"moving")
	check(car.flats==0 and car.holes==0,"no damage shared between cars")
	check(parked[0].tint!=parked[1].tint and parked[1].tint==traffic[1].tint and parked[1].tint.get_shader_parameter("broken")==0,"copy glass material only on impact")
	var samples=[]
	var from=car.node.to_global(Vector3(1.7,1.29,.85))
	var to=car.node.to_global(Vector3(-12.,1.29,.85))
	for i in 550:
		var before=Time.get_ticks_usec()
		g.trace(from,to)
		if i>=50:samples.append(Time.get_ticks_usec()-before)
	samples.sort()
	print("TRACE Linux CPU microseconds median=",samples[250]," p95=",samples[475])
	var p=scene.player
	p.position=Vector3(6.6,.01,10.97)
	p.model.rotation.y=PI/2.
	p.pivot.rotation.y=PI/2.
	for i in 20:await physics_frame
	check(p.arm.collision_mask & 16,"on-foot camera respects awning layer")
	for point in [Vector3(.715,1.26,.81),Vector3(.98,.31,-1.41)]:
		for i in 15:
			aim_at(p,car.node.to_global(point))
			await physics_frame
		scene.fight.action("gun")
		for i in 28:await physics_frame
		print("SHOT ",point," masks ",car.holes," ",car.flats)
	check(car.holes==32,"gun breaks right rear glass")
	check(car.driver.wheels[1].scale.y>.85 and car.driver.wheels[1].scale.y<1.,"tyre loses pressure progressively")
	for i in 282:await physics_frame
	check(car.flats==2 and car.driver.flat[1] and car.driver.wheels[1].scale.y<.85,"gun deflates right front tyre")
	var d=car.driver.dynamics
	d.advance(1./60.,Vector3(0,0,-12),Basis.IDENTITY,Vector3.ZERO,0.,0.,0.,false)
	check(d.punctures==1 and d.mu<d.grip(Vector3.ZERO) and d.pull!=0.,"grip and pull after puncture")
	scene.city.hush()
	scene.driving.car.park()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.free()
	print("VEHICLES FAILURES ",failures)
	quit(failures)
