extends RefCounted

# A two-second histogram of wall-clock frame intervals. Outliers saturate at 250 ms.
var bins=PackedInt32Array()
var frames=0
var duration=0
var previous=0
var p95=0

func _init():
	bins.resize(251)

func reset():
	bins.fill(0)
	frames=0
	duration=0
	previous=0
	p95=0

func sample(now:int):
	var delta=now-previous
	previous=now
	if delta==now or delta<=0:return
	duration+=delta
	frames+=1
	bins[clampi(roundi(delta*.001),1,250)]+=1
	if duration<2000000:return
	var threshold=ceili(frames*.95)
	for i in bins.size():
		threshold-=bins[i]
		if threshold<=0:
			p95=i
			break
	bins.fill(0)
	frames=0
	duration=0
