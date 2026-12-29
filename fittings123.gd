extends RefCounted

# Piers, shop fronts and road edges only. Reuse the street's paint/box
# MultiMeshes, and keep the world layout and collision layers untouched.
const UP=Vector3.UP
const R=Vector3.RIGHT
const Z=Vector3.BACK
const BRASS="cb9e60"
const DARK="25323a"
const RED="b92d32"
var count=0
var street

func piece(at:Vector3,extent:Vector3,paint:String,rot=Basis.IDENTITY):
	street.block(at,extent,paint,false,"box",rot)
	count+=1

func wreath(at,n):
	# Tilt individual sprigs across a ring, with berry clusters and a bow.
	for i in 23:
		var theta=i*TAU/23.
		var arm=UP*cos(theta)+Z*sin(theta)
		var rot=Basis(R,theta-.34)
		piece(at+arm*.256,Vector3(.09,.113,.154),["194034","295641","39674a"][i%3],rot)
		if i%3==0:
			piece(at+arm*.254+n*.054,Vector3(.046,.052,.054),BRASS if i%2 else RED,rot)
		elif arm.y>.39:
			piece(at+arm*.306+n*.027,Vector3(.071,.032,.105),"dbe6ef",rot)
	for k in [-1,1]:
		piece(at-UP*.238+Z*k*.077+n*.071,Vector3(.05,.093,.132),RED,Basis(R,k*.27))
		piece(at-UP*.362+Z*k*.062+n*.053,Vector3(.035,.197,.056),"89282e",Basis(R,-k*.37))
	piece(at-UP*.246+n*.103,Vector3(.061,.08,.08),BRASS)

func build(s):
	street=s
	var rng=RandomNumberGenerator.new()
	rng.seed=1231945
	var old=s.detail
	s.detail=true
	for k in [-1,1]:
		var n=-R*k
		for j in [0,1,2,3,6,7,8,9]:
			var z=9*j-40
			var base=R*k*10.5+Z*z
			wreath(base+n*.294+UP*2.08-Z*4.18,n)
			# Brass ventilation grilles below the window display.
			for side in [-1,1]:
				var c=base+Z*2.45*side+n*.197+UP*.306
				piece(c,Vector3(.037,.323,1.22),DARK)
				for edge in [-1,1]:
					piece(c+n*.025+Z*edge*.59,Vector3(.038,.316,.033),BRASS)
				for i in 6:
					piece(c+n*.033+UP*.045*(i-2.5),Vector3(.046,.02,1.13),"8d7858",Basis(Z,.28*k))
			var post=R*k*5.42+Z*(z+3.)
			for band in [.56,2.52,3.33]:
				piece(post+UP*band,Vector3(.157,.044,.157),BRASS)
			for i in 13:
				var a=i*TAU/13.
				piece(post+UP*(2.61+.049*i)+Vector3(.094,0,0).rotated(UP,a),Vector3(.105,.092,.098),"265446",Basis(UP,a))
			# Small chunks pushed off the compacted verge by passing tyres.
			for i in 24:
				var x=rng.randf_range(4.29,4.87)
				var w=rng.randf_range(.032,.16)
				var c=R*k*x+Z*(z+rng.randf_range(-4.2,4.2))
				piece(c+UP*.014,Vector3(w,.4*w,.77*w),["a0a6a4","8c8981","c2cacc","81796f"][i%4],Basis(UP,rng.randf_range(0.,TAU))*Basis(R,.28))
	# Set flush into the asphalt on transverse district streets.
	var roads=preload("res://chassis.gd")
	for i in 5:
		for k in [-1,1]:
			for x in [-126.,-87.,-66.,-36.,-18.,18.,36.,66.,87.,126.]:
				var at=R*x+Z*(roads.SPINES[i]+k*(roads.WIDTH_Z[i]*.5-.55))+UP*.014
				piece(at,Vector3(.94,.009,.43),"252b32")
				for j in 9:
					piece(at+R*(j-4)*.105+UP*.009,Vector3(.049,.011,.384),"66696a")
				for edge in [-1,1]:
					piece(at+Z*.2*edge+UP*.011,Vector3(.94,.013,.028),"927e67")
	s.detail=old
	street=null
