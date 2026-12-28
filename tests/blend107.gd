extends SceneTree
# Compare the fast pose loop to the scalar sampler, including cycle wrap.
const Stride=preload("res://stride.gd")

func _initialize():
	var rig:=Skeleton3D.new()
	var ids:=PackedInt32Array()
	for i in 17:
		ids.append(rig.add_bone("joint"+str(i)))
	var checked:=0
	for model in range(-1,5):
		for phase in [0.,.24,.53,.96875,.999]:
			var frame:float=phase*32.
			var base: int=(model+1)*64
			var a:=base+int(frame)
			var b:=base+(int(frame)+1)%32
			var t:=fposmod(frame,1.)
			for sprint in [0.,.37,1.]:
				for weight in [0.,.6,1.]:
					Stride.pedestrian(rig,ids,model,phase,sprint,weight)
					for j in 17:
						var q:=Stride.rotation(a,b,t,j)
						if sprint>0.:q=q.slerp(Stride.rotation(a+32,b+32,t,j),sprint)
						var expected:=Quaternion.IDENTITY.slerp(q,weight)
						if not rig.get_bone_pose_rotation(ids[j]).is_equal_approx(expected):
							push_error("Blend mismatch in model %s joint %s" % [model,j])
							rig.free()
							quit(1)
							return
						checked+=1
	rig.free()
	print("BLEND matched ",checked)
	quit()
