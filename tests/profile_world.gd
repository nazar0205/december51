extends SceneTree
# Headless construction cost only, independent of fixed frame rate.
func _initialize():
	call_deferred("run")

func run():
	var source=load("res://street.gd")
	var street=source.new()
	var start=Time.get_ticks_usec()
	root.add_child(street)
	var elapsed=Time.get_ticks_usec()-start
	var batches=street.find_children("*","MultiMeshInstance3D",true,false)
	var instances=0
	for batch in batches:instances+=batch.multimesh.instance_count
	print("WORLD build_us=",elapsed," static_bytes=",OS.get_static_memory_usage()," batches=",batches.size()," instances=",instances," bodies=",street.find_children("*","StaticBody3D",true,false).size())
	street.free()
	for i in 6:await process_frame
	quit()
