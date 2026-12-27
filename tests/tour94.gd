extends SceneTree
# Identical camera positions for both builds. A loop through all 36 blocks
# and a set of closer views from roads, alleys and the original high street.
const VIEWS=[
 ["Works",Vector3(-104,5.4,-100),Vector3(-81,9,-131)],
 ["Market",Vector3(62,2.4,-53),Vector3(76,4,-66)],
 ["Hills",Vector3(107,2.45,46),Vector3(128,4.2,36)],
 ["OldTown",Vector3(-60,2.6,54),Vector3(-75,5.6,69)],
 ["Main",Vector3(.32,2.1,10.3),Vector3(7.7,3.4,28)],
 ["Court",Vector3(-92,2.2,-79),Vector3(-75,2.6,-79)],
 ["Terminal",Vector3(-12,2.1,-104),Vector3(-24,2.8,-117)],
 ["Orpheum",Vector3(12,3.35,-48),Vector3(27,7.15,-67)],
 ["Chapel",Vector3(95,4.7,110),Vector3(85,8.6,92)],
 ["Flats",Vector3(42,3.1,106),Vector3(31,6.1,91)],
 ["Garage",Vector3(114,2.8,107),Vector3(129,3.5,92)],
 ["Depot",Vector3(-112,3.6,1),Vector3(-131,5,14)]
]
func _initialize():call_deferred("run")
func shot(cam,a,b,path):
	cam.position=a
	cam.look_at(b)
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	if img.save_png("res://out/"+path+".png")!=OK:quit(1)
	print("SHOT ",path," calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," tris=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
func run():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	var args=OS.get_cmdline_user_args()
	scene.cfg.set_value("video","Качество",3)
	scene.cfg.set_value("video","Масштаб",2)
	scene.cfg.set_value("video","Тени",1)
	scene.cfg.set_value("video","Снег",2)
	scene.cfg.set_value("video","Метрики",0)
	scene.apply()
	scene.resume()
	scene.pad.hide()
	scene.winter.calendar.configure(3,3)
	scene.winter.sync_world(scene,1.)
	scene.winter.calendar.lock_hour=16.8
	var cam=Camera3D.new()
	scene.add_child(cam)
	cam.fov=57.
	cam.current=true
	for i in 4:await process_frame
	for v in VIEWS:
		scene.player.position=v[1]+(v[1]-v[2]).normalized()*2.
		scene.player.position.y=.02
		await shot(cam,v[1],v[2],"View"+v[0])
	if "--full" in args:
		for z in [-129,-79,-27,27,79,129]:
			for x in [-129,-79,-27,27,79,129]:
				var p=Vector3(x,0,z)
				await shot(cam,p+Vector3(5,51,17),p,"Block%d_%d"%[x,z])
	if "--movie" in args:
		var player=scene.player
		scene.pad.axis=Vector2.UP
		for i in 240:
			var segment=i/48
			var t=(i%48)/48.
			var location=[Vector3(1.,0,41),Vector3(-98.,0,-106.),Vector3(12.,0,-52.),Vector3(-61.,0,52.),Vector3(108.,0,52.)][segment]
			var dir=[Vector3.FORWARD,Vector3.RIGHT,Vector3.RIGHT,Vector3.LEFT,Vector3.RIGHT][segment]
			if i%48==0:
				player.position=location+Vector3.UP*.02
				player.velocity=Vector3.ZERO
				player.pivot.rotation=Vector3(-.12,atan2(-dir.x,-dir.z),0)
				player.model.rotation.y=player.pivot.rotation.y
				scene.winter.calendar.lock_hour=-1.
				scene.winter.calendar.configure([3,2,4,3,2][segment],3)
				scene.winter.sync_world(scene,.5)
			var side=dir.cross(Vector3.UP)*[1.,-1.,-1.,-1.,-1.][segment]
			var a=player.position-dir*3.4-side*(1.16+.38*t)+Vector3.UP*(2.18+t*.43)
			var b=player.position+dir*2.9+side*(1.48+1.6*t)+Vector3.UP*2.43
			await shot(cam,a,b,"frame%03d"%i)
	# Release scene resources outside frame_post_draw. Vulkan may still hold
	# the rendering thread while the last viewport readback emits its signal.
	await process_frame
	scene.pause_game()
	await process_frame
	scene.city.hush()
	scene.driving.car.park()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.queue_free()
	for tick in 5:await process_frame
	print("TOUR COMPLETE")
	quit()
