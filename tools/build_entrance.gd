extends "res://tools/build_gallery.gd"
## Offline mesh build for Et_4. X/Z align with 4_et, Y starts at the tiled lobby floor.
## godot --headless --script tools/build_entrance.gd
const FABRIC := PORTRAIT
const SCREEN := 10
const VINYL := Color("302d2b")
const CASE := Color("191a1c")

func bench(center:float, width:float) -> void:
	# 2.15 m and 1.72 m recesses either side of the historical photo panel.
	begin_group("Seating",Vector3(center,0,-10.185))
	var side := width*.5-.064
	box(Vector3(0,.387,0),Vector3(width,.149,.568),VINYL,SEAT,.036)
	box(Vector3(0,.717,.212),Vector3(width-.192,.232,.148),VINYL,SEAT,.043)
	for s in [-1.,1.]:
		var x:float=side*s
		box(Vector3(x,.682,0),Vector3(.137,.247,.57),VINYL,SEAT,.047)
		for z in [-.222,.222]:
			var foot:=Vector3(x,.003,z)
			shadow(x,z,.136,.132,.43)
			tube(foot,Vector3(x,.327,z),.022,STEEL,-1.,METAL,12)
			tube(foot,foot+Vector3.UP*.017,.022,CASE,-1.,PAINT)
			tube(Vector3(x,.454,z),Vector3(x,.577,z),.017)
		tube(Vector3(x,.307,-.227),Vector3(x,.307,.227),.014)
	# Stitched channels on the front, seat and back cushion.
	for i in range(-3,4):
		var x:=width*i/8.
		box(Vector3(x,.387,-.284),Vector3(.002,.097,.002),BLACK)
		box(Vector3(x,.462,-.019),Vector3(.002,.002,.433),BLACK)
	for s in [-1.,1.]:
		box(Vector3(s*width*.154,.718,.138),Vector3(.002,.162,.002),BLACK)
	solid(Vector3(0,.417,0),Vector3(width,.834,.58))
	shadow(0,0,width*1.36,1.08,.54)

func niche_trim(left:float,right:float) -> void:
	begin_group("Joinery",Vector3((left+right)*.5,0,-9.73))
	# Recess ceiling meets the original suspended grid at -10.73.
	quad(Vector3(0,3.299,-.501),Vector3.RIGHT*(right-left),Vector3.BACK*1.002,PAINT,Rect2(0,0,2048,1024),Color("e3dace"))
	box(Vector3(0,.082,-.012),Vector3(right-left,.164,.024),WHITE)
	for s in [-1.,1.]:
		box(Vector3(s*((right-left)*.5-.011),.082,-.51),Vector3(.022,.164,.98),WHITE)

func console_table() -> void:
	begin_group("Exhibit",Vector3(47.162,0,-11.245))
	box(Vector3(0,.433,0),Vector3(.53,.025,.402),OAK,WOOD)
	quad(Vector3(0,.496,0),Vector3.RIGHT*.636,Vector3.FORWARD*.518,GLASS)
	for s in [-1.,1.]:
		tube(Vector3(s*.316,.496,-.258),Vector3(s*.316,.496,.258),.004,Color("586c67"))
		tube(Vector3(-.316,.496,s*.258),Vector3(.316,.496,s*.258),.004,Color("586c67"))
		for t in [-1.,1.]:
			var start:=Vector3(s*.266,.009,t*.211)
			tube(start-Vector3.UP*.009,start,.014,BLACK)
			for i in range(1,7):
				var u:=i/6.
				var tip:=Vector3(s*(.266-.132*u*u),.009+.415*u,t*(.211-.054*u))
				tube(start,tip,.009,STEEL,-1.,METAL,6)
				start=tip
			tube(Vector3(s*.21,.437,t*.149),Vector3(s*.21,.498,t*.149),.011)
	# Leaflets and a small lidded container on the glass.
	for j in 3:
		begin_group("Exhibit",Vector3(47.11,.502+j*.006,-11.33),.19*j-.13)
		box(Vector3.ZERO,Vector3(.258,.005,.179),WHITE)
		quad(Vector3(0,.003,0),Vector3.LEFT*.252,Vector3.BACK*.173,PRINT,MAGAZINES)
	begin_group("Exhibit",Vector3(47.162,0,-11.245))
	var base:=Vector3(.156,.497,.115)
	tube(base,base+Vector3.UP*.154,.046,WHITE,.059,PAINT,16)
	tube(base+Vector3.UP*.145,base+Vector3.UP*.181,.063,CASE,.055,PAINT,16)
	tube(base+Vector3.UP*.104,base+Vector3.UP*.113,.057,NAVY,-1.,PAINT,16)
	solid(Vector3(0,.25,0),Vector3(.635,.5,.52))
	shadow(0,0,.96,.81,.28)

func display_stand(x:float,kiosk:bool) -> void:
	begin_group("Exhibit",Vector3(x,0,-11.245))
	var mid:=.889 if kiosk else 1.124
	var bezel:=.046 if kiosk else .015
	var w:=1.357 if kiosk else 1.24
	var h:=.844 if kiosk else .751
	var tint:=WHITE if kiosk else CASE
	if kiosk:
		box(Vector3(0,.023,0),Vector3(.83,.046,.52),WHITE,PAINT,.009)
		box(Vector3(0,.254,0),Vector3(.537,.444,.276),WHITE,PAINT,.022)
		box(Vector3(0,.366,-.141),Vector3(.158,.023,.008),Color("8993a1"))
	else:
		tube(Vector3.ZERO,Vector3.UP*.036,.252,CASE,-1.,PAINT,24)
		for s in [-.091,.091]:
			tube(Vector3(s,.023,0),Vector3(s,.79,0),.026,CASE)
		var last:=Vector3(0,.76,.044)
		for i in range(1,11):
			var u:=i*.1
			var p:=Vector3(.738*u,.76-.195*sin(PI*u),.044+.26*u)
			tube(last,p,.004,BLACK,-1.,PAINT,5)
			last=p
	box(Vector3(0,mid,0),Vector3(w,h,.085),tint,PAINT,.011)
	quad(Vector3(0,mid,-.044),Vector3.LEFT*(w-2.*bezel),Vector3.UP*(h-2.*bezel),SCREEN,Rect2(0,0,2048,1024),tint)
	box(Vector3(.39*w,mid-h*.5+.008,-.044),Vector3(.014,.004,.002),Color("c25532"))
	solid(Vector3(0,(mid+h*.5)*.5,0),Vector3(w,mid+h*.5,.154))
	solid(Vector3(0,.13,0),Vector3(.83 if kiosk else .509,.26,.518))
	shadow(0,0,1.235 if kiosk else .88,.786,.48)

func display_wall() -> void:
	# Leave the original UV-mapped photo montage in place at Z -10.941.
	begin_group("Joinery",Vector3(44.737,0,-10.928))
	box(Vector3(0,.491,-.005),Vector3(4.159,.73,.01),OAK,WOOD)
	for s in [-1.,1.]:
		box(Vector3(s*2.052,2.078,-.005),Vector3(.053,2.443,.01),OAK,WOOD)
		for i in 6:
			box(Vector3(s*2.44,.275+i*.55,-.014),Vector3(.723,.547,.028),Color("ebdfcc"))
	box(Vector3(0,.078,-.021),Vector3(5.597,.156,.042),WHITE)
	display_stand(45.432,true)
	display_stand(42.527,false)
	console_table()

func window_dressing(x:float,sign_x:float,tilt:float) -> void:
	# The side opening continues inside the partition. Cover only the part
	# between the stair reveal at -11.274 and the glazed booth at -12.974.
	begin_group("LeftBlinds" if sign_x>0. else "RightBlinds",Vector3(x,0,-12.129),sign_x*PI*.5)
	box(Vector3(0,3.271,.102),Vector3(1.665,.052,.067),WHITE)
	box(Vector3(0,.836,-.032),Vector3(1.683,.033,.168),WHITE)
	for y in [.865,2.812]:
		box(Vector3(0,y,-.084),Vector3(1.689,.05,.059),WHITE)
	for u in [-.791,.042,.801]:
		box(Vector3(u,1.844,-.084),Vector3(.049,2.01,.059),WHITE)
	var local:=offset
	const COUNT:=18
	const PITCH:=.092
	for i in COUNT:
		var u:float=(i-(COUNT-1)*.5)*PITCH
		var anchor:=Vector3(u,0,.102)
		offset=local*Transform3D(Basis(Vector3.UP,tilt+.025*sin(float(i)*1.8)),anchor)
		box(Vector3(0,3.228,0),Vector3(.011,.038,.011),WHITE)
		quad(Vector3(0,1.65,0),Vector3.RIGHT*.103,Vector3.UP*3.13,FABRIC)
		if i<COUNT-1:
			offset=local
			tube(anchor+Vector3.UP*.098,anchor+Vector3(PITCH,.098,0),.0018,WHITE,-1.,PAINT,4)
	offset=local
	for d in [.791,.80]:
		tube(Vector3(d,1.123,.167),Vector3(d,3.271,.167),.0019,WHITE,-1.,PAINT,5)

# Smooth radial normals keep the chrome highlight continuous along the grip.
func round_part(st:SurfaceTool, a:Vector3, b:Vector3, radius:float, top:float, sides:=12, closed:=false) -> void:
	var cylinder:=CylinderMesh.new()
	cylinder.rings=0
	cylinder.radial_segments=sides
	cylinder.bottom_radius=radius
	cylinder.top_radius=top
	cylinder.height=a.distance_to(b)
	cylinder.cap_bottom=false
	cylinder.cap_top=closed
	var axis:=Quaternion(Vector3.UP,a.direction_to(b))
	st.append_from(cylinder,0,Transform3D(Basis(axis),(a+b)*.5))

func wall_rails(title:String, left:float, right:float) -> void:
	begin_group(title)
	var st:=batch(METAL)
	var cap:=SphereMesh.new()
	cap.is_hemisphere=true
	cap.radius=.024
	cap.height=.024
	cap.radial_segments=16
	cap.rings=3
	# The five nosings in 4_et rise 189 mm per 374 mm tread.
	var run:=Vector3(0,.189,.374)*4.
	var along:=run.normalized()
	for wall in [left,right]:
		var inward:=Vector3.RIGHT if wall==left else Vector3.LEFT
		var low:=Vector3(wall,.994,-10.684)+inward*.089
		var high:=low+run
		round_part(st,low,high,.024,.024,16)
		for end:Vector3 in [low,high]:
			var dir:=along if end==low else -along
			st.append_from(cap,0,Transform3D(Basis(Quaternion(Vector3.UP,-dir)),end))
			var mount:=end+dir*.058
			var foot:=mount-inward*.089
			round_part(st,foot,foot+inward*.009,.042,.042,16)
			round_part(st,foot+inward*.009,foot+inward*.016,.042,.032,16,true)
			round_part(st,foot+inward*.016,mount,.011,.011)
			round_part(st,mount-dir*.012,mount+dir*.012,.025,.025,16)
		# Feather the contact on the plaster without dynamic shadow maps.
		var center:=(low+high)*.5-inward*.085-Vector3.UP*.022
		quad(center,along*(run.length()+.46),along.cross(inward)*.138,
			CONTACT,Rect2(0,0,2048,1024),Color(.28,0.,0.))

func _initialize():
	gallery.name="EntranceLobby"
	body.name="Furniture"
	gallery.add_child(body)
	body.owner=gallery
	bench(48.56,1.576)
	bench(41.148,1.394)
	niche_trim(47.482,49.632)
	niche_trim(40.288,42.009)
	display_wall()
	window_dressing(35.984,1.,-.61)
	window_dressing(53.491,-1.,.242)
	wall_rails("LeftHandrails",35.984,38.995)
	wall_rails("RightHandrails",50.925,53.491)
	var opaque:=ShaderMaterial.new()
	opaque.shader=load(DIR+"entrance.gdshader")
	opaque.set_shader_parameter("atlas",load(DIR+"gallery.png"))
	opaque.set_shader_parameter("grain",load(DIR+"surface_tile.png"))
	var glass:=ShaderMaterial.new()
	glass.shader=load(DIR+"gallery_glass.gdshader")
	var chrome:=ShaderMaterial.new()
	chrome.shader=load("res://scenes/Floors/central_railings.gdshader")
	for key in batches:
		var st:SurfaceTool=batches[key]
		var transparent:bool=key=="Glass" or key=="Shadows"
		st.set_material(glass if transparent else opaque)
		if key.ends_with("Handrails"):
			st.set_material(chrome)
		st.index()
		var item:=MeshInstance3D.new()
		item.mesh=st.commit()
		item.name=key
		item.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		item.visibility_range_end=16. if transparent else 36.
		gallery.add_child(item)
		item.owner=gallery
		print(key," ",item.mesh.surface_get_array_index_len(0)/3.," triangles")
	var packed:=PackedScene.new()
	var err:=packed.pack(gallery)
	assert(err==OK)
	err=ResourceSaver.save(packed,DIR+"entrance.scn",ResourceSaver.FLAG_COMPRESS)
	assert(err==OK)
	gallery.free()
	quit()
