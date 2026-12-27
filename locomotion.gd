extends Node
# All clips share a normalized phase. The controller advances it by ground travel.
const Stride = preload("res://stride.gd")
const CLIPS = {
	"Idle":Vector2.ZERO, "Slow":Vector2(0,1.35), "Walk":Vector2(0,3),
	"Run":Vector2(0,6), "Back":Vector2(0,-3),
	"Left":Vector2(-3,0), "Right":Vector2(3,0),
	"PivotL":Vector2(-.65,0), "PivotR":Vector2(.65,0)
}
var tree=AnimationTree.new()
var library=AnimationLibrary.new()
var blend=Vector2.ZERO
var cycle=0.0
var stride=.52

func build(actor):
	var player=AnimationPlayer.new()
	actor.add_child(player)
	var space=AnimationNodeBlendSpace2D.new()
	space.min_space=Vector2(-3,-3)
	space.max_space=Vector2(3,6)
	space.sync=true
	for tag in CLIPS:
		var clip=make_clip(tag,CLIPS[tag])
		library.add_animation(tag,clip)
		var sample=AnimationNodeAnimation.new()
		sample.animation=tag
		space.add_blend_point(sample,CLIPS[tag],-1,tag)
	player.add_animation_library("",library)
	actor.add_child(tree)
	tree.anim_player=tree.get_path_to(player)
	tree.tree_root=space
	tree.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	tree.active=true
	tree.advance(0)

func make_clip(tag,velocity):
	var animation=Animation.new()
	animation.length=1
	animation.loop_mode=Animation.LOOP_LINEAR
	var tracks={}
	for k in range(33):
		var time=k/32.0
		var pose=sample_pose(tag,velocity,time)
		if tag in ["Slow","Walk","Run"]:
			var frame=k%32+(32 if tag=="Run" else 0)
			pose.Origin=Stride.origins[frame]
			for i in Stride.Keys.JOINTS.size():
				pose[Stride.Keys.JOINTS[i]]=Stride.rotations[frame*17+i]
		for joint in pose:
			var translation=joint=="Origin"
			if k==0:
				var index=animation.add_track(Animation.TYPE_POSITION_3D if translation else Animation.TYPE_ROTATION_3D)
				animation.track_set_path(index,NodePath("Ashford/Skeleton3D:"+("Hips" if translation else joint)))
				tracks[joint]=index
			animation.track_insert_key(tracks[joint],time,pose[joint] if translation or pose[joint] is Quaternion else Quaternion.from_euler(pose[joint]))
	return animation

# Two-link planar IK at bake time. Horizontal position is linear in stance.
func sample_pose(tag,vel,t):
	var idle=tag=="Idle"
	var run=tag=="Run"
	var turn=tag.begins_with("Pivot")
	var strength=clampf(vel.length()/3.,0,1)
	var forward=signf(vel.y)
	var lateral=-signf(vel.x)
	var a=TAU*t
	var wave=cos(a-.105)
	var bend=.015*sin(a) if idle else .042+.13*float(run)
	var bounce=0.0 if idle else (.026 if run else .012)*cos(2*a)
	var drop=0.0 if idle else (.062 if run else .038)*strength+bounce
	var result={
		"Origin":Vector3(.019*strength*sin(a),.955-drop,0),
		"Hips":Vector3(0,-wave*.08*forward*strength,.026*sin(a)*strength),
		"Chest":Vector3(bend,wave*.17*forward*strength,-.025*sin(a)*strength),
		"Head":Vector3(-bend*.76+.014*sin(a),.06*sin(a) if idle else -.08*wave*forward*strength,.014*cos(a))
	}
	for side in ["L","R"]:
		var d=1.0 if side=="L" else -1.0
		var u=fposmod(t+(.5 if d<0 else 0.),1.)
		var stance=.32 if run else .5
		var swing=clampf((u-stance)/(1.-stance),0.,1.)
		var reach=.5-u/stance if u<stance else -.5+smoothstep(0.,1.,swing)
		var lift=sin(PI*swing)
		var stride=1.17 if run else (.82 if tag=="Walk" else .52)
		var dz=forward*reach*stride*stance*2.
		var dx=lateral*reach*(.105 if turn else .34)
		var height=.863-drop-lift*(.195 if run else .085)*strength
		var length3=clampf(Vector3(dx,height,dz).length(),.42,.863)
		var knee=PI-acos(clampf((.444*.444+.419*.419-length3*length3)/(.888*.419),-1,1))
		var thigh=-atan2(dz,height)-knee*.485
		var roll=atan2(dx,height)
		var arm_swing=forward*strength*(.475*cos(TAU*u-.22)+.025*cos(3.*TAU*u))
		result["Thigh"+side]=Vector3(0,0,0) if idle else Vector3(thigh,0,roll)
		result["Shin"+side]=Vector3(0 if idle else knee,0,0)
		result["Foot"+side]=Vector3(0 if idle else -thigh-knee+.32*lift,0,-roll)
		result["Arm"+side]=Vector3(arm_swing*(1.46 if run else .92)+(.3 if run else .073)+.025*sin(a)*d,0,d*(.045+strength*.09))
		result["Elbow"+side]=Vector3(-.72 if run else -.14-.2*strength-.09*lift-.11*maxf(0.,-arm_swing),0,0)
		result["Hand"+side]=Vector3(.05*sin(a)*d,.1*d,0)
		result["Tail"+side]=Vector3(0 if idle else thigh*.58+knee*.21+.047*sin(a-.55)*d,d*.04*lift,roll*.52)
	return result

func tick(dt,local_speed,turn_rate,travel):
	var speed=local_speed.length()
	var target=local_speed.limit_length(6.)
	var pivoting=speed<.12 and absf(turn_rate)>.53
	if pivoting: target=Vector2(clampf(turn_rate*.34,-.65,.65),0)
	blend=blend.lerp(target,1-exp(-21*dt))
	tree.set("parameters/blend_position",blend)
	stride=lerpf(.726,.91,clampf((speed-1.35)/1.65,0,1))
	stride=lerpf(stride,1.375,clampf((speed-3)/3,0,1))
	stride=lerpf(stride,1.55,clampf((speed-6)/1.4,0,1))
	if speed<1.35:stride=.726*maxf(speed/1.35,.2)
	var advance=(dt*.89 if pivoting else dt*.235) if speed<.12 else travel/(2.*stride)
	var previous=cycle
	cycle=fposmod(cycle+advance,1.)
	tree.advance(advance)
	return speed>=.12 and floori((previous+advance)*2.)!=floori(previous*2.)
