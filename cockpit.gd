extends Node3D
var view=Camera3D.new()
var needle=Node3D.new()
var swivel=0.
var pitch=-.126
var enabled=false
var trim
var dash
var controls=Node3D.new()

func setup(car):
	view.position=Vector3(-.355,1.347,.029)
	view.rotation.x=pitch
	view.near=.038
	view.fov=65.
	car.body.layers=1<<18
	view.set_cull_mask_value(19,false)
	add_child(view)
	trim=car.shell.get_node("Interior")
	trim.cast_shadow=0
	dash=MeshInstance3D.new()
	var panel=QuadMesh.new()
	panel.size=Vector2(1.28,.2133)
	var mat=StandardMaterial3D.new()
	mat.albedo_texture=preload("res://hero/dials.jpg")
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	panel.material=mat
	dash.mesh=panel
	dash.cast_shadow=0
	dash.position=Vector3(0,1.081,-.601)
	add_child(dash)
	needle.position=Vector3(-.357,1.081,-.594)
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
	add_child(controls)
	var nickel=StandardMaterial3D.new()
	nickel.albedo_color=Color("c4b498")
	nickel.metallic=.77
	nickel.roughness=.32
	var inset=StandardMaterial3D.new()
	inset.albedo_color=Color("2a1c17")
	for i in 12:
		var part=MeshInstance3D.new()
		part.mesh=BoxMesh.new()
		part.cast_shadow=0
		if i<5:
			part.mesh.size=Vector3(.32,.008,.019)
			part.position=Vector3(.22,1.05+i*.016,-.586)
		elif i<10:
			part.mesh.size=Vector3(.048,.026,.043)
			part.position=Vector3(.10+.06*(i-5),1.01,-.577)
		else:
			part.mesh.size=Vector3(.042,.05,.058)
			part.position=Vector3(.093+.35*(i-10),1.076,-.572)
		part.material_override=inset if i>=10 else nickel
		controls.add_child(part)
	gauges()
	instruments(false)

func instruments(on):
	trim.visible=on
	controls.visible=on
	dash.visible=true
	dash.visibility_range_end=9.
	needle.visible=on

func aim(delta):
	swivel=clampf(swivel-delta.x*.003,-1.13,1.13)
	pitch=clampf(pitch-delta.y*.003,-.53,.1)

func follow(car,dt):
	if not enabled:return
	swivel=move_toward(swivel,0.,dt*.38)
	pitch=move_toward(pitch,-.126,dt*.13)
	view.rotation=Vector3(pitch,swivel,0.)
	needle.rotation.z=lerpf(needle.rotation.z,deg_to_rad(120.-minf(240.,car.velocity.length()*6.71)),1.-exp(-12.*dt))

var aux=[]
var trip=Label3D.new()
var fascia=StandardMaterial3D.new()
var dial_time=0.
func gauges():
	var ivory=StandardMaterial3D.new()
	ivory.albedo_color=Color("fce5b5")
	ivory.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	fascia.roughness=.38
	# Keep both auxiliary dials clear of the right hand at rest.
	for i in 2:
		var frame=MeshInstance3D.new()
		frame.mesh=BoxMesh.new()
		frame.mesh.size=Vector3(.235-i*.009,.167-i*.009,.009)
		frame.position=Vector3(-.0365,1.081,-.589+.008*i)
		frame.material_override=ivory if i==0 else fascia
		frame.cast_shadow=0
		controls.add_child(frame)
	for j in 2:
		var centre=Vector3(-.09+.107*j,1.093,-.572)
		var dial=MeshInstance3D.new()
		var circle=CylinderMesh.new()
		circle.top_radius=.047
		circle.bottom_radius=.049
		circle.height=.009
		circle.radial_segments=24
		dial.mesh=circle
		dial.rotation.x=PI*.5
		dial.position=centre
		dial.material_override=fascia
		controls.add_child(dial)
		var pivot=Node3D.new()
		controls.add_child(pivot)
		pivot.position=centre+Vector3.BACK*.007
		aux.append(pivot)
		var pin=MeshInstance3D.new()
		pin.mesh=BoxMesh.new()
		pin.mesh.size=Vector3(.003,.032,.002)
		pin.position.y=.016
		pin.material_override=ivory
		pivot.add_child(pin)
		var mark=Label3D.new()
		mark.text="E   •   F" if j==0 else "C   •   H"
		mark.position=centre+Vector3(0,.019,.006)
		mark.font_size=42
		mark.pixel_size=.00058
		mark.modulate=Color("ffe7bf")
		controls.add_child(mark)
	trip.position=Vector3(-.0365,1.025,-.563)
	trip.font_size=44
	trip.pixel_size=.00054
	trip.modulate=Color("fee1ae")
	controls.add_child(trip)
func readings(car,litres,dt):
	if not enabled:return
	var e=car.power
	aux[0].rotation.z=lerpf(1.24,-1.24,clampf(litres/e.TANK[e.model],0.,1.))
	aux[1].rotation.z=lerpf(1.24,-1.24,clampf((e.temp+10.)/130.,0.,1.))
	dial_time-=dt
	if dial_time>0.:return
	dial_time=.1
	fascia.albedo_color=Color(["163732","4d2e25","45392a","25282c","50242c","172c40"][e.model])
	trip.text="%06d  •  %s"%[int(e.metres/100.),"R" if car.dynamics.gear<0 else str(car.dynamics.gear)]
	trip.modulate=Color("ff693b") if e.temp>101. or litres<4. else Color("fee1ae")
