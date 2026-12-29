extends Node3D
# Cosmetic street performers share a bounded pool. Navigation and interactive
# residents remain owned by Living and Quarters.
var scene
var actors=[]
var hot={}
var mist=[]
var scared={}
var clock=0.
var delay=0.
var max_people=8
var props={}
const U=Vector3.UP
const R=Vector3.RIGHT
const F=Vector3.FORWARD

func setup(world):
	scene=world
	process_mode=Node.PROCESS_MODE_PAUSABLE
	for i in 10:
		var actor=preload("res://resident.gd").new()
		add_child(actor)
		actor.outfit(64+i,world.street)
		actor.hide()
		var item=MeshInstance3D.new()
		item.cast_shadow=0
		actor.add_child(item)
		actors.append([actor,item])
	for i in 3:
		var cloud=world.driving.car.winter_fx.cloud(Vector3.ZERO,true)
		cloud.reparent(self,false)
		cloud.direction=U
		cloud.amount=9
		cloud.scale_amount_max=.44
		mist.append(cloud)

func part(st,p,size,paint,tilt=0.):
	var box=BoxMesh.new()
	box.size=size
	var data=box.get_mesh_arrays()
	var basis=Basis(Vector3.RIGHT,tilt)
	for i in data[Mesh.ARRAY_INDEX]:
		st.set_color(Color(paint))
		st.set_normal(basis*data[Mesh.ARRAY_NORMAL][i])
		st.add_vertex(p+basis*data[Mesh.ARRAY_VERTEX][i])

func prop(job):
	if props.has(job):return props[job]
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match job:
		"bag","case":
			var c=Vector3(.36,.53,0.)
			var bag=job=="bag"
			part(st,c,Vector3(.2,.37,.31 if bag else .57),"b78954" if bag else "633825")
			for k in [-1,1]:
				part(st,c+F*k*(.084 if bag else .173),Vector3(.212,.39,.032),"392722")
				part(st,c+F*k*.061+U*.22,Vector3(.03,.1,.02),"38282a")
			part(st,c+U*.27,Vector3(.03,.031,.15),"362122")
		"sweep":
			part(st,U*.73+F*.55,Vector3(.043,1.56,.043),"996438",-.39)
			part(st,U*.07+F*.28,Vector3(.54,.13,.106),"69432b")
		"load":
			part(st,U*.97+F*.42,Vector3(.59,.43,.45),"956744")
			for k in [-1,1]:part(st,U*.97+F*.42+R*k*.2,Vector3(.038,.448,.46),"5d4133")
		"music":
			part(st,U*1.14+F*.37,Vector3(.68,.42,.29),"632426")
			for i in 9:part(st,U*1.14+F*.37+R*.047*(i-4),Vector3(.024,.44,.32),"27252a")
			for i in 8:part(st,U*(.97+i*.048)+F*.52+R*.26,Vector3(.114,.038,.03),"ecdaba")
		_:return null
	var m=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	st.set_material(m)
	st.index()
	props[job]=st.commit()
	return props[job]

func panic(at,radius):
	for i in hot:
		if hot[i][0].position.distance_to(at)<radius:scared[i]=clock+4.8

func refresh():
	var city=scene.street.streets
	var at=scene.player.position
	var selected=[]
	var pool=[]
	if not scene.life.inside:
		for i in city.cast_list.size():
			var d=at.distance_squared_to(city.cast_list[i][0])
			if d<576.:pool.append([d,i])
		pool.sort()
		for i in mini(pool.size(),max_people):selected.append(pool[i][1])
	for i in hot.keys():
		if not i in selected:
			hot[i][0].hide()
			hot.erase(i)
	for i in selected:
		if hot.has(i):continue
		for slot in actors:
			var actor=slot[0]
			if actor.visible:continue
			var entry=city.cast_list[i]
			actor.position=entry[0]
			actor.rotation.y=entry[1]
			actor.next_pose=0.
			actor.show()
			slot[1].transform=Transform3D.IDENTITY
			slot[1].mesh=prop(entry[2])
			hot[i]=slot
			break
	var j=0
	for vent in city.vents:
		if scene.life.inside or j>=mini(mist.size(),max_people/3):break
		if vent.distance_squared_to(at)>225.:continue
		mist[j].position=vent
		mist[j].emitting=true
		j+=1
	for k in range(j,mist.size()):mist[k].emitting=false

const ACTIVITIES={"buy":"inspect","sell":"push","smoke":"smoke","hail":"scan","chat":"talk"}

func _physics_process(dt):
	clock+=dt
	delay-=dt
	if delay<=0.:
		delay=.22
		refresh()
	var observer:Vector3=scene.player.position
	for i in hot:
		var r=hot[i][0]
		var item=hot[i][1]
		var entry=scene.street.streets.cast_list[i]
		var job=entry[2]
		var t=clock+i*.9
		var beat=sin(t*3.)
		var danger=clock<scared.get(i,0.) or observer.distance_squared_to(entry[0])<.44
		var dist=r.position.distance_to(observer)
		r.fear=1. if danger else 0.
		r.speaking=1. if job in ["buy","sell","chat"] and sin(t*1.62)>-.2 and not danger else 0.
		r.leisure=1 if job=="paper" and not danger else 0
		r.activity=ACTIVITIES.get(job,"hold")
		r.reading(r.leisure==1 and dist<16.)
		r.animate(dt,0.,.21*sin(t),clock,dist)
		item.visible=not danger and item.mesh!=null
		if danger:continue
		if job=="hail" and sin(t)>.2:r.pose("ArmR",-2.47,0.,-.23+.18*beat)
		if job in ["music","load","sweep"]:
			for side in ["L","R"]:
				r.pose("Arm"+side,-.58+.1*beat,0.,.14 if side=="L" else -.14)
				r.pose("Elbow"+side,-.98+.13*beat)
			if job=="sweep":
				item.rotation.y=beat*.61
				r.pose("Chest",.27,.39*beat)
			elif job=="music":item.scale.x=1.+.14*beat
			else:
				item.position.y=.17*beat
				r.pose("Chest",.19-.17*beat)
