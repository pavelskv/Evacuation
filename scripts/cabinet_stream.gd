extends Node
## Keep the original door, facade and alarm available even before the first visit.
## Once opened, rooms remain instantiated so interactions survive a return trip.
const LOAD_RADIUS := 6.5
const CHECK_INTERVAL := 0.12
var _rooms: Array[Node3D] = []
var _pending := {}
var _elapsed := 0.0

# Build once per room type, outside the tree, without running room._ready().
# Wide openings have no opaque door, so those rooms always get full interiors.
func _make_shell(scene: PackedScene) -> Node3D:
	var source := scene.instantiate() as Node3D
	if not source.has_node("Door"):
		source.free()
		return null
	var shell := Node3D.new()
	shell.name = "ClosedCabinet"
	for wp: Waypoint in source.find_children("*", "Waypoint", true, false):
		if wp.is_door:
			var marker := Waypoint.new()
			marker.is_door = true
			var offset := wp.transform
			var parent := wp.get_parent()
			while parent != source:
				offset = parent.transform * offset
				parent = parent.get_parent()
			marker.transform = offset
			shell.add_child(marker)
			break
	for child in source.get_children():
		var path := child.scene_file_path
		if child.name == &"Door" or path.begins_with("res://models/rooms/") \
				or path.begins_with("res://scenes/Windows/") or path == "res://scenes/Speaker/speaker.tscn":
			child.owner = null
			source.remove_child(child)
			shell.add_child(child)
	source.free()
	return shell

func populate(doors: Array[Node3D], start: Node3D, templates: Array[PackedScene]) -> Array[Node3D]:
	var shells := {}
	_rooms.append(start)
	for door in doors:
		if not is_instance_valid(door) or door.is_queued_for_deletion():
			continue
		var index: int = door.cabinet_id - 1
		if index < 0 or index >= templates.size():
			push_error("Неизвестный тип кабинета у " + str(door.name))
			continue
		var scene := templates[index]
		if not shells.has(index):
			shells[index] = _make_shell(scene)
		var room: Node3D
		if shells[index]:
			room = shells[index].duplicate(Node.DUPLICATE_SCRIPTS | Node.DUPLICATE_GROUPS)
			_pending[room] = scene
		else:
			room = scene.instantiate()
		_place(room, door.global_transform, door.door_id, door.floor_number)
		_rooms.append(room)
		door.queue_free()
	for shell in shells.values():
		if shell:
			shell.free()
	return _rooms

func _place(room: Node3D, pose: Transform3D, number: int, floor_number: int) -> void:
	room.transform = (get_parent() as Node3D).global_transform.affine_inverse() * pose
	room.set_meta("cabinet_id", number)
	room.set_meta("floor_number", floor_number)
	get_parent().add_child(room)

func load_interior(shell: Node3D) -> Node3D:
	if not _pending.has(shell):
		return shell
	var room: Node3D = _pending[shell].instantiate()
	_pending.erase(shell)
	_rooms[_rooms.find(shell)] = room
	_place(room, shell.global_transform, shell.get_meta("cabinet_id"), shell.get_meta("floor_number"))
	var alarm := shell.get_node_or_null("opoveshatel2")
	if alarm and alarm.alarm_time >= 0.0:
		room.get_node("opoveshatel2").play_sound(alarm.alarm_time)
	shell.hide()
	shell.queue_free()
	return room

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < CHECK_INTERVAL:
		return
	_elapsed = 0.0
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var eye := camera.global_position
	# Only hide other floors inside the enclosed corridor. At windows, outside
	# and on stair landings, the facade above and below must remain visible.
	var inside := eye.z > -2.0 and eye.z < 0.0 and eye.x > 0.0 and eye.x < 89.5
	var nearest: Node3D
	var limit := LOAD_RADIUS * LOAD_RADIUS
	for room in _rooms:
		var offset := eye - room.global_position
		var show_floor := not inside or (offset.y > -0.35 and offset.y < 3.65)
		if room.visible != show_floor:
			room.visible = show_floor
		if _pending.has(room) and offset.y > 0.0 and offset.y < 3.4 and offset.length_squared() < limit:
			limit = offset.length_squared()
			nearest = room
	# Limit bursts when several doors come into range simultaneously.
	if nearest:
		load_interior(nearest)
