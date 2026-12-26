extends SceneTree

var failures=0
class StreetStub extends Node:
	func shade(_pos,_width,_depth):
		var shadow=Node3D.new()
		add_child(shadow)
		return shadow

func _initialize():call_deferred("run")

func check(ok,label):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)

func run():
	var street=StreetStub.new()
	root.add_child(street)
	var families={}
	var women=0
	var outfits={}
	var rigs=true
	var weights_ok=true
	var animated=true
	for i in 20:
		var actor=preload("res://resident.gd").new()
		street.add_child(actor)
		actor.outfit(i,street)
		var mesh=actor.sk.get_child(0).mesh
		if actor.female:women+=1
		outfits[[actor.variant,actor.sk.get_child(0).material_override.get_shader_parameter("wool")]]=true
		rigs=rigs and actor.bones.size()==17 and mesh.get_surface_count()==1
		if not families.has(mesh):
			var data=mesh.surface_get_arrays(0)
			var weights=data[Mesh.ARRAY_WEIGHTS]
			var vertices=data[Mesh.ARRAY_VERTEX].size()
			var triangles=data[Mesh.ARRAY_INDEX].size()/3
			print("MODEL ",actor.variant," triangles=",triangles," vertices=",vertices)
			families[mesh]=triangles
			weights_ok=weights_ok and weights.size()==vertices*4
			for j in vertices:
				var total=0.
				for k in 4:total+=weights[j*4+k]
				if absf(total-1.)>.005:weights_ok=false
		actor.animate(.1,0.,0.,1.,0.)
		var elbow=actor.sk.get_bone_pose_rotation(actor.bones.ElbowL)
		actor.speaking=1.
		actor.animate(.1,0.,0.,1.1,0.)
		var speech=actor.sk.get_bone_pose_rotation(actor.bones.ElbowL)
		actor.fear=1.
		actor.cold=1.
		actor.animate(.1,3.8,0.,1.2,0.)
		animated=animated and speech.angle_to(elbow)>.001 and actor.sk.get_bone_pose_rotation(actor.bones.ElbowL).angle_to(speech)>.1
		for k in actor.bones.values():
			animated=animated and actor.sk.get_bone_global_pose(k).is_finite()
	check(families.size()==5 and women==8,"five shared meshes with male and female ensembles")
	check(outfits.size()==20,"distinct combinations of coat and outfit")
	check(rigs and weights_ok,"compatible skeleton, one draw surface and normalized skinning")
	check(animated,"conversation and flight alter poses without invalid transforms")
	check(families.values().max()<11000,"pedestrian geometry budget")
	street.free()
	print("MODELS FAILURES ",failures)
	quit(failures)
