extends SceneTree
const Stride=preload("res://stride.gd")

func _initialize():
	call_deferred("run")

func run():
	var failures=0
	for variant in 5:
		var actor=load("res://hero/Resident%d.glb"%variant).instantiate()
		root.add_child(actor)
		var sk=actor.find_children("*","Skeleton3D",true,false)[0]
		var ids=PackedInt32Array()
		for name in Stride.Keys.JOINTS:ids.append(sk.find_bone(name))
		for gait in [0.,1.]:
			var previous=[]
			var low=10.
			var high=-10.
			for frame in 65:
				Stride.pedestrian(sk,ids,variant,frame/64.,gait,1.)
				var foot=sk.get_bone_global_pose(ids[11]).origin
				low=minf(low,foot.y)
				high=maxf(high,foot.y)
				for j in ids.size():
					var q=sk.get_bone_pose_rotation(ids[j])
					if frame==0:previous.append(q)
					if not q.is_normalized() or q.angle_to(previous[j])>.39:failures+=1
					previous[j]=q
			if high-low<.09 or low<.05:failures+=1
		actor.free()
	print("STRIDE FAILURES ",failures)
	quit(failures)
