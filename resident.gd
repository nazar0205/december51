extends Node3D
var base_mesh
var surface
var portrait=false
var identity=0
var scarf=Vector2.ZERO
var turn_prev=0.
var iris_pose=Vector3.ZERO
var performance=preload("res://performance106.gd").new()
var activity=""
var sampled=-1.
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
var variant:=0
var female=false
var speaking:=0.
var leisure=0
var cold:=0.
var fear:=0.
var sk:Skeleton3D
var bones={}
var hem:=0.
var swing:=0.
var last_speed:=0.
var fabric:ShaderMaterial
var phase:=0.
var weight:=0.
var gaze:=0.
var next_pose:=0.
var height:=1.
var newspaper:MeshInstance3D
var newspaper_anchor:BoneAttachment3D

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
	surface=mesh
	base_mesh=mesh.mesh
	identity=i
	mat.set_shader_parameter("grey",.73 if variant==4 else .06*(i%4))
	mat.set_shader_parameter("iris",Color(["506c61","604234","3d535e","734b29"][i%4]))
	mesh.material_override=mat
	mesh.lod_bias=1.18
	mesh.cast_shadow=0
	var shadow=street.shade(Vector3.UP*.021,.91,.72)
	shadow.reparent(self,false)
	phase=.37*i

func reading(on):
	if on and newspaper==null:
		if not bones.has("ElbowL"):return
		newspaper_anchor=BoneAttachment3D.new()
		newspaper_anchor.bone_name="ElbowL"
		sk.add_child(newspaper_anchor)
		newspaper=MeshInstance3D.new()
		newspaper.mesh=BoxMesh.new()
		newspaper.mesh.size=Vector3(.24,.32,.018)
		var ink=StandardMaterial3D.new()
		ink.albedo_color=Color("dfd0b1")
		newspaper.material_override=ink
		newspaper.position=Vector3(0,-.28,-.04)
		newspaper_anchor.add_child(newspaper)
		var title=Label3D.new()
		title.text="ЭШФОРД\n────────\n─────\n────────"
		title.font_size=42
		title.pixel_size=.0024
		title.modulate=Color("443c31")
		title.position.z=.011
		newspaper.add_child(title)
	if newspaper and newspaper.visible!=on:newspaper.visible=on

func pose(bone,x,y=0.,z=0.):
	sk.set_bone_pose_rotation(bones[bone],Quaternion.from_euler(Vector3(x,y,z)))

func talk_amount(clock):
	return speaking*(.5+.5*sin(clock*19.+variant))*(1.-fear)

var next_hidden:=0.
func animate(dt:float,speed:float,look:float,clock:float,distance:float):
	# Damped coat response to starting, stopping and changes of direction.
	swing+=clampf(speed-last_speed,-2.,2.)*.48
	last_speed=speed
	swing-=minf(dt,.032)*(65.*hem+9.*swing)
	hem=clampf(hem+minf(dt,.032)*swing,-.19,.19)
	var sprint:=smoothstep(1.7,3.8,speed)
	var step:=lerpf(Stride.STEP_WALK[variant+1],Stride.STEP_RUN[variant+1],sprint)
	phase=fposmod(phase+dt*speed/(2.*step*height),1.)
	weight=lerpf(weight,minf(1.,speed),1.-exp(-12.*dt))
	gaze=lerpf(gaze,look,1.-exp(-7.*dt))
	if not visible or clock<next_pose:return
	# Keep locomotion phase current. Skip only off-camera cosmetic bones,
	# outside the interaction and shadow radius, with a periodic refresh.
	if distance>26. and is_inside_tree() and clock<next_hidden:
		var camera:=get_viewport().get_camera_3d()
		if camera and camera.is_position_behind(global_position):return
	next_hidden=clock+.34
	if distance>15.:sampled=clock
	if (portrait and distance>5.8) or (not portrait and distance<4.7):
		portrait=not portrait
		surface.mesh=preload("res://tailor107.gd").get_mesh(variant) if portrait else base_mesh
		fabric.set_shader_parameter("close_view",portrait)
	if portrait:
		iris_pose=preload("res://tailor107.gd").eyes(clock,identity,gaze,fear)
		fabric.set_shader_parameter("eyes",iris_pose)
		var sway=clampf(angle_difference(turn_prev,rotation.y),-.15,.15)
		scarf=scarf.lerp(Vector2(.012*sin(clock*3.1+identity)+sway*.26,.012*absf(hem)+.004*speed+.008*sin(phase*TAU)),1.-exp(-8.*dt))
		fabric.set_shader_parameter("drape",scarf)
		turn_prev=rotation.y
	next_pose=clock+(.20 if distance>30. else (.125 if distance>17. else (.064 if distance>9. else (.032 if distance>4.7 else 0.))))
	if distance<13.:
		fabric.set_shader_parameter("expression",Vector2(talk_amount(clock),fear))
	Stride.pedestrian(sk,gait_ids,variant,phase,sprint,weight)
	var talk:=clampf(speaking,0.,1.)*(1.-fear)
	var shiver:=cold*(.025+.015*sin(clock*16.))
	var gesture:=sin(clock*4.5+variant)
	var transfer:=sin(phase*TAU)*weight
	overlay("Chest",shiver+.04*sprint,.2*gaze+.08*talk*gesture-.042*transfer,.029*transfer)
	overlay("Head",.034*sin(2.*clock+TAU*phase)+.074*talk*sin(clock*5.)+.08*cold,gaze+.06*talk*gesture)
	for i in 2:
		var d:=1. if i==0 else -1.
		var signal_strength:=talk*(.5+.5*gesture*d)
		overlay("ArmL" if i==0 else "ArmR",-.31*signal_strength-.46*fear,0,(.082*(1.-weight)+.17*signal_strength+.26*fear)*d)
		overlay("ElbowL" if i==0 else "ElbowR",-.23*(1.-weight)-.74*signal_strength-.57*fear-.21*cold)
		overlay("TailL" if i==0 else "TailR",hem,hem*gaze,.15*hem*d)
	if leisure==1 and speed<.1:
		pose("Head",.28)
		pose("ArmL",-.65,0.,.15)
		pose("ElbowL",-1.27)
		pose("ArmR",-.54,0.,-.13)
		pose("ElbowR",-1.19)
	elif leisure==2 and speed<.1:
		# A short warming-hands gesture rather than a looping run.
		pose("Head",.14)
		for side in ["L","R"]:
			pose("Arm"+side,-.45,0.,.08*sin(clock*6.))
			pose("Elbow"+side,-1.39)
	elif leisure==3 and speed<.1:
		pose("Head",-.08,.55*sin(clock*.9+variant))
		pose("Chest",.05,.17*sin(clock*.9+variant))

	if distance<=15. or performance.strength>0. or not performance.pins.is_empty():
		performance.sample(self,clampf(clock-sampled,dt,.1),speed,clock,distance)
	sampled=clock

func overlay(joint,x,y=0.,z=0.):
	var id:int=bones[joint]
	sk.set_bone_pose_rotation(id,sk.get_bone_pose_rotation(id)*Quaternion.from_euler(Vector3(x,y,z)))

func fall_pose(amount,fall,direction):
	# Lower the pelvis as the torso rolls; keep the contact shadow on the street.
	var angle=direction*amount*(.34+1.14*fall)
	sk.set_bone_pose_position(bones.Hips,Vector3(0,lerpf(.94,.15,amount*fall),0))
	pose("Hips",0.,0.,angle)
	pose("Chest",.34*amount,.24*direction*amount)
	pose("Head",-.21*amount)
	for suffix in ["L","R"]:
		var d:=1. if suffix=="L" else -1.
		pose("Arm"+suffix,-.55*amount,0.,d*(.08+.73*amount))
		pose("Elbow"+suffix,-.25-.82*amount)
		pose("Thigh"+suffix,-amount*(.57+d*.25))
		pose("Shin"+suffix,amount*(.88+.34*d))
		pose("Tail"+suffix,-.38*amount)

# Add a spring-driven balance correction on top of the freshly sampled gait.
func balance(tilt:Vector3):
	for joint in ["Chest","Head","ArmL","ArmR","ThighL","ThighR"]:
		var id:int=bones[joint]
		var side=1. if joint.ends_with("L") else -1.
		var rot=Vector3(tilt.z,tilt.x*.33,-tilt.x)
		if joint=="Head":rot*=-.58
		elif joint.begins_with("Arm"):rot=Vector3(-tilt.z,side*tilt.x,side*tilt.length()*1.7)
		elif joint.begins_with("Thigh"):rot*=(-.82 if side*tilt.x>0. else .27)
		sk.set_bone_pose_rotation(id,sk.get_bone_pose_rotation(id)*Quaternion.from_euler(rot))

