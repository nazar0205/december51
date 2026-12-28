extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func check(ok,title):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",title)
func run():
	var s=preload("res://main.tscn").instantiate()
	root.add_child(s)
	s.resume()
	s.events.next_event=99999.
	for i in 5:await physics_frame
	var d=s.driving
	var car=d.car
	var start=car.power
	start.metres=745.
	var fuel=d.fuel
	var shapes=[]
	for i in 6:
		var shell=s.quarters.trims[i]
		var size=shell.get_aabb().size
		check(size.is_finite() and size.z>2.9 and not shapes.has(size),"coachwork %d"%i)
		shapes.append(size)
		if i==0:continue
		var slot=s.street.parking[i-1]
		d.take(slot)
		check(car.model_type==i and d.trim.mesh==shell and car.dynamics.mass_kg==start.MASS[i],"swap model %d"%i)
		d.take(slot)
		check(car.power==start and start.metres==745. and d.fuel==fuel and slot.custom_trim.mesh==shell,"retain per-car state")
	s.player.position=s.street.pumps[0]+Vector3.RIGHT
	car.position=s.street.pumps[0]-Vector3.RIGHT*3.4
	d.fuel=39.
	var balance=s.life.wallet
	s.life.use("fill")
	check(d.fuel==40. and s.life.wallet==balance-5,"partial refuel")
	s.life.use("fill")
	check(s.life.wallet==balance-5,"full tank no charge")
	car.power.strike(Vector3(-.6,.5,-2.),.65)
	car.dynamics.damage=.54
	car.fittings.leak=.04
	d.action("patch")
	check(car.power.patched and car.fittings.leak<.04 and car.dynamics.damage>0.,"temporary patch")
	s.life.use("repair98")
	check(not car.power.patched and car.power.radiator==0. and car.fittings.leak==0.,"paid full service")
	car.start()
	d.action("manual")
	d.action("up")
	check(car.dynamics.manual and car.dynamics.gear==2,"manual upshift")
	d.action("wipe")
	car.fittings.tick(.1,0.)
	check(car.fittings.wipe>0.,"dry manual wipe")
	d.action("wipe")
	car.fittings.tick(.1,1.)
	check(car.fittings.wipe==0.,"override automatic wipers in snow")
	s.pause_game()
	s.city.hush()
	car.park()
	s.life.latch.stop()
	s.life.music.stop()
	for a in s.sound.get_children():
		if a is AudioStreamPlayer3D:a.stop()
	OS.delay_msec(500)
	s.queue_free()
	for i in 5:await process_frame
	print("FLEET FAILURES ",failures)
	quit(failures)
