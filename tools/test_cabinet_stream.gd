extends SceneTree
# godot --headless --fixed-fps 60 --script tools/test_cabinet_stream.gd
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	seed(42)
	var graph := root.get_node("EvacGraph")
	root.get_node("GameState").selected_door_id = 409
	var main = load("res://scenes/Main/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	for i in 1200:
		await process_frame
		if main.get_node("GameManager").evacuation_tracker:
			break
	assert(main.get_node("GameManager").evacuation_tracker)
	var stream = main.get_node("CabinetStream")
	assert(stream._rooms.size() == 110 and stream._pending.size() > 90)
	assert(not graph.route.is_empty())
	assert(main.find_child("DoorFire", true, false))
	var player_room = root.get_node("EvacuationManager").spawn_cabinet
	assert(player_room.get_meta("cabinet_id") == 409)
	assert(stream.load_interior(player_room) == player_room)
	var button = main.get_node("PauseMenu/Control/VBoxContainerMenu/Graphics")
	var fog = main.find_child("Smoke", true, false)
	var plume = main.find_child("DoorFire", true, false).get_node("Plume")
	main.pause_menu.open()
	for enabled in [true, false]:
		button.button_pressed = enabled
		assert(fog.material.get_shader_parameter("octaves") == (4 if enabled else 8))
		assert(plume.material_override.get_shader_parameter("sample_count") == (18 if enabled else 64))
	main.pause_menu.close()
	var camera := Camera3D.new()
	main.add_child(camera)
	camera.current = true
	var kinds := {}
	var snapshots: Dictionary = stream._pending.duplicate()
	for shell in stream._pending.keys():
		var scene: PackedScene = snapshots[shell]
		var wp = graph._find_room_door(shell)
		assert(wp != null)
		var source := scene.instantiate()
		root.add_child(source)
		assert(shell.to_local(wp.global_position).is_equal_approx(source.to_local(graph._find_room_door(source).global_position)))
		assert(source.get_node("Door").transform == shell.get_node("Door").transform)
		assert(shell.find_children("window_rooms*", "Node3D", true, false).size() == source.find_children("window_rooms*", "Node3D", true, false).size())
		assert(not shell.find_children("*", "CollisionShape3D", true, false).is_empty())
		source.free()
		if kinds.has(scene) or not stream._pending.has(shell):
			continue
		kinds[scene] = true
		var index: int = stream._rooms.find(shell)
		camera.global_position = shell.to_global(Vector3(.44, 1.6, .8))
		stream._process(.2)
		var room = stream._rooms[index]
		assert(room != shell and room.has_node("PlayerSpawn"))
		assert(room.global_transform == shell.global_transform)
		assert(room.get_meta("cabinet_id") == shell.get_meta("cabinet_id"))
		if shell.has_node("opoveshatel2"):
			assert(room.get_node("opoveshatel2").alarm_time >= 0.0)
		var door = room.get_node("Door")
		door.interact()
		assert(door.is_open)
		camera.global_position += Vector3(0, 3.7, 0)
		stream._process(.2)
		camera.global_position -= Vector3(0, 3.7, 0)
		stream._process(.2)
		assert(room.visible and door.is_open and stream.load_interior(room) == room)
	print("PASS room streaming, alarm, pause graphics, door state, types=", kinds.size())
	graph.reset()
	main.queue_free()
	for i in 5:
		await process_frame
	quit()
