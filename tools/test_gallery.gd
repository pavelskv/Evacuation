extends SceneTree
## Test clearance against the added geometry using the player's 30 cm radius.
func _initialize():
	run.call_deferred()

func run():
	var level:=load("res://scenes/Floors/et_4.tscn").instantiate() as Node3D
	root.add_child(level)
	var furniture:=level.get_node("CentralGallery/Furniture")
	var points:=level.get_node("Waypoints2")
	assert(furniture.get_child_count()==8)
	var n:=0
	for a in points.get_children():
		if not a is Waypoint:continue
		for b in a.neighbors:
			if not b: continue
			check_segment(furniture,a.global_position,b.global_position)
			n+=1
	for door in level.get_node("Doors/Et2").get_children():
		if door.position.x>33 and door.position.x<56:
			check_segment(furniture,door.global_position,Vector3(door.global_position.x,-7.32,-.907))
	for x in [34.99,54.526]:
		check_segment(furniture,Vector3(x,-7.32,-.907),Vector3(x,-7.32,-4.21))
	assert(n>0)
	print("PASS gallery clearance, ",n," second-floor waypoint links and both stair approaches")
	check_entrance(level)
	level.free()
	quit()

func check_entrance(level:Node3D):
	var lobby:=level.get_node("EntranceLobby")
	var furniture:=lobby.get_node("Furniture")
	assert(furniture.get_child_count()==7)
	var count:=0
	for a in level.get_node("Waypoints1").get_children():
		if not a is Waypoint:continue
		for b in a.neighbors:
			if not b:continue
			check_segment(furniture,a.global_position,b.global_position)
			count+=1
	assert(count>0)
	# Check a 60 cm diameter capsule along the cross-hall path at floor and chest height.
	for height in [-11.65,-10.75]:
		check_segment(furniture,Vector3(37.702,height,-12.02),Vector3(52.024,height,-12.02))
	for side in ["LeftBlinds","RightBlinds"]:
		var blinds:=lobby.get_node(side) as MeshInstance3D
		var bounds:=blinds.global_transform*blinds.get_aabb()
		assert(bounds.position.z> -12.974 and bounds.end.z< -11.274)
		assert(bounds.position.y>= -11.95 and bounds.end.y<= -8.65)
		assert(bounds.end.x<36.2 or bounds.position.x>53.27)
	check_rails(lobby,"Left",35.984,38.995)
	check_rails(lobby,"Right",50.925,53.491)
	print("PASS entrance clearance, ",count," first-floor links, lobby crossing, blinds and four rails")

func check_rails(lobby:Node,side:String,left:float,right:float):
	var rails:=lobby.get_node(side+"Handrails") as MeshInstance3D
	var blinds:=lobby.get_node(side+"Blinds") as MeshInstance3D
	assert(rails.get_aabb().position.z>blinds.get_aabb().end.z)
	var wall_bounds:=[AABB(),AABB()]
	for v:Vector3 in rails.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var i:=0 if v.x<(left+right)*.5 else 1
		var gap:=v.x-left if i==0 else right-v.x
		assert(gap>=-.001 and gap<.12)
		var height:=v.y-(v.z+10.73)*.189/.374
		assert(height>.90 and height<1.04)
		wall_bounds[i]=AABB(v,Vector3.ZERO) if wall_bounds[i]==AABB() else wall_bounds[i].expand(v)
	for bounds:AABB in wall_bounds:
		assert(bounds.size.z>1.5 and bounds.size.y>.75)

func check_segment(body:Node3D,from:Vector3,to:Vector3):
	for col:CollisionShape3D in body.get_children():
		var size:Vector3=col.shape.size
		var bounds:=AABB(-size*.5,size).grow(.3)
		var a:=col.to_local(from)
		var b:=col.to_local(to)
		assert(bounds.intersects_segment(a,b)==null,"Furniture blocks %s -> %s"%[from,to])

