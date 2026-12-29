extends SceneTree
var failures=0
var scene
var driver
var car
const Model=preload("res://chassis.gd")
func _initialize():call_deferred("run")
func check(ok,label):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)
func touch(key,id,press):
	var e=InputEventScreenTouch.new()
	e.index=id
	e.position=driver.widgets[key].get_global_rect().get_center()
	e.pressed=press
	root.push_input(e,true)

func stop_distance(point):
	var model=Model.new()
	var vel=Vector3.FORWARD*10.
	var dist=0.
	for i in 600:
		vel=model.advance(1./60.,vel,Basis.IDENTITY,point,0.,0.,1.,false)
		dist+=vel.length()/60.
		if vel.length()<.05:break
	return dist

func run():
	root.size=Vector2i(1280,720)
	scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	driver=scene.driving
	car=driver.car
	var p=scene.player
	var road=stop_distance(Vector3.ZERO)
	var snow=stop_distance(Vector3(5,0,13))
	var ice=stop_distance(Vector3(7,0,2.9))
	print("BRAKING at 10 m/s fixed surface road=",road," snow=",snow," ice=",ice)
	check(road>6. and road<9. and snow>road and ice>snow,"grip and stopping distances")
	var spring=Model.new()
	for i in 45:spring.suspend(1./60.,[.08,0.,0.,0.])
	check(spring.travel[0]>.074 and is_zero_approx(spring.travel[1]) and spring.road_roll<0.,"one-wheel spring deflection")
	var chassis=Model.new()
	var v=Vector3.ZERO
	var facing=Basis.IDENTITY
	for i in 700:v=chassis.advance(1./60.,v,facing,Vector3.ZERO,0.,1.,0.,false)
	check(chassis.gear==3 and v.length()>19.,"automatic upshifts")
	var coast=chassis.advance(1./60.,v,facing,Vector3.ZERO,0.,0.,0.,false)
	check(coast.length()<v.length() and coast.length()>v.length()-.05,"rolling inertia")
	for i in 38:
		v=chassis.advance(1./60.,v,facing,Vector3.ZERO,1.,0.,0.,true)
		facing=facing.rotated(Vector3.UP,-chassis.yaw/60.)
	check(chassis.slip>.6 and absf(v.dot(facing.x))>3.,"handbrake induces drift")
	check(absf(chassis.roll)>.001 and absf(chassis.pitch)>.001,"sprung body responds")
	scene.cfg.set_value("video","Музыка",1)
	scene.apply()
	scene.resume()
	for i in 6:await physics_frame
	check(driver.can_enter() and driver.widgets.enter.visible,"car accessible from spawn")
	var fit=true
	for b in driver.widgets.values():
		if not Rect2(Vector2.ZERO,scene.pad.size).encloses(b.get_global_rect()):fit=false
	check(fit,"controls inside landscape viewport")
	touch("enter",1,true)
	touch("enter",1,false)
	var opened=0.
	var bent=0.
	for i in 165:
		await physics_frame
		opened=maxf(opened,absf(car.shell.get_node("DoorL").rotation.y))
		bent=maxf(bent,p.skeleton.get_bone_pose_rotation(p.skeleton.find_bone("Chest")).get_angle())
	check(opened>.9 and car.occupied and driver.mode==driver.DRIVE,"animated entry")
	check(bent>.54,"driver bends under door frame")
	check(p.arm.collision_mask==21 and car.winter_fx.exhaust.emitting,"camera volume and exhaust")
	touch("view",5,true)
	touch("view",5,false)
	check(car.cockpit.enabled and car.cockpit.view.current and car.cockpit.needle.visible,"cockpit and instrument panel")
	var head=p.skeleton.find_bone("Head")
	check(p.skeleton.get_node("Anatomy").visible and p.skeleton.get_bone_pose_scale(head).x<.01,"hands kept in cockpit")
	touch("view",5,true)
	touch("view",5,false)
	check(not car.cockpit.enabled and p.arm.get_child(0).current,"restore chase view")
	check(p.skeleton.get_bone_pose_scale(head).is_equal_approx(Vector3.ONE),"restore driver head")
	check(not p.is_physics_processing() and not scene.run.visible and scene.pad.driving,"separate controls")
	check(car.beams[0].visible and car.beams[1].visible,"headlights")
	touch("lights",3,true)
	touch("lights",3,false)
	check(not car.beams[0].visible,"lights off")
	touch("radio",3,true)
	touch("radio",3,false)
	check(car.radio_on and car.radio.stream.resource_path.ends_with("cafe.ogg"),"original radio")
	touch("gas",1,true)
	touch("left",2,true)
	for i in 30:await physics_frame
	check(car.velocity.length()>1. and car.dynamics.steer<-.25 and car.rotation.y>0.,"two-finger steering")
	check(car.to_local(p.model.global_position).distance_to(driver.SEAT)<.001 and not p.steam.emitting,"driver follows seat through steering")
	check(absf(car.rim.rotation.z)>.1 and absf(car.wheels[0].rotation.x)>.02,"wheel and steering animation")
	touch("left",2,false)
	touch("exit",2,true)
	touch("exit",2,false)
	check(driver.mode==driver.DRIVE,"no exit at speed")
	scene.pause_game()
	var pos=car.position
	for i in 10:await physics_frame
	check(driver.held.is_empty() and car.position==pos,"pause releases pedals")
	scene.resume()
	touch("brake",2,true)
	for i in 64:await physics_frame
	check(car.dynamics.gear==-1 and car.velocity.dot(car.basis.z)>.1 and car.reverse.emission_energy_multiplier>0.,"reverse")
	touch("brake",2,false)
	touch("hand",1,true)
	for i in 65:await physics_frame
	check(car.winter_fx.count>=2 and car.winter_fx.count<=128,"bounded tyre trail")
	check(car.velocity.length()<.1 and car.tails.emission_energy_multiplier>2.,"stop and brake lamps")
	touch("hand",1,false)
	car.position=Vector3(52,0,70)
	car.rotation.y=0.
	for i in 6:await physics_frame
	driver.look(Vector2(-270,0))
	for i in 25:await physics_frame
	check(absf(p.pivot.rotation.y)>.5 and is_zero_approx(car.rotation.y),"camera orbit independent")
	touch("exit",1,true)
	touch("exit",1,false)
	for i in 90:await physics_frame
	check(driver.mode==driver.WALK and p.is_physics_processing() and p.collision_mask==13 and not scene.pad.driving,"exit and restore player")
	check(is_equal_approx(p.skeleton.get_node("Anatomy").lod_bias,1.) and not car.winter_fx.exhaust.emitting,"restore walking detail")
	check(p.position.distance_to(car.position)>1.4 and p.is_on_floor(),"safe exit point")
	var fixed=p.position
	scene.pad.axis=Vector2.UP
	for i in 22:await physics_frame
	check(p.position.distance_to(fixed)>.65,"walk after exit")
	scene.pad.axis=Vector2.ZERO
	car.position=Vector3(52,0,-141)
	car.velocity=Vector3.FORWARD*14.
	for i in 45:car.drive(1./60.,0.,1.,0.,false)
	check(car.impacts>0 and car.dynamics.damage>.15 and car.position.z> -146.,"boundary impact and deformation")
	car.position=Vector3(4.22,0.,6.04)
	car.suspension(1./60.)
	print("CURB ",car.heights)
	check(car.heights[3]>.08 and absf(car.heights[1])<.025 and absf(car.heights[2])<.025,"one rear wheel on raised curb")
	var lane=scene.city.traffic.cars[0]
	lane.s=32.
	lane.entry=true
	lane.speed=5.
	lane.lead.s=85.
	car.position=Vector3(1.34,0,-41)
	scene.city.traffic.locate(lane)
	for i in 95:scene.city.traffic.drive(1./60.)
	check(lane.blocked and lane.speed<.05 and car.position.distance_to(lane.body.position)>5.,"driver yields to parked sedan")
	var w=scene.city.walkers[0]
	car.position=w.visual.position+Vector3.BACK*4.
	car.occupied=true
	# The isolated rolling scenario starts after park(), which shuts the motor off.
	car.power.start(driver.fuel,false)
	for tick in 90:car.power.update(1./60.,-8.,car.dynamics,driver.fuel,0.,0.,false)
	check(car.power.running,"rolling scenario has a running engine")
	car.velocity=Vector3.FORWARD*6.
	p.position=car.position
	scene.city.walk(w,1./60.)
	check(scene.city.evasions>0,"resident dodges approaching sedan")
	driver.mode=driver.DRIVE
	# Isolate a single pedestrian on an empty road with clear space to reverse.
	w.visual.position=Vector3(52,0,70)
	car.position=w.visual.position+Vector3.BACK*2.96
	car.velocity=Vector3.FORWARD*2.
	driver.held[8]="gas"
	# 006.1 intentionally removes automatic braking. Allow time to reach the bumper.
	for i in 13:driver._physics_process(1./60.)
	check(w.hits==1 and w.recovery>0. and car.velocity.length()>2.,"contact under throttle without forced stop")
	for i in 12:driver._physics_process(1./60.)
	check(w.hits==1,"one reaction per contact")
	var saved=w.visual.position
	scene.city.walk(w,.05)
	check(w.visual.position.distance_to(saved)>.02,"pedestrian displaced by impact")
	car.position=Vector3(52,0,85)
	for i in 240:scene.city.walk(w,1./60.)
	check(w.recovery==0. and w.visual.position.is_finite(),"pedestrian gets up")
	# Reset to standstill to test reversing independently of the forward contact.
	car.velocity=Vector3.ZERO
	driver.held[8]="brake"
	for i in 42:driver._physics_process(1./60.)
	check(car.dynamics.gear==-1 and car.velocity.z>0.,"can back away from a walker")
	w.visual.position=car.position+Vector3.BACK*2.74
	car.velocity=Vector3.BACK*5.
	for i in 3:driver._physics_process(1./60.)
	check(w.hits==2 and w.fall>.95 and w.impulse.z>0.,"rear bumper impact at speed")
	driver.reset()
	car.position=Vector3(3.55,0,-10.)
	car.velocity=Vector3.ZERO
	lane.s=1.
	lane.entry=true
	lane.speed=6.7
	scene.city.traffic.locate(lane)
	for i in 110:scene.city.traffic.drive(1./60.)
	check(lane.body.position.distance_to(car.position)>5. and lane.speed<.1,"traffic anticipates tree bypass")
	scene.city.hush()
	car.park()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.free()
	print("DRIVING FAILURES ",failures)
	quit(failures)
