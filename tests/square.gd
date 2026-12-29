extends SceneTree
var errors=0

func _initialize():
	call_deferred("run")

func verify(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok:errors+=1

func run():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.cfg.set_value("video","Интерфейс",1)
	scene.cfg.set_value("video","Метрики",0)
	scene.apply()
	scene.resume()
	for i in 45:await physics_frame
	verify(scene.fps.is_visible_in_tree() and scene.fps.text.get_slice(" ",0).is_valid_int() and not scene.hud.visible,"FPS alone")
	scene.cfg.set_value("video","Метрики",1)
	scene.apply()
	verify(scene.fps.visible and scene.hud.visible,"FPS plus diagnostics")
	scene.cfg.set_value("video","Интерфейс",0)
	scene.apply()
	verify(not scene.fps.visible and not scene.hud.visible,"clean screen")
	scene.cfg.set_value("video","Масштаб",3)
	scene.apply()
	for i in 420:scene._process(.04)
	verify(is_equal_approx(root.scaling_3d_scale,1.),"slow frames preserve native resolution")
	for i in 3200:scene._process(1./60)
	verify(is_equal_approx(root.scaling_3d_scale,1.),"native scale after recovery")
	for x in [0,6]:
		scene.sound.step(Vector3(x,0,10),0)
		var clip="slush" if x else "heel"
		verify(scene.sound.foot.volume_db<=-6 and scene.sound.foot.stream.resource_path.ends_with(clip+".wav"),clip+" gain and surface")
	var space=scene.player.get_world_3d().direct_space_state
	for x in [-30.,25.78,34.19]:
		var start=Vector3(x,1,7 if x>0 else -7)
		var dest=Vector3(x,1,25 if x>0 else -17.9)
		var clear=true
		for delta in [-.34,0,.34]:
			var shift=Vector3.RIGHT*delta
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(start+shift,dest+shift,1)).is_empty():clear=false
		verify(clear,"passage "+str(x))
	verify(not space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-30,1,-17.9),Vector3(-30,1,-21),1)).is_empty(),"tower collision")
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	for i in 30:await process_frame
	scene.free()
	for i in 12:await process_frame
	print("SQUARE FAILURES ",errors)
	quit(errors)
