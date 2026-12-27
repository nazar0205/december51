extends Node3D
# Neighbourhood residents share a pool of rigs. Each visit follows a real
# shopfront, so the turn into a doorway is independent of the street grid.
var shops=[]
var locals=[]
var vans=[]
var town
var clock
var city
var trims=[]
var tick=0
var visits=0
const UP=Vector3.UP
const R=Vector3.RIGHT
const B=Vector3.BACK

func setup(scene):
	town=scene.street
	city=scene.city
	clock=scene.winter.calendar
	shops=town.district.doors
	city.traffic.district_cars=vans
	for i in 6:trims.append(coachwork(i))
	for c in city.traffic.cars:fit(c.mesh,c.index%6,c.material)
	for i in 12:
		var actor=preload("res://resident.gd").new()
		add_child(actor)
		actor.outfit(i+20,town)
		actor.hide()
		var body=CharacterBody3D.new()
		body.motion_mode=CharacterBody3D.MOTION_MODE_FLOATING
		body.collision_mask=13
		body.collision_layer=0
		add_child(body)
		var capsule=CollisionShape3D.new()
		capsule.shape=CapsuleShape3D.new()
		capsule.shape.radius=.29
		capsule.shape.height=1.6
		capsule.position.y=.99
		body.add_child(capsule)
		locals.append({"actor":actor,"body":body,"id":-1,"stage":0,"delay":0.,"blocked":0.})
	for i in 8:
		for side in [-1,1]:
			var dir=(R if i>=4 else B)*side
			var base=(B if i>=4 else R)*[-106.,-52.,52.,106.][i%4]+dir.cross(UP)*1.48
			var body=AnimatableBody3D.new()
			body.sync_to_physics=false
			body.collision_layer=0
			body.collision_mask=0
			body.rotation.y=atan2(-dir.x,-dir.z)
			body.hide()
			add_child(body)
			var box=CollisionShape3D.new()
			box.shape=BoxShape3D.new()
			box.shape.size=Vector3(1.86,1.34,4.78)
			box.position.y=.745
			body.add_child(box)
			var model=MeshInstance3D.new()
			model.mesh=town.garage.moving
			model.cast_shadow=0
			var mat=town.polished(preload("res://coach.gdshader"))
			var k=vans.size()%6
			mat.set_shader_parameter("paint",Color(city.traffic.PALETTE[k]))
			model.material_override=mat
			body.add_child(model)
			fit(model,k,mat)
			var glass=MeshInstance3D.new()
			glass.mesh=town.garage.glass_mesh
			glass.material_override=town.garage.factory_glass
			glass.cast_shadow=0
			body.add_child(glass)
			town.shade(UP*.021,2.95,6.12).reparent(body,false)
			var start=fposmod(i*67.+side*49.,258.)-129.
			body.position=base+dir*start
			vans.append({"body":body,"base":base,"dir":dir,"s":start,"speed":0.,"mat":mat})

func fit(parent,k,mat):
	var trim=MeshInstance3D.new()
	trim.mesh=trims[k]
	trim.material_override=mat
	trim.cast_shadow=0
	trim.visibility_range_end=33.
	parent.add_child(trim)

# Six coachbuilt configurations on the same wheelbase. Colour slots match coach.gdshader.
func piece(st,p,size,key,angle=0.):
	var box=BoxMesh.new()
	box.size=size
	var data=box.get_mesh_arrays()
	var basis=Basis(R,angle)
	for i in data[Mesh.ARRAY_INDEX]:
		st.set_color(Color(key*.1,0.,0.))
		st.set_normal(basis*data[Mesh.ARRAY_NORMAL][i])
		st.add_vertex(p+basis*data[Mesh.ARRAY_VERTEX][i])

func coachwork(k):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for d in [-1,1]:
		piece(st,Vector3(d*.37,1.01,.26),Vector3(.32,.16,.13),3)
		piece(st,Vector3(d*.34,1.02,1.16),Vector3(.57,.14,.12),3)
		piece(st,Vector3(d*.89,1.09,-.77),Vector3(.15,.105,.07),1)
	piece(st,Vector3(0,1.03,-.74),Vector3(1.42,.09,.19),3)
	match k:
		0: # cab
			piece(st,Vector3(0,1.64,.1),Vector3(.62,.19,.28),4)
			for i in 7:piece(st,Vector3((i-3)*.075,1.64,-.044),Vector3(.044,.075,.016),2)
		1: # touring saloon with a strapped leather case
			for d in [-1,1]:
				piece(st,Vector3(.51*d,1.6,.32),Vector3(.048,.15,1.34),1)
				piece(st,Vector3(.34*d,1.8,.31),Vector3(.066,.36,.91),2)
			piece(st,Vector3(0,1.8,.31),Vector3(1.01,.34,.89),3)
		2: # estate
			piece(st,Vector3(0,1.49,1.36),Vector3(1.43,.09,1.04),0)
			piece(st,Vector3(0,1.23,1.85),Vector3(1.44,.55,.09),2)
			for d in [-1,1]:
				piece(st,Vector3(.708*d,1.24,1.52),Vector3(.056,.48,.68),2)
				for h in [1.04,1.43]:piece(st,Vector3(.74*d,h,1.52),Vector3(.05,.07,.8),3)
		3: # delivery wagon
			piece(st,Vector3(0,1.35,1.29),Vector3(1.53,.81,1.61),0)
			for d in [-1,1]:
				piece(st,Vector3(.35*d,1.39,2.1),Vector3(.62,.43,.035),2)
				piece(st,Vector3(.77*d,1.31,1.29),Vector3(.035,.13,1.53),4)
		4: # finned coupe
			for d in [-1,1]:
				piece(st,Vector3(.79*d,1.02,1.69),Vector3(.105,.22,1.19),0,-.16)
				piece(st,Vector3(.79*d,1.12,2.28),Vector3(.11,.18,.07),5)
				piece(st,Vector3(.94*d,.74,0),Vector3(.035,.054,3.8),1)
		5: # winter rally
			for d in [-1,1]:
				piece(st,Vector3(.38*d,.65,-2.39),Vector3(.21,.21,.08),4)
				piece(st,Vector3(.38*d,1.62,.24),Vector3(.11,.065,2.37),3)
				piece(st,Vector3(0,1.57,.35+.56*d),Vector3(1.25,.1,.11),1)
	return st.commit()

func assign():
	var here=city.player.position
	for i in shops.size():
		var shop=shops[i]
		var distance=shop.door.distance_squared_to(here)
		var a=shop.guest
		if a!=null:
			if distance>pow(city.radius+10.,2):
				a.actor.hide()
				a.id=-1
				shop.guest=null
			continue
		if distance>city.radius*city.radius:continue
		for slot in locals:
			if slot.id>=0:continue
			slot.id=i
			shop.guest=slot
			slot.stage=0
			slot.delay=0.
			slot.blocked=0.
			slot.body.position=shop.path[0]
			slot.actor.position=slot.body.position
			slot.actor.show()
			break

func visit(a,dt):
	var shop=shops[a.id]
	var actor=a.actor
	var body=a.body
	var speed=0.
	var open=clock.hour>=shop.opens and clock.hour<shop.closes
	if a.delay>0.:
		a.delay-=dt
		if a.delay<=0.:
			actor.show()
	elif not open and a.stage==0:
		actor.hide()
		a.delay=8.
	else:
		var gap=shop.path[a.stage]-body.position
		if gap.length()<.13:
			if a.stage==2 and open:
				visits+=1
				actor.hide()
				a.delay=6.+a.id%9
			elif a.stage==4:a.delay=1.+a.id%5
			a.stage=(a.stage+1)%5
		else:
			var dir=gap.normalized()
			actor.rotation.y=rotate_toward(actor.rotation.y,atan2(-dir.x,-dir.z),dt*4.4)
			var step=dir*dt*(1.07+.08*(a.id%5)+city.storm*.21)
			var before=body.position
			if before.distance_squared_to(city.player.position)>.84 or dir.dot(city.player.position-before)<0.:
				body.move_and_collide(step)
			speed=body.position.distance_to(before)/dt
			a.blocked=a.blocked+dt if speed<.1 else 0.
			if a.blocked>1.3:
				a.stage=4 if a.stage<3 else 0
				a.blocked=0.
				a.delay=.7
			actor.position=body.position
	if actor.visible:
		actor.cold=city.storm
		actor.animate(dt,speed,0.,city.time,actor.position.distance_to(city.player.position))

func roll(v,dt):
	var pos=v.body.position
	var near=pos.distance_squared_to(city.player.position)<city.traffic.distance_limit**2
	if near!=v.body.visible:
		v.body.visible=near
		v.body.collision_layer=4 if near else 0
	var pace=6.2-city.storm*1.9
	var limit=145.-v.s
	if near:
		for obstacle in [city.player,city.private_car]:
			if obstacle==null:continue
			var gap=obstacle.position-pos
			if gap.dot(v.dir)>0. and absf(gap.dot(v.dir.cross(UP)))<3.6:
				limit=minf(limit,gap.dot(v.dir)-5.9)
		for parked in city.traffic.left_cars:
			var gap=parked.position-pos
			if gap.dot(v.dir)>0. and absf(gap.dot(v.dir.cross(UP)))<3.6:
				limit=minf(limit,gap.dot(v.dir)-5.9)
		if v.s>=-23. and v.s<=-5.65:
			for c in city.traffic.cars:
				if c.dir.dot(v.dir)!=0.:continue
				var approach=(pos-c.body.position).dot(c.dir)
				if approach> -5. and approach<16.:
					limit=minf(limit,-6.8-v.s)
		for other in vans:
			if other.dir.dot(v.dir)!=0.:continue
			var gap=other.body.position-pos
			var ahead=gap.dot(v.dir)
			var theirs=-gap.dot(other.dir)
			if ahead>0. and ahead<14. and theirs> -4.8 and theirs<12. and (theirs<ahead or (theirs==ahead and v.dir.x==0.)):
				limit=minf(limit,ahead-5.8)
		if tick%12==0:
			v.mat.set_shader_parameter("braking",float(limit<6.))
			v.mat.set_shader_parameter("lamps",float(city.traffic.night))
	v.speed=move_toward(v.speed,minf(pace,maxf(0.,limit)*1.25),dt*4.5)
	v.s+=minf(maxf(0.,limit),dt*v.speed)
	if v.s>143. and not near and (v.base-v.dir*143.).distance_to(city.player.position)>city.traffic.distance_limit:v.s=-143.
	v.body.position=v.base+v.dir*v.s

func _physics_process(dt):
	tick+=1
	if tick%15==1:assign()
	for a in locals:
		if a.id>=0:visit(a,dt)
	for v in vans:roll(v,dt)

func _exit_tree():
	for shop in shops:shop.guest=null
	if is_instance_valid(city):city.traffic.district_cars=[]
	town=null
	clock=null
	city=null
