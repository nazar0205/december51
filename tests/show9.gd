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
	if scene.get("fight"):
		var c=scene.fight
		var city=scene.city
		c.effect.connect(sound)
		if video:
			for i in 4:c.noises[i].save_to_wav("res://out/sfx%d.wav"%i)
		var cut=Camera3D.new()
		scene.add_child(cut)
		cut.fov=39.
		var rival=city.walkers[4]
		var second=city.walkers[1]
		var shots=[8,21,30,38,46,54,68,87,98,106,135,150,170,195,210]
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
				rival.visual.position=Vector3(6.6,0,14.61)
				rival.visual.rotation.y=PI
				c.action("mode")
				c.enlist(rival,0)
				cut.current=true
			if i<73:
				cut.position=Vector3(3.98+.24*cos(i*.04),1.54,16.45-i*.029)
				cut.look_at(Vector3(6.6,1.08,15.25))
			if i==3:c.action("block")
			if i==26:c.block=false
			if i in [28,33,40]:c.action("hit")
			if i==73:
				c.reset()
				c.cam.current=true
				scene.pad.show()
				p.position=Vector3(1.95,.01,10.97)
				p.pivot.rotation=Vector3(-.08,-PI*.5,0)
				p.model.rotation.y=-PI*.5
				second.visual.position=Vector3(7.31,0,10.97)
				second.visual.rotation.y=PI*.5
				c.action("mode")
				c.enlist(second,1)
				c.action("swap")
			if i==77:c.action("cover")
			if i==93:
				c.action("aim")
				c.focus(second)
			if i in [106,120]:c.action("hit")
			if i==128:c.action("load")
			if i==154:c.action("swap")
			if i==160:
				c.action("aim")
				c.focus(second)
			if i==169:c.focus(second)
			if i==170:c.action("hit")
			if i==184:c.action("load")
			if i==182:
				scene.pad.hide()
				cut.current=true
				cut.position=Vector3(2.28,1.52,9.62)
				cut.look_at(p.position+Vector3(.24,.96,0))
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
