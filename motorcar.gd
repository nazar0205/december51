extends CharacterBody3D
var dynamics=preload("res://chassis.gd").new()
var shell=preload("res://Ashford48.glb").instantiate()
var wheels=[]
var rim
var body
var col=CollisionShape3D.new()
var paint=ShaderMaterial.new()
var beams=[]
var fronts=StandardMaterial3D.new()
var tails=StandardMaterial3D.new()
var reverse=StandardMaterial3D.new()
var engine=AudioStreamPlayer3D.new()
var skid=AudioStreamPlayer3D.new()
var radio=AudioStreamPlayer.new()
var effect=AudioStreamPlayer3D.new()
var lights=true
var radio_on=false
var allowed=true
var occupied=false
var boarding=null
var crash_delay=0.
var impacts=0
var check=PhysicsShapeQueryParameters3D.new()
var audible=DisplayServer.get_name()!="headless"

func setup(street):
	collision_layer=8
	collision_mask=5
	motion_mode=MOTION_MODE_FLOATING
	col.shape=BoxShape3D.new()
	col.shape.size=Vector3(1.97,1.29,4.85)
	col.position.y=.79
	add_child(col)
	check.shape=col.shape
	check.collision_mask=5
	add_child(shell)
	body=shell.get_node("Body")
	rim=shell.get_node("Steering")
	for n in ["FrontL","FrontR","RearL","RearR"]:
		wheels.append(shell.get_node(n))
	var shade=street.shade(Vector3.UP*.021,3.,6.3)
	shade.reparent(self,false)
	paint.shader=preload("res://bodywork.gdshader")
	paint.set_shader_parameter("paint",Color("206354"))
	for part in [body,shell.get_node("DoorL"),shell.get_node("DoorR")]:
		for i in part.mesh.get_surface_count():
			var source=part.mesh.surface_get_material(i)
			match source.resource_name:
				"Oxide":part.set_surface_override_material(i,paint)
				"Glass":
					var glass=source.duplicate()
					glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
					glass.albedo_color=Color(.19,.28,.32,.49)
					glass.roughness=.18
					part.set_surface_override_material(i,glass)
				"Tail":part.set_surface_override_material(i,tails)
	for m in [fronts,tails,reverse]:m.emission_enabled=true
	fronts.albedo_color=Color("f7dfb3")
	fronts.emission=Color("ffd491")
	tails.albedo_color=Color("992416")
	tails.emission=Color("a60803")
	reverse.emission=Color("ffefcf")
	var plate=MeshInstance3D.new()
	plate.mesh=BoxMesh.new()
	plate.mesh.size=Vector3(.442,.174,.022)
	plate.position=Vector3(0,.582,2.485)
	plate.cast_shadow=0
	var enamel=StandardMaterial3D.new()
	enamel.albedo_color=Color("dfbe72")
	enamel.roughness=.42
	plate.material_override=enamel
	body.add_child(plate)
	var number=Label3D.new()
	number.text="A  51-406"
	number.font_size=56
	number.pixel_size=.00168
	number.outline_size=0
	number.modulate=Color("172f42")
	number.position=Vector3(0,.581,2.498)
	number.visibility_range_end=14.
	body.add_child(number)
	for sign_x in [-1,1]:
		for is_front in [true,false]:
			var lens=MeshInstance3D.new()
			lens.mesh=SphereMesh.new()
			lens.mesh.radial_segments=14
			lens.mesh.rings=6
			lens.position=Vector3(sign_x*.679,.762,-2.427) if is_front else Vector3(sign_x*.42,.51,2.428)
			lens.scale=Vector3(.229,.229,.058) if is_front else Vector3(.127,.127,.046)
			lens.material_override=fronts if is_front else reverse
			lens.cast_shadow=0
			body.add_child(lens)
		var beam=SpotLight3D.new()
		beam.position=Vector3(sign_x*.674,.78,-2.49)
		beam.rotation=Vector3(-.125,-sign_x*.079,0)
		beam.spot_range=17.
		beam.spot_angle=26.
		beam.spot_attenuation=1.6
		beam.light_color=Color("ffdb9d")
		beam.light_energy=5.8
		beam.shadow_enabled=false
		body.add_child(beam)
		beams.append(beam)
	engine.stream=preload("res://audio/six.wav")
	skid.stream=preload("res://audio/skid.wav")
	for a in [engine,skid,effect]:
		add_child(a)
		a.unit_size=8.
		a.max_distance=38.
		if a!=effect:
			a.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
			a.stream.loop_end=roundi(a.stream.get_length()*a.stream.mix_rate)
	add_child(radio)
	radio.stream=preload("res://audio/cafe.ogg")
	radio.stream.loop=true
	radio.volume_db=-10.
	update_lights()

func update_lights():
	var active=occupied and lights
	fronts.emission_energy_multiplier=1.55 if active else 0.
	for b in beams:b.visible=active
	tails.emission_energy_multiplier=2.44 if occupied and dynamics.brake_lit else (.57 if active else 0.)
	reverse.emission_energy_multiplier=2. if occupied and dynamics.gear<0 else 0.

func tune():
	if radio_on and allowed and occupied and audible:
		if not radio.playing:radio.play()
	else:radio.stop()

func sound(clip,db):
	effect.stream=clip
	effect.volume_db=db
	if audible:effect.play()

func start():
	occupied=true
	if audible:engine.play()
	update_lights()
	tune()

func park():
	occupied=false
	velocity=Vector3.ZERO
	dynamics.gear=1
	dynamics.reverse_delay=0.
	dynamics.yaw=0.
	dynamics.steer=0.
	dynamics.pitch=0.
	dynamics.roll=0.
	dynamics.dive_rate=0.
	dynamics.lean_rate=0.
	dynamics.changing=0.
	body.rotation=Vector3.ZERO
	pose()
	engine.stop()
	skid.stop()
	tune()
	update_lights()

func pose():
	for i in 4:
		wheels[i].rotation=Vector3(dynamics.spin,-dynamics.steer if i<2 else 0.,0.)
	body.rotation=Vector3(dynamics.pitch,0,dynamics.roll)
	rim.rotation.z=-dynamics.steer*4.6
	for item in ["DoorL","DoorR"]:
		var panel=shell.get_node(item)
		panel.rotation.x=dynamics.pitch
		panel.rotation.z=dynamics.roll

func drive(dt,turn,gas,brake,hand):
	var old_gear=dynamics.gear
	var old_yaw=rotation.y
	velocity=dynamics.advance(dt,velocity,basis,position,turn,gas,brake,hand)
	if old_gear!=dynamics.gear:sound(preload("res://audio/shift.wav"),-13)
	if dynamics.yaw!=0.:
		rotation.y-=dynamics.yaw*dt
		check.transform=col.global_transform
		if not get_world_3d().direct_space_state.intersect_shape(check,1).is_empty():
			rotation.y=old_yaw
			dynamics.yaw=0.
	crash_delay=maxf(0.,crash_delay-dt)
	var hit=move_and_collide(velocity*dt)
	if hit:
		var n=hit.get_normal().slide(Vector3.UP).normalized()
		var severity=maxf(0.,-velocity.dot(n))
		if severity>2.7 and crash_delay<=0.:
			impacts+=1
			crash_delay=.43
			var key="front" if n.dot(basis.z)>0. else "rear"
			var dent=clampf((severity-2.)*.069,0.,.67)
			paint.set_shader_parameter(key,minf(1.,float(paint.get_shader_parameter(key) if paint.get_shader_parameter(key)!=null else 0.)+dent))
			dynamics.damage=clampf(dynamics.damage+dent,0.,1.)
			dynamics.dive_rate-=.58*signf(n.dot(basis.z))
			sound(preload("res://audio/crunch.wav"),-6.)
		velocity=velocity.slide(n)*.88+n*severity*.095
		velocity.y=0.
		dynamics.yaw*=.53
	pose()
	update_lights()
	engine.pitch_scale=.73+dynamics.rpm/2110.
	engine.volume_db=-17.+gas*4.+minf(4.,velocity.length()*.26)
	skid.volume_db=lerpf(-33.,-10.,dynamics.slip)
	if dynamics.slip>.075 and velocity.length()>1.4:
		if audible and not skid.playing:skid.play()
	elif skid.playing:skid.stop()

func _exit_tree():
	for a in [engine,skid,effect,radio]:a.stop()
