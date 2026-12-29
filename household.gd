extends Node
const HOME=1
const BAKERY=2
const ORIGIN=Vector3(0,320,0)
const ENTRIES=[Vector3.ZERO,Vector3(10.42,0,14),Vector3(10.42,0,32)]
const FOOD=["Хлеб","Булочка"]
const PRICES=[15,10]
var scene
var p
var room
var inside=0
var seller=preload("res://living.gd").Walker.new()
var wallet=500
var job=-1
var earnings=0
var stolen=[]
var robbery=null
var timer=0.
var pump_ready=-1.
var navigator=Label.new()
var check_time=0.
var nearby_glass=null
var bag=[0,0]
var hat=true
var radio=false
var path="user://ashford8.cfg"
var enabled=true
var checkpoint=0
var buttons=[]
var commands=[]
var info=Label.new()
var hints=Label.new()
var curtain=ColorRect.new()
var music=AudioStreamPlayer3D.new()
var latch=AudioStreamPlayer.new()
var time_left=0.
var age=0.
var wait=0.
var target=-1
var env=Environment.new()
var tap=-1
var venue=null
var venue_id=-1
var coat=0
var owned=1
var prepared=null
var prepared_kind=""
const LABELS={"flat":"В квартиру","garage":"В автосервис","restaurant":"В ресторан","cafe":"В кафе","bar":"В бар","clothes":"В ателье"}
const COLORS=["Графит","Синее","Рыжее"]

func setup(world):
	scene=world
	p=scene.player
	process_mode=Node.PROCESS_MODE_PAUSABLE
	enabled=not ("-s" in OS.get_cmdline_args() or "--script" in OS.get_cmdline_args() or DisplayServer.get_name()=="headless")
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("2a1e19")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy=.31
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=1.14
	env.adjustment_enabled=true
	env.adjustment_contrast=1.045
	env.adjustment_saturation=.94
	env.ambient_light_color=Color("dfdcef")
	add_child(music)
	music.stream=preload("res://audio/cafe.ogg")
	music.position=ORIGIN+Vector3(0,1.3,-3.)
	music.unit_size=4.
	music.volume_db=-9.
	add_child(latch)
	latch.stream=preload("res://audio/latch.wav")
	latch.volume_db=-14.
	for i in 2:
		var b=Button.new()
		scene.pad.add_child(b)
		b.mouse_filter=Control.MOUSE_FILTER_IGNORE
		b.add_theme_font_size_override("font_size",22)
		b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		b.offset_left=-351
		b.offset_right=-42
		b.offset_top=-337-i*82
		b.offset_bottom=b.offset_top+70
		var fill=StyleBoxFlat.new()
		fill.bg_color=Color(.085,.045,.028,.91)
		fill.set_border_width_all(2)
		fill.border_color=Color("bd975b")
		fill.set_corner_radius_all(9)
		b.add_theme_stylebox_override("normal",fill)
		b.add_theme_color_override("font_color",Color("fff0d4"))
		b.hide()
		buttons.append(b)
	for item in [info,hints]:
		scene.pad.add_child(item)
		item.mouse_filter=Control.MOUSE_FILTER_IGNORE
		item.add_theme_font_size_override("font_size",21)
		item.add_theme_constant_override("outline_size",4)
		var back=StyleBoxFlat.new()
		back.bg_color=Color(.052,.031,.023,.82)
		back.set_corner_radius_all(7)
		back.set_content_margin_all(4)
		item.add_theme_stylebox_override("normal",back)
		item.modulate=Color("ffe1ad")
		item.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		item.set_anchors_preset(Control.PRESET_CENTER_TOP)
		item.offset_left=-326
		item.offset_right=326
		item.offset_top=16 if item==info else 58
		item.offset_bottom=item.offset_top+34
		item.hide()
	scene.pad.add_child(navigator)
	navigator.set_anchors_preset(Control.PRESET_CENTER_TOP)
	navigator.offset_top=109
	navigator.offset_left=-296
	navigator.offset_right=296
	navigator.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	navigator.mouse_filter=Control.MOUSE_FILTER_IGNORE
	navigator.add_theme_color_override("font_color",Color("ffdc91"))
	navigator.add_theme_font_size_override("font_size",24)
	navigator.add_theme_constant_override("outline_size",6)
	navigator.hide()
	scene.pad.add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.mouse_filter=Control.MOUSE_FILTER_IGNORE
	curtain.color=Color(0,0,0,0)
	scene.street.label(Vector3(10.57,2.38,14.),1,"АРТУР    •    КВ.  3",.115).visibility_range_end=12
	scene.street.label(Vector3(10.57,2.38,32.),1,"ОТКРЫТО",.135).visibility_range_end=12
	if enabled and restore():scene.play.text="Продолжить"

func checkpoint_file():
	if not enabled:return true
	var cfg=ConfigFile.new()
	var data={"version":2,"earned":earnings,"stolen":stolen,"job":job,"fuel":scene.driving.fuel,"cash":wallet,"bread":bag[0],"roll":bag[1],"hat":hat,"radio":radio,"door":checkpoint,"room":inside if inside<=2 else 0,"hour":scene.winter.calendar.hour,"coat":coat,"owned":owned}
	for key in data:cfg.set_value("life",key,data[key])
	var tmp=path+".new"
	if cfg.save(tmp)!=OK:return false
	return DirAccess.rename_absolute(tmp,path)==OK

func restore():
	var cfg=ConfigFile.new()
	if cfg.load(path)!=OK:return false
	var d={}
	for k in ["version","cash","bread","roll","hat","radio","door","room","hour"]:
		if not cfg.has_section_key("life",k):return false
		d[k]=cfg.get_value("life",k)
	for k in ["version","cash","bread","roll","door","room"]:
		if typeof(d[k])!=TYPE_INT or d[k]<0 or d[k]>10000000:return false
	if d.version not in [1,2] or d.door>2 or d.room>2 or (d.room!=0 and d.room!=d.door):return false
	if typeof(d.hat)!=TYPE_BOOL or typeof(d.radio)!=TYPE_BOOL:return false
	if typeof(d.hour) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(d.hour) or d.hour<0 or d.hour>=24:return false
	var earned=cfg.get_value("life","earned",0) if d.version==2 else 0
	var done=cfg.get_value("life","stolen",[]) if d.version==2 else []
	var route_id=cfg.get_value("life","job",-1) if d.version==2 else -1
	var litres=cfg.get_value("life","fuel",32.) if d.version==2 else 32.
	if typeof(earned)!=TYPE_INT or earned<0 or earned>9999500 or d.cash+d.bread*15+d.roll*10>500+earned:return false
	if typeof(done)!=TYPE_ARRAY or done.size()>100 or not done.all(func(v):return typeof(v)==TYPE_STRING):return false
	if typeof(route_id)!=TYPE_INT or route_id not in [-1,0,1]:return false
	if typeof(litres) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(litres) or litres<0 or litres>40:return false
	earnings=earned
	stolen=done
	job=route_id
	scene.driving.fuel=litres
	wallet=d.cash
	bag=[d.bread,d.roll]
	hat=d.hat
	radio=d.radio
	p.equip("Fedora",hat)
	coat=clampi(int(cfg.get_value("life","coat",0)),0,2)
	owned=(int(cfg.get_value("life","owned",1))&7)|1|(1<<coat)
	p.recolor(coat)
	checkpoint=d.door
	if scene.winter.calendar.clock_mode==1:scene.winter.calendar.hour=d.hour
	if checkpoint!=0:place(d.room)
	return true

func show_note(message):
	hints.text=message
	time_left=3.1

func prepare(kind):
	if prepared_kind==kind:return
	if prepared:prepared.free()
	prepared_kind=kind
	var basic=kind in ["flat","home","bakery"]
	prepared=preload("res://room.gd").new() if basic else preload("res://venue98.gd").new()
	add_child(prepared)
	prepared.position=ORIGIN
	if basic:prepared.setup(scene,kind=="bakery")
	else:prepared.setup(scene,kind)
	prepared.hide()

func cross(dest):
	latch.play()
	place(dest)
	show_note(["Эшфорд","Квартира Артура","— Добрый день! Что вам положить?","Добро пожаловать!"][inside])
	if not checkpoint_file():show_note("Ошибка записи сохранения")

func threshold():
	if inside:
		var v=p.position-ORIGIN
		if absf(v.x)<.94 and v.z>3.18 and p.velocity.z>.1:cross(0)
		return
	if absf(absf(p.position.x)-10.15)>3. or scene.district_fx.carry or scene.district_fx.seat or robbery:return
	for i in [HOME,BAKERY]:
		if p.position.distance_squared_to(ENTRIES[i])<10.:
			approach(ENTRIES[i],i,null)
			return
	for shop in scene.street.venues:
		if p.position.distance_squared_to(shop.at)<10.:
			approach(shop.at,3,shop)
			return

func approach(at,dest,shop):
	prepare(shop.kind if shop else ("home" if dest==HOME else "bakery"))
	if absf(p.position.z-at.z)>.76 or absf(p.position.x)<10.12 or p.velocity.x*signf(at.x)<=0.:return
	for door in scene.street.doors:
		if door.opened and absf(door.angle)>.63 and door.center.distance_squared_to(at)<1.:
			venue=shop
			cross(dest)
			return

func place(dest):
	if room:
		room.free()
		room=null
	inside=dest
	var indoors=dest!=0
	if indoors and dest<=2:checkpoint=dest
	scene.street.visible=not indoors
	scene.city.visible=not indoors
	scene.driving.car.visible=not indoors
	scene.winter.sun.visible=not indoors
	scene.winter.snow.visible=not indoors and not scene.winter.use_gpu and scene.winter.snow.emitting
	scene.winter.gpu.visible=not indoors and scene.winter.use_gpu and scene.winter.gpu.emitting
	scene.city.set_physics_process(not indoors)
	for index in 3:scene.sound.get_child(index).stream_paused=indoors
	p.steam.visible=not indoors
	p.arm.spring_length=2.88 if indoors else 4.2
	p.arm.get_child(0).environment=env if indoors else null
	p.pending=Vector2.ZERO
	p.velocity=Vector3.ZERO
	scene.pad.reset()
	scene.end_run()
	if indoors:
		prepare(venue.kind if dest==3 else ("home" if dest==HOME else "bakery"))
		room=prepared
		prepared=null
		prepared_kind=""
		room.show()
		if dest==BAKERY:
			seller.merchant=true
			seller.visual=room.merchant
			if seller.hp==0:
				room.fallen=true
				room.merchant_body.collision_layer=0
				seller.visual.fall_pose(1.,1.,seller.push)
				seller.death=2.
		p.position=ORIGIN+Vector3(0,.045,1.81)
		p.pivot.rotation=Vector3(-.175,0,0)
	else:
		if venue!=null:
			p.position=venue.at-Vector3.RIGHT*signf(venue.at.x)*1.1+Vector3.UP*.035
			venue=null
		else:p.position=Vector3(9.23,.035,ENTRIES[checkpoint].z)
		p.pivot.rotation=Vector3(-.14,signf(p.position.x)*PI/2,0)
	p.model.rotation.y=p.pivot.rotation.y
	scene.driving.refresh()
	sync_radio()

func sync_radio():
	var on=inside==HOME and radio and scene.setting("Музыка")==1
	if on and not music.playing:music.play()
	if not on and music.playing:music.stop()

func scan_glass():
	nearby_glass=null
	for pane in scene.street.windows:
		if not pane.broken or pane.shop in stolen:continue
		if in_reach(pane):
			nearby_glass=pane
			return

func in_reach(pane):
	var delta=pane.to_local(p.position)
	return absf(delta.x)<pane.width*.5+.15 and delta.z>.02 and delta.z<1.84 and absf(delta.y)<2.45

func entry_actions(primary=[]):
	var door=scene.district_fx.door
	if door and p.position.distance_squared_to(door.center)<5.4:
		return primary+[["entry","Закрыть дверь" if door.opened else "Открыть дверь"]]
	return primary

func nearby():
	if scene.driving.mode!=scene.driving.WALK or wait>0.:return []
	if not inside:
		if scene.district_fx.seat or scene.district_fx.carry:return scene.district_fx.choices()
		for i in [HOME,BAKERY]:
			if p.position.distance_squared_to(ENTRIES[i])<3.65:return entry_actions([["home","В квартиру"] if i==HOME else ["shop","В пекарню"]])
		if robbery:return [["cancel","Отойти от кассы"]]
		if scene.events.scene!=null:
			var help=scene.events.commands()
			if not help.is_empty():return help
		for shop in scene.street.venues:
			if p.position.distance_squared_to(shop.at)<2.2:
				return entry_actions([["venue:"+str(scene.street.venues.find(shop)),LABELS[shop.kind]]])
		for telephone in scene.street.phones:
			if p.position.distance_squared_to(telephone)<3.8:
				return [["call","Позвонить диспетчеру"]] if job<0 else [["dispatch","Уточнить адрес"]]
		for i in scene.street.pumps.size():
			var pump=scene.street.pumps[i]
			if p.position.distance_squared_to(pump)>6.25:continue
			var actions=[]
			if job==i:actions.append(["deliver","Передать заказ  •  $2"])
			if scene.driving.car.position.distance_squared_to(pump)<27.:
				if scene.driving.car.power.patched or scene.driving.car.power.seized or scene.driving.car.dynamics.damage>.01 or scene.driving.car.dynamics.punctures>0 or true in scene.driving.car.broken or scene.driving.car.glazing.holes or scene.driving.car.fittings.leak>0.:actions.append(["repair98","Ремонт • $1"])
				if actions.size()<2:actions.append(["fill","До 5 л • 5¢/л"])
				if actions.size()<2:actions.append(["paint98","Покраска • 60¢"])
			return actions if actions else [["station","Узнать цену бензина"]]
		if nearby_glass and in_reach(nearby_glass) and nearby_glass.shop not in stolen:
			return [["rob","Ограбить магазин"]]
		var choices=scene.district_fx.choices()
		return choices if choices else entry_actions()
	var v=p.position-ORIGIN
	if (inside in [HOME,BAKERY] or (venue and venue.kind=="flat")) and room and v.z< -2. and absf(v.x)>2.24:
		var i=int(v.x>0.)
		return [["window"+str(i),"Закрыть окно" if room.opened[i] else "Открыть окно"]]
	if v.z>2.32 and absf(v.x)<1.22:return [["exit","На улицу"]]
	if inside==3 and venue.kind!="flat":
		if v.z>-.72 and v.z<1.6 and absf(v.x)<2.6:
			if venue.kind=="garage":
				if scene.driving.car.position.distance_to(venue.at)>12.:return [["park","Где оставить авто?"]]
				return [["repair98","Ремонт • $1"],["paint98","Покраска • 60¢"]]
			if venue.kind=="clothes":
				var options=[]
				for j in [1,2]:
					var c=(coat+j)%3
					options.append(["coat"+str(c),COLORS[c]+(" • надеть" if owned&(1<<c) else " • 75¢")])
				return options
			return {"bar":[["drink98","Напиток • 20¢"]],"cafe":[["meal98","Горячий обед • 35¢"]],"restaurant":[["dinner","Стейк • 55¢"],["meal98","Суп • 35¢"]]}[venue.kind]
		return []
	if inside==BAKERY:
		if seller.hp==0:return []
		if absf(v.x)<3.52 and v.z<1.46 and v.z>-.3:return [["bread","Хлеб   ·   15¢"],["roll","Булочка   ·   10¢"]]
		return []
	if v.x< -1.73 and v.z>1.49:return [["hat","Снять шляпу" if hat else "Надеть шляпу"]]
	if v.x< -1.76 and v.z<.64:return [["sleep","Спать 8 часов"]]
	if v.z< -1.33 and absf(v.x)<1.5:return [["radio","Выключить радио" if radio else "Включить радио"]]
	if v.x>1.46 and v.z<1.98:
		var items=[]
		for i in 2:
			if bag[i]>0:items.append(["eat"+str(i),"Съесть  ·  "+FOOD[i]])
		return items if items else [["empty","Осмотреть стол"]]
	return [["save","Сохранить игру"]]

func use(cmd):
	var valid=false
	for item in nearby():
		if item[0]==cmd:valid=true
	if not valid:return
	if scene.district_fx.act(cmd):return
	if cmd in ["window0","window1"]:
		var i=int(cmd=="window1")
		room.opened[i]=not room.opened[i]
		scene.district_fx.perform("push",.55)
		latch.play()
		return
	if cmd.begins_with("venue:"):
		venue=scene.street.venues[int(cmd.get_slice(":",1))]
		cross(3)
		return
	match cmd:
		"assist98":
			scene.events.assist()
			return
		"paint98":
			if wallet<60:
				show_note("Не хватает денег")
				return
			wallet-=60
			scene.driving.paint_next()
			show_note("Новая краска кузова")
		"repair98":
			if wallet<100:
				show_note("Не хватает денег")
				return
			wallet-=100
			scene.driving.service()
			show_note("Машина отремонтирована")
		"park":
			show_note("Оставьте машину в радиусе 12 м от входа")
			return
		"coat0","coat1","coat2":
			var c=int(cmd.right(1))
			if not (owned&(1<<c)):
				if wallet<75:
					show_note("Не хватает денег")
					return
				wallet-=75
				owned|=1<<c
			coat=c
			p.recolor(coat)
			room.merchant.speaking=1.5
			show_note("Артур сменил пальто")
		"drink98","meal98","dinner":
			var price={"drink98":20,"meal98":35,"dinner":55}[cmd]
			if wallet<price:
				show_note("Не хватает денег")
				return
			wallet-=price
			room.merchant.speaking=1.5
			scene.district_fx.perform("eat",1.9)
			scene.fight.hp=min(100,scene.fight.hp+{"drink98":12,"meal98":30,"dinner":55}[cmd])
			show_note("Артур отдохнул")
		"call","dispatch":
			if job<0:job=0 if p.position.z<0. else 1
			latch.play()
			show_note("Диспетчер • Доставьте пакет на АЗС. Оплата $2")
		"deliver":
			job=-1
			earnings+=200
			wallet+=200
			show_note("Заказ доставлен  •  +$2")
		"fill":
			var rig=scene.driving.car
			var litres=minf(5.,rig.power.TANK[rig.model_type]-scene.driving.fuel)
			if litres<=.001:
				show_note("Бак полон")
				return
			if age<pump_ready:return
			var cost=ceili(litres*5.)
			if wallet<cost:
				show_note("Не хватает денег")
				return
			wallet-=cost
			scene.driving.fuel+=litres
			pump_ready=age+.5
			latch.play()
			show_note("В баке %.1f л   •   Осталось $%.2f"%[scene.driving.fuel,wallet*.01])
		"station":
			show_note("Припаркуйтесь у колонки  •  5 л за 25¢")
		"rob":
			robbery=nearby_glass
			timer=2.4
			scene.fight.panic(robbery.position,19.)
			if scene.driving.car.position.distance_to(p.position)<8.:scene.driving.car.sound(preload("res://audio/honk.wav"),-13.)
			else:latch.play()
			return
		"cancel":
			robbery=null
			show_note("Вы отошли от кассы")
			return
		"home","shop","exit":
			cross({"home":HOME,"shop":BAKERY,"exit":0}[cmd])
			return
		"sleep":
			wait=.64
			target=-2
			scene.pad.reset()
			return
		"bread","roll":
			var i=int(cmd=="roll")
			if wallet<PRICES[i]:
				show_note("Не хватает денег")
				return
			wallet-=PRICES[i]
			bag[i]+=1
			room.merchant.speaking=1.4
			show_note("— Спасибо! С праздником!")
		"eat0","eat1":
			scene.district_fx.perform("eat",1.6)
			bag[int(cmd=="eat1")]-=1
			show_note("Артур перекусил")
		"hat":
			hat=not hat
			p.equip("Fedora",hat)
		"radio":
			if scene.setting("Музыка")==0:
				show_note("Включите музыку в настройках")
				return
			radio=not radio
			sync_radio()
		"empty":
			show_note("За свежим хлебом загляните в пекарню")
			return
		"save":show_note("Игра сохранена")
	if not checkpoint_file():show_note("Ошибка записи сохранения")

func route(e):
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_F,KEY_G]:
		var i=int(e.keycode==KEY_G)
		if i<commands.size():
			use(commands[i][0])
			return true
	if e is InputEventScreenDrag:return e.index==tap
	if not (e is InputEventScreenTouch or (e is InputEventMouseButton and not OS.has_feature("mobile") and e.button_index==1)):return false
	var index=e.index if e is InputEventScreenTouch else -2
	if not e.pressed:
		if index==tap:
			tap=-1
			return true
		return false
	if tap!=-1:return false
	for i in commands.size():
		if buttons[i].visible and buttons[i].get_global_rect().has_point(e.position):
			tap=index
			use(commands[i][0])
			return true
	return false

func _physics_process(dt):
	age+=dt
	if wait<=0. and scene.driving.mode==scene.driving.WALK and not scene.fight.active:threshold()
	time_left-=dt
	if wait>0.:
		wait=maxf(0.,wait-dt)
		curtain.color.a=1.-absf(wait-.32)/.32
		if wait<=.32 and target!=-1:
			if target==-2:
				var cal=scene.winter.calendar
				cal.hour=fposmod(cal.hour+8.,24.)
				if cal.clock_mode!=1:
					scene.cfg.set_value("video","Время",1)
					cal.configure(1,cal.sky_mode)
					scene.cfg.save(scene.path)
					scene.grid.get_node("Время").text="Время   ·   Авто"
				show_note("Прошло 8 часов  •  "+cal.label())
			else:
				place(target)
				show_note(["Эшфорд","Квартира Артура","— Добрый день! Что вам положить?","Добро пожаловать!"][inside])
			target=-1
			if not checkpoint_file():show_note("Ошибка записи сохранения")
	if room:
		room.update(dt,p.position-ORIGIN,scene.winter.calendar.daylight)
		if inside==BAKERY:
			if seller.hp==0:scene.city.settle(seller,dt)
			elif seller.hp<100:scene.city.injury(seller,dt)
		sync_radio()
	check_time-=dt
	if not inside and check_time<=0.:
		check_time=.17
		scan_glass()
	if robbery:
		if inside or not in_reach(robbery) or scene.driving.mode!=scene.driving.WALK or scene.fight.active:
			robbery=null
			show_note("Ограбление прервано")
		else:
			timer-=dt
			show_note("Остаться у кассы   %.1f с"%maxf(0.,timer))
			if timer<=0.:
				stolen.append(robbery.shop)
				robbery=null
				nearby_glass=null
				earnings+=125
				wallet+=125
				show_note("Касса опустела  •  +$1.25")
				if not checkpoint_file():show_note("Ошибка записи сохранения")
	navigator.visible=not inside and not scene.pad.clean and (job>=0 or scene.driving.fuel<5.)
	if navigator.visible:
		var goal=scene.street.pumps[job] if job>=0 else (scene.street.pumps[0] if p.position.z>0 else scene.street.pumps[1])
		var camera=get_viewport().get_camera_3d()
		if camera:
			var v=camera.global_basis.inverse()*(goal-p.global_position)
			var arrow=["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(atan2(v.x,-v.z)*4./PI),8)]
			navigator.text="%s   %s   •   %d м"%[arrow,"Доставка на АЗС" if job>=0 else "Заправка",roundi(goal.distance_to(p.position))]
			if goal.distance_to(p.position)<5. and scene.driving.mode==scene.driving.DRIVE:navigator.text="Остановитесь и выйдите у колонки"
	commands=nearby()
	var shown=not scene.fight.active and not scene.pad.clean and scene.driving.mode==scene.driving.WALK
	for i in 2:
		buttons[i].visible=shown and i<commands.size()
		if i<commands.size():buttons[i].text=commands[i][1]
	info.visible=shown and (inside!=0 or not commands.is_empty())
	if info.visible:info.text="%s   •   $%d.%02d   •   Хлеб %d   •   Булочки %d"%[scene.winter.calendar.label().left(5),wallet/100,wallet%100,bag[0],bag[1]]
	hints.visible=shown and (time_left>0. or (age<10. and not inside))
	if time_left<=0. and hints.visible:hints.text="Будка → заказ   •   АЗС → доставка и бензин"
	if time_left<=0. and shown and inside and commands.size()>0 and commands[0][0]=="save":
		hints.visible=true
		hints.text="Кровать  •  Шкаф  •  Радио  •  Стол  •  Выход у двери"
