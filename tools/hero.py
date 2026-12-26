"""Blender 4.3.2, run from root after preparing MakeHuman assets per docs."""
import bpy as b, os,sys,math,random
from math import sin,cos,pi,exp
from mathutils import Vector,Matrix
sys.path.insert(0,os.path.abspath("tools"))
from anatomy import v,uv,groups,n,np
b.ops.wm.read_factory_settings(use_empty=True)
S=b.context.scene
S.render.engine="CYCLES"
S.cycles.samples=22
S.cycles.use_denoising=False
S.render.resolution_percentage=100
S.view_settings.view_transform='AgX'
S.world=b.data.worlds.new('Studio')
S.world.color=(.16,.19,.23)
rng=np.random.default_rng(51)
def texture(name,col):
 h=128
 y,x=np.indices((h,h))
 grain=rng.normal(0,.085,(h,h))+.077*np.sin(pi*(x+y)/2)*np.where(x%32<16,1,-1)
 ar=np.ones((h,h,4));ar[:,:,:3]=np.clip(np.array(col)*(1+grain[:,:,None]),0,1)
 im=b.data.images.new(name,h,h)
 im.pixels.foreach_set(ar.astype('f').ravel())
 im.filepath_raw='/tmp/'+name+'.png';im.file_format='PNG';im.save()
 return im
def material(name,col,r=.75,metal=0,img=None,nrm=None):
 m=b.data.materials.new(name);m.use_nodes=True;m.use_backface_culling=False
 nodes=m.node_tree.nodes;link=m.node_tree.links.new
 p=nodes['Principled BSDF']
 p.inputs['Base Color'].default_value=(*col,1)
 p.inputs['Roughness'].default_value=r;p.inputs['Metallic'].default_value=metal
 if img:
  q=nodes.new('ShaderNodeTexImage');q.image=img
  link(q.outputs[0],p.inputs['Base Color'])
 if nrm:
  q=nodes.new('ShaderNodeTexImage');q.image=nrm;q.image.colorspace_settings.name='Non-Color'
  normal=nodes.new('ShaderNodeNormalMap');normal.inputs['Strength'].default_value=.45
  link(q.outputs[0],normal.inputs['Color']);link(normal.outputs[0],p.inputs['Normal'])
 return m
def image(name,size):
 im=b.data.images.load('/tmp/young_lightskinned_male_diffuse_Bronze.png' if name=='diffuse' else '/tmp/Aksel_Skin_NRM.png')
 im.scale(size,size)
 im.file_format='JPEG';im.filepath_raw='/tmp/'+name+'.jpg';im.save()
 return b.data.images.load(im.filepath_raw)
skin=material('Aksel',(.5,.3,.2),.53,0,image('diffuse',1536),image('NRM',512))
wool=material('Herringbone',(.08,.07,.06),.88,0,texture('wool',(.225,.227,.238)))
edge=material('Charcoal',(.024,.022,.024),.85)
trim=material('Flannel',(.07,.063,.06),.8)
boot=material('Cordovan',(.05,.024,.021),.32,0,texture('hide',(.23,.14,.106)))
tie=material('Claret',(.135,.014,.017),.58)
shirt=material('Ivory',(.77,.7,.54))
brass=material('Antique',(.4,.25,.107),.32,.68)
black=material('Horn',(.009,.007,.006),.3)
hair=material('Chestnut',(.042,.019,.011),.71)
iris=material('Hazel',(.053,.081,.069),.26)
bone={'Hips':((0,0,.955),None),'Chest':((0,0,1.15),'Hips'),'Head':((0,-.045,1.551),'Chest')}
for side,d in [('L',1),('R',-1)]:
 for name,pos,parent in [('Thigh',(.101,0,.954),'Hips'),('Shin',(.11,-.014,.51),'Thigh'),('Foot',(.116,0,.091),'Shin'),('Arm',(.217,.005,1.454),'Chest'),('Elbow',(.279,.033,1.151),'Arm'),('Hand',(.296,-.032,.898),'Elbow'),('Tail',(.105,0,.961),'Hips')]:
  bone[name+side]=((pos[0]*d,*pos[1:]),parent if parent in ['Chest','Hips'] else parent+side)
b.ops.object.armature_add(enter_editmode=True)
rig=b.context.object;rig.name='Ashford'
eb=rig.data.edit_bones;eb.remove(eb[0])
for name,(p,parent) in bone.items():
 a=eb.new(name);a.head=p;a.tail=Vector(p)+Vector((0,0,.085))
 if parent:a.parent=eb[parent]
b.ops.object.mode_set(mode='OBJECT')
def mix(a,c,t):
 t=max(0,min(1,t));return {a:1-t,c:t}
def trunk(p):
 x,y,z=p
 if z<.97:
  s='L' if x>=0 else 'R'
  t=min(1,(.97-z)/.22)
  f=min(1,max(0,.5+x*4))
  return {'Hips':1-t,'TailL':t*f,'TailR':t*(1-f)}
 return mix('Hips','Chest',(z-1.08)/.24)
def sleeve(p):
 x,y,z=p;s='L' if x>=0 else 'R'
 if z>1.396:return mix('Chest','Arm'+s,(abs(x)-.161)/.094)
 return mix('Elbow'+s,'Arm'+s,(z-1.105)/.11)
def legs(p):
 x,y,z=p;s='L' if x>=0 else 'R'
 if z>.85:return mix('Thigh'+s,'Hips',(z-.85)/.145)
 return mix('Shin'+s,'Thigh'+s,(z-.435)/.15)
parts={}
def mesh(group,mat,verts,faces,weights,tex=None):
 m=b.data.meshes.new(group);m.from_pydata(verts,[],faces);m.update()
 ob=b.data.objects.new(group,m);S.collection.objects.link(ob)
 parts.setdefault(group,[]).append(ob)
 m.materials.append(mat)
 for f in m.polygons:f.use_smooth=True
 uvmap=m.uv_layers.new(name="UVMap")
 for i,l in enumerate(m.loops):
  x,y,z=verts[l.vertex_index]
  uvmap.data[i].uv=tex[i] if tex is not None else ((x+y*.52)*5,z*5+y)
 for i,p in enumerate(verts):
  ws=weights(p) if callable(weights) else {weights:1}
  for k,w in ws.items():
   if w>0:
    g=ob.vertex_groups.get(k) or ob.vertex_groups.new(name=k)
    g.add([i],w,'REPLACE')
 return ob
def rings(group,mat,rows,weights,N=24,warp=None):
 vs=[];fs=[]
 for j,(z,x,y,w,d) in enumerate(rows):
  for i in range(N):
   a=2*pi*i/N;p=(x+w*sin(a),y-d*cos(a),z)
   vs.append(warp(*p,a) if warp else p)
   if j:
    k=(j-1)*N+i;l=(j-1)*N+(i+1)%N
    fs.append((k,l,l+N,k+N))
 fs.append(tuple(reversed(range(N))));fs.append(tuple(range(len(vs)-N,len(vs))))
 return mesh(group,mat,vs,fs,weights)
def jewel(group,m,p,r,w,N=12):
 x,y,z=p;a,d,h=r
 rings(group,m,[(z+h*sin(t),x,y,a*cos(t),d*cos(t)) for t in np.linspace(-1.54,1.54,8)],w,N)
def patch(g,m,pts,w,depth=.005):
 n=len(pts);v=pts+[(x,y+depth,z) for x,y,z in pts];faces=[tuple(range(n)),tuple(reversed(range(n,2*n)))]
 for i in range(n):
  j=(i+1)%n;faces.append((i,j,n+j,n+i))
 ob=mesh(g,m,v,faces,w)
 for f in ob.data.polygons:f.use_smooth=False
def seam(g,m,pts,w,r=.0015):
 verts=[];fs=[]
 for i,p in enumerate(pts):
  t=Vector(pts[min(i+1,len(pts)-1)])-Vector(pts[max(i-1,0)])
  a=t.normalized().orthogonal().normalized();c=t.normalized().cross(a)
  for j in range(6):
   q=pi*j/3;verts.append(tuple(Vector(p)+r*(a*cos(q)+c*sin(q))))
   if i:
    l=(i-1)*6+j;k=(i-1)*6+(j+1)%6;fs.append((l,k,k+6,l+6))
 mesh(g,m,verts,fs,w)
def anatomy(head,d=1):
 verts=[];fs=[];coords=[];mapping={}
 axis=Vector((.06145,-.1326,.1526)).normalized()
 rot=axis.rotation_difference(Vector((.013,-.179,.036)).normalized())
 for face in groups['body']:
  if not all((v[i,1]>1.508 and abs(v[i,0])<.115) if head else (d*v[i,0]>.418 and v[i,2]>.169 and v[i,1]<1.16) for i,t in face):continue
  ids=[]
  for i,t in face:
   if i not in mapping:
    x,y,z=v[i];mapping[i]=len(verts)
    if head:verts.append((x,-z,y))
    else:
     q=rot@Vector((d*x-.50543,y-1.115,z-.21644))
     verts.append((d*(.304+q.x-.023*max(0,-q.y/.17)**3),-.036-q.z,.902+q.y))
   ids.append(mapping[i]);coords.append(uv[t])
  fs.append(ids)
 mesh('Anatomy',skin,verts,fs,'Head' if head else ('HandL' if d==1 else 'HandR'),coords)
anatomy(True)
for d in (-1,1):
 anatomy(False,d)
 x=d*.0301
 jewel('Anatomy',shirt,(x,-.1339,1.6936),(.0143,.0143,.0143),'Head',20)
 jewel('Anatomy',iris,(x,-.1474,1.6935),(.0061,.0011,.0061),'Head',18)
 jewel('Anatomy',black,(x,-.14845,1.6935),(.0027,.00045,.0027),'Head')
 jewel('Anatomy',shirt,(x-.0016,-.14895,1.695),(.0007,.0002,.0007),'Head',8)
 seam('Hair',hair,[(d*x,-y,z) for x,y,z in [(.012,.162,1.709),(.026,.16,1.712),(.04,.153,1.712),(.055,.142,1.707)]],'Head',.0024)
def hairline(x,y,z,a):
 t=(z-1.58)/.24
 return (x,y,z+(.162*max(0,cos(a))**.45+.063*(sin(a)**4))*(1-t))
rings('Hair',hair,[(1.58,0,-.049,.069,.086),(1.63,0,-.05,.081,.108),(1.70,0,-.05,.083,.116),(1.76,0,-.05,.076,.108),(1.803,0,-.05,.045,.073),(1.82,0,-.05,.007,.012)],'Head',48,hairline)
def brim(x,y,z,a):return (x,y,z+.014*sin(a)**2-.011*cos(a))
rings('Fedora',edge,[(1.743,0,-.053,.145,.164),(1.748,0,-.053,.146,.165),(1.751,0,-.053,.091,.119)],'Head',48,brim)
def pinch(x,y,z,a):
 f=max(0,min(1,(z-1.765)*14))
 return (x*(1-.18*f*max(0,cos(a))),y,z-.009*f*cos(2*a))
rings('Fedora',wool,[(1.74,0,-.053,.092,.121),(1.76,0,-.053,.093,.122),(1.82,0,-.053,.088,.116),(1.847,0,-.053,.082,.107),(1.852,0,-.053,.071,.097),(1.835,0,-.051,.053,.08),(1.826,0,-.05,.029,.045)],'Head',40,pinch)
rings('Fedora',black,[(1.752,0,-.053,.094,.123),(1.778,0,-.053,.093,.122)],'Head',40)
def fold(x,y,z,a):
 f=.005*sin(14*a+z*2)+.003*cos(a*8+z*4)+.003*cos(21*a-z)
 f*=1.28 if z<1 else .48
 f+=.007*sin(9*a+z*4)*exp(-((z-1.23)/.17)**2)+.004*cos(z*64+sin(4*a)*3)*exp(-((z-1.13)/.13)**2)
 return (x+sin(a)*f,y-cos(a)*f,z+.006*sin(a*5)*max(0,1-z))
rows=[(.516,.267,.207),(.529,.267,.207),(.614,.251,.197),(.778,.235,.179),(.969,.217,.151),(1.057,.211,.144),(1.129,.187,.134),(1.181,.19,.136),(1.22,.195,.141),(1.296,.215,.154),(1.385,.24,.161),(1.438,.254,.146),(1.478,.241,.124),(1.502,.19,.101),(1.525,.101,.092)]
rings('Overcoat',wool,[(z,0,-.008,w,h) for z,w,h in rows],trunk,48,fold)
rings('Overcoat',edge,[(1.471,0,-.032,.133,.119),(1.534,0,-.033,.114,.11),(1.554,0,-.032,.099,.098)],'Chest',32)
rings('Overcoat',shirt,[(1.51,0,-.039,.094,.092),(1.562,0,-.04,.081,.083)],'Chest')
patch('Overcoat',shirt,[(-.076,-.155,1.515),(0,-.183,1.317),(.076,-.155,1.515)],'Chest')
patch('Overcoat',tie,[(-.019,-.16,1.502),(-.029,-.183,1.336),(0,-.188,1.291),(.026,-.183,1.336),(.018,-.16,1.502)],'Chest')
jewel('Overcoat',tie,(0,-.168,1.502),(.024,.016,.027),'Chest')
rings('Overcoat',edge,[(1.107,0,-.009,.202,.143),(1.153,0,-.009,.199,.143)],trunk,44)
seam('Overcoat',edge,[(0,h-.006,z) for z,w,h in rows],trunk,.0025)
seam('Overcoat',black,[(0,.202,.52),(0,.184,.653),(0,.169,.79)],trunk,.006)
for d in (-1,1):
 side='L' if d>0 else 'R'
 patch('Overcoat',trim,[(d*x,-y,z) for x,y,z in [(.068,.13,1.544),(.171,.106,1.459),(.123,.148,1.444),(.164,.138,1.418),(.002,.166,1.22),(.029,.175,1.4)]],trunk)
 seam('Overcoat',edge,[(d*.011,-.168,1.23),(d*.164,-.139,1.418),(d*.124,-.151,1.444)],trunk,.003)
 seam('Overcoat',edge,[(d*.039,.093,1.496),(d*.132,.099,1.432),(d*.21,.072,1.35)],trunk,.003)
 for z,y in [(1.293,.16),(1.2,.144),(1.133,.148),(1.022,.15),(.916,.162)]:
  jewel('Overcoat',black,(d*.054,-y,z),(.014,.007,.014),trunk)
  jewel('Overcoat',brass,(d*.054,-y-.006,z),(.004,.002,.004),trunk,8)
 jewel('Overcoat',black,(d*.083,.127,1.13),(.014,.007,.014),trunk)
 patch('Overcoat',edge,[(d*x,-y,z) for x,y,z in [(.108,.149,.93),(.18,.106,1.037),(.199,.088,1.018),(.127,.141,.897)]],trunk)
 def wrinkle(x,y,z,a):
  amp=.004*sin(13*a+5*z)+.011*exp(-((z-1.154)/.082)**2)*cos(128*z+sin(a)*2)
  return (x+sin(a)*amp,y-cos(a)*amp,z)
 rings('Overcoat',wool,[(z,d*x,y,w,h) for z,x,y,w,h in [(.883,.295,-.032,.062,.059),(.907,.294,-.031,.062,.061),(.979,.292,-.019,.063,.066),(1.068,.286,.008,.072,.077),(1.12,.28,.022,.069,.075),(1.143,.28,.03,.075,.08),(1.16,.278,.031,.072,.077),(1.18,.276,.03,.078,.081),(1.213,.273,.027,.077,.081),(1.32,.25,.009,.083,.089),(1.402,.227,.005,.087,.094),(1.456,.219,0,.073,.079),(1.485,.208,0,.051,.056),(1.494,.203,0,.021,.028)]],sleeve,24,wrinkle)
 rings('Overcoat',edge,[(.912,.295*d,-.029,.066,.064),(.938,.295*d,-.027,.065,.064)],sleeve)
 jewel('Overcoat',black,(.359*d,-.029,.925),(.004,.011,.011),sleeve)
 rings('Trousers',trim,[(z,x*d,y,w,h) for z,x,y,w,h in [(.119,.116,0,.084,.085),(.141,.116,0,.083,.09),(.16,.116,0,.079,.084),(.177,.116,0,.082,.092),(.21,.117,0,.074,.078),(.32,.115,0,.077,.082),(.44,.11,-.008,.076,.081),(.483,.11,-.015,.079,.086),(.51,.11,-.017,.084,.091),(.55,.11,-.012,.077,.087),(.633,.108,0,.087,.095),(.74,.105,0,.097,.106),(.923,.101,0,.102,.116),(.997,.1,0,.101,.111)]],legs,24,wrinkle)
 foot='Foot'+side
 rings('Boots',black,[(.002,d*.116,-.068,.069,.157),(.025,d*.116,-.068,.071,.157),(.033,d*.116,-.068,.07,.156)],foot)
 rings('Boots',boot,[(.026,d*.116,-.068,.068,.154),(.056,d*.116,-.068,.068,.15),(.071,d*.116,-.058,.064,.136),(.088,d*.116,-.03,.062,.105),(.109,d*.116,-.01,.058,.081),(.158,d*.116,0,.058,.07)],foot)
 for j in range(4):
  seam('Boots',black,[(d*.116+i*.027,-.13+.012*j+.008*abs(i),.091+j*.008) for i in [-1,0,1]],foot,.002)
for d in (-1,1):
 seam('Overcoat',edge,[(d*.147,.115,.52),(d*.15,.124,.77),(d*.142,.106,1.05),(d*.14,.103,1.12)],trunk,.002)
 patch('Overcoat',trim,[(d*x,y,z) for x,y,z in [(.008,.144,1.152),(.125,.111,1.152),(.127,.108,1.108),(.006,.142,1.106)]],trunk)
 for i in range(23):
  a=1.48+i*.077
  seam('Hair',hair,[(d*(.081+.001*sin(i))*sin(a),-.05+.108*abs(cos(a)),1.71), (d*.08*sin(a),-.05+.107*abs(cos(a)),1.68), (d*.073*sin(a),-.05+.097*abs(cos(a)),1.62+.043*sin(a)**2)],'Head',.0018)
for name,obs in parts.items():
 b.ops.object.select_all(action='DESELECT')
 for ob in obs:ob.select_set(True)
 b.context.view_layer.objects.active=obs[0]
 if len(obs)>1:b.ops.object.join()
 o=obs[0];o.name=name;o.parent=rig
 mod=o.modifiers.new("Skin","ARMATURE");mod.object=rig
 print(name,len(o.data.vertices),sum(len(f.vertices)-2 for f in o.data.polygons))
b.ops.export_scene.gltf(filepath=os.path.abspath('hero/Arthur.glb'),export_format='GLB',export_animations=False,export_image_format='AUTO',export_apply=False)
b.ops.object.camera_add()
cam=b.context.object;S.camera=cam;cam.data.type='ORTHO'
def point(ob,pos,aim):
 ob.location=pos;ob.rotation_euler=(Vector(aim)-Vector(pos)).to_track_quat('-Z','Y').to_euler()
for pos,power,size,col in [((-2,-3,3),245,2,(1,.82,.62)),((2,2,2.4),335,1.7,(.64,.76,1)),((2,-2,1.5),105,1.6,(.75,.85,1))]:
 b.ops.object.light_add(type='AREA');lamp=b.context.object;lamp.data.energy=power;lamp.data.size=size;lamp.data.color=col;point(lamp,pos,(0,0,1.2))
for name,p in [('face',(.49,-1.7,1.68)),('front',(0,-4,1.07)),('back',(0,4,1.05)),('side',(4,-.01,1.05))]:
 face=name=='face';S.render.resolution_x=540 if face else 420;S.render.resolution_y=590 if face else 810
 cam.data.ortho_scale=.395 if face else 2.01
 point(cam,p,(0,-.05,1.68) if face else (0,0,.93))
 S.render.filepath='/tmp/'+name+'.png';b.ops.render.render(write_still=True)
