extends Node3D
var smoke=CPUParticles3D.new()
var flame=CPUParticles3D.new()
var timer=0.
var exploded=false
var ignition=false
var dirty=false
func setup():
	position=Vector3(0,1.02,-1.7)
	for fx in [smoke,flame]:
		fx.emitting=false
		fx.amount=28 if fx==smoke else 16
		fx.lifetime=2.2 if fx==smoke else .55
		fx.direction=Vector3.UP
		fx.spread=25.
		fx.gravity=Vector3(.3,1.1,0)
		fx.initial_velocity_min=.6
		fx.initial_velocity_max=1.5
		fx.scale_amount_min=.5
		fx.scale_amount_max=1.4
		var mesh=QuadMesh.new()
		mesh.size=Vector2(.44,.55) if fx==smoke else Vector2(.27,.55)
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.vertex_color_use_as_albedo=true
		var tex=GradientTexture2D.new()
		tex.width=32
		tex.height=32
		tex.fill=GradientTexture2D.FILL_RADIAL
		tex.fill_from=Vector2(.5,.5)
		tex.fill_to=Vector2(1.,.5)
		tex.gradient=Gradient.new()
		tex.gradient.set_color(0,Color("#64605fcc") if fx==smoke else Color("#ffad31"))
		tex.gradient.set_color(1,Color(0,0,0,0))
		mat.albedo_texture=tex
		mesh.material=mat
		fx.mesh=mesh
		fx.cast_shadow=0
		add_child(fx)
func tick(dt,damage,nearby):
	dirty=damage>=.7
	if damage<.7:
		timer=0.
		ignition=false
		exploded=false
	else:
		if damage>=.94:
			timer+=dt
			ignition=true
		if timer>=7. and not exploded:
			exploded=true
			flame.restart()
			var blast=CPUParticles3D.new()
			blast.mesh=flame.mesh
			blast.amount=50
			blast.one_shot=true
			blast.explosiveness=1.
			blast.lifetime=.9
			blast.spread=180.
			blast.initial_velocity_min=2.
			blast.initial_velocity_max=6.
			blast.scale_amount_min=1.
			blast.scale_amount_max=2.5
			blast.emitting=false
			add_child(blast)
			blast.finished.connect(blast.queue_free)
			blast.emitting=nearby
			if not nearby:blast.queue_free()
			return true
	smoke.emitting=nearby and damage>=.7
	flame.emitting=nearby and ignition and not exploded
	return false
