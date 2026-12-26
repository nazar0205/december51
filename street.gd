extends Node3D
var batches = {}
var materials={}
var grain=NoiseTexture2D.new()
var rng=RandomNumberGenerator.new()
var curb=0.0

func surface(color):
	if materials.has(color): return materials[color]
	var kind=0
	if color in ["804f47","49576a","947765","586356"]: kind=1
	if color=="66788c": kind=2
	if color==SNOW: kind=3
	var mat
	if kind:
		mat=ShaderMaterial.new()
		mat.shader=preload("res://surface.gdshader")
		mat.set_shader_parameter("tint",Color(color))
		mat.set_shader_parameter("grain",grain)
		mat.set_shader_parameter("kind",kind)
	else:
		mat=StandardMaterial3D.new()
		mat.albedo_color=Color(color)
		if color in ["ffc379","ff654c","fff0ac"]:
			mat.emission_enabled=true
			mat.emission=Color(color)
			mat.emission_energy_multiplier=1.45
		if color in ["c0c7ca","3b1019","193841"]:
			mat.metallic=.48
			mat.roughness=.24
	materials[color]=mat
	return mat
const SNOW = "dae5ee"
const IRON = "243041"

func block(p, s, color, solid=false, shape="box"):
	var key = color+shape+str(Vector2i(floor(p.x/42),floor(p.z/42)))
	if not batches.has(key):
		var mesh = BoxMesh.new() if shape=="box" else CylinderMesh.new()
		if shape!="box":
			mesh.height=1
			mesh.top_radius=0 if shape=="pine" else 0.5
			mesh.radial_segments=12
		if shape=="oval":
			mesh=SphereMesh.new()
			mesh.radial_segments=12
			mesh.rings=6
		mesh.material=surface(color)
		batches[key]=[mesh,[]]
	batches[key][1].append(Transform3D(Basis.from_scale(s),p))
	if solid:
		var body=StaticBody3D.new()
		var col=CollisionShape3D.new()
		col.shape=BoxShape3D.new()
		col.shape.size=s
		body.add_child(col)
		add_child(body)
		body.position=p

func flush():
	for group in batches.values():
		var inst=MultiMeshInstance3D.new()
		var m=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.mesh=group[0]
		m.instance_count=group[1].size()
		for i in m.instance_count:
			m.set_instance_transform(i,group[1][i])
		inst.multimesh=m
		inst.visibility_range_end=108 if group[1].size()<70 else 72
		inst.visibility_range_end_margin=6
		add_child(inst)
	batches.clear()

func fir(p,h):
	block(p+Vector3.UP*h*.15,Vector3(.48,h*.3,.48),"493637",true)
	for j in 4:
		var w=h*(.55-.09*j)
		var center=p+Vector3.UP*h*(.36+j*.15)
		block(center,Vector3(w,h*.42,w),"173f39",false,"pine")
		block(center+Vector3.UP*h*.05,Vector3(w*.94,h*.38,w*.94),SNOW,false,"pine")
		for i in 12:
			var a=i*PI/6+j
			block(center+Vector3(cos(a)*w*.411,-h*.147,sin(a)*w*.411),Vector3.ONE*.115,["ff654c","fff0ac"][i%2],false,"round")

func _ready():
	rng.seed=1951
	grain.width=256
	grain.height=256
	grain.seamless=true
	grain.noise=FastNoiseLite.new()
	grain.noise.frequency=.085
	block(Vector3(0,-.51,0),Vector3(300,1,300),SNOW,true)
	for axis in [-106,-52,0,52,106]:
		block(Vector3(axis,0,0),Vector3(9,.016,300),"66788c")
		block(Vector3(0,.001,axis),Vector3(300,.018,9),"66788c")
	for side in [-1,1]:
		block(Vector3(149*side,1,0),Vector3(2,3,300),"6b5150",true)
		block(Vector3(0,1,149*side),Vector3(300,3,2),"6b5150",true)
		for j in range(-16,17):
			var z=j*9+5
			if abs(z)<=45 or abs(abs(z)-52)<9 or abs(abs(z)-106)<9: continue
			outer(side*14,z)
		for j in 10:
			var z=j*9-40
			if abs(z)<8: continue
			var h=6+3*((j+side+1)%3)
			var x=side*8.5
			block(Vector3(side*13,h*.5,z),Vector3(9,h,8.94),["804f47","49576a","947765","586356"][j%4],true)
			front(side,z,h,j)
			for y in [3,h]:
				block(Vector3(x,y,z),Vector3(.6,.32,9),IRON)
				block(Vector3(x,y+.21,z),Vector3(.65,.12,9),SNOW)
			for y in range(1,h,3):
				for k in [-3,-1,1,3]:
					var pos=Vector3(x,y+.55,z+k)
					block(pos,Vector3(.13,1.85,1.52),IRON)
					block(pos-Vector3.RIGHT*side*.08,Vector3(.08,1.6,1.31),"ffc379" if (k+j+y)%5!=0 else "334356")
					block(pos-Vector3.RIGHT*side*.14,Vector3(.06,1.65,.07),IRON)
					block(pos-Vector3.RIGHT*side*.14+Vector3.UP*.28,Vector3(.06,.07,1.4),IRON)
					block(pos-Vector3.UP*.92,Vector3(.55,.1,1.75),SNOW)
			block(Vector3(x,1.2,z),Vector3(.4,2.4,1.45),"413337")
			for k in 18:
				block(Vector3(x-side*.51,2.94,z-4.25+.5*k),Vector3(.98,.23,.5),"a13c34" if k%2 else "efdfbf")
			if j%2==0:
				fir(Vector3(side*6,0,z),4)
			var lamp=Vector3(side*5,0,z+3)
			block(lamp+Vector3.UP*1.8,Vector3(.16,3.6,.16),IRON,true,"round")
			block(lamp+Vector3.UP*3.85,Vector3(.45,.65,.45),"fff0ac",false,"round")
			block(lamp+Vector3.UP*4.33,Vector3(.78,.32,.78),IRON,false,"pine")
			if abs(z)<14:
				var light=OmniLight3D.new()
				add_child(light)
				light.position=lamp+Vector3.UP*3.7
				light.light_color=Color("ffb55e")
				light.omni_range=7
				light.light_energy=3
	for z in [-38,-20,-2,16,34]:
		for i in 61:
			var x=(i-30)*.28
			block(Vector3(x,5+x*x*.025,z),Vector3.ONE*.105,["ffc379","fff0ac","ff654c"][i%3],false,"round")
	fir(Vector3(0,0,-13),9)
	for x in [-130,-79,-27,27,79,130]:
		for z in [-130,-79,-27,27,79,130]:
			for offset in [-10,10]:
				outer(x,z+offset,31,16)
			for k in [-1,1]:
				fir(Vector3(x+k*18,0,z+7),rng.randf_range(5,9))
				block(Vector3(x+k*16, .6,z),Vector3(.1,1.2,4),"604536",true)
	for i in range(-14,15):
		var z=i*3
		if abs(z)<6: continue
		for side in [-1,1]:
			block(Vector3(side*4.68,.04,z),Vector3(.35,.15,2.98),"858896")
			block(Vector3(side*4.85,.05,z),Vector3(rng.randf_range(.65,1.4),rng.randf_range(.24,.62),3.7),SNOW,false,"oval")
	for z in [-31,-18,11,27,39]:
		car(Vector3(3.42,0,z),"3b1019")
		car(Vector3(-3.42,0,z-3),"193841")
	flush()

func outer(x,z,w=11,d=8):
	var h=rng.randi_range(2,4)*3
	block(Vector3(x,h*.5,z),Vector3(w,h,d),["804f47","49576a","947765","586356"][rng.randi()%4],true)
	block(Vector3(x,h+.1,z),Vector3(w+.6,.3,d+.6),SNOW)
	for side in [-1,1]:
		for y in range(2,h,3):
			for i in range(-int(w/2)+1,int(w/2),3):
				block(Vector3(x+i,y,z+side*d*.5),Vector3(1.3,1.5,.12),"ffc379" if rng.randf()<.35 else IRON)
			for i in range(-int(d/2)+1,int(d/2),3):
				block(Vector3(x+side*w*.5,y,z+i),Vector3(.12,1.5,1.3),IRON)
	var occ=OccluderInstance3D.new()
	occ.occluder=BoxOccluder3D.new()
	occ.occluder.size=Vector3(w-.2,h-.2,d-.2)
	occ.position=Vector3(x,h*.5,z)
	add_child(occ)

func front(side,z,h,j):
	var x=side*8.15
	block(Vector3(x,h*.5,z+4.18),Vector3(.15,h,.15),"474448",false,"round")
	block(Vector3(x,3.8,z),Vector3(.38,1.02,7.9),["193841","3b1019",IRON][j%3])
	block(Vector3(x,4.36,z),Vector3(.65,.12,8),SNOW)
	block(Vector3(side*13,h+.1,z),Vector3(9,.3,9),SNOW)
	block(Vector3(side*11,h+.55,z+2),Vector3(1,1.4,1),"804f47")
	var sign=Label3D.new()
	sign.text=["ASHFORD BANK","PINE HOTEL","MILLER & CO.","RECORDS","CAFE  •  51","DRUGS","CAFE  •  51","TAILOR","BAKERY","BOOKS"][(j+ (3 if side<0 else 0))%10]
	sign.position=Vector3(x-side*.23,3.8,z)
	sign.rotation.y=-side*PI/2
	sign.font_size=64
	sign.pixel_size=.011
	sign.modulate=Color("ffe2aa")
	sign.visibility_range_end=45
	add_child(sign)
	for i in 20:
		var a=TAU*i/20
		block(Vector3(x,1.85+cos(a)*.35,z+sin(a)*.35),Vector3.ONE*.15,"ff654c" if i%5==0 else "173f39",false,"oval")

func car(p,c):
	block(p+Vector3.UP*.62,Vector3(1.81,.61,4.65),c,true)
	block(p+Vector3.UP*.89,Vector3(1.85,.34,4.76),c,false,"oval")
	block(p+Vector3(0,1.11,.12),Vector3(1.56,.75,2.61),"243041")
	block(p+Vector3(0,1.48,.12),Vector3(1.74,.34,2.9),c,false,"oval")
	block(p+Vector3(0,1.56,.12),Vector3(1.72,.24,2.82),SNOW,false,"oval")
	block(p+Vector3(0,1.03,-1.74),Vector3(1.68,.13,1.44),SNOW,false,"oval")
	for side in [-1,1]:
		block(p+Vector3(0,.4,side*2.35),Vector3(1.94,.15,.17),"c0c7ca")
		block(p+Vector3(side*.8,1.23,.12),Vector3(.06,.48,.1),c)
		block(p+Vector3(side*.8,1.03,0),Vector3(.1,.05,4),"c0c7ca")
		for end in [-1,1]:
			block(p+Vector3(side*.67,.76,end*2.31),Vector3(.27,.26,.12),"ff654c" if end==1 else "fff0ac",false,"oval")
			block(p+Vector3(side*.88,.39,end*1.52),Vector3(.29,.76,.76),"151822",false,"oval")
			block(p+Vector3(side*1.01,.39,end*1.52),Vector3(.07,.38,.38),"c0c7ca",false,"oval")
