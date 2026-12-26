extends RefCounted
# One second per game minute. Preset order also defines the pause menu.
const HOURS=[7.25,-1.,12.,16.8,23.]
const SKY=["Ясно","Авто","Облачно","Снежок","Снегопад","Метель","Туман"]
# Precipitation, suspended moisture, wind, cloud cover.
const PROFILES=[Vector4(0,.01,.04,.05),Vector4.ZERO,Vector4(0,.13,.16,.84),
	Vector4(.45,.11,.21,.49),Vector4(.84,.36,.33,.79),Vector4(1,.94,1,1),Vector4(.035,1,.05,.73)]
const FRONT=[3,4,5,4,6,2,0,2]
var hour=16.95
var clock_mode=1
var sky_mode=1
var weather=PROFILES[3]
var elapsed=0.
var remaining=85.
var cursor=0
var daylight=0.
var twilight=0.
var storm=0.
var lamps=1.
var wind=Vector3.ZERO
var sun_angle=Vector3.ZERO
var lock_hour=-1.

func configure(clock,sky):
	clock_mode=clock
	sky_mode=sky
	if clock!=1:hour=HOURS[clock]
	advance(0.)

func advance(dt):
	elapsed+=dt
	if lock_hour>=0.:hour=fposmod(lock_hour,24.)
	elif clock_mode==1:hour=fposmod(hour+dt/60.,24.)
	else:hour=HOURS[clock_mode]
	if sky_mode==1:
		remaining-=dt
		while remaining<=0.:
			cursor=(cursor+1)%FRONT.size()
			remaining+=75.+17.*(cursor%3)
	var target=PROFILES[FRONT[cursor] if sky_mode==1 else sky_mode]
	weather=weather.lerp(target,1.-exp(-dt*(.061 if sky_mode==1 else .68)))
	storm=weather.z
	var noon=absf(hour-12.)
	daylight=1.-smoothstep(3.55,5.75,noon)
	twilight=1.-smoothstep(.15,1.52,absf(noon-4.9))
	lamps=maxf(1.-smoothstep(.17,.61,daylight),smoothstep(.56,.95,weather.y))
	var gust=sin(elapsed*1.17)*.24+sin(elapsed*.41)*.32
	wind=Vector3((1.28+gust)*storm,-.39-storm*.22,storm*.52*cos(elapsed*.15))
	var altitude=8.+daylight*29.+(1.-daylight)*12.*(1.-twilight)
	sun_angle=Vector3(-altitude,180.-hour*12.,0.)

func label():
	var minutes=floori(hour*60.)
	return "%02d∶%02d  %s"%[minutes/60,minutes%60,SKY[FRONT[cursor] if sky_mode==1 else sky_mode]]
