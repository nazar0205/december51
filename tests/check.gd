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
	var z=p.position.z
	for i in 60: await physics_frame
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
	scene.pause_game()
	check(paused and not p.can_process(),"pause")
	print("FAILURES ",errors)
	paused=false
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D: child.stop()
	for i in 30: await process_frame
	scene.free()
	for i in 12: await process_frame
	quit(errors)
