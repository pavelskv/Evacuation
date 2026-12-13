extends Node

const LINK_DIST := 5.0
const MAX_DY := 0.6

var astar := AStar3D.new()
var ids := {}
var exits: Array[int] = []
var route := PackedVector3Array()   # сохранённый маршрут

var corridor_id := -1
var corridor_ids: Array = []

const SMOKE_MIN_DIST := 5.0
const SMOKE_MAX_DIST := 15.0

func reset() -> void:
	astar.clear()
	ids.clear()
	exits.clear()
	corridor_id = -1
	corridor_ids.clear()
	blocked_route_exit = -1
	route = PackedVector3Array()


func register_group(root: Node) -> void:
	var wps := root.find_children("*", "Waypoint", true, false)
	for wp: Waypoint in wps:
		var id := astar.get_available_point_id()
		astar.add_point(id, wp.global_position)
		ids[wp] = id
		if wp.is_exit:
			exits.append(id)

	for wp: Waypoint in wps:
		for n in wp.neighbors:
			if n != wp and ids.has(n):
				astar.connect_points(ids[wp], ids[n])
				
func _find_room_door(room: Node) -> Waypoint:
	for wp: Waypoint in room.find_children("*", "Waypoint", true, false):
		if wp.is_door:
			return wp
	return null
	
func _find_corridor_id(door: Waypoint) -> int:
	var corridor_id := astar.get_closest_point(door.global_position)
	if corridor_id == -1:
		push_error("В графе нет точек коридора!")
	return corridor_id

# подключить кабинет игрока к коридору
func attach_room(room: Node) -> void:
	var door: Waypoint = _find_room_door(room)
	if door == null:
		push_error("В кабинете нет Waypoint с Is Door!")
		return

	corridor_id = _find_corridor_id(door)
	corridor_ids = astar.get_point_ids()

	register_group(room)
	astar.connect_points(ids[door], corridor_id)
	
func _closest_corridor_id(pos: Vector3) -> int:
	var best := -1
	var best_d := INF
	for id in corridor_ids:
		var d := astar.get_point_position(id).distance_to(pos)
		if d < best_d:
			best_d = d
			best = id
	return best

class FireLocation:
	var room: Node3D
	var smoke_position: Vector3
	var distance: float

# Исключаем прежний выход только при перекрытии исходного маршрута.
var blocked_route_exit := -1


func select_fire_location(player_room: Node, rooms: Array[Node3D], smoke: Node3D) -> FireLocation:
	var player_door := _find_room_door(player_room)
	var start: int = ids[player_door]
	var origin := player_door.global_position
	var original := shortest_exit_path(start)
	if original.is_empty():
		return null

	var candidates: Array[FireLocation] = []
	var fallback: Array[FireLocation] = []
	for room in rooms:
		if room == player_room:
			continue
		var door := _find_room_door(room)
		if door == null:
			continue
		var d := door.global_position.distance_to(origin)
		if d < SMOKE_MIN_DIST:
			continue
		if absf(door.global_position.y - origin.y) > MAX_DY:
			continue
		var link := _closest_corridor_id(door.global_position)
		if link == corridor_id or exits.has(link):
			continue
		var candidate := FireLocation.new()
		candidate.room = room
		candidate.smoke_position = astar.get_point_position(link)
		candidate.distance = d
		if d <= SMOKE_MAX_DIST:
			candidates.append(candidate)
		else:
			fallback.append(candidate)

	# В тупике все ближние двери могут отсекать единственный путь к лестнице.
	candidates.shuffle()
	fallback.sort_custom(func(a: FireLocation, b: FireLocation): return a.distance < b.distance)
	candidates.append_array(fallback)
	for candidate in candidates:
		var hazard: AABB = smoke.hazard_bounds(candidate.room, candidate.smoke_position)
		if try_block_fire(start, original, hazard):
			return candidate
	return null


# Проверяем рёбра, в том числе длинные переходы без точек внутри зоны огня.
# Все соединения создаются двусторонними в register_group и attach_room.
func try_block_fire(start: int, original: PackedInt64Array, hazard: AABB) -> bool:
	var cuts: Array[Vector2i] = []
	for a in astar.get_point_ids():
		var p := astar.get_point_position(a)
		for b in astar.get_point_connections(a):
			if b <= a:
				continue
			var q := astar.get_point_position(b)
			if hazard.has_point(p) or hazard.has_point(q) or hazard.intersects_segment(p, q) != null:
				cuts.append(Vector2i(a, b))
	if cuts.is_empty():
		return false

	for edge in cuts:
		astar.disconnect_points(edge.x, edge.y)

	for i in range(1, original.size()):
		if not astar.are_points_connected(original[i - 1], original[i]):
			blocked_route_exit = original[-1]
			break

	if not shortest_exit_path(start).is_empty():
		return true

	# Для этого очага нет другого пути. Восстанавливаем граф для следующей двери.
	for edge in cuts:
		astar.connect_points(edge.x, edge.y)
	blocked_route_exit = -1
	return false


func exit_paths(start: int) -> Dictionary:
	var paths := {}
	if start == -1 or astar.is_point_disabled(start):
		return paths
	for exit_id in exits:
		if exit_id == blocked_route_exit or astar.is_point_disabled(exit_id):
			continue
		var path := astar.get_id_path(start, exit_id)
		if not path.is_empty():
			paths[exit_id] = path
	return paths


func path_length(path: PackedInt64Array) -> float:
	var length := 0.0
	for i in range(1, path.size()):
		length += astar.get_point_position(path[i-1]).distance_to(astar.get_point_position(path[i]))
	return length


func shortest_exit_path(start: int) -> PackedInt64Array:
	var best := PackedInt64Array()
	var best_length := INF
	for path in exit_paths(start).values():
		var length := path_length(path)
		if length < best_length:
			best_length = length
			best = path
	return best


func get_route(from_pos: Vector3) -> PackedVector3Array:
	var result := PackedVector3Array()
	for point_id in shortest_exit_path(astar.get_closest_point(from_pos)):
		result.append(astar.get_point_position(point_id))
	return result

func build_route(from_pos: Vector3) -> void:
	route = get_route(from_pos)

# убирать пройденные точки маршрута
func advance_route(player_pos: Vector3) -> void:
	while route.size() > 1 and player_pos.distance_to(route[0]) < 1.5:
		route = route.slice(1)
		
func disable_points_around(pos: Vector3, radius: float) -> Array[int]:
	var disabled_ids: Array[int] = []
	for point_id in astar.get_point_ids():
		var point_pos := astar.get_point_position(point_id)
		if point_pos.distance_to(pos) <= radius:
			astar.set_point_disabled(point_id, true)
			disabled_ids.append(point_id)
			print("💨 Точка графа ID %d отключена (задымление)" % point_id)
	return disabled_ids
