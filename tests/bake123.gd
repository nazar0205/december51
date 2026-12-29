extends RefCounted

# Offline atmosphere. Directions use longitude around -Z, latitude above XZ.
# RGB is linear radiance, A is optical opacity integrated through a 3D cloud deck.
const WIDTH=768
const STEPS=16
const TILE=256
const LIGHT=Vector3(0.,.16,-.987117)
var field=FastNoiseLite.new()

func cloud(ray:Vector3)->float:
	if ray.y<=.012:return 0.
	var thickness=0.
	var step=1./STEPS
	var stride=ray*(step/maxf(ray.y,.055))
	var p=ray*((1.45+.5*step)/maxf(ray.y,.055))
	for i in STEPS:
		var y=(i+.5)*step
		var envelope=smoothstep(.0,.24,y)*(1.-smoothstep(.45,1.,y))
		# Fractal erosion sampled in three dimensions, with a flatter cloud base.
		var v=field.get_noise_3d(p.x,p.y*1.6,p.z)
		var density=smoothstep(-.21,.41,v+.29*envelope-.23)*envelope
		thickness+=density*step
		p+=stride
	return 1.-exp(-3.2*thickness/(.42+ray.y))

func sky()->Image:
	field.seed=195112
	field.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	field.fractal_type=FastNoiseLite.FRACTAL_FBM
	field.fractal_octaves=5
	field.frequency=.54
	var image=Image.create(WIDTH,WIDTH/2,false,Image.FORMAT_RGBAH)
	for y in WIDTH/2:
		var lat=PI*(.5-(y+.5)*2./WIDTH)
		var h=maxf(0.,sin(lat))
		var air=1./(.095+h)
		var extinction=Vector3(exp(-.118*air),exp(-.20*air),exp(-.37*air))
		for x in WIDTH:
			var lon=TAU*((x+.5)/WIDTH-.5)
			var ray=Vector3(sin(lon)*cos(lat),sin(lat),-cos(lon)*cos(lat))
			var mu=clampf(ray.dot(LIGHT),-1.,1.)
			var rayleigh=(1.+mu*mu)*.75
			var mie=.071/pow(1.81-1.8*mu,1.5)
			var glow=Vector3(1.,.72,.46)*extinction
			var rgb=Vector3(.095,.22,.47)*rayleigh*(.78+.22*extinction.z)
			rgb+=Vector3(.85,.51,.29)*(1.-extinction.x)*.91
			rgb+=glow*(mie*.55+10.*smoothstep(.99987,.999988,mu))
			if lat<0.:rgb*=exp(lat*5.)
			image.set_pixel(x,y,Color(rgb.x,rgb.y,rgb.z,cloud(ray)))
	image.generate_mipmaps()
	return image

# Seamless microrelief for ice, stone and salt. The RG slope, B cavity AO
# and A roughness are all derived from the same height field, never sRGB.
func pores()->Image:
	field.seed=12351
	field.frequency=.087
	field.fractal_octaves=4
	var src=field.get_seamless_image(TILE,TILE,false,false,.2)
	var image=Image.create(TILE,TILE,false,Image.FORMAT_RGBA8)
	for y in TILE:
		for x in TILE:
			var center=src.get_pixel(x,y).r
			var l=src.get_pixel(posmod(x-1,TILE),y).r
			var r=src.get_pixel((x+1)%TILE,y).r
			var u=src.get_pixel(x,posmod(y-1,TILE)).r
			var d=src.get_pixel(x,(y+1)%TILE).r
			var n=Vector3((l-r)*1.5,(u-d)*1.5,1.).normalized()
			var cavity=maxf(0.,.25*(l+r+u+d)-center)
			var ao=clampf(1.-cavity*4.2,.43,1.)
			image.set_pixel(x,y,Color(.5+.5*n.x,.5+.5*n.y,ao,clampf(.27+.5*center+.5*cavity,.1,.9)))
	image.generate_mipmaps()
	return image

func bake()->bool:
	for key in ["sky","pores"]:
		var img=sky() if key=="sky" else pores()
		var tex=ImageTexture.create_from_image(img)
		if ResourceSaver.save(tex,"res://%s123.res"%key,ResourceSaver.FLAG_COMPRESS)!=OK:return false
		print("OPTICS baked ",key," ",img.get_size()," mipmaps=",img.get_mipmap_count())
	return true
