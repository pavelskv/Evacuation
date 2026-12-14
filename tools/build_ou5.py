"""Blender 5.3. Run from project root with the CC0 source rig opened, see README."""
import bpy, bmesh, os, sys, math
from math import sin,cos,pi,radians
from mathutils import Matrix, Vector as V, Quaternion as Q
P=os.path.abspath
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
arm=bpy.data.objects['caucasian_male_1']
body=bpy.data.objects['caucasian_male_1:Body']
def bone(n):return arm.matrix_world@arm.data.bones[n+'.R'].head_local
origin=bone('hand')
y=(bone('f_middle.01')-origin).normalized()
x=y.cross(bone('f_index.01')-bone('f_pinky.01')).normalized()
def local(p):return Matrix([x,y,x.cross(y)])@(p-origin)*79
joints={b.name[:-2]:local(bone(b.name[:-2])) for b in arm.data.bones if b.name.endswith('.R')}
mesh=body.data.copy()
groups=[g.name[:-2] for g in body.vertex_groups]
bm=bmesh.new()
bm.from_mesh(mesh)
for v in bm.verts:
    p=body.matrix_world@v.co
    v.co=local(p) if p.x>3 else V((0,-500,0))
# Close the skin at the wrist so that the camera never sees the inside of the mesh.
bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.y< -80],context='VERTS')
bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],
                      plane_co=(0,-3,0),plane_no=(0,1,0),clear_inner=True,dist=.001)
rim=[e for e in bm.edges if e.is_boundary and all(abs(v.co.y+3)<.01 for v in e.verts)]
cap=bmesh.ops.holes_fill(bm,edges=rim)['faces']
assert cap
uv_layer=bm.loops.layers.uv.active
sample=next(loop[uv_layer].uv.copy() for e in rim for loop in e.link_loops if loop.face not in cap)
for face in cap:
    for loop in face.loops:loop[uv_layer].uv=sample
bmesh.ops.inset_region(bm,faces=cap,thickness=3.2,depth=2.7,use_even_offset=False)
bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
bm.to_mesh(mesh)
bm.free()
weights=[[(groups[g.group],g.weight) for g in v.groups if g.weight>0] for v in mesh.vertices]
rest=[v.co.copy() for v in mesh.vertices]
mesh.name='Hand Source'
mesh.materials.clear()
mesh.use_fake_user=True
# Replace the old rig scene, retaining only topology, skin UVs and weights.
scene=bpy.data.scenes.new('OU-5')
bpy.context.window.scene=scene
for s in list(bpy.data.scenes):
    if s!=scene:bpy.data.scenes.remove(s)
bpy.data.orphans_purge(do_recursive=True)
bpy.context.preferences.filepaths.save_version=0
scene.render.fps=30
scene.frame_start=1
scene.frame_end=240
scene.unit_settings.system='METRIC'
S=.00115
def add(o,parent=None,p=(0,0,0)):
    scene.collection.objects.link(o)
    o.parent=parent
    o.location=p
    return o
def group(name,parent=None,p=(0,0,0)):
    o=add(bpy.data.objects.new(name,None),parent,p)
    o.empty_display_size=9
    return o
root=group('OU5')
root.scale=(S,)*3
root.empty_display_size=.02
def mat(name,c,metal=0,r=.36,coat=0,texture=None):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    s=m.node_tree.nodes.get('Principled BSDF')
    m.diffuse_color=(*c,1)
    for key,val in [('Base Color',(*c,1)),('Metallic',metal),('Roughness',r),('Coat Weight',coat),('Coat Roughness',.18)]:
        s.inputs[key].default_value=val
    if texture:
        t=m.node_tree.nodes.new('ShaderNodeTexImage')
        t.image=bpy.data.images.load(P(texture),check_existing=True)
        t.image.pack()
        t.location=(-380,320)
        m.node_tree.links.new(t.outputs[0],s.inputs[0])
    return m
red=mat('Enamel • Signal red',(.56,.012,.012),.24,.24,.4)
brass=mat('Machined brass',(.64,.35,.103),.85,.29)
gold=mat('Brass • grooves',(.28,.119,.03),.8,.35)
steel=mat('Nickel',(.65,.68,.72),.92,.23)
black=mat('EPDM',(.013,.014,.016),0,.51)
horn=mat('Satin phenolic',(.016,.017,.019),.08,.305)
inside=mat('Bore',(.004,.004,.005),0,.58)
seal=mat('Seal',(.7,.044,.018),.15,.45)
label=mat('Factory label',(.95,.63,.13),.0,.54,0,'scenes/FireTraining/OU5/OU5_reference.png')
skin=mat('Skin',(.67,.35,.21),0,.65,0,'scenes/FireTraining/grip_new_diff.png')
skin.node_tree.nodes.get('Principled BSDF').inputs['Subsurface Weight'].default_value=.07
def geo(name,verts,faces,m,parent=root,p=(0,0,0),smooth=True):
    me=bpy.data.meshes.new(name)
    me.from_pydata(verts,[],faces)
    me.update()
    me.materials.append(m)
    for f in me.polygons:f.use_smooth=smooth
    return add(bpy.data.objects.new(name,me),parent,p)
def bevel(o,w):
    b=o.modifiers.new('Soft edges','BEVEL')
    b.width=w
    b.segments=3
    b.harden_normals=True
    o.modifiers.new('Planar highlights','WEIGHTED_NORMAL')
    return o
def lathe(name,path,m,p=(0,0,0),parent=root,axis='Z',n=64):
    rot=V((0,0,1)).rotation_difference(V({'Z':(0,0,1),'X':(1,0,0),'Y':(0,1,0)}[axis]))
    vs=[rot@V((r*cos(2*pi*k/n),r*sin(2*pi*k/n),h)) for r,h in path for k in range(n)]
    fs=[(i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k) for i in range(len(path)-1) for k in range(n)]
    return geo(name,vs,fs,m,parent,p,n>8)
def rod(name,p,r,l,m,parent=root,axis='Z',n=40):
    a=l/2
    b=min(.45,a*.25,r*.15)
    return lathe(name,[(0,-a),(r-b,-a),(r,-a+b),(r,a-b),(r-b,a),(0,a)],m,p,parent,axis,n)
def loop(name,p,R,r,m,parent=root,axis='Z',n=48):
    return lathe(name,[(R+r*cos(i*pi/6),r*sin(i*pi/6)) for i in range(13)],m,p,parent,axis,n)
def plate(name,outline,width,m,parent=root,p=(0,0,0),w=1):
    n=len(outline)
    v=[(x,y,z) for y in (-width*.5,width*.5) for x,z in outline]
    f=[tuple(range(n)),tuple(reversed(range(n,2*n)))]+[(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)]
    o=geo(name,v,f,m,parent,p,False)
    bm=bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    bm.to_mesh(o.data)
    bm.free()
    return bevel(o,w)
tank=group('Cylinder',root)
lathe('Pressure vessel',[(0,0),(16,1),(39,3),(49,6),(56,11),(61,18),(63,24),(63.3,54),(63.6,57),(64.3,58),(64.4,61),(63.6,63),(63.35,67),(63.35,448),(63.1,454),(61.7,461),(59,467),(54,474.5),(47.8,481),(40.5,487),(31,492),(20,496.5),(17.65,499),(17.25,502),(17,514),(16,516),(0,516)],red,parent=tank,n=112)
for side in [-1,1]:
    rod('Foot',(side*33,0,4),16,6,red,tank)
loop('Collar bead',(0,0,500),17,1,red,tank)
vs=[];fs=[]
for i in range(49):
    a=(i/48-.5)*1.85
    for h in (270,424):vs.append((63.55*sin(a),-63.55*cos(a),h))
    if i:fs.append((2*i-2,2*i,2*i+1,2*i-1))
o=geo('OU-5 • decal',vs,fs,label,tank)
uv=o.data.uv_layers.new()
for l in o.data.loops:
    a,b=divmod(l.vertex_index,2)
    uv.data[l.index].uv=((183+a/48*100)/1344,(321.5+b*153)/756)
valve=group('Brass valve',root,(0,0,535))
rod('Body',(0,0,-4),10.3,38,brass,valve)
rod('Gasket',(0,0,-18),12,2,black,valve)
for i in range(6):loop('Thread',(0,0,-17+i*1.26),10.5,.65,brass,valve)
for z in (-10,8):bevel(rod('Hex',(0,0,z),12.35,6,brass,valve,n=6),.35)
rod('Outlet',(-11,0,0),7.9,25,brass,valve,'X')
bevel(rod('Union',(-23,0,0),10.1,10,brass,valve,'X',6),.43)
rod('Ferrule',(-37,0,0),8.12,17,steel,valve,'X')
for a in [-44,-42,-32,-30]:loop('Swage',(a,0,0),8,.56,steel,valve,'X')
for a in [-27,-18,-14]:loop('Groove',(a,0,0),7.88,.48,gold,valve,'X')
plate('Carry handle',[(-12,541),(-13,550),(3,554),(56,544),(69,541),(82,535),(88,532),(88,528),(85,527),(68,535),(55,537),(21,539)],19,red,w=1.45)
lever=group('Lever • pivot',root,(-10,0,548))
plate('Upper lever',[(-5,-4),(-6,9),(-5,12),(47,35),(68,42),(79,44),(85,43),(87,40),(84,38),(70,36),(50,28),(7,5),(4,-4)],21,red,lever,w=1.7)
for sign in [-1,1]:
    plate('Hinge cheek',[(-5,-4),(-5,9),(25,20),(28,-5),(1,-6)],1.95,red,lever,(0,sign*10,0),.85)
rod('Pivot',(-10,0,548),2.8,25,steel,root,'Y')
for sign in [-1,1]:
    rod('Pivot cap',(-10,sign*12.55,548),1.64,1,black,root,'Y')
    loop('Washer',(-10,sign*12,548),2.58,.55,steel,root,'Y',24)
pin=group('Safety pin',root,(12,-25,552))
rod('Pin shank',(0,18,0),1.42,43,steel,pin,'Y')
loop('Eye',(0,-3,0),2.95,.85,steel,pin,'Z')
for i in range(2):loop('Pull ring',(i*1.75-.875,-17,-2),13.4,.98,steel,pin,'X',64)
loop('Security wire',(12,13,550),5.5,.48,seal,root,'X')
rod('Seal',(12,15,545),3,3,seal,root,'X')
def rot(axis,deg):return Matrix.Rotation(radians(deg),3,axis)
def pose(o,f,t,r=None):
    o.location=t
    o.keyframe_insert('location',frame=f)
    if r is not None:
        o.rotation_mode='QUATERNION'
        old=o.rotation_quaternion.copy()
        q=r.to_quaternion()
        if q.dot(old)<0:q.negate()
        o.rotation_quaternion=q
        o.keyframe_insert('rotation_quaternion',frame=f)
def morph(o,name,pts,keys):
    if not o.data.shape_keys:o.shape_key_add(name='Basis')
    k=o.shape_key_add(name=name,from_mix=False)
    for a,b in zip(k.data,pts):a.co=b
    for f,v in keys:
        k.value=v
        k.keyframe_insert('value',frame=f)
jet=group('Horn • grip',root)
rod('Insulated grip',(0,0,0),10.35,72,horn,jet,'X')
for a in [-35,35]:
    loop('Grip stop',(a,0,0),10,.95,black,jet,'X')
for a in range(-30,31,3):
    loop('Fine knurl',(a,0,0),10.27,.16,black,jet,'X',32)
rod('Tailpiece',(-43,0,0),6,14,steel,jet,'X')
rod('Socket',(-50,0,0),8.3,13,horn,jet,'X')
bell=lathe('Flared horn',[(29,-197),(31.8,-197),(32.2,-196),(32.2,-194),(31.3,-193),(15.6,-60),(14.7,-57),(8,-56),(0,-56)],horn,parent=jet,axis='X',n=72)
lathe('Hollow interior',[(0,-59),(13,-59),(28.9,-195),(29,-197)],inside,parent=jet,axis='X',n=72)
for i in range(6):loop('Inner rib',(-194+4*i,0,0),29-.47*i,.68,horn,jet,'X')
group('Mouth',jet,(-197,0,0))
def aim(t):
    a=-84+88*t
    m=rot('Z',-93*t)@rot('Y',a)
    base=V((-134-62*t,93*t,375+121*t-23*sin(pi*t)))
    return base-m@V((36,0,0)),m
def hosepts(t):
    p,m=aim(t)
    start=V((-44,0,535))
    end=p+m@V((36,0,0))
    low,hi=0,240
    for _ in range(15):
        d=(low+hi)/2
        b=start+V((-d*.88,0,0))
        c=end+m@V((d,0,0))
        path=[start*(1-v)**3+3*b*v*(1-v)**2+3*c*v*v*(1-v)+end*v**3 for v in [i/48 for i in range(49)]]
        if sum((a-b).length for a,b in zip(path,path[1:]))<216:low=d
        else:hi=d
    vs=[]
    for i,a in enumerate(path):
        tangent=(path[min(i+1,48)]-path[max(i-1,0)]).normalized()
        u=tangent.cross(V((0,1,0))).normalized()
        v=tangent.cross(u)
        vs.extend(a+7.32*(u*cos(j*pi/8)+v*sin(j*pi/8)) for j in range(16))
    return vs
tube=geo('Hose',hosepts(0),[(i*16+j,i*16+(j+1)%16,i*16+(j+1)%16+16,i*16+j+16) for i in range(48) for j in range(16)],black)
p,m=aim(0)
jet.location=p
jet.rotation_mode='QUATERNION'
jet.rotation_quaternion=m.to_quaternion()
def split_clips(path):
    # Share the baked vertex/morph data between clips. Only the time axes are new.
    import json,struct
    from pathlib import Path
    data=Path(path).read_bytes()
    size=struct.unpack_from('<I',data,12)[0]
    gltf=json.loads(data[20:20+size])
    buf=bytearray(data[28+size:])
    source,=gltf['animations']
    views=gltf['bufferViews']
    access=gltf['accessors']
    gltf['animations']=[]
    for name,first,last in [('PullPin',1,105),('AimHorn',105,184),('Squeeze',184,240)]:
        count=last-first+1
        times=struct.pack('<%df'%count,*(i/30 for i in range(count)))
        views.append(dict(buffer=0,byteOffset=len(buf),byteLength=len(times)))
        buf.extend(times)
        clock=len(access)
        access.append(dict(bufferView=len(views)-1,componentType=5126,count=count,type='SCALAR',min=[0],max=[(count-1)/30]))
        clip=dict(name=name,channels=[],samplers=[])
        for channel in source['channels']:
            # Blender also bakes numerical jitter into every rigid child of a moving part.
            node=gltf['nodes'][channel['target']['node']]['name']
            if node not in ('Horn • grip','Hose','Left • ring and grip','Right • lever',
                            'Safety pin','Seal','Security wire','Lever • pivot'):
                continue
            sampler=source['samplers'][channel['sampler']]
            output=access[sampler['output']]
            view=views[output['bufferView']]
            assert access[sampler['input']]['count']==240 and output['componentType']==5126
            width={'SCALAR':1,'VEC3':3,'VEC4':4}[output['type']]
            per_frame=output['count']//240
            stride=4*width*per_frame
            pos=view.get('byteOffset',0)+output.get('byteOffset',0)
            if buf[pos:pos+stride]*240==buf[pos:pos+stride*240]:
                continue
            part=dict(output,count=count*per_frame,byteOffset=output.get('byteOffset',0)+stride*(first-1))
            clip['channels'].append(dict(channel,sampler=len(clip['samplers'])))
            clip['samplers'].append(dict(sampler,input=clock,output=len(access)))
            access.append(part)
        gltf['animations'].append(clip)
    gltf['buffers'][0]['byteLength']=len(buf)
    meta=json.dumps(gltf,separators=(',',':'),ensure_ascii=False).encode()
    meta+=b' '*(-len(meta)%4)
    header=struct.pack('<4sIII4s',b'glTF',2,28+len(meta)+len(buf),len(meta),b'JSON')
    Path(path).write_bytes(header+meta+struct.pack('<I4s',len(buf),b'BIN\0')+buf)
def export(name,animated=False):
    bpy.context.view_layer.update()
    bpy.ops.export_scene.gltf(filepath=P('scenes/FireTraining/OU5/'+name+'.glb'),export_format='GLB',export_animations=animated,export_animation_mode='SCENE',export_anim_scene_split_object=False,export_apply=False,export_force_sampling=True,export_morph=True,export_morph_animation=True,export_yup=True,export_image_format='AUTO')
if 'export' in args:export('OU5')
frames=range(124,185,4)
def ease(t):return t*t*(3-2*t)
for i,f in enumerate(frames):
    t=ease(i/(len(frames)-1))
    pose(jet,f,*aim(t))
    if i>0:morph(tube,'Flex %02d'%i,hosepts(t),[(f-4,0),(f,1)]+([(f+4,0)] if f<184 else []))
for f,a in [(182,0),(192,5),(200,23),(204,24),(221,24),(232,0)]:
    pose(lever,f,(-10,0,548),rot('Y',a))
pull=[(1,(12,-25,552),0),(72,(12,-25,552),0),(79,(12,-35,552),0),(87,(12,-83,552),0),(95,(-6,-125,544),-11),(102,(-48,-157,522),-22)]
for f,p,a in pull:pose(pin,f,p,rot('Z',a))
for f,p,a in [(108,(-80,-167,439),-48),(115,(-120,-183,160),-86),(126,(-173,-190,-590),-150)]:
    pose(pin,f,p,rot('Y',a)@rot('Z',-22))
for key in ['Security wire','Seal']:
    o=bpy.data.objects[key]
    for f,z in [(59,0),(62,7),(71,450),(76,785)]:
        o.location.z=(550 if key=='Security wire' else 545)-z
        o.keyframe_insert('location',frame=f)
def bent(pt,g,style):
    p=pt.copy()
    if g.startswith('thumb.'):
        pivot=joints['thumb.01']
        p=pivot+rot('X',{'hook':-26,'spread':-17,'hold':-37,'close':-39,'grip':-44}[style])@(p-pivot)
        pivot=joints['thumb.01']
        p=pivot+rot('Y',20 if style in ['close','grip'] else 8)@(p-pivot)
    elif g.startswith('f_'):
        name,num=g.split('.')
        angles={'hold':(62,16,32),'close':(83,67,53),'grip':(70,68,54),'spread':(18,14,9),'hook':(47,65,37)}[style]
        if style=='hook' and name=='f_index':angles=(3,27,33)
        for i in range(int(num),0,-1):
            pivot=joints[name+'.0'+str(i)]
            p=pivot+rot('Z',angles[i-1])@(p-pivot)
        p.z+=(1 if name in ['f_ring','f_pinky'] else -1)*min(max(pt.y-88,0),60)*.115
    if p.y<0 and pt.y<0:
        p.x-=.16*p.y
    return p
def shape(style,left):
    points=[]
    for p,ws in zip(rest,weights):
        w=sum(w for g,w in ws)
        v=sum((bent(p,g,style)*w for g,w in ws),V())/w if w else p.copy()
        if left:v.z*=-1
        points.append(v)
    return points
def hand(name,left,style):
    me=mesh.copy()
    me.use_fake_user=False
    me.materials.append(skin)
    for v,p in zip(me.vertices,shape(style,left)):v.co=p
    for f in me.polygons:f.material_index=0;f.use_smooth=True
    if left:me.flip_normals()
    o=add(bpy.data.objects.new(name,me),root)
    for name in groups:o.vertex_groups.new(name=name)
    sub=o.modifiers.new('Skin smoothing','SUBSURF')
    sub.levels=1
    sub.render_levels=2
    return o
rh=hand('Right • lever',False,'hold')
lh=hand('Left • ring and grip',True,'spread')
mesh.use_fake_user=False
morph(rh,'Squeeze',shape('close',False),[(182,0),(192,.21),(200,.96),(204,1),(221,1),(232,0)])
morph(rh,'Reach',shape('spread',False),[(34,1),(48,0)])
morph(lh,'Pinch',shape('hook',True),[(54,0),(68,1),(96,1),(106,0)])
morph(lh,'Grip',shape('grip',True),[(112,0),(124,1)])
R=rot('Y',-90)
for f,p,a in [(1,(1200,-376,719),0),(26,(1200,-376,719),0),(35,(124,-103,652),0),(48,(57,-64,596),0),(182,(57,-64,596),0),(192,(57,-64,591),5),(200,(57,-66,572),23),(204,(57,-66,571),24),(221,(57,-66,571),24),(232,(57,-64,596),0)]:
    pose(rh,f,p,rot('Y',a*.8)@R)
# Local z is reversed on the left mesh. Drive the wrist from the pin, then the grip.
A=Matrix(((0,1,0),(0,0,-1),(-1,0,0)))
B=Matrix(((0,0,-1),(0,1,0),(1,0,0)))
def hook(p,a):
    m=rot('Z',a)
    return V(p)+m@V((-124,-37,-13)),m@A
for f,p in [(1,(-1200,-430,388)),(39,(-1200,-430,388)),(54,(-175,-127,504)),(62,(-145,-72,527))]:
    pose(lh,f,p,A)
for f,p,a in pull:
    if f>=72:pose(lh,f,*hook(p,a))
def grab(t):
    p,m=aim(t)
    r=m@rot('X',-10+46*t)@B
    return p+r@V((24,-69,4)),r
p,m=grab(0)
pose(lh,110,p+V((-52,-58,49)),m)
pose(lh,117,p+V((-19,-18,12)),m)
for i,f in enumerate(frames):pose(lh,f,*grab(ease(i/(len(frames)-1))))
for f,name in [(1,'01   OU-5'),(24,'02   Take'),(52,'03   Pull pin'),(105,'04   Grip'),(124,'05   Aim'),(184,'06   Squeeze'),(221,'07   Release')]:
    scene.timeline_markers.new(name,frame=f)
scene.frame_set(1)
if 'export' in args:
    export('OU5_hands',True)
    split_clips('scenes/FireTraining/OU5/OU5_hands.glb')
scene.world=bpy.data.worlds.new('Studio')
scene.world.color=(.145,.18,.23)
world=scene.world
world.use_nodes=True
n=world.node_tree.nodes
links=world.node_tree.links
bg=n.get('Background')
bg.inputs[0].default_value=(.145,.18,.23,1)
ray=n.new('ShaderNodeLightPath')
mix=n.new('ShaderNodeMixRGB')
mix.inputs[1].default_value=(.145,.18,.23,1)
mix.inputs[2].default_value=(.044,.067,.106,1)
links.new(ray.outputs[0],mix.inputs[0])
links.new(mix.outputs[0],bg.inputs[0])
scene.view_settings.exposure=-.64
scene.render.engine='CYCLES'
scene.cycles.samples=32
scene.cycles.use_denoising=True
scene.cycles.max_bounces=5
scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - Medium High Contrast'
scene.render.resolution_x=1280
scene.render.resolution_y=800
scene.render.resolution_percentage=100
def light(name,p,power,w,h,c):
    data=bpy.data.lights.new(name,'AREA')
    data.energy=power
    data.shape='RECTANGLE'
    data.size=w
    data.size_y=h
    data.color=c
    o=add(bpy.data.objects.new(name,data),None,V(p)*S)
    o.rotation_euler=(V((0,0,380))*S-o.location).to_track_quat('-Z','Y').to_euler()
light('Key',(-495,-630,896),19,.39,1.08,(1,.93,.83))
light('Softbox',(520,-455,619),11,.22,1.1,(.81,.9,1))
light('Rim',(-30,380,895),33,.55,.61,(.91,.96,1))
light('Strip',(-624,50,454),6,.11,.72,(1,1,1))
cam=add(bpy.data.objects.new('Studio camera',bpy.data.cameras.new('OU-5 detail')))
scene.camera=cam
cam.data.type='ORTHO'
cam.data.clip_start=.012
cam.data.clip_end=10
def shot(f,center,angle,elev,span):
    m=rot('Z',angle)@rot('X',90-elev)
    pose(cam,f,(V(center)+m@V((0,0,1450)))*S,m)
    cam.data.ortho_scale=span*S
    cam.data.keyframe_insert('ortho_scale',frame=f)
for params in [(1,(-42,0,296),0,0,1050),(22,(-48,0,303),-15,4,1040),(48,(-10,-30,525),-33,19,401),(72,(-3,-50,544),-34,27,320),(94,(-22,-91,522),-36,29,412),(117,(-70,-26,417),-46,12,797),(118,(-70,-26,417),-46,12,797),(119,(-128,0,382),-175,6,778),(156,(-140,0,432),-176,10,747),(184,(-95,6,483),-169,14,674),(195,(12,0,538),-164,6,420),(220,(12,0,538),-174,3,420),(240,(-99,0,475),-173,14,722)]:shot(*params)
scene.frame_set(1)
scene.render.film_transparent=False
scene.render.filepath='//renders/OU5_'
if 'save' in args:
    # Use a clean Layout workspace instead of the legacy arm rig's NLA editor and images.
    tmp=P('.godot/OU5_stage.blend')
    bpy.data.libraries.write(tmp,{scene})
    bpy.ops.wm.read_factory_settings(use_empty=True)
    empty=bpy.context.scene
    with bpy.data.libraries.load(tmp) as (src,dst):
        dst.scenes=['OU-5']
    scene=dst.scenes[0]
    bpy.context.window.scene=scene
    bpy.data.scenes.remove(empty)
    bpy.data.orphans_purge(do_recursive=True)
    scene.frame_set(1)
    bpy.context.preferences.filepaths.save_version=0
    mesh_ids={obj.data for obj in scene.objects if obj.type=='MESH'}
    for me in mesh_ids:
        for m in me.materials:
            if m:
                for node in m.node_tree.nodes:
                    if node.type=='TEX_IMAGE':
                        assert node.image.packed_file
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            sp=area.spaces.active
            sp.overlay.show_overlays=False
            sp.shading.color_type='TEXTURE'
            sp.region_3d.view_perspective='CAMERA'
            sp.region_3d.view_camera_zoom=10
            sp.region_3d.view_distance=1.15
            sp.region_3d.view_location=(0,0,.36)
            sp.clip_start=.001
if 'save' in args:
    bpy.ops.wm.save_as_mainfile(filepath=P('art/OU5/OU5.blend'),compress=True)
if 'check' in args:
    scene.render.resolution_percentage=55
    scene.cycles.samples=3
    for f in [72,93,124,184,204]:
        scene.frame_set(f)
        scene.render.filepath=P('.godot/test%d.png'%f)
        bpy.ops.render.render(write_still=True)

