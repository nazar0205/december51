extends Node3D
var world
var p
var frozen=[]
var seat
var seated=0.
var rest=0.
var focus
var person
var greeted
var carry=false
var gesture=""
var handle_door
var remaining=0.
var age=0.
var seek=0.
var cigarette
var bottle
var smoke
var chips=[]
var cursor=0
var atmosphere=preload("res://atmosphere.gd").new()
var action_delay=0.
var interactive=[]
var active_driver
var witness
var side_step=Vector3.ZERO
var road_time=0.

func setup(scene):
	process_mode=Node.PROCESS_MODE_PAUSABLE
	world=scene
	p=scene.player
	for b in scene.street.breakables:
		if b.kind in ["bench","bottle","barrel","crate"]:interactive.append(b)
		if b.kind in ["signal","lamp","bottle","awning"]:b.shattered.connect(damaged.bind(b))
	for hydrant in scene.street.fixtures:
		if hydrant.water:hydrant.flooded.connect(flood)
	for pane in scene.street.windows:pane.splintered.connect(glass)
	for i in 20:
		var chip=RigidBody3D.new()
		chip.mass=.035
		chip.collision_layer=0
		chip.collision_mask=0
		chip.freeze=true
		var col=CollisionShape3D.new()
		col.shape=BoxShape3D.new()
		col.shape.size=Vector3(.058,.093,.017)
		chip.add_child(col)
		var shard=MeshInstance3D.new()
		shard.mesh=PrismMesh.new()
		shard.mesh.size=col.shape.size
		shard.mesh.material=StandardMaterial3D.new()
		shard.mesh.material.albedo_color=Color("accdda")
		shard.mesh.material.roughness=.075
		shard.cast_shadow=0
		chip.add_child(shard)
		add_child(chip)
		chip.hide()
		chips.append([chip,0.])
	cigarette=prop(.006,.091,"eedfc5")
	bottle=prop(.058,.27,"325345")
	smoke=scene.driving.car.winter_fx.cloud(Vector3.ZERO,true)
	smoke.reparent(self,false)
	smoke.direction=Vector3.UP
	smoke.scale_amount_max=.074
	smoke.scale_amount_min=.021
	smoke.amount=9
	add_child(atmosphere)
	atmosphere.setup(scene)
	witness=preload("res://resident.gd").new()
	add_child(witness)
	witness.outfit(51,scene.street)
	witness.hide()
	scene.driving.car.collision_alert.connect(accident)

func prop(radius,height,color):
	var m=MeshInstance3D.new()
	m.mesh=CylinderMesh.new()
	m.mesh.top_radius=radius
	m.mesh.bottom_radius=radius
	m.mesh.height=height
	m.mesh.radial_segments=8
	m.mesh.material=StandardMaterial3D.new()
	m.mesh.material.albedo_color=Color(color)
	m.cast_shadow=0
	m.hide()
	add_child(m)
	return m

func accident(body,severity):
	if severity<4. or active_driver:return
	for c in world.city.traffic.cars:
		if c.body!=body or c.entry or c.stage or c.passing:continue
		c.incident=8.
		active_driver=c
		road_time=0.
		break

func roadside(dt):
	var c=active_driver
	if c==null:return
	if not world.city.traffic.cars.has(c) or c.incident<=0. or not c.body.visible or world.life.inside:
		witness.hide()
		active_driver=null
		return
	if c.speed>.15:return
	if road_time==0.:
		var q=PhysicsRayQueryParameters3D.create(c.body.position+Vector3.UP,c.body.position+Vector3.UP+c.lateral*2.15,15,[c.body.get_rid()])
		if get_world_3d().direct_space_state.intersect_ray(q):return
		side_step=c.lateral
	road_time+=dt
	witness.show()
	var walk=minf(smoothstep(0.,1.3,road_time),smoothstep(.15,1.3,c.incident))
	var to=c.body.position+side_step*(1.08+walk*.97)
	var speed=to.distance_to(witness.position)/dt
	witness.position=to
	var toward=world.driving.car.position-to
	witness.rotation.y=atan2(-toward.x,-toward.z)
	witness.activity="inspect" if road_time<3. else "argue"
	witness.speaking=walk
	witness.animate(dt,minf(1.3,speed),0.,age,to.distance_to(p.position))

func flood(hydrant):
	frozen.append(hydrant)
	world.fight.panic(hydrant.position,8.,"debris")

func glass(pane):
	scatter(pane.global_position,pane.global_basis.z,8)
	world.quarters.report(pane.global_position,"debris",9.)

func scatter(at,dir,count):
	for i in count:
		var item=chips[cursor]
		cursor=(cursor+1)%chips.size()
		item[1]=3.4
		var piece=item[0]
		piece.global_position=at+Vector3((i%3-1)*.07,i*.043,.06)
		piece.show()
		piece.freeze=false
		piece.collision_mask=1
		piece.sleeping=false
		piece.linear_velocity=dir*1.6+Vector3(sin(i*3.4),.6+i*.24,cos(i*4.2))
		piece.angular_velocity=Vector3(4.,i-3.,5.)

func damaged(at,b):
	if b.kind=="signal":
		world.city.junction.trip()
		world.fight.panic(at,15.,"crash")
		world.fight.effects.mark(b,at+Vector3.UP,Vector3.UP,true)
		world.life.show_note("Светофоры погасли. Водители уступают по очереди.")
	elif b.kind=="lamp":
		atmosphere.blackout(at)
		scatter(at,Vector3.DOWN,4)
	elif b.kind=="bottle":
		scatter(at,Vector3.LEFT*signf(at.x),5)
		world.fight.sound(4,at)

func search():
	door=null
	for entry in world.street.doors:
		if p.position.distance_squared_to(entry.center)<5.4:
			door=entry
			break
	focus=null
	person=null
	var best=3.45
	var reserved=true
	for b in interactive:
		if b.kind=="bench" and reserved:
			reserved=false
			continue
		if b.broken:continue
		var distance=p.position.distance_squared_to(b.position)
		if distance<best:
			best=distance
			focus=b
	for w in world.city.walkers:
		if not w.visual.visible or w.engaged or w.hp<100 or w.in_road or w.fear>0. or w.recovery>0.:continue
		var distance=p.position.distance_squared_to(w.visual.position)
		if distance<best:
			best=distance
			person=w
			focus=null

func choices():
	if seat:return [["stand","Встать"],["smoke","Закурить"]] if remaining<=0. else [["stand","Встать"]]
	if carry:return [["put","Поставить"],["throw","Бросить"]]
	if remaining>0. or action_delay>0.:return []
	if focus and not focus.broken and p.position.distance_squared_to(focus.position)<3.6:
		match focus.kind:
			"bench":return [["sit","Присесть"]]
			"bottle":return [["pick","Взять бутылку"]]
			_:return [["push","Толкнуть"]]
	if person and person.hp==100 and not person.engaged and person.fear<=0. and not person.in_road and person.visual.position.distance_squared_to(p.position)<3.6:
		return [["talk","Поговорить"],["taunt","Спровоцировать"]] if greeted==person else [["hello","Поздороваться"],["taunt","Спровоцировать"]]
	var car=world.driving.car
	var v=car.to_local(p.position)
	if absf(v.x)<1.53 and absf(absf(v.z)-2.55)<.96:
		var i=int(v.z>0.)
		if not (car.fittings.missing & (1<<i)):
			return [["lid"+str(i),("Закрыть " if car.fittings.opened[i] else "Открыть ")+("багажник" if i else "капот")]]
	return []

func act(cmd):
	match cmd:
		"entry":
			handle_door=door
			door.swing()
			world.life.latch.play()
			perform("push",.61)
		"sit":
			seat=focus
			rest=0.
			p.velocity=Vector3.ZERO
			world.pad.reset()
		"stand":leave()
		"smoke":perform("smoke",6.)
		"pick":
			picked=focus
			carry=true
			focus.broken=true
			focus.collision_layer=0
			for piece in focus.pieces:piece[0].set_instance_transform(piece[1],Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.0001),focus.position))
		"throw","put":
			carry=false
			var start=p.position+Vector3.UP*1.15
			var end=start-p.model.basis.z*(5. if cmd=="throw" else .62)
			var ray=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start,end,141))
			if cmd=="throw":
				var at=ray.position if ray else end.slide(Vector3.UP)+Vector3.UP*.1
				scatter(at,Vector3.UP,6)
				world.fight.sound(4,at)
				world.fight.panic(at,6.,"debris")
			else:
				var at=(ray.position+p.model.basis.z*.12 if ray else end).slide(Vector3.UP)+Vector3.UP*.19
				var offset=at-picked.position
				picked.position=at
				picked.broken=false
				picked.collision_layer=1
				for piece in picked.pieces:
					piece[2].origin+=offset
					piece[0].set_instance_transform(piece[1],piece[2])
			picked=null
		"push":
			focus.burst(focus.position-p.position)
			perform("push",.55)
		"hello","talk":
			greeted=person
			world.city.leave_chat(person)
			person.wait=3.
			person.visual.speaking=1.
			person.look=signf((p.position-person.visual.position).dot(person.visual.basis.x))
			var line="Добрый вечер!" if world.winter.calendar.daylight<.38 else "Добрый день!"
			if cmd=="talk":
				line="На перекрёстке темно. Смотрите по сторонам!" if world.city.junction.outage else ("Метель усиливается, лучше зайти в кафе." if world.winter.calendar.storm>.55 else ["У Риальто сегодня премьера.","За хлебом идите в пекарню.","В баре за углом ещё открыто."][person.index%3])
			world.life.show_note("— "+line)
			perform("wave",1.1)
		"taunt":
			if person.style in [0,2]:world.city.provoked.emit(person)
			else:
				person.danger=p.position
				world.city.frighten(person,4.)
				world.life.show_note("— Оставьте меня в покое!")
		"lid0","lid1":
			world.driving.car.fittings.toggle(int(cmd=="lid1"))
			world.life.latch.play()
			perform("push",.6)
		_:return false
	action_delay=.28
	return true

var picked
var door
func perform(which,duration):
	gesture=which
	remaining=duration

func leave():
	seat=null
	remaining=0.
	seated=0.
	p.model.position=Vector3.ZERO
	cigarette.hide()
	smoke.emitting=false

func pose(key,angles,weight):
	var sk=p.skeleton
	var id=sk.find_bone(key)
	sk.set_bone_pose_rotation(id,sk.get_bone_pose_rotation(id).slerp(Quaternion.from_euler(angles),weight))

func _physics_process(dt):
	age+=dt
	action_delay-=dt
	roadside(dt)
	for item in chips:
		if item[1]<=0.:continue
		item[1]-=dt
		if item[1]<=0. or item[0].global_position.distance_squared_to(p.position)>625.:
			item[1]=0.
			item[0].hide()
			item[0].freeze=true
			item[0].collision_mask=0
	var free=world.driving.mode==world.driving.WALK and not world.fight.active and world.life.wait<=0.
	if not free:
		if seat or remaining>0.:
			if world.driving.mode==world.driving.WALK:leave()
			else:
				seat=null
				remaining=0.
				smoke.emitting=false
				cigarette.hide()
		bottle.hide()
		return
	if not world.life.inside:
		seek-=dt
		if seek<=0.:
			seek=.15
			search()
	if seat:
		if seat.broken or p.move.length()>.12 or p.velocity.length()>.65 or world.life.inside:
			leave()
			return
		seated=minf(1.,seated+dt*2.4)
		rest+=dt
		var t=smoothstep(0.,1.,seated)
		var d=signf(seat.position.x)
		p.model.rotation.y=lerp_angle(p.model.rotation.y,-d*PI/2.,t)
		p.model.position=(seat.position-p.position+Vector3(.07*d,-.861,0))*t
		for side in ["L","R"]:
			pose("Thigh"+side,Vector3(-1.45,0,0),t)
			pose("Shin"+side,Vector3(1.38,0,0),t)
			pose("Tail"+side,Vector3(-1.28,0,0),t)
			pose("Elbow"+side,Vector3(-1.1,0,0),t)
		if rest>4.:
			rest=0.
			world.fight.hp=mini(100,world.fight.hp+2)
	remaining=maxf(0.,remaining-dt)
	if remaining<=0.:handle_door=null
	var smoking=remaining>0. and gesture=="smoke"
	var holding=carry and not world.life.inside
	bottle.visible=holding
	cigarette.visible=smoking
	smoke.emitting=smoking
	if remaining>0. or holding:
		var t=1. if holding else smoothstep(0.,.27,remaining)
		var lift=.5+.5*sin(age*3.6)
		pose("ArmR",Vector3(-.69-lift*.26,0.,.18),t)
		pose("ElbowR",Vector3(-.45,0.,0.) if gesture=="push" else Vector3(-1.18-lift*.81,.18,.1),t)
		if gesture=="push" and is_instance_valid(handle_door) and remaining>0. and handle_door.center.distance_to(p.position)<1.8:
			world.driving.reach(1,handle_door.to_global(Vector3(0,1.08,-1.44)),sin(PI*clampf(remaining/.61,0.,1.)))
		var sk=p.skeleton
		if gesture=="wave" and remaining>0.:
			var wave=sin(PI*remaining/1.1)
			pose("ArmR",Vector3(-1.32,0,-.55),wave)
			pose("ElbowR",Vector3(-1.38,.35*sin(age*16.),.24),wave)
		var hand=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("HandR"))
		bottle.global_position=hand.origin
		cigarette.global_position=hand.origin-p.model.basis.z*.048
		cigarette.rotation=Vector3(PI*.5,p.model.rotation.y,0)
		smoke.global_position=cigarette.global_position-p.model.basis.z*.05

func update_radio():
	if not world.life.inside and world.setting("Музыка")==1:
		var speaker=world.sound.radio
		var cafe
		var distance=INF
		for entry in world.street.doors:
			if absf(entry.angle)<.21:continue
			for venue in world.street.venues:
				if venue.kind not in ["cafe","restaurant","bar"] or venue.at.distance_squared_to(entry.center)>1.:continue
				var d=p.position.distance_squared_to(entry.center)
				if d<distance:
					distance=d
					cafe=entry
		speaker.position=cafe.center+Vector3.UP*1.5 if distance<324. else Vector3(7,2,14)
		speaker.volume_db=-80. if world.driving.car.radio.playing else (-4. if distance<324. else -19.)

