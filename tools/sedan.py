"""Blender 4.3: loft a postwar four-door saloon in metres, nose along +Y."""
import bpy, math, sys
drive='--drive' in sys.argv
group='Body'
groups={}
centres={'Body':(0,0,0),'DoorL':(-.846,.81,0),'DoorR':(.846,.81,0),'Steering':(-.356,.514,1.04)}

from math import sin,cos,pi
bpy.ops.wm.read_factory_settings(use_empty=True)
mats=[]
for name,h,metal,rough in [('Oxide','642732',.45,.31),('Nickel','b5b4ac',.74,.22),('Rubber','181921',0,.86),('Glass','354452',.32,.19),('Ivory','ece0c7',0,.51),('Tail','a92218',.1,.27),('Snow','c4d2e3',0,.85)]:
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=[(v/255)**2.2 for v in bytes.fromhex(h)]+[1]
    p.inputs['Metallic'].default_value=metal
    p.inputs['Roughness'].default_value=rough
    mats.append(m)
def mesh(v,f,mat):
    data=bpy.data.meshes.new('coach')
    data.from_pydata(v,[],f)
    data.materials.append(mats[mat])
    ob=bpy.data.objects.new('coach',data)
    bpy.context.collection.objects.link(ob)
    groups.setdefault(group,[]).append(ob)
    for p in data.polygons:p.use_smooth=True
def loft(rows,mat,x=0,k=.55,n=20):
    if not drive and n==20:n=16
    def power(a):return math.copysign(abs(a)**k,a)
    v=[(x+w*power(cos(i*2*pi/n)),y,z+h*power(sin(i*2*pi/n))) for y,w,z,h in rows for i in range(n)]
    f=[(j+i,j+i+n,j+(i+1)%n+n,j+(i+1)%n) for j in range(0,len(v)-n,n) for i in range(n)]
    mesh(v,f+[list(range(n)),list(reversed(range(len(v)-n,len(v))))],mat)
def rod(a,b,r,mat,r2=None,n=12):
    if not drive:
        n=20 if n==28 else (16 if n==24 else (6 if r<.035 else min(n,10)))
    from mathutils import Vector
    a,b=Vector(a),Vector(b)
    q=(b-a).to_track_quat('Z','Y')
    v=[p+q@Vector((s*cos(i*2*pi/n),s*sin(i*2*pi/n),0)) for p,s in [(a,r),(b,r2 or r)] for i in range(n)]
    mesh(v,[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]+[list(reversed(range(n))),list(range(n,n*2))],mat)
loft([(-2.39,.62,.65,.19),(-2.24,.81,.69,.32),(-1.65,.85,.71,.39),(-1,.855,.7,.41),(.83,.85,.69,.41),(1.85,.78,.7,.36),(2.23,.69,.69,.29),(2.32,.55,.68,.22)],0)
loft([(-1.73,.63,1.01,.07),(-1.17,.745,1.2,.3),(-.78,.76,1.26,.33),(.51,.76,1.26,.33),(1.03,.69,1.04,.08)],3,k=.38)
loft([(-1.39,.416,1.32,.031),(-1.215,.622,1.41,.054),(-.87,.701,1.507,.079),(-.57,.711,1.545,.092),(-.01,.703,1.554,.086),(.39,.687,1.518,.067),(.61,.63,1.469,.04)],0)
loft([(-1.06,.31,1.525,.015),(-.81,.549,1.567,.054),(-.55,.64,1.591,.063),(-.08,.634,1.599,.064),(.25,.59,1.586,.039),(.461,.39,1.552,.016)],6)
loft([(.95,.56,1.06,.04),(1.23,.59,1.075,.061),(2.08,.38,1.023,.024)],6)
for s in [-1,1]:
    for y in [-1.52,1.52]:
        loft([(y+t,w,.671,h) for t,w,h in [(-.84,.09,.16),(-.53,.225,.29),(0,.243,.37),(.53,.225,.32),(.78,.13,.2)]],0,s*.71,.78)
        if drive:
            group=('Front' if y>0 else 'Rear')+('L' if s<0 else 'R')
            centres[group]=(s*.86,y,.37)
        for x,t,r,m in [(.74,.228,.366,2),(.969,.009,.265,4),(.98,.016,.208,2),(.999,.048,.179,1)]:
            rod((x*s,y,.37),((x+t)*s,y,.37),r,m,r*.87 if m==1 else r,28)
        if drive:
            for j in range(5):
                a=j*2*pi/5
                rod((1.039*s,y+.114*cos(a),.37+.114*sin(a)),(1.054*s,y+.114*cos(a),.37+.114*sin(a)),.017,2,n=8)
            group='Body'
    for y,d in [(-1.5,.4),(-.29,0),(1.01,-.43)]:
        rod((s*.757,y,1.005),(s*.673,y+d,1.48),.048,0)
    for z in [.355,1.018]:
        rod((s*.847,-1.7,z),(s*.847,1.74,z),.024,1)
    for y in [-1.09,-.17]:
        if drive and y>-.2:group='DoorL' if s<0 else 'DoorR'
        rod((s*.868,y,.934),(s*.868,y+.161,.934),.021,1)
    if drive:
        # Framed front doors with a raised sill and separate trim.
        loft([(-.275,.035,.707,.291),(-.21,.065,.713,.306),(.68,.065,.715,.305),(.81,.028,.71,.29)],0,.838*s,.34)
        for z in [.41,1.014]:
            rod((.904*s,-.26,z),(.904*s,.796,z),.015,1)
        for y,dy in [(-.261,0),(.795,-.29)]:
            rod((.82*s,y,1.012),(.682*s,y+dy,1.485),.021,1)
        rod((.681*s,-.26,1.484),(.681*s,.505,1.484),.026,0)
        rod((.88*s,.61,1.044),(1.003*s,.63,1.174),.017,1)
        rod((1.005*s,.59,1.18),(1.005*s,.659,1.18),.083,1,n=20)
        rod((.899*s,-.16,.933),(.932*s,.012,.933),.018,1)
        group='Body'
    for y,m in [(2.375,4),(-2.385,5)]:
        rod((s*.679,y*.92,.762),(s*.679,y,.762),.171,1)
        rod((s*.679,y,.762),(s*.679,y*1.019,.762),.144,m,.105)
    rod((-.843,2.369*s,.421),(.843,2.369*s,.421),.082,1)
    rod((.42*s,2.399,.32),(.42*s,2.399,.59),.051,1)
# Split rear light, rain gutters, pressed deck lid and chrome guards.
for s in (-1,1):
    for a,c in zip([(-1.68,.54,1.074),(-1.18,.68,1.418),(-.83,.711,1.489),(.38,.682,1.487)], [(-1.18,.68,1.418),(-.83,.711,1.489),(.38,.682,1.487),(.98,.737,1.056)]):
        rod((s*a[1],a[0],a[2]),(s*c[1],c[0],c[2]),.017,1,n=7)
    rod((s*.74,-1.59,1.053),(s*.738,.924,1.061),.018,1,n=7)
    rod((s*.479,-2.389,.69),(s*.492,-2.433,.692),.028,1,n=9)
    rod((s*.494,-2.433,.692),(0,-2.433,.703),.017,1,n=8)
    rod((s*.496,-2.29,.336),(s*.49,-2.482,.53),.051,1,n=8)
    rod((s*.678,-2.369,.762),(s*.678,-2.402,.762),.153,1,n=24)
    for z in [.74,.787]:
        rod((s*.57,-2.422,z),(s*.787,-2.422,z),.008,1,n=6)
    if drive:
        rod((s*.481,1.052,1.14),(s*.13,1.01,1.089),.012,2,n=6)
rod((0,-1.786,1.039),(0,-1.296,1.402),.017,1,n=8)
loft([(-2.405,.288,.692,.119),(-2.21,.513,.775,.179),(-1.842,.578,.886,.195),(-1.619,.501,.955,.115)],0,k=.47)
rod((0,-2.426,.71),(0,-2.469,.71),.064,1,n=12)
rod((0,-2.469,.71),(0,-2.476,.71),.038,5,n=12)
for i in range(6):
    rod((-.517,2.321,.5+i*.064),(.517,2.321,.5+i*.064),.019,1)
rod((0,.584,1.495),(0,1.072,1.054),.019,1)
if drive:
    # Leather bench, stitched backrests and dashboard.
    for y in [-.98,-.19]:
        loft([(y-.1,.61,.985,.18),(y,.63,1.007,.205),(y+.056,.6,.99,.17)],2,k=.51)
        for i in range(-5,6):
            rod((.102*i,y+.051,.91),(.102*i,y+.051,1.155),.009,0)
    loft([(.51,.68,1.064,.064),(.67,.698,1.095,.071),(.84,.631,1.064,.04)],2)
    rod((-.356,.824,.91),(-.356,.514,1.04),.035,1)
    group='Interior'
    # Welted leather, lower dashboard, ashtray, chrome radio knobs, windshield surround.
    for y in [-.98,-.19]:
        loft([(y-.04,.64,.79,.05),(y+.04,.67,.785,.074),(y+.43,.64,.773,.062)],2,k=.47)
        for j in range(-6,7):
            rod((.095*j,y+.06,.84),(.095*j,y+.38,.837),.005,0,n=6)
        rod((-.58,y-.007,1.203),(.58,y-.007,1.203),.009,0,n=8)
    for z in [1.046,1.259]:
        rod((-.642,.643,z),(.642,.643,z),.009,1)
    for x in [-.095,.118]:
        rod((x,.644,1.081),(x,.602,1.081),.017,1,n=18)
        rod((x,.603,1.081),(x,.591,1.081),.014,2,n=18)
    for d in [-1,1]:
        rod((d*.69,.51,1.481),(d*.754,.96,1.037),.037,2)
        rod((d*.78,.61,1.046),(d*.79,-.79,1.046),.022,1)
        rod((d*.73,.45,1.477),(d*.69,-.61,1.468),.023,2)
    # A separate interior shell keeps the exterior's closed hull out of the driver's view.
    loft([(.65,.665,1.052,.085),(.77,.71,1.063,.093),(.93,.69,1.056,.059)],2,k=.45)
    loft([(.86,.738,1.041,.033),(1.21,.699,1.072,.053),(1.98,.609,1.006,.045),(2.29,.49,.93,.018)],0)
    loft([(.98,.59,1.103,.012),(1.26,.604,1.121,.017),(2.05,.48,1.056,.012)],6)
    rod((0,.975,1.134),(0,2.139,1.066),.01,1)
    rod((0,.503,1.548),(0,.96,1.102),.014,1)
    rod((-.71,.51,1.562),(.71,.51,1.562),.038,2)
    for d in [-1,1]:
        rod((d*.69,.51,1.481),(d*.675,.51,1.566),.035,2)
        rod((d*.72,.973,1.11),(d*.81,2.067,1.006),.075,0)
    centres[group]=(0,0,0)
    group='Steering'
    def circle(angle):
        return (-.356+.18*cos(angle),.514+.055*sin(angle),1.04+.171*sin(angle))
    for j in range(32):
        rod(circle(j*pi/16),circle((j+1)*pi/16),.014,2,n=8)
    for j in [0,pi,-pi/2]:
        rod(centres[group],circle(j),.012,1)
    group='Body'
    for x in [-.42,.42]:
        rod((x,-2.39,.51),(x,-2.424,.51),.066,4)
    for z in [.46,.64]:
        rod((-.23,-2.389,z),(.23,-2.389,z),.012,1)
    rod((-.22,-2.384,.55),(.22,-2.384,.55),.085,2,n=8)
    for key,parts in groups.items():
        bpy.ops.object.select_all(action='DESELECT')
        for part in parts:part.select_set(True)
        bpy.context.view_layer.objects.active=parts[0]
        bpy.ops.object.join()
        ob=parts[0]
        ob.name=key
        bpy.context.scene.cursor.location=centres[key]
        bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    for o in bpy.context.scene.objects: o.select_set(True)
else:
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active=bpy.context.selected_objects[0]
    bpy.ops.object.join()
bpy.ops.export_scene.gltf(filepath='Ashford48.glb' if drive else 'sedan.glb',export_yup=True,export_animations=False)
