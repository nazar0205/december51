extends Node3D
var private_car
const PALETTE=["284550","855331","485342","4d3141","786754","323340"]
const LIMIT=143.
const STOP=-11.2
const LANE=1.34
const GAP=6.32
const CRUISE=7.6
var cars=[]
var signal_box
var player
var distance_limit=60.
var motor_range=22.
var horn=AudioStreamPlayer3D.new()
var cooldown=0.
var brakes=0
var passages=0
var horns=0
var audio_on=DisplayServer.get_name()!="headless"
var cycle_tick=0

class Vehicle:
	var body:AnimatableBody3D
	var mesh:MeshInstance3D
	var motor:AudioStreamPlayer3D
	var axis:int
	var index:int
	var dir:Vector3
	var lateral:Vector3
	var s:float
	var speed:float
	var cruise:float
	var entry=false
	var stop_light=false
	var blocked=false
	var delay=0.
	var material:ShaderMaterial
	var lead
	var initial=false
	var audible=false

# Flatten the seven material slots once. Red encodes the material for the shader.
func traffic_mesh(sedan):
	var vertices=PackedVector3Array()
	var normals=PackedVector3Array()
	var colors=PackedColorArray()
	var indices=PackedInt32Array()
	for i in sedan.get_surface_count():
		var a=sedan.surface_get_arrays(i)
		var base=vertices.size()
		var slot=["Oxide","Nickel","Rubber","Glass","Ivory","Tail","Snow"].find(sedan.surface_get_material(i).resource_name)
		vertices.append_array(a[Mesh.ARRAY_VERTEX])
		normals.append_array(a[Mesh.ARRAY_NORMAL])
		for vertex in a[Mesh.ARRAY_VERTEX]:colors.append(Color(.1*slot,0.,0.))
		for id in a[Mesh.ARRAY_INDEX]:indices.append(base+id)
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_COLOR]=colors
	data[Mesh.ARRAY_INDEX]=indices
	var merged=ArrayMesh.new()
	merged.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return merged

func setup(street,p,junction):
	player=p
	signal_box=junction
	horn.stream=preload("res://audio/honk.wav")
	horn.max_distance=28
	horn.unit_size=4
	horn.volume_db=-14.
	add_child(horn)
	var motor_clip=preload("res://audio/motor.wav")
	motor_clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
	motor_clip.loop_end=motor_clip.get_length()*motor_clip.mix_rate
	var sedan=traffic_mesh(street.sedan)
	for lane in 4:
		var first=cars.size()
		for j in 4:
			var c=Vehicle.new()
			c.index=cars.size()
			c.axis=lane/2
			c.dir=[Vector3.FORWARD,Vector3.BACK,Vector3.RIGHT,Vector3.LEFT][lane]
			c.lateral=c.dir.cross(Vector3.UP)
			c.s=[-24.,-35.,-15.,-26.][lane]-j*71.
			if c.s< -LIMIT:c.s+=2.*LIMIT
			c.cruise=CRUISE+.35*(c.index%4)
			c.speed=c.cruise if c.axis==0 or c.s< -25. or c.s>0 else 0.
			c.body=AnimatableBody3D.new()
			c.body.sync_to_physics=false
			c.body.collision_layer=4
			c.body.collision_mask=0
			add_child(c.body)
			var col=CollisionShape3D.new()
			col.shape=BoxShape3D.new()
			col.shape.size=Vector3(1.86,1.34,4.78)
			col.position.y=.745
			c.body.add_child(col)
			c.mesh=MeshInstance3D.new()
			c.mesh.mesh=sedan
			c.mesh.cast_shadow=0
			c.mesh.lod_bias=.56
			c.body.add_child(c.mesh)
			c.material=ShaderMaterial.new()
			c.material.shader=preload("res://coach.gdshader")
			c.material.set_shader_parameter("paint",Color(PALETTE[c.index%6]))
			c.mesh.material_override=c.material
			var patch=street.shade(Vector3.UP*.021,2.95,6.12)
			patch.reparent(c.body,false)
			c.motor=AudioStreamPlayer3D.new()
			c.motor.stream=motor_clip
			c.motor.unit_size=5
			c.motor.max_distance=30.
			c.motor.volume_db=-17.
			c.body.add_child(c.motor)
			cars.append(c)
			locate(c)
		for j in 4:cars[first+j].lead=cars[first+(j+3)%4]

func lane_at(c,s):
	# A short chicane around the tree and presents at z=-13.
	if c.axis!=0:return LANE
	return LANE+1.12*(1.-smoothstep(2.6,6.4,absf(c.dir.z*s+13.)))

func offset(c):return lane_at(c,c.s)

func locate(c):
	var lateral=offset(c)
	c.body.position=c.dir*c.s+c.lateral*lateral
	var slope=0.
	if c.axis==0:
		var z=c.dir.z*c.s+13.
		var t=clampf((absf(z)-2.6)/3.8,0.,1.)
		slope=-signf(z)*c.dir.z*1.12*6.*t*(1.-t)/3.8
	var direction=c.dir+c.lateral*slope
	c.body.rotation.y=atan2(-direction.x,-direction.z)

func occupied():
	for c in cars:
		if c.entry:return true
	return false

func drive(dt):
	cooldown=maxf(0.,cooldown-dt)
	cycle_tick+=1
	var hero=player.position
	for c in cars:
		var ahead=fposmod(c.lead.s-c.s,2.*LIMIT)-GAP
		var room=ahead
		# Queue offstage until the far end of this lane is free.
		if c.s>130. and (hero+c.dir*LIMIT-c.lateral*LANE).length_squared()<81.:
			room=minf(room,LIMIT-c.s)
		if not c.entry and c.s<=STOP and not signal_box.open(c.axis):
			room=minf(room,STOP-c.s)
		var longitudinal=hero.dot(c.dir)-c.s
		var predicted=hero+player.velocity*clampf(longitudinal/8.,0.,.48)
		var side=absf(hero.dot(c.lateral)-offset(c))
		var future=absf(predicted.dot(c.lateral)-offset(c))
		var danger=side<1.31 or (future<1.52 and player.velocity.length_squared()>.16)
		# Do not enter with a blocked exit. Keep the centre available to the other street.
		if not c.entry and c.s<=STOP and c.s> -26.:
			var exit_s=hero.dot(c.dir)
			if (danger and exit_s>STOP and exit_s<14.8) or ahead+c.s<10.95:
				room=minf(room,STOP-c.s)
		var person=longitudinal>0 and longitudinal<17 and danger
		var obstacle=person
		var obstruction=longitudinal if person else INF
		# Project the private sedan onto the approaching lane, including sideways slides.
		if private_car!=null:
			var relative=private_car.position-c.body.position
			var projected=relative.dot(c.dir)
			var body_axis=private_car.basis.z
			var half_length=2.44*absf(body_axis.dot(c.dir))+.99*absf(body_axis.dot(c.lateral))
			var half_width=2.44*absf(body_axis.dot(c.lateral))+.99*absf(body_axis.dot(c.dir))
			var road_pos=private_car.position.dot(c.dir)
			var transverse=private_car.position.dot(c.lateral)
			var reserved=absf(relative.dot(c.lateral))<1.09+half_width
			if c.axis==0 and projected>0. and projected<23.:
				# Reserve the full curved swept path before the lead bumper reaches the tree.
				for delta in [-4.,0.,4.]:
					if absf(transverse-lane_at(c,road_pos+delta))<1.09+half_width:
						reserved=true
			if private_car.boarding!=null:
				var doorstep=private_car.boarding-c.body.position
				reserved=reserved or absf(doorstep.dot(c.lateral))<1.56
			if reserved and projected>0. and projected<23.:
				room=minf(room,projected-3.54-half_length)
				obstacle=true
				obstruction=minf(obstruction,projected)
				if not c.entry and c.s<=STOP and projected+c.s<14.+half_length:
					room=minf(room,STOP-c.s)
		if obstacle:
			if person:room=minf(room,longitudinal-3.85)
			if not c.blocked:brakes+=1
			c.delay+=dt
			if c.delay>1.3 and c.speed<.5 and obstruction<7 and cooldown<=0:
				horn.position=c.body.position
				if audio_on:horn.play()
				horns+=1
				cooldown=7.
		else:c.delay=0.
		c.blocked=obstacle
		var target=minf(c.cruise,sqrt(2.*4.2*maxf(0.,room)))
		var slow=target<c.speed-.03 or target<.3
		if slow!=c.stop_light:
			c.stop_light=slow
			c.material.set_shader_parameter("braking",float(slow))
		c.speed=move_toward(c.speed,target,dt*(6.7 if obstacle else 4.65 if slow else 2.85))
		var delta=minf(c.speed*dt,maxf(0.,room))
		if delta<c.speed*dt:c.speed=delta/dt
		if c.s<=STOP and c.s+delta>STOP:c.entry=true
		c.s+=delta
		if c.entry and c.s>10.9:
			c.entry=false
			passages+=1
		if c.s>LIMIT:
			c.s-=2.*LIMIT
			c.initial=false
		locate(c)
		if cycle_tick%6==c.index%6 or not c.initial:
			c.initial=true
			var distance=hero.distance_to(c.body.position)
			c.body.visible=distance<distance_limit and absf(c.s)<139.
			c.body.collision_layer=4 if c.body.visible else 0
			c.audible=distance<motor_range and c.body.visible
			if c.audible:
				if audio_on and not c.motor.playing:c.motor.play(.12*c.index)
				c.motor.pitch_scale=.73+.068*c.speed+.018*(c.index%4)
				c.motor.volume_db=-19.+.52*c.speed
			elif c.motor.playing:c.motor.stop()

func hush():
	audio_on=false
	horn.stop()
	for c in cars:c.motor.stop()

func _exit_tree():
	hush()
	for c in cars:
		c.lead=null
