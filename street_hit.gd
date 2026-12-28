extends StaticBody3D
# A broken fixture remains broken until this street is unloaded.
signal flooded(hydrant)
var water=false
var broken=false
var cap
var pool
var elapsed=0.
var jet
var column
var mist
var hiss

func _ready():
	set_process(broken and water)

func setup(is_water):
	water=is_water
	process_mode=Node.PROCESS_MODE_PAUSABLE
	var col=CollisionShape3D.new()
	col.name="Hitbox"
	col.shape=BoxShape3D.new()
	col.shape.size=Vector3(.43,.965,.43) if water else Vector3(.56,1.34,.62)
	col.position.y=col.shape.size.y*.5
	add_child(col)
	if water:
		cap=MeshInstance3D.new()
		cap.mesh=SphereMesh.new()
		cap.scale=Vector3(.44,.33,.44)
		cap.position.y=.80
		var m=StandardMaterial3D.new()
		m.albedo_color=Color("982a22")
		cap.material_override=m
		add_child(cap)

func spray(count,speed,spread_deg,height,thickness):
	var fx=CPUParticles3D.new()
	fx.emitting=false
	fx.position.y=height
	fx.amount=count
	fx.direction=Vector3.UP
	fx.spread=spread_deg
	fx.gravity=Vector3(.52,-9.81,0)
	fx.lifetime=2.18
	fx.initial_velocity_min=speed*.74
	fx.initial_velocity_max=speed
	if water:
		fx.mesh=QuadMesh.new()
		fx.mesh.size=Vector2(thickness,thickness*2.45)
	else:
		fx.mesh=BoxMesh.new()
	fx.particle_flag_align_y=true
	fx.scale_amount_min=.46
	fx.scale_amount_max=1.13
	fx.cast_shadow=0
	var mat=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo=true
	mat.albedo_color=Color(.55,.82,1.,.72)
	mat.emission_enabled=true
	mat.emission=Color(.07,.105,.12)
	if water:
		mat.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
		mat.billboard_keep_scale=true
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color=Color(.81,.93,1.,.84)
		var drop=GradientTexture2D.new()
		drop.width=32
		drop.height=64
		drop.fill=GradientTexture2D.FILL_RADIAL
		drop.fill_from=Vector2(.5,.5)
		drop.fill_to=Vector2(1.,.5)
		drop.gradient=Gradient.new()
		drop.gradient.set_color(0,Color.WHITE)
		drop.gradient.set_color(1,Color(1,1,1,0))
		mat.albedo_texture=drop
	mat.roughness=.1
	fx.mesh.material=mat
	var ramp=Gradient.new()
	ramp.set_color(0,Color.WHITE)
	ramp.add_point(.67,Color(.94,1.,1.,.56))
	ramp.set_color(1,Color(1,1,1,0))
	fx.color_ramp=ramp
	add_child(fx)
	fx.emitting=true
	return fx

func water_sound():
	var clip=AudioStreamWAV.new()
	clip.mix_rate=16000
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	var bytes=PackedByteArray()
	bytes.resize(32000)
	var rng=RandomNumberGenerator.new()
	rng.seed=1951
	var low=0.
	for i in 16000:
		var noise=rng.randf_range(-1.,1.)
		low=lerpf(low,noise,.21)
		bytes.encode_s16(i*2,int(10500*low+1900*noise))
	clip.data=bytes
	clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
	clip.loop_end=16000
	hiss=AudioStreamPlayer3D.new()
	hiss.stream=clip
	hiss.unit_size=3.
	hiss.max_distance=25.
	hiss.volume_db=-5.
	add_child(hiss)
	hiss.play()

func burst(dir):
	if broken:return false
	broken=true
	if not water:
		var paper=spray(26,5.1,66.,1.16,.082)
		paper.mesh.size=Vector3(.19,.012,.12)
		paper.mesh.material.albedo_color=Color("fff0cf")
		paper.gravity=Vector3(dir.x*1.1,-5.,dir.z*1.1)
		paper.particle_flag_align_y=false
		paper.angular_velocity_min=-370.
		paper.angular_velocity_max=370.
		paper.direction=(Vector3.UP+dir.slide(Vector3.UP)*.49).normalized()
		paper.one_shot=true
		paper.explosiveness=.98
		paper.finished.connect(paper.queue_free)
		paper.restart()
		return true
	$Hitbox.shape.size.y=.74
	$Hitbox.position.y=.37
	column=MeshInstance3D.new()
	column.cast_shadow=0
	var stream=CylinderMesh.new()
	stream.top_radius=.21
	stream.bottom_radius=.064
	stream.height=1.
	stream.rings=25
	stream.radial_segments=12
	stream.cap_top=false
	stream.cap_bottom=false
	var water_mat=ShaderMaterial.new()
	water_mat.shader=preload("res://fountain.gdshader")
	stream.material=water_mat
	column.mesh=stream
	column.position.y=.69
	add_child(column)
	jet=spray(440,9.25,6.3,.68,.063)
	mist=spray(180,4.7,36.,.73,.035)
	pool=MeshInstance3D.new()
	pool.mesh=CylinderMesh.new()
	pool.mesh.height=.008
	pool.mesh.radial_segments=40
	pool.position.y=.024
	pool.scale=Vector3(.1,1,.1)
	pool.cast_shadow=0
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(.09,.19,.25,.56)
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness=.054
	mat.metallic=.42
	pool.material_override=mat
	add_child(pool)
	flooded.emit(self)
	if DisplayServer.get_name()!="headless":water_sound()
	set_process(true)
	return true

func _process(dt):
	elapsed+=dt
	var t=minf(elapsed,1.18)
	cap.position=Vector3(-signf(position.x)*t*.79,maxf(.16,.80+5.1*t-4.905*t*t),t*.54)
	cap.rotation.z=t*9.
	var size=1.-exp(-elapsed*.4)
	pool.scale=Vector3(.1+2.88*size,1.,.1+3.74*size)
	var force=1.-smoothstep(10.,19.,elapsed)
	var height=minf(3.88,elapsed*8.6)*force*force*(1.+.04*sin(15.*elapsed))
	column.visible=height>.035
	column.scale.y=maxf(.01,height)
	column.position.y=.69+height*.5
	column.mesh.material.set_shader_parameter("phase",elapsed)
	jet.initial_velocity_min=6.8*force
	jet.initial_velocity_max=9.25*force
	mist.initial_velocity_min=3.4*force
	mist.initial_velocity_max=4.7*force
	if hiss:hiss.volume_db=-5.-35.*(1.-force)
	if elapsed>19.:
		jet.emitting=false
		mist.emitting=false
		if hiss:hiss.stop()
		if elapsed>22.:
			column.queue_free()
			jet.queue_free()
			mist.queue_free()
			set_process(false)
