extends Node
enum {WALK,ENTER,DRIVE,EXIT}
var mode=WALK
var elapsed105=0.
var started_entry=false
func air_temp():
	var cal=scene.winter.calendar
	return -3.-7.*cal.storm-5.*(1.-cal.daylight)

func ignite():
	if car.power.start(fuel,car.fire.exploded):
		car.road_audio.crank(car)
	else:notify("Нет топлива" if fuel<=0. else "Нужен ремонт")

func roadside():
	var e=car.power
	if car.velocity.length()>.1 or e.running or e.crank>0.:
		notify("Остановитесь и заглушите мотор")
	elif car.fire.exploded or car.fire.ignition or e.seized:notify("Нужен гараж")
	elif car.dynamics.damage<=0. and car.fittings.leak<=0. and car.dynamics.punctures==0 and e.radiator==0.:
		notify("Ремонт не требуется")
	elif e.patch():
		car.fittings.leak*=.25
		car.dynamics.damage*=.82
		for i in 4:
			if car.flat[i]:
				car.flat[i]=false
				car.glazing.flats &= ~(1<<i)
				car.fittings.losses[i]=0.
				car.wheels[i].scale=Vector3.ONE
				car.dynamics.punctures=maxi(0,car.dynamics.punctures-1)
				break
		notify("Временный ремонт • заедьте в гараж")
	else:notify("Ремкомплект использован")

var car=preload("res://motorcar.gd").new()
var scene
var p
var hud
var held={}
var widgets={}
var info=Label.new()
var clock=0.
var start_pos
var start_heading
var side=-1.
var destination
var orbit=0.
var view_pitch=-.225
var orbit_delay=0.
var notice=""
var notice_time=0.
var music_allowed=true
var saved_pitch
var saved_length
var distance=0.
var drive_time=0.
const SEAT=Vector3(-.355,-.216,-.02)
var status_time=0.
var contacts=0
var chair_time=1.41
var chase_clear=0.
var arm_target=0.
var last_grip=INF
var candidate_ray=PhysicsRayQueryParameters3D.new()

func setup(owner_scene):
	scene=owner_scene
	process_mode=Node.PROCESS_MODE_PAUSABLE
	p=scene.player
	add_child(car)
	car.position=Vector3(3.55,0,10.97)
	car.setup(scene.street)
	trim.cast_shadow=0
	trim_material=scene.street.polished(preload("res://coach.gdshader"))
	trim_material.set_shader_parameter("paint",car.paint.get_shader_parameter("paint"))
	trim.material_override=trim_material
	car.body.add_child(trim)
	trim.mesh=scene.quarters.trims[0]
	trim.layers=1<<18
	car.power.configure(0,car.dynamics)
	car.power.temp=air_temp()
	scene.city.traffic.private_car=car
	car.collision_alert.connect(scene.city.traffic.crash)
	scene.city.private_car=car
	hud=scene.pad
	add_button("enter","Сесть",Vector2(-150,-206))
	add_button("exit","Выйти",Vector2(-148,-336))
	add_button("view","Камера",Vector2(-302,-252))
	add_button("lights","Фары",Vector2(-300,-336))
	add_button("horn","Гудок",Vector2(-452,-252))
	add_button("boot","Багажник",Vector2(-604,-336))
	add_button("hood","Капот",Vector2(-604,-252))
	add_button("radio","Радио",Vector2(-452,-336))
	add_button("gas","Газ",Vector2(-135,-124),Vector2(146,129))
	add_button("brake","Тормоз / R",Vector2(-309,-124),Vector2(151,129))
	add_button("hand","Ручник",Vector2(-138,-252))
	add_button("left","◀",Vector2(116,-124),Vector2(141,120))
	add_button("right","▶",Vector2(278,-124),Vector2(141,120))
	for row in [["ignition","Мотор"],["manual","АКП"],["wipe","Щётки"],["patch","Ремонт"],["down","−"],["up","+"]]:
		var j=widgets.size()-13
		add_button(row[0],row[1],Vector2(116+(j%3)*154,-252-84*floori(j/3.)))
	info.mouse_filter=Control.MOUSE_FILTER_IGNORE
	info.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size",22)
	info.add_theme_constant_override("outline_size",6)
	hud.add_child(info)
	info.set_anchors_preset(Control.PRESET_CENTER_TOP)
	info.offset_left=-402
	info.offset_right=402
	info.offset_top=17
	info.offset_bottom=64
	refresh()

func add_button(key,title,offset,dims=Vector2(137,63)):
	var b=Button.new()
	b.text=title
	b.mouse_filter=Control.MOUSE_FILTER_IGNORE
	b.focus_mode=Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size",21)
	hud.add_child(b)
	b.set_anchors_preset(Control.PRESET_BOTTOM_LEFT if offset.x>0 else Control.PRESET_BOTTOM_RIGHT)
	b.size=dims
	b.offset_left=offset.x-dims.x*.5
	b.offset_top=offset.y-dims.y*.5
	b.offset_right=offset.x+dims.x*.5
	b.offset_bottom=offset.y+dims.y*.5
	b.pivot_offset=dims*.5
	widgets[key]=b

func configure(allow):
	music_allowed=allow
	car.allowed=allow
	car.winter_fx.tier=scene.setting("Качество")
	car.tune()
	for b in widgets.values():b.scale=Vector2.ONE*minf(1.09,hud.factor)
	refresh()

func reset():
	held.clear()
	for b in widgets.values():b.self_modulate=Color.WHITE

func notify(text):
	notice=text
	notice_time=2.

# Keep a single high-detail rig; parked cars use the shared low-cost mesh.
var current_plate=406
var handover
var fuel=32.
var trim=MeshInstance3D.new()
var trim_material
const PANELS=["front","rear","flank_l","flank_r"]
func nearest():
	if scene.district_fx.seat or scene.district_fx.carry:return null
	if mode!=WALK or scene.life.inside or scene.life.wait>0.:return null
	var distance=p.position.distance_squared_to(car.position)
	var choice={} if distance<5.35*5.35 else null
	for slot in scene.street.parking:
		var node=slot.state.node
		var d=p.position.distance_squared_to(node.position)
		if d<distance and d<3.65*3.65:
			choice=slot
			distance=d
	for c in scene.city.traffic.cars:
		if not c.body.visible or c.speed>.15 or c.stage or c.passing or c.entry:continue
		var relative=c.body.to_local(p.position)
		if relative.x> -1.02 or absf(relative.z) > 1.65:continue
		var d=relative.length_squared()
		if d<distance and d<8.41:
			choice={"state":{"node":c.body},"driver":c,"owned":false}
			distance=d
	return choice

func claim(c):
	var traffic=scene.city.traffic
	var street=scene.street
	var garage=street.garage
	var old_state=garage.fleet.filter(func(v):return v.lane==c)[0]
	var origin=c.body.transform
	traffic.cars.erase(c)
	c.lead=null
	traffic.relink()
	c.motor.stop()
	c.body.collision_layer=0
	c.body.hide()
	garage.exclude.erase(c.body.get_rid())
	garage.fleet.erase(old_state)
	old_state.lane=null
	street.car(origin.origin,false)
	var slot=street.parking.back()
	slot.model_type=c.index%6
	slot.warm=true
	slot.state.node.transform=origin
	slot.state.coating.set_shader_parameter("paint",c.material.get_shader_parameter("paint"))
	slot.damage=old_state.wear
	slot.state.damage_panels=old_state.damage_panels
	slot.state.holes=old_state.holes
	slot.state.flats=old_state.flats
	slot.state.blown=old_state.blown
	c.body.queue_free()
	take(slot)
	handover=preload("res://handover.gd").new()
	add_child(handover)
	handover.setup(self,c.index)

func can_enter():
	return nearest()!=null

func take(slot):
	var old_type=car.model_type
	car.model_type=slot.get("model_type",slot.plate%6)
	var prev_power=car.power
	prev_power.stop()
	prev_power.cooling_at=elapsed105
	car.power=slot.get("power105")
	if car.power==null:
		car.power=preload("res://power105.gd").new()
		car.power.temp=68. if slot.get("warm",false) else air_temp()
		car.power.strike(Vector3(0,0,-2),slot.state.damage_panels.x)
	else:car.power.cool(elapsed105-car.power.cooling_at,air_temp())
	slot.power105=prev_power
	slot.model_type=old_type
	var parked_trim=slot.get("custom_trim")
	if parked_trim==null:
		parked_trim=MeshInstance3D.new()
		parked_trim.cast_shadow=0
		state_trim_parent(slot).add_child(parked_trim)
		slot.custom_trim=parked_trim
	parked_trim.mesh=scene.quarters.trims[old_type]
	parked_trim.material_override=slot.state.coating
	parked_trim.visible=true
	trim.mesh=scene.quarters.trims[car.model_type]
	trim.visible=true
	car.fire.timer=0.
	car.fire.exploded=false
	car.fire.ignition=false
	var old=car.transform
	var state=slot.state
	var active=car.glazing
	var tint=car.paint.get_shader_parameter("paint")
	car.paint.set_shader_parameter("paint",state.coating.get_shader_parameter("paint"))
	trim_material.set_shader_parameter("paint",car.paint.get_shader_parameter("paint"))
	state.coating.set_shader_parameter("paint",tint)
	car.transform=state.node.transform
	state.node.transform=old
	slot.hull.transform=old.translated(Vector3.UP*.61)
	var old_fuel=fuel
	fuel=slot.get("fuel",float(14+slot.plate%23))
	slot.fuel=old_fuel
	var prev=current_plate
	current_plate=slot.plate
	slot.plate=prev
	car.number.text="A  51-%d"%current_plate
	slot.owned=true
	if slot.hull not in scene.city.traffic.left_cars:scene.city.traffic.left_cars.append(slot.hull)
	var holes=active.holes
	active.holes=state.holes
	state.holes=holes
	active.tint.set_shader_parameter("broken",active.holes)
	if state.tint==scene.street.garage.factory_glass:
		state.tint=state.tint.duplicate()
		state.glass.material_override=state.tint
	state.tint.set_shader_parameter("broken",holes)
	var flats=active.flats
	active.flats=state.flats
	state.flats=flats
	state.coating.set_shader_parameter("flats",flats)
	var damage=car.dynamics.damage
	var weather=car.dynamics.storm
	car.dynamics=preload("res://chassis.gd").new()
	car.dynamics.index_lanes(scene.street.district.paths)
	car.dynamics.damage=maxf(slot.damage,state.wear)
	var panels=state.damage_panels
	state.damage_panels=Vector4.ZERO
	state.detached=0
	state.coating.set_shader_parameter("damage_panels",Vector4.ZERO)
	state.coating.set_shader_parameter("detached",0)
	state.wear=0.
	if state.engine_fx:
		state.engine_fx.queue_free()
		state.engine_fx=null
	state.coating.set_shader_parameter("wear",0.)
	if damage>0.:
		state.damage_panels=Vector4.ZERO
		for i in 4:state.damage_panels[i]=float(car.paint.get_shader_parameter(PANELS[i]))
		state.wear=damage
		state.coating.set_shader_parameter("damage_panels",state.damage_panels)
		state.coating.set_shader_parameter("wear",damage)
		scene.street.garage.dent(state,0.)
	car.power.configure(car.model_type,car.dynamics)
	car.road_audio.voice(car)
	car.dynamics.storm=weather
	slot.damage=damage
	var previous=[car.fittings.missing,car.fittings.damage,car.fittings.leak,car.fittings.grime,car.fittings.snow,car.fittings.losses]
	var condition=slot.get("condition",[0,panels,0.,.08,.25,Vector4.ONE])
	slot.condition=previous
	car.fittings.reset()
	car.fittings.missing=condition[0]
	car.fittings.damage=condition[1]
	car.fittings.leak=condition[2]
	car.fittings.grime=condition[3]
	car.fittings.snow=condition[4]
	for i in 4:
		car.fittings.panels[i].visible=not (condition[0] & (1<<i))
		if active.flats & (1<<i):car.fittings.losses[i]=condition[5][i] if condition[5][i]>0. else 1.
	var broken=car.broken
	car.broken=[bool(state.blown & 1),bool(state.blown & 2)]
	state.blown=int(broken[0])+2*int(broken[1])
	state.coating.set_shader_parameter("blown",state.blown)
	slot.broken=broken
	for i in 4:
		var key=PANELS[i]
		var dent=car.paint.get_shader_parameter(key)
		car.paint.set_shader_parameter(key,maxf(slot.dents[i],panels[i]))
		slot.dents[i]=dent if dent!=null else 0.
		car.heights[i]=0.
		car.flat[i]=false
		car.wheels[i].scale=Vector3.ONE
		if active.flats & (1<<i):car.puncture(i)
	car.crash_delay=0.
	car.park()
	car.update_lights()
	car.winter_fx.last_stamp=Vector3.INF

func refresh():
	var riding=mode==DRIVE
	var choice=nearest()
	var theft=choice!=null and not choice.is_empty() and not choice.owned
	widgets.enter.text=("Высадить" if choice.has("driver") else "Угнать") if theft else "Сесть"
	if not music_allowed or (riding and car.radio_on):scene.sound.radio.volume_db=-80.
	elif scene.district_fx.world:scene.district_fx.update_radio()
	hud.driving=mode!=WALK
	scene.run.visible=mode==WALK
	for key in widgets:
		widgets[key].visible=choice!=null if key=="enter" else riding
		widgets[key].modulate.a=0. if hud.clean else 1.
	widgets.ignition.text="Заглушить" if car.power.running or car.power.crank>0. else "Запуск"
	widgets.manual.text="МКП" if car.power.manual else "АКП"
	widgets.wipe.text=["Щётки А","Щётки +","Щётки −"][car.fittings.wipe_mode]
	for key in ["down","up"]:widgets[key].visible=riding and car.power.manual
	widgets.patch.visible=riding and not car.power.running and car.power.crank<=0.
	widgets.lights.text="Фары ✓" if car.lights else "Фары"
	widgets.radio.text="Радио ✓" if car.radio_on and music_allowed else "Радио"
	var message=""
	if notice_time>0.:message=notice
	elif riding:
		var d=car.dynamics
		var ground="Лёд" if d.mu<.27 else ("Снег" if d.mu<.52 else "Дорога")
		message="%d км/ч   •   %s   •   %s   •   Износ %d%%"%[roundi(car.velocity.length()*3.6),"R" if d.gear<0 else str(d.gear),ground,roundi(d.damage*100.)]
		if car.fittings.leak>0.:message+="   •   Утечка"
		message+="   •   %.1f л   •   %s"%[fuel,car.power.NAMES[car.model_type]]
		message+="  •  %d°C"%roundi(car.power.temp)
		if not car.power.running:message="Стартер…" if car.power.crank>0. else ("Бак пуст" if fuel<=0. else ("Нужен ремонт" if car.power.seized or car.fire.exploded else "Двигатель выключен"))
		elif car.power.temp>101.:message="Перегрев!  "+message
	elif mode==ENTER:message="Угон" if handover!=null else "Посадка"
	elif mode==EXIT:message="Выход"
	elif choice!=null and choice.has("driver"):message="Высадить водителя"
	elif choice!=null:message=("Угнать " if theft else "Сесть в ")+car.power.NAMES[choice.get("model_type",car.model_type)]
	info.text=message
	info.visible=not hud.clean and message!=""

func route(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_E:
			use()
			return true
		if mode==DRIVE and e.keycode==KEY_C:
			action("view")
			return true
		if mode==DRIVE and e.keycode in [KEY_L,KEY_R]:
			action("lights" if e.keycode==KEY_L else "radio")
			return true
	if e is InputEventScreenDrag:return held.has(e.index)
	var finger=-1
	var down=false
	if e is InputEventScreenTouch:
		finger=e.index
		down=e.pressed and not e.canceled
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not OS.has_feature("mobile"):
		down=e.pressed
	else:return false
	if not down:
		if not held.has(finger):return false
		widgets[held[finger]].self_modulate=Color.WHITE
		held.erase(finger)
		return true
	for key in widgets:
		var b=widgets[key]
		if b.visible and b.get_global_rect().has_point(e.position):
			held[finger]=key
			b.self_modulate=Color("f9d1a2")
			action(key)
			return true
	return false

func cabin(on):
	scene.sound.cabin_loss=8. if on else 0.
	scene.sound.rail.volume_db=-11.-scene.sound.cabin_loss
	var cockpit=car.cockpit
	cockpit.enabled=on
	cockpit.instruments(on)
	if on:
		cockpit.view.make_current()
		cockpit.swivel=0.
		cockpit.pitch=-.126
	else:p.arm.get_child(0).make_current()
	widgets.view.text="Снаружи" if on else "Камера"
	# Hands share the skin mesh with the head. Only shrink the head inside the near plane.
	p.skeleton.set_bone_pose_scale(p.skeleton.find_bone("Head"),Vector3.ONE*(.001 if on else 1.))
	for slot in ["Hair","Fedora","Anatomy/WinterTailoring"]:
		p.skeleton.get_node(slot).visible=not on

func budget(active):
	scene.road_budget(active)
	for part in p.skeleton.get_children():
		part.cast_shadow=0 if active else 1
		part.lod_bias=.36 if active else 1.
	if active:
		p.arm.get_child(0).near=.62
		p.arm.collision_mask=21
		candidate_ray.collision_mask=21
	else:
		p.arm.get_child(0).near=.08
		p.arm.collision_mask=5

func action(key):
	match key:
		"enter","exit":use()
		"ignition":
			if car.power.running or car.power.crank>0.:car.power.stop()
			else:ignite()
		"patch":roadside()
		"manual":
			car.power.manual=not car.power.manual
			car.dynamics.manual=car.power.manual
		"down","up":
			if car.dynamics.shift(1 if key=="up" else -1,car.velocity.length()):car.sound(preload("res://audio/shift.wav"),-13)
		"wipe":car.fittings.wipe_mode=(car.fittings.wipe_mode+1)%3
		"horn":
			if horn_delay<=0.:
				car.sound(preload("res://audio/honk.wav"),-5.)
				horn_delay=1.
				for w in scene.city.walkers+scene.quarters.walkers:
					var v=w.visual.position-car.position
					if v.length_squared()<100. and v.dot(-car.basis.z)>0. and not w.engaged and w.hp>0:
						w.look=.85*signf(v.dot(car.basis.x))
						if not w.in_road:w.wait=maxf(w.wait,.75)
				for c in scene.city.traffic.cars:
					if c.body.position.distance_squared_to(car.position)<100.:c.caution=2.
		"boot","hood":
			if car.velocity.length()>1.:notify("Сначала остановитесь")
			elif not car.fittings.toggle(int(key=="boot")):notify("Нужен ремонт")
			else:car.sound(preload("res://audio/latch.wav"),-9.)
		"view":cabin(not car.cockpit.enabled)
		"lights":
			car.lights=not car.lights
			car.update_lights()
		"radio":
			if music_allowed:
				car.radio_on=not car.radio_on
				car.tune()
			else:notify("Включите музыку в настройках")
	refresh()

func look(delta):
	if mode==WALK:p.look(delta)
	elif mode==DRIVE:
		if car.cockpit.enabled:
			car.cockpit.aim(delta*p.sensitivity)
			return
		orbit=wrapf(orbit-delta.x*.004*p.sensitivity,-PI,PI)
		view_pitch=clampf(view_pitch-delta.y*.003*p.sensitivity,-.69,.035)
		orbit_delay=1.6

func safe_exit(which,vehicle=null):
	if vehicle==null:vehicle=car
	var query=PhysicsShapeQueryParameters3D.new()
	query.shape=p.get_child(0).shape
	var spot=vehicle.to_global(Vector3(which*1.67,.01,.07))
	query.transform=Transform3D(Basis.IDENTITY,spot+Vector3.UP*.96)
	query.collision_mask=13
	if not car.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():return false
	for c in scene.city.traffic.cars:
		var offset=spot-c.body.position
		var along=offset.dot(c.dir)
		if c.body==vehicle:continue
		if absf(offset.dot(c.lateral))<1.6 and along> -3. and along<3.+c.speed*(.68 if mode==WALK else 1.45):return false
	destination=spot
	return true

func use():
	if mode==WALK and can_enter():
		var slot=nearest()
		var candidate=car if slot.is_empty() else slot.state.node
		side=-1. if candidate.to_local(p.position).x<=0. else 1.
		if not safe_exit(side,candidate):
			notify("Дверь занята. Подождите или обойдите машину")
			return
		var path=destination-p.position
		var ray=PhysicsRayQueryParameters3D.create(p.position+Vector3.UP*.89,destination+Vector3.UP*.89,13)
		if path.length()>.12 and not car.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			notify("Подойдите к передней двери")
			return
		if slot.has("driver"):
			var clear=PhysicsRayQueryParameters3D.create(destination+Vector3.UP*.8,candidate.to_global(Vector3(-2.26,.8,1.92)),13)
			if not car.get_world_3d().direct_space_state.intersect_ray(clear).is_empty():
				notify("Недостаточно места у двери")
				return
			claim(slot.driver)
			scene.fight.panic(car.position,9.,"crash")
		elif not slot.is_empty():take(slot)
		start_pos=p.position
		start_heading=p.model.rotation.y
		saved_pitch=p.pivot.rotation.x
		saved_length=p.arm.spring_length
		p.set_physics_process(false)
		p.collision_layer=0
		p.collision_mask=0
		p.arm.collision_mask=5
		p.velocity=Vector3.ZERO
		p.pending=Vector2.ZERO
		scene.end_run()
		mode=ENTER
		started_entry=false
	elif mode==DRIVE:
		if car.velocity.length()>.32:
			notify("Остановите автомобиль")
			return
		side=-1.
		if not safe_exit(side):
			side=1.
			if not safe_exit(side):
				notify("С обеих сторон нет места для выхода")
				return
		cabin(false)
		budget(false)
		mode=EXIT
		car.park()
	else:return
	car.boarding=destination
	clock=0.
	hud.reset()
	reset()
	refresh()

# Two-link arm solve in skeleton space. The elbow pole points down and out.
func reach(index,world,weight):
	if weight<.002:return
	var sk=p.skeleton
	var bones=p.feet.legs[index]
	var upper=bones[4]
	var elbow=bones[5]
	var wrist=bones[6]
	var start=sk.get_bone_global_pose(upper).origin
	var end=sk.to_local(world)
	var delta=end-start
	var a=sk.get_bone_rest(elbow).origin.length()
	var b=sk.get_bone_rest(wrist).origin.length()
	var axis=delta.normalized()
	var length=clampf(delta.length(),.119,a+b-.0005)
	var along=(a*a-b*b+length*length)/(2.*length)
	var pole=Vector3(.38 if index==0 else -.38,-1.,-.35).slide(axis).normalized()
	var bent=start+axis*along+pole*sqrt(maxf(0.,a*a-along*along))
	var old_upper=sk.get_bone_pose_rotation(upper)
	var old_elbow=sk.get_bone_pose_rotation(elbow)
	# Reset forearm twist before each solve.
	sk.set_bone_pose_rotation(upper,Quaternion.IDENTITY)
	sk.set_bone_pose_rotation(elbow,Quaternion.IDENTITY)
	p.feet.align_link(upper,elbow,bent)
	p.feet.align_link(elbow,wrist,start+axis*length)
	if weight<1.:
		sk.set_bone_pose_rotation(upper,old_upper.slerp(sk.get_bone_pose_rotation(upper),weight))
		sk.set_bone_pose_rotation(elbow,old_elbow.slerp(sk.get_bone_pose_rotation(elbow),weight))

var shift_hand=false
var recoil106=0.
func grip_wheel():
	var shifting=car.dynamics.changing>0.
	if shifting or shift_hand:last_grip=INF
	shift_hand=shifting
	if absf(car.dynamics.steer-last_grip)<.003:return
	last_grip=car.dynamics.steer
	for i in 2:
		var hand=car.rim.to_global(Vector3(-.163 if i==0 else .163,.057,.044))
		if shifting and i==1:
			var t=clampf(car.dynamics.changing/.32,0.,1.)
			hand=hand.lerp(car.to_global(Vector3(-.085,.84,-.24+.12*t)),sin(PI*t))
		reach(i,hand,1.)

func seat(blend,dip=0.):
	var sk=p.skeleton
	var seated={"Thigh":-1.42,"Shin":1.21,"Foot":.22,"Arm":-.94,"Elbow":-.54,"Tail":-1.22}
	for suffix in ["L","R"]:
		var d=1. if suffix=="L" else -1.
		for joint in seated:
			var pitch=seated[joint]
			var id=sk.find_bone(joint+suffix)
			var inside=signf(side)==d
			if joint=="Thigh":pitch-=dip*(.55 if inside else -.23)
			if joint=="Shin":pitch+=dip*(.42 if inside else -.17)
			var spread=d*dip*.31 if joint=="Thigh" else (-.24*d if joint=="Arm" else 0.)
			var q=Quaternion.from_euler(Vector3(pitch,0.,spread))
			sk.set_bone_pose_rotation(id,sk.get_bone_pose_rotation(id).slerp(q,blend))
	var chest=sk.find_bone("Chest")
	sk.set_bone_pose_rotation(chest,Quaternion.from_euler(Vector3(.16*blend+.56*dip,-side*.36*dip,side*.28*dip)))
	p.model.scale=Vector3.ONE*(1.-.084*blend)
	p.model.position=car.basis*(SEAT*blend+Vector3(0.,-.084*dip,.11*dip))

func transition(dt):
	var entering=mode==ENTER
	var walk_duration=clampf(start_pos.distance_to(destination)/3.2,.25,1.23) if entering else 0.
	var stealing=entering and handover!=null
	if stealing and clock>=walk_duration and not handover.released:
		handover.play(self,clock-walk_duration,dt)
		return
	var before=p.position
	var t=clampf((clock-walk_duration)/chair_time,0.,1.)
	if stealing and handover.released:
		t=clampf(.27+(clock-walk_duration-handover.DURATION)/chair_time,.27,1.)
	var u=t if entering else 1.-t
	var sit=smoothstep(.255,.755,u)
	var dip=sin(PI*sit)
	if entering and sit>.43 and not started_entry:
		started_entry=true
		ignite()
	var target=car.rotation.y
	if clock<walk_duration:
		p.position=start_pos.lerp(destination,smoothstep(0.,walk_duration,clock))
		var dir=destination-start_pos
		p.model.rotation.y=lerp_angle(start_heading,atan2(-dir.x,-dir.z),smoothstep(0.,.24,clock))
	else:
		p.position=destination.lerp(car.position,sit)+car.basis.z*.185*dip
		p.model.rotation.y=rotate_toward(p.model.rotation.y,target+side*.76*sin(PI*smoothstep(0.,.61,u)),dt*9.)
	var travel=before.distance_to(p.position) if clock<walk_duration else 0.
	var step=p.motion.tick(dt,Vector2(0,travel/dt),0.,travel)
	if step:p.footfall.emit(p.position,p.model.rotation.y)
	seat(sit,dip)
	var opening=(1. if stealing else smoothstep(.083,.32,u))*(1.-smoothstep(.733,.963,u))
	var door=car.shell.get_node("DoorL" if side<0 else "DoorR")
	door.rotation.y=side*opening*1.13
	car.glazing.tint.set_shader_parameter("doors",Vector2(car.shell.get_node("DoorL").rotation.y,car.shell.get_node("DoorR").rotation.y))
	var handle=door.to_global(Vector3(side*.06,.935,.91))
	var weight=smoothstep(.0,.11,u)*(1.-smoothstep(.40,.63,u))
	reach(1 if side<0 else 0,handle,weight)
	if u>.57:
		for i in 2:
			var outer=(side<0)==(i==0)
			var goal=car.rim.to_global(Vector3(-.163 if i==0 else .163,.057,.044))
			if outer:
				var handle_inside=door.to_global(Vector3(-side*.076,.968,.45))
				goal=handle_inside.lerp(goal,smoothstep(.887,.997,u))
			reach(i,goal,smoothstep(.57,.84,u))
	if not stealing and clock>=walk_duration and clock-dt<walk_duration:car.sound(preload("res://audio/latch.wav"),-10)
	var track=target+side*(1.19-1.08*smoothstep(.76,1.,u))
	if not entering and u<.35:
		p.pivot.rotation.y=lerp_angle(target-side*.24,target+side*1.19,smoothstep(0.,.35,u))
	else:p.pivot.rotation.y=lerp_angle(p.pivot.rotation.y,track,1.-exp(-7.*dt))
	p.pivot.rotation.x=lerpf(-.115,-.215,sit)
	p.arm.spring_length=lerpf(4.05,6.65,smoothstep(.7,1.,u))
	p.pivot.position.y=lerpf(1.19,1.49,sit)
	scene.foot_shadow.visible=sit<.5
	p.steam.emitting=sit<.35
	if t<1.:return
	car.boarding=null
	car.sound(preload("res://audio/latch.wav"),-9)
	if entering:
		handover=null
		mode=DRIVE
		orbit=0.
		orbit_delay=0.
		view_pitch=-.215
		car.start()
		budget(true)
		last_grip=INF
	else:
		if not safe_exit(side):
			# A moving obstacle can occupy the exit while the door is opening.
			mode=DRIVE
			p.position=car.position
			seat(1.)
			p.model.rotation.y=car.rotation.y
			p.arm.spring_length=6.65
			p.pivot.position.y=1.49
			scene.foot_shadow.visible=false
			p.steam.emitting=false
			ignite()
			car.start()
			budget(true)
			notify("Проход занят")
		else:
			mode=WALK
			p.position=destination
			p.collision_layer=2
			p.collision_mask=13
			p.pivot.position.y=1.62
			p.pivot.rotation.y=car.rotation.y-side*.24
			p.pivot.rotation.x=saved_pitch
			p.arm.spring_length=saved_length
			p.arm.collision_mask=29
			p.move=Vector2.ZERO
			p.velocity=Vector3.ZERO
			p.set_physics_process(true)
			p.arm.get_child(0).fov=44.
			hud.reset()
	reset()
	refresh()

var horn_delay=0.
func _physics_process(dt):
	elapsed105+=dt
	if mode!=DRIVE:
		fuel=car.power.update(dt,air_temp(),car.dynamics,fuel,0.,0.,car.fire.exploded)
	horn_delay=maxf(0.,horn_delay-dt)
	car.dynamics.standing_water=scene.district_fx.frozen
	car.fittings.tick(dt,scene.winter.calendar.weather.x)
	fuel=maxf(0.,fuel-car.fittings.leak*dt)
	if car.velocity.length_squared()>4.:
		car.fittings.opened[0]=false
		car.fittings.opened[1]=false
	notice_time-=dt
	if not scene.life.inside and car.fire.tick(dt,car.dynamics.damage,p.position.distance_squared_to(car.position)<900.):
		car.dynamics.damage=1.
		car.sound(preload("res://audio/crunch.wav"),1.)
		scene.fight.panic(car.position,18.,"crash")
		car.paint.set_shader_parameter("paint",Color("292725"))
		for i in 2:car.broken[i]=true
		car.update_lights()
		notify("Двигатель разрушен!")
	clock+=dt
	status_time-=dt
	if status_time<=0.:
		status_time=.09
		refresh()
	if mode==WALK:return
	if mode!=DRIVE:
		transition(dt)
		return
	var buttons=held.values()
	var turn=float("right" in buttons or Input.is_key_pressed(KEY_D))-float("left" in buttons or Input.is_key_pressed(KEY_A))
	var gas=float("gas" in buttons or Input.is_key_pressed(KEY_W))
	var brake=float("brake" in buttons or Input.is_key_pressed(KEY_S))
	var hand="hand" in buttons or Input.is_key_pressed(KEY_SPACE)
	fuel=car.power.update(dt,air_temp(),car.dynamics,fuel,brake if car.dynamics.gear<0 else gas,car.velocity.length(),car.fire.exploded)
	if car.power.temp>104.:car.fire.smoke.emitting=true
	trim_material.set_shader_parameter("damage_panels",car.fittings.damage)
	trim_material.set_shader_parameter("powder",car.fittings.snow)
	trim_material.set_shader_parameter("braking",float(hand or brake>0.))
	trim_material.set_shader_parameter("lamps",float(car.lights))
	var last=car.position
	var incoming=car.velocity
	car.drive(dt,turn,gas,brake,hand)
	recoil106=maxf(recoil106-dt*2.35,smoothstep(1.3,7.,incoming.distance_to(car.velocity)))
	car.cockpit.readings(car,fuel,dt)
	contacts+=scene.city.car_contacts(last,car)
	distance+=last.distance_to(car.position)
	car.power.metres+=last.distance_to(car.position)
	drive_time+=dt
	p.position=car.position
	p.velocity=car.velocity
	p.model.rotation.y=car.rotation.y
	p.model.position=car.basis*SEAT
	var flinch=sin(PI*recoil106)
	p.skeleton.set_bone_pose_rotation(p.skeleton.find_bone("Chest"),Quaternion(Vector3.RIGHT,.16+.39*flinch))
	if recoil106>0.:last_grip=INF
	grip_wheel()
	p.skeleton.set_bone_pose_rotation(p.skeleton.find_bone("Head"),Quaternion(Vector3.UP,-car.dynamics.steer*.52))
	orbit_delay-=dt
	if orbit_delay<0. and car.velocity.length()>1.4:
		orbit=lerp_angle(orbit,0.,1.-exp(-2.2*dt))
		view_pitch=lerpf(view_pitch,-.215,1.-exp(-1.7*dt))
	var speed=car.velocity.length()
	var follow=1.-exp(-7.3*dt)
	# When the spring arm would move inside the roof, lift the viewpoint above the obstruction.
	var dip=view_pitch
	if not car.cockpit.enabled:
		chase_clear-=dt
		if chase_clear<=0.:
			chase_clear=.06
			var origin=p.pivot.global_position
			candidate_ray.from=origin
			candidate_ray.to=origin+Basis.from_euler(Vector3(view_pitch,p.pivot.rotation.y,0.)).z*5.45
			var block=car.get_world_3d().direct_space_state.intersect_ray(candidate_ray)
			arm_target=-.79 if block else view_pitch
		dip=minf(view_pitch,arm_target)
	p.pivot.rotation.y=lerp_angle(p.pivot.rotation.y,car.rotation.y+orbit,follow)
	p.pivot.rotation.x=lerpf(p.pivot.rotation.x,dip,follow)
	p.arm.spring_length=lerpf(p.arm.spring_length,6.65+.058*speed,follow)
	var camera=p.arm.get_child(0)
	camera.h_offset=lerpf(camera.h_offset,0.,follow)
	camera.fov=lerpf(camera.fov,52.+minf(10.,speed*.47),follow)

func service():
	car.power.repair()
	car.dynamics.shock_damage=Vector4.ZERO
	car.fittings.reset()
	car.dynamics.pressure_loss=0.
	car.dynamics.damage=0.
	car.dynamics.pull=0.
	car.dynamics.punctures=0
	car.glazing.holes=0
	car.glazing.flats=0
	car.glazing.tint.set_shader_parameter("broken",0)
	car.broken=[false,false]
	for i in 4:
		car.paint.set_shader_parameter(PANELS[i],0.)
		car.flat[i]=false
		car.wheels[i].scale=Vector3.ONE
	car.fire.tick(0.,0.,false)
	car.update_lights()

var paint_index=0
func paint_next():
	paint_index=(paint_index+1)%4
	car.paint.set_shader_parameter("paint",Color(["284550","855331","485342","4d3141"][paint_index]))
	trim_material.set_shader_parameter("paint",car.paint.get_shader_parameter("paint"))

func state_trim_parent(slot):return slot.state.node
