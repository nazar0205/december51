extends RefCounted
# Per vehicle. Thermal time is compressed for the district scale.
const NAMES=["Meridian","Fairmont","Pioneer","Courier","Comet","Alpine"]
const MASS=[1640.,1770.,1840.,1970.,1470.,1540.]
const POWER=[1.,1.09,1.04,.98,1.28,1.16]
const GRIP=[1.,.98,.97,.94,1.04,1.1]
const TANK=[40.,40.,38.,40.,36.,37.]
const AXLE=[3.82,3.68,4.08,4.42,3.55,4.15]
var model=0
var temp=-8.
var crank=0.
var running=false
var metres=0.
var motor=0.
var radiator=0.
var damper=Vector4.ZERO
var coolant=1.
var patched=false
var seized=false
var manual=false
var litres_sec=0.
var cooling_at=0.

func configure(k,d):
	model=k
	d.mass_kg=MASS[k]
	d.engine_factor=POWER[k]
	d.grip_factor=GRIP[k]
	d.final_drive=AXLE[k]
	d.spring_scale=[1.,.91,1.05,1.18,1.24,1.14][k]
	d.manual=manual
	d.shock_damage=damper

func stop():
	running=false
	crank=0.
	litres_sec=0.

func start(fuel,broken):
	if fuel<=0. or broken or seized or running or crank>0.:return false
	crank=lerpf(.18,.84,clampf((48.-temp)/68.,0.,1.))+.4*motor
	return true

func strike(point,amount):
	var i=int(point.x>0.)+2*int(point.z>0.)
	damper[i]=minf(1.,damper[i]+amount*.86)
	if point.z<-.9:
		radiator=minf(1.,radiator+amount*1.35)
		motor=minf(1.,motor+amount*.82)

func repair():
	motor=0.
	radiator=0.
	damper=Vector4.ZERO
	coolant=1.
	patched=false
	seized=false
	temp=minf(temp,78.)

func patch():
	if patched or seized:return false
	patched=true
	coolant=maxf(.55,coolant)
	temp=minf(temp,91.)
	return true

func cool(dt,air):
	temp=lerpf(temp,air,1.-exp(-dt/105.))

func update(dt,air,d,fuel,throttle,velocity,broken):
	if broken or fuel<=0. or seized:stop()
	if crank>0.:
		crank=maxf(0.,crank-dt)
		running=crank<=0.
	litres_sec=0.
	if running:
		var effort=clampf(d.rpm/4000.,0.,1.2)
		coolant=maxf(0.,coolant-dt*maxf(0.,radiator-.2)*(.002 if patched else .028))
		var heat=(1.65+effort*2.9+throttle*1.64)*(1.+motor*.3)
		var thermostat=smoothstep(72.,95.,temp)
		temp+=dt*(heat-thermostat*(temp-air)*(.041+.0018*velocity)*coolant*(1.-radiator*.52))
		litres_sec=(.0011+.003*effort+throttle*(.012+.063*effort))*POWER[model]*(1.+.42*(1.-smoothstep(0.,70.,temp)))
		if temp>=122. or motor>=.99:
			seized=true
			stop()
	else:cool(dt,air)
	d.powered=running
	d.cranking=crank>0.
	d.shock_damage=damper
	d.output=(.89+.11*smoothstep(-10.,60.,temp))*(1.-motor*.67)*(1.-.6*smoothstep(98.,120.,temp))
	return maxf(0.,fuel-dt*litres_sec)
