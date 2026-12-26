extends Node3D
var snow=CPUParticles3D.new()
var sun=DirectionalLight3D.new()

func _ready():
	var sky=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("657e9a")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("a5bbd9")
	env.ambient_light_energy=.75
	env.fog_enabled=true
	env.fog_density=.031
	env.fog_light_color=Color("97adc8")
	sky.environment=env
	add_child(sky)
	add_child(sun)
	sun.rotation_degrees=Vector3(-47,31,0)
	sun.light_energy=.78
	sun.directional_shadow_max_distance=25
	snow.mesh=BoxMesh.new()
	snow.mesh.size=Vector3(.034,.054,.034)
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	snow.mesh.material=mat
	snow.cast_shadow=0
	snow.amount=900
	snow.lifetime=5
	snow.preprocess=4
	snow.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents=Vector3(10,2,12)
	snow.gravity=Vector3(.24,-.39,.08)
	snow.direction=Vector3.DOWN
	snow.initial_velocity_min=.9
	snow.initial_velocity_max=1.5
	add_child(snow)
