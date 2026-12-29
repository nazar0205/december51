extends RefCounted
# Planar bicycle model, SI units. Positive steering points right.
const MASS=1640.
const BASE=3.04
const RATIOS=[2.92,1.66,1.]
const RADIUS=.366
const FINAL=3.82
var mass_kg=MASS
var final_drive=FINAL
var manual=false
var powered=true
var cranking=false
var output=1.
var spring_scale=1.
var shock_damage=Vector4.ZERO
var wheelspin=0.

func shift(direction,speed):
	if not manual or changing>0. or gear<1:return false
	var next=clampi(gear+direction,1,3)
	if next==gear or absf(speed)*final_drive*RATIOS[next-1]*60./(TAU*RADIUS)>4450.:return false
	gear=next
	changing=.29
	return true

var steer=0.
var yaw=0.
var gear=1
var rpm=690.
var changing=0.
var slip=0.
var brake_lit=false
var pitch=0.
var roll=0.
var dive_rate=0.
var lean_rate=0.
var spin=0.
var damage=0.
var engine_factor=1.
var grip_factor=1.
var punctures=0
var pressure_loss=0.
var standing_water=[]
var pull=0.
var mu=.58
var storm=0.
var acceleration=0.
var side_force=0.
var reverse_delay=0.

var road_cells={}
const SPINES=[-106.,-52.,0.,52.,106.]
const WIDTH_X=[10.4,8.1,10.,10.7,7.6]
const WIDTH_Z=[8.2,10.6,10.,8.,9.9]

# Hash short service lanes by 16 m cell. Suspension evaluates four wheels
# and the chassis each tick, so never scan every parcel in grip().
func index_lanes(paths):
	road_cells.clear()
	for strip in paths:
		var a=Vector2(strip[0].x,strip[0].z)
		var b=Vector2(strip[1].x,strip[1].z)
		var lo=((a.min(b)-Vector2.ONE*3.)/16.).floor()
		var hi=((a.max(b)+Vector2.ONE*3.)/16.).floor()
		for x in range(int(lo.x),int(hi.x)+1):
			for y in range(int(lo.y),int(hi.y)+1):
				var key=Vector2i(x,y)
				if not road_cells.has(key):road_cells[key]=[]
				road_cells[key].append([a,b,9./strip[2]])

func grip(p):
	var road=200.
	for i in 5:
		road=minf(road,minf(absf(p.x-SPINES[i])*9./WIDTH_X[i],absf(p.z-SPINES[i])*9./WIDTH_Z[i]))
	if road>2.4 and not road_cells.is_empty():
		var at=Vector2(p.x,p.z)
		var key=Vector2i((at/16.).floor())
		if road_cells.has(key):
			for seg in road_cells[key]:
				var foot=Geometry2D.get_closest_point_to_segment(at,seg[0],seg[1])
				road=minf(road,foot.distance_to(at)*seg[2])
	var ice=smoothstep(.58,.88,sin(.22*p.x+.074*p.z)*cos(.19*p.z-.09*p.x))
	return lerpf(lerpf(.69,.33,smoothstep(2.4,4.6,road)),.155,ice)

func advance(dt,vel,basis,p,turn,gas,brake,hand):
	var forward=-basis.z
	var speed=vel.dot(forward)
	var side=vel.dot(basis.x)
	var abs_speed=absf(speed)
	mu=grip(p)*(1.-.24*smoothstep(.25,1.,storm))
	for h in standing_water:
		var wet=Vector2(p.x-h.position.x,p.z-h.position.z)
		var radius=Vector2(h.pool.scale.x,h.pool.scale.z)*.5+Vector2(.86,1.52)
		if (wet/radius).length_squared()<1.:
			mu=minf(mu,lerpf(.29,.12,smoothstep(3.,16.,h.elapsed)))
	mu*=grip_factor
	mu*=maxf(.42,1.-.145*pressure_loss)
	var angle_limit=lerpf(.66,.175,smoothstep(2.,21.,abs_speed))
	steer=move_toward(steer,turn*angle_limit,dt*(2.08 if absf(turn)<.1 or turn*steer<0. else lerpf(1.34,.66,smoothstep(4.,20.,abs_speed))))
	changing=maxf(0.,changing-dt)
	brake_lit=hand or (brake>0. and gear>0) or (gas>0. and speed<-.22)
	if powered and abs_speed<.2 and brake>0. and gas==0. and not hand:
		reverse_delay+=dt
		if reverse_delay>.44:gear=-1
	else:reverse_delay=0.
	if gas>0. and speed>-.22 and gear==-1:gear=1
	if powered and not manual and gear>0 and changing<=0.:
		var old=gear
		if gear<3 and abs_speed>[10.8,18.3][gear-1]:gear+=1
		elif gear>1 and abs_speed<[7.5,14.4][gear-2]:gear-=1
		if gear!=old:changing=.32
	var ratio=final_drive*(3.28 if gear<0 else RATIOS[gear-1])
	var throttle=gas if gear>0 else brake
	var stopping=brake if gear>0 else gas
	if hand or not powered:throttle=0.
	var wheel_rpm=abs_speed*ratio*60./(TAU*RADIUS)
	rpm=lerpf(rpm,clampf(maxf(680.+throttle*590.,wheel_rpm),680.,4300.),1.-exp(-10.*dt))
	if not powered:rpm=210. if cranking else 0.
	var torque=224.-.000016*(rpm-2150.)*(rpm-2150.)
	var drive=output*engine_factor*throttle*torque*ratio*.83/RADIUS*(1.-damage*.48)*maxf(.22,1.-pressure_loss*.21)
	if wheel_rpm>4380. or changing>0. or (gear<0 and speed< -6.) or abs_speed>27.:drive=0.
	var balance=clampf((load[0]+load[1]+load[2]+load[3])*.25,.78,1.06)
	var friction=9.81*mu*balance
	# Rear axle traction with longitudinal transfer and asymmetric contact.
	var rear_load=clampf(.49+acceleration*.021,.32,.66)
	var traction=mass_kg*mu*9.81*rear_load*clampf((load[2]+load[3])*.5,.35,1.18)
	wheelspin=lerpf(wheelspin,clampf((drive-traction)/maxf(1.,traction),0.,1.),1.-exp(-dt*9.))
	drive=minf(drive,traction)
	var resistance=(238.+.61*speed*speed)/mass_kg+(.33 if throttle<.01 and powered else 0.)
	var decel=resistance+pressure_loss*(.39+.059*abs_speed)+stopping*8.6+(4.5 if hand else 0.)
	var target=move_toward(speed,0.,dt*decel)
	if stopping==0.:target+=signf(gear)*dt*drive/mass_kg
	acceleration=clampf((target-speed)/dt,-friction,friction)
	var lateral=sqrt(maxf(.02,friction*friction-.83*acceleration*acceleration))
	var requested=speed*tan(steer+.019*pull)/BASE
	if not hand and speed>3.:requested+=clampf(side*.081,-.23,.23)
	var yaw_cap=friction/maxf(1.,abs_speed)
	var drift=hand and abs_speed>2.
	var rotation=clampf(requested,-yaw_cap,yaw_cap)
	if drift:rotation=clampf(requested*1.5,-1.65,1.65)
	yaw=lerpf(yaw,rotation,1.-exp(-dt*(4.8+mu*5.)))
	if abs_speed<.08:yaw=0.
	var recovery=(.24 if drift else 1.-wheelspin*.43)*lateral
	if side*steer>0. and speed>2. and not drift:
		recovery*=1.+.19*smoothstep(.04,.31,absf(steer))
	if not drift and absf(steer)<.065:recovery*=1.09
	side_force=clampf(-side*9.5,-recovery,recovery)
	slip=clampf(wheelspin*.62+(absf(side)+maxf(0.,absf(requested*speed)-friction)*.12)/4.,0.,1.)
	# Sprung body: damped pitch and roll around the axle plane.
	dive_rate+=(acceleration*.79-90.*pitch-13.*dive_rate)*dt
	lean_rate+=(-side_force*.95-84.*roll-11.*lean_rate)*dt
	pitch+=dive_rate*dt
	roll+=lean_rate*dt
	spin=fposmod(spin-speed*dt/RADIUS,TAU)
	return forward*(speed+acceleration*dt)+basis.x*move_toward(side,0.,recovery*dt)

# Four independent spring/damper states, driven by measured hub contacts.
var travel=[0.,0.,0.,0.]
var rates=[0.,0.,0.,0.]
var load=[1.,1.,1.,1.]
var heave=0.
var road_pitch=0.
var road_roll=0.

func suspend(dt,heights):
	heave=0.
	for i in 4:
		var axle=-1. if i<2 else 1.
		var side=1. if i%2==0 else -1.
		var target=clampf(heights[i]+axle*acceleration*.0055+side*side_force*.006,-.104,.126)
		target-=damage*.032
		var stiffness=spring_scale*(148.-damage*48.-shock_damage[i]*41.)
		var damping=sqrt(spring_scale)*(18.-damage*5.-shock_damage[i]*7.)
		var force=stiffness*(target-travel[i])-damping*rates[i]
		rates[i]+=force*dt
		travel[i]=clampf(travel[i]+rates[i]*dt,-.11,.13)
		load[i]=clampf(1.+force/9.81,.12,1.9)
		heave+=travel[i]*.25
	road_pitch=(travel[0]+travel[1]-travel[2]-travel[3])/(2.*BASE)
	road_roll=(travel[1]+travel[3]-travel[0]-travel[2])/3.44
