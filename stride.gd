extends RefCounted

const Keys = preload("res://stride_keys.gd")
const STEP_WALK = [.726,.675,.758,.616,.666,.574]
const STEP_RUN = [1.375,1.211,1.346,1.083,1.202,1.006]
static var rotations: Array[Quaternion] = []
static var origins:= PackedVector3Array()

static func _static_init():
	var raw = Marshalls.base64_to_raw(Keys.DATA).decompress(Keys.SIZE,FileAccess.COMPRESSION_DEFLATE)
	assert(raw.size()==Keys.SIZE)
	for frame in 384:
		var offset = frame*144
		origins.append(Vector3(raw.decode_half(offset),raw.decode_half(offset+2),raw.decode_half(offset+4)))
		for j in 17:
			offset+=8
			rotations.append(Quaternion(raw.decode_half(offset),raw.decode_half(offset+2),raw.decode_half(offset+4),raw.decode_half(offset+6)).normalized())

static func rotation(a:int,b:int,t:float,j:int)->Quaternion:
	return rotations[a*17+j].slerp(rotations[b*17+j],t)

static func pedestrian(sk:Skeleton3D,ids:PackedInt32Array,variant:int,phase:float,run:float,amount:float):
	var frame:= phase*32.
	var start:= (variant+1)*64
	var a:= start+int(frame)%32
	var b:= start+(int(frame)+1)%32
	var t:= fposmod(frame,1.)
	var p:= origins[a].lerp(origins[b],t)
	if run>0.:
		p=p.lerp(origins[a+32].lerp(origins[b+32],t),run)
	sk.set_bone_pose_position(ids[0],Vector3(0,.955,0).lerp(p,amount))
	var left:=a*17
	var right:=b*17
	if amount==0.:
		for id in ids:sk.set_bone_pose_rotation(id,Quaternion.IDENTITY)
		return
	for j in 17:
		var q:=rotations[left+j].slerp(rotations[right+j],t)
		if run>0.:
			q=q.slerp(rotations[(a+32)*17+j].slerp(rotations[(b+32)*17+j],t),run)
		sk.set_bone_pose_rotation(ids[j],q if amount==1. and q.w>=0. else Quaternion.IDENTITY.slerp(q,amount))


