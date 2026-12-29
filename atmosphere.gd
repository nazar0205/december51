extends Node3D
var world
var street
var lamps=[]
var shafts=[]
var windows=[]
var smoke=[]
var papers=[]
var heads=[]
var road
var clock=0.
var delay=0.
var fade=0.
var wet=0.
var dirt=0.
var fabrics=[]
var lamp_mask=Image.create(192,192,false,Image.FORMAT_R8)
var mask
var road_cars=[]
const AUTOS=[&"auto0",&"auto1",&"auto2"]
const HUES=[&"hue0",&"hue1",&"hue2"]
var mirrors=[Vector4.INF,Vector4.INF,Vector4.INF]
var paints=[null,null,null]
func mirror(i:int,value:Vector4):
	if mirrors[i]!=value:
		mirrors[i]=value
		road.set_shader_parameter(AUTOS[i],value)
var weathering=0.
var integrated=false
var lantern=ShaderMaterial.new()
var headlight=ShaderMaterial.new()
var display=ShaderMaterial.new()
var leaks=[]
var spill=0

func shaft(parent,mat,radius):
	var m=MeshInstance3D.new()
	m.mesh=CylinderMesh.new()
	m.mesh.height=1.
	m.mesh.radial_segments=12
	m.mesh.rings=0
	m.mesh.top_radius=radius
	m.mesh.bottom_radius=1.
	m.mesh.cap_bottom=false
	m.mesh.cap_top=false
	m.mesh.material=mat
	m.cast_shadow=0
	m.hide()
	parent.add_child(m)
	return m

func setup(scene):
	world=scene
	street=scene.street
	road=street.materials["66788c"]
	lamp_mask.fill(Color.WHITE)
	mask=ImageTexture.create_from_image(lamp_mask)
	for mat in street.materials.values():
		if mat is ShaderMaterial and mat.shader==preload("res://surface.gdshader"):
			mat.set_shader_parameter("power",mask)
	road.set_shader_parameter("elevation",preload("res://avenue.png"))
	for mat in [lantern,headlight,display]:mat.shader=preload("res://lightshaft.gdshader")
	for b in street.breakables:
		if b.kind=="lamp":lamps.append(b)
	for part in scene.player.skeleton.get_children():
		for i in part.mesh.get_surface_count():
			var m=part.get_surface_override_material(i)
			if m is ShaderMaterial and m.shader==preload("res://cloth.gdshader"):fabrics.append(m)
	for beam in scene.driving.car.beams:
		var cone=shaft(beam,headlight,.08)
		cone.transform=Transform3D(Basis(Vector3.RIGHT,PI*.5).scaled_local(Vector3(1.7,8.,1.4)),Vector3(0,0,-4.))
		heads.append(cone)
	for i in 6:
		shafts.append(shaft(self,lantern,.078))
		windows.append(shaft(self,display,.51))
		var fx=preload("res://carfire98.gd").new()
		add_child(fx)
		fx.setup()
		fx.smoke.amount=12
		fx.smoke.lifetime=3.1
		fx.smoke.scale_amount_max=2.7
		fx.smoke.mesh.material.albedo_color=Color(.84,.9,1.,.36)
		smoke.append(fx)
		var sheet=MeshInstance3D.new()
		sheet.mesh=BoxMesh.new()
		sheet.mesh.size=Vector3(.32,.004,.23)
		sheet.mesh.material=StandardMaterial3D.new()
		sheet.mesh.material.albedo_color=Color("afa898")
		sheet.cast_shadow=0
		add_child(sheet)
		sheet.hide()
		papers.append(sheet)
	for i in 10:
		var stain=MeshInstance3D.new()
		stain.mesh=PlaneMesh.new()
		stain.mesh.size=Vector2(.33,.51)
		var mat=StandardMaterial3D.new()
		mat.roughness=.08
		mat.metallic=.6
		mat.albedo_color=Color(.12,.08,.063,.61)
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_texture=preload("res://floorlight.png")
		stain.mesh.material=mat
		stain.cast_shadow=0
		add_child(stain)
		stain.hide()
		leaks.append([stain,0.])

func blackout(at):
	var p=Vector2(at.x,at.z)*(.64)+Vector2(96,96)
	for x in range(-3,4):
		for z in range(-3,4):
			var cell=Vector2i(p)+Vector2i(x,z)
			if cell.x<0 or cell.y<0 or cell.x>=192 or cell.y>=192:continue
			var distance=Vector2(cell).distance_to(p-Vector2(.5,.5))
			var v=minf(lamp_mask.get_pixelv(cell).r,smoothstep(1.1,3.2,distance))
			lamp_mask.set_pixelv(cell,Color(v,v,v))
	mask.update(lamp_mask)

func nearest(pool,at,limit,range_sq):
	var result=[]
	for item in pool:
		if item.broken:continue
		var distance=item.position.distance_squared_to(at)
		if distance>range_sq:continue
		var i=0
		while i<result.size() and result[i][0]<distance:i+=1
		if i<limit:
			result.insert(i,[distance,item])
			if result.size()>limit:result.pop_back()
	return result

func volumes(enabled:bool):
	if integrated==enabled:return
	integrated=enabled
	for mat in [lantern,display,headlight]:
		mat.shader=preload("res://volume123.gdshader") if enabled else preload("res://lightshaft.gdshader")
		if enabled:
			mat.set_shader_parameter("eddies",preload("res://grit.png"))
			mat.set_shader_parameter("neck",.51 if mat==display else (.08 if mat==headlight else .078))
	for m in heads+shafts+windows:
		m.mesh.cap_bottom=enabled
		m.mesh.cap_top=enabled

func air(at,c,tier):
	volumes(tier>=2 and RenderingServer.get_current_rendering_method()=="mobile" and DisplayServer.get_name()!="headless")
	var active=tier>0 and c.lamps>.075 and not world.life.inside
	var density=.66+c.weather.y*.59+c.weather.x*.31
	lantern.set_shader_parameter("strength",.086*c.lamps*density)
	display.set_shader_parameter("strength",.066*c.lamps*density)
	headlight.set_shader_parameter("strength",.098*density)
	for m in heads:m.visible=tier>0
	var count=[0,2,4,6][tier]
	var posts=nearest(lamps,at,count,529.) if active else []
	var panes=nearest(street.storefronts,at,count,289.) if active else []
	var stack=0
	for pos in street.stacks:
		if stack>=count or world.life.inside:break
		if at.distance_squared_to(pos)>1050.:continue
		var fx=smoke[stack]
		fx.position=pos-Vector3(0,1.02,-1.7)
		fx.smoke.emitting=true
		fx.smoke.gravity=Vector3(.28+c.wind.x,.42,c.wind.z)
		stack+=1
	for i in 6:
		if i>=stack:smoke[i].smoke.emitting=false
		var m=shafts[i]
		m.visible=i<posts.size()
		if m.visible:
			m.position=posts[i][1].position-Vector3.UP*1.93
			m.scale=Vector3(2.42,3.81,2.42)
		var glow=windows[i]
		glow.visible=i<panes.size()
		if glow.visible:
			var pane=panes[i][1]
			var dir=pane.basis.z
			var axis=(Vector3.UP*1.9-dir*1.35).normalized()
			glow.transform=Transform3D(Basis(Quaternion(Vector3.UP,axis)).scaled_local(Vector3(.83,2.36,1.73)),pane.position+dir*.72-Vector3.UP*.82)

func reflections(at,tier):
	if tier<2:return
	var current=[]
	for car in street.garage.fleet+street.garage.district:
		if not car.node.is_visible_in_tree():continue
		var dist=car.node.global_position.distance_squared_to(at)
		if dist>435.:continue
		var i=0
		while i<current.size() and current[i][0]<dist:i+=1
		if i<3:
			current.insert(i,[dist,car])
			if current.size()>3:current.pop_back()
	road_cars=current
	for i in 3:
		if i>=current.size():mirror(i,Vector4.ZERO)

func _physics_process(dt):
	clock+=dt
	delay-=dt
	fade+=dt
	var p=world.player
	var car=world.driving.car
	var c=world.winter.calendar
	var tier=world.setting("Качество")
	var at=p.position
	if delay<=0.:
		delay=.22
		air(at,c,tier)
		reflections(at,tier)
		wet=clampf(wet+(.007*c.weather.x if not world.life.inside and not car.occupied else -.03),0.,1.)
		dirt=clampf(dirt+(.003*p.velocity.length() if not world.life.inside and not car.occupied else -.005),0.,1.)
		for mat in fabrics:mat.set_shader_parameter("stains",Vector2(wet,dirt))
		weathering=clampf(weathering+.005*c.weather.x-.0008,0.,1.)
		for state in street.garage.fleet+street.garage.district:
			if not state.driver and state.node.is_visible_in_tree() and state.node.global_position.distance_squared_to(at)<784.:
				state.coating.set_shader_parameter("powder",.19+weathering*(.5 if state.lane else .81))
		if car.fittings.leak>0. and world.driving.fuel>0.:
			var item=leaks[spill]
			spill=(spill+1)%leaks.size()
			item[0].position=car.to_global(Vector3(.33,.023,1.98))
			item[0].show()
			item[1]=7.
		for item in leaks:
			item[1]-=.22
			if item[1]<=0.:item[0].hide()
	if tier>=2:
		for i in road_cars.size():
			var state=road_cars[i][1]
			if not is_instance_valid(state.node) or not state.node.is_visible_in_tree():
				mirror(i,Vector4.ZERO)
				continue
			var x=state.node.global_transform
			mirror(i,Vector4(x.origin.x,x.origin.z,x.basis.z.x,x.basis.z.z))
			var color=state.coating.get_shader_parameter("paint")
			if paints[i]==null or paints[i]!=color:
				paints[i]=color
				road.set_shader_parameter(HUES[i],color)
	if fade>.45:
		var step=fade*(.033+.14*c.weather.x)
		fade=0.
		world.sound.weather_marks(step)
		car.winter_fx.bury(step)
	for i in papers.size():
		var sheet=papers[i]
		sheet.visible=i<tier and not world.life.inside and c.wind.x>.11
		if not sheet.visible:continue
		if sheet.position.distance_squared_to(at)>225. or sheet.position==Vector3.ZERO:
			sheet.position=at+Vector3(-8.-i,.05,cos(clock+i*4.)*6.)
		sheet.position+=Vector3(c.wind.x*2.15,0.,c.wind.z+.25*sin(clock+i))*dt
		sheet.position.y=.058+pow(maxf(0.,sin(clock*1.7+i)),3.)*.52*c.storm
		sheet.rotation=Vector3(.14*sin(clock*3.),clock*.65,sheet.position.y*2.)
