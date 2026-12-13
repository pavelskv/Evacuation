extends SceneTree
## Rebuild the shared stairwell asset with godot --headless --script tools/build_rear_railings.gd.
## Local X is measured from the centre of the stairwell, Y from floor 4.

const DIR := "res://scenes/Floors/"
const EDGE := 0.235
const FRONT := 2.36
const BACK := 5.01
const HEIGHT := 1.04
const LANDING := 1.861
const STOREY := 3.7
const LOWER := 0.22
var steel := SurfaceTool.new()
var grip := SurfaceTool.new()
var counts := {steel: 0, grip: 0}
var spine := []
var body := StaticBody3D.new()

func _initialize():
	body.name = "RearRailings"
	steel.begin(Mesh.PRIMITIVE_TRIANGLES)
	grip.begin(Mesh.PRIMITIVE_TRIANGLES)
	spine.append(Vector3(-EDGE,-3*STOREY-0.824,3.565))
	for i in range(-3, 1):
		var y := i * STOREY
		flight(EDGE, y, y + LANDING, 11)
		flight(-EDGE, y, y - (STOREY - LANDING) if i > -3 else y - 0.824, 11 if i > -3 else 5)
		bend(FRONT, y, -1)
		bend(BACK, y + LANDING, 1)
	flight(-EDGE, 3.723, LANDING, 11)
	spine.append(Vector3(-EDGE,3.723,FRONT))
	for level in [HEIGHT,LOWER]:
		var path := []
		for pt in spine:
			path.append(pt+Vector3.UP*level)
		if level==HEIGHT:
			tube(grip,path,0.034,12)
		else:
			tube(steel,path,0.016,8)
	var mesh := ArrayMesh.new()
	commit_surface(steel, mesh, "Graphite", Color("495762"), 0.34, 0.42)
	commit_surface(grip, mesh, "Chestnut", Color("a4542b"), 0.06, 0.31)
	var path := DIR + "rear_railings.res"
	var err := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		push_error("Could not save railing mesh")
		quit(1)
		return
	var visual := MeshInstance3D.new()
	visual.name = "Rails"
	visual.mesh = load(path)
	body.add_child(visual)
	visual.owner = body
	var packed := PackedScene.new()
	err = packed.pack(body)
	if err == OK:
		err = ResourceSaver.save(packed, DIR+"rear_railings.tscn")
	print("Railings: ", mesh.get_aabb(), " shapes: ", body.get_child_count()-1)
	body.free()
	quit(err)

func commit_surface(st: SurfaceTool, mesh: ArrayMesh, title: String, color: Color, metal: float, rough: float):
	var material := StandardMaterial3D.new()
	material.resource_name = title
	material.albedo_color = color
	material.metallic = metal
	material.roughness = rough
	st.set_material(material)
	st.commit(mesh)

# A single convex guard per run avoids catching the player's capsule on posts.
func guard(a: Vector3, b: Vector3, width: Vector3):
	var points := PackedVector3Array()
	for p in [a,b]:
		for x in [-1,1]:
			for y in [-0.09, HEIGHT]:
				points.append(p + width*x + Vector3.UP*y)
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	hull.margin = 0.005
	var collider := CollisionShape3D.new()
	collider.name = "Guard%d"%body.get_child_count()
	collider.shape = hull
	body.add_child(collider)
	collider.owner = body

func flight(x: float, y: float, end_y: float, count: int):
	var a := Vector3(x,y,FRONT)
	var b := Vector3(x,end_y,BACK if count==11 else 3.565)
	guard(a,b,Vector3.RIGHT*0.032)
	for i in count:
		var mid := a.lerp(b,(i+0.5)/count)
		if i in [0,count/2,count-1]:
			# Match the horizontal tread under each base plate, not the ramp collider.
			var base := mid
			if x>0:
				base.y = y + (0.1554 + 0.15708*i if i<10 else 1.7417)
			elif y>0:
				base.y = y - 0.1693*i
			else:
				base.y = y + (0.0 if i==0 else -0.146-0.1693*(i-1))
			tube(steel,[base-Vector3.UP*0.015,mid+Vector3.UP*HEIGHT],0.023,10)
			tube(steel,[base-Vector3.UP*0.005,base+Vector3.UP*0.025],0.052,12)
			tube(steel,[mid+Vector3.UP*0.962,mid+Vector3.UP*1.015],0.03,10)
		else:
			tube(steel,[mid+Vector3.UP*LOWER,mid+Vector3.UP*HEIGHT],0.011,6)
		if i<count-1:
			var between := a.lerp(b,(i+1.0)/count)
			tube(steel,[between+Vector3.UP*LOWER,between+Vector3.UP*HEIGHT],0.011,6)

func bend(z: float, y: float, side: int):
	var path := []
	var radius := 0.10
	for x in [-1,1]:
		for i in 6:
			var theta := (i if x<0 else 5-i)*PI/10
			path.append(Vector3(x*(EDGE-radius+radius*cos(theta)),y,z+side*radius*sin(theta)))
	# Traverse the far landing from the ascending run to the return flight.
	if side>0:
		path.reverse()
	spine.append_array(path)
	for i in range(-1,2):
		var p := Vector3(0.13*i,y,z+side*radius)
		tube(steel,[p+Vector3.UP*LOWER,p+Vector3.UP*HEIGHT],0.011,6)
	guard(Vector3(-EDGE,y,z+side*0.065),Vector3(EDGE,y,z+side*0.065),Vector3.BACK*0.059)

# Sweep rings along straight sections and rounded returns, with smooth radial normals.
func tube(st: SurfaceTool, path: Array, radius: float, sides: int):
	var start: int = counts[st]
	counts[st] += path.size()*sides
	for j in path.size():
		var incoming: Vector3 = path[j]-path[maxi(j-1,0)]
		var outgoing: Vector3 = path[mini(j+1,path.size()-1)]-path[j]
		var axis := (incoming.normalized()+outgoing.normalized()).normalized()
		var u := axis.cross(Vector3.UP if absf(axis.y)<0.99 else Vector3.RIGHT).normalized()
		var v := axis.cross(u)
		for i in sides:
			var theta := TAU*i/sides
			var normal := u*cos(theta)+v*sin(theta)
			st.set_normal(normal)
			st.add_vertex(path[j]+radius*normal)
			if j>0:
				var a := start+(j-1)*sides+i
				var b := start+(j-1)*sides+(i+1)%sides
				for idx in [a,a+sides,b,b,a+sides,b+sides]: st.add_index(idx)
		if j==0 or j==path.size()-1:
			var first := start+j*sides
			for i in range(1,sides-1):
				st.add_index(first)
				st.add_index(first+(i if j==0 else i+1))
				st.add_index(first+(i+1 if j==0 else i))

