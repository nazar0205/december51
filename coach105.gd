extends RefCounted
# Form the upper bodies from transverse ribs. Dimensions in metres, nose at -Z.
static func skin(st,a,b,c,d,slot):
	var normal=(c-a).cross(b-a).normalized()
	for v in [a,b,c,a,c,d]:
		st.set_color(Color(slot*.1,0.,0.))
		st.set_normal(normal)
		st.add_vertex(v)

static func loft(st,ribs,slot):
	var prev=[]
	for row in ribs:
		var ring=[]
		# z, half width, sill, crown, centre
		for point in [Vector2(-1,0),Vector2(-.99,.64),Vector2(-.93,.89),Vector2(-.76,.97),Vector2(0,1),Vector2(.76,.97),Vector2(.93,.89),Vector2(.99,.64),Vector2(1,0)]:
			ring.append(Vector3(row[4]+point.x*row[1],lerpf(row[2],row[3],point.y),row[0]))
		if not prev.is_empty():
			for j in ring.size()-1:skin(st,prev[j],prev[j+1],ring[j+1],ring[j],slot)
			skin(st,prev[-1],prev[0],ring[0],ring[-1],slot)
		if prev.is_empty() or row==ribs[-1]:
			for j in 4:
				var a=ring[j]
				var b=ring[j+1]
				var c=ring[7-j]
				var d=ring[8-j]
				if prev.is_empty():skin(st,d,c,b,a,slot)
				else:skin(st,a,b,c,d,slot)
		prev=ring

static func build(st,k,q):
	# A broad chrome brow and model-specific grille bars.
	# Convex overriders and a swept centre spear on the bonnet.
	for side in [-1,1]:
		var x0=side*(.47+.034*(k%3))
		loft(st,[[-2.526,.038,.39,.61,x0],[-2.493,.061,.356,.644,x0],[-2.414,.054,.405,.597,x0]],1)
		q.piece(st,Vector3(.936*side,.792,.14),Vector3(.026,.028,1.86),1)
		q.piece(st,Vector3(.935*side,.91,-.044),Vector3(.041,.032,.17),1)
	if k in [0,1,4,5]:
		loft(st,[[-2.31,.018,.86,.92,0.],[-2.05,.034,.93,1.014,0.],[-1.42,.022,1.,1.074,0.],[-1.12,.009,.99,1.044,0.]],1)
	var bars=[7,11,5,9,3,6][k]
	for j in bars:
		var x=(j/float(bars-1)-.5)*.91
		q.piece(st,Vector3(x,.696,-2.433+.09*x*x),Vector3(.028,.216-.15*x*x,.041),1)
	q.piece(st,Vector3(0,.819,-2.425),Vector3(1.02,.024,.044),1)
	match k:
		0:
			q.piece(st,Vector3(0,1.687,.05),Vector3(.51,.19,.23),4)
			for j in 7:
				for side in [-1,1]:q.piece(st,Vector3((j-3)*.07,1.645+.076*(j%2),side*.118+.05),Vector3(.069,.074,.009),3)
			loft(st,[[-.53,.61,1.46,1.52,0.],[-.32,.68,1.49,1.599,0.],[.82,.67,1.48,1.58,0.],[1.12,.62,1.414,1.49,0.]],4)
			for s in [-1,1]:
				q.piece(st,Vector3(.944*s,.49,.0),Vector3(.084,.06,2.1),1)
		1:
			loft(st,[[-.52,.62,1.46,1.51,0.],[-.15,.694,1.49,1.65,0.],[.98,.68,1.46,1.65,0.],[1.38,.644,1.16,1.39,0.]],0)
			for s in [-1,1]:
				q.piece(st,Vector3(.54*s,1.68,.37),Vector3(.034,.052,1.27),1)
				q.piece(st,Vector3(.33*s,1.81,.32),Vector3(.054,.31,.89),2)
			loft(st,[[-.1,.48,1.69,1.91,0.],[.73,.48,1.69,1.91,0.]],3)
		2,3:
			var van=k==3
			var h=1.94 if van else 1.66
			var w=.843 if van else .764
			var z=.32 if van else 1.12
			loft(st,[[-.55,.61,1.46,1.5,0.],[.08,.715,1.48,h-.055,0.],[z,w,1.44,h,0.],[1.96,w,1.43,h,0.],[2.19,w*.96,1.37,h-.086,0.]],0 if van else 4)
			loft(st,[[z,w,.94,1.51,0.],[2.14,w,.88,1.5,0.],[2.19,w*.96,.91,1.49,0.]],0 if van else 3)
			for s in [-1,1]:
				q.piece(st,Vector3(.34*s,1.28,2.197),Vector3(.588,.31,.026),2)
				q.piece(st,Vector3(.68*s,1.01,2.16),Vector3(.056,.2,.08),5)
				if van:
					for h0 in [1.12,1.2,1.65]:
						q.piece(st,Vector3(.85*s,h0,1.24),Vector3(.017,.036,1.69),4)
				else:
					q.piece(st,Vector3(.769*s,1.295,1.65),Vector3(.019,.34,.808),2)
					for h0 in [1.07,1.5]:q.piece(st,Vector3(.79*s,h0,1.61),Vector3(.045,.054,.992),3)
					for zz in [1.18,1.63,2.03]:q.piece(st,Vector3(.785*s,1.29,zz),Vector3(.05,.4,.042),3)
			q.piece(st,Vector3(0,1.034,2.217),Vector3(.189,.037,.034),1)
		4:
			loft(st,[[.68,.66,1.36,1.549,0.],[1.18,.68,1.06,1.463,0.],[1.83,.705,.96,1.182,0.],[2.28,.573,.857,.99,0.]],0)
			q.piece(st,Vector3(0,1.337,1.485),Vector3(1.13,.027,.591),2,.41)
			for s in [-1,1]:
				loft(st,[[.57,.049,.89,1.0,.82*s],[1.72,.092,.78,1.157,.827*s],[2.34,.049,.703,1.278,.826*s]],0)
				q.piece(st,Vector3(.826*s,1.16,2.345),Vector3(.102,.194,.039),5)
				q.piece(st,Vector3(.947*s,.748,0),Vector3(.033,.035,3.8),1)
		5:
			for s in [-1,1]:
				loft(st,[[-2.08,.09,.935,.997,.27*s],[-1.42,.101,1.,1.126,.27*s],[-1.1,.092,1.,1.074,.27*s]],0)
				q.piece(st,Vector3(.35*s,.575,-2.486),Vector3(.18,.16,.056),4)
				q.piece(st,Vector3(0,1.59,.23+.56*s),Vector3(1.22,.075,.09),1)
				for x in [.24,.39]:q.piece(st,Vector3(s*x,1.659,.27),Vector3(.096,.042,2.23),3)
