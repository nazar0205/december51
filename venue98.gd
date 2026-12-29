extends Node3D
var merchant
var clock=0.
var type=""
var mats={}
var guests=[]
var shadow
func piece(p,d,color,solid=false):
	var mesh=MeshInstance3D.new()
	mesh.mesh=BoxMesh.new()
	mesh.mesh.size=d
	if not mats.has(color):
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(color)
		mat.roughness=.75
		if color in ["584130","69412c","805337","8a6544","5b4235","45372c"]:
			mat.albedo_texture=preload("res://veneer.png")
			mat.uv1_triplanar=true
			mat.uv1_scale=Vector3.ONE*.48
			mat.albedo_color=mat.albedo_color.lightened(.18)
		mats[color]=mat
	mesh.material_override=mats[color]
	mesh.position=p
	add_child(mesh)
	if solid:
		var b=StaticBody3D.new()
		var shape=CollisionShape3D.new()
		shape.shape=BoxShape3D.new()
		shape.shape.size=d
		b.add_child(shape)
		b.position=p
		add_child(b)
	return mesh
func setup(scene,kind):
	type=kind
	var walls={"bar":"46312d","cafe":"b5a389","clothes":"686a62","garage":"526364","restaurant":"742d34"}[kind]
	piece(Vector3(0,-.12,0),Vector3(10,.24,8),"606465" if kind=="garage" else "584130",true)
	piece(Vector3(0,3.3,0),Vector3(10,.2,8),"bdb2a0",true)
	for k in [-1,1]:
		piece(Vector3(k*4.9,1.6,0),Vector3(.2,3.2,8),walls,true)
		piece(Vector3(0,1.6,k*3.94),Vector3(10,3.2,.2),walls,true)
		piece(Vector3(k*4.75,.48,0),Vector3(.16,.96,8),"5b4235")
		var light=OmniLight3D.new()
		light.position=Vector3(k*2.4,2.7,0)
		light.light_color=Color({"garage":"dbe8ff","clothes":"ffe4c5","restaurant":"ffd9a1","cafe":"ffe8ba","bar":"ffbb7a"}[kind])
		light.light_energy=2.2
		light.omni_range=7.
		add_child(light)
		var fixture=light.position+Vector3.UP*.1
		piece(fixture+Vector3.UP*.23,Vector3(.04,.44,.04),"41322c")
		var span=1.48 if kind=="garage" else .49
		piece(fixture+Vector3.UP*.07,Vector3(span+.09,.07,.45),"41322c")
		var diffuser=piece(fixture,Vector3(span,.105,.38),"e2bc82")
		diffuser.material_override.emission_enabled=true
		diffuser.material_override.emission=light.light_color
		diffuser.material_override.emission_energy_multiplier=1.5
		for h in [.98,3.04]:
			piece(Vector3(k*4.74,h,0),Vector3(.19,.065,7.8),"c6a066")
		if kind!="garage":
			for z in [-1.62,1.58]:
				piece(Vector3(k*4.76,1.98,z),Vector3(.08,1.28,1.98),"c6a066")
				var mural=piece(Vector3(k*4.7,1.98,z),Vector3(.05,1.17,1.86),"ffffff")
				mural.material_override.albedo_texture=preload("res://skyline.jpg")
				mural.material_override.albedo_color=Color("efd2a3")
	shadow=scene.street.shade(Vector3.ZERO,1.52,1.3)
	shadow.reparent(self,false)
	for x in [-3.6,-1.2,1.2,3.6]:
		piece(Vector3(x,.015,0),Vector3(.03,.015,7.8),"8a6c4a")
	piece(Vector3(0,.61,-1.34),Vector3(5.8,1.22,.72),"69412c",true)
	piece(Vector3(0,1.23,-1.34),Vector3(6.,.12,.91),"b49a72")
	for h in [.11,1.1]:
		piece(Vector3(0,h,-.965),Vector3(5.81,.046,.045),"d3a761")
	for x in [-2.8,-1.4,0.,1.4,2.8]:
		piece(Vector3(x,.61,-.964),Vector3(.065,.95,.055),"45372c")
	for x in [-3.2,0.,3.2]:
		piece(Vector3(x,1.62,-3.65),Vector3(2.1,1.65,.3),"41322c")
		for y in [1.01,1.62,2.23]:
			piece(Vector3(x,y,-3.36),Vector3(2.15,.06,.5),"8a6544")
			for i in 5:
				var tint=["6f7748","c3a06d","8e4340","354857","d0bfa5"][i]
				var pos=Vector3(x-.8+i*.4,y+.17,-3.36)
				if kind in ["restaurant","bar","cafe"]:
					var bottle=piece(pos,Vector3(.18,.28,.18),tint)
					var glass=CylinderMesh.new()
					glass.height=.28
					glass.top_radius=.055
					glass.bottom_radius=.098
					glass.radial_segments=10
					bottle.mesh=glass
					piece(pos+Vector3.UP*.175,Vector3(.056,.09,.056),tint)
				else:piece(pos,Vector3(.31,.28,.25),tint)
	for x in [-3.35,3.35]:
		if kind=="garage":
			piece(Vector3(x,.45,1.),Vector3(1.7,.9,1.3),"802e27",true)
			for i in 4:
				piece(Vector3(x,.18+i*.19,1.67),Vector3(1.58,.15,.06),"ad4437")
				piece(Vector3(x,.2+i*.19,1.72),Vector3(.57,.04,.05),"bab5a6")
			for i in 3:
				var tire=MeshInstance3D.new()
				tire.mesh=TorusMesh.new()
				tire.mesh.inner_radius=.21
				tire.mesh.outer_radius=.43
				tire.mesh.rings=24
				tire.mesh.ring_segments=10
				tire.position=Vector3(x,1.01+i*.22,1.)
				tire.material_override=mats["41322c"]
				add_child(tire)
			continue
		if kind=="clothes":
			for i in [-1,1]:
				piece(Vector3(x+i*.79,.94,1),Vector3(.05,1.88,.05),"af9060")
			piece(Vector3(x,1.87,1),Vector3(1.68,.06,.06),"af9060")
			piece(Vector3(x,.06,1),Vector3(1.7,.12,.65),"46312d",true)
			for i in 5:
				var at=Vector3(x-.6+i*.3,1.05,1)
				piece(at,Vector3(.2,1.33,.57),["243a4b","72563e","453e39"][i%3],true)
				piece(at+Vector3.UP*.74,Vector3(.04,.18,.04),"d7bb8a")
			continue
		if kind=="restaurant":
			piece(Vector3(x,.79,1),Vector3(1.42,.09,1.2),"efe0c4")
			piece(Vector3(x,.85,1),Vector3(.36,.03,1.21),"902b38")
		for tz in [.68,1.32]:
			piece(Vector3(x+.32,.94,tz),Vector3(.14,.21,.14),"f8dbac")
		piece(Vector3(x,1.,1.),Vector3(.12,.33,.12),"b47943")
		piece(Vector3(x,1.24,1.),Vector3(.32,.23,.32),"f9c578")
		piece(Vector3(x,.74,1.),Vector3(1.38,.1,1.15),"805337",true)
		piece(Vector3(x,.35,1.),Vector3(.26,.7,.26),"45372c",true)
		for z in [.12,1.9]:
			piece(Vector3(x,.44,z),Vector3(.56,.16,.51),"a17a51",true)
			piece(Vector3(x,.19,z),Vector3(.19,.38,.19),"45372c")
			piece(Vector3(x,.034,z),Vector3(.46,.058,.42),"45372c")
			piece(Vector3(x,.74,z+signf(z-1.)*.22),Vector3(.56,.58,.082),"805337",true)
	var title=Label3D.new()
	title.text={"bar":"БАР «БЛЮЗ»","cafe":"КОФЕ • ГОРЯЧИЙ ОБЕД","clothes":"АТЕЛЬЕ • ПАЛЬТО","restaurant":"РЕСТОРАН  •  СЕВЕР","garage":"МОТОРЫ  •  24 ЧАСА"}[kind]
	title.position=Vector3(0,2.85,-3.42)
	title.pixel_size=.009
	title.font_size=48
	title.modulate=Color("ffe2aa")
	add_child(title)
	merchant=preload("res://resident.gd").new()
	add_child(merchant)
	merchant.outfit(13,scene.street)
	merchant.position=Vector3(.2,0,-2.36)
	merchant.rotation.y=PI
	# Leave the middle lane clear for Arthur.
	for side in [-1,1]:
		var visitor=preload("res://resident.gd").new()
		add_child(visitor)
		var identity=(6 if side<0 else 9)+kind.length()
		if side<0 and scene.life.venue and scene.city.reservations.has(scene.life.venue.at):
			identity=scene.city.reservations[scene.life.venue.at]
		visitor.outfit(identity,scene.street)
		visitor.position=Vector3(side*2.,0,2.52 if side<0 else .03)
		guests.append({"actor":visitor,"side":side,"step":0 if side<0 else 2,"pause":0.})
	piece(Vector3(0,1.26,3.8),Vector3(1.95,2.52,.05),"32251d")
	for side in [-1,1]:
		piece(Vector3(.43*side,1.26,3.76),Vector3(.8,2.45,.05),"75523a")
		piece(Vector3(.43*side,1.63,3.72),Vector3(.61,1.24,.04),"b6a48b")
		piece(Vector3(.14*side,1.,3.66),Vector3(.06,.32,.08),"e4b760")
	var exit=Label3D.new()
	exit.text="ВЫХОД"
	exit.position=Vector3(0,2.7,3.72)
	exit.rotation.y=PI
	exit.font_size=42
	add_child(exit)
	batch_furnishings()

# Only batch static boxes made by piece(). Colliders, NPCs and trigger nodes remain separate.
func batch_furnishings():
	var groups={}
	var palette=mats.values()
	for child in get_children():
		if child is MeshInstance3D and child.mesh is BoxMesh and child.material_override in palette:
			var mat=child.material_override
			if not groups.has(mat):groups[mat]=[]
			groups[mat].append(child)
	for mat in groups:
		var pieces=groups[mat]
		if pieces.size()<3:continue
		var m=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.mesh=BoxMesh.new()
		m.mesh.material=mat
		m.instance_count=pieces.size()
		for i in pieces.size():
			var part=pieces[i]
			m.set_instance_transform(i,part.transform.scaled_local(part.mesh.size))
			part.free()
		var batch=MultiMeshInstance3D.new()
		batch.multimesh=m
		add_child(batch)
func update(dt,p,_day):
	clock+=dt
	shadow.position=Vector3(p.x,.048,p.z)
	merchant.speaking=maxf(0.,merchant.speaking-dt)
	merchant.activity="talk" if merchant.speaking>.1 else "scan"
	merchant.animate(dt,0.,clampf(p.x*.2,-.5,.5),clock,3.)
	for guest in guests:
		var actor=guest.actor
		var side=guest.side
		if type in ["restaurant","bar","cafe"] and side<0:
			table_guest(actor,dt)
			continue
		actor.activity=("inspect" if type=="garage" else ("collar" if type=="clothes" else "talk")) if guest.pause>0. else "walk"
		var goal=Vector3(side*1.94,0,[.04,.98,2.68,.98][guest.step])
		var speed=0.
		guest.pause=maxf(0.,guest.pause-dt)
		actor.speaking=maxf(0.,actor.speaking-dt)
		var gap=goal-actor.position
		if guest.pause>0.:
			actor.rotation.y=lerp_angle(actor.rotation.y,0. if guest.step==1 else -side*PI*.5,dt*4.)
		elif gap.length()<.05:
			guest.step=(guest.step+1)%4
			guest.pause=3.+float(guest.step)*.62
			if guest.step==1:
				actor.speaking=1.6
				merchant.speaking=1.
		elif actor.position.distance_to(p)>.78 or gap.dot(p-actor.position)<0.:
			speed=.88
			actor.rotation.y=lerp_angle(actor.rotation.y,atan2(-gap.x,-gap.z),dt*6.)
			actor.position=actor.position.move_toward(goal,speed*dt)
		actor.animate(dt,speed,0.,clock,3.)

# Exit along the free aisle before returning to the same chair.
func table_guest(actor,dt):
	var t=fposmod(clock,18.)
	var approach=smoothstep(.15,2.25,t)-smoothstep(14.8,16.9,t)
	var sit=smoothstep(2.42,3.38,t)-smoothstep(13.45,14.48,t)
	var before=actor.position
	actor.position=Vector3(lerpf(-1.94,-3.35,approach),0.,lerpf(2.57,1.91,sit))
	actor.rotation.y=lerp_angle(PI*.5 if t<13. else -PI*.5,0.,smoothstep(1.71,2.43,t)-smoothstep(14.52,15.2,t))
	actor.activity=("drink" if t<9. else "talk") if sit>.94 else "walk"
	actor.speaking=float(t>9. and t<12.5)
	actor.animate(dt,before.distance_to(actor.position)/dt,.23*sin(clock),clock,3.)
	if sit<=0.:return
	var sk=actor.sk
	var id=actor.bones.Hips
	var hips=sk.get_bone_pose_position(id)
	hips.y=lerpf(hips.y,.615/actor.height,sit)
	sk.set_bone_pose_position(id,hips)
	for side in ["L","R"]:
		for pair in [["Thigh",-1.46],["Shin",1.43],["Tail",-1.29]]:
			var joint=actor.bones[pair[0]+side]
			sk.set_bone_pose_rotation(joint,sk.get_bone_pose_rotation(joint).slerp(Quaternion(Vector3.RIGHT,pair[1]),sit))
