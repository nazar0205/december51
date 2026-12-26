extends Node3D
var snow=CPUParticles3D.new()
var sun=DirectionalLight3D.new()

func _ready():
	var sky=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	var dusk=PanoramaSkyMaterial.new()
	dusk.panorama=preload("res://skyline.jpg")
	env.sky=Sky.new()
	env.sky.sky_material=dusk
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
