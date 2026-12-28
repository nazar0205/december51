extends Node3D
var actors=[]
var music=AudioStreamPlayer3D.new()
var clock=0.
var world
func box(node,at,size,color):
	var m=MeshInstance3D.new()
	m.mesh=BoxMesh.new()
	m.mesh.size=size
	m.position=at
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	m.material_override=mat
	m.cast_shadow=0
	node.add_child(m)
	return m
func setup(scene):
	world=scene
	for kind in ["seat","music","unload"]:
		var actor=preload("res://resident.gd").new()
		add_child(actor)
		actor.outfit(41+actors.size(),scene.street)
		var data={"actor":actor,"role":kind,"prop":null,"bench":null}
		actors.append(data)
		if kind=="seat":
			var bench=scene.street.breakables.filter(func(b):return b.kind=="bench")[0]
			data.bench=bench
			actor.position=bench.position.slide(Vector3.UP)
			actor.rotation.y=-signf(bench.position.x)*PI/2.
		if kind=="music":
			actor.position=Vector3(-7.56,0,13.)
			actor.rotation.y=-PI/2
			var instrument=box(actor,Vector3(0,1.18,-.34),Vector3(.51,.32,.2),"872d20")
			for i in 9:box(instrument,Vector3(-.2+i*.05,0,-.11),Vector3(.025,.31,.025),"312728")
			for i in 8:box(instrument,Vector3(.21,-.135+i*.038,-.13),Vector3(.087,.033,.02),"fff1cf")
			data.prop=instrument
			actor.add_child(music)
			music.stream=preload("res://audio/cafe.ogg")
			music.max_distance=13.
			music.volume_db=-12.
			music.unit_size=3.
		if kind=="unload":
			actor.position=Vector3(6.6,0,35.)
			data.prop=box(actor,Vector3(0,1.,-.43),Vector3(.53,.43,.42),"906240")
			for x in [-.2,.2]:box(data.prop,Vector3(x,0,0),Vector3(.04,.45,.44),"d1a069")
func _physics_process(dt):
	clock+=dt
	for a in actors:
		var r=a.actor
		var distance=r.position.distance_to(world.player.position)
		r.visible=distance<27. and not world.life.inside and (not a.bench or not a.bench.broken)
		if a.role=="music":
			var play=r.visible and distance<13. and world.setting("Музыка")==1 and DisplayServer.get_name()!="headless"
			if play and not music.playing:music.play()
			if not play and music.playing:music.stop()
		if not r.visible:continue
		var cycle=fposmod(clock,10.)
		var t=smoothstep(.6,4.,cycle)-smoothstep(5.6,9.,cycle)
		var speed=0.
		if a.role=="unload":
			var before=r.position
			r.position.z=35.-t*3.
			speed=r.position.distance_to(before)/dt
			r.rotation.y=rotate_toward(r.rotation.y,PI if cycle>4.5 and cycle<9.5 else 0.,dt*5.)
			a.prop.visible=cycle<4.6
			a.prop.position.y=1.-.56*(1.-smoothstep(0.,.6,cycle)+smoothstep(4.,4.6,cycle))
		r.activity="work"
		r.animate(dt,speed,0.,clock,distance)
		if a.role=="seat":
			r.sk.set_bone_pose_position(r.bones.Hips,Vector3(0,.60,0))
			for side in ["L","R"]:
				r.pose("Thigh"+side,-1.45)
				r.pose("Shin"+side,1.41)
				r.pose("Elbow"+side,-1.12)
		elif a.prop.visible:
			var beat=sin(clock*4.) if a.role=="music" else 0.
			if a.role=="music":a.prop.scale.x=1.+beat*.14
			r.pose("Chest",.08+.08*beat)
			for side in ["L","R"]:
				r.pose("Arm"+side,-.67,0.,(.32+.09*beat)*(1 if side=="L" else -1))
				r.pose("Elbow"+side,-1.18)
func _exit_tree():
	music.stop()

