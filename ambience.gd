extends Node3D
var marks=[]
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
	mesh.material=mat
	for i in 44:
		var mark=MeshInstance3D.new()
		mark.mesh=mesh
		mark.cast_shadow=0
		add_child(mark)
		mark.hide()
		marks.append(mark)

func step(pos,yaw):
	var d=150.0
	for axis in [-106,-52,0,52,106]:
		d=minf(d,minf(abs(pos.x-axis),abs(pos.z-axis)))
	var soft=d>4.45
	foot.position=pos
	foot.stream=preload("res://audio/slush.wav") if soft else preload("res://audio/heel.wav")
	foot.pitch_scale=randf_range(.92,1.02)
	foot.play()
	var mark=marks[index]
	mark.position=pos+Vector3(.13 if index%2 else -.13,0,0).rotated(Vector3.UP,yaw)
	mark.position.y=.002
	mark.rotation.y=yaw
	mark.visible=soft
	index=(index+1)%marks.size()

func _exit_tree():
	for child in get_children():
		if child is AudioStreamPlayer3D: child.stop()
