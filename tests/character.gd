extends SceneTree
var failures=0
var contacts=[]
func verify(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok:failures+=1

func _initialize():call_deferred("run")

func finger(scene,down,cancel=false):
	var e=InputEventScreenTouch.new()
	e.position=scene.run.get_global_rect().get_center()
	e.index=2
	e.pressed=down
	e.canceled=cancel
	root.push_input(e,true)

func run():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.resume()
	var p=scene.player
	p.position=Vector3(0,.01,20)
	var sk=p.skeleton
	var fabrics=0
	for part in sk.get_children():
		for i in part.mesh.get_surface_count():
			if part.get_surface_override_material(i) is ShaderMaterial:fabrics+=1
	verify(fabrics>=4,"woven clothes and leather assigned")
	var cold=0.
	for i in 420:
		await physics_frame
		cold=maxf(cold,p.feet.cold)
	verify(cold>.9 and p.is_on_floor(),"cold idle on ground")
	var ledge=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(.1,.08,.42)
	ledge.add_child(shape)
	ledge.position=p.position+Vector3(-.12,.04,0)
	root.add_child(ledge)
	# Isolate the ankle probe from the character capsule.
	p.add_collision_exception_with(ledge)
	for i in 10:await physics_frame
	var diff=sk.get_bone_global_pose(sk.find_bone("FootL")).origin.y-sk.get_bone_global_pose(sk.find_bone("FootR")).origin.y
	verify(absf(diff-.08)<.012,"one boot on 8 cm step")
	ledge.free()
	p.footfall.connect(func(pos,_yaw):
		var side=p.feet.contact_side
		var sole=sk.global_transform*sk.get_bone_global_pose(p.feet.legs[side][2])*Vector3(0,-.089,.068)
		contacts.append([side,sole.distance_to(pos)]))
	finger(scene,true)
	finger(scene,false)
	var press=InputEventScreenTouch.new()
	press.index=0
	press.pressed=true
	press.position=Vector2(150,520)
	root.push_input(press,true)
	var drag=InputEventScreenDrag.new()
	drag.index=0
	drag.position=Vector2(150,420)
	drag.relative=Vector2(0,-100)
	root.push_input(drag,true)
	verify(scene.pad.axis.y<-.9,"stick held during run input")
	for i in 45:await physics_frame
	verify(absf(p.velocity.length()-6.)<.1,"tap for run")
	finger(scene,true)
	for i in 65:await physics_frame
	verify(p.dash and absf(p.velocity.length()-7.4)<.1,"hold for sprint")
	verify(p.arm.get_child(0).fov>48.,"sprint camera")
	finger(scene,false)
	verify(not p.dash and scene.pad.running,"release restores run")
	var valid=contacts.size()>=6
	var worst=0.
	for i in contacts.size():
		if i>0 and contacts[i][0]==contacts[i-1][0]:valid=false
		worst=maxf(worst,contacts[i][1])
	print("CONTACTS ",contacts.size()," max offset ",worst)
	verify(valid and worst<.04,"alternating footfalls match soles")
	finger(scene,true)
	for i in 23:await physics_frame
	finger(scene,false,true)
	verify(not p.dash and scene.pad.running,"cancel sprint without changing toggle")
	finger(scene,true)
	for i in 23:await physics_frame
	scene.pause_game()
	verify(not scene.holding and not p.dash,"pause stops sprint")
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.free()
	print("CHARACTER FAILURES ",failures)
	quit(failures)
