extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func check(ok,label):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)

func run():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	var city=scene.city
	var t=city.traffic
	var p=scene.player
	var car=t.private_car
	var dt=1./60.
	var control="--control" in OS.get_cmdline_user_args()
	await physics_frame
	await physics_frame
	var w=city.walkers[0]
	w.wait=10.
	w.s=16.
	w.visual.position=city.point(w)
	p.position=w.visual.position+Vector3.BACK*2.
	p.model.rotation.y=0.
	p.pivot.rotation=Vector3.ZERO
	p.move=Vector2.UP
	var closest=10.
	var start=w.visual.position
	for i in 66:
		p._physics_process(dt)
		city._physics_process(dt)
		closest=minf(closest,p.position.distance_to(w.visual.position))
	print("BUMP closest=",closest," displacement=",start.distance_to(w.visual.position))
	if not control:
		check(closest>.61 and city.shoves>0 and w.anger>0.,"walking contact and memory")
		city.time+=1.
		city.bump(w,Vector3.FORWARD,6.2,true)
		check(w.rig!=null and w.recovery>0.,"sprint activates articulated fall")
		p.position=Vector3(10,0,45)
		for i in 245:city.walk(w,dt)
		check(w.rig==null and w.recovery==0. and w.visual.position.is_finite(),"stand up after shove")
		var other=city.walkers[1]
		var wall=StaticBody3D.new()
		var col=CollisionShape3D.new()
		col.shape=BoxShape3D.new()
		col.shape.size=Vector3(4.,2.,.12)
		wall.add_child(col)
		city.add_child(wall)
		wall.position=Vector3(51,1,55)
		other.visual.position=Vector3(51,0,56)
		await physics_frame
		await physics_frame
		city.sweep(other,Vector3(.3,0,-3.))
		check(other.visual.position.z>55.32 and other.visual.position.x>51.2,"wall sweep with slide")
		wall.free()
		other.visual.position=Vector3(51,0,70)
		other.style=2
		other.anger=4.
		other.in_road=false
		p.position=other.visual.position+Vector3.RIGHT
		city.decide(other,Vector3.RIGHT)
		check(other.engaged,"repeated provocation can trigger retaliation")
		scene.fight.reset()
	var all=t.cars
	t.cars=all.slice(0,1)
	var c=t.cars[0]
	c.s=60.
	c.speed=7.
	c.entry=false
	c.turn=0
	c.planned=-1
	c.lead=c
	t.locate(c)
	p.velocity=Vector3.ZERO
	p.position=c.body.position+c.dir*14.
	var old=c.lane
	var back=0.
	var peak=c.s
	var clearance=INF
	for i in 1080:
		t.drive(dt)
		if c.lane==old:
			peak=maxf(peak,c.s)
			back=maxf(back,peak-c.s)
		clearance=minf(clearance,c.body.position.distance_to(p.position))
	print("DEADEND reversed_m=",back," changed_lane=",c.lane!=old," speed=",c.speed," clearance=",clearance)
	if not control:
		check(c.lane!=old and back>2.6 and c.speed>2. and clearance>3.5,"reverse, three-point turn and resume")
		c.retry=0.
		var opposing=all[1]
		opposing.dir=-c.dir
		opposing.body.position=c.body.position+c.dir*12.
		t.cars=all.slice(0,2)
		t.reserve(c)
		check(c.stage==0,"reject turn into approaching traffic")
		var cruise=c.cruise
		t.crash(c.body,8.)
		check(c.alarm>0. and c.cruise<cruise and opposing.caution>0.,"crash propagates caution")
	t.cars=all
	city.hush()
	car.park()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.free()
	print("INTERACTION FAILURES ",failures)
	quit(failures)
