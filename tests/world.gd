extends SceneTree
var failures=0

func _initialize():
	call_deferred("run")

func verify(condition,title):
	print("PASS " if condition else "FAIL ",title)
	if not condition:failures+=1

func run():
	var street=preload("res://street.gd").new()
	root.add_child(street)
	await physics_frame
	await physics_frame
	var space=street.get_world_3d().direct_space_state
	var bounds=false
	for body in street.find_children("*","CollisionShape3D",true,false):
		if body.shape.size==Vector3(300,1,300):bounds=true
	verify(bounds,"300m floor")
	var cars=street.find_children("*","MeshInstance3D",true,false).filter(func(node):return node.mesh==street.sedan)
	verify(cars.size()==10 and street.sedan.get_surface_count()==1 and street.garage.fleet.size()==10 and street.garage.fleet.all(func(c):return c.glass.mesh==street.garage.glass_mesh),"ten shared batched saloons with separate glazing")
	verify(street.trees.size()==3 and street.trees[0].get_surface_count()==1,"three species")
	var finite=true
	for batch in street.find_children("*","MultiMeshInstance3D",true,false):
		for i in batch.multimesh.instance_count:
			if not batch.multimesh.get_instance_transform(i).is_finite():finite=false
	verify(finite,"batch transforms")
	var walk=true
	var entrances=true
	for side in [-1,1]:
		var a=Vector3(side*6.49,1,-44)
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(a,a+Vector3.BACK*88)).is_empty():walk=false
		for j in 10:
			var z=j*9-40
			if abs(z)<8:continue
			var start=Vector3(side*6.49,1,z)
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(start,start+Vector3.RIGHT*side*5)).is_empty():entrances=false
	var street_set=street.streets
	verify(street_set.printed.size()==100 and street_set.orders==70,"60 ads and 40 shop plates in use")
	verify(street_set.cast_list.size()>30 and street_set.stops.size()==1,"local street scenes and station stop")
	var roads=preload("res://chassis.gd")
	verify(is_equal_approx(roads.WIDTH_X[2],10.) and is_equal_approx(roads.WIDTH_Z[2],10.),"both central carriageways 10m")
	verify(street.doors.size()==16 and street.doors.all(func(d):return is_equal_approx(absf(d.center.x),10.99)),"paired setbacks, 21 m facade separation")
	var profiles={}
	for side in [-1,1]:
		for j in [0,1,2,3,6,7,8,9]:
			profiles[Vector2i(street.DESIGN.height(side,j),street.DESIGN.bays(side,j))]=true
	verify(profiles.size()>=8,"avenue height and bay variation")
	var clear=true
	for side in [-1,1]:
		for col in [7.28,7.77]:
			var a=Vector3(side*col,1,-44)
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(a,a+Vector3.BACK*88,1)).is_empty():clear=false
	verify(clear,"additional sidewalk corridors")
	verify(walk,"both promenade centerlines clear")
	verify(entrances,"all sixteen entrances solid")
	verify(street.find_children("*","OmniLight3D",true,false).size()<=10,"local light cap")
	print("WORLD FAILURES ",failures)
	street.free()
	for i in 4:await process_frame
	quit(failures)
