extends Node3D
var snow=CPUParticles3D.new()
var sun=DirectionalLight3D.new()

func _ready():
	var sky=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	sky_mat.shader=preload("res://ashford_sky.gdshader")
	sky_mat.set_shader_parameter("panorama",preload("res://skyline.jpg"))
	env.sky=Sky.new()
	env.sky.radiance_size=Sky.RADIANCE_SIZE_64
	env.sky.sky_material=sky_mat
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

var calendar=preload("res://almanac.gd").new()
var tick=0.
var city_lit=-1.
var color_filter=Color.WHITE
var flakes_enabled=true
var previous_auto=true
var sky_mat=ShaderMaterial.new()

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
	sun.light_energy=(.11+day*1.12+.14*twilight)*(1.-.65*c.weather.w)
	sun.light_color=color_filter*Color("99bbff").lerp(Color("fff7e2"),day).lerp(Color("ffb07a"),twilight*.79)
	env.ambient_light_color=Color("7896c8").lerp(Color("d3e2f1"),day)
	env.ambient_light_energy=.42+day*.28+fog*.09
	env.fog_density=.009+.052*fog
	env.fog_light_color=Color("233453").lerp(Color("c3d1db"),day).lerp(Color("626887"),twilight*.56)
	env.fog_sky_affect=.16+fog*.65
	sky_mat.set_shader_parameter("phase",Vector3(day,twilight,c.weather.w))
	sky_mat.set_shader_parameter("solar",sun.basis.z)
	var falling=flakes_enabled and c.weather.x>.045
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
