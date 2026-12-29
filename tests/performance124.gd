extends SceneTree
var failures:=0
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	print("PASS " if ok else "FAIL ",label)
	if not ok:failures+=1

func run():
	var s=preload("res://main.tscn").instantiate()
	root.add_child(s)
	var street=s.street
	var shaders:Dictionary={}
	for mat in street.physical_materials:shaders[mat.shader]=true
	check(shaders.size()==6,"six independently compiled PBR material programs")
	check(street.surface("66788c").shader==preload("res://surface_road.gdshader") and street.surface(street.SNOW).shader==preload("res://surface_snow.gdshader"),"road and snow retain independent materials")
	var exact:=true
	var unique_count:=0
	for source in street.shadow_meshes:
		var old=source.get_mesh_arrays()
		var reduced=street.shadow_meshes[source].surface_get_arrays(0)
		var a:PackedVector3Array=old[Mesh.ARRAY_VERTEX]
		var b:PackedVector3Array=reduced[Mesh.ARRAY_VERTEX]
		var ia:PackedInt32Array=old[Mesh.ARRAY_INDEX]
		var ib:PackedInt32Array=reduced[Mesh.ARRAY_INDEX]
		if ia.size()!=ib.size():exact=false;continue
		for i in ia.size():
			if a[ia[i]]!=b[ib[i]]:exact=false
		unique_count+=a.size()-b.size()
	check(exact and unique_count>0,"shadow depth meshes preserve every indexed triangle and remove duplicate vertices")
	for tier in [2,3]:
		s.cfg.set_value("video","Качество",tier)
		s.cfg.set_value("video","Масштаб",2)
		s.cfg.set_value("video","Тени",1)
		s.cfg.set_value("video","Снег",2)
		s.apply()
		check(root.scaling_3d_scale==1. and root.msaa_3d==([Viewport.MSAA_2X,Viewport.MSAA_4X][tier-2]),"native scale and original MSAA tier %d"%tier)
		check(s.winter.sun.shadow_enabled and s.winter.sun.directional_shadow_max_distance==[18.,23.][tier-2],"original sun shadow distance tier %d"%tier)
		check(s.winter.snow.amount==[720,980][tier-2],"original CPU snow count tier %d"%tier)
		check(s.street.surface("66788c").get_shader_parameter("micro_detail"),"PBR microtexture retained tier %d"%tier)
	s.winter.calendar.lock_hour=17.36
	s.winter.sync_world(s,16.)
	var phase:Vector3=s.winter.last_phase
	var drift:float=s.winter.last_drift
	s.winter.sync_world(s,.16)
	check(s.winter.last_drift==drift and s.winter.last_phase==phase,"subpixel sky movement avoids radiance invalidation")
	s.winter.calendar.lock_hour=12.
	s.winter.sync_world(s,0.)
	check(s.winter.last_phase.x==1. and s.winter.last_phase!=phase,"explicit time change updates sky immediately")
	s.city.hush()
	s.driving.car.park()
	for a in s.sound.get_children():
		if a is AudioStreamPlayer3D:a.stop()
	OS.delay_msec(350)
	s.free()
	print("PERFORMANCE124 FAILURES ",failures)
	quit(failures)
