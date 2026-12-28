extends RefCounted

# Targets are in skeleton space. +Z points along Arthur's actual heading.
var sk:Skeleton3D
var legs=[]
var goals=[]
var bases=[]
var hips:int
var chest:int
var head:int
var probe=PhysicsRayQueryParameters3D.new()
var clock=0.
var still=0.
var lean=0.
var yaw_lag=0.
var pivot_phase=0.
var pivot_weight=0.
var hem=[0.,0.]
var hem_rate=[0.,0.]
var planted=[false,false]
var anchors=[Vector3.ZERO,Vector3.ZERO]
var normals=[Vector3.UP,Vector3.UP]
var contact_point=Vector3.ZERO
var contact_side=-1
var pelvis_height=.95
var pelvis_rate=0.
var last_speed=0.
var inertia=0.
var cold=0.

func _init(skeleton):
	sk=skeleton
	hips=sk.find_bone("Hips")
	chest=sk.find_bone("Chest")
	head=sk.find_bone("Head")
	probe.collision_mask=1
	for suffix in ["L","R"]:
		var ids=[]
		for name in ["Thigh","Shin","Foot","Tail","Arm","Elbow","Hand"]:
			ids.append(sk.find_bone(name+suffix))
		legs.append(ids)

func rotate(id,angles):
	sk.set_bone_pose_rotation(id,sk.get_bone_pose_rotation(id)*Quaternion.from_euler(angles))

func align_link(id,child,target):
	var pose=sk.get_bone_global_pose(id)
	var axis=sk.get_bone_global_pose(child).origin-pose.origin
	var q=Quaternion(axis.normalized(),(target-pose.origin).normalized())
	var parent=sk.get_bone_global_pose(sk.get_bone_parent(id)).basis
	sk.set_bone_pose_rotation(id,(parent.inverse()*Basis(q)*pose.basis).orthonormalized().get_rotation_quaternion())

func solve(ids,ankle,sole_basis,d):
	var hip=sk.get_bone_global_pose(ids[0]).origin
	var a=sk.get_bone_rest(ids[1]).origin.length()
	var b=sk.get_bone_rest(ids[2]).origin.length()
	var axis=(ankle-hip).normalized()
	var length=clampf(ankle.distance_to(hip),.36,a+b-.0004)
	var along=(a*a-b*b+length*length)/(2.*length)
	var pole=Vector3(.09*d,0,1).slide(axis).normalized()
	var knee=hip+axis*along+pole*sqrt(maxf(0.,a*a-along*along))
	align_link(ids[0],ids[1],knee)
	align_link(ids[1],ids[2],hip+axis*length)
	var parent=sk.get_bone_global_pose(ids[1]).basis
	sk.set_bone_pose_rotation(ids[2],(parent.inverse()*sole_basis).orthonormalized().get_rotation_quaternion())

func apply(dt,cycle,speed,stride,turn,grounded,hit):
	clock+=dt
	contact_side=-1
	var moving=smoothstep(.03,.91,speed)
	var run=smoothstep(3.,6.,speed)
	var sprint=smoothstep(6.,7.4,speed)
	var spin=clampf(turn/9.,-1.,1.)
	pivot_phase=fposmod(pivot_phase+absf(turn)*dt*2.,TAU)
	pivot_weight=move_toward(pivot_weight,smoothstep(.35,5.,absf(turn))*(1.-moving),dt*10.)
	var blend=1.-exp(-12.*dt)
	yaw_lag=lerpf(yaw_lag,spin,blend)
	lean=lerpf(lean,spin*moving,blend)
	inertia=lerpf(inertia,clampf((speed-last_speed)/maxf(dt,.001)/36.,-1.,1.),blend)
	last_speed=speed
	still=still+dt if speed<.08 and absf(turn)<.2 else 0.
	cold=smoothstep(5.,6.,still)*pow(maxf(0.,cos(still*1.41-2.1)),4.)
	var breath=sin(clock*2.08)
	var tremor=cold*sin(clock*34.)
	var quiet=1.-moving
	rotate(chest,Vector3(.068*sprint+.062*inertia+.047*cold+.01*tremor,.15*yaw_lag,.12*lean+.011*tremor))
	rotate(head,Vector3(-.043*inertia-.038*cold,.16*yaw_lag+quiet*.126*sin(clock*.81),-.054*lean))
	var rib=sk.get_bone_rest(chest).origin
	sk.set_bone_pose_position(chest,rib+Vector3.UP*(.004*breath+.007*cold))
	var pose=sk.get_bone_pose_position(hips)
	rotate(hips,Vector3(0.,-.073*yaw_lag,.025*pivot_weight*cos(pivot_phase)))
	pose.x+=.022*pivot_weight*cos(pivot_phase)
	pose.x+=.011*quiet*sin(.92*clock)
	var support_shift=.011*sin(TAU*(cycle+.06))*moving*(1.-run*.46)
	pose.x+=support_shift
	rotate(chest,Vector3(0.,-.032*moving*sin(TAU*cycle),-support_shift*1.6))
	var stance=lerpf(.415,.317,smoothstep(1.35,3.,speed))
	stance=lerpf(stance,.224,run)-.043*sprint
	var extent=stride*stance*moving
	goals.clear()
	bases.clear()
	var xf=sk.global_transform
	var inv=xf.affine_inverse()
	var space=sk.get_world_3d().direct_space_state
	var base_height=.95-moving*(.04+.027*run)
	var procedural_y=base_height-moving*(.021+.006*run)*cos(TAU*2.*(cycle+.06*(1.-run)))-.016*pivot_weight
	pose.y=lerpf(procedural_y,pose.y,moving*.42)
	for i in 2:
		var ids=legs[i]
		var side=1.-2.*i
		var u=fposmod(cycle+.5*i,1.)
		var swing=clampf((u-stance)/(1.-stance),0.,1.)
		var lift=sin(PI*swing)
		var arc=lift
		# Match -ground velocity on both sides of contact, then recover in mid-swing.
		var edge=minf(swing,1.-swing)
		var recovery=smoothstep(.068,.932,swing)
		var z=extent*(1.-2.*u/stance) if u<stance else extent*(2.*recovery-1.)
		var roll_distance=2.*stride*moving*(1.-stance)*edge*(1.-smoothstep(.064,.16,edge))
		z+=roll_distance*signf(swing-.5)
		var pivot=pivot_weight
		var x=side*(.113-.025*moving+.032*lift*lift*moving)
		# Retain the planted solver and terrain probes. Follow the authored ankle in recovery.
		var recovery_pose=sk.get_bone_global_pose(ids[2])
		var recovery_mix=.72*moving*smoothstep(.04,.31,swing)*(1.-smoothstep(.72,.97,swing))
		var step_up=lerpf((.14+.121*run+.032*sprint)*moving*arc,maxf(0.,recovery_pose.origin.y-.09),recovery_mix*.76)
		z=lerpf(z,recovery_pose.origin.z,recovery_mix*.53)
		step_up+=.064*pivot*maxf(0.,side*sin(pivot_phase))
		z+=side*.102*yaw_lag*quiet*cos(pivot_phase)
		var target=xf*Vector3(x,0,z)
		var support=grounded and (u<stance or step_up<.025) and moving>.65 and absf(turn)<1.55
		if support and planted[i] and target.distance_squared_to(anchors[i])<.0121:
			target=anchors[i]
		elif support:
			anchors[i]=target
		planted[i]=support
		probe.from=target+Vector3.UP*.29
		probe.to=target-Vector3.UP*.32
		var floor_hit=space.intersect_ray(probe) if grounded else {}
		var normal=Vector3.UP
		if floor_hit and floor_hit.normal.y>.65:
			target.y=clampf(floor_hit.position.y,xf.origin.y-.16,xf.origin.y+.16)
			normal=floor_hit.normal
		normals[i]=normals[i].lerp(normal,1.-exp(-30.*dt)).normalized()
		var pitch=moving*arc*(.21+.41*run)*(.54+cos(PI*swing))
		pitch=lerpf(pitch,recovery_pose.basis.get_euler().x,recovery_mix*.64)
		# Use the cross product explicitly. At ramp seams the normal can
		# be almost vertical, making the shortest-arc quaternion ill-conditioned.
		var local_up=(inv.basis*normals[i]).normalized()
		var hinge=Vector3.UP.cross(local_up)
		var basis=Basis(Vector3.RIGHT,pitch)
		if hinge.length_squared()>.00000001:
			basis=Basis(hinge.normalized(),atan2(hinge.length(),local_up.y))*basis
		# Rotate about the contact patch as the heel rolls forward.
		var goal=inv*target+Vector3.UP*step_up+basis.y*.09
		goal.z-=.001*sin(pitch)+.068*(cos(pitch)-1.)
		goals.append(goal)
		bases.append(basis)
		var offset=sk.get_bone_global_pose(ids[0]).origin-sk.get_bone_pose_position(hips)
		var horizontal=(pose+offset-goal).slide(Vector3.UP).length_squared()
		var ceiling=goal.y-offset.y+sqrt(maxf(.45,.862*.862-horizontal))
		pose.y=minf(pose.y,ceiling)-.012*pow(maxf(0.,1.-absf(ceiling-pose.y)/.048),2)
		if hit and grounded and i==int(cycle>=.5) and speed>.12:
			contact_side=i
			contact_point=target+xf.basis*basis.z*.068
		rotate(ids[4],Vector3(-.05*cold-.04*sprint,0,side*(.021*breath+.017*tremor)))
		rotate(ids[5],Vector3(-.29*cold-.16*sprint,0,0))
		rotate(ids[6],Vector3(-.045*run,.06*side*yaw_lag,.021*tremor))
	# Critically damp the shared pelvis target, avoiding a snap as support switches.
	var omega=34.
	var decay=exp(-omega*dt)
	var error=pelvis_height-pose.y
	var change=(pelvis_rate+omega*error)*dt
	pelvis_height=pose.y+(error+change)*decay
	pelvis_rate=(pelvis_rate-omega*change)*decay
	pose.y=minf(pelvis_height,pose.y+.003)
	sk.set_bone_pose_position(hips,pose)
	for i in 2:
		var ids=legs[i]
		var side=1.-2.*i
		solve(ids,goals[i],bases[i],side)
		# Damped hem motion responds separately to the two thighs and to braking.
		var desired=clampf(-goals[i].z*.97+.11*run-.09*inertia,-.61,.62)
		hem_rate[i]+=dt*(210.*(desired-hem[i])-23.*hem_rate[i])
		hem[i]=clampf(hem[i]+dt*hem_rate[i],-.66,.66)
		var follow=lerpf(.63*desired+.37*hem[i],sk.get_bone_pose_rotation(ids[3]).get_euler().x,moving*.48)
		sk.set_bone_pose_rotation(ids[3],Quaternion.from_euler(Vector3(follow,-.13*yaw_lag,.036*side*moving-.075*lean)))

