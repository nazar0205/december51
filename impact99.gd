extends Node
var marks=[]
var disk=CylinderMesh.new()
func _ready():
	disk.top_radius=.042
	disk.bottom_radius=.047
	disk.height=.006
	disk.radial_segments=9
	var m=StandardMaterial3D.new()
	m.albedo_color=Color("211d1a")
	disk.material=m

func mark(parent,point,normal,metal,wood=false):
	if normal.length_squared()<.8:return
	if marks.size()>=48:
		var old=marks.pop_front()
		if is_instance_valid(old):old.queue_free()
	var hole=MeshInstance3D.new()
	parent.add_child(hole)
	hole.mesh=disk
	hole.cast_shadow=0
	hole.global_position=point+normal*.005
	hole.global_basis=Basis(Quaternion(Vector3.UP,normal.normalized()))
	hole.visibility_range_end=23.
	marks.append(hole)

	var fx=CPUParticles3D.new()
	fx.emitting=false
	fx.one_shot=true
	fx.explosiveness=.98
	fx.amount=13
	fx.direction=normal
	fx.spread=64.
	fx.lifetime=.32
	fx.initial_velocity_min=2.
	fx.initial_velocity_max=6.
	fx.gravity=Vector3.DOWN*10.
	fx.particle_flag_align_y=true
	fx.mesh=BoxMesh.new()
	fx.mesh.size=Vector3(.013,.113,.013) if metal else (Vector3(.013,.071,.021) if wood else Vector3(.04,.04,.038))
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color(1.9,.86,.23) if metal else Color("99663d" if wood else "998881")
	fx.mesh.material=mat
	fx.cast_shadow=0
	get_tree().current_scene.add_child(fx) if get_tree().current_scene else get_parent().add_child(fx)
	fx.global_position=point
	fx.finished.connect(fx.queue_free)
	fx.emitting=true
