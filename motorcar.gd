extends CharacterBody3D
signal collision_alert(body,severity)
var dynamics=preload("res://chassis.gd").new()
var shell=preload("res://Ashford48.glb").instantiate()
var wheels=[]
var fittings=preload("res://panels.gd").new()
var glazing
var flat=[false,false,false,false]
var rim
var number=Label3D.new()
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
var cockpit=preload("res://cockpit.gd").new()
var winter_fx=preload("res://winter_drive.gd").new()
var wheel_probe=PhysicsRayQueryParameters3D.new()
var heights=[0.,0.,0.,0.]
var broken=[false,false]
var lens_nodes=[]
var lights=true
var radio_on=false
var allowed=true
var occupied=false:
	set(value):
		if value and not occupied and velocity.length()>4. and not power.seized:
			power.running=true # rolling handover with the drivetrain engaged
		occupied=value
var boarding=null
var crash_delay=0.
var impacts=0
var fire=preload("res://carfire98.gd").new()
var model_type=0
var power=preload("res://power105.gd").new()
var road_audio=preload("res://road_audio105.gd").new()
var rear_spin=0.
var check=PhysicsShapeQueryParameters3D.new()
var audible=DisplayServer.get_name()!="headless"

func setup(street):
	dynamics.index_lanes(street.district.paths)
	add_child(fire)
	fire.setup()
	collision_layer=8
	collision_mask=5|128
	motion_mode=MOTION_MODE_FLOATING
	col.shape=BoxShape3D.new()
	col.shape.size=Vector3(1.97,1.29,4.85)
	col.position.y=.79
	add_child(col)
	check.shape=col.shape
	check.collision_mask=5|128
	add_child(shell)
	body=shell.get_node("Body")
	rim=shell.get_node("Steering")
	for n in ["FrontL","FrontR","RearL","RearR"]:
		wheels.append(shell.get_node(n))
	wheel_probe.collision_mask=33
	add_child(winter_fx)
	winter_fx.setup(street)
	body.add_child(cockpit)
	cockpit.setup(self)
	for n in shell.get_children():n.cast_shadow=0
	var proxy=MeshInstance3D.new()
	proxy.mesh=BoxMesh.new()
	proxy.mesh.size=Vector3(1.82,1.14,4.52)
	proxy.position.y=.79
	proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(proxy)
	var shade=street.shade(Vector3.UP*.021,3.,6.3)
	shade.reparent(self,false)
	paint=street.polished(preload("res://bodywork.gdshader"))
	paint.set_shader_parameter("paint",Color("206354"))
	for part in [body,shell.get_node("DoorL"),shell.get_node("DoorR")]:
		for i in part.mesh.get_surface_count():
			var source=part.mesh.surface_get_material(i)
			match source.resource_name:
				"Oxide":part.set_surface_override_material(i,paint)
				"Nickel","Snow":
					var metal=street.polished(preload("res://coachfinish.gdshader"))
					metal.set_shader_parameter("snow",source.resource_name=="Snow")
					part.set_surface_override_material(i,metal)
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
			if is_front:lens_nodes.append(lens)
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
	add_child(road_audio)
	road_audio.setup(self)
	add_child(radio)
	radio.stream=preload("res://audio/cafe.ogg")
	radio.stream.loop=true
	radio.volume_db=-10.
	body.add_child(fittings)
	fittings.setup(self)
	glazing=street.garage.register(body,self,paint,self)
	update_lights()

func puncture(i):
	if flat[i]:return
	flat[i]=true
	dynamics.punctures+=1
	fittings.losses[i]=maxf(.04,fittings.losses[i])
	pose()

func update_lights():
	var active=occupied and lights
	winter_fx.road.set_shader_parameter("intact",Vector2(float(not broken[0]),float(not broken[1])))
	fronts.emission_energy_multiplier=1.55 if active else 0.
	for i in 2:
		beams[i].visible=active and not broken[i]
		lens_nodes[i].visible=not broken[i]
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
	if audible and power.running:engine.play()
	update_lights()
	tune()

func park():
	occupied=false
	power.stop()
	road_audio.silence()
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
	winter_fx.update(self)
	body.rotation=Vector3.ZERO
	pose()
	engine.stop()
	skid.stop()
	tune()
	update_lights()

func suspension(dt):
	var space=get_world_3d().direct_space_state
	for i in 4:
		var hub=to_global(Vector3(wheels[i].position.x,0.,wheels[i].position.z))
		wheel_probe.from=hub+Vector3.UP*.31
		wheel_probe.to=hub-Vector3.UP*.24
		var hit=space.intersect_ray(wheel_probe)
		var height=clampf(hit.position.y+.01,-.1,.126) if hit else -.1
		var snow=smoothstep(.04,.37,.69-dynamics.grip(hub))
		heights[i]=height+snow*.013*sin(hub.z*5.+hub.x*3.)*cos(hub.x*2.-hub.z*.53)
	dynamics.suspend(dt,heights)

func pose():
	for i in 4:
		var inner=1. if i==1 else -1.
		var turn=atan2(3.04*tan(dynamics.steer),3.04-.86*inner*tan(dynamics.steer))
		wheels[i].position.y=.37+heights[i]-.079*fittings.losses[i]
		wheels[i].rotation=Vector3(dynamics.spin+(rear_spin if i>=2 else 0.),-turn if i<2 else 0.,0.)
	body.rotation=Vector3(dynamics.pitch*.58+dynamics.road_pitch,0,dynamics.roll*.58+dynamics.road_roll)
	body.position.y=dynamics.heave-.02*dynamics.pressure_loss
	body.rotation.z-=.022*dynamics.pull
	body.rotation.x+=.013*(fittings.losses[2]+fittings.losses[3]-fittings.losses[0]-fittings.losses[1])
	rim.rotation.z=-dynamics.steer*4.6
	for item in ["DoorL","DoorR"]:
		var panel=shell.get_node(item)
		panel.rotation.x=body.rotation.x
		panel.rotation.z=body.rotation.z
		panel.position.y=body.position.y+.81*body.rotation.x+panel.position.x*body.rotation.z

func drive(dt,turn,gas,brake,hand):
	suspension(dt)
	var old_gear=dynamics.gear
	rear_spin=wrapf(rear_spin-dt*dynamics.wheelspin*20.*signf(dynamics.gear),0.,TAU)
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
			if hit.get_collider().has_meta("bulb"):hit.get_collider().get_meta("bulb").burst(-n)
			if hit.get_collider().has_method("shatter"):hit.get_collider().shatter()
			if hit.get_collider().has_method("burst"):hit.get_collider().burst(-n)
			impacts+=1
			collision_alert.emit(hit.get_collider(),severity)
			crash_delay=.43
			var key="front" if n.dot(basis.z)>0. else "rear"
			if absf(n.dot(basis.x))>.71:key="flank_l" if n.dot(basis.x)>0. else "flank_r"
			if key=="front" and severity>7.:
				var point=to_local(hit.get_position())
				broken[int(point.x>0.)]=true
			var dent=clampf((severity-2.)*.069,0.,.67)
			power.strike(to_local(hit.get_position()),dent)
			fittings.strike(to_local(hit.get_position()),dent*1.35)
			paint.set_shader_parameter(key,minf(1.,float(paint.get_shader_parameter(key) if paint.get_shader_parameter(key)!=null else 0.)+dent))
			dynamics.damage=clampf(dynamics.damage+dent,0.,1.)
			dynamics.dive_rate-=.58*signf(n.dot(basis.z))
			sound(preload("res://audio/crunch.wav"),-6.)
		velocity=velocity.slide(n)*.88+n*severity*.095
		velocity.y=0.
		dynamics.yaw*=.53
	pose()
	update_lights()
	winter_fx.update(self)
	cockpit.follow(self,dt)
	road_audio.mix(self,dt,brake,hand)
	engine.pitch_scale=.73+dynamics.rpm/2110.-dynamics.damage*.075+sin(Time.get_ticks_msec()*.037)*dynamics.damage*.018
	engine.pitch_scale*=[1.,.92,.96,.78,1.14,1.07][model_type]
	engine.volume_db=(-22. if cockpit.enabled else -17.)+gas*4.+minf(4.,velocity.length()*.26)
	skid.volume_db=lerpf(-33.,-10.,dynamics.slip)-(6. if cockpit.enabled else 0.)
	if dynamics.slip>.075 and velocity.length()>1.4:
		if audible and not skid.playing:skid.play()
	elif skid.playing:skid.stop()

func _exit_tree():
	for a in [engine,skid,effect,radio]:a.stop()
