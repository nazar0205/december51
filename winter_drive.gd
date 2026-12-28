extends Node3D
const POOL=128
var exhaust
var spray=[]
var tracks=MultiMesh.new()
var index=0
var count=0
var opacity=PackedFloat32Array()
var last=[]
var road
var beam_on=false
var tier=2
var last_stamp=Vector3.INF

func cloud(where,smoke):
	var fx=CPUParticles3D.new()
	fx.local_coords=false
	fx.position=where
	fx.emitting=false
	fx.amount=16 if smoke else 11
	fx.lifetime=1.38 if smoke else .47
	fx.direction=Vector3(0,.19,1)
	fx.gravity=Vector3(.06,.32,.14) if smoke else Vector3(0,-8.5,0)
	fx.spread=19. if smoke else 44.
	fx.initial_velocity_min=.34 if smoke else 1.2
	fx.initial_velocity_max=1.12 if smoke else 3.8
	fx.scale_amount_min=.074 if smoke else .012
	fx.scale_amount_max=.22 if smoke else .041
	fx.mesh=SphereMesh.new()
	fx.mesh.radial_segments=6
	fx.mesh.rings=3
	fx.cast_shadow=0
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(.87,.91,.98,.097 if smoke else .89)
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	fx.mesh.material=mat
	var fade=Gradient.new()
	fade.set_color(1,Color(1,1,1,0))
	fx.color_ramp=fade
	add_child(fx)
	return fx

func setup(street):
	road=street.materials["66788c"]
	exhaust=cloud(Vector3(-.57,.31,2.4),true)
	for s in [-1,1]:spray.append(cloud(Vector3(.86*s,.14,1.8),false))
	var plane=PlaneMesh.new()
	plane.size=Vector2.ONE
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness=.36
	plane.material=mat
	tracks.mesh=plane
	tracks.transform_format=MultiMesh.TRANSFORM_3D
	tracks.use_colors=true
	tracks.instance_count=POOL
	opacity.resize(POOL)
	tracks.visible_instance_count=0
	var group=MultiMeshInstance3D.new()
	group.multimesh=tracks
	group.cast_shadow=0
	street.add_child(group)

func stamp(a,b,color):
	var length=a.distance_to(b)
	if length<.01 or length>1.65:return
	var orientation=Basis.looking_at((b-a).normalized()).scaled_local(Vector3(.215,1.,length+.016))
	tracks.set_instance_transform(index,Transform3D(orientation,(a+b)*.5))
	tracks.set_instance_color(index,color)
	opacity[index]=color.a
	index=(index+1)%POOL
	count=mini(POOL,count+1)
	tracks.visible_instance_count=count

func update(car):
	exhaust.emitting=car.occupied and car.dynamics.powered and tier>0
	var active=car.lights and car.occupied
	if active or beam_on:
		road.set_shader_parameter("sedan",Vector4(car.position.x,car.position.z,-car.basis.z.x,-car.basis.z.z) if active else Vector4.ZERO)
	beam_on=active
	var sliding=car.dynamics.slip>.18 or car.dynamics.mu<.49
	for fx in spray:fx.emitting=tier>0 and car.occupied and car.velocity.length_squared()>12. and sliding
	if not car.occupied:
		last.clear()
		return
	if car.position.distance_squared_to(last_stamp)<.16:return
	last_stamp=car.position
	var next=[]
	for i in 2:
		var at=car.to_global(Vector3(.86 if i else -.86,.022,1.51))
		if last.size()==2:stamp(last[i],at,Color(.11,.12,.15,.46 if sliding else .19))
		next.append(at)
	last=next

func bury(amount):
	for i in count:
		if opacity[i]<=0.:continue
		opacity[i]=maxf(0.,opacity[i]-amount*.36)
		tracks.set_instance_color(i,Color(.11,.12,.15,opacity[i]))
