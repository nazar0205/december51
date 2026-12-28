extends Node3D
var merchant_body
var fallen=false
var merchant
var clock=0.
var lights=[]
var window=[]
var frames=[]
var opened=[false,false]
var shadow
func setup(scene,shop):
	var setpiece=(preload("res://Bakery.glb") if shop else preload("res://Flat.glb")).instantiate()
	add_child(setpiece)
	var part=setpiece.find_children("*","MeshInstance3D",true,false)[0]
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in part.mesh.get_surface_count():
		var name_key=part.mesh.surface_get_material(i).resource_name
		var m=ShaderMaterial.new()
		m.shader=preload("res://room.gdshader")
		m.set_shader_parameter("veneer",preload("res://veneer.png"))
		m.set_shader_parameter("plan",preload("res://floorlight.png"))
		m.set_shader_parameter("shop",shop)
		m.set_shader_parameter("timber",name_key in ["76462e","452c24","bb8653","975e38"])
		m.set_shader_parameter("grain",preload("res://grit.png"))
		m.set_shader_parameter("pigment",Color(name_key))
		if name_key=="dba558":m.set_shader_parameter("metal",.61)
		if name_key=="ffcb74":m.set_shader_parameter("light",1.3)
		if name_key=="8298af":m.set_shader_parameter("light",.3)
		part.set_surface_override_material(i,m)
	solid(Vector3(0,-.12,0),Vector3(10,.24,8))
	for sign_x in [-1,1]:
		solid(Vector3(sign_x*4.97,1.58,0),Vector3(.32,3.16,8))
		solid(Vector3(0,1.58,sign_x*3.94),Vector3(10,3.16,.54))
		lamp(Vector3(sign_x*2.,2.46,0),5.65,.83)
		var pane=MeshInstance3D.new()
		pane.mesh=QuadMesh.new()
		pane.mesh.size=Vector2(2.04,1.985)
		var glass=ShaderMaterial.new()
		glass.shader=preload("res://pane8.gdshader")
		glass.set_shader_parameter("city",preload("res://skyline.jpg"))
		glass.set_shader_parameter("ice",preload("res://grit.png"))
		glass.set_shader_parameter("offset",.45+sign_x*.23)
		window.append(glass)
		pane.material_override=glass
		pane.cast_shadow=0
		pane.position=Vector3(sign_x*3.28,1.82,-3.727)
		var hinge=Node3D.new()
		hinge.position=pane.position+Vector3.RIGHT*sign_x*1.02
		add_child(hinge)
		hinge.add_child(pane)
		pane.position=Vector3.LEFT*sign_x*1.02
		frames.append(hinge)
	solid(Vector3(0,3.28,0),Vector3(10,.22,8))
	shadow=scene.street.shade(Vector3.ZERO,.98,.79)
	shadow.reparent(self,false)
	if shop:
		solid(Vector3(0,.61,-.72),Vector3(6.96,1.22,1.11))
		solid(Vector3(0,1.26,-3.35),Vector3(4.,2.52,.71))
		merchant_body=solid(Vector3(.57,.84,-1.98),Vector3(.66,1.68,.67))
		merchant=preload("res://resident.gd").new()
		add_child(merchant)
		merchant.outfit(5,scene.street)
		merchant.position=Vector3(.57,0,-1.98)
		merchant.rotation.y=PI
		lamp(Vector3(0,2.1,-.38),3.92,.98)
		letter("ПЕКАРНЯ ЭШФОРДА",Vector3(0,2.63,-3.),.19)
		letter("ХЛЕБ    15¢           БУЛОЧКИ    10¢",Vector3(0,.57,-.104),.14)
	else:
		for item in [[-.09,2.29,1.3,.848],[-1.22,2.05,.48,.68],[1.24,2.38,.67,.52]]:
			var art=MeshInstance3D.new()
			art.mesh=QuadMesh.new()
			art.mesh.size=Vector2(item[2]-.235,item[3]-.235)
			var paper=StandardMaterial3D.new()
			paper.albedo_texture=preload("res://skyline.jpg")
			paper.uv1_scale=Vector3(.158,.19,1.)
			paper.uv1_offset=Vector3(.42+item[0]*.272,.32,0.)
			paper.albedo_color=Color("e1c298")
			art.material_override=paper
			art.position=Vector3(item[0],item[1],-3.777)
			art.cast_shadow=0
			add_child(art)
		solid(Vector3(-3.28,.4,-1.88),Vector3(2.28,.8,2.63))
		solid(Vector3(-1.68,.4,-2.81),Vector3(.78,.8,.68))
		solid(Vector3(-3.42,1.23,3.38),Vector3(2.24,2.46,1.))
		solid(Vector3(0,.74,-3.32),Vector3(2.,1.48,.84))
		solid(Vector3(3.21,.56,-3.014),Vector3(3.07,1.12,1.12))
		solid(Vector3(3.29,.43,.212),Vector3(2.1,.86,1.27))
		for z in [-.79,1.23]:solid(Vector3(3.075,.56,z),Vector3(.61,1.12,.64))
		lamp(Vector3(-1.68,1.23,-2.81),2.58,1.3)
		lamp(Vector3(3.928,1.33,.183),2.56,1.18)

func solid(where,dims):
	if where.y>0. and where.y<1.46 and dims.x<1.:
		var patch=get_parent().scene.street.shade(Vector3(where.x,.042,where.z),dims.x*1.52,dims.z*1.79)
		patch.reparent(self,false)
	var wall=StaticBody3D.new()
	wall.position=where
	add_child(wall)
	var col=CollisionShape3D.new()
	col.shape=BoxShape3D.new()
	col.shape.size=dims
	wall.add_child(col)
	return wall

func lamp(where,radius,power):
	var bulb=OmniLight3D.new()
	bulb.position=where
	bulb.omni_range=radius
	bulb.light_energy=power
	bulb.light_color=Color("ffe1bb") if where.y>2. else Color("ffbf74")
	bulb.omni_attenuation=1.38
	add_child(bulb)
	lights.append(bulb)

func letter(title,where,h):
	var text=Label3D.new()
	text.text=title
	text.position=where
	text.pixel_size=h/62.
	text.font_size=64
	text.outline_size=4
	text.modulate=Color("ffe2a3")
	add_child(text)

func update(dt,p,day):
	clock+=dt
	for i in frames.size():
		var target=(1.03 if i else -1.03) if opened[i] else 0.
		frames[i].rotation.y=move_toward(frames[i].rotation.y,target,dt*1.85)
	shadow.position=Vector3(p.x,.048,p.z)
	for m in window:m.set_shader_parameter("daylight",day)
	if merchant and not fallen:
		merchant.animate(dt,0.,clampf((p.x-.57)*.32,-.6,.6),clock,3.)
		merchant.speaking=maxf(0.,merchant.speaking-dt)
