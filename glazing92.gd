extends RefCounted
# In car space +X is right, -Z is forward. Each quad drives both the
# visible surface and the independent ballistic test. Front, rear, LF, RF, LR, RR.
const PANELS=[
	[Vector3(-.747,1.078,-.99), Vector3(.747,1.078,-.99), Vector3(.669,1.472,-.548), Vector3(-.669,1.472,-.548)],
	[Vector3(.736,1.056,1.525), Vector3(-.736,1.056,1.525), Vector3(-.653,1.427,1.098), Vector3(.653,1.427,1.098)],
	[Vector3(-.757,1.05,.287), Vector3(-.753,1.05,-.998), Vector3(-.671,1.472,-.55), Vector3(-.677,1.473,.287)],
	[Vector3(.753,1.05,-.998), Vector3(.757,1.05,.287), Vector3(.677,1.473,.287), Vector3(.671,1.472,-.55)],
	[Vector3(-.739,1.05,1.525), Vector3(-.757,1.05,.287), Vector3(-.677,1.473,.287), Vector3(-.66,1.43,1.096)],
	[Vector3(.757,1.05,.287), Vector3(.739,1.05,1.525), Vector3(.66,1.43,1.096), Vector3(.677,1.473,.287)]
]
const UVS=[Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2(0,0)]
const ORDER=[0,1,2,0,2,3]
const SLOTS=["Oxide","Nickel","Rubber","Leather","Ivory","Tail","Snow","Rider"]
var glass_mesh=ImmediateMesh.new()
var factory_glass=ShaderMaterial.new()
var fleet=[]
var district=[]
var exclude:Array[RID]=[]
var hulls={}
var opaque
var moving

class CarState:
	var node
	var glass
	var tint
	var coating
	var driver
	var lane
	var wear=0.
	var damage_panels=Vector4.ZERO
	var detached=0
	var engine_fx
	var holes=0
	var blown=0
	var flats=0
	var shapes=[]

func _init():
	factory_glass.shader=preload("res://safety_glass.gdshader")
	factory_glass.set_shader_parameter("broken",0)
	factory_glass.set_shader_parameter("city",preload("res://avenue.png"))
	glass_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for id in 6:
		var pts=PANELS[id]
		var normal=(pts[1]-pts[0]).cross(pts[2]-pts[0]).normalized()
		for j in ORDER:
			glass_mesh.surface_set_normal(normal)
			glass_mesh.surface_set_uv(UVS[j])
			glass_mesh.surface_set_uv2(Vector2(id,0))
			glass_mesh.surface_add_vertex(pts[j])
	glass_mesh.surface_end()

# Wheels use the same order as motorcar.wheels. The green channel tags
# rubber, whitewalls and hubcaps so compression cannot affect the fender.
static func wheel_at(v):
	if absf(v.x)<.736 or absf(v.x)>1.061:return -1
	if Vector2(v.y-.37,absf(v.z)-1.52).length_squared()>.137:return -1
	return (2 if v.z>0 else 0)+int(v.x>0.)

func prepare(src):
	var vertices=PackedVector3Array()
	var normals=PackedVector3Array()
	var colors=PackedColorArray()
	var parked=PackedInt32Array()
	var traffic=PackedInt32Array()
	for i in src.get_surface_count():
		var a=src.surface_get_arrays(i)
		var base=vertices.size()
		var slot=SLOTS.find(src.surface_get_material(i).resource_name)
		vertices.append_array(a[Mesh.ARRAY_VERTEX])
		normals.append_array(a[Mesh.ARRAY_NORMAL])
		for v in a[Mesh.ARRAY_VERTEX]:
			var wheel=wheel_at(v) if slot in [1,2,4] else -1
			colors.append(Color(.1*slot,(wheel+1)*.2,0.))
		for id in a[Mesh.ARRAY_INDEX]:
			traffic.append(base+id)
			if slot!=7:parked.append(base+id)
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_COLOR]=colors
	# Weld sub-pixel fittings for distant cars. Preserve slot boundaries.
	var coarse=PackedInt32Array()
	var lookup={}
	for i in vertices.size():
		var cell=Vector4i(roundi(vertices[i].x*14.),roundi(vertices[i].y*14.),roundi(vertices[i].z*14.),10*roundi(colors[i].r*10.)+roundi(colors[i].g*5.))
		if not lookup.has(cell):lookup[cell]=i
		coarse.append(lookup[cell])
	opaque=pack(data,parked,coarse)
	moving=pack(data,traffic,coarse)

func pack(data,indices,coarse):
	data[Mesh.ARRAY_INDEX]=indices
	var far=PackedInt32Array()
	for i in range(0,indices.size(),3):
		var a=coarse[indices[i]]
		var b=coarse[indices[i+1]]
		var c=coarse[indices[i+2]]
		if a!=b and a!=c and b!=c:
			far.append(a)
			far.append(b)
			far.append(c)
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{.043:far})
	return mesh

func register(node,collider,coating,driver=null,lane=null):
	var car=CarState.new()
	car.node=node
	car.coating=coating
	car.driver=driver
	car.lane=lane
	exclude.append(collider.get_rid())
	fleet.append(car)
	car.glass=MeshInstance3D.new()
	car.glass.name="Glazing"
	car.glass.mesh=glass_mesh
	car.glass.cast_shadow=0
	# Only the interactive doors and damaged cars require a unique material.
	car.tint=factory_glass.duplicate() if driver else factory_glass
	car.glass.material_override=car.tint
	car.glass.visibility_range_end=69.
	node.add_child(car.glass)
	if driver:
		for part in driver.fittings.panels.slice(0,2):shape(car,part)
		for part in driver.shell.get_children():
			if part is MeshInstance3D and part.name!="Interior":shape(car,part)
	else:shape(car,node)
	return car

func shape(car,part):
	if not hulls.has(part.mesh):
		var tree=TriangleMesh.new()
		tree.create_from_faces(part.mesh.get_faces())
		hulls[part.mesh]=tree
	car.shapes.append([part,hulls[part.mesh]])

# Resolve only on a shot. The broad vehicle boxes remain active for driving,
# player and camera. A broken opening lets the next ray reach the far pane.
func trace(start,end):
	var best={}
	var delta=end-start
	var limit=delta.length()
	if limit<.001:return best
	var line=delta/limit
	for car in fleet+district:
		var node=car.node
		if not node.is_visible_in_tree():continue
		var offset=node.global_position-start
		var t=offset.dot(line)
		if t< -3. or t>limit+3. or offset.length_squared()-t*t>10.:continue
		var a=node.to_local(start)
		var b=node.to_local(end)
		for pair in car.shapes:
			var part=pair[0]
			if not part.visible:continue
			var hit=pair[1].intersect_segment(part.to_local(start),part.to_local(end))
			if not hit:continue
			var point=part.to_global(hit.position)
			var dist=point.distance_to(start)
			if dist>=limit:continue
			var local=node.to_local(point)
			var wheel=car.driver.wheels.find(part) if car.driver else wheel_at(local)
			best={"car":car,"position":point,"pane":-1,"wheel":wheel}
			limit=dist
		for i in 6:
			if car.holes & (1<<i):continue
			var q=PANELS[i]
			var point=Geometry3D.segment_intersects_triangle(a,b,q[0],q[1],q[2])
			if point==null:point=Geometry3D.segment_intersects_triangle(a,b,q[0],q[2],q[3])
			if point==null:continue
			var dist=a.distance_to(point)
			if dist>=limit:continue
			limit=dist
			best={"car":car,"position":node.to_global(point),"pane":i,"wheel":-1}
	return best

func impact(hit):
	var car=hit.car
	if hit.pane>=0:
		var bit=1<<hit.pane
		if car.holes & bit:return ""
		if car.tint==factory_glass:
			car.tint=factory_glass.duplicate()
			car.glass.material_override=car.tint
		car.holes|=bit
		car.tint.set_shader_parameter("broken",car.holes)
		return "glass"
	if hit.wheel>=0:
		var bit=1<<hit.wheel
		if car.flats & bit:return ""
		car.flats|=bit
		if car.driver:
			car.driver.puncture(hit.wheel)
		else:
			car.coating.set_shader_parameter("flats",car.flats)
			if car.lane:car.lane.cruise=minf(car.lane.cruise,2.4)
		return "tyre"
	var local=car.node.to_local(hit.position)
	if local.z< -2.17 and Vector2(absf(local.x)-.68,local.y-.77).length()<.23:
		var side=int(local.x>0.)
		if car.driver and not car.driver.broken[side]:
			car.driver.broken[side]=true
			car.driver.update_lights()
			return "lens"
		elif not car.driver and not (car.blown & (1<<side)):
			car.blown|=1<<side
			car.coating.set_shader_parameter("blown",car.blown)
			return "lens"
	if car.driver:
		car.driver.fittings.strike(local,.16)
		var key=["front","rear","flank_l","flank_r"][0 if local.z< -1.29 else (1 if local.z>1.4 else (2 if local.x<0. else 3))]
		var paint=car.driver.paint
		paint.set_shader_parameter(key,minf(1.,float(paint.get_shader_parameter(key))+.095))
	else:dent(car,.19,local)
	return ""

func dent(car,amount,local=Vector3(0.,0.,-2.)):
	if car.driver:return
	if amount>.38 and local.z< -1.35:
		car.blown|=1<<int(local.x>0.)
		car.coating.set_shader_parameter("blown",car.blown)
	car.wear=minf(1.,car.wear+amount)
	var panel=0 if local.z< -1.35 else (1 if local.z>1.35 else (2 if local.x<0. else 3))
	car.damage_panels[panel]=minf(1.,car.damage_panels[panel]+amount)
	car.coating.set_shader_parameter("damage_panels",car.damage_panels)
	car.coating.set_shader_parameter("wear",car.wear)
	if panel<2 and car.damage_panels[panel]>=.68:detach_bumper(car,panel)
	if car.wear>=.7 and not car.engine_fx:
		car.engine_fx=preload("res://carfire98.gd").new()
		car.node.add_child(car.engine_fx)
		car.engine_fx.setup()
	if car.lane:
		car.lane.alarm=2.1
		if car.wear>=.94:car.lane.cruise=0.

func detach_bumper(car,panel):
	if car.driver or panel>1 or car.detached & (1<<panel):return
	car.detached|=1<<panel
	car.coating.set_shader_parameter("detached",car.detached)
	# Separate chrome bumper with a finite lifetime; no global simulator.
	var parent=car.node.get_parent()
	if not parent.is_inside_tree():return
	var loose=RigidBody3D.new()
	loose.mass=8.
	loose.collision_layer=0
	loose.collision_mask=1
	loose.add_to_group("world_debris")
	var mesh=MeshInstance3D.new()
	mesh.mesh=BoxMesh.new()
	mesh.mesh.size=Vector3(1.76,.14,.19)
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color("858b8e")
	mat.metallic=.7
	mat.roughness=.38
	mesh.material_override=mat
	loose.add_child(mesh)
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=mesh.mesh.size
	loose.add_child(shape)
	var sign_end=-1. if panel==0 else 1.
	var world_pos=car.node.to_global(Vector3(0.,.48,sign_end*2.35))
	var world_basis=car.node.global_basis
	var world=parent.get_parent()
	while world is Node3D and world.name!="Main" and world.get_parent() is Node3D:world=world.get_parent()
	world.add_child.call_deferred(loose)
	loose.transform=world.global_transform.affine_inverse()*Transform3D(world_basis,world_pos) if world is Node3D else Transform3D(world_basis,world_pos)
	loose.linear_velocity=world_basis.z*sign_end*2.+Vector3.UP*.8
	loose.angular_velocity=Vector3(.4,2.,1.4)
	parent.get_tree().create_timer(10.,false).timeout.connect(func():
		if is_instance_valid(loose):loose.queue_free())
