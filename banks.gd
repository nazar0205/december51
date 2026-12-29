extends RefCounted

# A continuous section of ploughed snow with a steep dirty lip and soft rear slope.
static func make(side:int,section:int,along_x:bool,material:Material):
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	var lanes=[-.64,-.39,-.24,-.11,.05,.22,.46,.74]
	var profile=[-.09,.21,.78,.96,1.,.84,.39,-.11]
	var steps=144
	var rng=RandomNumberGenerator.new()
	rng.seed=121+side*7+section*19+int(along_x)*51
	for j in steps+1:
		var t=float(j)/steps
		var distance=6.9+t*36.46
		var fade=smoothstep(0.,.042,t)*smoothstep(0.,.042,1.-t)
		var drift=.253+.11*sin(distance*1.51+side)+.051*sin(distance*3.1)+.147*pow(maxf(0.,cos(distance*.54+section)),3.)
		# Cleared kerb at the Blue Note loading bay.
		if not along_x and side>0 and section>0:
			drift*=.14+.86*smoothstep(1.86,3.26,absf(distance-10.97))
		# Plough pushes accumulate on the downstream slope of each drift.
		var crest=smoothstep(.22,.62,drift)
		var offset=.129*sin(distance*.96)+rng.randf_range(-.034,.034)
		for k in lanes.size():
			var x=side*(4.67+lanes[k]*(.94+.23*sin(distance*.66))+offset)
			var y=fade*(drift*profile[k]+crest*.096*exp(-19.*pow(lanes[k]-.12*sin(distance*.86),2.))+rng.randf_range(-.028,.028))-.014
			if k==0 or k==7:y=-.04
			var z=distance*section
			var pos=Vector3(z,y,x) if along_x else Vector3(x,y,z)
			surface.add_vertex(pos)
			if j==0 or k==0:continue
			var b=j*8+k
			var flip=(side*section<0)!=along_x
			for i in ([b-9,b-1,b,b-9,b,b-8] if flip else [b-9,b,b-1,b-9,b-8,b]):
				surface.add_index(i)
	surface.generate_normals()
	var node=MeshInstance3D.new()
	node.mesh=surface.commit()
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end=73
	return node
