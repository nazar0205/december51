extends RefCounted
# Analytic two-link IK. All distances are in skeleton space.
static func align(sk,id,child,to):
	var root=sk.get_bone_global_pose(id)
	var axis=sk.get_bone_global_pose(child).origin-root.origin
	if axis.length_squared()<.000001 or root.origin.distance_squared_to(to)<.000001:return
	var rot=Quaternion(axis.normalized(),(to-root.origin).normalized())
	var parent=sk.get_bone_global_pose(sk.get_bone_parent(id)).basis
	sk.set_bone_pose_rotation(id,(parent.inverse()*Basis(rot)*root.basis).orthonormalized().get_rotation_quaternion())

static func solve(r,side,world,weight,leg=false):
	if weight<=0.:return
	var sk=r.sk
	var i=r.bones[("Thigh" if leg else "Arm")+side]
	var j=r.bones[("Shin" if leg else "Elbow")+side]
	var k=r.bones[("Foot" if leg else "Hand")+side]
	var u=sk.get_bone_pose_rotation(i)
	var v=sk.get_bone_pose_rotation(j)
	var base=sk.get_bone_global_pose(i).origin
	var delta=sk.to_local(world)-base
	if delta.length_squared()<.000001:return
	var a=sk.get_bone_rest(j).origin.length()
	var b=sk.get_bone_rest(k).origin.length()
	var length=clampf(delta.length(),absf(a-b)+.002,a+b-.001)
	var axis=delta.normalized()
	var pole=Vector3.BACK if leg else Vector3(.65 if side=="L" else -.65,-1.,-.4)
	var bend=pole.slide(axis).normalized()
	var along=(a*a-b*b+length*length)/(2.*length)
	align(sk,i,j,base+axis*along+bend*sqrt(maxf(0.,a*a-along*along)))
	align(sk,j,k,base+axis*length)
	sk.set_bone_pose_rotation(i,u.slerp(sk.get_bone_pose_rotation(i),weight))
	sk.set_bone_pose_rotation(j,v.slerp(sk.get_bone_pose_rotation(j),weight))

var state=""
var strength=0.
var previous=0.
var stopping=0.
var pins={}
var ground_probe=PhysicsRayQueryParameters3D.new()
var cup
var ember
func prop(r,smoking):
	var link=r
	var obj=MeshInstance3D.new()
	obj.mesh=CylinderMesh.new()
	obj.mesh.radial_segments=10
	obj.mesh.height=.103
	obj.mesh.top_radius=.005 if smoking else .041
	obj.mesh.bottom_radius=.005 if smoking else .032
	obj.position=Vector3.ZERO
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color("f7ede1") if smoking else Color("973f2a")
	obj.material_override=mat
	link.add_child(obj)
	return obj

func sample(r,dt,speed,clock,distance):
	if cup and state!="drink":cup.hide()
	if ember and state!="smoke":ember.hide()
	if distance>15.:
		if cup:cup.hide()
		if ember:ember.hide()
		pins.clear()
		strength=0.
		previous=speed
		return
	var t=clock+r.variant*1.41
	stopping=maxf(stopping-dt*3.,clampf((previous-speed)*.65,0.,1.))
	previous=speed
	var desired=r.activity
	if r.fear>.1:desired="duck"
	elif r.speaking>.1 and desired=="":desired="talk"
	elif speed<.09 and desired=="" and r.leisure==0:
		desired=["collar","warm","scan","smoke","drink"][posmod(int(t/4.)+r.variant,5)]
	if state!=desired:
		strength=move_toward(strength,0.,dt*6.)
		if strength<=0.:state=desired
	else:strength=move_toward(strength,1.,dt*4.)
	var w=smoothstep(0.,1.,strength)
	if cup:cup.visible=state=="drink" and w>.15
	if ember:ember.visible=state=="smoke" and w>.15
	var beat=sin(t*4.6)
	var lift=.5+.5*sin(t*2.35)
	r.overlay("Chest",.018*sin(t*2.)-.18*stopping,.12*r.gaze,.035*(1.-r.weight)*sin(t*1.4))
	r.overlay("Head",.09*stopping,.14*r.gaze)
	match state:
		"scan":r.overlay("Head",-.08*w,.53*sin(t)*w)
		"inspect","push":
			r.overlay("Chest",(.3+.19*lift)*w,.15*beat*w)
			r.overlay("ArmR",(-.98-.32*lift)*w)
			r.overlay("Head",.28*w)
		"talk","argue":
			var power=w*(1.34 if state=="argue" else .76)
			r.overlay("Chest",.12*lift*power,.18*beat*power)
			r.overlay("ArmR",-(.71+.28*beat)*power,0.,-.25*power)
			r.overlay("ElbowR",-(.5-.32*beat)*power)
		"warm","collar","drink","smoke":
			var both=state in ["warm","collar"]
			var h=.15*sin(12.*t) if state=="warm" else 0.
			r.overlay("Head",w*(.19+h*.24 if both else -.18*lift))
			for side in ["R","L"]:
				if side=="L" and not both:continue
				var d=-1. if side=="L" else 1.
				var goal=Vector3(d*(.082 if state=="warm" else .118-.058*lift),1.37+d*h*.25 if both else 1.05+.46*lift,-.332 if both else -.39+.166*lift)
				solve(r,side,r.to_global(goal*r.height),w)
			if state=="drink" and w>.15:
				if not cup:cup=prop(r,false)
				cup.show()
				cup.global_transform=Transform3D(r.global_basis*Basis(Vector3.RIGHT,.72*lift),r.sk.to_global(r.sk.get_bone_global_pose(r.bones.HandR).origin)+r.global_basis*Vector3(-.052,.065,-.028))
			if state=="smoke" and w>.15:
				if not ember:ember=prop(r,true)
				ember.show()
				ember.global_transform=Transform3D(r.global_basis*Basis(Vector3.RIGHT,1.4),r.sk.to_global(r.sk.get_bone_global_pose(r.bones.HandR).origin)+r.global_basis*Vector3(-.035,.068,-.067))
		"duck","slip":
			r.overlay("Chest",(.27 if state=="duck" else -.24)*w,0.,.17*w*beat)
			for side in ["R","L"]:
				r.overlay("Arm"+side,-.42*w,0.,w*(.8 if state=="slip" else .32)*(1. if side=="L" else -1.))
				r.overlay("Elbow"+side,-.47*w)
	if distance>4.7 or speed>2. or r.fear>.1:
		pins.clear()
		return
	# Plant each ankle during stance only. Release it before swing or a large correction.
	for side in ["R","L"]:
		var phase=fposmod(r.phase+(.5 if side=="R" else 0.),1.)
		if speed>.1 and phase>.44:
			pins.erase(side)
			continue
		var ankle=r.sk.to_global(r.sk.get_bone_global_pose(r.bones["Foot"+side]).origin)
		if not pins.has(side) or ankle.distance_squared_to(pins[side])>.0729:
			var ray=ground_probe
			ray.from=ankle+Vector3.UP*.27
			ray.to=ankle-Vector3.UP*.39
			ray.collision_mask=33
			var hit=r.get_world_3d().direct_space_state.intersect_ray(ray)
			if hit.is_empty():continue
			pins[side]=Vector3(ankle.x,hit.position.y+.096*r.height,ankle.z)
		solve(r,side,pins[side],.7 if speed<.1 else .68*sin(PI*phase/.44),true)
