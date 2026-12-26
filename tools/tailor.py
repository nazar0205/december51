"""Blender 4.3: refine the original 004.2 skinned mesh, preserving modular slots."""
import bpy as b, os, sys
from math import sin,cos,pi,exp,atan2
from mathutils import Vector
b.ops.wm.read_factory_settings(use_empty=True)
b.ops.import_scene.gltf(filepath=os.path.abspath(sys.argv[-1]),bone_heuristic='BLENDER')
rig=b.data.objects['Ashford']
def bell(x,w):
    return exp(-(x/w)**2)
def collar(d):
    # A folded shirt point over the tie, with thickness on its exposed edges.
    top=[(d*.006,-.155,1.539),(d*.061,-.133,1.545),
         (d*.067,-.163,1.508),(d*.033,-.18,1.466),(d*.015,-.172,1.511)]
    vertices=top+[(x,y+.004,z) for x,y,z in top]
    faces=[(0,1,2),(0,2,4),(2,3,4),(9,8,7),(9,7,5),(7,6,5)]
    for i in range(5):
        j=(i+1)%5
        faces.append((j,i,i+5,j+5))
    mesh=b.data.meshes.new("Shirt point")
    mesh.from_pydata(vertices,[],[f[::-1] if d>0 else f for f in faces])
    mesh.materials.append(b.data.materials['Ivory'])
    part=b.data.objects.new("Shirt point",mesh)
    b.context.collection.objects.link(part)
    part.vertex_groups.new(name="Chest").add(list(range(10)),1.,"REPLACE")
    add["Overcoat"].append(part)

def tube(group,material,bone,points,radius,N=5):
    verts=[]; faces=[]
    for i,p in enumerate(points):
        tangent=Vector(points[min(i+1,len(points)-1)])-Vector(points[max(0,i-1)])
        u=tangent.normalized().orthogonal().normalized()
        v=tangent.normalized().cross(u)
        r=radius[i] if isinstance(radius,list) else radius
        for j in range(N):
            a=2*pi*j/N
            verts.append(Vector(p)+r*(u*cos(a)+v*sin(a)))
            if i:
                k=(i-1)*N+j;l=(i-1)*N+(j+1)%N
                faces.append((k,l,l+N,k+N))
    m=b.data.meshes.new('Stitch')
    m.from_pydata(verts,[],faces)
    m.materials.append(b.data.materials[material])
    ob=b.data.objects.new('Stitch',m);b.context.collection.objects.link(ob)
    ob.vertex_groups.new(name=bone).add(list(range(len(verts))),1.,'REPLACE')
    for f in m.polygons:f.use_smooth=True
    add[group].append(ob)
add={name:[] for name in ['Overcoat','Hair','Boots','Fedora']}
for name in ['Overcoat','Trousers','Anatomy','Hair','Boots','Fedora']:
    m=b.data.objects[name].data
    eyes=set()
    if name=='Anatomy':
        for poly in m.polygons:
            if m.materials[poly.material_index].name in ('Hazel','Horn','Ivory'):
                eyes.update(poly.vertices)
    for vert in m.vertices:
        x,y,z=vert.co
        a=atan2(x,-y)
        if name=='Overcoat':
            # Pull the hem into deeper pleats, add tension over the shoulder blades.
            amp=(.008*sin(11*a+z*2)+.004*cos(19*a-z*3))*bell(z-.64,.26)
            if abs(x)>.26 and z>.87:amp=0
            vert.co.x+=amp*sin(a)
            vert.co.y-=amp*cos(a)
            if y>.045:
                vert.co.y+=.012*bell(z-1.397,.092)*bell(abs(x)-.096,.088)
                vert.co.y+=.006*sin(z*56+abs(x)*26)*bell(z-1.19,.084)
        elif name=='Trousers':
            vert.co.y+=.005*sin(z*118+7*a)*bell(z-.47,.073)+.004*cos(z*151+x*13)*bell(z-.163,.048)
        elif name=='Anatomy':
            if vert.index in eyes:
                if y<-.146:
                    vert.co.z-=.0017
                    vert.co.y+=.00025
            elif z>1.55 and y<-.10:
                vert.co.y+=.0018*bell(z-1.677,.013)*bell(abs(x)-.034,.021)
                vert.co.y-=.0028*bell(z-1.653,.019)*bell(abs(x)-.046,.023)
                vert.co.x*=1+.031*bell(z-1.61,.024)
            elif z<.897:
                # A shallow relaxed curl to the hanging fingers.
                f=min(1.,max(0.,(.889-z)/.138))**2
                vert.co.x-=.012*f*(1 if x>0 else -1)
                vert.co.y-=.014*f
        elif name=='Hair':
            vert.co.y+=.0013*sin(a*22+z*26)*bell(z-1.662,.046)
        elif name=='Boots':
            vert.co.z+=.006*bell(y+.225,.03)
        elif name=='Fedora':
            vert.co.z+=.007*sin(2*a+.63)*bell(z-1.741,.016)
    m.update()
for d in (-1,1):
    collar(d)
    side='L' if d>0 else 'R'
    # Tapered locks and sideburns sit outside the shell under the brim.
    for i in range(10):
        a=1.28+.028*i
        tube('Hair','Chestnut','Head',[(d*.083*sin(a),-.05-.113*cos(a),1.735),
            (d*.083*sin(a),-.05-.109*cos(a),1.701),
            (d*.079*sin(a),-.049-.108*cos(a),1.66+.009*sin(i))],[.002,.003,.00048])
    for i in range(4):
        tube('Hair','Chestnut','Head',[(d*x,-y,z+i*.00078) for x,y,z in
            [(.012,.161,1.707),(.026,.161,1.711),(.04,.154,1.711),(.055,.142,1.706)]],[.0004,.0011,.001,.00038])
    # Welt and boot heel seam.
    tube('Boots','Cordovan','Foot'+side,[(.116*d+.0705*sin(i*pi/12),-.068-.156*cos(i*pi/12),.03) for i in range(25)],.0024)
    for i in range(3):
        tube('Overcoat','Horn','Elbow'+side,[(d*.356,-.026,.941+i*.022),(d*.364,-.026,.941+i*.022)],.007,8)
    tube('Overcoat','Charcoal','Chest',[(d*.068,-.146,1.535),(d*.133,-.136,1.475),(d*.097,-.162,1.455),(d*.014,-.184,1.308)],.0045)
    tube('Overcoat','Flannel','Chest',[(d*.056,.071,1.506),(d*.118,.10,1.448),(d*.195,.093,1.413)],.003)
    # Back half-belt loops.
    tube('Overcoat','Flannel','Hips',[(d*.13,.103,1.097),(d*.13,.11,1.135),(d*.13,.099,1.161)],.009,6)
# Raised collar piping and a folded grosgrain bow.
tube('Overcoat','Charcoal','Chest',[(.113*sin(i*pi/20),-.033-.11*cos(i*pi/20),1.529) for i in range(41)],.0045)
for j in [-1,1]:
    tube('Fedora','Horn','Head',[(.094,-.054,1.764),(.096,-.054+.024*j,1.766),(.093,-.054+.034*j,1.765)],[.005,.011,.012])
for name,obs in add.items():
    b.ops.object.select_all(action='DESELECT')
    target=b.data.objects[name]
    target.select_set(True)
    for o in obs:o.select_set(True)
    b.context.view_layer.objects.active=target
    b.ops.object.join()
b.ops.object.select_all(action='DESELECT')
rig.select_set(True)
for ob in rig.children:
    if ob.type=='MESH':ob.select_set(True)
b.ops.export_scene.gltf(filepath=os.path.abspath('hero/Arthur.glb'),export_format='GLB',use_selection=True,export_animations=False,export_image_format='AUTO',export_apply=False)
