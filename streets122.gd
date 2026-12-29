extends RefCounted

const U=Vector3.UP
const R=Vector3.RIGHT
const Z=Vector3.BACK
const DARK="242c34"
const RED="9e3029"
const GREEN="235044"
const GOLD="d59950"
const WHITE="e3cfaa"
const SNOW="dae5ee"
var s
var sheets={}
var printed={}
var cast_list=[]
var vents=[]
var stops=[]
var orders=0

# One indexed atlas surface per 52m sector, including the night lettering.
func poster(c,n,w,h,id):
	printed[id]=true
	var key=s.tile(c,52.)
	if not sheets.has(key):
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		sheets[key]=st
	var st=sheets[key]
	var side=U.cross(n)
	for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]:
		st.set_uv((Vector2(id%10,floori(id/10.))+.019*Vector2.ONE+.962*uv)*.1)
		st.set_normal(n)
		st.add_vertex(c+side*w*(uv.x-.5)+U*h*(.5-uv.y))

func finish():
	var mat=StandardMaterial3D.new()
	mat.albedo_texture=preload("res://print122.png")
	mat.emission_enabled=true
	mat.emission_texture=mat.albedo_texture
	mat.emission=Color.WHITE
	mat.emission_energy_multiplier=.42
	mat.roughness=.7
	for key in sheets:
		var obj=MeshInstance3D.new()
		obj.add_to_group("print122")
		obj.mesh=sheets[key].commit()
		obj.material_override=mat
		obj.cast_shadow=0
		obj.visibility_range_end=57
		obj.visibility_range_end_margin=4
		s.add_child(obj)
	sheets.clear()
	s=null

func box(c,x,y,z,color,solid=false):
	s.block(c,Vector3(x,y,z),color,solid)

func person(p,angle,job):
	cast_list.append([p,angle,job])

func bicycle(p):
	for side in [-1,1]:
		var hub=p+Z*.56*side+U*.35
		for i in 12:
			var a=Basis(R,i*PI/6.)*U*.331
			var b=Basis(R,(i+1)*PI/6.)*U*.331
			s.block(hub+(a+b)*.5,Vector3(.048,.045,.18),DARK,false,"box",Basis(R,(i+.5)*PI/6.))
			if i%3==0:s.rod(hub,hub+a,.016,"abbaba")
		s.rod(hub,p+U*.29,.051,RED)
		s.rod(hub,p+U*.89+Z*.32*side,.043,RED)
		s.rod(p+U*.29,p+U*.89+Z*.32*side,.044,RED)
	s.rod(p+U*.8-Z*.34,p+U*.8+Z*.34,.047,RED)
	box(p+U*.92-Z*.33,.18,.065,.26,DARK)
	box(p+U*.97+Z*.32,.56,.05,.06,DARK)
	s.solid_box(p+U*.46,Vector3(.33,.92,1.76))

func stall(p,n,id):
	var side=U.cross(n)
	var color=[GREEN,RED,"274563"][id%3]
	box(p+U*.424,.89,.85,1.86,color,true)
	box(p+U*.88,1.08,.085,2.1,WHITE)
	for k in [-1,1]:box(p+U*1.52+Z*.88*k,.072,1.39,.075,GOLD)
	for i in 11:
		box(p+U*2.15+Z*(i-5)*.198,1.45,.19,.199,color if i%2 else WHITE)
		s.block(p+n*.67+U*2.07+Z*(i-5)*.198,Vector3(.125,.24,.199),color if i%2 else WHITE,false,"oval")
	box(p+U*2.29,1.47,.105,2.22,SNOW)
	poster(p+n*.452+U*.46,n,1.64,.66,60+id)
	for i in 5:
		var a=p+Z*(i-2)*.34
		var h=.1+.044*((i+id)%4)
		box(a+U*(.93+h*.5),.47,h,.31,[WHITE,RED,GOLD,GREEN][(i+id)%4])
		box(a+U*(.936+h),.5,.018,.065,WHITE)
	poster(p+side*.94+U*1.5,side,.78,.85,id*3)
	person(p-n*.77,atan2(-n.x,-n.z),"sell")

func avenue(street):
	s=street
	s.detail=true
	for k in [-1,1]:
		var n=-R*k
		for j in [0,1,2,3,6,7,8,9]:
			var z=9*j-40
			var i=j+(10 if k>0 else 0)
			var p=Vector3(k*9.31,0,z+2.86)
			var edge=Vector3(k*5.58,0,z+1.49)
			var c=p-n*.51+U*1.47-Z*(1.64 if i in [3,6,11,17] else 0.)
			box(c,.13,1.69,1.08,DARK)
			poster(c+n*.068,n,.97,1.52,i)
			box(c+U*.89,.21,.093,1.13,SNOW)
			var sign_at=Vector3(k*8.98,3.54,z-3.48)
			for y in [-.48,.48]:box(sign_at+U*y-n*.77,1.58,.055,.067,GOLD)
			box(sign_at,1.09,1.3,.14,DARK)
			for face in [Z,-Z]:
				poster(sign_at+face*.073,face,1.,1.21,60+[21,20,18,25,0,0,36,37,38,39][j] if k>0 else [85,72,69,84,60,60,99,81,66,78][j])
			for t in [-1,1]:
				for y in 6:s.block(sign_at+R*.513*t+U*(y-2.5)*.22,Vector3.ONE*.068,"ffc379",false,"oval")
			if i in [3,6,11,17]:
				stall(p+n*.41,n,{3:2,6:5,11:1,17:0}[i])
				person(p+n*1.33,atan2(n.x,n.z),"buy")
			elif i%3==0:bicycle(p)
			else:
				for a in 3:s.gift(p+Z*(a-1)*.39,.32+a*.052,i+a)
				if i%2:s.fir(p-Z*.96,2.17,1)
			if i in [2,12,16,7]:
				box(edge+U*.59,.49,1.17,.54,"29496a",true)
				box(edge+U*1.22,.56,.13,.61,SNOW)
				box(edge+n*.25+U*.99,.03,.072,.38,DARK)
				poster(edge+n*.255+U*.65,n,.49,.3,63)
			else:
				box(edge+U*.58,.07,1.16,.07,DARK,true)
				box(edge+U*1.16,.23,.35,.18,"909896")
				box(edge+U*1.2+n*.118,.022,.13,.14,DARK)
				box(edge+U*1.355,.23,.043,.19,SNOW)
			var grate=Vector3(4.78*k,.019,z+3.66)
			box(grate,.38,.012,.76,DARK)
			for t in 7:box(grate+U*.009+Z*(t-3)*.1,.37,.012,.032,"6b757d")
			if i%2:vents.append(grate)
			if i in [1,8,13,19]:
				var top=Vector3(k*10.56,s.DESIGN.height(k,j)+1.88,z)
				for t in [-1,1]:box(top+Z*t*2.-U*1.46,.13,2.61,.14,DARK)
				box(top,.2,3.,6.9,DARK)
				poster(top+n*.105,n,6.71,2.85,20+i)
				box(top+U*1.54,.41,.13,7.,SNOW)
	for v in [[-8.47,12.,1.57,"paper"],[-8.26,14.45,3.14,"chat"],[-8.41,15.51,0.,"chat"],[8.47,10.65,-1.57,"music"],[8.46,22.,1.57,"hail"],[-8.56,-20.,0.,"sweep"],[8.4,-12.,0.,"smoke"],[-8.37,36.,0.,"bag"],[8.21,24.,3.14,"case"]]:
		person(Vector3(v[0],0,v[1]),v[2],v[3])
	s.detail=false

func lot(street,p,n,w,d,h,kind,id):
	s=street
	var was=s.detail
	s.detail=true
	var front=p+n*d*.5
	var rear=p-n*d*.5
	var t=U.cross(n)
	var a=front+t*w*.32+n*.5
	var lane=rear-t*w*.28-n*.53
	var ad=orders%60
	orders+=1
	box(a+U*1.65,1.66,1.94,.13,DARK)
	poster(a+U*1.65+n*.07,n,1.54,1.82,ad)
	var board=rear+U*2.15-n*.1
	box(board-U*.97,1.37,2.38,.16,"453633")
	poster(board-n*.089,-n,1.22,.55,60+(orders-1)%40)
	box(board-U*.79-n*.105,.9,.42,.07,"eabe83")
	if kind in ["depot","dock","yard","kiln","mill"]:
		for x in [-1,1]:
			box(lane+R*x*1.66+U*h*.5,.1,h,.11,DARK)
			for y in range(1,int(h),2):
				box(lane+U*y,3.54,.12,.89,"79503a")
				s.rod(lane+R*x*1.66+U*y,lane-R*x*1.66+U*(y+1.93),.071,DARK)
		person(lane-n*.96,atan2(n.x,n.z),"load")
		vents.append(rear+U*(h+.16))
	elif kind in ["flats","villa","chapel"]:
		for i in 3:
			var size=.78-i*.158
			s.block(lane+U*[.37,.91,1.36][i],Vector3.ONE*size,SNOW,false,"oval")
		box(lane+U*1.62,.49,.11,.49,DARK)
		box(lane+U*1.75,.34,.23,.34,DARK)
		box(lane+U*1.146,.53,.095,.53,RED)
		for k in [-1,1]:box(lane+U*1.4-n*.222+R*.092*k,.048,.053,.041,DARK)
		box(lane+U*1.33-n*.265,.056,.055,.18,"e57628")
		var rope=rear+U*4.68-n*1.6
		s.rod(rope-R*w*.42,rope+R*w*.42,.026,DARK)
		for i in 6:
			box(rope+R*(i-2.5)*1.12-U*.54,.98,1.1,.04,[WHITE,"7a5560","879baa"][(id+i)%3])
	else:
		box(lane+U*.54,1.65,1.08,.89,GREEN,true)
		box(lane+U*1.14,1.77,.12,.96,DARK)
		box(lane+U*1.23,1.74,.083,.9,SNOW)
		for i in 3:
			var b=lane+R*(1.3+i*.47)
			s.block(b+U*.27,Vector3(.51,.56,.52),DARK,false,"oval")
			box(b+U*.55,.16,.17,.14,DARK)
		if id%2:person(front-t*w*.29+n*1.1,atan2(n.x,n.z),"bag")
	if id%3==0:
		var roof=p+U*h
		box(roof+U*1.34,.067,2.75,.067,DARK)
		for i in 4:box(roof+U*(1.94+i*.22),2.-.25*i,.04,.04,DARK)
		var unit=rear+U*(h-.89)-n*.27+R*w*.19
		box(unit,1.01,.57,.53,"8d9794")
		for i in 5:box(unit-n*.273+U*(i-2)*.084,.78,.034,.024,DARK)
	s.detail=was

func terminal():
	var p=Vector3(-23.,0,111.49)
	stops.append(p)
	s.detail=false
	s.solid_box(p+U*1.42,Vector3(8.42,2.84,2.22))
	box(p+U*1.47,8.48,2.24,2.24,GREEN)
	box(p+U*1.24,8.51,.21,2.27,GOLD)
	box(p+U*2.69,8.5,.34,2.3,WHITE)
	box(p+U*2.89,8.44,.15,2.24,SNOW)
	for k in [-1,1]:
		var f=p+Z*k*1.14
		for i in 9:box(f+R*(i-4)*.918+U*1.96,.81,.9,.046,"28384a")
		for i in [-1,1]:
			var hub=f+R*i*2.7+U*.5
			s.rod(hub-Z*.17,hub+Z*.17,1.,DARK)
			s.rod(hub-Z*.19,hub+Z*.19,.52,"9aabaf")
		poster(f+U*.86+Z*.025*k,Z*k,3.72,.59,0)
		var nose=p+R*k*4.26
		box(nose+U*1.96,.046,.88,2.04,"29394a")
		for j in [-1,1]:box(nose+U*.96+Z*j*.77,.079,.26,.26,"ffc379")
		poster(nose+U*2.66+R*.02*k,R*k,1.83,.43,75)
	vents.append(p-R*4.52+U*.34)
	var stop=p+R*5.42
	box(stop+U*1.43,.096,2.86,.096,DARK,true)
	box(stop+U*2.54,1.44,.82,.16,RED)
	poster(stop+U*2.54-Z*.085,-Z,1.33,.75,75)
	for i in 4:person(stop+R*(.91+i*.78),1.57,["case","paper","bag","hail"][i])
	s.detail=true
	for i in 4:
		var a=Vector3(-9.45,0,110.+i*1.72)
		s.fir(a,2.36+.2*(i%3),i%3)
		s.gift(a+R*.73,.44,i)
	person(Vector3(-10.6,0,112.),1.57,"sell")
	s.detail=false
