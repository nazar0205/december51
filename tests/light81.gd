extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func check(ok,label):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)
func run():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	var road=scene.street.surface("66788c")
	check(road.get_shader_parameter("relief").get_width()==512,"packed road texture")
	var preview=scene.street.surface("halo")
	scene.winter.calendar.configure(4,0)
	scene.winter.sync_world(scene,12.)
	check(preview.get_shader_parameter("night")>.95,"night lanterns")
	scene.winter.calendar.configure(2,0)
	scene.winter.sync_world(scene,12.)
	check(preview.get_shader_parameter("night")<.05,"day lanterns")
	for level in 4:
		scene.cfg.set_value("video","Качество",level)
		scene.apply()
		check(road.get_shader_parameter("rich")== (level>=2),"reflection tier "+str(level))
	check(scene.driving.car.paint.get_shader_parameter("avenue").get_width()==512,"car reflection texture")
	scene.life.place(1)
	var setpiece=scene.life.room.get_child(0)
	var mesh=setpiece.find_children("*","MeshInstance3D",true,false)[0]
	check(mesh.get_surface_override_material(0).get_shader_parameter("plan").get_width()==480,"floor contact map")
	scene.life.place(0)
	scene.city.hush()
	scene.driving.car.park()
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D:child.stop()
	OS.delay_msec(350)
	scene.free()
	print("LIGHT FAILURES ",failures)
	quit(failures)
