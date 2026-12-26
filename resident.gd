extends Node3D
const COATS=["734235","36534f","465976","745f45","50394b","3e4144","83715e","344251"]
const SCARVES=["c49855","852632","ae7741","24403a"]
var sk:Skeleton3D
var bones={}
var phase=0.
var weight=0.
var gaze=0.
var next_pose=0.
var height=1.

func outfit(i,street):
	var actor=(preload("res://hero/Resident0.glb") if i%2==0 else preload("res://hero/Resident1.glb")).instantiate()
	add_child(actor)
	actor.rotation.y=PI
	height=.89+.024*(i*3%7)
	actor.scale=Vector3(height*(.97+.052*(i%4)),height,height)
	sk=actor.find_children("*","Skeleton3D",true,false)[0]
	for k in sk.get_bone_count():bones[sk.get_bone_name(k)]=k
	var mesh=sk.get_child(0)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://resident.gdshader")
	mat.set_shader_parameter("complexion",preload("res://hero/Arthur_diffuse.jpg"))
	mat.set_shader_parameter("wool",Color(COATS[i%8]))
	mat.set_shader_parameter("scarf",Color(SCARVES[(i/2)%4]))
	mat.set_shader_parameter("skin",Color(["c18768","b17b62","dfa781","8d5c43","bb8368"][i%5]))
	mesh.material_override=mat
	mesh.lod_bias=.57
	mesh.cast_shadow=0
	var shadow=street.shade(Vector3.UP*.021,.91,.72)
	shadow.reparent(self,false)
	phase=.37*i

func pose(bone,x,y=0.,z=0.):
	sk.set_bone_pose_rotation(bones[bone],Quaternion.from_euler(Vector3(x,y,z)))

func animate(dt,speed,look,clock,distance):
	phase=fposmod(phase+dt*speed/(1.37*height),1.)
	weight=move_toward(weight,minf(1.,speed),dt*6.)
	gaze=lerpf(gaze,look,1.-exp(-7.*dt))
	if not visible or clock<next_pose:return
	next_pose=clock+(.08 if distance>19 else (.032 if distance>9 else 0.))
	var wave=cos(TAU*phase)*weight
	var rise=.955-weight*(.047+.027*cos(2.*TAU*phase))
	sk.set_bone_pose_position(bones.Hips,Vector3(.019*sin(TAU*phase)*weight,rise,0))
	pose("Hips",0,-wave*.09)
	pose("Chest",.045+.023*weight,.19*wave+.2*gaze,.025*wave)
	pose("Head",-.04+.034*sin(2.*clock+phase),gaze-.09*wave)
	for side in ["L","R"]:
		var d=1. if side=="L" else -1.
		var u=fposmod(phase+(.5 if d<0 else 0.),1.)
		var t=maxf(0.,2.*u-1.)
		var reach=(.5-2.*u if u<.5 else smoothstep(0.,1.,t)-.5)*.685*weight
		var lift=sin(t*PI)*weight
		var leg=rise-.09-.115*lift
		var knee=2.*acos(clampf(Vector2(leg,reach).length()/.864,0.,1.))
		var thigh=-atan2(reach,leg)-knee*.48
		pose("Thigh"+side,thigh)
		pose("Shin"+side,knee)
		pose("Foot"+side,-thigh-knee+.21*lift)
		pose("Arm"+side,.11+.35*wave*d,0,.082*d)
		pose("Elbow"+side,-.23-.13*weight)
		pose("Tail"+side,thigh*.56+knee*.21,0,.025*d)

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
