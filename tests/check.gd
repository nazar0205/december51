extends SceneTree
var errors=0
var scene=preload("res://main.tscn").instantiate()
func _initialize():
	call_deferred("run")

func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1

func finger(i,pos,down):
	var e=InputEventScreenTouch.new()
	e.index=i
	e.position=pos
	e.pressed=down
	root.push_input(e,true)

func drag(i,pos,d):
	var e=InputEventScreenDrag.new()
	e.index=i
	e.position=pos
	e.relative=d
	root.push_input(e,true)

func run():
	root.add_child(scene)
	await process_frame
	check(paused and scene.overlay.visible,"menu")
	scene.path="user://unit.cfg"
	scene.cycle("Снег")
	var conf=ConfigFile.new()
	check(conf.load(scene.path)==OK and conf.get_value("video","Снег")==scene.setting("Снег"),"config")
	scene.resume()
	var p=scene.player
	for i in 10: await physics_frame
	finger(0,Vector2(150,520),true)
	drag(0,Vector2(150,420),Vector2(0,-100))
	finger(1,Vector2(800,350),true)
	drag(1,Vector2(850,350),Vector2(50,0))
	await physics_frame
	await physics_frame
	check(scene.pad.axis.y<-.9 and p.pivot.rotation.y<-.1,"two fingers")
	p.pivot.rotation.y=0
	p.pending=Vector2.ZERO
	var sk=p.skeleton
	check(sk.get_bone_count()==17 and sk.get_child_count()==6,"modular rig")
	check(p.motion.tree.active and p.motion.library.get_animation_list().size()==9,"AnimationTree")
	var tris=0
	var mats={}
	for item in sk.get_children():
		for i in item.mesh.get_surface_count():
			tris+=item.mesh.surface_get_array_index_len(i)/3
			mats[item.mesh.surface_get_material(i)]=true
	print("triangles ",tris," unique materials ",mats.size())
	p.equip("Fedora",false)
	check(not sk.get_node("Fedora").visible,"hat slot")
	p.equip("Fedora",true)
	var thigh=sk.find_bone("ThighL")
	var z=p.position.z
	var pose=sk.get_bone_pose_rotation(thigh)
	for i in 12: await physics_frame
	check(pose.angle_to(sk.get_bone_pose_rotation(thigh))>.1,"walk moves leg")
	for i in 48: await physics_frame
	check(abs(z-p.position.z-3)<.15,"walk")
	scene.pad.running=true
	z=p.position.z
	for i in 60: await physics_frame
	check(abs(z-p.position.z-6)<.15,"run")
	for i in 200: await physics_frame
	check(p.position.z>-12.6 and p.position.z<-12.3,"tree collision")
	finger(0,Vector2(150,420),false)
	finger(1,Vector2(850,350),false)
	check(scene.pad.axis==Vector2.ZERO and scene.pad.right==-1,"release")
	p.position=Vector3(0,0,-15)
	for i in 10: await physics_frame
	print("arm ",p.arm.get_hit_length())
	check(p.arm.get_hit_length()<3,"camera obstruction")
	scene.sound.step(Vector3(6,0,10),0)
	check(scene.sound.marks[(scene.sound.index+43)%44].visible,"snow print")
	scene.cycle("Качество")
	check(scene.winter.sun.shadow_enabled,"High preset")
	p.position=Vector3(0,0,6)
	for i in 600: await physics_frame
	check(p.is_on_floor() and p.position.is_finite() and p.arm.get_hit_length()>4,"floor and camera recovery")
	p.position=Vector3(0,.01,6)
	scene.pad.running=false
	scene.pad.axis=Vector2(.42,0)
	for i in 35: await physics_frame
	check(abs(p.velocity.x-1.26)<.04 and p.motion.blend.y>1.2 and -p.model.basis.z.x>.995,"90 degrees analog")
	scene.pad.axis=Vector2(0,1)
	for i in 50: await physics_frame
	check(p.velocity.z>2.9 and p.motion.blend.y>2.8 and -p.model.basis.z.z>.995,"down faces travel")
	scene.pad.axis=Vector2.ZERO
	await physics_frame
	check(p.velocity.z>0 and p.velocity.z<3,"deceleration")
	for i in 12: await physics_frame
	check(abs(p.velocity.z)<.01,"stop")
	var fixed=p.model.rotation.y
	p.look(Vector2(-PI/.004,0))
	for i in 60: await physics_frame
	check(absf(angle_difference(p.pivot.rotation.y,PI))<.001 and p.model.rotation.y==fixed,"independent half orbit")
	p.look(Vector2(-PI/.004,0))
	for i in 90: await physics_frame
	check(p.model.rotation.y==fixed and absf(angle_difference(p.pivot.rotation.y,0))<.001,"360 orbit")
	var camera=p.arm.get_child(0)
	var toward_camera=(camera.global_position-p.global_position).slide(Vector3.UP).normalized()
	check(toward_camera.dot(-p.model.basis.z)>.98,"face visible")
	for i in 120: await physics_frame
	check(p.model.rotation.y==fixed and absf(angle_difference(p.pivot.rotation.y,0))<.001,"no recenter")
	scene.pad.axis=Vector2.UP
	var aligned=true
	for i in 48:
		var prev=p.model.rotation.y
		await physics_frame
		aligned=aligned and p.velocity.dot(-p.model.basis.z)>=-.001 and absf(angle_difference(prev,p.model.rotation.y))<.19
	check(aligned and -p.model.basis.z.z<-.999,"180 turn forward only")
	p.look(Vector2(-.87/.004,0))
	for i in 8:
		p.position=Vector3(0,.01,0)
		scene.pad.axis=Vector2.UP.rotated(i*PI/4)
		for j in 52: await physics_frame
		var goal=Vector3(scene.pad.axis.x,0,scene.pad.axis.y).rotated(Vector3.UP,.87)
		check(goal.dot(-p.model.basis.z)>.999 and p.velocity.dot(goal)>2.98 and p.motion.blend.y>2.95,"camera direction "+str(i))
	scene.pad.axis=Vector2.ZERO
	check(p.motion.library.has_animation("Back") and p.motion.library.has_animation("Left") and p.motion.library.has_animation("Right"),"reserved clips")
	var start=Time.get_ticks_usec()
	for i in 1200: p.motion.tick(1.0/60,Vector2(0,3),0,.05)
	print("1200 animation ticks CPU us ",Time.get_ticks_usec()-start)
	check(sk.get_bone_global_pose(thigh).is_finite(),"pose stability")
	scene.pause_game()
	check(paused and not p.can_process(),"pause")
	print("FAILURES ",errors)
	paused=false
	# Stop spatial loops before draining the audio server at shutdown.
	scene.city.hush()
	scene.driving.car.park()
	p.set_physics_process(false)
	scene.city.set_physics_process(false)
	scene.set_physics_process(false)
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D: child.stop()
	OS.delay_msec(350)
	for i in 30: await process_frame
	scene.free()
	for i in 12: await process_frame
	quit(errors)
