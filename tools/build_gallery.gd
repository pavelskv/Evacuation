extends SceneTree
## Godot --headless --script tools/build_gallery.gd
## Units in metres. Origin on the floor at the centre of the display wall.
const DIR := "res://models/interiors/"
const WHITE := Color("f6f2e9")
const NAVY := Color("192755")
const STEEL := Color("b5baba")
const OAK := Color("daa370")
const BLACK := Color("211f1f")
const LEATHER := Color("272829")
const GOLD := Color("ecc670")
const BOARD := Rect2(8,8,2032,512)
const DIPLOMA := Rect2(1944,688,96,208)
const MAGAZINES := Rect2(8,904,216,112)
const SIZE := Vector2(2048,1024)
enum { PAINT, WOOD, PRINT, METAL, SEAT, MIRROR, PANEL, GLASS, CONTACT, PORTRAIT }
var gallery := Node3D.new()
var body := StaticBody3D.new()
var batches := {}
var materials := {}
var offset := Transform3D.IDENTITY
var group := "Finish"

func begin_group(title:String,p:=Vector3.ZERO,angle:=0.) -> void:
	group = title
	offset = Transform3D(Basis(Vector3.UP,angle),p)

func batch(kind:int) -> SurfaceTool:
	var key := group
	if kind==GLASS: key="Glass"
	if kind==CONTACT: key="Shadows"
	if kind==MIRROR: key="Mirror"
	if kind==PANEL: key="Ceiling"
	if not batches.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		batches[key]=st
	return batches[key]

func point(st:SurfaceTool,p:Vector3,n:Vector3,tint:Color,kind:int,uv:=Vector2.ZERO) -> void:
	st.set_normal(offset.basis*n)
	# Alpha stores a material index, which lets each area share a draw.
	st.set_color(Color(tint,float(kind)/10.))
	st.set_uv(uv)
	st.add_vertex(offset*p)

func solid(pos:Vector3,size:Vector3) -> void:
	var col := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size=size
	col.shape=box_shape
	col.transform=offset*Transform3D(Basis.IDENTITY,pos)
	body.add_child(col)
	col.owner=gallery

func quad(pos:Vector3,u:Vector3,v:Vector3,kind:int,rect:=Rect2(0,0,2048,1024),tint:=Color.WHITE) -> void:
	var st := batch(kind)
	var n := u.cross(v).normalized()
	for uv:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
		point(st,pos+u*(uv.x-.5)+v*(.5-uv.y),n,tint,kind,(rect.position+rect.size*uv)/SIZE)

func shadow(x:float,z:float,w:float,d:float,strength:=.68) -> void:
	quad(Vector3(x,.009,z),Vector3.RIGHT*w,Vector3.FORWARD*d,CONTACT,Rect2(0,0,2048,1024),Color(strength,0.,0.))

# Rounded edges share a flat centre, with just two segments per bevel.
func box(p:Vector3,size:Vector3,tint:Color,kind:=PAINT,r:=0.) -> void:
	var st := batch(kind)
	var half := size*.5
	var inner := half-Vector3.ONE*r
	for n:Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]:
		var u := Vector3(n.z,n.x,n.y)
		var v := n.cross(u)
		var w := absf(half.dot(u))
		var h := absf(half.dot(v))
		var xx := [-w,-w+r,w-r,w] if r>0. else [-w,w]
		var yy := [-h,-h+r,h-r,h] if r>0. else [-h,h]
		for j in yy.size()-1:
			for i in xx.size()-1:
				for k in [0,2,3,0,3,1]:
					var q:Vector3=n*half+u*xx[i+(k&1)]+v*yy[j+(k>>1)]
					var base:=q.clamp(-inner,inner)
					var norm:=(q-base).normalized() if r>0. else n
					point(st,p+base+norm*r,norm,tint,kind)

func tube(a:Vector3,b:Vector3,r:float,tint:=STEEL,end:=-1.,kind:=METAL,sides:=8) -> void:
	var st := batch(kind)
	var axis := (b-a).normalized()
	var u := axis.cross(Vector3.RIGHT if absf(axis.x)<.9 else Vector3.UP).normalized()
	var v := axis.cross(u)
	var r2 := r if end<0 else end
	for i in sides:
		var phi := TAU*i/sides
		var s := u*cos(phi)+v*sin(phi)
		var t := u*cos(phi+TAU/sides)+v*sin(phi+TAU/sides)
		var face := (s+t).normalized()
		for q:Vector3 in [a+r*s,b+r2*s,b+r2*t,a+r*s,b+r2*t,a+r*t]:
			point(st,q,face,tint,kind)
		for q:Vector3 in [b,b+r2*t,b+r2*s]:point(st,q,axis,tint,kind)

func frame(x:float,y:float,z:float,w:float,h:float,rect:Rect2,dir:=1.) -> void:
	box(Vector3(x,y,z),Vector3(w+.012,h+.012,.018),WHITE)
	quad(Vector3(x,y,z+dir*.011),Vector3.RIGHT*w*dir,Vector3.UP*h,PRINT,rect)

func landings() -> void:
	for s in [-1.,1.]:
		var x:= 53.678 if s>0 else 35.803
		begin_group("Landings",Vector3(x-44.96,0,2.394))
		for j in 6:
			box(Vector3(0,.275+j*.55,0),Vector3(.422,.548,.42),Color("f1e7d3"))
		for dx in [-.21,.21]:
			for dz in [-.21,.21]:
				box(Vector3(dx,1.65,dz),Vector3(.022,3.3,.022),STEEL,METAL)
		if s>0:
			box(Vector3(0,1.39,.242),Vector3(.123,.124,.062),Color("c62c1d"),PAINT,.008)
			box(Vector3(0,1.387,.274),Vector3(.084,.061,.004),WHITE)
			box(Vector3(0,1.181,.215),Vector3(.096,.096,.008),WHITE)
			box(Vector3(0,1.181,.22),Vector3(.087,.087,.005),Color("d42c20"))
			tube(Vector3(0,1.181,.223),Vector3(0,1.181,.225),.026,WHITE,-1.,PAINT,12)

func finish() -> void:
	begin_group("Finish")
	for i in 2:
		var px:float=[48.57,52.53][i]-44.96
		box(Vector3(px,1.67,5.251),Vector3(.439,.607,.016),WHITE)
		quad(Vector3(px,1.67,5.237),Vector3.LEFT*.431,Vector3.UP*.599,PORTRAIT,Rect2(22+746*i,8,716,493))
	# Reveal the existing door and fire cabinets between rail sections.
	for ends:Vector2 in [Vector2(35.79,37.201),Vector2(38.267,45.785),Vector2(46.665,49.38),Vector2(50.516,54.74),Vector2(55.62,56.667)]:
		var mid:float=(ends.x+ends.y)*.5-44.96
		box(Vector3(mid,1.014,5.245),Vector3(ends.y-ends.x,.2,.042),OAK,WOOD,.004)
	for ends:Vector2 in [Vector2(35.79,45.785),Vector2(46.665,54.74),Vector2(55.62,56.667)]:
		box(Vector3((ends.x+ends.y)*.5-44.96,.079,5.242),Vector3(ends.y-ends.x,.158,.047),WHITE)
	for s in [-1.,1.]:
		box(Vector3(s*4.482,1.65,.015),Vector3(2.964,3.3,.03),OAK,WOOD)
		for x in [3.,5.956]:
			box(Vector3(s*x,1.65,.031),Vector3(.029,3.30,.027),STEEL,METAL)
		for j in 2:
			var px:float=s*4.52+(j-.5)*.94
			frame(px,1.905,.046,.44,.645,Rect2(8+256*(j+(2 if s>0 else 0)),536,240,352))
	for i in 20:
		box(Vector3((i-9.5)*.5964,.082,.032),Vector3(.594,.164,.045),WHITE)
	quad(Vector3(0,1.73,.028),Vector3.RIGHT*6.,Vector3.UP*3.14,MIRROR)
	frame(0,1.666,.065,4.44,1.12,BOARD)
	for i in [-2.17,0.,2.17]:
		for j in [1.14,2.19]:
			tube(Vector3(i,j,.075),Vector3(i,j,.083),.009,STEEL)
	quad(Vector3(-.22,3.288,2.632),Vector3.RIGHT*23.82,Vector3.BACK*5.264,PANEL)
	# Column cladding and two framed collection boxes.
	for s in [-1.,1.]:
		begin_group("Pillars",Vector3(s*2.9,0,2.47))
		box(Vector3(0,1.65,0),Vector3(.54,3.3,.54),OAK,WOOD)
		box(Vector3(0,.078,0),Vector3(.56,.156,.56),WHITE)
		for x in [-.26,.26]:
			for z in [-.26,.26]:
				box(Vector3(x,1.725,z),Vector3(.036,3.15,.036),STEEL,METAL)
		box(Vector3(s*.312,1.59,0),Vector3(.086,.438,.328),NAVY,PAINT,.008)
		quad(Vector3(s*.357,1.59,0),Vector3.FORWARD*.238*s,Vector3.UP*.39,PRINT,DIPLOMA)
		solid(Vector3(0,1.65,0),Vector3(.56,3.3,.56))
		shadow(0,0,1.17,1.17,.37)
	begin_group("Finish")
	# Mounted dispenser, sight glass, nozzle and trailing power cable.
	box(Vector3(4.05,1.423,.112),Vector3(.155,.332,.128),WHITE,PAINT,.028)
	box(Vector3(4.05,1.478,.175),Vector3(.022,.165,.012),BLACK,PAINT,.005)
	box(Vector3(4.05,1.328,.177),Vector3(.108,.072,.023),BLACK,PAINT,.011)
	tube(Vector3(4.05,1.57,.107),Vector3(4.05,1.636,.107),.044,WHITE,.016,PAINT)
	var prev := Vector3(3.985,1.36,.069)
	for i in 13:
		var p := Vector3(4.087-.102*cos(PI*i/12.),1.1-.223*sin(PI*i/12.),.066)
		tube(prev,p,.0038,WHITE,-1.,PAINT,5)
		prev=p
	tube(prev,Vector3(4.18,1.297,.071),.0038,WHITE,-1.,PAINT,5)
	tube(Vector3(4.18,1.297,.071),Vector3(4.12,1.307,.071),.0038,WHITE,-1.,PAINT,5)
	for i in 7:
		var x:float=(i-3)*.885
		tube(Vector3(x,3.271,.644),Vector3(x,3.29,.644),.049,STEEL)
		tube(Vector3(x,3.268,.644),Vector3(x,3.272,.644),.036,WHITE,-1.,PAINT)
	box(Vector3(2.66,1.52,.112),Vector3(.335,.52,.16),NAVY,PAINT,.01)
	quad(Vector3(2.66,1.52,.194),Vector3.RIGHT*.277,Vector3.UP*.448,PRINT,Rect2(1944,688,96,208))

func trophy(x:float,y:float,z:float,h:float,col:Color) -> void:
	var o := Vector3(x,y,z)
	var r := h*.216
	box(o+Vector3.UP*h*.066,Vector3(1.48*r,h*.132,r*1.35),BLACK)
	box(o+Vector3(0,h*.07,r*.69),Vector3(r*1.07,h*.081,.003),GOLD)
	for p:Vector4 in [Vector4(.13,.26,.61,.28),Vector4(.26,.57,.18,.24),Vector4(.57,.74,.3,.79),Vector4(.74,.96,.79,1.),Vector4(.96,1.,1.08,1.08)]:
		tube(o+Vector3.UP*p.x*h,o+Vector3.UP*p.y*h,r*p.z,col,r*p.w)
	if h>.26:
		for s in [-1.,1.]:
			var a := o+Vector3(s*r*.53,h*.66,0)
			var b := o+Vector3(s*r*1.34,h*.86,0)
			tube(a,b,.004,col,-1.,METAL,5)
			tube(b,o+Vector3(s*r*.94,h*.92,0),.004,col,-1.,METAL,5)

func cabinet(side:float) -> void:
	begin_group("Vitrines",Vector3(side*3.391,0,0))
	for y in [.084,2.115]:
		box(Vector3(0,y,.298),Vector3(.592,.074,.524),OAK,WOOD,.009)
		box(Vector3(0,y+.036,.298),Vector3(.554,.014,.5),OAK,WOOD)
	for x in [-.26,.26]:
		for z in [.065,.525]:
			box(Vector3(x,.038,z),Vector3(.045,.076,.046),BLACK)
			box(Vector3(x,1.096,z),Vector3(.011,1.97,.011),STEEL,METAL)
		quad(Vector3(x,1.1,.295),Vector3.FORWARD*.46,Vector3.UP*1.96,GLASS)
		tube(Vector3(x*.55,2.057,.35),Vector3(x*.55,2.08,.35),.038,Color.WHITE,-1.,PAINT)
	quad(Vector3(0,1.1,.528),Vector3.RIGHT*.52,Vector3.UP*1.96,GLASS)
	quad(Vector3(0,1.1,.072),Vector3.RIGHT*.52,Vector3.UP*1.96,PRINT,Rect2(1688 if side<0 else 1816,536,112,480))
	for i in 4:
		var y:=.13+.437*i
		box(Vector3(0,y,.292),Vector3(.52,.009,.46),Color("79847e"),METAL)
		if i==3:
			trophy(0,y,.261,.443,STEEL if side<0 else GOLD)
			for d in [-1.,1.]:
				tube(Vector3(.081*d,y+.42,.32),Vector3(-.02*d,y+.184,.321),.009,Color("284c94") if side<0 else Color("ae2723"),-1.,PAINT,5)
		else:
			for j in 3:
				trophy((j-1)*.161,y,.325+.05*(j%2),.19+.033*((i*3+j*2+int(side)+1)%6),STEEL if (i+j)%4==1 else GOLD)
	shadow(0,.31,1.,.91,.47)
	solid(Vector3(0,1.075,.30),Vector3(.58,2.15,.51))

func seat(seat_x:float,angle:float,width:float) -> void:
	begin_group("Lounge",Vector3(seat_x,0,.59),angle)
	var half := width*.5
	var sofa := width>1.
	box(Vector3(0,.207,0),Vector3(width-.024,.106,.755),BLACK,SEAT,.032)
	box(Vector3(0,.335,.062),Vector3(width-.28,.208,.658),LEATHER,SEAT,.076)
	box(Vector3(0,.55,-.291),Vector3(width-.08,.538,.193),LEATHER,SEAT,.088)
	if sofa:
		box(Vector3(0,.642,-.222),Vector3(width-.165,.327,.186),Color("303135"),SEAT,.089)
		for x in [-.54,0.,.54]:
			tube(Vector3(x,.424,-.133),Vector3(x,.533,-.133),.014,STEEL)
	for s in [-1.,1.]:
		var sx:float=s*(half-.083)
		for z in [-.282,.298]:
			tube(Vector3(sx,.001,z),Vector3(sx,.182,z),.027 if sofa else .014,STEEL,.032)
			tube(Vector3(sx,.001,z),Vector3(sx,.011,z),.036 if sofa else .017,STEEL)
			if sofa:tube(Vector3(sx,.23,z),Vector3(sx,.554,z),.018,STEEL)
		if sofa:
			box(Vector3(sx,.57,.059),Vector3(.152,.127,.707),LEATHER,SEAT,.056)
			box(Vector3(sx,.33,.063),Vector3(.14,.213,.651),LEATHER,SEAT,.044)
		else:
			# Taper the sides into the pitched back of the tub chair.
			box(Vector3(sx,.432,.008),Vector3(.162,.489,.749),LEATHER,SEAT,.079)
			var previous := offset
			offset=offset*Transform3D(Basis(Vector3.RIGHT,.224),Vector3(sx,.619,-.013))
			box(Vector3.ZERO,Vector3(.164,.222,.757),LEATHER,SEAT,.08)
			offset=previous
	solid(Vector3(0,.405,0),Vector3(width,.81,.76))
	shadow(0,0,width*1.46,1.33,.58)

func table() -> void:
	begin_group("Lounge",Vector3(2.335,0,.59))
	box(Vector3(0,.462,0),Vector3(.574,.028,.58),Color("704732"))
	box(Vector3(0,.51,0),Vector3(.604,.012,.595),Color("576365"),METAL)
	for x in [-.25,.25]:
		for z in [-.237,.237]:
			var foot := Vector3(x,.008,z)
			var bend := Vector3(x*.72,.343,z)
			tube(foot,bend,.011)
			tube(bend,Vector3(x,.511,z),.011)
	for j in 5:
		begin_group("Lounge",Vector3(2.335+(j%2-.5)*.216,.522+.009*j,.54+.06*j),j*.69)
		box(Vector3.ZERO,Vector3(.206,.008,.263),WHITE)
		quad(Vector3.UP*.005,Vector3.RIGHT*.205,Vector3.FORWARD*.262,PRINT,MAGAZINES)
	begin_group("Lounge",Vector3(2.335,0,.59))
	solid(Vector3(0,.27,0),Vector3(.60,.54,.60))
	shadow(0,0,.95,.91,.45)

func landing_decals() -> void:
	# Both flights descend toward -Z, on opposite sides of the landing.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var decals:=load("res://models/level/DECAL.glb").instantiate() as Node3D
	st.set_material(decals.get_node("CorridorDirections").get_active_material(0))
	for side in [-1.,1.]:
		var x:=53.678 if side>0 else 35.803
		var center:=Vector3(x+side*.218,-5.78,-2.87)
		var rect:=Rect2(516,268 if side>0 else 137,246,116)
		for uv:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			st.set_normal(Vector3.RIGHT*side)
			st.set_uv((rect.position+rect.size*uv)/1024.)
			st.add_vertex(center+Vector3(0,(.5-uv.y)*.18,(.5-uv.x)*side*.366))
	decals.free()
	var err:=ResourceSaver.save(st.commit(),DIR+"landing_signs.res",ResourceSaver.FLAG_COMPRESS)
	assert(err==OK)

func _initialize():
	landing_decals()
	gallery.name="CentralGallery"
	body.name="Furniture"
	gallery.add_child(body)
	body.owner=gallery
	finish()
	landings()
	seat(0.,0.,1.72)
	for s in [-1.,1.]:
		cabinet(s)
		seat(s*1.437,-s*.20,.91)
	table()
	for key in batches:
		var shader := "gallery"
		if key=="Mirror": shader="gallery_mirror"
		if key=="Glass" or key=="Shadows":shader="gallery_glass"
		if not materials.has(shader):
			var mat := ShaderMaterial.new()
			mat.shader=load(DIR+shader+".gdshader")
			assert(mat.shader)
			if shader!="gallery_glass":
				mat.set_shader_parameter("atlas",load(DIR+"gallery.png"))
				mat.set_shader_parameter("grain",load(DIR+"surface_tile.png"))
			if shader=="gallery":
				mat.set_shader_parameter("portraits",load("res://models/level/4_et_por_posters.png"))
			materials[shader]=mat
		var st:SurfaceTool=batches[key]
		st.set_material(materials[shader])
		st.index()
		var item := MeshInstance3D.new()
		item.mesh=st.commit()
		item.name=key
		item.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		item.visibility_range_end=36. if key in ["Ceiling","Finish","Pillars","Mirror"] else 24.
		if key in ["Shadows","Glass"]: item.visibility_range_end=16.
		gallery.add_child(item)
		item.owner=gallery
		print(key," ",item.mesh.surface_get_array_index_len(0)/3.," triangles")
	var packed:=PackedScene.new()
	var err:=packed.pack(gallery)
	assert(err==OK)
	err=ResourceSaver.save(packed,DIR+"gallery.scn",ResourceSaver.FLAG_COMPRESS)
	assert(err==OK)
	gallery.free()
	quit()

