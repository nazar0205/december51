extends SceneTree
var scene=preload("res://main.tscn").instantiate()
var failures=0
func _initialize():call_deferred("run")
func check(ok,label):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)
func ticks(n):
	for i in n:await physics_frame
func tap(key,pressed):
	var e=InputEventScreenTouch.new()
	e.index=5
	e.pressed=pressed
	e.position=scene.fight.buttons[key].get_global_rect().get_center()
	root.push_input(e,true)

func run():
	root.add_child(scene)
	scene.resume()
	var c=scene.fight
	var p=scene.player
	var city=scene.city
	await ticks(6)
	var bare=p.skeleton.get_node("Anatomy").mesh
	tap("mode",true)
	tap("mode",false)
	await ticks(7)
	check(c.active and p.stance,"touch opens combat")
	check(bare!=p.skeleton.get_node("Anatomy").mesh,"combat hand mesh")
	c.action("duel")
	check(c.foes.size()==2,"two nearby opponents")
	c.panic(p.position,23.)
	await ticks(2)
	check(city.panics>0 and city.traffic.cars.any(func(x):return x.alarm>0. and x.stop_light),"bystanders and drivers react")
	await ticks(190)
	check(c.attacks>0 and c.hp<100,"hostiles attack")
	c.reset()
	p.position=Vector3(0,.01,8)
	p.pivot.rotation=Vector3(-.14,0,0)
	p.model.rotation.y=0.
	c.action("mode")
	tap("block",true)
	await ticks(10)
	var hp=c.hp
	c.hurt(Vector3.BACK,false)
	check(c.block and c.hp==hp,"front guard")
	tap("block",false)
	c.action("dodge")
	await ticks(10)
	hp=c.hp
	c.hurt(Vector3.BACK,true)
	check(not c.block and c.hp==hp and absf(p.position.x)>.12,"physical dodge and timing")
	await ticks(20)
	p.position=Vector3(0,.01,8)
	var w=city.walkers[4]
	w.visual.position=Vector3(0,0,6.81)
	c.enlist(w,0)
	await ticks(3)
	c.action("hit")
	await ticks(12)
	c.action("hit")
	check(c.hits==1 and c.queued,"jab connects and queues cross")
	await ticks(27)
	c.action("hit")
	await ticks(34)
	check(c.combo==3 and w.recovery>0. and c.foes.is_empty(),"three hit combo with knockdown")
	check(city.busy_rigs>0,"impact solver active")
	c.reset()
	p.position=Vector3(0,.01,8)
	p.velocity=Vector3.ZERO
	p.pivot.rotation=Vector3(0,0,0)
	c.action("mode")
	c.action("swap")
	var rival=city.walkers[1]
	rival.visual.position=Vector3(0,0,2)
	c.enlist(rival,0)
	c.foes[0].stun=2.
	c.action("aim")
	c.focus(rival)
	await ticks(15)
	var before=c.hits
	c.action("hit")
	await ticks(10)
	check(c.hits==before+1 and c.ammo[1]==7 and c.recoil>0.,"camera aim and pistol impulse")
	c.action("load")
	await ticks(20)
	c.action("hit")
	check(c.ammo[1]==7 and c.loading>0.,"reload locks firing")
	await ticks(63)
	check(c.ammo[1]==8,"magazine refilled")
	c.action("swap")
	c.action("hit")
	await ticks(10)
	check(c.weapon==2 and c.ammo[2]==5 and c.guns[1].visible,"revolver drawn and fired")
	c.reset()
	p.position=Vector3(1.86,.02,10.97)
	c.action("mode")
	await ticks(3)
	c.action("cover")
	await ticks(21)
	var shelter=c.find_cover(Vector3(5.6,0,10.97))
	check(shelter!=Vector3.INF,"AI finds protected side of parked sedan")
	check(c.duck and c.crouch>.93 and not c.high,"sedan cover lowers hips")
	c.action("aim")
	await ticks(17)
	check(c.crouch<.1,"rise to aim")
	c.reset()
	p.position=Vector3(0,.02,8)
	p.pivot.rotation=Vector3.ZERO
	scene.street.solid_box(Vector3(0,1.3,6.8),Vector3(3.,2.6,.24))
	await ticks(5)
	c.action("mode")
	c.action("cover")
	check(c.high and c.duck,"high wall detected")
	rival.visual.position=Vector3(0,0,3.)
	c.enlist(rival,0)
	c.foes[0].stun=1.
	c.focus(rival)
	before=c.hits
	c.action("hit")
	await ticks(20)
	check(c.hits==before,"solid wall stops a shot")
	hp=c.hp
	c.hurt(Vector3.BACK,true)
	c.hp=1
	hp=c.hp
	c.hurt(Vector3.BACK,true)
	await ticks(51)
	check(c.down>0. and p.immobilized,"player knockdown")
	await ticks(145)
	check(not c.active and c.hp==100 and not p.stance and c.foes.is_empty(),"recover and restore walking")
	check(bare==p.skeleton.get_node("Anatomy").mesh,"restore hands")
	scene.life.place(1)
	await ticks(5)
	check(not c.panel.visible,"interior controls isolated")
	scene.life.place(0)
	city.hush()
	scene.driving.car.park()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.free()
	print("COMBAT FAILURES ",failures)
	quit(failures)
