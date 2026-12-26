extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func check(ok,label):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)

func run():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	var t=scene.city.traffic
	var j=scene.city.junction
	var p=scene.player
	p.position=Vector3(10,0,9)
	var nearest=INF
	var gap=INF
	var active_blinks=0
	var left=0
	var right=0
	var changed=0
	var start=Time.get_ticks_usec()
	for i in 7200:
		j.advance(1./60.,t.occupied(),false)
		t.drive(1./60.)
		if i%6!=0:continue
		for c in t.cars:
			if c.indicator!=0 and c.material.get_shader_parameter("signal_side")!=0.:active_blinks+=1
			if c.entry and absf(c.s)<1.:
				if c.turn<0:left+=1
				if c.turn>0:right+=1
				if absf(c.body.basis.z.x)>.35 and absf(c.body.basis.z.z)>.35:changed+=1
			gap=minf(gap,fposmod(c.lead.s-c.s,286.))
			if absf(c.s)>12.:continue
			for v in t.cars:
				if c.index<v.index:nearest=minf(nearest,c.body.position.distance_to(v.body.position))
	print("TRAFFIC trips=",t.passages," turns=",t.turns," left samples=",left," right samples=",right," gap=",gap," nearest=",nearest," queue=",t.peak_queue," us/tick incl. sampling=",(Time.get_ticks_usec()-start)/7200.)
	check(t.turns>=4 and changed>0 and left>0 and right>0,"left and right arcs on the road graph")
	check(active_blinks>0,"indicators flash on approach")
	check(t.peak_queue>=2 and t.passages>13,"junction clears after congestion")
	check(gap>6.29 and nearest>2.56,"turn conflicts and minimum following distance")
	var car=t.cars[0]
	var sedan=t.private_car
	var old=t.cars
	t.cars=old.slice(0,1)
	# Isolated straightaway, no oncoming cars. A slow sedan moves at 1 m/s.
	car.s=56.
	car.speed=7.
	car.entry=false
	car.lead=old[1]
	car.lead.s=125.
	t.locate(car)
	sedan.position=car.body.position+car.dir*19.
	sedan.velocity=car.dir
	sedan.occupied=true
	t.daylight=1.
	var clearance=INF
	var shift=0.
	for i in 420:
		sedan.position+=sedan.velocity/60.
		p.position=sedan.position
		t.drive(1./60.)
		clearance=minf(clearance,car.body.position.distance_to(sedan.position))
		shift=maxf(shift,absf(car.shift))
	print("PASSING clearance=",clearance," shift=",shift," completed=",t.overtakes)
	check(t.overtakes==1 and shift>2.6 and clearance>2.3 and is_zero_approx(car.shift),"merge and return while overtaking moving sedan")
	check(car.material.get_shader_parameter("lamps")==0.,"day running lights off")
	t.storm=1.
	for i in 100:t.drive(1./60.)
	check(car.material.get_shader_parameter("lamps")==1. and car.speed<car.cruise*.75,"storm lamps and speed reduction")
	t.cars=old
	car.s=56.
	car.speed=7.
	t.locate(car)
	old[4].s=-86.
	t.locate(old[4])
	t.storm=0.
	t.try_pass(car,18.,1.34)
	check(not car.passing,"reject pass when opposing traffic approaches")
	car.turn=1
	car.planned=2
	sedan.position=Vector3(10.,0.,1.34)
	t.reroute(car)
	check(car.planned==3 and car.turn==-1,"choose alternate branch when planned exit is blocked")
	scene.city.hush()
	sedan.park()
	scene.free()
	print("TRAFFIC FAILURES ",failures)
	quit(failures)
