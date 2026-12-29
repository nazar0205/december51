extends RefCounted
# Nearby AI retains lane authority. Feed actual motion into the same four
# spring states and automatic gearbox, decoupled from route reservations.
var d:=preload("res://chassis.gd").new()
var previous:=0.
var heading:=0.
var live:=false
var hubs=[0.,0.,0.,0.]
const HUBS=[Vector3(-.86,0,-1.52),Vector3(.86,0,-1.52),Vector3(-.86,0,1.52),Vector3(.86,0,1.52)]
func _init(k):
	preload("res://power105.gd").new().configure(k,d)
func motion(mesh:Node3D,body:Node3D,speed:float,observer:Vector3,dt:float):
	var location:=body.position
	if not body.visible or location.distance_squared_to(observer)>324.:
		if live:
			mesh.rotation=Vector3.ZERO
			mesh.position.y=0.
			live=false
		return
	var yaw:=body.rotation.y
	if not live:
		previous=speed
		heading=yaw
		live=true
	var a:=clampf((speed-previous)/maxf(dt,.001),-8.,4.)
	var lateral:=clampf(speed*angle_difference(heading,yaw)/maxf(dt,.001),-7.,7.)
	heading=yaw
	previous=speed
	d.advance(dt,Vector3.FORWARD*speed,Basis.IDENTITY,location,0.,clampf(a*.3,0.,1.),float(a<-.5),false)
	d.acceleration=a
	d.side_force=lateral
	var strength:=smoothstep(.5,4.,speed)
	var frame:=body.transform
	for i in 4:
		var pos:Vector3=frame*HUBS[i]
		hubs[i]=.008*sin(pos.z*4.2+pos.x*2.7)*strength
	d.suspend(dt,hubs)
	var tilt:=Vector3(d.road_pitch,0.,d.road_roll)
	if not mesh.rotation.is_equal_approx(tilt):mesh.rotation=tilt
	if mesh.position.y!=d.heave:mesh.position.y=d.heave
