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
	if not "--base92" in args:
		var c=scene.fight
		var city=scene.city
		c.effect.connect(sound)
		if video:
			for i in 6:c.noises[i].save_to_wav("res://out/sfx%d.wav"%i)
		var cut=Camera3D.new()
		scene.add_child(cut)
		cut.fov=39.
		var car=scene.driving.car
		var shots=[8,28,44,47,51,66,79,97,102,107,124,145,158,174,191,201,218]
		for i in 224:
			frame=i
			if i==0:
				p.position=Vector3(5.64,.01,10.72)
				p.pivot.rotation=Vector3(-.14,PI/2.,0)
				p.model.rotation.y=PI/2.
				cut.current=true
			if i<34:
				cut.position=car.position+Vector3(2.58+.029*i,1.53,-3.66+.049*i)
				cut.look_at(car.position+Vector3(0,.852,-.52))
			if (i>=34 and i<44) or (i>=89 and i<98):
				scene.pad.show()
				c.cam.current=true
				var point=Vector3(.715,1.26,.81) if i<44 else Vector3(.98,.31,-1.41)
				var v=car.body.to_global(point)-p.pivot.global_position
				var d=v.slide(Vector3.UP).length()
				var offset=c.cam.h_offset
				p.pending=Vector2.ZERO
				p.pivot.rotation=Vector3(atan2(v.y,sqrt(d*d-offset*offset)),atan2(-v.x,-v.z)+asin(offset/d),0.)
			if i in [45,99]:c.action("gun")
			if i==57 or i==113:
				cut.current=true
				scene.pad.hide()
			if i>=57 and i<89:
				cut.position=car.position+Vector3(1.95-.009*(i-57),1.317,1.31-.015*(i-57))
				cut.look_at(car.position+Vector3(.51,1.24,.607))
			if i>=113 and i<140:
				cut.position=car.position+Vector3(2.61,.589+.014*(i-113),-2.37+.037*(i-113))
				cut.look_at(car.position+Vector3(.865,.497,-1.52))
			if i>=140 and i<163:
				cut.fov=65.
				cut.position=car.position+Vector3(.398-.019*(i-140),1.375,.119)
				cut.look_at(car.position+Vector3(-.235,1.019,-.692))
			if i==163:
				c.reset()
				p.position=Vector3(6.52,.012,-11.22)
				# Keep the short tracking shot clear of passers-by.
				for w in city.walkers:
					if w.line==0 and absf(w.s+13.)<8.:
						w.s=17.+.41*w.index
						w.visual.position=city.point(w)
				p.pivot.rotation=Vector3(-.115,0,0)
				p.model.rotation.y=0.
				p.velocity=Vector3.ZERO
				scene.pad.axis=Vector2(0,-.8)
				cut.fov=36.
			if i==192:scene.pad.axis=Vector2(0,.83)
			if i>=163:
				cut.position=Vector3(3.42+.21*sin(.065*i),1.16,p.position.z+.029*(i-186))
				cut.look_at(p.position+Vector3.UP*.994)
			var save=i in shots
			if video or save:
				await RenderingServer.frame_post_draw
				if video:capture("frame%03d"%i)
				if save:
					capture("Street%03d"%i)
					print("SHOT ",i," panes ",car.glazing.holes," tyres ",car.glazing.flats," draw ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			else:await process_frame
		print("TAKE ",car.glazing.holes," ",car.glazing.flats," ",c.shots)
		c.reset()
	scene.city.hush()
	scene.driving.car.park()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.free()
	quit()
