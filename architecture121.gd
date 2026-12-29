extends RefCounted

# Heights in metres. The two gaps in each row are the cross street.
const WEST=[13,10,16,13,0,0,16,10,19,7]
const EAST=[16,13,7,10,0,0,13,16,10,13]
const U=Vector3.UP
const Z=Vector3.BACK
const R=Vector3.RIGHT
const BRASS="c69654"
const SLATE="34404b"
const COPPER="345456"
const CREAM="d6c6a9"

static func height(side,j):
	return (WEST if side<0 else EAST)[j]

static func bays(side,j):
	return ([3,2,4,3,0,0,3,3,4,2] if side<0 else [3,4,2,3,0,0,4,3,2,3])[j]

# Projecting angled surrounds, transoms and masonry voussoirs.
static func sash(s,c,n,index,i,count,y,h,trim,paint):
	var w=1.94 if count==2 else (1.54 if count==3 else 1.24)
	var top=y+3>=h
	var old=s.detail
	s.detail=true
	if index in [0,5,9] and top:
		var r=w*.52
		var spring=c+n*.196+U*.72
		for k in 9:
			var angle=(k-4)*PI/9.
			var at=spring+(Z*sin(angle)+U*cos(angle))*r
			s.block(at,Vector3(.32 if k==4 else .21,.235 if k==4 else .166,r*.36),CREAM if k==4 else trim,false,"box",Basis(R,angle))
		for k in [-1,1]:
			s.block(spring+Z*k*r-U*.84,Vector3(.17,1.71,.14),trim)
	elif index in [1,6,7] and i==0:
		# Three-sided oriel on the bay clear of the fire escape.
		s.detail=false
		var a=c+n*.59
		s.block(a,Vector3(.14,2.4,w*.91),paint)
		s.block(a+n*.09,Vector3(.07,1.93,w*.78),s.GLASS[(i+y)%5])
		for side in [-1,1]:
			var edge=c+Z*side*(w*.45+.11)+n*.32
			var turn=Basis(U,-n.x*side*.36)
			s.block(edge,Vector3(.69,2.34,.12),paint,false,"box",turn)
			s.block(edge+Z*side*.059,Vector3(.45,1.81,.062),s.GLASS[3],false,"box",turn)
			s.block(a+U*side*1.14-n*.24,Vector3(.87,.16,w+.39),trim)
		s.block(a+n*.15,Vector3(.07,2.04,.062),CREAM)
		s.block(a+n*.15+U*.31,Vector3(.07,.067,w*.85),CREAM)
		s.block(a+U*1.265-n*.23,Vector3(.91,.093,w+.44),s.SNOW)
	elif count==2:
		for k in [-1,1]:s.block(c+n*.21+Z*k*.45,Vector3(.064,1.94,.054),paint)
		s.block(c+n*.209+U*.55,Vector3(.07,.066,1.91),paint)
	elif index==3:
		s.block(c+n*.26-U*1.31,Vector3(.16,.35,w+.13),SLATE)
		for k in [-1,0,1]:s.block(c+n*.35-U*1.31+Z*k*.31,Vector3(.053,.32,.052),BRASS)
	s.detail=old

static func blade(s,base,n,text,ink,position):
	var center=base+n*1.48+Z*position+U*5.96
	for y in [-.53,.53]:
		s.rod(center-n*1.52+U*y,center+U*y,.081,s.IRON)
	s.block(center,Vector3(2.36,1.28,.19),SLATE)
	s.block(center+U*.68,Vector3(2.42,.09,.26),s.SNOW)
	for k in [-1,1]:
		var f=center+Z*k*.11
		var t=s.label(f+Z*k*.029,0,text,.39)
		t.rotation.y=PI if k<0 else 0
		t.modulate=Color(ink)
		t.outline_modulate=Color("162835")
		t.line_spacing=-7
		for side in [-1,1]:
			s.block(f+U*side*.57,Vector3(2.22,.04,.034),"fff0ac")
			s.block(f+R*side*1.1,Vector3(.041,1.16,.035),"ffc379")
	var ring=center-U*1.46
	for k in [-1,1]:s.rod(ring+U*.51+R*.28*k,center-U*.62+R*.28*k,.039,s.IRON)
	for i in 16:
		var a=TAU*i/16.
		s.block(ring+(U*cos(a)+R*sin(a))*.567,Vector3(.23,.059,.089),"ff654c",false,"box",Basis(Z,-a))
	for k in [-1,1]:
		var monogram=s.label(ring+Z*k*.05,0,"★",.64)
		monogram.rotation.y=PI if k<0 else 0
		monogram.modulate=Color(ink)

static func frontage(s,base,n,h,index,j,paint,trim):
	var roof=base+U*h
	var side=-n.x
	var datum=base+U*4.12
	# Different cornice depths make a readable roof profile at street level.
	var lip=.38+.09*((j+index)%4)
	s.block(roof+n*lip*.36-U*.28,Vector3(lip+.39,.34,8.94),trim)
	s.block(roof+n*lip*.45-U*.06,Vector3(lip+.56,.115,8.98),s.SNOW)
	if index in [0,3]:
		var tower=roof-n*1.25
		for step in 3:
			var at=tower+U*(.7+step*1.1)+Z*(1.55 if index==3 else 0.)
			s.block(at,Vector3(3.25-step*.51,1.45,4.76-step*1.06),SLATE if index==3 else trim)
			s.block(at+U*.755,Vector3(3.39-step*.51,.11,4.91-step*1.06),s.SNOW)
			for k in [-1,0,1]:
				s.block(at+n*(1.64-step*.255)+Z*k*.67,Vector3(.08,.84,.17),"ffc379")
		for k in [-1,1]:
			var pilaster=datum+Z*2.7*k+U*(h-4.)*.5
			s.block(pilaster+n*.21,Vector3(.33,h-4.,.35),trim)
			s.block(pilaster+n*.4,Vector3(.055,h-4.3,.081),BRASS)
	elif index in [1,6,7]:
		var hat=roof-n*3.1
		s.block(hat+U*.98,Vector3(4.82,1.94,5.29),s.BRICK[2])
		s.block(hat+U*2.,Vector3(5.1,.19,5.6),s.SNOW)
		for k in [-1,0,1]:
			s.block(hat+n*2.43+U+Z*k*1.55,Vector3(.11,1.19,.95),s.GLASS[(j+k+1)%5])
		# A private balcony with cast-iron balusters and a snow rail.
		var deck=base+n*.68-Z*2.42+U*(h-2.67)
		s.block(deck,Vector3(1.38,.19,2.79),trim)
		s.block(deck+U*.124,Vector3(1.41,.069,2.82),s.SNOW)
		for k in [-1,1]:
			s.rod(deck+Z*k*1.35-n*.64+U,deck+Z*k*1.35+n*.64+U,.072,s.IRON)
			s.rod(deck+Z*k*.95-n*.64-U*.82,deck+Z*k*.95+n*.47,.11,s.IRON)
		for k in 12:
			var at=deck+n*.64+Z*(k-5.5)*.244
			s.block(at+U*.53,Vector3(.051,1.,.049),s.IRON)
		s.block(deck+U+n*.64,Vector3(.105,.092,2.85),s.IRON)
	elif index==9:
		var g=roof+U*.88
		for k in [-1,1]:
			s.block(g+Z*k*1.94,Vector3(.41,.19,4.41),CREAM,false,"box",Basis(R,k*.4))
		s.block(g+n*.21,Vector3(.29,1.42,1.42),COPPER,false,"round",Basis(Z,PI*.5))
		s.rod(g+n*.41,g+n*.41+U*.54,.082,"fff0ac")
		s.rod(g+n*.41,g+n*.41-Z*.39,.082,"fff0ac")
	else:
		for k in [-1,1]:
			var chimney=roof-n*4.97+Z*k*2.61
			s.block(chimney+U*1.22,Vector3(.82,2.44,.69),s.BRICK[j%5])
			s.block(chimney+U*2.46,Vector3(1.04,.14,.95),trim)
	if index==4:blade(s,base,n,"КАФЕ\nЛУНА","79fff1",2.99)
	if index==9:blade(s,base,n,"СЕВЕР\nОБЕДЫ","ffd995",-side*3.2)
	if index==8:blade(s,base,n,"СВЕЖИЙ\nХЛЕБ","ffb897",2.94)

static func display(s,p,n,index,k,paint):
	# A recessed transom stays above the destructible glass.
	var frame=p+n*.135+U*2.65
	s.block(frame+U*.27,Vector3(.19,.084,3.04),BRASS)
	var spans=3+index%4
	for i in range(1,spans):
		var brace=frame+Z*(i*2.88/spans-1.44)
		s.block(brace,Vector3(.079,.48,.045),BRASS if k>0 else paint,false,"box",Basis(R,.44 if index%2 else 0.))
	if index in [4,8,9]:
		s.block(p+n*.125+U*.41,Vector3(.25,.135,3.03),COPPER)
	elif index==2:
		for level in [1.01,1.48,1.95]:
			s.block(p+U*level-n*.31,Vector3(.085,.074,2.92),s.IRON)

static func district(q,front,n,w,d,h,kind,id,paint):
	var s=q.s
	var roof=front+U*h
	var old=s.detail
	if kind in ["mill","dock","yard","kiln","depot"]:
		# North-light sawtooth roofs with continuous clerestories.
		var span=(d-.6)/3.
		for i in 3:
			var ridge=roof-n*(.3+i*span)
			s.block(ridge+U*.77,Vector3(w*.67,1.19,.18),SLATE)
			s.block(ridge+n*.12+U*.81,Vector3(w*.63,.81,.083),s.GLASS[3])
			s.block(ridge-n*span*.5+U*.87,Vector3(w*.69,.21,sqrt(span*span+1.32)),s.SNOW,false,"box",Basis(R,-n.z*atan(1.15/span)))
			for k in [-1,0,1]:s.block(ridge+n*.19+R*w*k*.18+U*.81,Vector3(.11,1.13,.13),s.IRON)
	elif kind in ["inn","flats","store","cinema"]:
		for side in [-1,1]:
			var a=roof+R*side*w*.36-n*1.4
			var rise=.93+.36*((id+side+3)%3)
			s.block(a+U*rise*.5,Vector3(w*.19,rise,2.98),s.BRICK[(id+3)%5])
			s.block(a+U*rise,Vector3(w*.19+.22,.15,3.11),s.SNOW)
			s.block(a+n*1.51+U*rise*.5,Vector3(w*.14,.38,.16),paint)
			if h>6.:
				var pier=front+R*side*w*.465+U*(h+3.3)*.5
				s.block(pier+n*.14,Vector3(.53,h-3.3,.42),CREAM)
				s.block(pier+n*.38,Vector3(.12,h-3.5,.08),paint)
	elif kind in ["villa","chapel"]:
		for side in [-1,1]:
			var stack=roof-n*d*.4+R*side*w*.34
			s.block(stack+U*1.44,Vector3(.98,3.21,.84),s.BRICK[(id+1)%5])
			s.block(stack+U*3.11,Vector3(1.21,.18,1.08),s.SNOW)
	else:
		var band=front+U*3.28+n*.49
		for k in [-1,1]:
			s.block(band+U*k*.118,Vector3(w*.91,.06,.33),BRASS if k<0 else s.SNOW)
		for k in range(3+id%4):
			s.block(roof+U*.39+R*(k-(2+id%4)*.5)*1.13,Vector3(.88,.81,.42),paint)
	s.detail=old
