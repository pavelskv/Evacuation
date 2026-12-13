extends SceneTree
## Generate the exterior shell without editing the imported GLBs or their lightmaps.
## Run: godot --script tools/build_exterior.gd -- --textures, import, then godot --script tools/build_exterior.gd.
const DIR := "res://scenes/Exterior/"
const C := 44.7375
const G := -11.946
const WHITE := Color("dfded7")
const EDGE := Color("a7a6a0")
const ROOF := Color("bcb9ae")
const DARK := Color("4a4240")
const FRAME := Color("e1e0d7")
var site := Node3D.new()
var solids := SurfaceTool.new()
var walls := SurfaceTool.new()
var lobby := SurfaceTool.new()
var glass := SurfaceTool.new()

var rng := RandomNumberGenerator.new()

func begin(st: SurfaceTool,mat: Material):
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)

func flat() -> StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	return mat

func shader(file:String) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=load(DIR+file+".gdshader")
	return mat

func add(node: Node, title: String):
	node.name=title
	site.add_child(node)
	node.owner=site

func commit(parts: Array, title: String):
	var mesh=ArrayMesh.new()
	for st in parts:
		st.index()
		st.commit(mesh)
	var path=DIR+title+".res"
	var error=ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)
	if error!=OK:
		push_error("Unable to save "+path)
		return
	var mi=MeshInstance3D.new()
	mi.mesh=load(path)
	mi.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add(mi,title)

func _initialize():
	rng.seed=718
	if "--textures" in OS.get_cmdline_user_args():
		textures()
		site.free()
		quit()
		return
	var facade_only := "--facade-only" in OS.get_cmdline_user_args()
	if not facade_only and DisplayServer.get_name()=="headless":
		push_error("A rendering device is required to save MultiMesh instance buffers.")
		quit(1)
		return
	site.name="Exterior"
	begin(solids,flat())
	begin(walls,shader("panels"))
	var mat=shader("panels")
	mat.set_shader_parameter("wing",1)
	begin(lobby,mat)
	begin(glass,shader("glazing"))
	shell()
	entrance()
	roofs()
	commit([walls,lobby,glass,solids],"Facade")
	if facade_only:
		site.free()
		quit()
		return
	begin(solids,flat())
	grounds()
	commit([solids],"Street")
	landscape()
	var packed=PackedScene.new()
	var error=packed.pack(site)
	if error==OK: error=ResourceSaver.save(packed,DIR+"exterior.tscn")
	print("Exterior build: ",error_string(error))
	site.free()
	quit(error)

func tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,n:Vector3,col:Color):
	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func quad(st:SurfaceTool,p:Vector3,u:Vector3,v:Vector3,col:=Color.WHITE):
	var a=p-(u+v)*0.5
	var n=v.cross(u).normalized()
	tri(st,a,a+u,a+u+v,n,col)
	tri(st,a,a+u+v,a+v,n,col)

func face(p:Vector3,w:float,h:float,normal:Vector3,st:SurfaceTool,col:=Color.WHITE):
	quad(st,p,normal.cross(Vector3.UP)*w,Vector3.UP*h,col)

func fill(p:Vector3,size:Vector3,col:Color):
	for axis in 3:
		var u=Vector3.ZERO
		var v=Vector3.ZERO
		var side=Vector3.ZERO
		u[(axis+1)%3]=size[(axis+1)%3]
		v[(axis+2)%3]=size[(axis+2)%3]
		side[axis]=size[axis]*0.5
		quad(solids,p-side,u,v,col*[.89,.57,1.0][axis])
		quad(solids,p+side,v,u,col*[.76,1.0,.86][axis])

func panel_box(p:Vector3,size:Vector3,st:SurfaceTool):
	for sign_side in [-1,1]:
		face(p+Vector3.BACK*sign_side*size.z/2,size.x,size.y,Vector3.BACK*sign_side,st)
		face(p+Vector3.RIGHT*sign_side*size.x/2,size.z,size.y,Vector3.RIGHT*sign_side,st)

func shell():
	# The first surface contains the external walls with the real door and window openings.
	var level=load("res://models/level/4_et.glb").instantiate()
	var building=level.get_child(0)
	var a=building.mesh.surface_get_arrays(0)
	var idx=a[Mesh.ARRAY_INDEX]
	for i in range(0,idx.size(),3):
		var p:Vector3=building.transform*a[0][idx[i]]
		var q:Vector3=building.transform*a[0][idx[i+1]]
		var r:Vector3=building.transform*a[0][idx[i+2]]
		var normal=(r-p).cross(q-p).normalized()
		if absf(normal.y)>.01:continue
		var center=(p+q+r)/3.
		var front=absf(center.z+8.888)<.01 and normal.z<-.99
		var back=absf(center.z-6.88)<.01 and normal.z>.99
		var side=absf(absf(center.x-C)-8.9475)<.012 and absf(normal.x)>.99
		if not (front or back or (side and (center.z< -8.89 or center.z>6.89)) or center.z< -28.11 or center.z>37.11):continue
		for vertex in [0,1,2]:
			var point:Vector3=[p,q,r][vertex]
			if side and point.z< -28.1:point.z-=.017
			if side and point.z>37.1:point.z+=.017
			if vertex==0:p=point
			elif vertex==1:q=point
			else:r=point
		var offset=normal*.016
		tri(lobby if center.z< -8.9 else walls,p+offset,q+offset,r+offset,normal,Color.WHITE)
	level.free()
	# End walls and the short returns over the existing outer corners.
	for side in [-1,1]:
		var x=C+side*45.31
		face(Vector3(x,-4.325,-1.004),15.81,15.25,Vector3.RIGHT*side,walls)
		for z in [-8.904,6.896]:
			face(Vector3(x-side*.29,-4.325,z),.59,15.25,Vector3.FORWARD if z<0 else Vector3.BACK,walls)
	# Leave the original openings clear, including the ground-floor lobby windows.
	# Decorative glazing is limited to solid walls and the added parapet.
	for i in range(0,30,2):
		decorative_window(Vector3(1.486+i*2.9825,4.65,-8.932),1.66,.49,Vector3.FORWARD)

func decorative_window(p:Vector3,w:float,h:float,n:Vector3):
	var lateral=n.cross(Vector3.UP)
	var span=lateral.abs()
	face(p+n*.015,w,h,n,glass)
	var mullions=2 if w>2.3 else 1
	for j in range(mullions+2):
		var d=w*(float(j)/(mullions+1)-.5)
		fill(p+n*.045+lateral*d,Vector3(.054,h+.052,.054),FRAME)
	for side in [-1,1]:
		fill(p+n*.044+Vector3.UP*side*h/2,span*(w+.03)+n.abs()*.066+Vector3.UP*.06,FRAME)
	fill(p+n*.065-Vector3.UP*(h/2+.052),span*(w+.115)+n.abs()*.154+Vector3.UP*.043,EDGE)

func lettering(title:String,text:String,p:Vector3,height:float,col:Color):
	var label=Label3D.new()
	label.font=load("res://assets/fonts/bold_font_variation.tres")
	label.font_size=92
	label.pixel_size=height/70.
	label.outline_size=0
	label.double_sided=false
	label.text=text
	label.modulate=col
	label.position=p
	label.rotation.y=PI
	add(label,title)

func entrance():
	# Main wing parapet, entrance and service wing.
	panel_box(Vector3(C,4.432,-1.004),Vector3(90.62,2.265,15.802),walls)
	panel_box(Vector3(C,-3.204,-18.5),Vector3(17.93,1.797,19.27),lobby)
	for side in [-1,1]:
		for z in [-24.95,-20.75,-16.55,-12.35]:
			decorative_window(Vector3(C+side*8.972,-6.43,z),3.18,1.49,Vector3.RIGHT*side)
		decorative_window(Vector3(C+7.34*side,-9.04,-28.17),2.62,.48,Vector3.FORWARD)
		# Small side signs at the two doorways.
		fill(Vector3(C+side*6.23,-9.78,-28.159),Vector3(.56,.66,.055),Color("b9a37c"))
		fill(Vector3(C+side*6.23,-9.7,-28.19),Vector3(.23,.19,.02),Color("36568b"))
		fill(Vector3(C+side*6.23,-9.96,-28.19),Vector3(.42,.05,.02),DARK)
	panel_box(Vector3(C,-10.33,-27.97),Vector3(.5,3.26,.45),lobby)
	for side in [-1,1]:
		face(Vector3(C+side*5.749,-10.33,-26.34),3.57,3.24,Vector3.LEFT*side,lobby)
	fill(Vector3(C,-8.728,-26.342),Vector3(11.505,.05,3.56),Color("69574b"))
	fill(Vector3(C,-8.43,-28.285),Vector3(8.44,.68,.42),Color("b9a67f"))
	lettering("EntranceName","АТОМТЕХЭНЕРГО",Vector3(C,-8.422,-28.51),.49,Color("005498"))
	fill(Vector3(C,-5.95,-28.18),Vector3(6.7,1.81,.1),Color("e6e4d5"))
	fill(Vector3(C+1.26,-5.95,-28.24),Vector3(.041,1.39,.025),Color("273849"))
	lettering("City","СМОЛЕНСК",Vector3(C-.44,-5.5,-28.263),.37,Color("243549"))
	lettering("Company","АТОМТЕХЭНЕРГО",Vector3(C-1.07,-5.98,-28.263),.37,Color("243549"))
	lettering("Group","РОСАТОМ",Vector3(C-.22,-6.46,-28.263),.34,Color("243549"))
	var origin=Vector3(C+2.25,-5.95,-28.26)
	for side in [-1,1]:
		flag(Vector3(C+side*1.04,-2.2,-27.75),side<0)
	for i in 72:
		var a=TAU*i/72.
		var b=TAU*(i+1)/72.
		var u=Vector3(cos(a),sin(a),0.)
		var v=Vector3(cos(b),sin(b),0.)
		tri(solids,origin,origin+u*.73,origin+v*.73,Vector3.FORWARD,Color("174472"))
		var u1=Vector3(cos(a+1.05),sin(a+1.05),0.)
		var v1=Vector3(cos(b+1.05),sin(b+1.05),0.)
		if i%24<13:
			var o=origin+Vector3.FORWARD*.008
			tri(solids,o+u1*.18,o+u*.70,o+v*.70,Vector3.FORWARD,Color("d3e7f0"))
			tri(solids,o+u1*.18,o+v*.70,o+v1*.18,Vector3.FORWARD,Color("d3e7f0"))
	fill(Vector3(C,-7.29,-28.215),Vector3(1.36,.47,.16),Color("211e20"))
	lettering("Clock","14:09",Vector3(C,-7.29,-28.305),.32,Color("ff2c21"))
	# Hazard strip at the threshold.
	fill(Vector3(C,G+.03,-28.23),Vector3(11.48,.095,.245),Color("222325"))
	for j in 39:
		quad(solids,Vector3(C-5.56+.293*j,G+.084,-28.23),Vector3(.145,0,0),Vector3(.128,0,.245),Color("ffb92c"))

func flag(p:Vector3,tricolor:bool):
	var pole=Color("8a9398")
	fill(p+Vector3.UP*1.34,Vector3(.042,2.72,.042),pole)
	for step in 16:
		var t=step/16.
		var s=t+.0625
		var a=p+Vector3(-1.42*t,2.53-.31*t*t,.22*sin(8*t))
		var b=p+Vector3(-1.42*s,2.53-.31*s*s,.22*sin(8*s))
		for band in 3:
			var col:Color=[Color("ecece7"),Color("214894"),Color("bb3134")][band] if tricolor else Color("e8edf2")
			if not tricolor and band==1 and step in range(4,12):col=Color("335b98")
			col*=.86+cos(8*t)*.13
			var center=(a+b)/2.-Vector3.UP*(band+.5)*.28
			quad(solids,center,b-a,Vector3.DOWN*.28,col)
			quad(solids,center,a-b,Vector3.DOWN*.28,col)

func roofs():
	# Lightweight roof antenna visible in the entrance elevation.
	var foot=Vector3(C+3,5.62,-.55)
	for i in 10:
		var level=foot+Vector3.UP*i*1.26
		var w=.56-i*.039
		for sign_side in [-1,1]:
			var a=level+Vector3.RIGHT*sign_side*w
			var b=level+Vector3.UP*1.26+Vector3.RIGHT*sign_side*(w-.039)
			branch(solids,a,b,.035,.034,EDGE)
			branch(solids,a,b-Vector3.RIGHT*sign_side*2*(w-.039),.017,.017,EDGE)
		fill(level,Vector3(w*2+.08,.042,.06),EDGE)
	fill(foot+Vector3.UP*13.65,Vector3(.035,2.22,.035),EDGE)
	for data in [[C,5.58,-1.00,90.83,15.98],[C,-2.27,-18.48,18.15,19.45],[C,-7.035,22.02,18.16,30.48]]:
		var p:=Vector3(data[0],data[1],data[2])
		var w:float=data[3]
		var d:float=data[4]
		fill(p,Vector3(w,.115,d),ROOF)
		for side in [-1,1]:
			fill(p+Vector3(0,.065,side*d*.5),Vector3(w,.18,.145),EDGE)
			fill(p+Vector3(side*w*.5,.065,0),Vector3(.145,.18,d),EDGE)
		for j in range(1,int(w/2)):
			fill(p+Vector3(j*2-w/2,.062,0),Vector3(.022,.01,d),Color("a9a79c"))
	for x in [13.42,76.052]:
		fill(Vector3(x,6.19,3.59),Vector3(3.29,1.21,6.62),Color("c4b6a5"))
		fill(Vector3(x,6.81,3.59),Vector3(3.51,.15,6.76),WHITE)
	# Ventilation boxes and equipment on the roofs.
	for x in [4.,10.,19.,23.,31.,58.,64.,69.,83.,88.]:
		fill(Vector3(x,5.96,-2.02),Vector3(.83,.68,.95),EDGE)
		fill(Vector3(x,6.33,-2.02),Vector3(1.04,.09,1.12),DARK)
		fill(Vector3(x+.16,5.71,-1.6),Vector3(1.39,.116,1.43),Color("898980"))
	fill(Vector3(C,-6.29,20.5),Vector3(7.3,1.52,11.88),Color("aaa498"))
	fill(Vector3(C,-5.5,20.5),Vector3(7.5,.125,12.13),Color("7c7b74"))
	for i in 6:
		fill(Vector3(C+2.6,-5.28,16.55+1.6*i),Vector3(.76,.48,.7),WHITE)

func grounds():
	# Parking bays and the pedestrian strip in front of the doors.
	for side in [-1,1]:
		for j in 13:
			fill(Vector3(C+side*(15.8+2.68*j),G-.058,-23.83),Vector3(.098,.018,5.22),Color("d3cdb8"))
		for j in 13:
			fill(Vector3(C+side*(.66+j*1.21),G-.054,-32.03),Vector3(.13,.02,5.78),Color("e5dcc4"))
		# Street bollards with reflective bands.
		for k in 5:
			var x=C+side*(1.85+k*2.91)
			fill(Vector3(x,G+.39,-31.47),Vector3(.095,.9,.095),Color("372e2d"))
			for h in [.58,.74]:
				fill(Vector3(x,G+h,-31.47),Vector3(.11,.075,.11),Color("c14937"))
			fill(Vector3(x,G+.85,-31.47),Vector3(.113,.045,.113),EDGE)
		for j in 5:
			var x=C+side*(3.22+j*2.91)
			fill(Vector3(x,G+.015,-31.50),Vector3(.54,.16,.17),Color("353236"))
			for i in 3:
				quad(solids,Vector3(x-.18+i*.18,G+.019,-31.59),Vector3(.092,0,0),Vector3(.098,.154,0),Color("fac947"))
	for x in [13.41,76.045]:
		fill(Vector3(x,G-.011,7.31),Vector3(2.06,.045,.93),EDGE)
	# Low buildings at the rear of the yard.
	for data in [[79.,42.9,12.5,17.4,4.65], [4.75,48.2,7.8,9.2,3.05]]:
		var p=Vector3(data[0],G,data[1])
		var w:float=data[2]
		var d:float=data[3]
		var h:float=data[4]
		fill(p+Vector3.UP*h/2,Vector3(w,h,d),Color("b9ad9d"))
		fill(p+Vector3.UP*h,Vector3(w+.35,.21,d+.35),Color("766f66"))
		for sign_side in [-1,1]:
			fill(p+Vector3(w*.5*sign_side,h+.17,0),Vector3(.2,.35,d+.26),WHITE)
			fill(p+Vector3(0,h+.17,d*.5*sign_side),Vector3(w,.35,.2),WHITE)
			fill(p+Vector3(w*.232*sign_side,1.37,-d*.5-.03),Vector3(w*.31,2.8,.11),Color("686969"))
			for j in 7:
				fill(p+Vector3(w*.232*sign_side,j*.37+.24,-d*.5-.1),Vector3(w*.31,.036,.025),DARK)
	# Fence along the rear service yard.
	for i in 49:
		fill(Vector3(C-60+i*2.5,G+.97,54.),Vector3(.1,2.12,.1),DARK)
	fill(Vector3(C,G+.89,54.),Vector3(120.,1.84,.055),Color("626c60"))

var vegetation := []
var occlusion := Image.create_empty(1024,1024,false,Image.FORMAT_L8)

func stamp(x:float,z:float,r:float,darkness:float):
	var p:=Vector2(x-C+100,z+100)*5.12
	var size=r*5.12
	for y in range(maxi(0,floori(p.y-size)),mini(1024,ceili(p.y+size))):
		for i in range(maxi(0,floori(p.x-size)),mini(1024,ceili(p.x+size))):
			var d=Vector2(i,y).distance_to(p)/size
			var v=1.-darkness*(1.-smoothstep(.28,1.,d))
			if v<occlusion.get_pixel(i,y).r: occlusion.set_pixel(i,y,Color(v,v,v))

func plant(x:float,z:float,scale_factor:float,kind:int):
	var t=Transform3D(Basis(Vector3.UP,rng.randf_range(-PI,PI)),Vector3(x,G-.12,z))
	t.basis=t.basis.scaled(Vector3.ONE*scale_factor)
	vegetation.append([t,kind])
	stamp(x,z,3.3*scale_factor,.49)
	stamp(x-.78*scale_factor,z+2.8*scale_factor,5.45*scale_factor,.44)

func map_plants():
	occlusion.fill(Color.WHITE)
	for data in [[79.,42.9,10.],[4.75,48.2,6.]]:
		stamp(data[0],data[1],data[2],.34)
	for side in [-1,1]:
		# Two irregular tree belts frame the service drives.
		for i in 3:
			for j in 22:
				plant(C+side*(64.+i*7.+rng.randf_range(-1.7,1.7)), -59.+j*5.82+rng.randf_range(-2.,2.),rng.randf_range(.88,1.74),rng.randi_range(0,2))
		for i in 2:
			for j in 13:
				plant(C+side*(1.+j*5.44),59.5+i*6.7+rng.randf_range(-2.,2.),rng.randf_range(.95,1.58),rng.randi_range(0,2))
		for j in 13:
			plant(C+side*(11.+j*3.9),rng.randf_range(-54.,-44.),rng.randf_range(.75,1.34),rng.randi_range(0,2))
		for j in 12:
			plant(C+side*rng.randf_range(9.8,17.8),-55.-j*4.1,rng.randf_range(.87,1.56),rng.randi_range(0,2))
		for j in range(2,8):
			plant(C+side*(16.+j*4.1),rng.randf_range(-41.6,-39.8),rng.randf_range(.53,.91),j%2)
		for z in [-19.,-10.,1.5,9.,23.4]:
			plant(C+side*rng.randf_range(49.2,50.5),z,rng.randf_range(.66,.96),0)
		for center in [Vector2(21,-41),Vector2(36,-41),Vector2(47,-41),Vector2(23,12),Vector2(42,12),Vector2(50,2)]:
			for j in 7:
				plant(C+side*(center.x+rng.randf_range(-3.,3.)),center.y+rng.randf_range(-1.2,1.2),rng.randf_range(.13,.255),3)
		for j in 15:
			plant(C+side*rng.randf_range(9.2,12.),rng.randf_range(-57.,-41.),rng.randf_range(.14,.31),3)
	plant(C+31.7,-15.1,.89,0)
	plant(C-35.1,-15.43,.83,1)
	plant(C-12.9,-16.1,.64,1)
	plant(C+42.7,19.65,1.03,1)

func draw_twig(start:Vector2,angle:float,length:float,level:int)->String:
	var end=start+Vector2.from_angle(angle)*length
	var svg='<path d="M%.1f %.1fL%.1f %.1f" stroke="#555" stroke-width="%.1f"/>'%[start.x,start.y,end.x,end.y,.85+level*.71]
	for j in 7:
		var a=angle+(1. if j%2==0 else -1.)*rng.randf_range(.46,1.19)
		var p=start.lerp(end,.14+.86*(j+1.)/7.)
		if level>0:
			svg+=draw_twig(p,a,length*rng.randf_range(.26,.47),level-1)
		else:
			var v=rng.randf_range(4.,8.)
			var tone=rng.randi_range(115,255)
			svg+='<ellipse rx="%.1f" ry="%.1f" fill="rgb(%d,%d,%d)" transform="translate(%.1f %.1f) rotate(%.1f)"/>'%[v,v*.43,tone,tone,tone,p.x,p.y,rad_to_deg(a)]
	return svg

func textures():
	map_plants()
	occlusion.save_png(DIR+"shade.png")
	var svg='<svg width="256" height="256" xmlns="http://www.w3.org/2000/svg">'
	for a in [-1.94,-1.32]:
		svg+=draw_twig(Vector2(128,234),a,124.,2)
	var atlas=Image.new()
	atlas.load_svg_from_string(svg+"</svg>")
	atlas.fix_alpha_edges()
	atlas.save_png(DIR+"twigs.png")

func branch(st:SurfaceTool,p:Vector3,q:Vector3,w:float,v:float,col:Color):
	var axis=(q-p).normalized()
	var u=axis.cross(Vector3.RIGHT).normalized()
	var h=axis.cross(u)
	for j in 6:
		var a=TAU*j/6
		var b=TAU*(j+1)/6
		var l=u*cos(a)+h*sin(a)
		var r=u*cos(b)+h*sin(b)
		var tone=col*(.82+l.z*.18)
		tri(st,p+w*l,q+v*l,p+w*r,l,tone)
		tri(st,q+v*l,q+v*r,p+w*r,l,tone)

func card(st:SurfaceTool,center:Vector3,axis:Vector3,direction:Vector3,w:float,col:Color):
	var u=direction.cross(axis).normalized()
	var p=center-direction*w*.46
	var v=direction*w
	for uv in [Vector2(0,1),Vector2(1,1),Vector2(0,0),Vector2(0,0),Vector2(1,1),Vector2(1,0)]:
		st.set_color(col*(1.-.28*uv.y))
		st.set_uv(uv)
		st.add_vertex(p+u*(uv.x-.5)*w+v*(1.-uv.y))

func tree(kind:int)->ArrayMesh:
	var bark=SurfaceTool.new()
	var leaves=SurfaceTool.new()
	begin(bark,flat())
	var mat=shader("foliage")
	mat.set_shader_parameter("twigs",load(DIR+"twigs.png"))
	begin(leaves,mat)
	var birch=kind==1
	var bush=kind==3
	var col=Color("cebfa7") if birch else Color("544737")
	var tint=[Color("749045"),Color("93a64a"),Color("405e39"),Color("687833")][kind]
	var h=[9.,11.,12.,6.4][kind]
	var lean=Vector3(rng.randf_range(-.57,.57),0,rng.randf_range(-.54,.54))
	for i in 5:
		var a=i*.2
		var b=(i+1)*.2
		branch(bark,lean*a*a+Vector3.UP*h*.85*a,lean*b*b+Vector3.UP*h*.85*b,.17*(1.-a)+.016,.17*(1.-b)+.016,col)
	var count=16 if bush else 30
	for j in count:
		var angle=j*2.39996
		var f=float(j)/count
		var ring=Vector3(cos(angle),0,sin(angle))
		var r=sqrt(1.-f*f)*rng.randf_range(2.04,3.56)
		if kind==2:r=3.32*(1.-.83*f)
		if birch:r*=.85
		var a=(.22+.6*f) if not bush else .05+.63*f
		var base=lean*a*a+Vector3.UP*h*a
		var p=base+ring*r*.52+Vector3.UP*.51
		var q=base+ring*r+Vector3.UP*rng.randf_range(.72,1.54)
		branch(bark,base,p,.071,.039,col)
		branch(bark,p,q,.04,.009,col)
		for k in 6:
			var yaw=angle+TAU*k/6.
			var dir=Vector3(cos(yaw),rng.randf_range(-.7,1.8),sin(yaw)).normalized()
			var origin=p.lerp(q,rng.randf_range(.24,1.))+dir*.72
			var light=(.63+origin.y/h*.43-origin.z*.055)*rng.randf_range(.82,1.15)
			var size=rng.randf_range(1.96,3.46)
			card(leaves,origin,Vector3(0,1,.31),dir,size,tint*light)
			card(leaves,origin,Vector3(1,0,.21),dir,size,tint*light*.93)
	var mesh=ArrayMesh.new()
	bark.index()
	bark.commit(mesh)
	leaves.index()
	leaves.commit(mesh)
	return mesh

func landscape():
	map_plants()
	var ground=SurfaceTool.new()
	var material=shader("terrain")
	var noise=FastNoiseLite.new()
	noise.frequency=.14
	noise.fractal_octaves=4
	var grain=NoiseTexture2D.new()
	grain.noise=noise
	grain.width=256
	grain.height=256
	grain.seamless=true
	material.set_shader_parameter("grain",grain)
	material.set_shader_parameter("canopy",load(DIR+"shade.png"))
	begin(ground,material)
	quad(ground,Vector3(C,G-.07,0),Vector3.RIGHT*480,Vector3.BACK*480)
	commit([ground],"Courtyard")
	for kind in 4:
		var path=DIR+"Tree%d.res"%kind
		ResourceSaver.save(tree(kind),path,ResourceSaver.FLAG_COMPRESS)
		var mesh=load(path)
		var groups={}
		for record in vegetation:
			if record[1]!=kind:continue
			var point=record[0].origin
			var key=Vector2i(floori(point.x/42.),floori(point.z/42.))
			if not groups.has(key): groups[key]=[]
			groups[key].append(record[0])
		var i=0
		for instances in groups.values():
			var batch=MultiMesh.new()
			batch.transform_format=MultiMesh.TRANSFORM_3D
			batch.mesh=mesh
			batch.instance_count=instances.size()
			for k in instances.size():batch.set_instance_transform(k,instances[k])
			var obj=MultiMeshInstance3D.new()
			obj.multimesh=batch
			obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			obj.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
			add(obj,"Grove%d_%d"%[kind,i])
			i+=1
	print("Trees and shrubs: ",vegetation.size())

