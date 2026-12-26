extends Node3D
var view=Camera3D.new()
var needle=Node3D.new()
var swivel=0.
var pitch=-.207
var enabled=false
var trim
var dash

func setup(car):
	view.position=Vector3(-.355,1.345,.075)
	view.rotation.x=pitch
	view.near=.038
	view.fov=70.
	add_child(view)
	trim=car.shell.get_node("Interior")
	trim.cast_shadow=0
	dash=MeshInstance3D.new()
	var panel=QuadMesh.new()
	panel.size=Vector2(1.28,.2133)
	var mat=StandardMaterial3D.new()
	mat.albedo_texture=preload("res://hero/dials.jpg")
	mat.emission_enabled=true
	mat.emission_texture=mat.albedo_texture
	mat.emission=Color.WHITE
	mat.emission_energy_multiplier=.72
	mat.roughness=.56
	panel.material=mat
	dash.mesh=panel
	dash.cast_shadow=0
	dash.position=Vector3(0,1.152,-.601)
	add_child(dash)
	needle.position=Vector3(-.357,1.152,-.594)
	add_child(needle)
	var hand=MeshInstance3D.new()
	hand.mesh=BoxMesh.new()
	hand.mesh.size=Vector3(.004,.072,.003)
	var red=StandardMaterial3D.new()
	red.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color=Color("ff673f")
	hand.material_override=red
	hand.position.y=.034
	hand.cast_shadow=0
	needle.add_child(hand)
	instruments(false)

func instruments(on):
	trim.visible=on
	dash.visible=on
	needle.visible=on

func aim(delta):
	swivel=clampf(swivel-delta.x*.003,-1.13,1.13)
	pitch=clampf(pitch-delta.y*.003,-.53,.1)

func follow(car,dt):
	if not enabled:return
	swivel=move_toward(swivel,0.,dt*.38)
	pitch=move_toward(pitch,-.207,dt*.13)
	view.rotation=Vector3(pitch,swivel,0.)
	needle.rotation.z=lerpf(needle.rotation.z,deg_to_rad(120.-minf(240.,car.velocity.length()*6.71)),1.-exp(-12.*dt))
