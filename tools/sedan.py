"""Blender 4.3: loft a postwar four-door saloon in metres, nose along +Y."""
import bpy, math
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
    for p in data.polygons:p.use_smooth=True
def loft(rows,mat,x=0,k=.55,n=20):
    def power(a):return math.copysign(abs(a)**k,a)
    v=[(x+w*power(cos(i*2*pi/n)),y,z+h*power(sin(i*2*pi/n))) for y,w,z,h in rows for i in range(n)]
    f=[(j+i,j+i+n,j+(i+1)%n+n,j+(i+1)%n) for j in range(0,len(v)-n,n) for i in range(n)]
    mesh(v,f+[list(range(n)),list(reversed(range(len(v)-n,len(v))))],mat)
def rod(a,b,r,mat,r2=None,n=12):
    from mathutils import Vector
    a,b=Vector(a),Vector(b)
    q=(b-a).to_track_quat('Z','Y')
    v=[p+q@Vector((s*cos(i*2*pi/n),s*sin(i*2*pi/n),0)) for p,s in [(a,r),(b,r2 or r)] for i in range(n)]
    mesh(v,[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]+[list(reversed(range(n))),list(range(n,n*2))],mat)
loft([(-2.39,.62,.65,.19),(-2.24,.81,.69,.32),(-1.65,.85,.71,.39),(-1,.855,.7,.41),(.83,.85,.69,.41),(1.85,.78,.7,.36),(2.23,.69,.69,.29),(2.32,.55,.68,.22)],0)
loft([(-1.73,.63,1.01,.07),(-1.17,.745,1.2,.3),(-.78,.76,1.26,.33),(.51,.76,1.26,.33),(1.03,.69,1.04,.08)],3,k=.38)
loft([(-1.31,.43,1.37,.04),(-1.12,.687,1.45,.103),(-.66,.714,1.53,.1),(.26,.705,1.53,.098),(.64,.657,1.47,.062)],0)
loft([(-1.15,.42,1.54,.025),(-.74,.65,1.604,.048),(.25,.62,1.611,.038),(.59,.51,1.542,.025)],6)
loft([(.95,.56,1.06,.04),(1.23,.59,1.075,.061),(2.08,.38,1.023,.024)],6)
for s in [-1,1]:
    for y in [-1.52,1.52]:
        loft([(y+t,w,.671,h) for t,w,h in [(-.84,.09,.16),(-.53,.225,.29),(0,.243,.37),(.53,.225,.32),(.78,.13,.2)]],0,s*.71,.78)
        for x,t,r,m in [(.74,.228,.366,2),(.969,.009,.265,4),(.98,.016,.208,2),(.999,.048,.179,1)]:
            rod((x*s,y,.37),((x+t)*s,y,.37),r,m,r*.87 if m==1 else r,28)
    for y,d in [(-1.5,.4),(-.29,0),(1.01,-.43)]:
        rod((s*.757,y,1.005),(s*.673,y+d,1.48),.048,0)
    for z in [.355,1.018]:
        rod((s*.847,-1.7,z),(s*.847,1.74,z),.024,1)
    for y in [-1.09,-.17]:
        rod((s*.868,y,.934),(s*.868,y+.161,.934),.021,1)
    for y,m in [(2.375,4),(-2.385,5)]:
        rod((s*.679,y*.92,.762),(s*.679,y,.762),.171,1)
        rod((s*.679,y,.762),(s*.679,y*1.019,.762),.144,m,.105)
    rod((-.843,2.369*s,.421),(.843,2.369*s,.421),.082,1)
    rod((.42*s,2.399,.32),(.42*s,2.399,.59),.051,1)
for i in range(6):
    rod((-.517,2.321,.5+i*.064),(.517,2.321,.5+i*.064),.019,1)
rod((0,.584,1.495),(0,1.072,1.054),.019,1)
bpy.ops.object.select_all(action='SELECT')
bpy.context.view_layer.objects.active=bpy.context.selected_objects[0]
bpy.ops.object.join()
bpy.ops.export_scene.gltf(filepath='sedan.glb',export_yup=True,export_animations=False)
