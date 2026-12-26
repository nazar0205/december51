extends SceneTree
# Same observable metric on both revisions. Track the sole centre while close to the floor.
func _initialize():call_deferred("run")

func run():
	var p=preload("res://player.gd").new()
	var floor_body=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(10,1,200)
	floor_body.add_child(shape)
	floor_body.position.y=-.5
	root.add_child(floor_body)
	root.add_child(p)
	p.position.y=.01
	var sk=p.skeleton
	for i in 45:await physics_frame
	for speed in [1.35,3.,6.]:
		p.move=Vector2.UP*min(1.,speed/3.)
		p.sprint=speed>3.
		for i in 60:await physics_frame
		var previous={}
		var samples=0
		var total=0.
		var worst=0.
		var lifts=0.
		var lowest=1.
		for i in 180:
			await physics_frame
			for side in ["L","R"]:
				var foot=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("Foot"+side))
				var sole=foot*Vector3(0,-.089,.068)
				lifts=max(lifts,sole.y)
				lowest=min(lowest,sole.y)
				if previous.has(side) and max(sole.y,previous[side].y)<.024:
					var d=(sole-previous[side]).slide(Vector3.UP).length()
					total+=d
					worst=max(worst,d)
					samples+=1
				previous[side]=sole
		print("GAIT speed=%.2f samples=%d mean_mm=%.3f peak_mm=%.3f min_y=%.4f max_y=%.4f"%[speed,samples,1000*total/max(1,samples),1000*worst,lowest,lifts])
	p.free()
	floor_body.free()
	quit()
