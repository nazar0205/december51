extends Node3D
var district_fx=preload("res://streetlife.gd").new()
var events=preload("res://events98.gd").new()
var fight=preload('res://combat.gd').new()
var life=preload("res://household.gd").new()
var street=preload("res://street.gd").new()
var driving=preload("res://drive.gd").new()
var city=preload("res://living.gd").new()
var quarters=preload("res://quarters.gd").new()
var player=preload("res://player.gd").new()
var foot_shadow:MeshInstance3D
var winter=preload("res://winter.gd").new()
var pad=preload("res://touch.gd").new()
var menu=VBoxContainer.new()
var hud=Label.new()
var fps=Label.new()
var overlay=ColorRect.new()
var cfg=ConfigFile.new()
var path="user://foundation.cfg"
var timing=preload("res://frame_stats.gd").new()
var elapsed=0.0
var count=0
var play:Button
var run:Button
var held_time=0.
var holding=false
var run_finger=-1
var sound=preload("res://ambience.gd").new()
var options={"Качество":["Low","Medium","High","Ultra"],"Масштаб":["70%","90%","100%","Авто"],"Тени":["выкл","вкл"],"Снег":["выкл","средний","густой"],"Метрики":["выкл","вкл"],"Камера":["0.65","1.0","1.5"],"Кнопки":["S","M","L"],"Видимость":["35%","70%","100%"],"Интерфейс":["скрыт","виден"],"Экспозиция":["−","0","+"],"Цвет":["холодный","нейтр.","тёплый"],"Музыка":["выкл","вкл"],"Время":["Рассвет","Авто","День","Закат","Ночь"],"Погода":preload("res://almanac.gd").SKY}
var adaptive=false
var sample_time=0.0
var sample_frames=0
var fast_windows=0
var gpu_samples:=0
var gpu_ms:=0.
var grid=GridContainer.new()

func button(parent,title,action):
	var b=Button.new()
	b.text=title
	b.custom_minimum_size=Vector2(160,63)
	b.add_theme_font_size_override("font_size",22)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	player.process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(street)
	foot_shadow=street.shade(Vector3.ZERO,.98,.79)
	add_child(winter)
	player.position=Vector3(0,.02,8)
	add_child(player)
	add_child(sound)
	player.footfall.connect(sound.step)
	add_child(city)
	city.setup(street,player)
	quarters.process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(quarters)
	quarters.setup(self)
	var ui=CanvasLayer.new()
	add_child(ui)
	ui.add_child(pad)
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.turn.connect(driving.look)
	var pause=button(pad,"Пауза",pause_game)
	pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause.position+=Vector2(-45,30)
	run=button(pad,"Бег",toggle_run)
	run.button_down.connect(begin_run)
	run.button_up.connect(end_run)
	run.toggle_mode=true
	if OS.has_feature("mobile"):run.mouse_filter=Control.MOUSE_FILTER_IGNORE
	run.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	run.position-=Vector2(64,78)
	add_child(driving)
	driving.setup(self)
	sound.setup_city(self)
	pad.add_child(hud)
	pad.add_child(fps)
	fps.position=Vector2(50,24)
	fps.mouse_filter=Control.MOUSE_FILTER_IGNORE
	fps.add_theme_font_size_override("font_size",24)
	fps.add_theme_constant_override("outline_size",7)
	var backing=StyleBoxFlat.new()
	backing.bg_color=Color(.017,.027,.049,.79)
	backing.set_corner_radius_all(7)
	backing.set_content_margin_all(7)
	fps.add_theme_stylebox_override("normal",backing)
	fps.text="— FPS"
	hud.position=Vector2(50,73)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.add_theme_font_size_override("font_size",19)
	hud.add_theme_constant_override("outline_size",6)
	ui.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color=Color(.018,.04,.08,.56)
	overlay.add_child(menu)
	menu.position=Vector2(86,65)
	menu.add_theme_constant_override("separation",10)
	var title=Label.new()
	title.text="DECEMBER ’51"
	title.add_theme_font_size_override("font_size",54)
	title.modulate=Color("ffdfaa")
	menu.add_child(title)
	var sub=Label.new()
	sub.text="ЭШФОРД     /     ЖИВОЙ ГОРОД     •     010.7.2"
	sub.add_theme_font_size_override("font_size",20)
	menu.add_child(sub)
	play=button(menu,"Начать прогулку",resume)
	cfg.load(path)
	grid.columns=3
	menu.add_child(grid)
	for key in options:
		var b=button(grid,key,cycle.bind(key))
		b.custom_minimum_size.x=293
		b.name=key
	apply()
	add_child(life)
	life.setup(self)
	add_child(fight)
	fight.setup(self)
	add_child(events)
	events.setup(self)
	var activities=preload("res://sidewalk99.gd").new()
	activities.process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(activities)
	activities.setup(self)
	add_child(district_fx)
	district_fx.setup(self)
	pause_game()

func cycle(key):
	var n=options[key].size()
	cfg.set_value("video",key,(setting(key)+1)%n)
	if key=="Качество":
		var q=setting(key)
		cfg.set_value("video","Масштаб",[0,1,3,3][q])
		cfg.set_value("video","Снег",[1,1,2,2][q])
		cfg.set_value("video","Тени",int(q>=2))
	apply()
	if cfg.save(path)!=OK: push_error("Settings write failed")

func setting(key):
	return clampi(int(cfg.get_value("video",key,1)),0,options[key].size()-1)

func apply():
	var scale_mode=setting("Масштаб")
	adaptive=scale_mode==3
	get_viewport().scaling_3d_scale=[.7,.9,1.0,1.0][scale_mode]
	sample_time=0.
	gpu_ms=0.
	gpu_samples=0
	sample_frames=0
	fast_windows=0
	var quality=setting("Качество")
	street.quality(quality)
	city.quality(quality)
	winter.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if quality==3 else DirectionalLight3D.SHADOW_ORTHOGONAL
	winter.sun.directional_shadow_max_distance=[12,15,18,23][quality]
	get_viewport().mesh_lod_threshold=[3.,2.5,2.,1.4][quality]
	get_viewport().anisotropic_filtering_level=Viewport.ANISOTROPY_8X if quality>=2 else Viewport.ANISOTROPY_4X
	get_viewport().msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_2X,Viewport.MSAA_4X][quality]
	var env=winter.get_child(0).environment
	env.glow_enabled=quality==3 and RenderingServer.get_current_rendering_method()=="mobile"
	env.glow_intensity=.32
	env.glow_bloom=.035
	winter.sun.shadow_bias=.07
	winter.sun.shadow_normal_bias=1.3
	winter.sun.shadow_enabled=setting("Тени")==1
	winter.snow.amount=[300,510,720,980][setting("Качество")] if setting("Снег")==2 else [180,300,410,510][setting("Качество")]
	winter.flakes_enabled=setting("Снег")>0
	winter.color_filter=[Color("b1caff"),Color("e0e6ff"),Color("ffdaa6")][setting("Цвет")]
	winter.get_child(0).environment.tonemap_exposure=[.82,1.,1.24][setting("Экспозиция")]
	player.sensitivity=[.65,1.,1.5][setting("Камера")]
	pad.factor=[.8,1.,1.18][setting("Кнопки")]
	pad.clean=setting("Интерфейс")==0
	pad.modulate.a=[.35,.7,1.][setting("Видимость")]
	fps.modulate.a=1./pad.modulate.a
	for i in 2:
		var btn=pad.get_child(i)
		btn.pivot_offset=btn.size*.5
		btn.scale=Vector2.ONE*pad.factor
		btn.modulate.a=0 if pad.clean else 1
	driving.configure(setting("Музыка")==1)
	if driving.mode==driving.DRIVE:road_budget(true)
	winter.calendar.configure(setting("Время"),setting("Погода"))
	winter.sync_world(self,0.)
	pad.queue_redraw()
	fps.visible=not pad.clean
	hud.visible=setting("Метрики")==1 and not pad.clean
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),hud.visible or adaptive)
	for key in options:
		grid.get_node(key).text=key+"   ·   "+options[key][setting(key)]

# Android can send the joystick finger as the only emulated mouse pointer.
# Track the run finger independently, including cancellation outside the button.
func _input(e):
	if get_tree().paused or not pad.visible:return
	if fight.route(e) or life.route(e) or driving.route(e):
		get_viewport().set_input_as_handled()
		return
	if driving.mode!=driving.WALK:return
	if e is InputEventScreenDrag and e.index==run_finger:
		get_viewport().set_input_as_handled()
	if not e is InputEventScreenTouch:return
	if e.pressed and not e.canceled:
		if run_finger!=-1 or not run.get_global_rect().has_point(e.position):return
		run_finger=e.index
		begin_run()
	elif e.index==run_finger:
		end_run()
		if not e.canceled:toggle_run()
	else:return
	get_viewport().set_input_as_handled()

func begin_run():
	holding=true
	held_time=0.

func end_run():
	run_finger=-1
	holding=false
	player.dash=false
	run.text="Бег"

func toggle_run():
	if held_time<.34:pad.running=not pad.running
	run.set_pressed_no_signal(pad.running)

func pause_game():
	fight.cancel_input()
	life.tap=-1
	driving.reset()
	end_run()
	pad.reset()
	pad.hide()
	overlay.show()
	get_tree().paused=true

func resume():
	timing.reset()
	elapsed=0.
	count=0
	play.text="Продолжить"
	overlay.hide()
	pad.show()
	get_tree().paused=false

func _notification(what):
	if is_node_ready() and what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_GO_BACK_REQUEST]:
		pause_game()

func _physics_process(dt):
	if get_tree().paused:return
	if holding:
		held_time+=dt
		if held_time>=.34:
			player.dash=true
			run.text="Спринт"
	player.move=pad.axis if life.wait<=0 else Vector2.ZERO
	player.sprint=pad.running
	winter.sync_world(self,dt)
	sound.city_tick(dt,pad.clean or driving.mode!=driving.WALK)
	if life.inside:winter.snow.emitting=false
	winter.snow.position=player.position+Vector3(0,6,-1)

func road_budget(active):
	var quality=setting("Качество")
	var level=maxi(0,quality-1) if active else quality
	street.quality(level)
	city.quality(level)
	winter.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if level==3 else DirectionalLight3D.SHADOW_ORTHOGONAL
	winter.sun.directional_shadow_max_distance=[12,15,18,23][level]
	get_viewport().mesh_lod_threshold=[3.,2.5,2.,1.4][level]+(.55 if active else 0.)
	winter.get_child(0).environment.glow_enabled=not active and quality==3 and RenderingServer.get_current_rendering_method()=="mobile"
	winter.snow.amount=[300,510,720,980][level] if setting("Снег")==2 else [180,300,410,510][level]
	if adaptive:
		get_viewport().scaling_3d_scale=minf(.95,get_viewport().scaling_3d_scale) if active else 1.
		sample_time=0.
		gpu_ms=0.
		gpu_samples=0
		sample_frames=0
		fast_windows=0

# Keep detail when GPU time is already below the 60 Hz frame budget.
# Missing timestamps fall back to the existing frame-rate controller.
static func gpu_has_headroom(total_ms:float,samples:int,frames:int)->bool:
	return samples>=8 and samples*2>=frames and total_ms/samples<14.5

func adapt_resolution(dt):
	if dt>.2:return
	sample_time+=dt
	sample_frames+=1
	var gpu:=RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	if gpu>0.:
		gpu_ms+=gpu
		gpu_samples+=1
	if sample_time<(.8 if driving.mode==driving.DRIVE or fight.active else 2.):return
	var rate=sample_frames/sample_time
	var spare:=gpu_has_headroom(gpu_ms,gpu_samples,sample_frames)
	var current=get_viewport().scaling_3d_scale
	sample_time=0.
	gpu_ms=0.
	gpu_samples=0
	sample_frames=0
	fast_windows=fast_windows+1 if rate>=58.5 else 0
	# Only trim distant geometry after repeated pressure at the automatic scale floor.
	if driving.mode==driving.WALK:
		var base=[3.,2.5,2.,1.4][setting("Качество")]
		if rate<52. and current<=.81 and not spare:
			get_viewport().mesh_lod_threshold=base+1.15
			winter.sun.directional_shadow_max_distance=[10,12,14,17][setting("Качество")]
		elif fast_windows>=3 or spare:
			get_viewport().mesh_lod_threshold=base
			winter.sun.directional_shadow_max_distance=[12,15,18,23][setting("Качество")]
	if rate<55. and not spare:
		get_viewport().scaling_3d_scale=maxf(.8,current-(.1 if rate<45. else .05))
	elif fast_windows>=3:
		get_viewport().scaling_3d_scale=minf(1.,current+.05)
		fast_windows=0

func _process(dt):
	foot_shadow.position=Vector3(player.position.x,.019,player.position.z)
	if get_tree().paused:return
	if adaptive:adapt_resolution(dt)
	if not fps.is_visible_in_tree():return
	if fps.text=="— FPS" and Engine.get_frames_per_second()>0:fps.text="%d FPS"%Engine.get_frames_per_second()
	if hud.visible:timing.sample(Time.get_ticks_usec())
	elapsed+=dt
	count+=1
	if elapsed<.5: return
	fps.text="%d FPS"%Engine.get_frames_per_second()
	var frame_ms=elapsed*1000/count
	elapsed=0
	count=0
	if not hud.visible:return
	var gpu=RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	var gpu_label="—" if gpu<=0 else "%.1f ms"%gpu
	var percentile="—" if timing.p95==0 else ("%d ms"%timing.p95 if timing.p95<250 else "250+ ms")
	hud.text="%d%%   %.1f ms   P95 %s   CPU process %.2f ms   GPU %s\nStatic %.1f MiB   Objects %d   Draw %d"%[roundi(get_viewport().scaling_3d_scale*100),frame_ms,percentile,Performance.get_monitor(Performance.TIME_PROCESS)*1000,gpu_label,OS.get_static_memory_usage()/1048576.0,Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]

	hud.text+="\n%s   △ %d"%[winter.calendar.label(),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)]
