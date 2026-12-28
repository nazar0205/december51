extends RefCounted
# Small position-based full-body solver for close impacts. Coordinates are in
# city space. Torso and pelvis use cross-braces so shoulders cannot collapse.
const JOINTS=["Hips","Chest","Head","ArmL","ElbowL","HandL","ArmR","ElbowR","HandR","ThighL","ShinL","FootL","ThighR","ShinR","FootR"]
const RADII=[.16,.19,.13,.115,.084,.067,.115,.084,.067,.119,.09,.08,.119,.09,.08,.125,.061,.061]
const LINKS=[[0,1],[1,2],[2,15],[3,4],[4,5],[6,7],[7,8],[9,10],[10,11],[11,16],[12,13],[13,14],[14,17]]
const BRACES=[[1,3],[1,6],[3,6],[3,2],[6,2],[3,0],[6,0],[0,9],[0,12],[9,12],[9,1],[12,1],[3,9],[6,12],[3,12],[6,9],[0,2]]
var points=PackedVector3Array()
var velocity=PackedVector3Array()
var before=PackedVector3Array()
var lengths=PackedFloat32Array()
var limit=PackedFloat32Array()
var pairs=[]
var query=PhysicsRayQueryParameters3D.new()
var age=0.
var stance=PackedVector3Array()
var active=false
var fall_dir=Vector3.ZERO
var support=0.
var lead=11

func strike(joint,impulse):
	var at=JOINTS.find(joint)
	if at<0 or at>=velocity.size():return
	velocity[at]=(velocity[at]+impulse).limit_length(10.)
	for pair in LINKS:
		if pair[0]==at or pair[1]==at:
			var j=pair[1] if pair[0]==at else pair[0]
			velocity[j]=(velocity[j]+impulse*.27).limit_length(10.)
var actor
var ids=[]
var scale_factor=1.

func start(root,impulse,brace=false):
	active=brace
	actor=root
	var sk=root.sk
	age=0.
	scale_factor=root.height
	points.clear()
	velocity.clear()
	ids.clear()
	for name in JOINTS:
		var id=root.bones[name]
		ids.append(id)
		points.append(sk.to_global(sk.get_bone_global_pose(id).origin))
	points.append(points[2]+Vector3.UP*.135*root.height)
	for i in [11,14]:points.append(points[i]+sk.global_basis.z*.154)
	for i in points.size():
		var carry=clampf(points[i].y,.14,1.3)
		velocity.append(impulse*carry+Vector3.UP*.92*carry)
	before=points.duplicate()
	stance=points.duplicate()
	fall_dir=impulse.slide(Vector3.UP).normalized()
	support=1. if active else 0.
	lead=11 if fall_dir.dot(sk.global_basis.x)>0. else 14
	query.collision_mask=1|32
	pairs.clear()
	lengths.clear()
	limit.clear()
	for pair in LINKS+BRACES:
		var d=points[pair[0]].distance_to(points[pair[1]])
		add_pair(pair,d,d)
	# Limit folding at knees, elbows, ankles and neck, permit torso twist.
	for pair in [[3,5],[6,8],[9,11],[12,14],[1,15],[10,16],[13,17]]:
		var d=points[pair[0]].distance_to(points[pair[1]])
		add_pair(pair,d*.68,d*1.14)
	for pair in [[10,13],[11,14],[4,1],[7,1]]:
		add_pair(pair,.155*root.height,2.)

func add_pair(pair,minimum,maximum):
	pairs.append(pair)
	lengths.append(minimum)
	limit.append(maximum)

func advance(dt):
	age+=dt
	if age>1.85:return
	var space=actor.get_world_3d().direct_space_state
	var base=(points[11]+points[14])*.5
	var offset=(points[0]*.55+points[1]*.45-base).slide(Vector3.UP)
	# Support falls off as the centre of mass goes beyond the planted feet.
	support=minf(support,(1.-smoothstep(.14,.46,offset.length()))*(1.-smoothstep(.16,.54,age)))
	var catch=smoothstep(.04,.23,age)*(1.-smoothstep(.31,.52,age)) if active else 0.
	for i in points.size():
		before[i]=points[i]
		var v=velocity[i]*exp(-dt*.86)+Vector3.DOWN*dt*9.81
		# Compliant pose motors briefly resist collapse, then yield to the
		# distance constraints. Anchor the feet until support is lost.
		if active and age<.55:
			var target=stance[i]
			if i!=11 and i!=14:
				target+=before[0]-stance[0]
			if i==lead:target+=fall_dir*.31*catch+Vector3.UP*.096*catch
			if i==1 or i==2:target-=offset*.56
			v+=((target-points[i])*91.-v*3.5).limit_length(25.)*support*dt
			if i==5 or i==8:
				var hand=points[1]+fall_dir*.43+Vector3.DOWN*.31+actor.sk.global_basis.x*(.26 if i==5 else -.26)
				v+=((hand-points[i])*103.-v*3.).limit_length(32.)*catch*dt
		points[i]+=v*dt
		if v.length_squared()>1. and age<1.1:
			query.from=before[i]
			query.to=points[i]+v.normalized()*RADII[i]
			var contact=space.intersect_ray(query)
			if not contact.is_empty() and contact.collider.has_method("burst") and v.length_squared()>7. and contact.collider.get("kind") in ["crate","barrel","bench","fence"]:
				contact.collider.burst(v)
			if not contact.is_empty() and (absf(contact.normal.y)<.8 or contact.position.y>.024):
				points[i]=contact.position+contact.normal*RADII[i]
	for it in 5:
		for k in pairs.size():
			var a:int=pairs[k][0]
			var b:int=pairs[k][1]
			var vec=points[b]-points[a]
			var d=vec.length()
			if d<.00001:continue
			var shift=vec*(.5*(d-clampf(d,lengths[k],limit[k]))/d)
			points[a]+=shift
			points[b]-=shift
		for i in points.size():
			points[i].y=maxf(points[i].y,RADII[i]*scale_factor)
	for i in points.size():
		var v=((points[i]-before[i])/dt).limit_length(10.)
		if points[i].y<=RADII[i]*scale_factor+.001:v*=exp(-dt*11.)
		velocity[i]=v
	actor.position=Vector3(points[0].x,0.,points[0].z)

func pose(blend):
	var sk:Skeleton3D=actor.sk
	var inverse=sk.global_basis.inverse()
	var origin=sk.to_local(points[0])
	sk.set_bone_pose_position(ids[0],sk.get_bone_pose_position(ids[0]).lerp(origin,blend))
	for pair in LINKS:
		var a=pair[0]
		var b=pair[1]
		var id=ids[a]
		var parent=sk.get_bone_parent(id)
		var parent_basis=Basis.IDENTITY if parent<0 else sk.get_bone_global_pose(parent).basis
		var dir=(parent_basis.inverse()*(inverse*(points[b]-points[a]))).normalized()
		var rest=sk.get_bone_rest(ids[b]).origin.normalized() if b<15 else (Vector3.UP if b==15 else Vector3.BACK)
		if dir.length_squared()<.95:continue
		var rot=Quaternion(rest,dir)
		if a==0 or a==1:
			var right=inverse*((points[9]-points[12]) if a==0 else (points[3]-points[6]))
			var local=(parent_basis.inverse()*right).slide(dir).normalized()
			if local.length_squared()>.95:rot=Quaternion(dir,(rot*Vector3.RIGHT).signed_angle_to(local,dir))*rot
		sk.set_bone_pose_rotation(id,sk.get_bone_pose_rotation(id).slerp(rot,blend))
	for side in ["L","R"]:
		var tail=actor.bones["Tail"+side]
		sk.set_bone_pose_rotation(tail,Quaternion.IDENTITY.slerp(sk.get_bone_pose_rotation(actor.bones["Thigh"+side]),.68))

