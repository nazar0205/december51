extends SceneTree
# Staged gameplay with scripted taps. Same opening pose as tests/render.gd.
var frame=0
func _initialize():call_deferred("run")
func capture(path):
	if root.get_texture().get_image().save_png("res://out/"+path+".png")!=OK:quit(1)
func sound(id):print("EFFECT ",frame," ",id)
func run():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	var args=OS.get_cmdline_user_args()
	var video="--movie9" in args
	scene.cfg.set_value("video","Качество",3)
	scene.cfg.set_value("video","Масштаб",2)
	scene.cfg.set_value("video","Тени",1)
	scene.cfg.set_value("video","Снег",2)
	scene.cfg.set_value("video","Метрики",0)
	scene.apply()
	scene.resume()
	scene.pad.hide()
	var p=scene.player
	p.pivot.rotation=Vector3(-.2,-2.25,0)
	p.model.rotation.y=-2.25
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	capture("Opening")
	print("OPEN draw ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," triangles ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	if not "--base91" in args:
		var c=scene.fight
		var city=scene.city
		c.effect.connect(sound)
		if video:
			for i in 4:c.noises[i].save_to_wav("res://out/sfx%d.wav"%i)
		var cut=Camera3D.new()
		scene.add_child(cut)
		cut.fov=39.
		var rival=city.walkers[4]
		var second=city.walkers[0]
		var shots=[10,21,30,38,46,54,68,87,98,106,112,123,135,150,170,210]
		for i in 224:
			frame=i
			if i==0:
				p.position=Vector3(6.6,.02,16.)
				p.pivot.rotation=Vector3(-.13,0,0)
				p.model.rotation.y=0.
				for walker in city.walkers:
					if walker!=rival and walker.line==0 and absf(walker.s-15.)<13.:
						walker.s=-25.-.45*walker.index
						walker.visual.position=city.point(walker)
				rival.s=14.85
				rival.sign_dir=1.
				rival.wait=4.
				rival.visual.position=city.point(rival)
				rival.visual.rotation.y=PI
				cut.current=true
			if i<82:
				cut.position=Vector3(3.98+.24*cos(i*.04),1.54,16.45-i*.019)
				cut.look_at(Vector3(6.6,1.08,15.25))
			if i in [7,36,41,48,57]:c.action("fist")
			if i==82:
				c.reset()
				c.cam.current=true
				scene.pad.show()
				p.position=Vector3(6.28,.01,24.)
				p.pivot.rotation=Vector3(-.09,0,0)
				p.model.rotation.y=0.
				p.velocity=Vector3.ZERO
				for walker in city.walkers:
					if walker!=second and walker.hp>0 and walker.line==0:
						walker.s=-27.-.4*walker.index
						walker.visual.position=city.point(walker)
				second.s=18.
				second.sign_dir=-1.
				second.wait=2.
				second.fear=0.
				second.visual.position=city.point(second)
				second.visual.rotation.y=PI
			if i==87:scene.pad.axis=Vector2(0,-.55)
			if i==109:scene.pad.axis=Vector2.ZERO
			if i in [96,108,119]:c.action("gun")
			if i==138:c.action("load")
			if i==166:
				scene.pad.hide()
				cut.current=true
				cut.position=second.visual.position+Vector3(-2.51,1.8,2.4)
				cut.look_at(second.visual.position+Vector3.UP*.5)
			var save=i in shots
			if video or save:
				await RenderingServer.frame_post_draw
				if video:capture("frame%03d"%i)
				if save:
					capture("Fight%03d"%i)
					print("SHOT ",i," hits ",c.hits," attacks ",c.attacks," ammo ",c.ammo," draw ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			else:await process_frame
		print("TAKE ",c.hits," ",c.shots)
		c.reset()
	scene.city.hush()
	scene.driving.car.park()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.free()
	quit()
