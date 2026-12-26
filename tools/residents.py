"""Blender 4.3.2, run from root. Single-surface skinned winter outfits. Pass -- new to rebuild 007 variants only."""
import bpy as b, os, math, sys
from math import sin,cos,pi
for variant in range(2 if sys.argv[-1]=="new" else 0,5):
    female=variant in (2,3)
    b.ops.wm.read_factory_settings(use_empty=True)
    b.ops.import_scene.gltf(filepath=os.path.abspath('hero/Arthur.glb'),bone_heuristic='BLENDER')
    rig=b.data.objects['Ashford']
    def band(name,bone,rows):
        n=32
        verts=[(x*sin(a),y-d*cos(a),z+.006*sin(a*2)) for z,y,x,d in rows for a in [i*2*pi/n for i in range(n)]]
        faces=[(j+i,j+(i+1)%n,j+(i+1)%n+n,j+i+n) for j in range(0,len(verts)-n,n) for i in range(n)]
        m=b.data.meshes.new(name)
        m.from_pydata(verts,[],faces)
        m.materials.append(b.data.materials.new(name))
        ob=b.data.objects.new(name,m)
        b.context.collection.objects.link(ob)
        ob.vertex_groups.new(name=bone).add(list(range(len(verts))),1.,'REPLACE')
        for f in m.polygons:f.use_smooth=True
        return ob
    additions=[]
    def garment(key,bone,rows,x=0,n=22,pleat=0,tilt=0):
        points=[]
        for z,y,width,depth in rows:
            for i in range(n):
                a=i*2*pi/n
                fold=1+pleat*cos(a*8+z*2)
                points.append((x+width*fold*sin(a),y-depth*fold*cos(a),z+tilt*sin(a)))
        fs=[(j+i,j+(i+1)%n,j+(i+1)%n+n,j+i+n) for j in range(0,len(points)-n,n) for i in range(n)]
        fs.extend([tuple(reversed(range(n))),tuple(range(len(points)-n,len(points)))])
        m=b.data.meshes.new(key)
        m.from_pydata(points,[],fs)
        m.materials.append(b.data.materials.get(key) or b.data.materials.new(key))
        ob=b.data.objects.new(key,m)
        b.context.collection.objects.link(ob)
        additions.append(ob)
        for f in m.polygons:f.use_smooth=True
        if bone=='Skirt':
            for j,(xx,_,z) in enumerate(points):
                a=max(0,min(1,.5+xx*3.4))
                ratio=min(1.,(.97-z)*3.8)
                for k,v in [('TailL',a*ratio),('TailR',(1-a)*ratio),('Hips',1-ratio)]:
                    if v>0:
                        g=ob.vertex_groups.get(k) or ob.vertex_groups.new(name=k)
                        g.add([j],v,'REPLACE')
        else:ob.vertex_groups.new(name=bone).add(list(range(len(points))),1.,'REPLACE')
    if variant==1:
        b.data.objects.remove(b.data.objects['Fedora'],do_unlink=True)
        band('Cap','Head',[(1.725,-.066,.091,.114),(1.725,-.083,.095,.134),(1.738,-.082,.096,.131),(1.75,-.052,.107,.121),(1.778,-.048,.108,.122),(1.805,-.04,.086,.094),(1.822,-.039,.042,.054),(1.826,-.039,.001,.001)])
        band('Scarf','Chest',[(1.43,-.048,.088,.132),(1.476,-.047,.139,.149),(1.501,-.04,.135,.145),(1.524,-.043,.136,.14),(1.56,-.039,.128,.133),(1.576,-.033,.099,.108),(1.569,-.03,.072,.089)])
    if female:
        b.data.objects.remove(b.data.objects['Fedora'],do_unlink=True)
        for d,side in [(-1,'R'),(1,'L')]:
            # Rolled waves around the ear and behind the nape, not a helmet.
            for j in range(6):
                a=1.04+j*.36
                xx=.082*d*sin(a)
                y=-.046-.106*cos(a)
                z=1.56+.023*cos(a)+.012*sin(j*6.8)+(.038 if variant==3 else 0)
                garment('Chestnut','Head',[(z,y,.009,.012),(z+.016,y,.024,.024),
                    (z+.038,y-.004,.026,.023),(z+.068,y+.005,.019,.024),
                    (1.701,y,.022,.03),(1.748,y,.011,.016)],xx,n=8,pleat=.035)
            garment('Cordovan','Shin'+side,[(.10,0,.061,.079),(.142,0,.064,.08),
                (.237,-.006,.067,.08),(.30,-.005,.074,.083),(.305,-.005,.075,.082)],d*.116,14)
            garment('Scarf' if variant==3 else 'Flannel','Elbow'+side,[(.888,-.028,.069,.069),(.919,-.029,.075,.075),(.956,-.021,.075,.073)],d*.281,16,pleat=.022)
        garment('Flannel','Skirt',[(.376,0,.281,.227),(.411,0,.277,.222),(.566,0,.246,.191),(.756,0,.222,.172),(.94,0,.197,.133)],n=34,pleat=.048)
        if variant==2:
            garment('Cap','Head',[(1.714,-.036,.138,.152),(1.724,-.046,.137,.157),(1.74,-.043,.108,.125),(1.795,-.046,.108,.13),(1.833,-.044,.079,.1),(1.849,-.044,.029,.035)],tilt=.009)
            garment('Scarf','Head',[(1.736,-.046,.112,.131),(1.759,-.046,.111,.128)],tilt=.014)
            garment('Flannel','Chest',[(1.396,-.04,.119,.149),(1.45,-.04,.172,.158),(1.51,-.04,.163,.149),(1.546,-.04,.124,.13),(1.553,-.04,.094,.1)],pleat=.026)
        else:
            garment('Scarf','Head',[(1.732,-.046,.109,.131),(1.767,-.046,.139,.148),(1.799,-.046,.137,.145),(1.832,-.046,.088,.083),(1.84,-.044,.019,.023)],tilt=-.021)
            garment('Scarf','Chest',[(1.434,-.045,.102,.15),(1.49,-.046,.143,.151),(1.502,-.046,.139,.149),(1.524,-.046,.14,.15),(1.56,-.045,.127,.134),(1.565,-.045,.085,.097)],pleat=.012,tilt=-.013)
    if variant==4:
        garment('Flannel','Chest',[(1.43,-.04,.139,.154),(1.486,-.041,.165,.175),(1.55,-.036,.141,.138),(1.573,-.035,.119,.119)],pleat=.016)
        # Horn-rimmed spectacles
        from mathutils import Vector
        def rim(pts):
            verts=[];fs=[]
            for j,p in enumerate(pts):
                t=(Vector(pts[min(j+1,len(pts)-1)])-Vector(pts[max(0,j-1)])).normalized()
                u=t.cross(Vector((0,1,.05))).normalized()
                v=t.cross(u)
                for i in range(5):
                    a=i*2*pi/5
                    verts.append(Vector(p)+.0023*(u*cos(a)+v*sin(a)))
                    if j:
                        l=(j-1)*5+i;k=(j-1)*5+(i+1)%5;fs.append((l,k,k+5,l+5))
            m=b.data.meshes.new('Horn')
            m.from_pydata(verts,[],fs)
            m.materials.append(b.data.materials['Horn'])
            ob=b.data.objects.new('Horn',m)
            b.context.collection.objects.link(ob)
            additions.append(ob)
            ob.vertex_groups.new(name='Head').add(list(range(len(verts))),1.,'REPLACE')
        for d in (-1,1):
            rim([(d*.033+.025*sin(i*pi/9),-.163+.008*d*sin(i*pi/9),1.691+.020*cos(i*pi/9)) for i in range(19)])
            rim([(d*.058,-.155,1.692),(d*.074,-.112,1.695),(d*.084,-.051,1.69)])
        rim([(-.009,-.171,1.696),(0,-.173,1.701),(.009,-.171,1.696)])
    if variant>=2:
        # Rounded cinch belt follows the fitted waist.
        r=.174 if female else .215
        depth=.138 if female else .181
        garment('Cordovan','Hips',[(1.103,-.012,r,depth),(1.109,-.012,r+.003,depth+.003),
           (1.149,-.012,r+.003,depth+.003),(1.156,-.012,r,depth)],n=34)
        garment('Antique','Hips',[(1.109,-.016-depth,.026,.008),(1.15,-.016-depth,.026,.008)],n=8)
    pieces=[o for o in b.context.scene.objects if o.type=='MESH' and o.name in ('Anatomy','Boots','Fedora','Hair','Overcoat','Trousers','Cap','Scarf') and o not in additions]+additions
    for ob in pieces:
        b.context.view_layer.objects.active=ob
        if ob not in additions and ob.name not in ['Cap','Scarf']:
            mod=ob.modifiers.new('Mobile','DECIMATE')
            mod.ratio={'Anatomy':.18,'Overcoat':.23,'Hair':.32}.get(ob.name,.22)
            b.ops.object.modifier_apply(modifier=mod.name)
        mesh=ob.data
        if variant==1 and ob.name=='Anatomy':
            for v in mesh.vertices:
                x,y,z=v.co
                if z>1.55:
                    v.co.x*=1+.105*math.exp(-((z-1.621)/.061)**2)
                    v.co.y-=.005*math.exp(-((z-1.59)/.031)**2) if y<-.10 else 0
        if variant==1 and ob.name=='Overcoat':
            for v in mesh.vertices:
                if v.co.z<1.02:v.co.z+=.126*(1.02-v.co.z)/.5
        if variant>=2 and ob not in additions:
            def bell(v,w):return math.exp(-(v/w)**2)
            for v in mesh.vertices:
                x,y,z=v.co
                if ob.name=='Anatomy' and z>1.55:
                    # Preserve intersection with eyeballs by deforming the entire midface uniformly.
                    if female:
                        v.co.x*=1.-(.185 if variant==2 else .129)*bell(z-1.602,.043)+(.034 if variant==2 else .066)*bell(z-1.659,.025)
                        if y<-.10:
                            v.co.y+=.009*bell(z-1.606,.037)+.006*bell(z-1.66,.018)*bell(x,.017)
                            v.co.z+=.008*bell(z-1.577,.04)
                    else:
                        v.co.x*=1+.168*bell(z-1.62,.044)
                        if y<-.10:v.co.y-=.008*bell(z-1.65,.018)*bell(x,.018)
                elif ob.name=='Overcoat':
                    if female:
                        t=bell(z-1.142,.092)*bell(x,.24)
                        v.co.x*=1.-.255*t
                        v.co.y*=1.-.163*t
                        if z<.86:
                            v.co.x*=1.13
                            v.co.y*=1.11
                            v.co.z+=(.86-z)*(-.16 if variant==2 else .56)
                    else:
                        v.co.y*=1.+.14*bell(z-1.12,.225)
                        if z<.86:v.co.z-=.072*(.86-z)/.344
                elif female and ob.name=='Trousers':
                    side=.113 if x>0 else -.113
                    v.co.x=side+(x-side)*.71
                    v.co.y*=.736
                elif female and ob.name=='Boots':
                    v.co.y*=.886
                if female:
                    if ob.name=='Overcoat' and z>.85:
                        v.co.x*=1.-.104*bell(z-1.42,.24)-.051*bell(z-1.04,.22)*bell(abs(x)-.29,.073)
                    if ob.name=='Anatomy' and z<1.2:v.co.x*=.953
            mesh.update()
        col=mesh.color_attributes.new(name='Cloth',type='BYTE_COLOR',domain='CORNER')
        for poly in mesh.polygons:
            key=mesh.materials[poly.material_index].name
            # R is a palette index, G a shade factor; shared shader on all faces.
            idx={'Aksel':1,'Herringbone':2,'Flannel':3,'Claret':4,'Scarf':4,'Ivory':5,'Cordovan':6,'Chestnut':7,'Antique':8,'Cap':9}.get(key,0)
            for loop in poly.loop_indices:
                v=mesh.vertices[mesh.loops[loop].vertex_index]
                shade=.78+.15*max(-1,min(1,v.normal.z))
                if key=='Aksel' and v.co.z<1.2:idx=6
                elif key=='Aksel':idx=1
                lipstick=0.
                if female and idx==1 and v.co.y<-.107:
                    lipstick=bell(v.co.z-1.618,.006)*bell(v.co.x,.022)
                col.data[loop].color=(idx/10,shade,lipstick,1)
        mesh.materials.clear()
        if ob.name=='Anatomy':
            mesh.uv_layers.active.name='SkinUV'
        else:
            for uv in list(mesh.uv_layers):mesh.uv_layers.remove(uv)
    b.ops.object.select_all(action='DESELECT')
    for o in pieces:o.select_set(True)
    ob=b.data.objects['Anatomy']
    b.context.view_layer.objects.active=ob
    b.ops.object.join()
    ob.name='Resident'
    ob.data.materials.append(b.data.materials.new("Wool"))
    ob.data.validate(clean_customdata=False)
    ob.data.update()
    rig.select_set(True)
    b.ops.export_scene.gltf(filepath=os.path.abspath('hero/Resident%d.glb'%variant),use_selection=True,export_animations=False,export_vertex_color='ACTIVE',export_all_vertex_colors=True)
