"""Blender 4.3. Original furnishings in metres. Coordinates use Godot axes."""
import bpy as b, math, random
from math import sin,cos,pi
b.ops.wm.read_factory_settings(use_empty=True)
random.seed(51)
mats={}
V=[]; F=[]; M=[]
def emit(vertices,faces,m):
    n=len(V)
    V.extend((x,-z,y) for x,y,z in vertices)
    F.extend(tuple(i+n for i in f) for f in faces)
    M.extend([m]*len(faces))
def box(x,y,z,w,h,d,m):
    emit([(x+i*w/2,y+j*h/2,z+k*d/2) for j in [-1,1] for k in [-1,1] for i in [-1,1]],
      [(0,1,3,2),(4,6,7,5),(2,3,7,6),(0,4,5,1),(1,5,7,3),(0,2,6,4)],m)
def lathe(x,y,z,rings,m,n=16,aspect=1):
    v=[(x+r*cos(a*2*pi/n),y+t,z+aspect*r*sin(a*2*pi/n)) for t,r in rings for a in range(n)]
    f=[(i+j,i+j+n,i+(j+1)%n+n,i+(j+1)%n) for i in range(0,len(v)-n,n) for j in range(n)]
    emit(v,f+[tuple(range(n)),tuple(reversed(range(len(v)-n,len(v))))],m)
def cyl(x,y,z,r,h,m,n=14):
    lathe(x,y,z,[(0,r),(h,r)],m,n)
def export(name):
    mesh=b.data.meshes.new(name)
    mesh.from_pydata(V,[],F)
    keys=sorted(set(M))
    for k in keys:
        if k not in mats:
            m=b.data.materials.new(k)
            m.use_nodes=True
            node=m.node_tree.nodes.get('Principled BSDF')
            node.inputs['Base Color'].default_value=[(v/255.)**2.2 for v in bytes.fromhex(k)]+[1]
            node.inputs['Roughness'].default_value=.73
            mats[k]=m
        mesh.materials.append(mats[k])
    for p,m in zip(mesh.polygons,M):p.material_index=keys.index(m)
    ob=b.data.objects.new(name,mesh)
    b.context.collection.objects.link(ob)
    b.context.view_layer.objects.active=ob
    ob.select_set(True)
    bev=ob.modifiers.new('Edges','BEVEL')
    bev.segments=2
    bev.use_clamp_overlap=False
    bev.angle_limit=.73
    bev.width=.004
    b.ops.export_scene.gltf(filepath=name+'.glb',export_yup=True,use_selection=True,export_animations=False)
    ob.select_set(False)
    V.clear(); F.clear(); M.clear()
oak='76462e'; dark='452c24'; trim='bb8653'; gold='dba558'; cream='ebd3a3'; red='883833'; green='24544b'; glow='ffcb74'; black='262329'; blue='8298af'
def panels(x,y,z,w,h,num,m=oak):
    box(x,y,z,w,h,.06,m)
    for i in range(num):
        a=x-w/2+w*(i+.5)/num
        box(a,y,z+.04,w/num-.052,h-.09,.038,dark)
        box(a,y,z+.064,w/num-.086,h-.132,.025,m)
def table(x,z,w,d,h):
    for i in [-1,1]:
        for j in [-1,1]:
            lathe(x+i*(w/2-.09),0,z+j*(d/2-.09),[(0,.04),(.06,.046),(.09,.03),(h*.64,.049),(h*.74,.035),(h*.81,.066),(h,.05)],dark,10)
    box(x,h-.087,z,w-.114,.132,d-.112,oak)
    box(x,h,z,w,.06,d,trim)
def lamp(x,y,z):
    lathe(x,y,z,[(0,.113),(.04,.12),(.06,.061),(.13,.04),(.23,.075),(.32,.021),(.43,.016)],gold)
    lathe(x,y,z,[(.34,.213),(.57,.118)],glow,22)
    cyl(x,y+.329,z,.217,.015,red,22)
def bottle(x,y,z,m):
    lathe(x,y,z,[(0,.056),(.168,.056),(.211,.025),(.28,.023)],m,10)
    cyl(x,y+.048,z,.059,.079,cream,10)
    cyl(x,y+.271,z,.026,.02,gold,10)
def shell(shop):
    wall='b1c2a2' if shop else 'c19f71'
    box(0,-.074,0,10,.12,8,dark)
    for i in range(32):
        for j in range(4):
            box(j*2.5-3.75,-.023,i*.25-3.875,2.496,.046,.246,random.choice([oak,trim,'975e38']))
    box(0,3.24,0,10,.08,8,cream)
    for i in [-1,1]:
        for y,h,m,t in [(1.6,3.2,wall,.09),(.53,1.06,green if shop else dark,.135),(1.05,.075,trim,.18),(.099,.19,oak,.185),(3.1,.16,cream,.19),(3,.044,trim,.23)]:
            box(0,y,i*4,10,h,t,m);box(i*5,y,0,t,h,8,m)
        for k in range(15):
            box((k-7)*.65,.58,i*3.92,.045,.94,.037,oak)
            box(i*4.92,.58,(k-7)*.52,.04,.94,.04,oak)
    box(0,1.19,3.89,1.53,2.38,.16,trim)
    box(0,1.15,3.77,1.31,2.3,.12,green)
    for x in [-.29,.29]:
        for y in [.62,1.69]:
            box(x,y,3.69,.5,.94,.056,dark)
            box(x,y,3.65,.43,.86,.036,green)
    box(.48,1.05,3.61,.086,.25,.046,gold)
    cyl(.48,.99,3.55,.058,.099,gold)
    for x in [-3.28,3.28]:
        box(x,1.82,-3.885,2.21,2.17,.145,dark)
        box(x,1.82,-3.796,2.06,2,.044,blue)
        for j in range(7):
            a=x-.85+.28*j
            h=random.uniform(.35,1.25)
            box(a,.85+h/2,-3.76,.28,h,.024,black)
            for k in range(int(h/.22)):
                if random.random()>.3:box(a,.97+k*.22,-3.74,.083,.101,.016,glow)
        for j in [-1,0,1]:
            box(x+j,1.83,-3.696,.052,2.04,.086,cream)
            box(x,1.83+j*.96,-3.696,2.04,.052,.086,cream)
        box(x,.81,-3.61,2.35,.098,.39,cream)
        for s in [-1,1]:
            for j in range(6):
                lathe(x+s*(1.12-.065*j),.18,-3.47,[(0,.084),(.81,.057),(2.72,.079)],red,8)
        box(x,2.84,-3.4,2.55,.27,.15,red)
        box(x,2.72,-3.312,2.55,.022,.018,gold)
    for x in [-2,2]:
        cyl(x,2.83,0,.022,.37,gold)
        lathe(x,2.55,0,[(0,.061),(.064,.234),(.19,.328),(.23,.308)],glow,24)
        cyl(x,2.76,0,.338,.046,gold,24)
shell(False)
# Double bed, rails, buttoned headboard, bolsters and striped wool cover.
x=-3.28
box(x,.32,-1.86,2.09,.38,2.44,dark)
box(x,.594,-1.86,2.04,.234,2.43,cream)
panels(x,.77,-3.12,2.24,1.18,3)
for i in [-1,1]:
    box(x+i*.49,.766,-2.671,.895,.186,.52,cream)
    for z in [-3.09,-.63]:
        cyl(x+i*1.076,0,z,.063,1.49 if z<-1 else .82,oak)
        cyl(x+i*1.076,1.49 if z<-1 else .82,z,.082,.061,gold)
box(x,.682,-1.45,2.17,.22,1.82,green)
for j in range(6):box(x,.798,-.86-.048*j,2.15,.016,.024,cream if j%2 else red)
box(x,.824,-2.195,2.18,.084,.257,cream)
table(-1.68,-2.81,.75,.66,.69);lamp(-1.68,.73,-2.81)
# Armoire and fluted crown.
box(-3.42,1.203,3.37,2.08,2.33,.79,oak)
for i in [-1,1]:
    box(-3.42+i*.501,1.23,2.957,.933,2.14,.055,dark)
    box(-3.42+i*.501,1.23,2.91,.854,2.03,.05,oak)
    cyl(-3.42+i*.113,1.05,2.83,.032,.24,gold)
box(-3.42,2.4,3.37,2.21,.16,.9,trim)
# Walnut console radio.
table(.03,-3.32,1.98,.812,.817)
box(0,1.17,-3.264,1.22,.642,.49,oak)
box(0,1.18,-3,1.12,.525,.068,black)
for i in range(12):box(-.49+i*.043,1.18,-2.952,.018,.438,.03,trim)
box(.266,1.278,-2.937,.407,.124,.03,glow)
for i in range(10):box(.09+.039*i,1.28,-2.917,.006,.064,.016,black)
for i in [.134,.385]:cyl(i,1.035,-2.908,.061,.092,gold)
for i,m in enumerate([red,trim,green]):box(0,.01+i*.006,.34,3.48-.171*i,.014,3.85-.171*i,m)
for j in range(13):
    for s in [-1,1]:cyl(1.38*s,.032,-1.142+j*.25,.072,.006,trim,4)
# Galley and dining table.
box(3.21,.471,-3.014,2.91,.903,.9,green)
panels(3.21,.462,-2.547,2.84,.841,4,green)
box(3.21,.957,-3.014,3.05,.096,1.02,cream)
for j in range(4):cyl(3.91+.41*(j%2),1.01,-3.224+.407*(j//2),.164,.036,black)
for j in range(3):bottle(2.07+.165*j,1.01,-3.087,green)
lathe(3.908,1.046,-3.167,[(0,.145),(.17,.145),(.19,.164),(.212,.04)],red)
table(3.29,.212,2.06,1.24,.79);lamp(3.928,.83,.183)
for z in [-.79,1.23]:
    table(3.075,z,.58,.52,.45)
    for j in range(5):box(2.85+.11*j,.757,z+(.25 if z>0 else -.25),.05,.644,.04,oak)
    box(3.075,1.073,z+(.25 if z>0 else -.25),.59,.131,.054,dark)
cyl(3,.83,.21,.23,.023,cream)
for j in range(4):cyl(2.89+.144*(j%2),.858,.14+.156*(j//2),.068,.064,red,10)
# Record sleeves, stacked books, period receiver cabinet and framed keepsakes.
for j in range(10):
    h=.291+.024*cos(j*2.7)
    box(-.891+j*.022,.86+h/2,-3.22,.021,h,.27,[red,green,dark,cream][j%4])
for j in range(4):
    box(.787,.881+j*.046,-3.18,.27,.046,.2,[green,red,dark,cream][j])
    box(.787,.881+j*.046,-3.077,.252,.029,.012,cream)
for a,y,w,h in [(-.09,2.29,1.3,.848),(-1.22,2.05,.48,.68),(1.24,2.38,.67,.52)]:
    for j,c in enumerate([dark,trim,gold,cream,black]):
        box(a,y,-3.899+.024*j,w-.051*j,h-.051*j,.033,c)
# Kitchen shelves, china, tins and a towel rail.
for j in range(2):
    y=1.61+j*.425
    box(4.677,y,.04,.47,.058,2.01,oak)
    for k in range(7):
        z=-.778+.251*k
        if k<4:
            cyl(4.642,y+.03,z,.093,.231,green if j else red)
            cyl(4.642,y+.081,z,.095,.117,cream)
            cyl(4.642,y+.249,z,.098,.029,gold)
        else:
            for n in range(2+k%3):
                lathe(4.64,y+.036+n*.044,z,[(0,.063),(.028,.114),(.04,.113)],cream)
for z in [-.76,.76]:
    box(4.824,1.8,z,.105,1.37,.103,dark)
for x,z in [(3.313,.454),(3.262,-.14)]:
    cyl(x,.831,z,.103,.015,cream)
    lathe(x,.847,z,[(0,.044),(.082,.069),(.103,.07)],cream)
    cyl(x,.951,z,.056,.005,dark)
    box(x+.078,.899,z,.044,.055,.018,cream)
box(2.927,.85,-.216,.594,.024,.288,red)
for k in range(4):
    box(2.915,.866+k*.012,-.207,.55-.031*k,.012,.247,cream)
for z in [-2.87,-2.61]:
    box(-1.46,.75,z,.193,.041,.203,green)
# Bed-end turned spindle rail.
for j in range(13):
    lathe(-4.207+j*.154,0,-.52,[(.24,.024),(.35,.03),(.49,.019),(.61,.037),(.7,.02),(.805,.029)],oak,8)
box(-3.28,.815,-.52,2.13,.067,.093,trim)
export('Flat')
shell(True)
# Enamel bread counter with walnut trim and brass rails.
box(0,.52,-.72,6.83,1.04,.974,green)
panels(0,.52,-.222,6.74,.92,9,green)
box(0,1.063,-.72,6.95,.104,1.112,cream)
box(0,1.04,-.149,6.95,.033,.036,gold)
for row in range(4):
    box(0,.614+row*.48,-3.329,3.78,.086,.635,oak)
    for j in range(17):
        x=-1.64+.205*j
        y=.66+row*.48
        if (row+j//4)%3==0:
            box(x,y+.164,-3.226,.184,.324,.192,trim)
            box(x,y+.187,-3.125,.141,.156,.016,cream)
            box(x,y+.183,-3.112,.081,.035,.014,red)
        elif (row+j//4)%3==1:
            cyl(x,y,-3.217,.089,.235,red if j%3 else green,10)
            cyl(x,y+.22,-3.217,.091,.022,gold,10)
        else:bottle(x,y,-3.225,[green,red,oak][row%3])
for edge in [-1,1]:
    box(edge*1.76,1.426,-3.623,.087,1.943,.096,oak)
    box(edge*1.76,2.364,-3.623,.143,.122,.15,gold)
box(0,2.46,-3.637,3.83,.12,.19,dark)
for j in range(9):box(j*.432-1.727,2.373,-3.606,.096,.073,.118,trim)
for x in [-1.936,1.936]:box(x,1.176,-3.33,.116,2.34,.658,dark)
for x in [-2.62,-1.31,1.31,2.62]:
    box(x,1.141,-.71,1.18,.051,.837,dark)
    for k in range(9):
        if abs(x)>2 and k>=3:continue
        a=x-.367+.365*(k%3);z=-.97+.267*(k//3)
        if abs(x)>2:
            lathe(a,1.171,-.72,[(0,.126),(.065,.15),(.137,.099),(.179,.033)],'b26932',12,2.33)
            for g in range(5):box(a,1.327-.008*(g-2)**2,-.92+.094*g,.15,.019,.022,trim)
            continue
        lathe(a,1.171,z,[(0,.143),(.054,.167),(.105,.127),(.135,.059)],trim if x<0 else 'df9746',10,.68)
        for g in [-1,0,1]:box(a+.067*g,1.294,z,.021,.014,.078,cream)
box(-.26,1.19,-.681,.664,.15,.61,dark)
box(-.26,1.398,-.828,.533,.332,.303,black)
box(-.26,1.459,-.662,.402,.102,.018,glow)
for j in range(12):cyl(-.459+.078*(j%6),1.274,-.579+(j//6)*.079,.027,.049,gold,8)
export('Bakery')
