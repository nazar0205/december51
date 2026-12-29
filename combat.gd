extends Node3D
const Sidearm=preload("res://sidearm.gd")
const CAP=[0,8,6]
const NAMES=["Кулаки","Пистолет","Револьвер"]
const W=Vector3.UP
var grip=preload('res://grip.gd').new()
var world
var p
var city
var cam
var panel
var buttons={}
var fingers={}
var moves={}
var effects=preload("res://impact99.gd").new()
var counter=0.
var grapple=0.
var grabbed
var recoil_stack=0.
var keys={KEY_Q:"swap",KEY_R:"load",KEY_SPACE:"fist",KEY_X:"block",KEY_C:"cover",KEY_ALT:"dodge",KEY_Z:"aim",KEY_J:"gun"}
var idle=0.
var last_victim
var last_time=0.
var firearm=1
var active=false
var weapon=0
var hp=100
var ammo=[0,8,6]
var aim=false
var sight=0.
var block=false
var duck=false
var duck_anchor=Vector3.ZERO
var high=false
var peek=Vector3.ZERO
var lean=0.
var dodge=0.
var side=1.
var punch=0.
var combo=0
var chain=0.
var queued=false
var struck=false
var cooldown=0.
var loading=0.
var duration=1.
var recoil=0.
var flinch=0.
var down=0.
var blend=0.
var crouch=0.
var guard=0.
var reticle=0.
var notice=""
var expiry=0.
var guns=[]
var foes=[]
var hits=0
var shards=CPUParticles3D.new()
var shots=0
var attacks=0
var players=[]
var noises=[]
var slot=0
var trigger=0.
var display=""
signal effect(id)

func setup(scene):
	process_mode=Node.PROCESS_MODE_PAUSABLE
	process_physics_priority=6
	world=scene
	p=scene.player
	city=scene.city
	city.provoked.connect(retaliate)
	cam=p.arm.get_child(0)
	# Prepare the wrist mesh once while the initial menu loads.
	grip.close(p.skeleton)
	grip.restore(p.skeleton)
	panel=Control.new()
	scene.pad.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.draw.connect(paint)
	button("gun","Пистолет",319,107)
	button("load","Зарядить",487,107)
	button("fist","Кулак",319,202)
	add_child(effects)
	for spec in [["block","Блок",490,202],["dodge","Уклон",660,202],["grab","Захват",660,107]]:
		button(spec[0],spec[1],spec[2],spec[3])
		moves[spec[0]]=buttons[spec[0]]
		buttons.erase(spec[0])
		moves[spec[0]].hide()
	for i in 4:
		var g=Sidearm.new()
		add_child(g)
		g.build(i==1)
		g.hide()
		guns.append(g)
		var a=AudioStreamPlayer3D.new()
		a.max_distance=38.
		a.volume_db=-8.
		add_child(a)
		players.append(a)
		noises.append(noise(i))
	noises.append(noise(4))
	for k in range(5,9):noises.append(noise(k))
	add_child(shards)
	shards.emitting=false
	shards.one_shot=true
	shards.amount=31
	shards.lifetime=.57
	shards.explosiveness=.98
	shards.gravity=Vector3.DOWN*10.
	shards.spread=87.
	shards.initial_velocity_min=.5
	shards.initial_velocity_max=2.7
	shards.angular_velocity_min=-620.
	shards.angular_velocity_max=620.
	shards.scale_amount_min=.34
	shards.scale_amount_max=1.48
	shards.mesh=PrismMesh.new()
	shards.mesh.size=Vector3(.034,.059,.006)
	var glass=StandardMaterial3D.new()
	glass.albedo_color=Color("bdd9ef")
	glass.emission_enabled=true
	glass.emission=Color("6b8fa5")
	shards.mesh.material=glass
	shards.cast_shadow=0
	refresh()

func noise(k):
	var wav=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=22050
	var bytes=PackedByteArray()
	bytes.resize(22050)
	var rng=RandomNumberGenerator.new()
	rng.seed=1951+k
	var low=0.
	for i in 11025:
		var t=i/22050.
		var r=rng.randf_range(-1.,1.)
		low=lerpf(low,r,.19)
		var v=(.51*sin(450*t+6.*(1.-exp(-t*47.)))+low)*exp(-t*29.)
		if k in [1,2]:v=(r*.55*exp(-48.*t)+low*1.63*exp(-10.*t)+.38*sin((560.-k*91.)*t)*exp(-17.*t))
		if k==3:v=r*.45*(exp(-t*92.)+exp(-absf(t-.145)*105.))
		if k==4:
			var sparkle=sin(21400.*t)+sin(27731.*t)+sin(11312.*t)
			v=(r-low)*exp(-t*14.)+.17*sparkle*(exp(-t*11.)+.57*exp(-absf(t-.138)*30.)+.4*exp(-absf(t-.238)*26.))
		if k==5:v=.66*sin(593.*t)*exp(-44.*t)+(r-low)*.47*exp(-4.3*t)
		if k==6:v=(low+sin(970.*t)*.56)*exp(-t*36.)+r*.25*exp(-absf(t-.07)*85.)
		if k==7:v=.4*(sin(8500.*t)+sin(14300.*t))*exp(-t*16.)+r*exp(-t*90.)
		if k==8:v=(r-low)*exp(-t*50.)+.5*low*exp(-t*15.)
		if k in [1,2]:
			for delay in [.094,.213,.33]:
				if t>delay:v+=low*.36*exp(-(t-delay)*18.)*(1.-delay*2.)
		bytes.encode_s16(i*2,int(clampf(v,-1.,1.)*28000.))
	wav.data=bytes
	return wav

func sound(k,pos):
	effect.emit(k)
	if DisplayServer.get_name()=="headless":return
	slot=(slot+1)%4
	var a=players[slot]
	a.position=pos
	a.stream=noises[k]
	a.play()

func button(id,title,x,y):
	var b=Button.new()
	panel.add_child(b)
	b.mouse_filter=Control.MOUSE_FILTER_IGNORE
	b.focus_mode=Control.FOCUS_NONE
	b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	b.offset_left=-x-76
	b.offset_right=-x+76
	b.offset_top=-y-36
	b.offset_bottom=-y+36
	b.text=title
	b.add_theme_font_size_override("font_size",22)
	var s=StyleBoxFlat.new()
	s.bg_color=Color(.055,.041,.034,.82)
	s.set_corner_radius_all(17)
	s.set_border_width_all(2)
	s.border_color=Color("c69f6a")
	b.add_theme_stylebox_override("normal",s)
	b.add_theme_color_override("font_color",Color("fff1d2"))
	buttons[id]=b

func allowed():
	return world.driving.mode==world.driving.WALK and world.life.inside in [0,world.life.BAKERY] and world.life.wait<=0.

func refresh():
	panel.visible=allowed() and not world.pad.clean
	buttons.gun.text=NAMES[firearm]
	buttons.load.text="Зарядить" if loading<=0. else "Заряжаю"
	panel.queue_redraw()

func paint():
	var center=panel.size*.5
	if not active:
		panel.draw_circle(center,3.8,Color(0,0,0,.43))
		panel.draw_circle(center,2.,Color(1.,.96,.79,.78))
		return
	var ink=Color("ffe7ba")
	var font=ThemeDB.fallback_font
	var row=Vector2(50,201 if world.hud.visible else 99)
	panel.draw_rect(Rect2(row-Vector2(9,24),Vector2(296,49)),Color(0,0,0,.72))
	panel.draw_string(font,row,display,HORIZONTAL_ALIGNMENT_LEFT,-1,20,ink)
	panel.draw_rect(Rect2(row+Vector2(0,9),Vector2(2.76*hp,7)),Color("cc5741"))
	if expiry>0.:panel.draw_string_outline(font,Vector2(0,157),notice,HORIZONTAL_ALIGNMENT_CENTER,panel.size.x,23,6,Color.BLACK)
	if expiry>0.:panel.draw_string(font,Vector2(0,157),notice,HORIZONTAL_ALIGNMENT_CENTER,panel.size.x,23,ink)
	if weapon and aim:
		for v in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			var a=center+v*(6.+recoil*13.)
			panel.draw_line(a,a+v*11,Color.BLACK,5.)
			panel.draw_line(a,a+v*11,Color.WHITE,2.)
		if reticle>0.:panel.draw_arc(center,24.,0,TAU,24,Color("ff825d"),3.)
	if flinch>.15:panel.draw_rect(Rect2(Vector2.ZERO,panel.size),Color(.78,.09,.04,flinch*.45),false,23.)
	if last_time>0. and last_victim and is_instance_valid(last_victim.visual) and not last_victim.engaged:
		var v=last_victim.visual.global_position+W*2.
		if not cam.is_position_behind(v):
			var at=cam.unproject_position(v)-Vector2(36,0)
			panel.draw_rect(Rect2(at,Vector2(72,7)),Color.BLACK)
			panel.draw_rect(Rect2(at,Vector2(.72*last_victim.hp,7)),Color("eb7255"))
	for f in foes:
		var pos=f.w.visual.position+W*2.03
		if not cam.is_position_behind(pos) and f.seen:
			var at=cam.unproject_position(pos)
			panel.draw_rect(Rect2(at-Vector2(28,0),Vector2(56,6)),Color.BLACK)
			panel.draw_rect(Rect2(at-Vector2(28,0),Vector2(.56*f.life,5)),Color("eb7255"))

func tell(s):
	notice=s
	expiry=1.6
	panel.queue_redraw()

func route(e):
	if e is InputEventKey and not e.echo and keys.has(e.keycode) and allowed():
		var id=keys[e.keycode]
		if world.life.inside and id not in ["gun","fist","load"]:return false
		if e.pressed:action(id)
		elif id=="block":block=false
		return true
	if e is InputEventScreenDrag:
		if fingers.get(e.index)=="gun":p.look(e.relative)
		return fingers.has(e.index)
	var finger=-2
	var press=false
	if e is InputEventScreenTouch:
		finger=e.index
		press=e.pressed and not e.canceled
	elif e is InputEventMouseButton and not OS.has_feature("mobile") and e.button_index==1:press=e.pressed
	else:return false
	if not press:
		if not fingers.has(finger):return false
		if fingers[finger]=="block":block=false
		fingers.erase(finger)
		return true
	if not panel.visible or not allowed():return false
	for id in moves:
		if moves[id].visible and moves[id].get_global_rect().has_point(e.position):
			fingers[finger]=id
			action(id)
			return true
	for id in buttons:
		if buttons[id].visible and buttons[id].get_global_rect().has_point(e.position):
			fingers[finger]=id
			action(id)
			return true
	return false

func cancel_input():
	trigger=0.
	fingers.clear()
	block=false
	queued=false

func reset():
	grapple=0.
	grabbed=null
	counter=0.
	for b in moves.values():b.hide()
	if down>0.:hp=100
	down=0.
	flinch=0.
	recoil=0.
	cooldown=0.
	expiry=0.
	grip.restore(p.skeleton)
	active=false
	last_time=0.
	weapon=0
	sight=0.
	aim=false
	duck=false
	p.stance=false
	p.immobilized=false
	p.slip=Vector3.ZERO
	loading=0.
	punch=0.
	dodge=0.
	chain=0.
	combo=0
	blend=0.
	crouch=0.
	lean=0.
	guard=0.
	cancel_input()
	for g in guns:g.hide()
	for f in foes:release(f)
	foes.clear()
	refresh()

func action(id):
	if not allowed() or down>0.:return
	if not active:
		active=true
		grip.close(p.skeleton)
		blend=0.
	idle=2.1
	if grapple>0.:return
	if trigger>0.:return
	if id=="grab":
		for f in foes:
			if not f.ranged and f.w.visual.position.distance_to(p.position)<1.65 and not ray(p.position+W,f.w.visual.position+W):
				grabbed=f.w
				grapple=.58
				f.stun=.38
				f.clock=1.2
				block=false
				tell("Захват")
				break
		return
	if id=="cover":cover()
	if loading>0. or dodge>0.:return
	if id in ["hit","fist"] and punch>0.:
		queued=true
		return
	if punch>0.:return
	if id=="fist":
		aim=false
		weapon=0
		id="hit"
	elif id in ["gun","load"]:
		weapon=firearm
		if id=="gun":
			if cooldown>0.:return
			assist()
			id="hit"
	match id:
		"swap":
			firearm=3-firearm
			weapon=firearm
			aim=false
			block=false
			combo=0
			sound(3,p.position)
		"aim":
			aim=not aim
			if aim:assist()
		"block":block=weapon==0
		"dodge":
			duck=false
			side=signf(p.move.x) if absf(p.move.x)>.15 else -side
			dodge=.43
		"load":reload_gun()
		"hit":
			if weapon:
				var raising=not aim
				if not aim:aim=true
				if ammo[weapon]==0:reload_gun()
				elif cooldown<=0. and trigger<=0.:trigger=(.11 if not duck else .25) if raising else .001
			else:jab()
	refresh()

func reload_gun():
	if not weapon or ammo[weapon]==CAP[weapon]:return
	duration=1.32 if weapon==1 else 1.94
	loading=duration
	aim=false
	sound(3,p.position)
	tell("Перезарядка…")

func ray(a,b,mask=13):
	if a.distance_squared_to(b)<.00001:return {}
	var q=PhysicsRayQueryParameters3D.create(a,b,mask)
	q.hit_from_inside=true
	if world.life.inside==world.life.BAKERY and world.life.room:q.exclude=[world.life.room.merchant_body.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q)

func cover():
	if duck:
		duck=false
		refresh()
		return
	var start=p.position+W*.74
	var near={}
	var dist=1.85
	for i in 12:
		var h=ray(start,start+Vector3.FORWARD.rotated(W,i*PI/6.)*dist,9)
		if h and absf(h.normal.y)<.2 and h.normal.length()>.9:
			dist=start.distance_to(h.position)
			near=h
	if not near:
		tell("Подойдите к машине или стене")
		return
	duck_anchor=p.position
	high=not ray(start+W*.95,near.position+W*.95-near.normal*.22,9).is_empty()
	peek=Vector3.ZERO
	if high:
		var tangent=near.normal.cross(W)
		for d in [.48,.84,1.18]:
			for s in [-1,1]:
				var shift=tangent*d*s
				var eye=start+W*.79
				if not ray(eye,eye+shift) and not ray(eye+shift,near.position+W*.79+shift-near.normal*.34):
					peek=shift
					break
			if peek.length()>.1:break
		if peek==Vector3.ZERO:tell("Для выстрела подойдите к углу")
	duck=true
	aim=false
	refresh()

func panic(pos,radius,kind="shot"):
	if world:world.crowd.panic(pos,radius)
	if world.quarters and kind!="crash":world.quarters.report(pos,kind,radius)
	for w in city.walkers+city.extras:
		if w.hp==0 or w.engaged or w.recovery>0. or w.visual.position.distance_squared_to(pos)>radius*radius:continue
		w.danger=pos
		w.memory_until=city.time+22.
		w.memory_position=pos
		w.alert_until=city.time+5.
		city.frighten(w,4.)
		if not w.in_road and absf(w.s)>8.:
			var away=signf((w.visual.position-pos).dot(w.axis))
			if away and away!=w.sign_dir:
				w.shift+=.58*w.sign_dir
				w.sign_dir=away
	for c in city.traffic.cars:
		if c.body.position.distance_squared_to(pos)<radius*radius*.6724:
			c.alarm=maxf(c.alarm,.52+.16*(c.index%4))
			if kind=="shot":c.flee=5.

	if kind=="crash" and world.quarters:world.quarters.report(pos,kind,radius)

func targets():
	if world.life.inside:return [world.life.seller]
	return city.walkers+city.extras

func assist():
	# Do not pull a carefully placed wheel or window shot onto a bystander.
	if weapon and not world.life.inside:
		var eye0=cam.project_ray_origin(get_viewport().get_visible_rect().size*.5)
		var prop=bullet_wall(eye0,eye0-cam.global_basis.z*36.)
		if prop and (prop.collider.has_method("burst") or prop.collider.has_method("shatter")):return
		var aimed=world.street.garage.trace(eye0,eye0-cam.global_basis.z*36.)
		if aimed:return
	var best=.978 if weapon else .49
	var choice=null
	var eye=p.global_position+W*1.5
	for w in targets():
		if w.hp<=0 or w.recovery>0. or not w.visual.visible:continue
		var point=w.visual.global_position+W*1.19
		var v=point-eye
		if v.length_squared()>(625. if weapon else 2.56):continue
		var score=v.normalized().dot(-p.pivot.basis.z)
		if score>best and not ray(eye,point):
			best=score
			choice=w
	if choice!=null:focus(choice)

func focus(w):
	p.pending=Vector2.ZERO
	var v=w.visual.global_position+W*1.22-p.pivot.global_position
	p.pivot.rotation.y=atan2(-v.x,-v.z)+(atan2(.32,maxf(.7,v.length())) if weapon else 0.)
	p.pivot.rotation.x=atan2(v.y,v.slide(W).length()+p.camera_distance)

func bullet_wall(a,b):
	if world.life.inside:return ray(a,b)
	var q=PhysicsRayQueryParameters3D.create(a,b,13|128)
	q.hit_from_inside=true
	q.exclude=world.street.garage.exclude
	return get_world_3d().direct_space_state.intersect_ray(q)

func fire():
	var line=-cam.global_basis.z
	var eye=cam.project_ray_origin(get_viewport().get_visible_rect().size*.5)
	var end=eye+line*57.
	var wall=bullet_wall(eye,end)
	var through=null
	if wall and wall.collider.get("kind")=="crate":
		through=wall.collider
		var q=PhysicsRayQueryParameters3D.create(wall.position+line*.01,end,13|128)
		var skip=world.street.garage.exclude.duplicate()
		skip.append(through.get_rid())
		q.exclude=skip
		wall=get_world_3d().direct_space_state.intersect_ray(q)
	if wall:end=wall.position
	var target=null
	var best=eye.distance_to(end)
	for w in targets():
		if w.hp<=0 or w.recovery>0. or not w.visual.visible:continue
		var along=(w.visual.global_position-p.position).dot(line)
		if along<0. or along>best+1.:continue
		var head=w.visual.sk.to_global(w.visual.sk.get_bone_global_pose(w.visual.bones.Head).origin)
		var v=head-eye
		var distance=v.dot(line)
		if distance<.1 or distance>best:continue
		var gap=eye+line*distance-head
		if gap.slide(W).length()<.39 and gap.y<.24 and gap.y> -1.38:
			best=distance
			target=w
			end=eye+line*distance
	var muzzle=p.position+W*(1.55-crouch*.62)+peek*lean
	if high and duck and ray(p.position+W*1.4,muzzle):muzzle=p.position+W*1.4
	# First find the crosshair target, then recheck from the hand for low cover.
	var vehicle={}
	var fleet=world.street.garage
	if not world.life.inside:
		vehicle=fleet.trace(eye,end)
		if vehicle:
			target=null
			end=vehicle.position
	var barrier=bullet_wall(muzzle,end)
	if through and barrier and barrier.collider==through:
		through.burst(line)
		sound(6,through.position)
		var q=PhysicsRayQueryParameters3D.create(muzzle,end,13|128)
		var skip=world.street.garage.exclude.duplicate()
		skip.append(through.get_rid())
		q.exclude=skip
		barrier=get_world_3d().direct_space_state.intersect_ray(q)
	if barrier:
		target=null
		vehicle={}
		end=barrier.position
		tell("Преграда")
	if not world.life.inside:
		var close=fleet.trace(muzzle,end)
		if close and close.position.distance_to(end)>.015:
			target=null
			vehicle=close
	if vehicle:
		var kind=fleet.impact(vehicle)
		if vehicle.car.driver and kind=="":vehicle.car.driver.dynamics.damage=minf(1.,vehicle.car.driver.dynamics.damage+.085)
		if kind=="":effects.mark(vehicle.car.node,vehicle.position,-line,true)
		if kind=="lens":
			tell("Фара разбита")
			reticle=.17
		if kind=="":sound(7,vehicle.position)
		if kind in ["glass","lens"]:
			shards.global_position=vehicle.position
			shards.direction=line+W*.52
			shards.restart()
			shards.emitting=true
			sound(4,vehicle.position)
			reticle=.17
		elif kind=="tyre":
			sound(5,vehicle.position)
			tell("Шина пробита")
			reticle=.17
	if not vehicle and target==null and not world.life.inside:
		var hit=barrier if barrier else wall
		if hit and hit.position.distance_to(end)<.04 and not hit.collider.has_method("shatter"):
			var material=hit.collider.get("kind")
			var wood=material in ["bench","fence","crate"] or hit.collider.has_method("swing")
			var metal=hit.collider.has_method("burst") and not wood and material!="bottle"
			sound(6 if wood else (7 if metal else 8),hit.position)
			effects.mark(hit.collider,hit.position,hit.normal,metal,wood)
		if hit and hit.collider.has_method("shatter") and hit.position.distance_to(end)<.04:
			hit.collider.shatter()
			shards.global_position=hit.position
			shards.direction=-line+W*.2
			shards.restart()
			shards.emitting=true
			sound(4,hit.position)
			tell("Витрина разбита")
			reticle=.17
			panic(hit.position,14.)
		if hit and hit.collider.has_method("burst") and hit.position.distance_to(end)<.04:
			if hit.collider.burst(line):
				tell("Объект повреждён" if hit.collider.get("kind")!=null else ("Гидрант пробит" if hit.collider.water else "Почтовый ящик пробит"))
				reticle=.17
				panic(hit.position,7.)
	shots+=1
	ammo[weapon]-=1
	cooldown=.27 if weapon==1 else .49
	recoil=1.
	guns[weapon-1].timer=.097
	recoil_stack=minf(2.4,recoil_stack+.65)
	p.pending.y-=(7. if weapon==1 else 12.)*(1.+recoil_stack*.15)
	p.pending.x+=sin(shots*2.39)*recoil_stack*2.8
	sound(weapon,p.position)
	panic(p.position,23.)
	if target!=null:
		var y=end.y-target.visual.global_position.y
		target.zone="leg" if y<.84 else ("head" if y>1.48 else "body")
		damage(target,49 if weapon==1 else 74,true)
	refresh()

func jab():
	assist()
	if duck:duck=false
	block=false
	combo=combo%3+1 if chain>0. else 1
	duration=[0.,.39,.46,.61][combo]
	punch=duration
	struck=false
	chain=duration+.55
	queued=false

func strike():
	var best=1.35
	var target=null
	for w in targets():
		if w.hp<=0 or w.recovery>0. or (w.route<0 and w.index>=32):continue
		var diff=w.visual.global_position-p.position
		if diff.length()<best and diff.normalized().dot(-p.model.basis.z)>.47 and not ray(p.position+W,w.visual.global_position+W):
			target=w
			best=diff.length()
	panic(p.position,9.,"fight")
	if target!=null:
		if counter>0.:
			for f in foes:
				if f.w==target:f.stun=.31
			damage(target,43)
			counter=0.
			tell("Контрудар")
		else:damage(target,[0,24,32,55][combo])
		sound(0,target.visual.position)

func damage(w,amount,shot=false):
	if w.hp<=0:return
	var opponent=null
	for f in foes:
		if f.w==w:
			opponent=f
			break
	if opponent and opponent.swings>0 and not shot and opponent.stun<=0. and opponent.energy>=.3 and opponent.clock<.53:
		opponent.energy-=.3
		opponent.defend=.33
		opponent.clock=.35
		opponent.evade=(w.index+attacks)%2==1
		tell("Уклон" if opponent.evade else "Блок")
		return
	hits+=1
	last_victim=w
	last_time=1.6
	reticle=.19
	w.hp=maxi(0,w.hp-amount)
	w.wound=.55
	w.push=1. if (hits+w.index)%2 else -1.
	w.visual.next_pose=0.
	if not w.merchant:city.leave_chat(w)
	if opponent:
		opponent.life=w.hp
		opponent.stun=.38
		opponent.clock=maxf(.58,opponent.clock)
		if shot or w.hp<=20:
			release(opponent)
			foes.erase(opponent)
	if w.hp>0:
		if w.merchant:return
		if shot or w.hp<=20 or w.style==3 or foes.size()>=2:
			if not w.engaged:city.frighten(w,6.)
		elif not opponent:enlist(w,0)
		return
	w.speed=0.
	w.in_road=false
	if w.merchant:
		world.life.room.fallen=true
		world.life.room.merchant_body.collision_layer=0
	w.impulse=(w.visual.global_position-p.position).normalized()*(3.25 if shot else 2.1)+Vector3.RIGHT*w.push*.57
	if not w.merchant and city.busy_rigs<city.MAX_RIGS and p.position.distance_squared_to(w.visual.position)<196.:
		w.rig=preload("res://impact_rig.gd").new() if city.free_rigs.is_empty() else city.free_rigs.pop_back()
		w.rig.start(w.visual,w.impulse)
		w.rig.strike("Head" if w.zone=="head" else ("ShinL" if w.zone=="leg" else "Chest"),w.impulse*.57)
		city.busy_rigs+=1
	refresh()

func retaliate(w):
	if not allowed() or down>0. or foes.size()>=2 or w.engaged or w.hp<45:return
	if ray(w.visual.position+W,p.position+W):return
	if not active:
		active=true
		grip.close(p.skeleton)
		blend=0.
	idle=2.1
	enlist(w,0)
	tell("Эй, полегче!")

func enlist(w,i):
	city.leave_chat(w)
	w.engaged=true
	grip.close(w.visual.sk)
	w.visual.visible=true
	w.fear=0.
	w.visual.fear=0.
	w.visual.speaking=0.
	foes.append({"w":w,"life":w.hp,"swings":0,"energy":1.,"defend":0.,"evade":false,"ranged":i==1,"gun":guns[2+i],"clock":.79+.1*(w.index%4),"think":0.,"goal":w.visual.position,"seen":true,"stun":0.,"kick":0.,"state":"approach","shelter":Vector3.INF,"linger":0.})

func release(f):
	var w=f.w
	f.gun.hide()
	w.engaged=false
	grip.restore(w.visual.sk)
	w.s=w.visual.position.dot(w.axis)
	w.shift=w.visual.position.dot(w.lateral)-w.lane-w.sign_dir*.29
	w.in_road=absf(w.s)<city.CURB
	w.visual.next_pose=0.
	w.visual.pose("HandR",0.)
	city.frighten(w,3.)

func find_cover(at):
	var target=Vector3.INF
	var best=6.
	var view=p.position+W*1.51
	for i in 12:
		var dir=Vector3.FORWARD.rotated(W,i*PI/6.)
		var h=ray(at+W*.74,at+W*.74+dir*6.,9)
		if not h or h.normal.length()<.9:continue
		var point=h.position.slide(W)+h.normal*.57
		var d=point.distance_to(at)
		if d>=best or ray(at+W,point+W):continue
		if ray(view,point+W*.78) and not ray(view,point+W*1.56):
			target=point
			best=d
	return target

func tactics(f):
	var root=f.w.visual
	var pos=root.position
	var v=p.position-pos
	var gap=v.length()
	var dir=v.slide(W).normalized()
	f.seen=ray(pos+W*1.56,p.position+W*1.51+peek*lean).is_empty()
	f.goal=pos
	if (f.life<=30 and gap<8.) or (f.ranged and gap<3.):
		f.state="retreat"
		f.goal=pos-dir*3.
	elif not f.ranged:
		f.state="approach"
		if gap>1.14:
			var lead=p.velocity.slide(W).limit_length(4.)*clampf((gap-1.14)*.17,0.,.42)
			f.goal=p.position+lead-dir*1.03
		if gap<2.6 and (f.energy<.28 or (block and f.clock>.43)):
			f.state="circle"
			f.goal=pos+dir.cross(W)*(1. if (f.swings+f.w.index)%2 else -1.)-dir*.24
	elif f.linger>0.:
		f.state="hide"
		f.goal=f.shelter
	elif f.clock>1.02 and f.seen:
		f.shelter=find_cover(pos)
		if f.shelter!=Vector3.INF:
			f.goal=f.shelter
			f.state="hide"
			f.linger=minf(f.clock-.72,1.35)
	elif gap>14. or not f.seen:
		f.state="approach"
		f.goal=p.position-dir*3.
	else:f.state="aim"
	var delta=(f.goal-pos).slide(W)
	if delta.length()>.12 and ray(pos+W*.7,pos+W*.7+delta.normalized()*.89):
		f.goal=pos
		for angle in [1.32,-1.32,1.89,-1.89]:
			var step=delta.normalized().rotated(W,angle)
			if not ray(pos+W*.7,pos+W*.7+step*1.18):
				f.goal=pos+step
				break

func enemy(f,dt):
	var w=f.w
	var actor=w.visual
	var pos=actor.position
	var gap=p.position.distance_to(pos)
	if gap>32. or w.recovery>0. or (w.route<0 and maxf(absf(pos.x),absf(pos.z))>city.END):
		release(f)
		foes.erase(f)
		refresh()
		return
	f.think-=dt
	f.clock-=dt
	f.energy=minf(1.,f.energy+dt*(.24+.03*w.style))
	f.defend=maxf(0.,f.defend-dt)
	f.linger-=dt
	f.stun=maxf(0.,f.stun-dt)
	f.kick=maxf(0.,f.kick-dt*3.)
	if f.think<=0.:
		tactics(f)
		f.think=.21
	var step=(f.goal-pos).slide(W).limit_length(dt*(3.52 if f.state=="retreat" else 2.64))
	if f.stun>0. or (not f.ranged and gap<1.12 and f.state!="retreat"):step=Vector3.ZERO
	if step.length_squared()>.00001 and not ray(pos+W*.74,pos+W*.74+step.normalized()*.38):
		city.sweep(w,step)
	var dir=(p.position-pos).slide(W).normalized()
	var heading=dir if step.length()<.001 else step.normalized()
	actor.rotation.y=rotate_toward(actor.rotation.y,atan2(-heading.x,-heading.z),dt*8.)
	var ready=f.stun<=0. and down<=0. and -actor.basis.z.dot(dir)>.73 and gap<(19. if f.ranged else 1.53)
	if ready and f.energy>=.26 and f.clock<=0. and f.linger<=0. and f.state!="retreat":
		var eye=pos+W*(1.51 if f.ranged else 1.05)
		var dest=p.position+W*(1.23-crouch*.62)+peek*lean
		if not ray(eye,dest):
			f.kick=1.
			f.clock=2.76 if f.ranged else [1.32,1.12,.96,1.52][w.style]+.03*(w.index%3)
			f.energy-=.26
			attacks+=1
			f.swings+=1
			sound(1 if f.ranged else 0,pos)
			if f.ranged:
				f.gun.timer=.1
				panic(pos,16.)
			hurt(dir,f.ranged,w.index%5)
		else:f.clock=.38
	actor.next_pose=0.
	actor.animate(dt,step.length()/dt,0.,city.time,gap)
	var kick=sin(PI*f.kick)
	var wind=(1.-smoothstep(.05,.48,maxf(0.,f.clock))) if gap<2.1 else 0.
	var stun=sin(PI*f.stun/.38)
	if f.linger>0. and pos.distance_to(f.shelter)<.63:
		actor.sk.set_bone_pose_position(actor.bones.Hips,Vector3(0,.52,0))
		for s in ["L","R"]:
			actor.pose("Thigh"+s,-1.04)
			actor.pose("Shin"+s,2.08)
			actor.pose("Foot"+s,-1.04)
	actor.pose("Chest",.09-.36*stun,.31*stun+.29*(kick-wind),.2*stun)
	actor.pose("Head",-.18*stun,-.22*stun)
	if f.ranged:
		actor.pose("ArmR",-1.27-.18*f.kick,.14,-.07)
		actor.pose("ElbowR",-.38-.19*f.kick)
		actor.pose("ArmL",-.87,-.37,.03)
		actor.pose("ElbowL",-1.03)
		f.gun.visible=true
		f.gun.follow(actor.sk,actor.bones.HandR,-actor.basis.z,0.,dt)
	else:
		actor.pose("ArmR",-.28-1.08*kick+.37*wind,0.,-.16)
		actor.pose("ElbowR",-1.96+1.69*kick)
		actor.pose("ArmL",-.48,0.,.11)
		actor.pose("ElbowL",-1.78)
		if f.defend>0.:
			var strength=sin(PI*f.defend/.33)
			if f.evade:actor.pose("Chest",.22,0.,.54*strength)
			else:
				for arm in ["L","R"]:
					actor.pose("Arm"+arm,-.46-.31*strength)
					actor.pose("Elbow"+arm,-2.14)

func hurt(dir,ranged,power=2):
	if dodge>.07 and dodge<.38:
		tell("Уклонение")
		return
	if block and not ranged and dir.dot(p.model.basis.z)>.23:
		counter=.64
		tell("Блок • Ответьте ударом")
		return
	hp=maxi(0,hp-(16 if ranged else 9+power))
	flinch=1.
	if hp==0:
		duck=false
		aim=false
		punch=0.
		loading=0.
		dodge=0.
		down=3.1
		tell("Сбили с ног")
		cancel_input()

func _physics_process(dt):
	recoil_stack=maxf(0.,recoil_stack-dt*1.35)
	counter=maxf(0.,counter-dt)
	for b in moves.values():b.visible=active and weapon==0 and not world.life.inside and down<=0. and allowed() and not world.pad.clean
	if grapple>0.:
		grapple=maxf(0.,grapple-dt)
		if not grabbed or not grabbed.engaged or grabbed.recovery>0. or down>0.:grapple=0.
		elif grapple<=0.:
			grabbed.recovery=2.45
			grabbed.fall=.6
			grabbed.impulse=(grabbed.visual.position-p.position).normalized()*4.6
			grabbed.push=1.
			sound(0,grabbed.visual.position)
		else:
			var dir=(grabbed.visual.position-p.position).normalized()
			city.sweep(grabbed,dir*dt*(2.5 if grapple<.19 else -.38))
	if foes.is_empty() and down<=0. and hp<100 and Engine.get_physics_frames()%12==0:hp+=1
	if panel.visible!=(allowed() and not world.pad.clean):refresh()
	if not active:return
	if not allowed():
		reset()
		return
	if down>0.:
		down=maxf(0.,down-dt)
		if down<=0.:
			hp=100
			reset()
			return
	for i in range(foes.size()-1,-1,-1):enemy(foes[i],dt)
	idle=maxf(0.,idle-dt)
	last_time=maxf(0.,last_time-dt)
	if idle<=0. and loading<=0. and punch<=0. and not block and not duck and down<=0.:
		aim=false
		if foes.is_empty():
			blend=maxf(0.,blend-dt*6.)
			if blend==0.:reset()
			else:pose(dt)
			return
	expiry=maxf(0.,expiry-dt)
	chain=maxf(0.,chain-dt)
	if chain==0. and combo:
		combo=0
		refresh()
	recoil=maxf(0.,recoil-dt*3.86)
	flinch=maxf(0.,flinch-dt*2.7)
	reticle=maxf(0.,reticle-dt)
	cooldown=maxf(0.,cooldown-dt)
	if trigger>0.:
		trigger=maxf(0.,trigger-dt)
		if trigger<=0. and down<=0.:fire()
	dodge=maxf(0.,dodge-dt)
	if loading>0.:
		loading=maxf(0.,loading-dt)
		if loading<=0.:
			ammo[weapon]=CAP[weapon]
			tell("Готово")
			refresh()
	if punch>0.:
		punch=maxf(0.,punch-dt)
		if not struck and punch<duration*.55:
			struck=true
			strike()
		if punch<=0. and queued:
			jab()
			refresh()
	if duck and p.position.distance_to(duck_anchor)>.68:
		duck=false
		refresh()
	p.immobilized=down>0.
	p.stance=aim or punch>0. or block or duck or dodge>0.
	p.slip=p.model.basis.x*side*4.12*sin(PI*dodge/.43)
	if punch>0.:
		var step=.69
		for f in foes:step=minf(step,maxf(0.,(p.position.distance_to(f.w.visual.position)-.91)*4.))
		p.slip-=p.model.basis.z*step*sin(PI*punch/duration)
	sight=move_toward(sight,float(aim),dt*8.)
	blend=move_toward(blend,1.,dt*5.)
	guard=move_toward(guard,float(block),dt*9.)
	crouch=move_toward(crouch,float(duck and not aim),dt*4.)
	lean=move_toward(lean,float(duck and high and aim),dt*5.)
	pose(dt)
	display=NAMES[weapon]+"   "+(str(ammo[weapon])+" / "+str(CAP[weapon]) if weapon else "× "+str(combo))+"     ♥ "+str(hp)
	if city.frame%2==0:panel.queue_redraw()

func pose(dt):
	var sk=p.skeleton
	var feet=p.feet
	var t=1.-punch/duration if punch>0. else 0.
	var reach=smoothstep(.12,.46,t)*(1.-smoothstep(.48,.94,t))
	var pull=sin(minf(1.,t/.32)*PI)
	var hook=float(combo==3)
	var swing=1. if combo!=2 else -1.
	var slip=side*sin(dodge/.43*PI)
	var reload_phase=1.-loading/duration if loading>0. else 0.
	var reload_arc=sin(PI*reload_phase)
	var elapsed=1.-recoil
	var kick=smoothstep(.0,.21,elapsed)*(1.-smoothstep(.21,.8,elapsed))-.095*sin(PI*smoothstep(.6,1.,elapsed))
	var hit=sin(PI*flinch)
	var fall=smoothstep(0.,.59,3.1-down)*smoothstep(0.,.86,down)
	var root=sk.get_bone_pose_position(feet.hips)
	root.y-=.50*crouch+.132*absf(slip)+.078*guard+.8*fall
	root+=sk.global_basis.inverse()*peek*lean*.44
	sk.set_bone_pose_position(feet.hips,root)
	if crouch>0. or dodge>0. or lean>0. or guard>0.:
		for i in 2:
			var ids=feet.legs[i]
			feet.solve(ids,feet.goals[i],feet.bases[i],1.-2.*i)
	feet.rotate(feet.hips,Vector3(0.,swing*(pull*.12-reach*.25),1.52*fall))
	feet.rotate(feet.chest,Vector3(.1+.26*crouch+.23*guard+.18*reach-.27*hit-.09*kick,swing*(.24*pull-(.34+.31*hook)*reach),.46*slip+.19*hit+lean*.46*peek.dot(p.model.basis.x)))
	feet.rotate(feet.head,Vector3(-.12-.12*crouch,.26*reach*swing,-.28*slip-.16*hit+.12*guard*swing))
	for i in 2:
		var d=1.-i*2.
		var target=Vector3(.167*d,1.362+.161*guard,.314-.074*guard)
		if weapon:
			var lift=.36+.63*smoothstep(0.,1.,sight)-.35*(1.-blend)
			target=Vector3(.053*d,1.04+.463*lift+.14*kick,.25+.295*lift-.11*kick)
			target.y+=p.pivot.rotation.x*.37
			if i==0:target.z+=.052
			target=target.lerp(Vector3(.057*d,1.32-(.27*sin(TAU*reload_phase) if i==0 else 0.),.24),reload_arc)
		elif (i==0)==(combo!=2):
			target+=Vector3(-d*.21*reach+.21*d*hook*pull,.14*reach-.11*pull,.45*reach-.15*pull-.11*hook*reach)
		if grapple>0.:target=Vector3(.19*d,1.38,.42+.23*smoothstep(.32,.54,.58-grapple))
		if loading>0. and i==0:
			target.x+=.14*sin(PI*reload_phase)
			target.y-=.22*sin(PI*smoothstep(.12,.58,reload_phase))
		target.y-=.5*crouch+.113*absf(slip)
		target.x-=.21*slip
		world.driving.reach(i,sk.to_global(target)+peek*lean*.79,blend*(1.-fall))
	for i in 2:
		guns[i].visible=weapon==i+1 and down<=0. and blend>.19
		if guns[i].visible:
			var dir=-p.pivot.basis.z if aim else (-p.model.basis.z-W*.42).normalized()
			guns[i].follow(sk,feet.legs[1][6],dir.rotated(p.pivot.global_basis.x,.074*kick),reload_phase,dt)
	if lean>0.:
		var delta=peek.dot(cam.global_basis.x)*lean
		var point=cam.global_position+cam.global_basis.x*delta
		if not ray(cam.global_position,point):cam.h_offset=delta
	if aim:cam.fov=lerpf(cam.fov,38.,1.-exp(-14.*dt))

