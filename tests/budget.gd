extends SceneTree
var failures=0

func _initialize():
	call_deferred("run")

func verify(ok,label):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)

func run():
	var scene=preload("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.path="user://budget-test.cfg"
	scene.cfg.set_value("video","Качество",1)
	scene.cycle("Качество")
	verify(scene.adaptive and scene.setting("Качество")==2,"High uses automatic scale")
	verify(scene.winter.sun.directional_shadow_mode==DirectionalLight3D.SHADOW_ORTHOGONAL and scene.winter.sun.shadow_enabled,"High single shadow map")
	verify(scene.street.tree_groups.all(func(g):return g.cast_shadow==0),"High tree shadow budget")
	scene.cycle("Качество")
	verify(scene.adaptive and scene.setting("Качество")==3,"Ultra uses automatic scale")
	verify(scene.winter.sun.directional_shadow_mode==DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,"Ultra two cascades")
	verify(scene.street.tree_groups.all(func(g):return g.cast_shadow==1),"Ultra tree shadows")
	scene.driving.budget(true)
	verify(is_equal_approx(root.scaling_3d_scale,1.) and is_equal_approx(root.mesh_lod_threshold,1.4) and scene.winter.sun.directional_shadow_max_distance==23. and scene.street.tree_groups.all(func(g):return g.cast_shadow==1),"driving retains Ultra scale, LOD and shadows")
	scene.driving.budget(false)
	for i in 81:scene._process(.025)
	verify(is_equal_approx(root.scaling_3d_scale,1.),"40 FPS retains native resolution")
	for i in 115:scene._process(1./57)
	verify(is_equal_approx(root.scaling_3d_scale,1.),"57 FPS retains native resolution")
	for i in 3:
		scene.cfg.set_value("video","Масштаб",i)
		scene.apply()
		verify(not scene.adaptive and is_equal_approx(root.scaling_3d_scale,[.7,.9,1.][i]),"manual scale "+str(i))
	var banks=0
	var upright=true
	for n in scene.street.find_children("*","MeshInstance3D",true,false):
		if n.is_in_group("print122") or not n.mesh is ArrayMesh or n.mesh==scene.street.sedan:continue
		# Parked coachwork shares the street subtree with the eight snow banks.
		if n.mesh in scene.quarters.trims and n.get_parent() is MeshInstance3D and n.get_parent().mesh==scene.street.sedan:continue
		banks+=1
		var normals=n.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
		var y_sum=0.
		for normal in normals:y_sum+=normal.y
		upright=upright and y_sum>normals.size()*.5
	verify(banks==8 and upright,"eight plough banks face upwards")
	var shapes={}
	var boxes=0
	for col in scene.street.find_children("*","CollisionShape3D",true,false):
		if col.shape is BoxShape3D:
			boxes+=1
			shapes[col.shape.get_rid()]=true
	verify(boxes-shapes.size()>100,"static collisions share shape resources")
	var lod=0
	for node in scene.street.find_children("*","MultiMeshInstance3D",true,false):
		var mesh=node.multimesh.mesh
		if mesh is ArrayMesh and mesh.surface_get_array_len(0)==46:lod+=1
	verify(lod>0,"round cluster meshes available")
	scene.player.position=Vector3(-7.,0.,14.)
	scene.crowd.refresh()
	var first=scene.crowd.hot.keys()
	verify(first.size()>=4 and first.size()<=10,"bounded avenue cast")
	scene.fight.panic(scene.player.position,30.)
	verify(scene.crowd.scared.size()==first.size(),"street performers react to shots")
	scene.player.position=Vector3(-17.,0.,111.)
	scene.crowd.refresh()
	verify(scene.crowd.hot.size()>=4 and first.all(func(i):return not scene.crowd.hot.has(i)),"station reuses distant cast slots")
	var q=scene.quarters
	verify(q.across_x.size()+q.across_z.size()==q.vans.size() and q.across_x.all(func(v):return v.dir.x==0.) and q.across_z.all(func(v):return v.dir.z==0.),"district transverse indices")
	scene.pause_game()
	verify(Engine.max_fps==30,"pause frame cap")
	scene.resume()
	verify(Engine.max_fps==60 and scene.samples11==0,"restore play budget")
	scene.pause_game()
	var stats=preload("res://frame_stats.gd").new()
	var stamp=1000000
	stats.sample(stamp)
	for i in 115:
		stamp+=34000 if i<9 else 16000
		stats.sample(stamp)
	verify(stats.p95==34,"P95 detects slow frames")
	stats.reset()
	verify(stats.p95==0 and stats.previous==0,"pause clears timing")
	for child in scene.sound.get_children():
		if child is AudioStreamPlayer3D: child.stop()
	OS.delay_msec(350)
	for i in 30:await process_frame
	scene.free()
	for i in 12:await process_frame
	print("BUDGET FAILURES ",failures)
	quit(failures)
