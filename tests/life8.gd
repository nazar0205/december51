extends SceneTree
var failures=0
var scene
var life
var p
func _initialize():call_deferred("run")
func check(ok,label):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)
func walk_to(x,z):
	p.position=Vector3(x,.027,z)+(life.ORIGIN if life.inside else Vector3.ZERO)
	p.velocity=Vector3.ZERO
	for i in 6:await physics_frame
func push(i=0):
	var e=InputEventScreenTouch.new()
	e.position=life.buttons[i].get_global_rect().get_center()
	e.index=5
	e.pressed=true
	scene._input(e)
	e.pressed=false
	scene._input(e)
	for j in 45:await physics_frame
func run():
	scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	p=scene.player
	life=scene.life
	life.path="user://life8-test.cfg"
	life.enabled=true
	scene.resume()
	life.use("bread")
	check(life.wallet==500,"no remote shopping")
	await walk_to(7.21,32)
	check(life.buttons[0].visible and life.buttons[0].text=="В пекарню","store prompt")
	await push()
	check(life.inside==2 and p.is_on_floor() and not scene.street.visible,"bakery floor and exterior culling")
	check(life.room!=null and life.room.merchant!=null,"shopkeeper")
	await walk_to(0,.71)
	check(life.buttons[1].visible,"two products")
	await push()
	await push(1)
	check(life.wallet==475 and life.bag==[1,1],"cash and inventory")
	life.wallet=0
	life.use("bread")
	check(life.bag==[1,1] and life.wallet==0,"insufficient funds")
	check(life.restore() and life.wallet==475 and life.inside==2,"reload checkpoint")
	await walk_to(0,2.95)
	await push()
	check(life.inside==0 and scene.street.visible and scene.city.is_physics_processing(),"return to street")
	await walk_to(7.16,14)
	await push()
	check(life.inside==1 and p.is_on_floor() and p.arm.get_child(0).environment==life.env,"flat and camera")
	await walk_to(-3.2,2.12)
	await push()
	check(not p.skeleton.get_node("Fedora").visible,"wardrobe")
	await walk_to(0,-2.14)
	await push()
	check(life.radio,"radio")
	await walk_to(1.7,.32)
	await push()
	check(life.bag==[0,1],"consume one item")
	await walk_to(-3.2,.23)
	var before=scene.winter.calendar.hour
	await push()
	check(absf(fposmod(scene.winter.calendar.hour-before,24.)-8.)<.08,"eight hours sleep")
	await walk_to(0,0)
	await push()
	check(life.restore() and life.bag==[0,1] and not life.hat and life.radio,"persistent state")
	var bad=FileAccess.open(life.path,FileAccess.WRITE)
	bad.store_string("[life]\nversion=1\ncash=-12\n")
	bad.close()
	check(not life.restore() and life.wallet==475,"invalid save rejected")
	DirAccess.remove_absolute(life.path)
	await walk_to(0,2.91)
	await push()
	check(life.inside==0 and p.position.y<1. and p.arm.get_child(0).environment==null,"restore mobile camera")
	DirAccess.remove_absolute(life.path)
	scene.city.hush()
	scene.driving.car.park()
	life.music.stop()
	life.latch.stop()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.free()
	print("LIFE FAILURES ",failures)
	quit(int(failures>0))
