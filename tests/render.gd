extends SceneTree
func _initialize():
	call_deferred("capture")

func capture():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.resume()
	scene.player.position=Vector3(6.32,.1,17)
	scene.player.pivot.rotation.y=.18
	for j in 2:
		for i in 12: await process_frame
		await RenderingServer.frame_post_draw
		var frame=root.get_texture().get_image()
		if frame==null or frame.save_png("res://out/street%d.png"%j)!=OK:
			quit(1)
			return
		scene.player.position=Vector3(-1,.1,5)
		scene.player.pivot.rotation.y=-.23
	quit()
