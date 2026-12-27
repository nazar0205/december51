extends SceneTree
func _initialize():call_deferred("run")
func run():
	var street=load("res://street.gd").new()
	root.add_child(street)
	var f=FileAccess.open("res://out/parcels.json",FileAccess.WRITE)
	f.store_string(JSON.stringify([street.district.plots,street.district.pools]))
	print("plots ",street.district.plots.size()," stores ",street.district.names.size()," lanes ",street.district.paths.size())
	street.free()
	quit()
