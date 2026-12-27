extends Node
const HOME=1
const BAKERY=2
const ORIGIN=Vector3(0,320,0)
const ENTRIES=[Vector3.ZERO,Vector3(8.42,0,14),Vector3(8.42,0,32)]
const FOOD=["Хлеб","Булочка"]
const PRICES=[15,10]
var scene
var p
var room
var inside=0
var seller=preload("res://living.gd").Walker.new()
var wallet=500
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

func setup(world):
	scene=world
	p=scene.player
	process_mode=Node.PROCESS_MODE_PAUSABLE
	enabled=not ("-s" in OS.get_cmdline_args() or "--script" in OS.get_cmdline_args() or DisplayServer.get_name()=="headless")
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("2a1e19")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ccd9ff")
	env.ambient_light_energy=.31
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=1.12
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
	scene.pad.add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.mouse_filter=Control.MOUSE_FILTER_IGNORE
	curtain.color=Color(0,0,0,0)
	scene.street.label(Vector3(8.57,2.38,14.),1,"АРТУР    •    КВ.  3",.115).visibility_range_end=12
	scene.street.label(Vector3(8.57,2.38,32.),1,"ОТКРЫТО",.135).visibility_range_end=12
	if enabled and restore():scene.play.text="Продолжить"

func checkpoint_file():
	if not enabled:return true
	var cfg=ConfigFile.new()
	var data={"version":1,"cash":wallet,"bread":bag[0],"roll":bag[1],"hat":hat,"radio":radio,"door":checkpoint,"room":inside,"hour":scene.winter.calendar.hour}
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
		if typeof(d[k])!=TYPE_INT or d[k]<0 or d[k]>500:return false
	if d.version!=1 or d.door>2 or d.room>2 or (d.room!=0 and d.room!=d.door):return false
	if typeof(d.hat)!=TYPE_BOOL or typeof(d.radio)!=TYPE_BOOL:return false
	if typeof(d.hour) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(d.hour) or d.hour<0 or d.hour>=24:return false
	if d.cash+d.bread*15+d.roll*10>500:return false
	wallet=d.cash
	bag=[d.bread,d.roll]
	hat=d.hat
	radio=d.radio
	p.equip("Fedora",hat)
	checkpoint=d.door
	if scene.winter.calendar.clock_mode==1:scene.winter.calendar.hour=d.hour
	if checkpoint!=0:place(d.room)
	return true

func show_note(message):
	hints.text=message
	time_left=3.1

func place(dest):
	if room:
		room.free()
		room=null
	inside=dest
	var indoors=dest!=0
	if indoors:checkpoint=dest
	scene.street.visible=not indoors
	scene.city.visible=not indoors
	scene.driving.car.visible=not indoors
	scene.winter.sun.visible=not indoors
	scene.winter.snow.visible=not indoors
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
		room=preload("res://room.gd").new()
		add_child(room)
		room.position=ORIGIN
		room.setup(scene,dest==BAKERY)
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
		p.position=Vector3(7.23,.035,ENTRIES[checkpoint].z)
		p.pivot.rotation=Vector3(-.14,PI/2,0)
	p.model.rotation.y=p.pivot.rotation.y
	scene.driving.refresh()
	sync_radio()

func sync_radio():
	var on=inside==HOME and radio and scene.setting("Музыка")==1
	if on and not music.playing:music.play()
	if not on and music.playing:music.stop()

func nearby():
	if scene.driving.mode!=scene.driving.WALK or wait>0.:return []
	if not inside:
		for i in [HOME,BAKERY]:
			if p.position.distance_squared_to(ENTRIES[i])<3.65:return [["home","В квартиру"] if i==HOME else ["shop","В пекарню"]]
		return []
	var v=p.position-ORIGIN
	if v.z>2.32 and absf(v.x)<1.22:return [["exit","На улицу"]]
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
	match cmd:
		"home","shop","exit","sleep":
			wait=.64
			target={"home":HOME,"shop":BAKERY,"exit":0,"sleep":-2}[cmd]
			scene.pad.reset()
			if cmd!="sleep":latch.play()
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
			show_note("За свежим хлебом загляните в Bakery")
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
				show_note(["Эшфорд","Квартира Артура","— Добрый день! Что вам положить?"][inside])
			target=-1
			if not checkpoint_file():show_note("Ошибка записи сохранения")
	if room:
		room.update(dt,p.position-ORIGIN,scene.winter.calendar.daylight)
		if inside==BAKERY:
			if seller.hp==0:scene.city.settle(seller,dt)
			elif seller.hp<100:scene.city.injury(seller,dt)
		sync_radio()
	commands=nearby()
	var shown=not scene.fight.active and not scene.pad.clean and scene.driving.mode==scene.driving.WALK
	for i in 2:
		buttons[i].visible=shown and i<commands.size()
		if i<commands.size():buttons[i].text=commands[i][1]
	info.visible=shown and inside!=0
	if info.visible:info.text="%s   •   $%d.%02d   •   Хлеб %d   •   Булочки %d"%[scene.winter.calendar.label().left(5),wallet/100,wallet%100,bag[0],bag[1]]
	hints.visible=shown and (time_left>0. or (age<10. and not inside))
	if time_left<=0. and hints.visible:hints.text="Квартира над BLUE NOTE   •   Пекарня за TAILOR"
	if time_left<=0. and shown and inside and commands.size()>0 and commands[0][0]=="save":
		hints.visible=true
		hints.text="Кровать  •  Шкаф  •  Радио  •  Стол  •  Выход у двери"
