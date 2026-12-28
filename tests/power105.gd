extends SceneTree
const Power=preload("res://power105.gd")
const Chassis=preload("res://chassis.gd")
var failures=0
func check(ok,label):
	if not ok:
		failures+=1
		print("FAIL ",label)
func _initialize():
	var dt=1./60.
	for k in 6:
		var d=Chassis.new()
		var e=Power.new()
		e.configure(k,d)
		var v=Vector3.ZERO
		var fuel=30.
		e.start(fuel,false)
		var cold=e.crank
		for i in 720:
			fuel=e.update(dt,-9.,d,fuel,1.,v.length(),false)
			v=d.advance(dt,v,Basis.IDENTITY,Vector3.ZERO,0.,1.,0.,false)
			if i==5:check(v.is_zero_approx(),"cranking")
		print(Power.NAMES[k]," 12s km/h ",v.length()*3.6," gear ",d.gear," L ",30.-fuel)
		check(d.gear==3 and v.length()>19. and fuel<30.,"acceleration")
		e.stop()
		e.start(fuel,false)
		check(e.crank<cold,"hot restart")
		e.update(dt,0.,d,0.,1.,10.,false)
		var coast=d.advance(dt,v,Basis.IDENTITY,Vector3.ZERO,0.,1.,0.,false)
		check(not d.powered and coast.length()<v.length() and coast.length()>v.length()-.05,"empty coasting")
		e.start(15.,false)
		for step in 90:e.update(dt,-8.,d,15.,0.,0.,false)
		check(e.running and e.litres_sec>0.,"idle burn")
		e.coolant=0.
		for step in 5000:e.update(dt,-8.,d,15.,1.,0.,false)
		check(e.seized and not e.running,"overheat stall")
		e.repair()
		d.manual=true
		check(not d.shift(-1,37.) and d.shift(-1,10.),"overrev guard")
		e.strike(Vector3(-1,0,-2),.9)
		check(e.damper[0]>.4 and e.radiator>.8 and e.patch() and not e.patch(),"damage and patch")
		e.repair()
		check(e.damper==Vector4.ZERO and e.motor==0. and not e.patched,"service")
	print("POWER FAILURES ",failures)
	quit(failures)
