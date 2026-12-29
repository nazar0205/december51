extends RefCounted
# North and south street fronts, ordered west to east. Each record specifies
# the use, frontage, depth, storeys, offset from the parcel centre and tenant.
# Omitted fronts are occupied by the existing town hall and three homes.
const X=[-129,-79,-27,27,79,129]
const Z=[-129,-79,-27,27,79,129]
const PLAN=[
 ["mill 28 13 3 -2 БУМАГА ЭШФОРДА","dock 24 11 1 4 СКЛАД № 7","kiln 32 14 2 0 ЛИТЕЙНЫЙ ЗАВОД","mill 25 12 4 -4 ЛЕСНАЯ ФАБРИКА","depot 31 12 2 -1 СОЮЗТРАНС","diner 18 10 1 5 НОЧНАЯ СОВА","flats 23 13 4 -4 ДВОР ПИВОВАРА","shop 31 11 2 1 РАДИО УИЛСОНА","chapel 17 14 2 -5 СВЯТОЙ ЛУКА","villa 24 12 2 3 ТЕРРАСА ВЯЗОВ","villa 18 11 2 4 КЕДРОВЫЙ ДОМ","inn 25 13 3 -2 СЕВЕРНЫЙ ПРИЮТ"],
 ["dock 21 14 2 3 ХЛАДОКОМБИНАТ","kiln 29 12 2 -1 УГОЛЬ И КОКС","depot 29 12 1 -3 ВОСТОЧНАЯ Ж. Д.","yard 33 11 2 1 МОТОРЫ ОЛСОНА","mill 27 14 3 2 ПОРТОВАЯ ПЕЧАТЬ","shop 32 13 2 1 СКОБЯНАЯ ЛАВКА","inn 23 12 5 4 ОТЕЛЬ ВИНДЗОР","cinema 32 14 3 -1 ОРФЕЙ","flats 26 11 4 3 ОЗЁРНЫЙ ДОМ","villa 20 14 2 -6 КЛЕНОВЫЙ ДОМ","shop 27 13 2 1 БАКАЛЕЯ У ДУБА","villa 19 12 3 5 СОСНОВЫЙ ХОЛМ"],
 ["yard 30 12 1 1 ШИНЫ АТЛАС","mill 27 11 2 -3 МЫЛО МАРЛОУ","flats 28 12 5 -3 СОЮЗНЫЙ ДВОР","diner 21 13 1 6 СИНЯЯ ТАРЕЛКА","shop 23 11 3 4 ХАРТВЕЛЛ","-","inn 24 12 4 -4 КАРЛТОН","store 23 13 3 5 БОЛЬШОЙ ПАССАЖ","store 30 14 4 2 ЭВЕРЕТТ И СЫНОВЬЯ","cinema 27 12 2 -5 ЗВЕЗДА","chapel 16 13 2 2 ПЕРВАЯ ЦЕРКОВЬ","shop 28 12 2 0 ЦВЕТЫ БЕЛЛА"],
 ["depot 25 13 2 -2 ПОЧТАМТ","shop 30 14 3 1 ДОЙЛ И К°","inn 28 13 4 3 КУПЕЧЕСКИЙ ДВОР","chapel 20 14 2 -6 ТРОИЦА","shop 21 12 2 -4 БАР ЛЕННИ","flats 24 13 4 -4 КИНГСТОН","-","villa 21 12 2 4 РОЗОВЫЙ САД","shop 35 14 2 0 АПТЕКА У ПАРКА","store 28 13 3 4 ЗИМНИЙ РЫНОК","diner 22 11 1 -3 КАФЕ РАССВЕТ","villa 17 14 2 2 ДУБОВАЯ ВИЛЛА"],
 ["chapel 19 14 2 3 СВЯТАЯ МАРИЯ","flats 26 12 3 -3 ДВОР У МОСТА","shop 31 13 3 -2 БУКИНИСТ","inn 27 12 5 5 ОТЕЛЬ МАРИОН","store 34 12 3 1 ПЯТЬ И ДЕСЯТЬ","shop 30 14 2 -2 ОБУВЬ ФИНЧА","diner 23 11 1 3 У МИЛЛИ","flats 26 12 5 4 ВЕСТФИЛД","villa 23 13 2 -5 КАШТАН","chapel 18 12 2 4 СВЯТОЙ КРЕСТ","villa 22 14 3 2 ПАПОРОТНИК","yard 28 11 1 -2 ГАРАЖ НА ХОЛМЕ"],
 ["inn 26 11 3 2 ОТЕЛЬ СОЮЗ","dock 30 13 2 -1 ЛЁД ГУДЗОНА","villa 19 13 2 4 ПЛАТАН","shop 29 12 2 -1 АПТЕКА ГРИНА","cinema 29 14 3 -2 КАПИТОЛИЙ","depot 26 12 1 4 ЮЖНЫЙ ВОКЗАЛ","shop 33 12 3 0 БАР У РЕКИ","yard 24 14 1 -4 АВТО ФЛЕТЧЕРА","flats 30 11 4 -3 БРУКЛИНСКИЙ ДВОР","villa 22 13 2 6 БОЯРЫШНИК","villa 20 12 2 -4 ЛУГОВОЙ ДОМ","inn 27 14 4 1 ОТЕЛЬ У ОЗЕРА"]
]
const METAL="243041"
const SNOW="dae5ee"
const STONE="af9d89"
const WOOD="614334"
const UP=Vector3.UP
const R=Vector3.RIGHT
const B=Vector3.BACK
var s
var id=0
var plots=[]
var pools=[]
var names=[]
var paths=[]
var doors=[]
var terraces=[]

func build(street):
	s=street
	decorate()
	cut_throughs()
	for row in 6:
		for col in 6:
			var x=X[col]
			var z=Z[row]
			var core=abs(x)==27 and abs(z)==27
			var center=Vector3(x,0,z)
			for k in 2:
				id=row*12+col*2+k
				var spec=PLAN[row][col*2+k].split(" ")
				if spec[0]=="-":continue
				var face=B*(k*2-1)
				var w=float(spec[1])
				var d=float(spec[2])
				if abs(z)==129 and k*2-1==-sign(z):d=minf(11.,d)
				var addr=center+R*float(spec[4])+face*(10.3+float(id*7%5)*.37)
				if core:
					addr.x=sign(x)*31.
					addr.z=z+face.z*10.4
				elif abs(x)==27:
					addr.x=sign(x)*(8.65+w*.5+.35*(id%3))
				elif abs(x)==129:addr.x=sign(x)*clampf(absf(addr.x),113.+w*.5,146.-w*.5)
				# Preserve a setback for porch posts and bay windows on narrow blocks.
				var street_z=[-106,-52,0,52,106]
				for cz in street_z:
					if absf(addr.z-cz)<d*.5+7.82:
						addr.z=cz+signf(addr.z-cz)*(d*.5+7.82)
				addr.z=clampf(addr.z,-146.+d*.5,146.-d*.5)
				var title=" ".join(spec.slice(5))
				names.append(title)
				building(addr,face,w,d,int(spec[3]),spec[0],title)
				skyline(addr+UP*(3.55+3.1*(int(spec[3])-1)),face,w,d,spec[0])
				rear(addr,face,w,d,3.55+3.1*(int(spec[3])-1),spec[0])
				frontage(addr,face,w,d,spec[0],title)
				s.streets.lot(s,addr,face,w,d,3.55+3.1*(int(spec[3])-1),spec[0],id)
			if not core:court(center,row,col)
	# More depth around the original high street without moving its doors.
	for side in [-1,1]:
		for j in 10:
			var z=j*9-40
			if abs(z)<8:continue

			var h=s.DESIGN.height(side,j)
			var roof=Vector3(side*14.6,h+.2,z)
			if (j+side)%3==0:tank(roof,1.21)
			else:
				s.block(roof+UP*.83,Vector3(2.2,1.66,3.54),s.BRICK[j%5])
				s.block(roof+UP*1.72,Vector3(2.42,.16,3.73),SNOW)
				for k in 2:s.rod(roof+B*(k-.5),roof+B*(k-.5)+UP*(2.2+k*.54),.31,METAL)
	s=null

func shell(p,w,h,d,mat):
	var size=Vector3(w,h,d)
	var c=p+UP*h*.5
	s.block(c,size,mat,true)
	s.occlude(c,size)
	plots.append([p.x,p.z,w,d,h])

func signboard(p,n,title,width,height,paint):
	var rot=Basis(UP,atan2(n.x,n.z))
	s.block(p,Vector3(width,height,.21),paint,false,"box",rot)
	s.block(p+UP*(height*.53),Vector3(width+.1,.085,.29),SNOW,false,"box",rot)
	var letters=s.label(p+n*.125,0,title,minf(.68*height,width/(.68*title.length())))
	letters.rotation.y=atan2(n.x,n.z)
	letters.outline_size=3
	letters.visibility_range_end=44.

func tank(p,r):
	for i in [-1,1]:
		for j in [-1,1]:
			var foot=p+Vector3(i*.66,0,j*.66)*r
			# Put the structural posts in the same timber batch as the tank.
			# The thin ironwork can cull early without leaving a floating barrel.
			s.rod(foot,foot+UP*2.83,.243,WOOD)
			s.rod(foot,foot+UP*2.54-R*i*1.32*r,.073,METAL)
	s.block(p+UP*3.93,Vector3(2*r,3.1,2*r),WOOD,false,"round")
	for h in [2.48,3.3,4.6,5.46]:s.block(p+UP*h,Vector3(2*r+.12,.09,2*r+.12),METAL,false,"round")
	s.block(p+UP*5.99,Vector3(2*r+.41,1.06,2*r+.41),SNOW,false,"cap")

func roof_pitch(p,w,d,slope):
	for side in [-1,1]:
		var rot=Basis(R,side*slope)
		var mid=p+B*side*d*.25+UP*d*.25*tan(slope)
		s.block(mid,Vector3(w+.62,.28,d*.5/cos(slope)+.61),WOOD,false,"box",rot)
		s.block(mid+UP*.17,Vector3(w+.68,.15,d*.5/cos(slope)+.65),SNOW,false,"box",rot)
	for i in 8:
		var step=d*.5*tan(slope)/8.
		s.block(p+UP*(i+.5)*step,Vector3(w,step+.012,d*(1.-(i+.42)/8)),WOOD)

func windows(p,n,width,h,floors,kind):
	var across=R if n.z else B
	var rot=Basis(UP,atan2(n.x,n.z))
	var factory=kind in ["mill","dock","yard","kiln","depot"]
	var cols=maxi(2,int(width/(4.8 if factory else (2.68 if kind=="inn" else 3.28))))
	var pitch=width/cols
	for i in cols:
		var bay=p+across*((i+.5)*pitch-width*.5)
		var ww=pitch*(.76 if factory else .48+.047*(id%4))
		for floor_id in range(1,floors):
			var a=bay+UP*(4.97+(floor_id-1)*3.1)
			var lit=posmod(i*13+floor_id*17+id*3+i*floor_id,7)
			s.block(a+n*.055,Vector3(ww,1.88,1),s.GLASS[mini(4,lit)],false,"pane",rot)
			s.detail=true
			s.block(a+n*.115-UP*.99,Vector3(ww+.28,.14,.31),STONE,false,"box",rot)
			s.block(a+n*.13-UP*.9,Vector3(ww+.31,.064,.32),SNOW,false,"box",rot)
			if floor_id==floors-1 and kind in ["inn","villa","store"]:
				s.block(a+n*.12+UP*1.03,Vector3(ww+.45,.15,.41),STONE,false,"box",rot)
				s.block(a+n*.13+UP*1.14,Vector3(ww+.51,.09,.43),SNOW,false,"box",rot)
			if kind=="flats" and (i+floor_id)%3==0:
				s.block(a+n*.58-UP*1.41,Vector3(ww+.49,.18,1.24),STONE,false,"box",rot)
				for y in [-1.12,-.54]:s.rod(a+n*1.13+UP*y-across*ww*.55,a+n*1.13+UP*y+across*ww*.55,.061,METAL)
				for j in 8:
					var v=a+n*1.13+across*ww*(j/7.-.5)*1.1
					s.rod(v-UP*1.35,v-UP*.48,.044,METAL)
			s.detail=false
		if i>0 and (factory or kind in ["inn","store","chapel"]):
			s.block(bay-across*pitch*.5+n*.12+UP*h*.5,Vector3(.32,h,.31),STONE if not factory else s.BRICK[1],false,"box",rot)

func building(p,n,w,d,floors,kind,title):
	s.storefront=title
	var h=3.55+3.1*(floors-1)
	var wall=s.BRICK[(id*3+floors)%5]
	var paint=["2a4e42","762e29","273e53","984a2b","463540","285055","784032"][id%7]
	var front=p+n*d*.5
	var roof=p+UP*h
	var factory=kind in ["mill","dock","yard","kiln","depot"]
	var home=kind in ["villa","chapel","flats"]
	if kind in ["shop","store","inn","cinema","diner","yard"]:
		var door=front+n*.46
		var mid=front+n*1.47
		var side=R*minf(8.,w*.38)*(1. if id%2 else -1.)
		doors.append({"door":door,"path":[mid-side,mid,door,mid,mid+side],"guest":null,"opens":6 if kind=="diner" else 9,"closes":23 if kind in ["inn","cinema","diner"] else 19})
	var width=minf(w*.74,13.4)
	shell(p,w,h,d,STONE if kind=="store" else wall)
	s.DESIGN.district(self,front,n,w,d,h,kind,id,paint)
	s.block(roof+UP*.11,Vector3(w+.43,.23,d+.45),SNOW)
	s.block(roof-UP*.18,Vector3(w+.46,.35,d+.46),METAL if factory else STONE)
	s.block(p+UP*.31,Vector3(w+.19,.62,d+.19),"6b5150")
	for side in [-1,1]:
		var edge=p+B*d*.5*side
		windows(edge,B*side,w,h,floors,kind)
		windows(p+R*w*.5*side,R*side,d,h,floors,kind)
		# Side streets receive doors, glazing and return cornices as well.
		var end=p+R*side*w*.5
		s.block(end+UP*3.21,Vector3(.44,.19,d+.36),STONE)
		for j in 4:
			var at=end+B*((j-1.5)*d*.237)
			if j==id%4:
				s.block(at+UP*1.24,Vector3(.24,2.48,1.43),WOOD)
			else:s.reveal(at+UP*1.74,R*side,d*.162,1.65,(id+j)%5)
		if side==-sign(p.x) and not home:signboard(end+UP*3.04+R*side*.31,R*side,title,d*.83,.79,paint)
		if side!=n.z:
			for j in 5:
				var at=edge+R*w*(j-2)*.184
				s.block(at+UP*1.34,Vector3(1.63 if j==2 else 1.24,2.68 if j==2 else 1.64,.21),WOOD if j==2 else METAL)
			s.rod(edge+R*(w*.42)+B*side*.18,edge+R*(w*.42)+B*side*.18+UP*h,.136,METAL)
	var bays=5 if w<26. else 7
	var pitch=w/bays
	for i in bays:
		var at=front+R*pitch*(i-bays/2)
		if i==bays/2:
			s.block(at+UP*1.32,Vector3(1.98,2.64,.32),WOOD)
			for k in [-1,1]:
				s.block(at+R*k*.447+UP*1.71+n*.17,Vector3(.72,1.38,.05),s.GLASS[(id+i)%3])
				s.block(at+R*k*.118+UP*1.03+n*.23,Vector3(.047,.35,.061),"ad8754")
		elif factory and (i+id)%2==0:
			s.block(at+UP*1.48,Vector3(pitch*.79,2.96,.21),METAL)
			for j in 10:s.block(at+UP*(j*.27+.19)+n*.116,Vector3(pitch*.755,.038,.045),"858896")
		elif home or factory:
			s.reveal(at+UP*1.74,n,pitch*.56,1.73,(i+id)%5)
		else:
			var rot=Basis(UP,atan2(n.x,n.z))
			s.block(at+UP*1.56+n*.09,Vector3(pitch*.83,2.27,1),"shelves",false,"pane",rot)
			s.block(at+UP*1.56+n*.15,Vector3(pitch*.83,2.27,1),"window_pane",false,"pane",rot)
			s.block(at+UP*1.56+n*.17,Vector3(.075,2.3,.062),METAL)
			s.block(at+UP*.36+n*.15,Vector3(pitch*.86,.16,.32),STONE)
		s.block(at+R*(pitch*.5-.13)+UP*1.63+n*.12,Vector3(.27,3.26,.39),STONE if not factory else wall)
	if not home:
		signboard(front+UP*3.22+n*.44,n,title,width,.88,paint)
		pools.append([front.x,front.z,1,w*.54,4.75])
	else:
		s.block(front+UP*2.91+n*.73,Vector3(3.66,.25,1.72),WOOD)
		s.block(front+UP*3.09+n*.73,Vector3(3.78,.14,1.78),SNOW)
		for k in [-1,1]:s.block(front+UP*1.4+n*1.29+R*k*1.52,Vector3(.18,2.8,.18),STONE,true)
	match kind:
		"villa","chapel":
			roof_pitch(roof,w,d,.38 if kind=="villa" else .57)
			var a=p+R*w*(.26 if id%2 else -.26)+n*(d*.5-.79)
			if kind=="chapel":
				shell(a,3.94,12.4,3.87,wall)
				for k in [-1,1]:s.block(a+UP*10.67+R*.56*k+n*1.98,Vector3(.77,2.26,.19),METAL)
				s.block(a+UP*15.35,Vector3(5.23,6.,5.23),"35574f",false,"cap")
				s.rod(a+UP*18.,a+UP*19.68,.145,METAL)
				s.rod(a+UP*19.-R*.54,a+UP*19.+R*.54,.144,METAL)
			else:
				s.block(a+UP*(h+1.12),Vector3(1.05,4.18,1.18),s.BRICK[0])
				for k in [-1,1]:
					var bay=front+R*k*w*.31+n*.45
					shell(bay,2.66,3.16,1.24,wall)
					s.reveal(bay+n*.62+UP*1.73,n,2.21,1.83,id%5)
					s.block(bay+UP*3.27,Vector3(2.88,.21,1.49),SNOW)
		"mill","kiln":
			for j in 4:
				var a=roof+R*w*(j-1.5)*.25
				s.block(a+UP*.88,Vector3(w*.254,.27,d-.28),SNOW,false,"box",Basis(B,.185))
				s.block(a+UP*.88+R*w*.116,Vector3(.17,1.47,d-.39),METAL)
			for k in (2 if kind=="kiln" else 1):
				var base=roof+R*(w*.3-4.*k)
				var rise=10.+id%7+k*3.
				s.rod(base,base+UP*rise,1.55,wall)
				for y in [rise-2.7,rise-.42]:s.rod(base+UP*y,base+UP*(y+.36),1.69,STONE)
		"dock","depot","yard":
			s.block(front+n*1.05+UP*3.96,Vector3(w*.93,.25,2.58),METAL)
			s.block(front+n*1.05+UP*4.15,Vector3(w*.94,.14,2.64),SNOW)
			for k in [-1,1]:
				var foot=front+n*1.88+R*w*.39*k
				s.block(foot+UP*1.95,Vector3(.19,3.9,.19),METAL,true)
				s.rod(foot+UP*2.31,foot-n*1.63+UP*3.92,.125,METAL)
			if kind=="dock":
				for i in 3:
					var base=roof+R*(i-1)*4.3
					s.rod(base,base+UP*7.,4.11,STONE)
					s.block(base+UP*7.61,Vector3(4.36,1.33,4.36),SNOW,false,"cap")
			elif kind=="depot":roof_pitch(roof,w,d,.27)
			else:signboard(roof+UP*1.18+n*d*.39,n,"СЕРВИС",8.,1.72,"aa3527")
		"cinema","inn","store":
			var rise=4.+id%3
			s.block(roof+UP*rise*.5,Vector3(w*.55,rise,d*.73),wall)
			s.block(roof+UP*rise,Vector3(w*.56,.31,d*.75),SNOW)
			if kind=="inn":tank(roof+UP*rise,1.54)
			if kind=="cinema":
				var blade=front-R*w*.31+n*.61
				s.block(blade+UP*7.36,Vector3(2.27,7.8,1.45),paint)
				for j in mini(9,title.length()):
					var letter=s.label(blade+UP*(10.5-j*.76)+n*.76,0,title[j],.64)
					letter.rotation.y=atan2(n.x,n.z)
				for k in [-1,1]:s.rod(blade+UP*3.63+R*k+n*.74,blade+UP*11.14+R*k+n*.74,.084,"ff654c")
			var canopy=front+n*1.15+UP*3.91
			s.block(canopy,Vector3(width+1,.57,2.85),paint)
			s.block(canopy+UP*.36,Vector3(width+1.14,.16,2.93),SNOW)
			for j in 29:s.block(canopy+R*(j-14)*width/28.+n*1.46,Vector3.ONE*.115,"fff0ac",false,"oval")
		"shop","diner":
			for j in 20:
				var a=front+UP*2.79+n*.71+R*(j-9.5)*w*.05
				s.block(a,Vector3(w*.05,.14,1.35),paint if j%2 else "dac9a3",false,"box",Basis(R,.28*n.z))
			if kind=="diner":
				for k in [-1,1]:s.block(p+R*w*.5*k+UP*1.8,Vector3(1.76,3.6,d*.78),"c0c7ca",true,"round")
				for y in [3.58,3.83]:s.block(front+UP*y+n*.17,Vector3(w,.11,.31),"ff654c")
				signboard(roof+UP*1.54+n*d*.32,n,"ОБЕДЫ",5.5,1.78,paint)
		"flats":
			tank(roof+R*w*.22,1.45)
			var a=front-R*w*.34+n*.91
			for i in range(1,floors):
				var deck=a+UP*(3.46+(i-1)*3.1)
				s.block(deck,Vector3(4.46,.13,1.62),METAL)
				var run=R*1.81*(-1 if i%2 else 1)
				for j in 12:
					s.block(deck+run*(j/6.-1.)-UP*(3.1*j/12.),Vector3(.34,.074,.84),METAL)
				for side in [-1,1]:s.rod(deck+run+B*side*.41,deck-run+B*side*.41-UP*3.1,.105,METAL)
	if not factory and id%3!=1:
		for j in 25:
			var t=(j-12)/12.
			s.block(front+n*.58+R*t*w*.46+UP*(3.96+.72*t*t),Vector3.ONE*.126,s.BULBS[(j+id)%3],false,"oval")

func court(p,row,col):
	var skew=(row*3+col*7)%5-2.
	var a=p-R*22.5-B*skew*.26
	var b=p+R*22.5+B*skew*.26
	if abs(p.x)==27:
		a.x=sign(p.x)*4.
		b.x=sign(p.x)*49.
	elif abs(p.x)==129:
		a.x=sign(p.x)*109.
		b.x=sign(p.x)*147.
	var axis=(b-a).normalized()
	var rot=Basis(axis,UP,axis.cross(UP))
	var width=3.35+.48*((row+col)%3)
	s.block((a+b)*.5+UP*.013,Vector3(a.distance_to(b),.028,width),"66788c",false,"box",rot)
	paths.append([a,b,width])
	var corner=Vector3(p.x,0,p.z)
	var inside=sign(p.x)
	var edge=corner+R*inside*(17.9 if abs(p.x)!=27 else 18.4)+B*3.4
	if abs(p.x)==129:edge.x=inside*147.1
	s.lamp(edge)
	pools.append([edge.x,edge.z,0,6.,6.])
	var tree=edge+R*inside*.39+B*2.91
	s.fir(tree,4.4+(row+col)%4,(row*3+col)%3)
	s.prop(edge+B*1.58,(col+row)%3)
	# Keep additional breakable items off the pedestrian route.
	if (row+col)%2==0:s.prop(edge+R*inside*.65-B*1.6,5)
	if abs(p.x)==79 and abs(p.z)==79:
		# A raised pedestrian court with a continuous incline on both ends.
		var mid=p+UP*.35
		s.block(mid,Vector3(9.,.7,4.65),STONE,true)
		s.block(mid+UP*.36,Vector3(9.,.04,4.65),SNOW)
		for k in [-1,1]:
			var slope=Basis(B,k*-.108)
			var c=p+R*k*7.74+UP*.26
			var size=Vector3(6.56,.19,4.65)
			s.block(c,size,SNOW,false,"box",slope)
			var collider=s.solid_box(c,size,1)
			collider.basis=slope
		terraces.append(p)

# Freight doors, back porches and drying lines face the inner lane.
func rear(p,n,w,d,h,kind):
	var back=p-n*d*.5
	var side=1. if id%2 else -1.
	var anchor=back+R*w*.29*side
	var loading=kind in ["mill","dock","yard","depot","kiln"]
	var trim="31534f" if not loading else METAL
	s.block(back+UP*2.88-n*.7,Vector3(4.5,.15,1.64),trim)
	s.block(back+UP*3.01-n*.7,Vector3(4.57,.14,1.67),SNOW)
	for k in [-1,1]:
		var a=back+R*k*1.93+UP*2.09
		s.rod(a,a-n*1.35+UP*.75,.083,METAL)
	var base=anchor-n*.42
	if loading:
		for j in 3:
			var a=base+R*j*1.06
			var size=Vector3(.94,.89+.43*(j%2),.74)
			s.block(a+UP*size.y*.5,size,WOOD,true)
			for k in [-1,1]:s.rod(a-n*.39+R*k*.43,a-n*.39-R*k*.43+UP*size.y,.066,STONE)
		var a=back+UP*(h-.55)-n*.27
		s.rod(a-R*w*.47,a+R*w*.47,.25,METAL)
		s.rod(a+R*w*.47,a+R*w*.47-UP*(h-.55),.25,METAL)
	else:
		for i in 2:
			var a=base+R*i*.65
			s.block(a+UP*.4,Vector3(.54,.8,.54),"858896",true,"round")
			s.block(a+UP*.84,Vector3(.61,.11,.61),METAL,false,"round")
			s.block(a+UP*.91,Vector3(.49,.08,.51),SNOW,false,"oval")
		if h>5.:
			var a=back+UP*3.6-n*.82
			s.rod(a-R*3.,a+R*3.,.024,METAL)
			for i in 5:s.block(a+R*(i-2)*.82-UP*.47,Vector3(.68,.92,.043),["957566","e0d4b8","535768"][(i+id)%3])
	for k in [-1,1]:
		var a=back+R*k*w*.44-n*.22+UP*2.89
		s.block(a,Vector3(.49,.18,.49),METAL,false,"cap")
		s.block(a-UP*.13,Vector3.ONE*.2,"ffc379",false,"oval")

func frontage(p,n,w,d,kind,title):
	var face=p+n*d*.5
	var anchor=face+R*w*(.41 if id%2 else -.41)
	var industrial=kind in ["mill","kiln","yard","dock","depot"]
	var housing=kind in ["villa","chapel","flats"]
	var depth=999.
	for z_axis in [-106.,-52.,0.,52.,106.,-149.,149.]:
		if (z_axis-face.z)*n.z>0.:depth=minf(depth,absf(z_axis-face.z))
	if depth<7.6:return
	var walk=anchor+n*minf(depth-5.73,3.8)
	if absf(walk.z)>146.5:return
	s.lamp(walk)
	pools.append([walk.x,walk.z,0,5.9,5.9])
	if industrial:
		var pole=walk-R*2.2
		s.block(pole+UP*3.52,Vector3(.21,7.04,.21),WOOD,true,"round")
		s.block(pole+UP*6.79,Vector3(2.42,.16,.17),WOOD)
		for j in 3:
			var a=pole+R*(j-1)*.86+UP*6.97
			s.block(a,Vector3(.15,.31,.15),"597d78",false,"round")
			s.rod(a,a-n*4.+R*1.2-UP*.93,.033,METAL)
		if depth>9.6:van(face+n*(depth-5.92)-R*2.,n)
	elif housing:
		var foot=face+n*minf(4.,depth-5.83)
		for k in [-1,1]:
			var tree=foot+R*k*w*.31
			s.fir(tree,3.65+posmod(id+k,4)*.77,2 if k==1 else id%2)
			var rail=foot+R*k*2.
			s.rail(rail,rail+R*k*(w*.21-2.))
		wreath(face+UP*3.61+n*.58,.64)
	else:
		var sign_base=face+UP*4.74+R*w*.365
		var shade=["842e26","235749","173b55","9b4726"][id%4]
		for y in [-.73,.73]:s.rod(sign_base+UP*y,sign_base+UP*y+n*2.16,.101,METAL)
		var board=sign_base+n*1.25
		s.block(board,Vector3(.22,1.34,1.77),shade)
		for side in [-1,1]:
			var label=s.label(board+R*side*.125,-side,title.split(" ")[0],.25)
			label.pixel_size=minf(.25,2.1/label.text.length())/68.
			label.modulate=Color("ffca73")
		s.prop(walk+R*(1.15 if id%2==0 else -1.15),id%3)
		wreath(walk+UP*2.87-n*.14,.38)
	if depth>9.3 and not industrial:
		for k in [-1,1]:
			var curb=face+n*(depth-5.6)+R*k*w*.27
			s.block(curb+UP*.069,Vector3(w*.42,.14,.27),"858896",false)
			for j in 3:
				s.block(curb+R*(j-1)*w*.116+UP*.126,Vector3(w*.18,.24+(id+j)%3*.075,.58),SNOW,false,"oval")

func wreath(c,r):
	for i in 18:
		var a=c+Vector3(sin(i*TAU/18.),cos(i*TAU/18.),0)*r
		s.block(a,Vector3.ONE*r*.48,"254531",false,"oval")
		s.block(a+B*r*.23,Vector3.ONE*r*.156,"ff654c" if i%2 else "ffc379",false,"oval")
	for k in [-1,1]:
		s.block(c+R*k*r*.22-UP*r,Vector3(.51,.32,.54)*r,"942524",false,"oval")

# A compact panel truck with split windshield and timber-sided cargo box.
func van(p,_n):
	var paint=["284e4b","914336","605742"][id%3]
	s.solid_box(p+UP*1.09,Vector3(4.7,2.17,1.91))
	s.contact_patch(p+UP*.024,5.44,2.48)
	s.block(p+UP*.56,Vector3(4.69,.27,1.68),METAL)
	s.block(p-R*.99+UP*1.49,Vector3(2.67,1.76,1.91),paint)
	s.block(p-R*.99+UP*2.38,Vector3(2.79,.16,2.01),SNOW)
	s.block(p+R*1.31+UP*.93,Vector3(2.06,.69,1.66),paint)
	s.block(p+R*.95+UP*1.57,Vector3(1.25,.84,1.69),"263345")
	s.block(p+R*.91+UP*2.04,Vector3(1.44,.14,1.81),SNOW)
	s.block(p+R*2.35+UP*.61,Vector3(.145,.168,1.91),"c0c7ca")
	for k in [-1,1]:
		s.block(p+R*2.35+B*.62*k+UP*1.03,Vector3(.18,.26,.26),"e3cda4",false,"oval")
		for x in [.36,1.51]:s.block(p+R*x+B*.82*k+UP*1.59,Vector3(.098,.88,.088),paint)
		for x in [-1.52,1.62]:
			var hub=p+R*x+B*k*.87+UP*.42
			s.rod(hub-B*k*.24,hub+B*k*.186,.84,"171b21")
			s.rod(hub+B*k*.181,hub+B*k*.204,.46,"c0c7ca")
		for j in 3:s.block(p-R*.99+UP*(.86+.46*j)+B*k*.964,Vector3(2.59,.094,.048),WOOD)

# Surveyed connections, independent of the through streets. Their widths
# also feed the tyre model. Stop short of the adjoining carriageway centre.
func cut_throughs():
	for route in [
		[4.2,Vector2(-91,-27),Vector2(-91,-14),Vector2(-98,-3)],
		[4.6,Vector2(-39,-129),Vector2(-35,-118),Vector2(-38,-106)],
		[4.1,Vector2(41,79),Vector2(41,67),Vector2(37,54)],
		[3.5,Vector2(-64,27),Vector2(-64,40),Vector2(-59,51)],
		[3.8,Vector2(116,-79),Vector2(115,-64),Vector2(111,-52)],
		[3.4,Vector2(95,-129),Vector2(92,-145)],
		[3.7,Vector2(60,129),Vector2(64,145)],
		[4.4,Vector2(116,27),Vector2(112,39),Vector2(116,52)],
		[4.1,Vector2(59,-27),Vector2(56,-17),Vector2(58,-5)]
	]:
		for i in range(1,route.size()-1):
			var a=Vector3(route[i].x,0,route[i].y)
			var b=Vector3(route[i+1].x,0,route[i+1].y)
			var axis=(b-a).normalized()
			var rot=Basis(axis,UP,axis.cross(UP))
			s.block((a+b)*.5+UP*(.016+.002*i),Vector3(a.distance_to(b)+1.08,.029,route[0]),"66788c",false,"box",rot)
			paths.append([a,b,route[0]])

# Different rooflines are built above the collision envelope. Upper
# storeys are not accessible, so these pieces need no pedestrian bodies.
func skyline(roof,n,w,d,kind):
	if kind in ["villa","chapel","depot"]:
		for k in [-1,1]:
			var a=roof+R*k*w*.28+n*d*.24+UP*(1.36 if kind=="chapel" else .93)
			s.block(a,Vector3(2.17,1.76,2.1),WOOD)
			s.block(a+UP*.92,Vector3(2.4,.15,2.34),SNOW)
			s.block(a+n*1.07,Vector3(1.34,.98,1.),s.GLASS[(id+k+5)%5],false,"pane",Basis(UP,atan2(n.x,n.z)))
	elif kind in ["shop","flats","inn","store"]:
		var x=w*(.29 if id%2 else -.29)
		var base=roof+R*x-n*d*.29
		var h=2.3+.38*(id%4)
		s.block(base+UP*h*.5,Vector3(3.2,h,3.55),s.BRICK[(id+3)%5])
		s.block(base+UP*h,Vector3(3.47,.19,3.83),SNOW)
		var aerial=base+UP*h
		s.rod(aerial,aerial+UP*3.71,.078,METAL)
		for j in 4:
			var bar=aerial+UP*(2.89+.21*j)
			s.rod(bar-R*(1.-.12*j),bar+R*(1.-.12*j),.045,METAL)
		for i in 3:
			var vent=roof-R*x+B*(i-1)*1.62
			s.rod(vent,vent+UP*.89,.48,"858896")
			s.block(vent+UP*.94,Vector3(.74,.28,.74),METAL,false,"cap")
	if id in [6,18,31,42,50,59,68]:
		var a=roof+R*(w*.39)+n*d*.34
		var height=4.8+.46*(id%6)
		s.block(a+UP*height*.5,Vector3(4.32,height,3.93),STONE)
		for k in [-1,0,1]:
			s.block(a+UP*height*.51+R*k*1.18+n*2.,Vector3(.73,height*.68,.18),METAL)
		for j in 3:s.block(a+UP*(height+.44*j),Vector3(4.6-.77*j,.55,4.27-.77*j),SNOW if j==2 else METAL)

const AVENUES=["Литейная","Вокзальная","Центральная","Кленовый проспект","Сосновая",
	"Портовая","Театральная","Ратушная","Торговая","Озёрная"]
const INKS=["9c422f","315372","883747","956238","225249","2a585f","652e49","354862","993e33","426674"]

# Elevated decorations leave the road and both pavement lanes unobstructed.
func decorate():
	for i in 10:
		var along=B if i<5 else R
		var across=R if i<5 else B
		var center=across*preload("res://chassis.gd").SPINES[i%5]
		var ink=INKS[i]
		var rot=Basis(UP,0. if i<5 else PI*.5)
		for j in 6:
			var p=center+along*(X[j]+(i*5+j*3)%9-4)+UP*(5.6+.15*(j%3))
			var hook=p+UP*.83
			for side in [-1,1]:
				var foot=p+across*side*5.77
				if i!=2 and i!=7:
					s.rod(foot.slide(UP),foot+UP*1.1,.087,METAL)
					s.block(foot+UP*1.12,Vector3.ONE*.15,s.BULBS[i%3],false,"oval")
				s.rod(foot+UP*1.04,hook,.035,METAL)
			var board=p+UP*.56
			s.block(board,Vector3(3.24,.49,.09),ink,false,"box",rot)
			for side in [-1,1]:
				var tag=s.label(board+along*.06*side,0,AVENUES[i].to_upper(),.267)
				tag.rotation.y=atan2(along.x*side,along.z*side)
				tag.visibility_range_end=32.
			for side in [-1,1]:
				var at=p+across*side*2.85
				s.rod(at+UP*.94,at+UP*.21,.034,METAL)
				match i:
					0: # factory chevrons
						for k in 3:
							s.block(at+across*(k-1)*.32,Vector3(.17,.61,.09),ink if k!=1 else STONE,false,"box",rot*Basis(B,.43))
					1: # station clock
						s.block(at,Vector3(.96,.96,.15),STONE,false,"oval",rot)
						for d in [-1,1]:
							var c=at+along*d*.09
							s.rod(c,c+UP*.36,.055,METAL)
							s.rod(c,c+across*.23-UP*.12,.063,METAL)
					2:wreath(at,.54)
					3: # copper leaves
						for k in [-1,0,1]:
							s.block(at+across*k*.24,Vector3(.31,.67,.1),ink,false,"oval",rot*Basis(B,-k*.68))
					4:
						for k in 3:s.block(at+UP*(k*.22-.24),Vector3(.85-k*.19,.48,.85-k*.19),ink,false,"cap")
					5: # anchor
						s.rod(at+UP*.34,at-UP*.4,.086,ink)
						for d in [-1,1]:s.rod(at-UP*.4,at+across*.4*d,.083,ink)
					6:
						for k in 4:s.rod(at,at+rot*Basis(B,PI*.5*k)*UP*.49,.083,s.BULBS[0])
						s.block(at,Vector3(.44,.44,.12),ink,false,"box",rot*Basis(B,.78))
					7:
						s.block(at,Vector3(.56,.94,.13),ink,false,"box",rot)
						s.block(at,Vector3(.38,.38,.16),STONE,false,"box",rot*Basis(B,.78))
					8:
						for k in 5:s.block(at+across*(k-2)*.21,Vector3(.2,.48,.16),ink if k%2 else SNOW,false,"box",rot)
					9:
						for k in 3:
							var c=at+UP*(k-1)*.2
							s.rod(c-across*.47,c+UP*.1,.058,ink)
							s.rod(c+UP*.1,c+across*.47,.058,ink)
