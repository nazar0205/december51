extends Node3D
var marks=[]
var ink=[]
var foot=AudioStreamPlayer3D.new()
var index=0
var radio=AudioStreamPlayer3D.new()

func _ready():
	for item in [["wind",Vector3.ZERO,-18,500],["traffic",Vector3(-17,2,0),-9,85],["cafe",Vector3(7,2,14),-6,40]]:
		var source=radio if item[0]=="cafe" else AudioStreamPlayer3D.new()
		source.stream=load("res://audio/"+item[0]+".ogg")
		source.stream.loop=true
		source.position=item[1]
		source.volume_db=item[2]
		source.max_distance=item[3]
		source.unit_size=165 if item[0]=="wind" else 7
		add_child(source)
		source.play()
	add_child(foot)
	foot.unit_size=6
	foot.volume_db=-6.0
	var mesh=BoxMesh.new()
	mesh.size=Vector3(.119,.003,.271)
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color("657389")
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material=mat
	for i in 44:
		var mark=MeshInstance3D.new()
		mark.mesh=mesh
		mark.material_override=mat.duplicate()
		ink.append(0.)
		mark.cast_shadow=0
		add_child(mark)
		mark.hide()
		marks.append(mark)

func step(pos,yaw):
	var d=150.0
	for axis in [-106,-52,0,52,106]:
		d=minf(d,minf(abs(pos.x-axis),abs(pos.z-axis)))
	var soft=d>4.45 and pos.y<200.
	foot.position=pos
	foot.stream=preload("res://audio/slush.wav") if soft else preload("res://audio/heel.wav")
	foot.pitch_scale=randf_range(.92,1.02)
	foot.play()
	var mark=marks[index]
	mark.position=pos
	mark.position.y=maxf(.002,pos.y+.005)
	mark.rotation.y=yaw
	mark.visible=soft
	ink[index]=1.
	mark.material_override.albedo_color.a=.77
	index=(index+1)%marks.size()

func _exit_tree():
	for child in get_children():
		if child is AudioStreamPlayer3D: child.stop()

const MURMUR=[preload("res://audio/walla0.ogg"),preload("res://audio/walla1.ogg"),preload("res://audio/walla2.ogg")]
const LINES=[
	["У Риальто сегодня очередь.","Говорят, последняя серия."],
	["Ты ёлку уже выбрал?","Ещё бы донести её до дома."],
	["Кофе на углу ещё подают?","Если успеем до закрытия."],
	["Письмо из Бостона пришло?","Вчера. К праздникам приедут."],
	["У тебя снег на шляпе.","А я всё думал, откуда капает."],
	["Слышал, кто играет в клубе?","Тот же квартет, что в субботу."]]
var chat=AudioStreamPlayer3D.new()
var rail=AudioStreamPlayer3D.new()
var rail_delay=31.
var subtitle=Label.new()
var line_index=-1
var chat_age=8.
var listener

func setup_city(scene):
	listener=scene.player
	scene.city.conversation.connect(speak)
	scene.pad.add_child(subtitle)
	subtitle.mouse_filter=Control.MOUSE_FILTER_IGNORE
	subtitle.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	subtitle.offset_left=-290
	subtitle.offset_right=290
	subtitle.offset_top=-176
	subtitle.offset_bottom=-130
	subtitle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size",22)
	subtitle.add_theme_constant_override("outline_size",6)
	subtitle.hide()
	for source in [chat,rail]:
		source.process_mode=Node.PROCESS_MODE_PAUSABLE
		add_child(source)
	chat.max_distance=14.
	chat.unit_size=3.
	chat.volume_db=-6.
	rail.position=Vector3(-94,6,36)
	rail.max_distance=280.
	rail.unit_size=46.
	rail.volume_db=-11.
	rail.stream=preload("res://audio/rail.ogg")

func speak(where):
	if chat_age<6. or listener.position.distance_squared_to(where)>121.:return
	line_index=(line_index+1)%LINES.size()
	chat_age=0.
	chat.position=where+Vector3.UP*1.52
	chat.stream=MURMUR[line_index%3]
	chat.pitch_scale=[.94,1.04,1.,1.08][line_index%4]
	if DisplayServer.get_name()!="headless":chat.play()

var cabin_loss=0.
func mix_weather(day,storm):
	get_child(0).volume_db=-20.+12.*storm-cabin_loss
	get_child(0).pitch_scale=.92+.28*storm
	get_child(1).volume_db=-15.+7.*day-cabin_loss

func city_tick(dt,clean):
	rail_delay-=dt
	if rail_delay<=0.:
		rail_delay=randf_range(89.,152.)
		if DisplayServer.get_name()!="headless":rail.play()
	if chat_age>=6.:return
	chat_age+=dt
	var near_by=listener.position.distance_squared_to(chat.position)<53.
	subtitle.visible=not clean and near_by and chat_age<4.2
	if subtitle.visible:subtitle.text="— "+LINES[line_index][int(chat_age>=2.1)]
	if not near_by and chat_age>1.:chat.volume_db=-11.-cabin_loss
	else:chat.volume_db=-6.-cabin_loss

func weather_marks(amount):
	for i in marks.size():
		if not marks[i].visible:continue
		ink[i]=maxf(0.,ink[i]-amount)
		marks[i].material_override.albedo_color.a=.77*ink[i]
		marks[i].visible=ink[i]>0.
