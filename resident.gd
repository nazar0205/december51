extends Node3D
const COATS=["734235","36534f","465976","745f45","50394b","3e4144","83715e","344251"]
const SCARVES=["c49855","852632","ae7741","24403a"]
const MODELS=[
	preload("res://hero/Resident0.glb"),
	preload("res://hero/Resident1.glb"),
	preload("res://hero/Resident2.glb"),
	preload("res://hero/Resident3.glb"),
	preload("res://hero/Resident4.glb")
]
const Stride = preload("res://stride.gd")
var gait_ids=PackedInt32Array()
var variant=0
var female=false
var speaking=0.
var cold=0.
var fear=0.
var sk:Skeleton3D
var bones={}
var hem=0.
var swing=0.
var last_speed=0.
var fabric
var phase=0.
var weight=0.
var gaze=0.
var next_pose=0.
var height=1.

func outfit(i,street):
	variant=[2,1,3,4,0][i%5]
	female=variant==2 or variant==3
	var actor=MODELS[variant].instantiate()
	add_child(actor)
	actor.rotation.y=PI
	height=(.866 if female else .92)+.021*(i*3%7)
	var build=(.925 if female else .97)+.04*(i%4)
	actor.scale=Vector3(height*build,height,height*lerpf(1.,build,.65))
	sk=actor.find_children("*","Skeleton3D",true,false)[0]
	for k in sk.get_bone_count():bones[sk.get_bone_name(k)]=k
	for joint in Stride.Keys.JOINTS:gait_ids.append(bones[joint])
	var mesh=sk.get_child(0)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://resident.gdshader")
	mat.set_shader_parameter("complexion",preload("res://hero/Arthur_diffuse.jpg"))
	mat.set_shader_parameter("weave",preload("res://hero/twill.png"))
	mat.set_shader_parameter("wool",Color(COATS[i%8]))
	mat.set_shader_parameter("hair",Color(["4c2b21","37201c","774630","b97c42","837571"][(i/5+variant)%5] if variant!=4 else "897b72"))
	mat.set_shader_parameter("soften",.44 if female else .0)
	mat.set_shader_parameter("scarf",Color(SCARVES[(i/2)%4]))
	mat.set_shader_parameter("skin",Color(["c18768","b17b62","dfa781","8d5c43","bb8368"][(i*3+i/5)%5]))
	fabric=mat
	mesh.material_override=mat
	mesh.lod_bias=.86
	mesh.cast_shadow=0
	var shadow=street.shade(Vector3.UP*.021,.91,.72)
	shadow.reparent(self,false)
	phase=.37*i

func pose(bone,x,y=0.,z=0.):
	sk.set_bone_pose_rotation(bones[bone],Quaternion.from_euler(Vector3(x,y,z)))

func talk_amount(clock):
	return speaking*(.5+.5*sin(clock*19.+variant))*(1.-fear)

func animate(dt,speed,look,clock,distance):
	# Damped coat response to starting, stopping and changes of direction.
	swing+=clampf(speed-last_speed,-2.,2.)*.48
	last_speed=speed
	swing-=minf(dt,.032)*(65.*hem+9.*swing)
	hem=clampf(hem+minf(dt,.032)*swing,-.19,.19)
	var sprint=smoothstep(1.7,3.8,speed)
	var step=lerpf(Stride.STEP_WALK[variant+1],Stride.STEP_RUN[variant+1],sprint)
	phase=fposmod(phase+dt*speed/(2.*step*height),1.)
	weight=lerpf(weight,minf(1.,speed),1.-exp(-12.*dt))
	gaze=lerpf(gaze,look,1.-exp(-7.*dt))
	if not visible or clock<next_pose:return
	next_pose=clock+(.16 if distance>31 else (.10 if distance>19 else (.04 if distance>9 else 0.)))
	Stride.pedestrian(sk,gait_ids,variant,phase,sprint,weight)
	if distance<13.:
		fabric.set_shader_parameter("expression",Vector2(talk_amount(clock),fear))
	var talk=clampf(speaking,0.,1.)*(1.-fear)
	var shiver=cold*(.025+.015*sin(clock*16.))
	var gesture=sin(clock*4.5+variant)
	overlay("Chest",shiver,.2*gaze+.08*talk*gesture)
	overlay("Head",.034*sin(2.*clock+TAU*phase)+.074*talk*sin(clock*5.)+.08*cold,gaze+.06*talk*gesture)
	for side in ["L","R"]:
		var d=1. if side=="L" else -1.
		var signal_strength=talk*(.5+.5*gesture*d)
		overlay("Arm"+side,-.31*signal_strength-.46*fear,0,(.082*(1.-weight)+.17*signal_strength+.26*fear)*d)
		overlay("Elbow"+side,-.23*(1.-weight)-.74*signal_strength-.57*fear-.21*cold)
		overlay("Tail"+side,hem,hem*gaze,(.025*(1.-weight)+.15*hem)*d)

func overlay(joint,x,y=0.,z=0.):
	var id=bones[joint]
	sk.set_bone_pose_rotation(id,sk.get_bone_pose_rotation(id)*Quaternion.from_euler(Vector3(x,y,z)))

func fall_pose(amount,fall,direction):
	# Lower the pelvis as the torso rolls; keep the contact shadow on the street.
	var angle=direction*amount*(.34+1.14*fall)
	sk.set_bone_pose_position(bones.Hips,Vector3(0,lerpf(.94,.15,amount*fall),0))
	pose("Hips",0.,0.,angle)
	pose("Chest",.34*amount,.24*direction*amount)
	pose("Head",-.21*amount)
	for suffix in ["L","R"]:
		var d=1. if suffix=="L" else -1.
		pose("Arm"+suffix,-.55*amount,0.,d*(.08+.73*amount))
		pose("Elbow"+suffix,-.25-.82*amount)
		pose("Thigh"+suffix,-amount*(.57+d*.25))
		pose("Shin"+suffix,amount*(.88+.34*d))
		pose("Tail"+suffix,-.38*amount)

# Add a spring-driven balance correction on top of the freshly sampled gait.
func balance(tilt:Vector3):
	for joint in ["Chest","Head","ArmL","ArmR","ThighL","ThighR"]:
		var id=bones[joint]
		var side=1. if joint.ends_with("L") else -1.
		var rot=Vector3(tilt.z,tilt.x*.33,-tilt.x)
		if joint=="Head":rot*=-.58
		elif joint.begins_with("Arm"):rot=Vector3(-tilt.z,side*tilt.x,side*tilt.length()*1.7)
		elif joint.begins_with("Thigh"):rot*=(-.82 if side*tilt.x>0. else .27)
		sk.set_bone_pose_rotation(id,sk.get_bone_pose_rotation(id)*Quaternion.from_euler(rot))
