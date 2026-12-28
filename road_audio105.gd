extends Node
# Short procedurally generated mechanical effects. Nothing allocated in mix().
var starter=AudioStreamPlayer3D.new()
var road=AudioStreamPlayer3D.new()
var knock=AudioStreamPlayer3D.new()
var brake_voice=AudioStreamPlayer3D.new()
var delay=0.
func clip(kind,loop):
	var wav=AudioStreamWAV.new()
	var rng=RandomNumberGenerator.new()
	rng.seed=1951+kind
	var data=PackedByteArray()
	var n=12000 if loop else 2160
	data.resize(n*2)
	var low=0.
	for i in n:
		var t=i/12000.
		var noise=rng.randf_range(-1.,1.)
		low=lerpf(low,noise,.14)
		var sample=low
		match kind:
			0:sample=(.29*sin(TAU*91.*t+2.*sin(TAU*6.*t))+.24*sin(TAU*364.*t)+low)*(.56+.42*cos(TAU*6.*t))
			1:sample=low*.68+noise*.09
			2:sample=(.58*sin(TAU*63.*t)+low)*exp(-23.*t)
			3:sample=.13*sin(TAU*1261.*t+.9*sin(TAU*17.*t))+low*.4
		data.encode_s16(i*2,roundi(clampf(sample,-1.,1.)*29500.))
	wav.mix_rate=12000
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.data=data
	if loop:
		wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wav.loop_end=n
	return wav

func setup(car):
	var voices=[starter,road,knock,brake_voice]
	for i in voices.size():
		var a=voices[i]
		car.add_child(a)
		a.unit_size=8.
		a.max_distance=32.
		if car.audible:a.stream=clip(i,i!=2)
	starter.volume_db=-12.
	knock.volume_db=-14.
func silence():
	for a in [starter,road,knock,brake_voice]:a.stop()
func crank(car):
	if car.audible:
		starter.pitch_scale=clampf(.93+car.power.temp*.002,.8,1.15)
		starter.play()
func mix(car,dt,brake,hand):
	if not car.audible:return
	if car.power.crank<=0. and starter.playing:starter.stop()
	if car.power.running and not car.engine.playing:car.engine.play()
	if not car.power.running and car.engine.playing:car.engine.stop()
	var speed=car.velocity.length()
	var inside=6. if car.cockpit.enabled else 0.
	var d=car.dynamics
	delay=maxf(0.,delay-dt)
	if speed>.8:
		if not road.playing:road.play()
		road.pitch_scale=clampf(.48+speed*.046+d.mu*.42,.4,2.)
		road.volume_db=-32.+minf(speed,16.)-inside
		if delay<=0. and (d.rates.max()>.42 or d.rates.min()<-.42):
			delay=.23
			knock.volume_db=-12.-inside
			knock.play()
	else:road.stop()
	if speed>2. and (hand or (brake>0. and d.gear>0)):
		if not brake_voice.playing:brake_voice.play()
		brake_voice.volume_db=-22.-inside
		brake_voice.pitch_scale=.73+speed*.025
	else:brake_voice.stop()
