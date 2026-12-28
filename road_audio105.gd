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
	car.add_child(pulse)
	pulse.unit_size=8.
	pulse.max_distance=38.
	voice(car)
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
	for a in [starter,road,knock,brake_voice,pulse]:a.stop()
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
	if car.power.running:
		pulse.pitch_scale=clampf(d.rpm/1200.,.48,3.8)
		pulse.volume_db=-28.+minf(6.,absf(d.acceleration)*2.)-inside*.45
		if not pulse.playing:pulse.play()
	elif pulse.playing:pulse.stop()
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

# A one-second loop at 1200 rpm. Change firing order harmonics per motor.
var pulse=AudioStreamPlayer3D.new()
var collection={}
func voice(car):
	if not car.audible:return
	var k=car.model_type
	if not collection.has(k):
		var wav=AudioStreamWAV.new()
		var data=PackedByteArray()
		data.resize(24000)
		var rate=[60,80,60,40,80,60][k]
		for i in 12000:
			var a=TAU*rate*i/12000.
			var tone=sin(a)+.33*sin(2.*a+k*.4)+(.15+.04*k)*sin(3.*a)+.15*sin(a*.5)
			data.encode_s16(i*2,roundi(tone*13800.))
		wav.data=data
		wav.mix_rate=12000
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wav.loop_end=12000
		collection[k]=wav
	pulse.stream=collection[k]
