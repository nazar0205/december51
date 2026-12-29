extends SceneTree
var failures=0

func _initialize():call_deferred("run")

func check(ok,label):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)

func run():
	var s=preload("res://main.tscn").instantiate()
	root.add_child(s)
	var w=s.winter
	var env=w.get_child(0).environment
	var road=s.street.surface("66788c")
	var sky=w.sky_mat.get_shader_parameter("radiance_map")
	check(sky and sky.get_width()==768 and sky.get_height()==384,"linear HDR panorama available")
	if sky:
		var pixels=sky.get_image()
		var peak=0.
		var clearest=1.
		var densest=0.
		for x in range(0,pixels.get_width(),4):
			for y in range(0,pixels.get_height()/2,4):
				var c=pixels.get_pixel(x,y)
				peak=maxf(peak,c.r)
				clearest=minf(clearest,c.a)
				densest=maxf(densest,c.a)
		check(pixels.get_format()==Image.FORMAT_RGBAH and peak>1. and pixels.has_mipmaps(),"half float radiance above display white")
		check(densest-clearest>.65,"cloud optical depth varies across sky")
	var pores=road.get_shader_parameter("pores")
	check(pores and pores.get_width()==256,"micro normals, cavity and roughness bound")
	if pores:
		var tile=pores.get_image()
		var low=Color.WHITE
		var high=Color.BLACK
		high.a=0.
		for x in range(0,256,3):
			for y in range(0,256,3):
				var c=tile.get_pixel(x,y)
				for k in 4:
					low[k]=minf(low[k],c[k])
					high[k]=maxf(high[k],c[k])
		check(low.r<.4 and high.r>.6 and low.g<.4 and high.g>.6,"both micro normal components vary about zero")
		check(high.b-low.b>.25 and high.a-low.a>.18 and tile.has_mipmaps(),"cavity and roughness have contrast and mips")
	check(s.street.fittings.count>2000,"street details merged into batches")
	print("FITTINGS ",s.street.fittings.count)
	var captures=0
	var streets=0
	var isolated=true
	for n in s.street.find_children("*","MultiMeshInstance3D",true,false):
		if not n.multimesh.mesh is PrimitiveMesh:continue
		if n.layers&s.planar.LAYER:captures+=1
		if n.multimesh.mesh.material==road:
			streets+=1
			isolated=isolated and not (n.layers&s.planar.LAYER)
	check(isolated and streets>0 and captures>0,"mirror excludes road and includes above-ground batches")
	var t=Transform3D(Basis.from_euler(Vector3(-.14,.91,.2)),Vector3(-6,1.72,4))
	var m=s.planar.reflected(t)
	check(is_equal_approx(m.origin.y,-1.702) and m.basis.determinant()>.999,"mirrored height and handedness")
	check(t.is_equal_approx(s.planar.reflected(m)),"transform round trip with camera roll")
	for tier in [0,1,2,3,1]:
		s.cfg.set_value("video","Качество",tier)
		s.apply()
		check((env.adjustment_color_correction!=null)==(tier>0) and road.get_shader_parameter("micro_detail")== (tier>=2),"LUT and near texture tier "+str(tier))
		check(not s.planar.active and not s.planar.buffer,"no offscreen frame in headless mode")
	s.cfg.set_value("video","Снег",0)
	s.apply()
	check(not w.snow.emitting and not w.gpu.emitting,"disabled snow stops both paths")
	s.city.hush()
	s.driving.car.park()
	for a in s.sound.get_children():
		if a is AudioStreamPlayer3D:a.stop()
	OS.delay_msec(350)
	s.free()
	print("OPTICS FAILURES ",failures)
	quit(failures)
