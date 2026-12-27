extends SceneTree
# Scripted controller inputs. Only the camera and starting placements are staged.
func _initialize():call_deferred("run")
func run():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	var dry=DisplayServer.get_name()=="headless"
	var video="--movie93" in OS.get_cmdline_user_args()
	scene.cfg.set_value("video","Качество",3)
	scene.cfg.set_value("video","Масштаб",2)
	scene.cfg.set_value("video","Тени",1)
	scene.cfg.set_value("video","Снег",2)
	scene.cfg.set_value("video","Метрики",0)
	scene.apply()
	scene.resume()
	scene.pad.hide()
	var p=scene.player
	var city=scene.city
	var t=city.traffic
	var all=t.cars
	var c=all[8]
	var cut=Camera3D.new()
	scene.add_child(cut)
	cut.current=true
	cut.fov=46.
	p.pivot.rotation=Vector3.ZERO
	p.model.rotation.y=0.
	var w=city.walkers[0]
	w.s=16.
	w.wait=5.
	w.visual.position=city.point(w)
	p.position=w.visual.position+Vector3.BACK*3.5
	scene.pad.axis=Vector2.UP
	scene.pad.running=true
	for i in 304:
		if i==12:scene.pad.axis=Vector2.ZERO
		if i<68:
			cut.position=Vector3(3.43,1.34+.007*i,17.92-.044*i)
			cut.look_at(Vector3(6.38,.85,16.75-.021*i))
		else:
			if i==68:
				# Isolate one driver on the east road with a pedestrian in front.
				t.cars=all.slice(8,9)
				for v in all:
					if v!=c:
						v.body.hide()
						v.body.collision_layer=0
				c.lead=c
				c.lane=2
				c.axis=1
				c.dir=Vector3.RIGHT
				c.lateral=Vector3.BACK
				c.planned=-1
				c.turn=0
				c.entry=false
				c.s=20.
				c.speed=7.
				c.initial=false
				t.locate(c)
				p.position=c.body.position+c.dir*14.
				p.model.rotation.y=PI/2.
				p.pivot.rotation.y=PI/2.
				p.velocity=Vector3.ZERO
			var focus=c.body.position.lerp(p.position,.19)
			cut.position=focus+Vector3(4.5*sin((i-68)*.018),3.7+2.7*sin((i-68)*.012),-7.3)
			cut.look_at(focus+Vector3.UP*.62)
		var still=i in [5,10,15,23,39,61,92,145,176,208,239,270,292]
		if not dry and (video or still):
			await RenderingServer.frame_post_draw
			var image=root.get_texture().get_image()
			if video and image.save_png("res://out/frame%03d.png"%i)!=OK:quit(1)
			if still and image.save_png("res://out/Street%03d.png"%i)!=OK:quit(1)
		else:await process_frame
	print("TAKE shoves=",city.shoves," reversals=",t.reversals," escapes=",t.escapes," stage=",c.stage)
	t.cars=all
	city.hush()
	scene.driving.car.park()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.free()
	quit()
