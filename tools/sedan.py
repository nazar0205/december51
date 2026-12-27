"""Blender 4.3: loft a postwar four-door saloon in metres, nose along +Y."""
import bpy, math, sys
drive='--drive' in sys.argv
group='Body'
groups={}
centres={'Body':(0,0,0),'DoorL':(-.846,.81,0),'DoorR':(.846,.81,0),'Steering':(-.356,.514,1.04)}

from math import sin,cos,pi
bpy.ops.wm.read_factory_settings(use_empty=True)
mats=[]
for name,h,metal,rough in [('Oxide','642732',.45,.31),('Nickel','b5b4ac',.74,.22),('Rubber','181921',0,.86),('Leather','874833',0,.57),('Ivory','ece0c7',0,.51),('Tail','a92218',.1,.27),('Snow','c4d2e3',0,.85),('Rider','352f2b',0,.7)]:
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
# Cabin is open from the floor to the headliner. Glass follows the
# window openings in glazing92.gd so rendering and hit tests share vertices.
loft([(-2.39,.62,.65,.19),(-2.24,.81,.69,.32),(-1.65,.85,.71,.39),(-1.43,.843,.709,.36)],0)
loft([(.92,.846,.7,.386),(1.2,.846,.7,.398),(1.85,.78,.7,.36),(2.23,.69,.69,.29),(2.32,.55,.68,.22)],0)
loft([(-1.49,.807,.432,.084),(.99,.805,.432,.084)],2,k=.27)
for side in [-1,1]:
    def panel(y0,y1):
        loft([(y0,.085,.75,.301),(y1,.084,.75,.301)],0,.762*side,k=.27,n=12)
        rod((side*.763,y0,1.05),(side*.763,y1,1.05),.022,1,n=8)
        rod((side*.682,y0,.916),(side*.682,y1,.916),.023,3,n=8)
        rod((side*.655,y0+.2,.892),(side*.655,y0+.38,.892),.016,1,n=8)
    panel(-1.46,-.286)
    if not drive:panel(-.286,.948)
    else:
        group='DoorL' if side<0 else 'DoorR'
        panel(-.286,.886)
        group='Body'
    rod((side*.756,-.287,1.04),(side*.681,-.287,1.494),.04,0)
    rod((side*.672,-1.088,1.461),(side*.674,.533,1.475),.04,0)
    rod((side*.654,-1.095,1.438),(side*.735,-1.529,1.056),.046,0)
    rod((side*.666,.552,1.47),(side*.747,1.003,1.046),.041,0)
    # Rain channels and chrome stone guards.
    for y in [-1.52,1.52]:
        def hem(t):return (side*.954,y+.402*cos(t),.368+.4*sin(t))
        for j in range(10):
            rod(hem(j*pi/10),hem((j+1)*pi/10),.011,1,n=5)
rod((-.74,-1.527,1.054),(.74,-1.527,1.054),.038,0)
rod((-.745,1.,1.074),(.745,1.,1.074),.036,0)
rod((-.65,-1.101,1.427),(.65,-1.101,1.427),.041,0)
rod((-.67,.545,1.477),(.67,.545,1.477),.046,0)
loft([(-1.131,.516,1.45,.026),(-1.066,.645,1.456,.047),(-.87,.701,1.507,.079),(-.57,.711,1.545,.092),(-.01,.703,1.554,.086),(.39,.687,1.518,.067),(.61,.63,1.469,.04)],0)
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
rod((0,-1.534,1.056),(0,-1.104,1.426),.017,1,n=8)
loft([(-2.405,.288,.692,.119),(-2.21,.513,.775,.179),(-1.842,.578,.886,.195),(-1.619,.501,.955,.115)],0,k=.47)
rod((0,-2.426,.71),(0,-2.469,.71),.064,1,n=12)
rod((0,-2.469,.71),(0,-2.476,.71),.038,5,n=12)
for i in range(6):
    rod((-.517,2.321,.5+i*.064),(.517,2.321,.5+i*.064),.019,1)
rod((0,.548,1.47),(0,.998,1.074),.019,1)
# Pleated bench backs, bolsters, piping, rear parcel shelf and a wooden dash.
for y in [-1.102,-.207]:
    loft([(y-.107,.606,.972,.224),(y,.672,1.009,.237),(y+.075,.635,.995,.217)],3,k=.45,n=16)
    loft([(y-.04,.64,.79,.05),(y+.04,.67,.785,.074),(y+.43,.64,.773,.062)],3,k=.47,n=12)
    rod((-.591,y-.014,1.237),(.591,y-.014,1.237),.008,4,n=6)
    for i in range(-5,6):
        rod((.105*i,y+.069,.887),(.105*i,y+.063,1.183),.007,2,n=6)
    for d in [-1,1]:
        rod((.627*d,y+.021,.86),(.621*d,y-.012,1.193),.026,3,n=8)
loft([(-1.54,.675,1.042,.044),(-1.16,.705,1.061,.026)],2,k=.4,n=12)
loft([(.652,.68,1.044,.086),(.702,.698,1.078,.081),(.946,.7,1.062,.042)],3,k=.41,n=12)
rod((-.65,.637,1.111),(.65,.637,1.111),.007,1,n=6)
rod((-.356,.824,.91),(-.356,.514,1.04),.035,1)
rod((0,.53,1.485),(0,.543,1.378),.009,1,n=6)
loft([(.51,.101,1.37,.032),(.555,.104,1.37,.031)],2,n=8)
if not drive:
    # Period instruments, radio knobs and a three-spoke wheel.
    for x,r in [(-.355,.086),(-.212,.046),(-.5,.046),(.094,.026),(-.061,.026)]:
        rod((x,.654,1.04),(x,.626,1.04),r,1,n=12)
        rod((x,.627,1.04),(x,.615,1.04),r*.79,2,n=12)
    def steering(t):return (-.356+.18*cos(t),.514+.055*sin(t),1.04+.171*sin(t))
    for j in range(18):rod(steering(j*pi/9),steering((j+1)*pi/9),.015,2,n=6)
    for j in [0,pi,-pi/2]:rod(centres['Steering'],steering(j),.014,1,n=6)
    # Included in the moving batch only. The parked index buffer skips this material.
    loft([(-.104,.126,1.079,.224),(.022,.196,1.086,.216),(.219,.127,1.079,.169)],7,-.356,k=.7,n=12)
    rod((-.356,.04,1.19),(-.356,.091,1.344),.065,7,n=10)
    lof=[(-.036,.025,1.353,.04),(.042,.09,1.344,.106),(.121,.085,1.346,.103),(.174,.052,1.34,.067),(.193,.015,1.358,.014)]
    loft(lof,7,-.356,k=.79,n=12)
    rod((-.356,.065,1.414),(-.356,.065,1.434),.147,7,n=16)
    rod((-.356,.065,1.42),(-.356,.065,1.499),.101,7,.084,n=16)
    for d in [-1,1]:
        rod((-.356+.159*d,.059,1.19),(-.356+.213*d,.293,1.015),.064,7,.052,n=9)
        rod((-.356+.213*d,.293,1.015),(-.356+.149*d,.536,1.117),.049,7,.032,n=8)
if drive:
    group='Interior'
    # Welted leather, lower dashboard, ashtray, chrome radio knobs, windshield surround.
    for y in [-.98,-.19]:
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
