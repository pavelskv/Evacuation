"""Run from the project root in Blender background mode. Units are metres.
The kit uses Godot coordinates. Blender objects are Z-up. Bake repeated
relief once in orthographic projection and reuse it on all instances.
"""
import bpy, bmesh, math, json, struct, zlib
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
from pathlib import Path
import numpy as np
from math import sin, cos, pi
root=Path(__file__).resolve().parents[1]
out=root/'models/interiors'
art=root/'art/Interiors'
for path in (out, art, root/'.godot'):path.mkdir(parents=True,exist_ok=True)
(art/'.gdignore').touch()
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
def collection(name):
    c=bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(c)
    return c
high=collection('01 • High')
low=collection('02 • Game')
swatch=collection('03 • Atlas sources')
def v(p):return Vector((p[0],-p[2],p[1]))
ink='24272b'
rim='41464c'
metal='a9adb1'
white='edece6'
oak='b89672'
walnut='74523c'
black='101216'
lib={}
def mat(col):
    if col not in lib:
        m=bpy.data.materials.new(col)
        m.diffuse_color=[(int(col[k:k+2],16)/255)**2.2 for k in (0,2,4)]+[1]
        lib[col]=m
    return lib[col]
def start():
    global bm,cols
    bm=bmesh.new()
    cols=[]
def add(shape,p,d,c,edge=0,axis=None):
    tmp=bmesh.new()
    if shape=='box':
        bmesh.ops.create_cube(tmp,size=1)
    elif shape=='round':
        bmesh.ops.create_uvsphere(tmp,u_segments=32 if hi else 12,v_segments=20 if hi else 7,radius=.5)
    else:
        bmesh.ops.create_cone(tmp,cap_ends=True,cap_tris=False,segments=40 if hi else (28 if d[0]>.15 else 8),radius1=.5,radius2=.5,depth=1)
    tmp.transform(Matrix.Diagonal((d[0],d[2],d[1],1)))
    if edge:
        tmp.normal_update()
        bmesh.ops.bevel(tmp,geom=list(tmp.edges),offset=min(edge,min(d)*.46),segments=5 if hi else (3 if edge>.021 else 1),affect='EDGES',clamp_overlap=True,profile=.5)
    if axis is not None:tmp.transform(Vector((0,0,1)).rotation_difference(axis).to_matrix().to_4x4())
    tmp.transform(Matrix.Translation(v(p)))
    vv={x:bm.verts.new(x.co) for x in tmp.verts}
    if c not in cols:cols.append(c)
    for f in tmp.faces:
        face=bm.faces.new([vv[x] for x in f.verts])
        face.material_index=cols.index(c)
        face.smooth=shape=='round' or edge>.021 or (shape=='cyl' and len(f.verts)==4)
    tmp.free()
def box(x,y,z,w,h,d,c=ink,r=.002):add('box',(x,y,z),(w,h,d),c,r)
def ball(x,y,z,w,h,d,c):add('round',(x,y,z),(w,h,d),c)
def bar(a,b,r,c=ink):
    vec=v(b)-v(a)
    add('cyl',[(x+y)*.5 for x,y in zip(a,b)],(r*2,vec.length,r*2),c,0,vec.normalized())
def wire(points,r=.002,c=ink):
    if len(points)>4:
        for _ in range(2 if hi else 1):
            points=[points[0]]+[tuple(u*t+v*(1-t) for u,v in zip(a,b)) for a,b in zip(points,points[1:]) for t in [.75,.25]]+[points[-1]]
    for a,b in zip(points,points[1:]):bar(a,b,r,c)
def finish(name,group):
    bm.normal_update()
    mesh=bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for c in cols:mesh.materials.append(mat(c))
    obj=bpy.data.objects.new(name,mesh)
    group.objects.link(obj)
    return obj

# The high-poly keyboard has individual moulded switches and printed legends.
def keys():
    rows=['Esc 1 2 3 4 5 6 7 8 9 0 - = Back','Tab Q W E R T Y U I O P [ ] /','Caps A S D F G H J K L : ; Enter','Shift Z X C V B N M , . ? Shift','Ctrl Fn Alt _ Alt Fn < v >']
    for i,row in enumerate(rows):
        words=row.split()
        widths=[{'_':6,'Back':2,'Shift':2.5,'Caps':1.8,'Tab':1.6,'Enter':2.2,'Ctrl':1.5,'Alt':1.25}.get(k,1) for k in words]
        unit=.315/sum(widths)
        x=.1575
        z=.042-i*.021
        for key,w in zip(words,widths):
            x-=unit*w*.5
            box(x,.006,z,w*unit-.0018,.012,.019,'444951' if len(key)==1 else '34383d',.0028)
            if key!='_':legend(key,x,z)
            x-=unit*w*.5
    for j in range(14):
        x=.146-j*.02235
        box(x,.005,.060,.019,.01,.010,'383d43',.0015)
        legend('F'+str(j+1) if j<12 else ('Del' if j==12 else 'Ins'),x,.060)
    for j in range(3):
        for i in range(5):
            x=-.181-j*.0195
            z=.042-i*.021
            box(x,.006,z,.0176,.012,.019,'41454b',.002)
            legend(['/*-','789','456','123','0.+'][i][j],x,z)
def legend(key,x,z):
    cu=bpy.data.curves.new('Legend','FONT')
    cu.body=key
    cu.size=.009 if len(key)==1 else .0054
    cu.align_x='CENTER'
    cu.align_y='CENTER'
    ob=bpy.data.objects.new('print',cu)
    swatch.objects.link(ob)
    ob.location=v((x,.0121,z))
    ob.rotation_euler.z=pi
    texts.append(ob)
def deck():
    box(-.031,.002,.006,.399,.004,.129,ink,.002)
    keys()
def vent():
    box(0,.002,0,.2,.004,.2,'232527')
    for i in range(14):
        box(0,.005,.091-i*.014,.19,.006,.009,'999ca0',.0025)
def cloth():
    box(0,0,0,.2,.004,.2,'6b7072')
    for i in range(21):
        box(-.095+i*.0095,.003,0,.003,.004,.2,'87888a',.001)
        box(0,.003,-.095+i*.0095,.2,.004,.003,'828483',.001)
def png(name,pixels):
    h,w=pixels.shape[:2]
    chunk=lambda key,d:struct.pack('>I',len(d))+key+d+struct.pack('>I',zlib.crc32(key+d))
    (out/name).write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>2I5B',w,h,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(b''.join(b'\0'+line.tobytes() for line in pixels.astype(np.uint8)),8))+chunk(b'IEND',b''))
hi=True
texts=[]
albedo=np.full((512,1024,3),255.,float)
normal=np.full_like(albedo,[128,128,255])
def bake(name,func,x0,y0,w,h,cx,cz,sx,sz):
    start()
    func()
    obj=finish(name,swatch)
    vs=[v.co for v in obj.data.vertices]
    fs=[list(f.vertices) for f in obj.data.polygons]
    colors=[list(bytes.fromhex(cols[f.material_index])) for f in obj.data.polygons]
    bpy.context.view_layer.update()
    deps=bpy.context.evaluated_depsgraph_get()
    for t in texts:
        me=t.evaluated_get(deps).to_mesh()
        shift=len(vs)
        vs.extend([t.matrix_world @ vt.co for vt in me.vertices])
        fs.extend([[shift+i for i in f.vertices] for f in me.polygons])
        colors.extend([[229,229,221]]*len(me.polygons))
        t.evaluated_get(deps).to_mesh_clear()
        t.parent=obj
    texts.clear()
    tree=BVHTree.FromPolygons(vs,fs)
    for j in range(h):
        for i in range(w):
            pos,n,face,dist=tree.ray_cast((cx+(.5-(i+.5)/w)*sx,-cz+((j+.5)/h-.5)*sz,.04),(0,0,-1))
            if pos is None:continue
            normal[y0+j,x0+i]=[-n.x*127+128,-n.y*127+128,n.z*127+128]
            albedo[y0+j,x0+i]=np.array(colors[face])*(.70+.3*min(pos.z/.011,1))
    obj.location.x=x0*.002
    obj.location.y=2+y0*.002
bake('Keycaps',deck,0,0,1024,320,-.031,.006,.398,.128)
bake('Intake',vent,0,324,184,184,0,0,.199,.199)
bake('Weave',cloth,190,324,184,184,0,0,.199,.199)
rng=np.random.default_rng(42)
y,x=np.indices((512,512))
# Periodic noise. Opposite borders use the same control points.
def noise(nx,ny):
    a=rng.normal(size=(ny,nx))
    u=x*nx/512
    v=y*ny/512
    i=u.astype(int)
    j=v.astype(int)
    u-=i
    v-=j
    return (a[j,i]*(1-u)+a[j,(i+1)%nx]*u)*(1-v)+(a[(j+1)%ny,i]*(1-u)+a[(j+1)%ny,(i+1)%nx]*u)*v
grain=noise(4,95)*7+noise(9,220)*8+noise(4,27)*6+noise(11,300)*3+noise(260,256)*2
micro=noise(8,8)*5+noise(34,34)*3+noise(154,140)*5+noise(512,512)*9
def slope(grid):
    return np.roll(grid,1,axis=0)-np.roll(grid,-1,axis=0)
png('surface_tile.png',np.clip(np.stack((grain+128,micro+128,128+slope(grain)*2),axis=-1),0,255))
# Use the free lower-right portion of the 1024 x 512 atlas. These pages
# depict generic forms without copying any personal information.
paper=['f8f7e9','f8f7ea','f8f7eb','f8f7ec']
for k in range(4):
    sheet=albedo[336:484,390+k*110:494+k*110]
    sheet[:]=[237,238,234]
    sheet[10:14,10:79]=[64,91,114]
    sheet[18:20,10:94]=[156,169,172]
    for j in range(16):
        sheet[28+6*j:30+6*j,10:82+int(12*sin(j*7))]=[153,158,158]
    if k==1:
        sheet[32:106,7:96]=[206,224,231]
        for i in range(7):
            sheet[64+int(21*sin(i)):100,12+i*12:20+i*12]=[65,125,164] if i%2 else [194,148,86]
    if k==2:
        sheet[25:82,8:96]=[222,229,226]
        for j in range(6):sheet[27+j*9:33+j*9,10:83-j*5]=[62,113,142] if j!=3 else [216,165,68]
        sheet[87:95,10:90]=[113,148,160]
    if k==3:
        sheet[45:111,10:92]=[176,193,204]
        sheet[51:110:10,10:92]=[237,234,231]
        sheet[46:111,14:92:11]=[237,234,231]
        sheet[40:49,10:92]=[68,107,125]
    sheet[134:136,75:94]=[90,95,113]
fy,fx=np.indices((176,176))
a=np.arctan2(fy-88,fx-88)
r=np.hypot(fy-88,fx-88)
fan_grid=albedo[328:504,832:1008]
fan_grid[:]=[86,98,107]
fan_grid[np.cos(a*5+r*.044)>.05]=[158,179,193]
fan_grid[(np.cos(a*49)>.44)|(np.abs(r-51)<1.4)|(np.abs(r-72)<1.5)|(r>81)]=[234,236,238]
png('detail.png',np.clip(albedo,0,255))
png('detail_normal.png',np.clip(normal,0,255))

def tower():
    # Floor-mounted computer at the origin of the fire training exercise.
    for s in [-1,1]:
        for z in [-.158,.158]:
            bar((.077*s,0,z),(.077*s,.022,z),.016,black)
    box(0,.231,0,.209,.428,.42,'25282c',.007)
    box(0,.232,.213,.211,.43,.025,'34363b',.008)
    box(0,.368,.225,.178,.041,.005,'1b1e22')
    box(0,.368,.228,.159,.004,.002,black,0)
    box(.073,.354,.228,.014,.003,.002,metal,0)
    bar((-.071,.316,.224),(-.071,.316,.23),.014,rim)
    bar((-.071,.316,.23),(-.071,.316,.231),.01,ink)
    for x in [.02,.05]:
        box(x,.317,.226,.017,.008,.002,metal,0)
        box(x,.317,.227,.015,.006,.002,black,0)
    for y in [.11,.23]:
        if hi:
            for i in range(14):
                box(0,y+(i-6.5)*.008,.228,.169,.005,.005,ink,.0015)
        else:box(0,y,.227,.169,.112,.004,'777777',0)
    for s in [-1,1]:
        box(s*.105,.23,-.009,.004,.399,.384,'303339',.001)
        for z in [-.182,.165]:
            for y in [.047,.413]:
                bar((s*.107,y,z),(s*.109,y,z),.004,rim)
        if hi:
            for j in range(14):
                box(s*.109,.26+(j-6.5)*.01,-.06,.005,.005,.14,ink,.002)
        else:box(s*.108,.26,-.06,.003,.14,.14,'777777',0)
    box(0,.361,-.215,.171,.069,.013,black)
    wire([(.051,.36,-.217),(.051,.351,-.266),(.05,.12,-.282),(.04,.006,-.29),(-.079,.005,-.32),(-.21,.005,-.27),(-.32,.005,-.37)],.004)

# Small room details. All points are in metres, in Godot coordinates.
def phone():
    # Front of the telephone points along -Z like the PC keyboard.
    box(0,.013,0,.216,.026,.183,ink,.009)
    box(-.026,.033,.041,.135,.046,.086,rim,.009)
    box(-.026,.057,.04,.108,.002,.061,'bac1ba',0)
    box(-.026,.059,.04,.089,.002,.048,'516259',0)
    for row in range(4):
        for col in range(3):
            box(-.073+.025*col,.029,-.018-.018*row,.019,.008,.011,'676969',.002)
        box(.014,.029,-.018-.018*row,.024,.009,.011,['333a40','484f52','45675b','783e37'][row])
    for i in [-1,1]:
        box(.072,.048,i*.072,.053,.046,.05,black,.014)
    box(.072,.066,0,.043,.03,.196,ink,.012)
    for i in range(4):box(-.084+i*.036,.03,-.002,.012,.005,.004,metal,0)
    # Looped cord on the desk.
    wire([(.076,.046,-.089),(.114,.016,-.134),(.16,.006,-.11),(.154,.005,-.055),(.127,.005,-.013),(.103,.013,.037)],.003,black)
    wire([(0,.013,.083),(.012,.005,.15),(-.091,.004,.167),(-.1,.004,.116),(-.083,.016,.086)],.002,ink)

def stationery():
    box(0,.004,0,.155,.008,.203,'335377',.002)
    box(0,.01,-.002,.149,.006,.199,'ece9dc',0)
    box(0,.014,0,.144,.001,.192,'f9f6e7',0)
    for i in range(9):box(.001,.0147,.072-.014*i,.113,.0003,.0006,'b6c7cb',0)
    bar((-.069,.019,-.06),(.044,.019,.028),.004,'243a77')
    bar((-.069,.019,-.06),(-.05,.019,-.045),.0042,metal)
    box(.12,.006,.035,.064,.012,.069,'ebde81',0)
    box(.115,.003,-.051,.054,.004,.056,'adceb0',0)
    for i in range(6):bar((-.069,.009,.073-i*.028),(-.069,.016,.073-i*.028),.002,metal)

def fan():
    box(0,.009,0,.172,.018,.142,'e8e7de',.008)
    box(0,.085,.026,.035,.15,.035,'dbdbd5',.012)
    bar((0,.198,-.012),(0,.198,.078),.043,'deded8')
    bar((0,.198,-.051),(0,.198,.028),.122,'a1aab2')
    # A fine radial grille baked into the common sheet on a single quad.
    cols.append('fefaf5')
    circle=[bm.verts.new(v((.123*cos(-a*pi/20),.198+.123*sin(-a*pi/20),-.052))) for a in range(40)]
    bm.faces.new(circle).material_index=cols.index('fefaf5')
    bar((0,.198,-.061),(0,.198,-.05),.037,'f0eee9')
    bar((0,.198,-.062),(0,.198,-.061),.018,'abb4bc')
    for i in range(3):box(-.019+i*.019,.019,-.035,.014,.005,.012,['5c81a0','bfbfc4','bfbfc4'][i])
    wire([(0,.028,.026),(.042,.006,.112),(-.044,.003,.15),(-.123,.004,.116),(-.182,.003,.13)],.0025,white)
    if hi:
        for i in range(56):
            a=i*2*pi/56
            bar((.029*cos(a),.198+.029*sin(a),-.055),(.122*cos(a),.198+.122*sin(a),-.055),.001,white)

def notes():
    # The cluster faces +Z and mounts on a side wall.
    for j,(x,y,k) in enumerate([(-.82,.14,1),(-.58,.18,0),(-.34,.12,2),(-.82,-.18,0),(-.57,-.15,3),(-.333,-.2,0),(.34,.14,3),(.575,.16,2),(.812,.16,0),(.34,-.19,0),(.575,-.17,1),(.812,-.175,0)]):
        box(x+.006,y-.009,.001,.211,.298,.001,'b7b1a8',0)
        box(x,y,.005,.21,.297,.002,paper[k],0)
        bar((x,y+.137,.006),(x,y+.137,.011),.005,['586d82','a05443','e1dbca'][j%3])
    # Teal moulding, recessed silvered insert, hanging cord.
    for depth,w,h,r,c in [(.024,.397,.699,.039,'195b61'),(.047,.352,.654,.018,'aabcb9')]:
        box(0,0,depth,w,h,.046,c,r)
    wire([(-.115,.341,.013),(0,.518,.005),(.115,.341,.013)],.001,'a59980')
    box(0,.52,.007,.009,.009,.01,rim,0)

def blinds():
    box(0,1.515,0,1.80,.035,.046,'e3e4df',.002)
    for j in range(7):
        x=-.831+j*.09
        box(x,.758,.003+.005*(j%2),.089,1.472,.009,['c9d0cc','e1e4dd','d6dcd8'][j%3],.001)
        box(x-.036,.755,.009+.005*(j%2),.016,1.457,.004,'bcc4bf',0)
        box(x,.042,.01,.084,.018,.005,'d0d6cf',0)
    bar((-.854,.032,.018),(-.242,.032,.018),.0016,'e2e6e4')
    for x in [-.93,-.92]:bar((x,.35,.01),(x,1.51,.01),.0016,'e2e6e4')

def plant():
    for i in range(4):
        bar((0,i*.033,0),(0,i*.033+.034,0),.056+i*.006,'d2c2ab')
    bar((0,.13,0),(0,.143,0),.08,'ece4d6')
    bar((0,.143,0),(0,.145,0),.073,'483b2d')
    for j in range(7):
        a=j*2.4
        x,z=cos(a)*.139,sin(a)*.117
        h=.55-j*.043
        bar((0,.14,0),(x,h,z),.003,'4e723c')
        for i in range(6):
            t=.3+i*.13
            center=Vector((x*t,.14+t*(h-.14),z*t))
            b=a+(-1 if i%2 else 1)*1.2
            d=Vector((cos(b)*.093,.079,sin(b)*.093))
            side=Vector((d.z,0,-d.x))*.36
            c=['39603a','5b793d','304d2e','709449'][(i+j)%4]
            if c not in cols:cols.append(c)
            pts=[bm.verts.new(v(p)) for p in (center,center+d*.51+side,center+d,center+d*.51-side,center+d*.59+Vector((0,.019,0)))]
            for n in range(4):
                f=bm.faces.new([pts[n],pts[(n+1)%4],pts[4]])
                f.material_index=cols.index(c)

def shelving():
    # Freestanding steel file cabinet. Front faces +Z.
    steel='99a4ad'
    for x in [-.42,.42]:box(x,.969,0,.022,1.922,.38,steel)
    box(0,.96,-.183,.84,1.916,.014,'616d78',0)
    for y in [.054,.77,1.163,1.571,1.925]:box(0,y,0,.866,.024,.382,steel)
    for x in [-.21,.21]:
        box(x,.41,.18,.406,.682,.022,'88959f')
        bar((x*.27,.41,.192),(x*.27,.41,.222),.012,ink)
    for row in range(2):
        for i in range(12-row*3):
            x=-.37+i*.061
            h=.302+.021*sin(i*17)
            y=[.783,1.175][row]
            col=['394960','a8b3bd','384766','905244','28737d','c0b19d','506248'][i%7]
            box(x,y+h/2,.023,.052,h,.263,col,0)
            box(x,y+.195,.156,.039,.087,.004,white,0)
            box(x,y+.218,.159,.031,.006,.002,ink,0)
            bar((x,y+.056,.154),(x,y+.056,.159),.009,ink)
    for i in range(6):
        box(.21+.014*sin(i),1.602+i*.037,.024,.316,.036,.248,['ac936c','d5cebf','eedebb'][i%3],0)
    for i in range(4):box(-.216,1.605+i*.045,0,.30,.044,.28,[rim,'bcafa0'][i%2],0)
def pc():
    # Inventory labels and a webcam, like those on the reference monitors.
    for x,y,w,h in [(.182,.437,.064,.025),(-.19,.424,.048,.034),(-.025,.288,.05,.043)]:
        z=.09 if abs(x)<.1 else -.029
        box(x,y,z,w,h,.001,'c3c9c8',0)
        for j in range(3):box(x,y+h*.25-.005*j,z+.0007,w*(.81-.15*j),.002,.0005,'516066',0)
    box(.0,.481,-.042,.078,.021,.026,ink,.004)
    bar((0,.483,-.056),(0,.483,-.061),.008,black)
    box(.0,.476,-.021,.035,.041,.013,rim)

    # Local front faces negative Z. Leave the active Godot screen in place.
    box(0,.319,-.048,.533,.323,.036,'202328',.007)
    box(0,.319,-.022,.375,.229,.035,'32353b',.012)
    box(0,.155,-.066,.52,.018,.002,ink,.0008)
    box(0,.16,-.0675,.036,.002,.001,metal,0)
    for i in range(4):box(-.195-i*.012,.155,-.067,.008,.001,.001,'91959b',0)
    box(-.249,.155,-.067,.006,.0017,.001,'71ceff',0)
    for s in [-1,1]:
        box(s*.135,.32,-.003,.069,.159,.004,'777777',0)
        for y in [.255,.38]:bar((s*.08,y,-.006),(s*.08,y,-.002),.003,black)
    box(0,.315,.004,.105,.10,.022,rim,.008)
    box(0,.169,.018,.065,.295,.042,'30343a',.009)
    box(0,.112,-.005,.049,.17,.005,'565a60')
    bar((0,.001,0),(0,.017,0),.118)
    bar((0,.017,0),(0,.022,0),.108,rim)
    box(-.015,.006,-.265,.419,.012,.144,ink,.005)
    if hi:
        start_at=len(bm.verts)
        keys()
        for pt in list(bm.verts)[start_at:]:pt.co+=v((.016,.01,-.271))
        for t in texts:t.location+=v((.016,.01,-.271))
    else:box(-.015,.015,-.265,.398,.009,.128,'010101',.0009)
    box(-.310,.002,-.244,.139,.004,.195,'3a4049',.002)
    ball(-.309,.019,-.247,.063,.038,.106,'393f47')
    box(-.309,.034,-.23,.003,.005,.05,black,0)
    bar((-.315,.036,-.223),(-.303,.036,-.223),.006,'94989c')
    wire([(-.31,.015,-.198),(-.306,.005,-.157),(-.28,.005,-.12),(-.25,.004,-.075),(-.26,.004,.05),(-.19,.004,.135),(-.08,.004,.146),(-.042,.013,.133),(-.05,.174,.09)],.0016)
    wire([(0,.007,-.199),(.035,.005,-.163),(.11,.005,-.136),(.135,.004,-.086),(.14,.004,.015),(.081,.004,.14),(.043,.015,.129),(.047,.18,.09)],.002)
    wire([(.09,.22,-.008),(.09,.1,.036),(.07,.02,.084),(.05,.005,.152),(.06,.005,.245),(.067,-.12,.294)],.004)
    # Compact system unit under the display, on the back of its stand.
    box(0,.235,.066,.177,.168,.045,'27292d',.005)
    box(0,.235,.089,.148,.137,.003,'777777',0)
    box(.079,.26,.089,.005,.047,.002,metal,0)
    for y in [.19,.205]:box(.079,y,.09,.005,.011,.002,black,0)
def desk(w=1.3,side=1):
    cx=.4
    z=-w/2
    box(cx,.739,z,.8,.032,w,oak,.005)
    box(cx,.724,z,.795,.004,w-.004,walnut,.001)
    for edge in [-.5,.5]:
        a=z+edge*(w-.085)
        box(cx,.364,a,.702,.712,.025,'927254',.003)
        for x in [.105,.69]:
            bar((x,0,a),(x,.015,a),.023,ink)
            for h in [.659,.595]:
                bar((x,h,a-.014),(x,h,a+.014),.0055,'6a4c34')
    box(.4+.286*side,.511,z,.021,.418,w-.11,'84674e',.003)
    bar((.4-.285*side,.754,z-.32),(.4-.285*side,.756,z-.32),.035,rim)
    box(.4-.285*side,.757,z-.32,.014,.002,.042,ink,.0005)
def wardrobe():
    for s in [-1,1]:
        box(0,1.064,s*.588,.50,1.97,.024,'65727e')
        box(0,.058,s*.56,.46,.116,.03,ink)
    box(.239,1.03,0,.022,1.98,1.17,'67737c')
    for y in [.095,.43,1.63,2.035]:box(0,y,0,.49,.025,1.16,'929da5')
    bar((0,1.52,-.58),(0,1.52,.58),.015,metal)
def leaf(s):
    box(-.012,.948,s*.298,.024,1.894,.595,'949fa8',.003)
    for h in [.79,.98]:
        bar((-.022,h,s*.537),(-.057,h,s*.537),.006,metal)
    bar((-.057,.79,s*.537),(-.057,.98,s*.537),.006,metal)
    for y in [.1,.94,1.8]:
        box(.004,y,s*.024,.012,.046,.04,metal)
def cabinet(open_shelf):
    h=1.22 if open_shelf else .655
    for x in [-.44,0]:box(x,h*.5,-.22,.021,h,.47,'75818a')
    box(-.22,h*.5,.005,.436,h,.015,'4e5660')
    step=(h-.05)/3
    for i in range(4):box(-.22,.034+step*i,-.22,.45,.02,.47,'94a2aa')
    for j in range(3):
        y=.05+j*step
        if open_shelf:
            for i in range(5+j):
                x=-.375+i*.05
                box(x,y+.14,-.29,.045,.28,.267,['29323c','536476','6a2c23'][j])
                box(x,y+.18,-.424,.037,.081,.002,white,0)
                bar((x,y+.05,-.424),(x,y+.05,-.426),.008,ink)
        else:
            box(-.22,y+step/2,-.448,.41,step-.008,.021,'97a2ab')
            bar((-.27,y+.11,-.473),(-.17,y+.11,-.473),.006,metal)
            for x in [-.26,-.18]:bar((x,y+.11,-.449),(x,y+.11,-.473),.005,metal)
def portfolio():
    box(.084,.003,0,.376,.011,.289,'283746',.004)
    box(.085,.012,0,.361,.01,.28,'e5dcc4')
    box(.084,.019,0,.376,.005,.289,'344353')
    box(-.082,.013,0,.028,.023,.287,'1c242d')
    box(.13,.022,.028,.133,.001,.057,'dbcba7',0)
    for i in range(4):box(.13,.023,.041-.008*i,.096-i*.009,.0005,.002,walnut,0)
    bar((.24,.026,.07),(.24,.026,-.08),.004,ink)
    bar((.24,.026,.047),(.24,.026,.071),.0043,metal)
def bench():
    for s in [-1,1]:
        for z in [-.245,.245]:
            bar((s*.738,0,z),(s*.738,.452,z),.016,metal)
            bar((s*.738,0,z),(s*.738,.021,z),.02,ink)
        bar((s*.738,.34,-.245),(s*.738,.34,.245),.019,metal)
        box(s*.794,.545,0,.122,.34,.61,'302b2b',.05)
        bar((s*.799,.37,-.232),(s*.799,.58,-.232),.014,metal)
    box(0,.396,-.055,1.51,.166,.525,'29272a',.049)
    box(0,.656,.218,1.49,.472,.148,'242326',.057)
    for x in [-.377,0,.377]:
        box(x,.478,-.079,.003,.004,.381,'19191b',.001)
        box(x,.662,.144,.003,.326,.004,'19191b',.001)
    for x in [-.72,.72]:bar((x,.41,.308),(x,.81,.308),.013,metal)
def ficus():
    for i in range(8):
        bar((0,.01+i*.043,0),(0,.054+i*.043,0),.128+i*.009,'c8b6a3')
    bar((0,.348,0),(0,.36,0),.18,'3c2b20')
    for j in range(5):
        a=j*2.41
        x,z=.17*cos(a),.17*sin(a)
        h=1.62-.158*j
        bar((0,.34,0),(x,h,z),.011,'735331')
        for k in range(14):
            b=k*2.4+a
            u,w=.185*cos(b),.185*sin(b)
            y=h-.045*k
            origin=Vector((x*y/h,y,z*y/h))
            tip=origin+Vector((u,.08,w))
            bar(origin,tip,.003,'47542b')
            across=Vector((-w,0,u))
            for t in [.42,.82,1.21]:
                mid=origin+(tip-origin)*t
                verts=[mid,mid+across*.23+Vector((u*.55,.056,w*.55)),mid+Vector((u*1.13,-.036,w*1.13)),mid-across*.23+Vector((u*.55,.056,w*.55)),mid+Vector((u*.55,.087,w*.55))]
                pts=[bm.verts.new(v(p)) for p in verts]
                col=['455b28','688235','304824','536430'][(j+k)%4]
                if col not in cols:cols.append(col)
                for q in range(4):
                    face=bm.faces.new([pts[q],pts[(q+1)%4],pts[4]])
                    face.material_index=cols.index(col)
def panel():
    for s in [-1,1]:
        box(s*.49,0,.01,.02,1.,.02,'dfdad2')
        box(0,s*.49,.01,.96,.02,.02,'dfdad2')
    for y in [-.21,.21]:bar((.425,y-.034,.013),(.425,y+.034,.013),.006,metal)
    bar((-.397,-.05,.035),(-.397,.056,.035),.008,metal)
    for y in [-.046,.051]:bar((-.397,y,.002),(-.397,y,.035),.007,metal)
def door_trim():
    for x in [.008,.872]:
        box(x,1,-.019,.018,2,.057,'554235')
    box(.44,1.991,-.019,.88,.018,.057,'554235')
    for z,s in [(.002,1),(-.042,-1)]:
        for y in [1.015,.94]:
            bar((.80,y,z),(.80,y,z+s*.013),.025,'b3975f')
        bar((.80,1.015,z),(.8,1.015,z+s*.059),.011,'bc9959')
        bar((.69,1.015,z+s*.059),(.80,1.015,z+s*.059),.01,'c4aa72')
        box(.8,.94,z+s*.014,.005,.016,.002,ink,0)
def lamp():
    box(.536,-.02,.04,1.08,.04,.112,'e4e4df')
    for z in [.015,.065]:
        bar((.027,-.052,z),(1.045,-.052,z),.017,'fffef0')
        for x in [.024,1.05]:box(x,-.048,z,.022,.046,.046,'c9c6c3')
def radiator():
    box(0,0,0,1.08,.57,.07,'dbd8cd',.012)
    for x in [-.51,.51]:box(x,0,.041,.034,.526,.017,'cbc8c3')
    box(0,0,.044,.97,.47,.025,'777777',0)
def workstation_extras():
    for i in range(3):
        box(0,.014+i*.03,0,.226,.027,.294,['324255','754639','c3b294'][i])
        box(.002,.014+i*.03,0,.225,.021,.29,'e5e2db')
    bar((-.025,.089,.086),(.034,.089,-.04),.004,ink)
    bar((-.025,.089,.086),(-.018,.089,.07),.004,metal)
    bar((.194,0,0),(.194,.11,0),.041,rim)
    bar((.194,.108,0),(.194,.111,0),.036,black)
    for j in range(6):bar((.194,.074,0),(.194+.03*cos(j),.177+.024*sin(j),.032*sin(j)),.004,[ink,'8b2923','325484'][j%3])
def panel_light():
    box(0,0,0,.596,.037,.596,'9d9891',.004)
    box(0,-.02,0,.571,.008,.571,'fffef0')
    for j in range(7):
        box(.078*(j-3),-.026,0,.009,.009,.56,'d4d4c9',.001)
def chair():
    # The seat faces local -Z, the back pivots at the lumbar support.
    for j in range(5):
        a=j*2*pi/5
        x,z=.258*cos(a),.258*sin(a)
        bar((0,.139,0),(x,.086,z),.018,'83878b')
        bar((x,.045,z),(x,.092,z),.011,rim)
        for s in [-1,1]:
            def axis(k):return (x+k*sin(a),.033,z-k*cos(a))
            bar(axis(s*.003),axis(s*.019),.032,ink)
            bar(axis(s*.018),axis(s*.02),.015,rim)
    bar((0,.113,0),(0,.35,0),.032,ink)
    bar((0,.306,0),(0,.43,0),.021,metal)
    box(0,.394,0,.32,.066,.29,ink,.014)
    box(0,.46,0,.486,.113,.468,'34363c',.047)
    box(0,.49,0,.472,.076,.455,'42444a',.036)
    wire([(0,.41,.10),(0,.442,.232),(0,.583,.242),(0,.9,.289)],.029,rim)
    for s in [-1,1]:
        x=s*.258
        bar((x,.46,.03),(x,.663,.03),.018,metal)
        box(x,.677,.02,.065,.042,.24,ink,.014)
        bar((s*.078,.96,.257),(s*.078,1.119,.274),.01,metal)
    box(0,.77,.233,.464,.475,.089,ink,.04)
    box(0,.772,.185,.424,.435,.052,'34383c',.025)
    box(0,.626,.165,.397,.126,.064,rim,.03)
    box(0,1.125,.222,.295,.155,.098,'2a2d32',.047)
    for j in range(4):
        box(0,.743+j*.062,.158,.364,.003,.003,ink,0)
    bar((0,.385,-.04),(.258,.34,-.04),.008,rim)
    box(.258,.342,-.04,.059,.018,.048,ink)
def wallplate(socket):
    box(0,-.006,0,.082,.012,.082,'c2bfba',.004)
    box(0,-.011,0,.079,.007,.079,'f8f6ee',.003)
    if socket:
        bar((0,-.015,0),(0,-.017,0),.026,'b5b5ad')
        bar((0,-.017,0),(0,-.018,0),.021,'e4e1d5')
        for s in [-1,1]:bar((s*.0095,-.017,0),(s*.0095,-.019,0),.003,ink)
    else:
        box(0,-.015,0,.058,.003,.058,rim,.001)
        box(0,-.017,0,.055,.008,.055,'f2efe9',.002)
        box(0,-.021,.018,.009,.001,.002,'9eacbf',0)
def cupboard():
    box(0,0,0,.56,1.85,1.224,'687681',.005)
    for s in [-1,1]:
        box(.29,0,s*.307,.021,1.828,.607,'9ca7b2')
        bar((.323,-.17,s*.052),(.323,.046,s*.052),.006,metal)
        for y in [-.17,.046]:bar((.296,y,s*.052),(.323,y,s*.052),.006,metal)
def corner():
    # Quarter-round extension between the two desks, matching table3.glb.
    steps=36 if hi else 10
    outline=[(-.0126,0.)]+[(.1135+.6739*cos(i*pi/(2*steps)),.1261+.6739*sin(i*pi/(2*steps))) for i in range(steps+1)]
    outline.insert(1,(.7874,0.))
    outline.append((-.0126,.8))
    cols.append(oak)
    rings=[[bm.verts.new(v((x,y,z))) for x,z in outline] for y in [0,-.0315]]
    for i in range(len(outline)):
        bm.faces.new([rings[0][i-1],rings[0][i],rings[1][i],rings[1][i-1]])
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[1])
    bm.normal_update()
    bmesh.ops.bevel(bm,geom=[e for e in bm.edges if abs(e.verts[0].co.z-e.verts[1].co.z)<.001],
                    offset=.004,profile=.5,segments=5 if hi else 1,affect='EDGES',clamp_overlap=True)
def speaker():
    bar((0,0,0),(0,-.045,0),.098,'e4dfd8')
    bar((0,-.045,0),(0,-.057,0),.084,'c1beb7')
    bar((0,-.057,0),(0,-.061,0),.077,'575450')
    for j in range(-7,8):
        box(0,-.065,.0096*j,2*math.sqrt(.077**2-(j*.0096)**2),.009,.005,'e5e3dc',.001)
kit={'Panel':panel_light,'Chair':chair,'Switch':lambda:wallplate(False),'Socket':lambda:wallplate(True),
     'Cupboard':cupboard,'Corner':corner,'Speaker':speaker,'Workstation':pc,'Desk':desk,'Return':lambda:desk(.9,-1),'Wardrobe':wardrobe,
     'Left':lambda:leaf(-1),'Right':lambda:leaf(1),'Drawers':lambda:cabinet(False),
     'Books':lambda:cabinet(True),'Folder':portfolio,'Bench':bench,'Ficus':ficus,
     'DoorTrim':door_trim,'Strip':lamp,'Radiator':radiator,'Files':workstation_extras,'Hydrant':panel,'Tower':tower,
     'Phone':phone,'Notes':notes,'Plant':plant,'Fan':fan,'Stationery':stationery,
     'Blinds':blinds,'Shelving':shelving}
payload={}
def occlusion(obj):
    m=obj.data
    tree=BVHTree.FromPolygons([p.co for p in m.vertices],[list(f.vertices) for f in m.polygons])
    result={}
    for f in m.polygons:
        center=f.center
        n=f.normal
        for i in f.vertices:
            k=(i,*(round(q,3) for q in n))
            if k in result:continue
            p=m.vertices[i].co.lerp(center,.055)+n*.00045
            value=0
            for j in range(24):
                h=(j+.5)/12-1
                a=j*2.399963
                d=math.sqrt(1-h*h)
                ray=Vector((d*cos(a),d*sin(a),h))
                t=ray.dot(n)
                if t<=0:continue
                distance=tree.ray_cast(p,ray,.23)[3]
                if distance is not None:value+=t*(1-distance/.23)
            result[k]=round(max(.43,1.-value*.098),3)
    return result
def export(obj):
    ao=occlusion(obj)
    mesh=obj.data
    atlas=mesh.uv_layers.new(name="SharedAtlas")
    shading=mesh.color_attributes.new(name="BakedTint",type='FLOAT_COLOR',domain='CORNER')
    mesh.calc_loop_triangles()
    data=[]
    for tri in mesh.loop_triangles:
        f=mesh.polygons[tri.polygon_index]
        c=cols[f.material_index]
        for index,loop in zip(tri.vertices,tri.loops):
            vert=mesh.vertices[index]
            x,z,y=vert.co
            u,w,t=mesh.corner_normals[loop].vector if f.use_smooth else f.normal
            uv=[.996,.992]
            # Special finishes use spare texels beyond the fan, so all of
            # the props can still share a single material and a single pass.
            if obj.name=='Blinds':
                uv=[.993,.992]
                color=c
            elif obj.name=='Notes' and c=='aabcb9':
                uv=[.996,.987]
                color=c
            elif c in paper and w<-.99:
                coords=[mesh.vertices[j].co for j in f.vertices]
                left=min(p.x for p in coords)
                top=max(p.z for p in coords)
                uv=[(391+110*paper.index(c)+102*(x-left)/.21)/1024,(337+146*(top-y)/.297)/512]
                color='f0efee'
            elif c=='fefaf5':
                uv=[(920+x*690)/1024,(416-(y-.198)*690)/512]
                color='edeeee'
            elif c=='010101' and t>.99:
                uv=[.5-(x+.015)/.398,(.5+z/.128-.265/.128)*.625]
                color='ffffff'
            elif c=='777777' and (abs(w)>.99 or (obj.name=='Tower' and abs(u)>.99)):
                coords=[mesh.vertices[i].co for i in f.vertices]
                def unit(axis):
                    a=[p[axis] for p in coords]
                    return (vert.co[axis]-min(a))/(max(a)-min(a))
                uv=[.005+.17*unit(0 if abs(w)>.99 else 1),.98-.34*unit(2)]
                color='ffffff'
            elif c in ('42444a','34383c','2a2d32','29272a','242326','302b2b'):
                # Reuse the same patch of baked weave over upholstered faces.
                uv=[.276+x*.096,.812+(z if abs(t)>.6 else y-.65)*.27]
                color=c
            else:color=c if c!='010101' else ink
            amount=ao[(index,*(round(q,3) for q in f.normal))]
            atlas.data[loop].uv=(uv[0],1-uv[1])
            shading.data[loop].color_srgb=[ch/255*amount for ch in bytes.fromhex(color)]+[1.]
            data.append([round(k,6) for k in [x,y,-z,u,t,-w,*uv]]+[color,amount])
    payload[obj.name]=data
for hi,group in [(False,low),(True,high)]:
    for i,(name,builder) in enumerate(kit.items()):
        start()
        builder()
        ob=finish(name+('_HP' if hi else ''),group)
        ob.location=(i%4*2.6,-(i//4)*2.6,0)
        for t in texts:t.parent=ob
        texts.clear()
        if not hi:export(ob)
        print(ob.name,len(ob.data.polygons))
high.hide_viewport=True
high.hide_render=True
(root/'.godot/kit.json').write_text(json.dumps(payload))
bpy.ops.wm.save_as_mainfile(filepath=str(art/'Office.blend'),compress=True)

