"""Blender 4.3.2, run from root. Two single-surface skinned winter outfits."""
import bpy as b, os, math
from math import sin,cos,pi
for variant in [0,1]:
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
    if variant:
        b.data.objects.remove(b.data.objects['Fedora'],do_unlink=True)
        band('Cap','Head',[(1.725,-.066,.091,.114),(1.725,-.083,.095,.134),(1.738,-.082,.096,.131),(1.75,-.052,.107,.121),(1.778,-.048,.108,.122),(1.805,-.04,.086,.094),(1.822,-.039,.042,.054),(1.826,-.039,.001,.001)])
        band('Scarf','Chest',[(1.43,-.048,.088,.132),(1.476,-.047,.139,.149),(1.501,-.04,.135,.145),(1.524,-.043,.136,.14),(1.56,-.039,.128,.133),(1.576,-.033,.099,.108),(1.569,-.03,.072,.089)])
    pieces=[o for o in b.context.scene.objects if o.type=='MESH' and o.name in ('Anatomy','Boots','Fedora','Hair','Overcoat','Trousers','Cap','Scarf')]
    for ob in pieces:
        b.context.view_layer.objects.active=ob
        if ob.name not in ['Cap','Scarf']:
            mod=ob.modifiers.new('Mobile','DECIMATE')
            mod.ratio={'Anatomy':.18,'Overcoat':.23,'Hair':.32}.get(ob.name,.22)
            b.ops.object.modifier_apply(modifier=mod.name)
        mesh=ob.data
        if variant and ob.name=='Anatomy':
            for v in mesh.vertices:
                x,y,z=v.co
                if z>1.55:
                    v.co.x*=1+.105*math.exp(-((z-1.621)/.061)**2)
                    v.co.y-=.005*math.exp(-((z-1.59)/.031)**2) if y<-.10 else 0
        if variant and ob.name=='Overcoat':
            for v in mesh.vertices:
                if v.co.z<1.02:v.co.z+=.126*(1.02-v.co.z)/.5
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
                col.data[loop].color=(idx/10,shade,0,1)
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
