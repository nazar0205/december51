extends Node3D
# Local -Z follows the sight line. Movable slide or swing-out cylinder.
var slide=Node3D.new()
var flash=MeshInstance3D.new()
var steel=StandardMaterial3D.new()
var walnut=StandardMaterial3D.new()
var nickel=StandardMaterial3D.new()
var revolver=false
var timer=0.
func part(parent,pos,dims,mat,round_part=false):
	var piece=MeshInstance3D.new()
	if round_part:
		piece.mesh=CylinderMesh.new()
		piece.mesh.radial_segments=12
		piece.mesh.height=dims.z
		piece.mesh.top_radius=dims.x*.5
		piece.mesh.bottom_radius=dims.x*.5
		piece.rotation.x=PI*.5
	else:
		piece.mesh=BoxMesh.new()
		piece.mesh.size=dims
	piece.material_override=mat
	piece.cast_shadow=0
	parent.add_child(piece)
	piece.position=pos
	return piece

func build(wheel):
	revolver=wheel
	steel.albedo_color=Color("414452")
	steel.metallic=.74
	steel.roughness=.28
	walnut.albedo_color=Color("74391d")
	nickel.albedo_color=Color("b1ad9f")
	nickel.metallic=.7
	add_child(slide)
	part(self,Vector3(0,.01,-.061),Vector3(.048,.128,.057),walnut).rotation.x=.29
	part(self,Vector3(0,.054,-.112),Vector3(.042,.029,.142),steel)
	part(self,Vector3(0,.025,-.13),Vector3(.012,.009,.071),nickel)
	part(self,Vector3(0,.04,-.163),Vector3(.012,.035,.01),steel)
	if wheel:
		part(slide,Vector3(0,.089,-.125),Vector3(.079,0,.072),nickel,true)
		part(self,Vector3(0,.099,-.22),Vector3(.037,0,.143),steel,true)
		part(self,Vector3(0,.075,-.217),Vector3(.023,0,.1),nickel,true)
	else:
		part(slide,Vector3(0,.089,-.142),Vector3(.043,.047,.208),steel)
		part(slide,Vector3(0,.093,-.246),Vector3(.025,0,.025),nickel,true)
	part(self,Vector3(0,.123,-.236),Vector3(.009,.014,.021),nickel)
	part(slide,Vector3(0,.109,-.044),Vector3(.043,.021,.015),steel)
	flash.mesh=SphereMesh.new()
	flash.mesh.radial_segments=7
	flash.mesh.rings=3
	flash.scale=Vector3(.14,.37,.14)
	flash.rotation.x=PI*.5
	flash.position=Vector3(0,.094,-.391)
	flash.cast_shadow=0
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled=true
	mat.emission=Color("ff993a")
	mat.emission_energy_multiplier=4.
	flash.material_override=mat
	add_child(flash)
	flash.hide()

func follow(sk,wrist,forward,reload_phase,dt):
	timer=maxf(0.,timer-dt)
	flash.visible=timer>0.
	global_position=sk.to_global(sk.get_bone_global_pose(wrist).origin)
	look_at(global_position+forward)
	var tilt=sin(reload_phase*PI)
	rotate_object_local(Vector3.FORWARD,tilt*.92)
	rotate_object_local(Vector3.RIGHT,timer*2.7+.53*tilt)
	if revolver:
		slide.position.x=-.072*tilt
		slide.rotation.z=reload_phase*TAU
	else:slide.position.z=timer*.56+.037*smoothstep(.71,.81,reload_phase)*(1.-smoothstep(.81,.88,reload_phase))
