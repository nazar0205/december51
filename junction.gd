extends Node3D
# Each phase has a minimum duration. Wait for the junction to clear before release.
enum {NS,NS_AMBER,CLEAR_NS,EW,EW_AMBER,CLEAR_EW,WALK,CLEAR_WALK}
const DURATIONS=[8.,2.,1.5,8.,2.,1.5,3.2,8.5]
var stage=NS
var elapsed=0.
var lamps=[]
var colors=[Color("40ffa2"),Color("ffb32f"),Color("ff3820"),Color("273239",0.2)]
var batch=MultiMesh.new()
var lens_colors=PackedColorArray()
var changes=0

# The four poles share one controller. A short puts every approach into all-way stop.
var outage=false
var requested=false
var walking=false
var walk_time=0.
var next_walk=0.

func trip():
	if outage:return
	outage=true
	refresh()

func may_cross():
	if not outage:return stage==WALK
	if not walking:requested=true
	return walking

func open(axis):
	if outage:return false
	return stage==(NS if axis==0 else EW)

func advance(dt,car_inside,walker_inside):
	if outage:
		next_walk=maxf(0.,next_walk-dt)
		walk_time=maxf(0.,walk_time-dt)
		if requested and not car_inside and not walker_inside and next_walk<=0.:
			requested=false
			walk_time=2.3
			next_walk=12.
		walking=walk_time>0.
		return
	elapsed+=dt
	if elapsed<DURATIONS[stage]:return
	if stage in [CLEAR_NS,CLEAR_EW] and car_inside:return
	if stage==CLEAR_WALK and walker_inside:return
	elapsed=0.
	stage=(stage+1)%DURATIONS.size()
	changes+=1
	refresh()

func refresh():
	for i in lamps.size():
		var item=lamps[i]
		var axis=item[1]
		var active=0 if open(axis) else (1 if stage==(NS_AMBER if axis==0 else EW_AMBER) else 2)
		if axis==2:active=0 if stage==WALK else 2
		lens_colors[i]=colors[active if not outage and active==item[2] else 3]
		batch.set_instance_color(i,lens_colors[i])

func _ready():
	var lens=SphereMesh.new()
	lens.radial_segments=10
	lens.rings=4
	lens.radius=.115
	lens.height=.23
	var material=ShaderMaterial.new()
	material.shader=preload("res://signal.gdshader")
	lens.material=material
	batch.mesh=lens
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.instance_count=40
	lens_colors.resize(40)
	var display=MultiMeshInstance3D.new()
	display.multimesh=batch
	display.cast_shadow=0
	display.visibility_range_end=57
	add_child(display)
	for side in [-1,1]:
		for k in [-1,1]:
			var corner=Vector3(side*5.21,0,k*5.28)
			for axis in 2:
				var inward=Vector3(0,0,-k) if axis==0 else Vector3(-side,0,0)
				for i in 3:
					var pos=corner+Vector3.UP*(2.7+.3*i)+inward*.195
					batch.set_instance_transform(lamps.size(),Transform3D(Basis.IDENTITY,pos))
					lamps.append([lamps.size(),axis,i])
				for i in [0,2]:
					var pos=corner+Vector3.UP*(1.97+.1*i)+inward*.156
					batch.set_instance_transform(lamps.size(),Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.66),pos))
					lamps.append([lamps.size(),2,i])
	refresh()
