extends Node3D
# Partition only the controllable shell, once. Keep the original material slots,
# vertices and normals, and build the ballistic mesh after separation.
var panels=[]
var hinges=[Vector3(0,1.05,-1.04),Vector3(0,1.04,1.54)]
var opened=[false,false,false,false]
var missing=0
var damage=Vector4.ZERO
var car
var leak=0.
var grime=.08
var snow=.25
var mist=0.
var wipe=0.
var blades=[]
var snow_mat
var losses=Vector4.ZERO
var timer=0.

func setup(vehicle):
	car=vehicle
	var body=car.body
	var src=body.mesh
	var base=ArrayMesh.new()
	var overrides=[]
	for h in hinges:
		var part=MeshInstance3D.new()
		part.mesh=ArrayMesh.new()
		part.cast_shadow=0
		add_child(part)
		panels.append(part)
	for i in src.get_surface_count():
		var a=src.surface_get_arrays(i)
		var points=a[Mesh.ARRAY_VERTEX]
		var ids=a[Mesh.ARRAY_INDEX]
		var mat=src.surface_get_material(i)
		var override=body.get_surface_override_material(i)
		if mat.resource_name=="Snow":snow_mat=override
		var groups=[PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]
		for j in range(0,ids.size(),3):
			var center=(points[ids[j]]+points[ids[j+1]]+points[ids[j+2]])/3.
			var group=0
			if mat.resource_name in ["Oxide","Snow","Nickel"] and absf(center.x)<.64 and center.y>.905 and center.y<1.23:
				if center.z< -1.03:group=1
				elif center.z>1.55:group=2
			for k in 3:groups[group].append(ids[j+k])
		for k in 3:
			if groups[k].is_empty():continue
			a[Mesh.ARRAY_INDEX]=groups[k]
			var mesh=base if k==0 else panels[k-1].mesh
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
			mesh.surface_set_material(mesh.get_surface_count()-1,mat if k==0 or not override else override)
			if k==0:overrides.append(override)
	body.mesh=base
	for i in overrides.size():body.set_surface_override_material(i,overrides[i])
	for key in ["DoorL","DoorR"]:panels.append(car.shell.get_node(key))
	for side in [-1,1]:
		var blade=MeshInstance3D.new()
		blade.mesh=BoxMesh.new()
		blade.mesh.size=Vector3(.013,.014,.39)
		blade.mesh.material=StandardMaterial3D.new()
		blade.mesh.material.albedo_color=Color("20242a")
		blade.cast_shadow=0
		add_child(blade)
		blades.append(blade)
	tick(0.,0.)

func toggle(i):
	if missing & (1<<i):return false
	opened[i]=not opened[i]
	return true

func strike(local,amount):
	var side=0 if local.z< -1.29 else (1 if local.z>1.4 else (2 if local.x<0. else 3))
	damage[side]=minf(1.,damage[side]+amount)
	if side==1 and local.y<.89:leak=minf(.46,leak+amount*.48)
	if damage[side]>=.82 and not (missing & (1<<side)):
		missing|=1<<side
		opened[side]=false
		var panel=panels[side]
		panel.hide()
		if side>=2:
			car.glazing.holes|=1<<side
			car.glazing.tint.set_shader_parameter("broken",car.glazing.holes)
		var loose=RigidBody3D.new()
		loose.mass=21.
		loose.collision_layer=0
		loose.collision_mask=1
		var col=CollisionShape3D.new()
		col.shape=BoxShape3D.new()
		col.shape.size=Vector3(1.19,.12,1.) if side<2 else Vector3(.13,.74,1.16)
		loose.add_child(col)
		var copy=panel.duplicate()
		copy.show()
		loose.add_child(copy)
		var center=Vector3(0,1.,-1.6 if side==0 else 1.94) if side<2 else Vector3(0,.82,.59)
		copy.transform=Transform3D(Basis.IDENTITY,-center)
		car.get_parent().add_child(loose)
		loose.global_transform=panel.global_transform.translated_local(center)
		loose.linear_velocity=car.velocity*.6+Vector3.UP*2.+car.global_basis*local.normalized()*2.
		loose.angular_velocity=Vector3(2.,.7,-.85)
		get_tree().create_timer(10.,false).timeout.connect(loose.queue_free)

func reset():
	missing=0
	damage=Vector4.ZERO
	leak=0.
	grime=0.
	losses=Vector4.ZERO
	for i in 4:
		opened[i]=false
		panels[i].show()
		panels[i].rotation=Vector3.ZERO
		if i<2:panels[i].position=Vector3.ZERO

func tick(dt,flakes):
	var speed=car.velocity.length()
	var pull=0.
	var deflated=0.
	for i in 4:
		if car.flat[i]:
			losses[i]=minf(1.,losses[i]+dt*.22)
			var radius=1.-losses[i]*.216
			car.wheels[i].scale=Vector3(1.+losses[i]*.07,radius,radius)
			pull+=losses[i]*(1. if i%2 else -1.)*(1. if i<2 else .37)
			deflated+=losses[i]
		var panel=panels[i]
		if i<2:
			var angle=(1.03 if i==0 else -1.18) if opened[i] else 0.
			panel.rotation.x=move_toward(panel.rotation.x,angle,dt*1.95)
			panel.position=hinges[i]-panel.basis*hinges[i]
	car.dynamics.pull=pull
	car.dynamics.pressure_loss=deflated
	if deflated and not car.occupied:car.pose()
	var wiping=car.occupied and flakes>.18 and not (car.glazing and car.glazing.holes & 1)
	if wiping:wipe=fposmod(wipe+dt*4.6,TAU)
	else:wipe=0.
	for i in 2:
		var blade=blades[i]
		blade.visible=not car.glazing or not (car.glazing.holes & 1)
		var angle=.09+.84*(1.-cos(wipe))
		var axis=Vector3(-cos(angle),.66*sin(angle),.75*sin(angle)).normalized()
		blade.position=Vector3(.02 if i==0 else .63,1.09,-1.012)+axis*.24
		blade.basis=Basis.looking_at(axis)
	timer+=dt
	if timer<.16:return
	grime=minf(1.,grime+speed*timer*.0022)
	snow=clampf(snow+timer*(flakes*.021-speed*.004-.003),0.,1.)
	mist=move_toward(mist,.83 if car.occupied and not car.glazing.holes else 0.,timer*.08)
	car.glazing.tint.set_shader_parameter("mist",mist)
	car.glazing.tint.set_shader_parameter("wiping",wiping)
	car.paint.set_shader_parameter("grime",grime)
	car.paint.set_shader_parameter("powder",snow)
	if snow_mat:snow_mat.set_shader_parameter("powder",snow)
	timer=0.
