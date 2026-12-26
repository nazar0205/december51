extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func check(ok,label):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)
func run():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	var winter=scene.winter
	var c=winter.calendar
	var car=scene.driving.car
	var env=winter.get_child(0).environment
	var initial=c.hour
	for i in 12:await physics_frame
	check(c.hour==initial,"clock respects menu pause")
	c.configure(2,0)
	winter.sync_world(scene,30.)
	var clear_fog=env.fog_density
	var clear_sun=winter.sun.light_energy
	check(c.daylight==1. and not car.lights and not scene.street.lights[0].visible,"noon switches off lamps")
	check(not winter.snow.emitting,"clear sky stops flakes")
	c.configure(4,5)
	winter.sync_world(scene,.2)
	check(c.weather.x>0. and c.weather.x<.4,"gradual front arrival")
	winter.sync_world(scene,20.)
	check(c.daylight==0. and car.lights and scene.street.lights[0].visible and winter.sun.light_energy<clear_sun,"night window and headlight switch")
	check(c.storm>.95 and env.fog_density>clear_fog*3. and winter.snow.gravity.x>.5,"blizzard wind and visibility")
	check(scene.city.storm==c.storm and scene.city.traffic.storm==c.storm,"weather shared by drivers and walkers")
	var d=car.dynamics
	d.advance(1./60.,Vector3.FORWARD,Basis.IDENTITY,Vector3.ZERO,0.,0.,0.,false)
	check(d.mu<d.grip(Vector3.ZERO)*.8,"reduced grip in blizzard")
	c.configure(0,6)
	winter.sync_world(scene,18.)
	check(c.twilight>.9 and env.fog_density>.055 and c.storm<.1,"dawn fog without gale")
	c.configure(1,1)
	c.hour=23.99
	c.advance(1.2)
	check(absf(c.hour-.01)<.00001,"midnight wrap")
	c.lock_hour=13.
	for i in 300:c.advance(1.)
	check(c.hour==13. and c.cursor>0,"scripted time lock independent of fronts")
	c.lock_hour=-1.
	var states={}
	for i in 1440:
		c.advance(1.)
		states[c.FRONT[c.cursor]]=true
	check(states.size()==6 and absf(c.hour-13.)<.001,"all weather states in one game day")
	scene.cfg.set_value("video","Снег",0)
	scene.apply()
	winter.sync_world(scene,3.)
	check(not winter.snow.emitting,"user snow override")
	scene.sound.chat_age=8.
	scene.sound.speak(scene.player.position)
	scene.sound.city_tick(.2,false)
	check(scene.sound.subtitle.visible and scene.sound.chat.stream!=null,"nearby spatial conversation with captions")
	scene.sound.city_tick(5.,false)
	check(not scene.sound.subtitle.visible,"captions clear")
	scene.city.hush()
	car.park()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.free()
	print("WEATHER FAILURES ",failures)
	quit(failures)
