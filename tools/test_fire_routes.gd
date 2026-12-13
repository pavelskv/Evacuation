extends SceneTree
# Run with godot --headless --script tools/test_fire_routes.gd
func _initialize():
	run.call_deferred()

func run():
	var g = root.get_node("EvacGraph")
	var smoke = load("res://scenes/Smoke/smoke.tscn").instantiate()
	# Near exit 1 has a detour that is shorter than the route to exit 2.
	# Crossing the direct edge must still select the other exit.
	var points = [Vector3.ZERO, Vector3(6,0,0), Vector3(0,0,15), Vector3(3,0,-3)]
	for i in points.size():
		g.astar.add_point(i,points[i])
	for edge in [[0,1],[0,2],[0,3],[3,1]]:
		g.astar.connect_points(edge[0],edge[1])
	g.exits.assign([1,2])
	var original = g.shortest_exit_path(0)
	assert(original[-1] == 1)
	assert(not g.try_block_fire(0, original, AABB(Vector3(-1,-1,-1),Vector3(2,2,2))))
	assert(g.astar.are_points_connected(0,1) and g.blocked_route_exit == -1)
	assert(g.try_block_fire(0, original, AABB(Vector3(2,-1,-0.5),Vector3(2,2,1))))
	assert(g.shortest_exit_path(0)[-1] == 2)
	assert(g.astar.get_id_path(0,1).size() == 3)
	g.reset()
	assert(g.blocked_route_exit == -1)

	var scene = load("res://scenes/Main/main.tscn").instantiate()
	var templates = scene.get_node("GameManager").cabinet_scenes
	scene.set_script(null)
	for node in scene.get_children():
		if node.name != "Et_4": node.free()
	root.add_child(scene)
	var rooms: Array[Node3D] = []
	for marker in get_nodes_in_group("cabinet_doors"):
		var room = templates[marker.cabinet_id-1].instantiate()
		room.transform = marker.global_transform
		room.set_meta("number",marker.door_id)
		room.get_node("LightmapGI").free()
		root.add_child(room)
		rooms.append(room)
	var rerouted := 0
	var retained := 0
	var fallback := 0
	seed(42)
	for room in rooms:
		g.reset()
		g.register_group(scene)
		g.attach_room(room)
		var player = room.get_node("PlayerSpawn")
		var pos = player.global_position
		var start = g.astar.get_closest_point(pos)
		var baseline = g.shortest_exit_path(start)
		assert(not baseline.is_empty(), str(room.get_meta("number")))
		var fire = g.select_fire_location(room, rooms, smoke)
		g.build_route(pos)
		assert(not g.route.is_empty())
		assert(fire != null, str(room.get_meta("number")))
		assert(fire.room != room)
		assert(absf(room.global_position.y-fire.room.global_position.y) <= g.MAX_DY)
		if fire.distance > g.SMOKE_MAX_DIST:
			fallback += 1
			print("FALLBACK ",room.get_meta("number")," fire ",fire.room.get_meta("number")," distance ",fire.distance)
		var bounds = smoke.hazard_bounds(fire.room, fire.smoke_position)
		var blocked := false
		for j in range(1,baseline.size()):
			if bounds.intersects_segment(g.astar.get_point_position(baseline[j-1]),g.astar.get_point_position(baseline[j])) != null:
				blocked = true
		for j in range(1,g.route.size()):
			assert(bounds.intersects_segment(g.route[j-1],g.route[j]) == null)
		var tracker = EvacuationTracker.new()
		assert(tracker.start_tracking(player,g))
		assert(g.route[-1] == g.astar.get_point_position(tracker._optimal_exit_id))
		assert(blocked == (tracker._optimal_exit_id != baseline[-1]))
		if blocked:
			rerouted += 1
			print("REROUTE ",room.get_meta("number")," fire ",fire.room.get_meta("number")," ",baseline[-1]," -> ",tracker._optimal_exit_id)
			assert(not tracker._acceptable_exits.has(baseline[-1]))
		else:
			retained += 1
		assert(tracker._evaluate_exit(tracker._optimal_exit_id).verdict == &"optimal")
		tracker.free()
	assert(rerouted > 0 and retained > 0)
	print("PASS rooms=",rooms.size()," rerouted=",rerouted," retained=",retained," fallback=",fallback)
	g.reset()
	for r in rooms: r.free()
	scene.free()
	smoke.free()
	quit()
