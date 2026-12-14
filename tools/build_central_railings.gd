extends "res://tools/build_rear_railings.gd"
## Godot --headless --script tools/build_central_railings.gd
## Relative to the 2nd floor and the centre of each pair of flights.
const UP := Vector3.UP
const X := 0.18
const STEP := 0.274825
const RISE := 0.16214
const MID := -1.8646
const MATERIAL := "res://scenes/Floors/central_railings.gdshader"
var panel := SurfaceTool.new()
# Placement and collision shapes are edited in central_railings.tscn.
# Regenerate meshes only so an edit in Godot survives the next build.
func _initialize():
	if "--windows" not in OS.get_cmdline_user_args():
		build_stair()
		save_mesh("central_railings")
		build_side(true)
	build_side(false)
	body.free()
	quit()

func start_mesh():
	for st in [steel,grip,panel]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		counts[st] = 0

func save_mesh(title: String) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for st in [steel,panel]:
		var mat := ShaderMaterial.new()
		mat.shader = load(MATERIAL)
		mat.set_shader_parameter("infill",st == panel)
		st.set_material(mat)
		st.commit(mesh)
	commit_surface(grip,mesh,"Bronze frame",Color("302822"),0.04,0.6)
	var path := DIR+title+".res"
	var error := ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)
	assert(error == OK)
	return load(path)

func build_stair():
	start_mesh()
	# Post locations are tread centres from 4_et.glb, not the sloped physics ramps.
	var high := Vector3(X,0,-4.405)
	var low := Vector3(-X,-3.63697,-4.411)
	var top := Vector3(X,0,-4.178)
	var wall := Vector3(-1.444,0,top.z)
	var edge_posts := [wall.lerp(top,.05),wall.lerp(top,.37),wall.lerp(top,.69),top]
	section(edge_posts)
	var upper := []
	var lower := []
	for i in [0,3,6,9,11]:
		upper.append(high+Vector3(0,0 if i==0 else .01116-RISE*i,-STEP*i))
		lower.append(low+Vector3(0,MID-low.y if i==11 else RISE*i,-STEP*i))
	# The top flight shares its first post with the guard across the landing.
	upper[0] = top
	section(upper,false)
	section(lower)
	# One continuous polished tube rounds the top corner and the half landing.
	var path := [wall+UP*HEIGHT,top+UP*HEIGHT-Vector3.RIGHT*.08]
	for i in range(1,7):
		var t := i*PI/12
		path.append(top+UP*HEIGHT+Vector3(.08*(sin(t)-1),0,.08*(cos(t)-1)))
	path.append(high+UP*HEIGHT-Vector3.UP*.014)
	for i in range(1,upper.size()):path.append(upper[i]+UP*HEIGHT)
	for i in range(1,13):
		var t := i*PI/12
		path.append(Vector3(X*cos(t),lerpf(upper.back().y,MID,i/12.0)+HEIGHT,-7.431-.105*sin(t)))
	for i in range(lower.size()-2,-1,-1):path.append(lower[i]+UP*HEIGHT)
	path.append(low+UP*HEIGHT+Vector3.BACK*.09)
	tube(steel,path,.026,20)
	tube(steel,[wall+UP*HEIGHT,wall+UP*HEIGHT+Vector3.RIGHT*.019],.048,20)
	tube(steel,[lower.back()+UP*.45,upper.back()+UP*.45],.012,12)

func build_side(inset: bool):
	start_mesh()
	var points := []
	var a: Vector3
	var b: Vector3
	if inset:
		# Stainless covers and panels fit the three existing posts in the sill.
		a = Vector3(-1.54596,.44518,-4.054)
		b = Vector3(a.x,a.y,-5.335)
		for z in [-4.15171,-4.69424,-5.22841]:
			points.append(Vector3(a.x,a.y,z))
		section(points,true,1.223,.033)
	else:
		# Window landings are 2.892 m wide. Keep a 6 mm clearance at each end.
		a = Vector3(0,0,1.44)
		b = Vector3(0,0,-1.44)
		for i in 5:points.append(a.lerp(b,lerpf(.03,.97,i/4.0)))
		section(points)
	var rise := UP*(1.223 if inset else HEIGHT)
	tube(steel,[a+rise,b+rise],.033 if inset else .026,20)
	save_mesh("central_inset" if inset else "central_balcony")

func section(points: Array, first := true, height := HEIGHT, radius := .021):
	for i in points.size():
		var p: Vector3 = points[i]
		if first or i>0:
			tube(steel,[p-UP*.006,p+UP*(height-.065)],radius,16)
			tube(steel,[p-UP*.004,p+UP*.016],.047,20)
			tube(steel,[p+UP*.015,p+UP*.024],.034,16)
			tube(steel,[p+UP*(height-.071),p+UP*height],.033 if radius>.03 else .012,16)
			tube(steel,[p+UP*(height-.08),p+UP*(height-.059)],radius+.003,16)
		if i:insert(points[i-1],p,height)

func insert(a: Vector3,b: Vector3,h: float):
	var slope := b-a
	var along := slope.slide(UP).normalized()
	var normal := along.cross(UP)
	var gap := .05/slope.slide(UP).length()
	var start := a.lerp(b,gap)
	var end := b.lerp(a,gap)
	var bottom := .16 if absf(slope.y)>.05 else .105
	if a.y == 0 and b.y < 0:bottom = .205
	var corners := [start+UP*bottom,end+UP*bottom,end+UP*(h-.102),start+UP*(h-.102)]
	var uv := [Vector2.ZERO,Vector2(start.distance_to(end),0),Vector2(start.distance_to(end),1),Vector2(0,1)]
	for side in [-1,1]:
		for j in ([0,2,1,0,3,2] if side==1 else [0,1,2,0,2,3]):
			panel.set_normal(normal*side)
			panel.set_uv(uv[j])
			panel.add_vertex(corners[j]+normal*side*.005)
	for i in 4:
		tube(grip,[corners[i],corners[(i+1)%4]],.011,8)
	for y in [bottom+.115,h-.217]:
		for s in [0,1]:
			var p: Vector3 = [a,b][s]+UP*y
			var dir := along*(1 if s==0 else -1)
			tube(steel,[p+dir*.01,p+dir*.086],.021,12)
			var bolt := p+dir*.068
			tube(steel,[bolt-normal*.019,bolt+normal*.019],.009,10)
