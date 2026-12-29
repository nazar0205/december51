extends Node3D
var snow=CPUParticles3D.new()
var gpu=GPUParticles3D.new()
var flurry=ShaderMaterial.new()
var use_gpu=false
var tier=1
var sun=DirectionalLight3D.new()

func _ready():
	var sky=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	sky_mat.shader=preload("res://ashford_sky.gdshader")
	if ResourceLoader.exists("res://sky123.res"):
		sky_mat.set_shader_parameter("radiance_map",load("res://sky123.res"))
		sky_mat.set_shader_parameter("baked",true)
	sky_mat.set_shader_parameter("panorama",preload("res://skyline.jpg"))
	env.sky=Sky.new()
	env.sky.radiance_size=Sky.RADIANCE_SIZE_64
	env.sky.sky_material=sky_mat
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("8aa2c8")
	env.ambient_light_energy=.56
	env.fog_enabled=true
	env.fog_sky_affect=.27
	env.fog_density=.015
	env.fog_light_color=Color("475674")
	sky.environment=env
	add_child(sky)
	add_child(sun)
	sun.rotation_degrees=Vector3(-18,33,0)
	sun.light_energy=.38
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance=25
	sun.shadow_blur=2.05
	sun.shadow_normal_bias=.72
	sun.shadow_bias=.039
	snow.emitting=false
	snow.mesh=QuadMesh.new()
	snow.mesh.size=Vector2(.021,.029)
	snow.scale_amount_min=.38
	snow.scale_amount_max=1.28
	snow.angular_velocity_min=-130
	snow.angular_velocity_max=130
	var mat=StandardMaterial3D.new()
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color=Color("aabacc")
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var flakes=GradientTexture2D.new()
	flakes.width=32
	flakes.height=32
	flakes.fill=GradientTexture2D.FILL_RADIAL
	flakes.fill_from=Vector2(.5,.5)
	flakes.fill_to=Vector2(1.,.5)
	flakes.gradient=Gradient.new()
	flakes.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	mat.albedo_texture=flakes
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	snow.mesh.material=mat
	snow.cast_shadow=0
	snow.amount=900
	snow.lifetime=5
	snow.preprocess=4
	snow.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents=Vector3(10,2,12)
	snow.gravity=Vector3(.31,-.39,.08)
	snow.direction=Vector3.DOWN
	snow.initial_velocity_min=.9
	snow.initial_velocity_max=1.5
	add_child(snow)
	if DisplayServer.get_name()!="headless" and RenderingServer.get_current_rendering_method()=="mobile":
		gpu.emitting=false
		gpu.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gpu.fixed_fps=30
		gpu.lifetime=3600.
		gpu.explosiveness=1.
		gpu.local_coords=false
		gpu.visibility_aabb=AABB(Vector3(-12,-5,-13),Vector3(24,10,26))
		var quad=snow.mesh.duplicate()
		quad.material=mat.duplicate()
		quad.material.vertex_color_use_as_albedo=true
		quad.material.billboard_keep_scale=true
		gpu.draw_pass_1=quad
		flurry.shader=preload("res://flurry123.gdshader")
		gpu.process_material=flurry
	gpu.emitting=false
	add_child(gpu)

func quality(level:int,setting:int,grade:int):
	tier=level
	flakes_enabled=setting>0
	use_gpu=gpu.process_material!=null and tier>0
	var count=[300,510,720,980][tier] if setting==2 else [180,300,410,510][tier]
	if use_gpu:
		snow.emitting=false
		snow.visible=false
		if gpu.amount!=count*2:gpu.amount=count*2
	else:
		gpu.emitting=false
		gpu.visible=false
		snow.visible=true
		if snow.amount!=count:snow.amount=count
	var env=get_child(0).environment
	env.fog_aerial_perspective=[.0,.07,.17,.22][tier]
	# Per-channel toe and shoulder. Keep true blacks and preserve white signs.
	var lut=GradientTexture1D.new()
	lut.width=256
	lut.gradient=Gradient.new()
	lut.gradient.offsets=PackedFloat32Array([0.,.16,.46,.74,1.])
	var shadows=[Color(.118,.151,.20),Color(.14,.155,.181),Color(.165,.15,.142)][grade]
	var lights=[Color(.721,.757,.799),Color(.778,.752,.718),Color(.816,.757,.69)][grade]
	lut.gradient.colors=PackedColorArray([Color.BLACK,shadows,Color(.46,.463,.469),lights,Color.WHITE])
	env.adjustment_color_correction=lut if tier>=1 else null
	env.glow_enabled=tier>=2 and RenderingServer.get_current_rendering_method()=="mobile"
	env.glow_intensity=.36 if tier==3 else .235
	env.glow_hdr_threshold=1.13
	env.glow_hdr_scale=1.38
	for index in 7:env.set_glow_level(index,0.)
	env.set_glow_level(2,.76)
	if tier==3:env.set_glow_level(4,.41)
	env.glow_bloom=.022 if tier==3 else .009
	sun.shadow_blur=[1.,1.26,1.68,2.1][tier]
	if RenderingServer.get_current_rendering_method()=="mobile" and DisplayServer.get_name()!="headless":
		RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD,RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW,RenderingServer.SHADOW_QUALITY_SOFT_LOW,RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][tier])

func follow(at:Vector3,inside:bool):
	if use_gpu:gpu.position=at+Vector3(0,3.8,0)
	else:snow.position=at+Vector3(0,6,-1)
	if inside:
		if gpu.visible:gpu.visible=false
		if snow.emitting:snow.emitting=false
		if gpu.emitting:gpu.emitting=false


var calendar=preload("res://almanac.gd").new()
var tick=0.
var city_lit=-1.
var color_filter=Color.WHITE
var flakes_enabled=true
var previous_auto=true
var sky_mat=ShaderMaterial.new()
var last_phase=Vector3(-1.,-1.,-1.)
var last_solar=Vector3.ZERO
var last_drift=-1.

func sync_world(scene,dt):
	tick+=dt
	if tick<.15 and dt>0.:return
	calendar.advance(tick)
	tick=0.
	var c=calendar
	var day=c.daylight
	var fog=c.weather.y
	var twilight=c.twilight
	var env=get_child(0).environment
	sun.rotation_degrees=c.sun_angle
	sun.light_energy=(.18+day*.984+.33*twilight)*(1.-.65*c.weather.w)
	sun.light_color=color_filter*Color("bbd1ff").lerp(Color("fff1d2"),day).lerp(Color("ffa96c"),twilight*.72)
	env.ambient_light_color=Color("849fc8").lerp(Color("bdd2e5"),day)
	env.ambient_light_energy=.345+day*.194+fog*.065
	var target=[.82,1.,1.24][scene.setting("Экспозиция")]*(1.09-.155*day+.064*twilight)
	env.tonemap_exposure=lerpf(env.tonemap_exposure,target,1.-exp(-dt*11.))
	env.adjustment_enabled=true
	env.adjustment_contrast=1.045+.038*day
	env.adjustment_saturation=.91+.068*twilight-.04*fog
	env.fog_density=lerpf(.0058+.048*fog,.0072+.049*fog,smoothstep(.35,.85,fog))
	env.fog_height=1.85
	env.fog_height_density=.012+.029*fog
	env.fog_sun_scatter=.09+.26*twilight
	env.fog_light_color=Color("172331").lerp(Color("899dab"),day).lerp(Color("a68477"),twilight*.42)
	env.fog_sky_affect=.16+fog*.65
	# Do not invalidate the sky radiance on subpixel cloud movement.
	var phase=Vector3(day,twilight,c.weather.w)
	var solar=sun.basis.z
	var drift=fposmod(c.elapsed*.00045,1.)
	if dt<=0. or dt>=1. or phase.distance_squared_to(last_phase)>.000009 or solar.distance_squared_to(last_solar)>.000025 or absf(drift-last_drift)>.0007:
		last_phase=phase
		last_solar=solar
		last_drift=drift
		sky_mat.set_shader_parameter("phase",phase)
		sky_mat.set_shader_parameter("solar",solar)
		sky_mat.set_shader_parameter("drift",drift)
	var falling=flakes_enabled and c.weather.x>.045 and not scene.life.inside
	if use_gpu:
		flurry.set_shader_parameter("wind",c.wind)
		flurry.set_shader_parameter("snowfall",c.weather.x)
		gpu.draw_pass_1.material.albedo_color=Color(.84,.9,1.,clampf(c.weather.x*1.6,0.,.91))
		if falling!=gpu.emitting:
			if falling:gpu.restart()
			gpu.emitting=falling
		gpu.visible=falling
	else:
		snow.visible=falling
		if falling!=snow.emitting:snow.emitting=falling
		snow.gravity=c.wind
		snow.scale_amount_min=.16+.43*c.weather.x
		snow.scale_amount_max=.45+1.18*c.weather.x
		snow.mesh.material.albedo_color=Color(.83,.88,.97,clampf(c.weather.x*1.6,0.,1.))
	if absf(city_lit-c.lamps)>.012 or (city_lit!=c.lamps and c.lamps in [0.,1.]):
		city_lit=c.lamps
		scene.street.illumination(city_lit)
	var auto_light=c.lamps>.42
	if previous_auto!=auto_light:
		previous_auto=auto_light
		scene.driving.car.lights=auto_light
		scene.driving.car.update_lights()
	scene.driving.car.dynamics.storm=c.storm
	scene.city.set("daylight",day)
	scene.city.set("storm",c.storm)
	scene.city.traffic.set("daylight",day)
	scene.city.traffic.set("storm",c.storm)
	scene.sound.mix_weather(day,c.storm)
