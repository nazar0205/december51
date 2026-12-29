extends SceneTree
func _initialize():
	if not preload("res://tests/bake123.gd").new().bake():
		quit(1)
		return
	for k in 6:
		var m=preload("res://tailor107.gd").new().build(k)
		print("CLOSE ",k," vertices ",m.surface_get_array_len(0))
		if ResourceSaver.save(m,"res://winter107_%d.res"%k,ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1)
			return
	quit()
