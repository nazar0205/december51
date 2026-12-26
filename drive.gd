extends Node
enum {WALK,ENTER,DRIVE,EXIT}
var mode=WALK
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
var near_pedestrian=false

func setup(owner_scene):
	scene=owner_scene
	process_mode=Node.PROCESS_MODE_PAUSABLE
	p=scene.player
	add_child(car)
	car.position=Vector3(3.55,0,10.97)
	car.setup(scene.street)
	scene.city.traffic.private_car=car
	scene.city.private_car=car
	hud=scene.pad
	add_button("enter","Сесть",Vector2(-150,-206))
	add_button("exit","Выйти",Vector2(-148,-336))
	add_button("lights","Фары",Vector2(-300,-336))
	add_button("radio","Радио",Vector2(-452,-336))
	add_button("gas","Газ",Vector2(-135,-124),Vector2(146,129))
	add_button("brake","Тормоз / R",Vector2(-309,-124),Vector2(151,129))
	add_button("hand","Ручник",Vector2(-138,-252))
	add_button("left","◀",Vector2(116,-124),Vector2(141,120))
	add_button("right","▶",Vector2(278,-124),Vector2(141,120))
	info.mouse_filter=Control.MOUSE_FILTER_IGNORE
	info.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size",22)
	info.add_theme_constant_override("outline_size",6)
	hud.add_child(info)
	info.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	info.size=Vector2(650,40)
	info.offset_left=-325
	info.offset_top=-74
	info.offset_right=325
	info.offset_bottom=-34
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
	car.tune()
	for b in widgets.values():b.scale=Vector2.ONE*minf(1.09,hud.factor)
	refresh()

func reset():
	held.clear()
	for b in widgets.values():b.self_modulate=Color.WHITE

func notify(text):
	notice=text
	notice_time=2.

func can_enter():
	return mode==WALK and p.position.distance_to(car.position)<5.35

func refresh():
	var riding=mode==DRIVE
	scene.sound.radio.volume_db=-6. if music_allowed and not (riding and car.radio_on) else -80.
	hud.driving=mode!=WALK
	scene.run.visible=mode==WALK
	for key in widgets:
		widgets[key].visible=can_enter() if key=="enter" else riding
		widgets[key].modulate.a=0. if hud.clean else 1.
	widgets.lights.text="Фары ✓" if car.lights else "Фары"
	widgets.radio.text="Радио ✓" if car.radio_on and music_allowed else "Радио"
	var message=""
	if notice_time>0.:message=notice
	elif riding and near_pedestrian:message="Пропустите пешехода"
	elif riding:
		var d=car.dynamics
		var ground="Лёд" if d.mu<.27 else ("Снег" if d.mu<.52 else "Дорога")
		message="%d км/ч   •   %s   •   %s   •   Износ %d%%"%[roundi(car.velocity.length()*3.6),"R" if d.gear<0 else str(d.gear),ground,roundi(d.damage*100.)]
	elif mode==ENTER:message="Посадка"
	elif mode==EXIT:message="Выход"
	elif can_enter():message="Сесть в зелёный седан"
	info.text=message
	info.visible=not hud.clean and message!=""

func route(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_E:
			use()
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

func action(key):
	match key:
		"enter","exit":use()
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
		orbit=wrapf(orbit-delta.x*.004*p.sensitivity,-PI,PI)
		view_pitch=clampf(view_pitch-delta.y*.003*p.sensitivity,-.69,.035)
		orbit_delay=1.6

func safe_exit(which):
	var query=PhysicsShapeQueryParameters3D.new()
	query.shape=p.get_child(0).shape
	var spot=car.to_global(Vector3(which*1.67,.01,.07))
	query.transform=Transform3D(Basis.IDENTITY,spot+Vector3.UP*.96)
	query.collision_mask=5
	if not car.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():return false
	for c in scene.city.traffic.cars:
		var offset=spot-c.body.position
		var along=offset.dot(c.dir)
		if absf(offset.dot(c.lateral))<1.6 and along> -3. and along<3.+c.speed*(.68 if mode==WALK else 1.45):return false
	destination=spot
	return true

func use():
	if mode==WALK and can_enter():
		side=-1. if car.to_local(p.position).x<=0. else 1.
		if not safe_exit(side):
			notify("Дверь занята. Подождите или обойдите машину")
			return
		var path=destination-p.position
		var ray=PhysicsRayQueryParameters3D.create(p.position+Vector3.UP*.89,destination+Vector3.UP*.89,13)
		if path.length()>.12 and not car.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			notify("Подойдите к передней двери")
			return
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
		mode=EXIT
		car.park()
	else:return
	car.boarding=destination
	clock=0.
	hud.reset()
	reset()
	refresh()

func seat(blend):
	var sk=p.skeleton
	var seated={"Thigh":-1.42,"Shin":1.21,"Foot":.22,"Arm":-.94,"Elbow":-.54,"Tail":-1.22}
	for suffix in ["L","R"]:
		var d=1. if suffix=="L" else -1.
		for joint in seated:
			var pitch=seated[joint]
			var id=sk.find_bone(joint+suffix)
			var q=Quaternion.from_euler(Vector3(pitch,0.,-.24*d if joint=="Arm" else 0.))
			sk.set_bone_pose_rotation(id,sk.get_bone_pose_rotation(id).slerp(q,blend))
	var chest=sk.find_bone("Chest")
	sk.set_bone_pose_rotation(chest,Quaternion(Vector3.RIGHT,.16*blend))
	p.model.scale=Vector3.ONE*(1.-.084*blend)
	p.model.position=car.basis*SEAT*blend

func transition(dt):
	var entering=mode==ENTER
	var walk_duration=clampf(start_pos.distance_to(destination)/2.85,.25,1.65) if entering else 0.
	var before=p.position
	var t=clampf((clock-walk_duration)/1.28,0.,1.)
	var u=t if entering else 1.-t
	var sit=smoothstep(.22,.79,u)
	var target=car.rotation.y
	if clock<walk_duration:
		p.position=start_pos.lerp(destination,smoothstep(0.,walk_duration,clock))
		var dir=destination-start_pos
		p.model.rotation.y=lerp_angle(start_heading,atan2(-dir.x,-dir.z),smoothstep(0.,.24,clock))
	else:
		p.position=destination.lerp(car.position,sit)
		p.model.rotation.y=rotate_toward(p.model.rotation.y,target,dt*9.)
	var travel=before.distance_to(p.position) if clock<walk_duration else 0.
	var step=p.motion.tick(dt,Vector2(0,travel/dt),0.,travel)
	if step:p.footfall.emit(p.position,p.model.rotation.y)
	seat(sit)
	var opening=smoothstep(0.,.27,u)*(1.-smoothstep(.72,1.,u))
	car.shell.get_node("DoorL" if side<0 else "DoorR").rotation.y=side*opening*1.06
	if clock>=walk_duration and clock-dt<walk_duration:car.sound(preload("res://audio/latch.wav"),-10)
	p.pivot.rotation.y=lerp_angle(p.pivot.rotation.y,target+side*(1.-sit)*.82,1.-exp(-4.*dt))
	p.pivot.rotation.x=lerpf(saved_pitch,-.215,sit)
	p.arm.spring_length=lerpf(saved_length,6.65,sit)
	p.pivot.position.y=lerpf(1.62,1.49,sit)
	scene.foot_shadow.visible=sit<.5
	p.steam.emitting=sit<.35
	if t<1.:return
	car.boarding=null
	car.sound(preload("res://audio/latch.wav"),-9)
	if entering:
		mode=DRIVE
		orbit=0.
		orbit_delay=0.
		view_pitch=-.215
		car.start()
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
			car.start()
			notify("Проход занят")
		else:
			mode=WALK
			p.position=destination
			p.collision_layer=2
			p.collision_mask=13
			p.arm.collision_mask=13
			p.move=Vector2.ZERO
			p.velocity=Vector3.ZERO
			p.set_physics_process(true)
			p.arm.get_child(0).fov=44.
			hud.reset()
	reset()
	refresh()

func _physics_process(dt):
	notice_time-=dt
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
	# Slow down for a person in the path. Separate the check from the NPC decision cadence.
	near_pedestrian=false
	var backing=car.dynamics.gear<0
	if car.velocity.length()<.2:
		if brake>0.:backing=true
		elif gas>0.:backing=false
	var direction=car.basis.z if backing else -car.basis.z
	for w in scene.city.walkers:
		var delta=w.visual.position-car.position
		var forward=delta.dot(direction)
		if forward<=0. or forward>minf(8.5,3.8+car.velocity.length()*.76):continue
		if absf(delta.dot(car.basis.x))>1.31:continue
		near_pedestrian=true
		gas=0.
		brake=0.
		hand=true
		if forward<3.12:car.velocity=Vector3.ZERO
		break
	var last=car.position
	car.drive(dt,turn,gas,brake,hand)
	distance+=last.distance_to(car.position)
	drive_time+=dt
	p.position=car.position
	p.velocity=car.velocity
	p.model.rotation.y=car.rotation.y
	p.model.position=car.basis*SEAT
	p.skeleton.set_bone_pose_rotation(p.skeleton.find_bone("Head"),Quaternion(Vector3.UP,-car.dynamics.steer*.52))
	orbit_delay-=dt
	if orbit_delay<0. and car.velocity.length()>1.4:
		orbit=lerp_angle(orbit,0.,1.-exp(-2.2*dt))
		view_pitch=lerpf(view_pitch,-.215,1.-exp(-1.7*dt))
	var speed=car.velocity.length()
	var follow=1.-exp(-6.3*dt)
	p.pivot.rotation.y=lerp_angle(p.pivot.rotation.y,car.rotation.y+orbit,follow)
	p.pivot.rotation.x=lerpf(p.pivot.rotation.x,view_pitch,follow)
	p.arm.spring_length=lerpf(p.arm.spring_length,6.65+.058*speed,follow)
	var camera=p.arm.get_child(0)
	camera.h_offset=lerpf(camera.h_offset,0.,follow)
	camera.fov=lerpf(camera.fov,52.+minf(10.,speed*.47),follow)
