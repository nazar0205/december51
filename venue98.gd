extends Node3D
var merchant
var clock=0.
var type=""
var mats={}
func piece(p,d,color,solid=false):
	var mesh=MeshInstance3D.new()
	mesh.mesh=BoxMesh.new()
	mesh.mesh.size=d
	if not mats.has(color):
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(color)
		mat.roughness=.75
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
	var walls={"bar":"46312d","cafe":"b5a389","clothes":"686a62"}[kind]
	piece(Vector3(0,-.12,0),Vector3(10,.24,8),"584130",true)
	piece(Vector3(0,3.3,0),Vector3(10,.2,8),"bdb2a0",true)
	for k in [-1,1]:
		piece(Vector3(k*4.9,1.6,0),Vector3(.2,3.2,8),walls,true)
		piece(Vector3(0,1.6,k*3.94),Vector3(10,3.2,.2),walls,true)
		piece(Vector3(k*4.75,.48,0),Vector3(.16,.96,8),"5b4235")
		var light=OmniLight3D.new()
		light.position=Vector3(k*2.4,2.7,0)
		light.light_color=Color("ffcc92")
		light.light_energy=2.2
		light.omni_range=7.
		add_child(light)
		piece(light.position+Vector3.UP*.1,Vector3(.52,.12,.52),"e2bc82")
	for x in [-3.6,-1.2,1.2,3.6]:
		piece(Vector3(x,.015,0),Vector3(.03,.015,7.8),"8a6c4a")
	piece(Vector3(0,.61,-1.34),Vector3(5.8,1.22,.72),"69412c",true)
	piece(Vector3(0,1.23,-1.34),Vector3(6.,.12,.91),"b49a72")
	for x in [-3.2,0.,3.2]:
		piece(Vector3(x,1.62,-3.65),Vector3(2.1,1.65,.3),"41322c")
		for y in [1.01,1.62,2.23]:
			piece(Vector3(x,y,-3.36),Vector3(2.15,.06,.5),"8a6544")
			for i in 5:
				piece(Vector3(x-.8+i*.4,y+.17,-3.36),Vector3(.17,.28,.15),["6f7748","c3a06d","8e4340","354857","d0bfa5"][i])
	for x in [-3.35,3.35]:
		piece(Vector3(x,.74,1.),Vector3(1.38,.1,1.15),"805337",true)
		piece(Vector3(x,.35,1.),Vector3(.26,.7,.26),"45372c",true)
		for z in [.12,1.9]:
			piece(Vector3(x,.44,z),Vector3(.56,.16,.51),"a17a51",true)
	var title=Label3D.new()
	title.text={"bar":"БАР «БЛЮЗ»","cafe":"КОФЕ • ГОРЯЧИЙ ОБЕД","clothes":"АТЕЛЬЕ • ПАЛЬТО"}[kind]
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
func update(dt,p,_day):
	clock+=dt
	merchant.animate(dt,0.,clampf(p.x*.2,-.5,.5),clock,3.)
