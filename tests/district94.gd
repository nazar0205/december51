extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func check(ok,title):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",title)
func run():
	var street=preload("res://street.gd").new()
	root.add_child(street)
	await physics_frame
	await physics_frame
	var d=street.district
	var names={}
	for title in d.names:names[title]=true
	check(names.size()==70 and d.paths.size()==48,"70 addresses and 32 rear lanes plus 16 connectors")
	var space=street.get_world_3d().direct_space_state
	var closed=0
	var checked=0
	var sizes={}
	for a in d.plots:
		var x=a[0]
		var z=a[1]
		if a[2]<6:continue
		sizes[Vector3(a[2],a[3],a[4])]=true
		var point=Vector3(x,0,z)
		var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*32.,point+Vector3.UP*.3,1))
		if not hit or hit.position.y<a[4]-.03:closed+=1
		checked+=1
	print("HULLS checked=",checked," dimensions=",sizes.size()," missing=",closed)
	check(checked==70 and closed==0 and sizes.size()>=60,"solid building volumes")
	var blocked=0
	var expected=0
	for axis in [-106.,-52.,0.,52.,106.]:
		for dir in [Vector3.BACK,Vector3.RIGHT]:
			for offset in [-3.25,-2.,0.,2.,3.25]:
				var p=dir.cross(Vector3.UP)*(axis+offset)+Vector3.UP*.79
				var ray=PhysicsRayQueryParameters3D.create(p-dir*147.,p+dir*147.,1)
				var omit:Array[RID]=[]
				while true:
					ray.exclude=omit
					var hit=space.intersect_ray(ray)
					if not hit:break
					var c=hit.collider.position
					var parked=absf(absf(c.x)-3.58)<.01 and c.y>.59 and c.y<.63 and absf(c.z)<41.
					var tree=absf(c.x)<.01 and absf(c.z+13.)<.01
					if (tree or parked) and axis==0. and dir==Vector3.BACK:
						expected+=1
					else:
						print("ROAD BLOCK ",axis," ",hit.position)
						blocked+=1
					omit.append(hit.rid)
	print("FIXTURES ",expected)
	check(blocked==0 and expected==11,"50 longitudinal clearance probes")
	var grip=preload("res://chassis.gd").new()
	grip.index_lanes(d.paths)
	var grip_errors=0
	var faults=0
	for path in d.paths:
		var at=path[0].lerp(path[1],.5)
		var ice=smoothstep(.58,.88,sin(.22*at.x+.074*at.z)*cos(.19*at.z-.09*at.x))
		if absf(grip.grip(at)-lerpf(.69,.155,ice))>.001:grip_errors+=1
		for offset in [-1.12,0.,1.12]:
			var delta=Vector3(0,1.14,offset)
			var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(path[0]+delta,path[1]+delta,1))
			if hit:
				faults+=1
				print("LANE BLOCK ",path[0]," ",hit.position)
	check(grip_errors==0,"pavement grip on all 48 segments")
	check(faults==0,"144 alley probes")
	var ramps=0
	for mid in d.terraces:
		for direction in [-1,1]:
			var foot=mid+Vector3.RIGHT*direction*7.7
			var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(foot+Vector3.UP*2.,foot-Vector3.UP,1))
			if hit and hit.normal.y>.98 and absf(hit.normal.x)>.09 and hit.position.y>.24:ramps+=1
	check(ramps==8,"eight sloped approaches")
	var traversals=0
	var actor=load("res://player.gd").new()
	root.add_child(actor)
	actor.set_physics_process(false)
	await physics_frame
	await physics_frame
	for c in street.district.terraces:
		for side in [-1,1]:
			actor.position=c+Vector3.RIGHT*side*12.+Vector3.UP*.021
			actor.velocity=Vector3.ZERO
			actor.pivot.rotation.y=side*PI/2.
			actor.model.rotation.y=actor.pivot.rotation.y
			actor.move=Vector2.UP
			var peak=0.
			for i in 520:
				actor._physics_process(1./60.)
				peak=maxf(peak,actor.position.y)
			if (actor.position.x-c.x)*side< -12. and peak>.68 and peak<.82 and absf(actor.position.y)<.06:traversals+=1
	actor.free()
	check(traversals==8,"walk over all terraces in both directions")
	print("DISTRICT FAILURES ",failures)
	street.free()
	quit(failures)
