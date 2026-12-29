extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok:failures+=1

func run():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	var city=scene.city
	var traffic=city.traffic
	var j=city.junction
	var p=scene.player
	var start=traffic.cars[0].s
	for i in 12:await physics_frame
	check(traffic.cars[0].s==start and city.time==0.,"menu pauses city")
	scene.resume()
	scene.set_physics_process(false)
	p.set_physics_process(false)
	city.set_physics_process(false)
	check(city.walkers.size()==20 and traffic.cars.size()==16,"population")
	check(city.walkers.all(func(w):return w.visual.sk.get_bone_count()==17 and w.visual.sk.get_child(0).mesh.get_surface_count()==1),"one surface on each walking rig")
	check(traffic.cars.all(func(c):return c.motor.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD and c.body.collision_layer==4),"engine loops and vehicle colliders")
	check(traffic.cars.all(func(v):return v.mesh.mesh==traffic.cars[0].mesh.mesh and v.mesh.mesh.get_surface_count()==1),"shared single-surface traffic mesh")
	check(j.lamps.size()==40,"four two-sided signals with pedestrian lenses")
	var states={}
	var violations=0
	var min_gap=100.
	var min_tree=100.
	var min_park=100.
	var total_us=0
	var seen_walk=false
	var seen_motor=false
	var seen_brake=false
	p.position=Vector3(0,0,8)
	for i in 5400:
		var old=j.stage
		var clock=Time.get_ticks_usec()
		city._physics_process(1./60.)
		total_us+=Time.get_ticks_usec()-clock
		states[j.stage]=true
		if j.open(0) and j.open(1):violations+=1
		if city.crossing() and traffic.occupied():violations+=1
		if old!=j.stage:
			for item in j.lamps:
				if item[2]!=0:continue
				var lit=j.lens_colors[item[0]].g>.9
				if lit!=(j.stage==j.WALK if item[1]==2 else j.open(item[1])):violations+=1
		var active=-1
		for c in traffic.cars:
			if c.entry:
				if active>=0 and active!=c.axis:violations+=1
				active=c.axis
			if c.entry and c.s-traffic.STOP<c.speed/60. and not j.open(c.axis):violations+=1
			min_gap=minf(min_gap,fposmod(c.lead.s-c.s,286.))
			if c.axis==0:
				min_tree=minf(min_tree,c.body.position.distance_to(Vector3(0,0,-13)))
				for z in [-35,-26,14,27,39]:
					var dz=absf(c.body.position.z-(z if c.dir.z<0 else z-3))
					if dz<4.96:min_park=minf(min_park,4.02-absf(c.body.position.x))
			if c.stop_light:seen_brake=true
			if c.audible:seen_motor=true
		for w in city.walkers:
			if w.in_road:
				seen_walk=true
				if j.stage not in [j.WALK,j.CLEAR_WALK]:violations+=1
			if not w.visual.position.is_finite() or absf(w.s)>41.2:violations+=1
	print("CITY changes=",j.changes," passages=",traffic.passages," pedestrian crossings=",city.crossings," visits=",city.visits," faults=",violations," gap=",min_gap," tree=",min_tree," parking=",min_park," mean_us=",float(total_us)/5400.)
	check(states.size()==8 and j.changes>=16,"cycle continues with player at spawn")
	check(violations==0,"signal interlock and bounded routes")
	check(min_gap>=6.3,"safe queue spacing")
	check(min_tree>=2.4 and min_park>2.09,"tree bypass and parked car clearance")
	check(traffic.passages>=12 and seen_brake and seen_motor,"car throughput, braking and audible motors")
	check(seen_walk and city.crossings>=8 and city.visits>=8,"crossing and sidewalk stops")
	# Stress the queues, corners, road exits and U-turns with repeated player relocations.
	var closest=100.
	var nearest_car=100.
	var conflicts=0
	for i in 7200:
		if i%900==0:
			p.position=[Vector3(1.34,0,24),Vector3(-1.34,0,4),Vector3.ZERO,Vector3(6.52,0,13),Vector3(6.5,0,6.5),Vector3(-22,0,-1.34),Vector3(60,0,60),Vector3(0,0,8)][i/900]
		city._physics_process(1./60.)
		if traffic.occupied() and city.crossing():conflicts+=1
		if i%6:continue
		for w in city.walkers:
			for u in city.walkers:
				if w.index>=u.index:continue
				closest=minf(closest,w.visual.position.distance_to(u.visual.position))
			for c in traffic.cars:
				var pos=c.body.transform.affine_inverse()*w.visual.position
				var gap=Vector2(maxf(0,absf(pos.x)-1.),maxf(0,absf(pos.z)-2.46)).length()
				nearest_car=minf(nearest_car,gap)
	print("STRESS closest=",closest," nearest_car=",nearest_car," conflicts=",conflicts)
	check(conflicts==0 and nearest_car>.5,"clearance under player interference")
	check(closest>.45,"residents keep separate at corners and U-turns")
	var walker=city.walkers.filter(func(w):return absf(w.s)>11. and absf(w.s)<38.)[0]
	p.position=walker.visual.position+walker.axis*walker.sign_dir*.71
	for k in 14:city._physics_process(1./60.)
	check(walker.reacting and absf(walker.shift)>.1,"resident avoids player")
	var c=traffic.cars[0]
	c.s=28.
	c.speed=7.
	c.entry=false
	c.lead.s=78.
	traffic.locate(c)
	p.position=c.body.position+c.dir*10.
	traffic.cooldown=0
	var before=traffic.horns
	for k in 170:traffic.drive(1./60.)
	check(c.blocked and c.speed<.01 and c.body.position.distance_to(p.position)>3.7,"driver yields to player")
	check(traffic.horns==before+1,"single horn while blocked")
	p.position=Vector3(9,0,40)
	for k in 60:traffic.drive(1./60.)
	check(c.speed>1.5 and not c.blocked,"driver resumes")
	city.quality(0)
	var low=city.radius
	city.quality(3)
	check(low<city.radius,"quality distance tiers")
	scene.pause_game()
	check(not city.can_process(),"pause freezes simulation")
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	city.hush()
	OS.delay_msec(350)
	scene.free()
	print("CITY FAILURES ",failures)
	quit(failures)
