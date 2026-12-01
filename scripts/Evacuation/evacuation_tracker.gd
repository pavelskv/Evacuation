class_name EvacuationTracker
extends Node

signal tracking_finished(result: Dictionary)

const SAMPLE_INTERVAL := 0.15
const WAYPOINT_RADIUS := 3.0
const EXIT_RADIUS := 1.0

# --------------------------------------------------
# Выбор выхода
# --------------------------------------------------
# Выход допустим, если путь до него не длиннее лучшего больше чем на
# max(лучший * TIE_REL, TIE_ABS) метров. Так "спорные" кабинеты, где
# правильны оба направления, не штрафуются за выбор любого из них.
const TIE_REL := 0.15
const TIE_ABS := 4.0

# Вне допуска оценка падает линейно до 0 на отрезке
# max(лучший путь, FALLOFF_MIN) сверх допуска.
const FALLOFF_MIN := 10.0

# --------------------------------------------------
# Эффективность пути (считается относительно ВЫБРАННОГО выхода)
# --------------------------------------------------
const PATH_TOLERANCE := 1.15
const PATH_EXTRA := 5.0

# Итог 0..100 = выбор выхода * EXIT_WEIGHT + эффективность пути * PATH_WEIGHT
const EXIT_WEIGHT := 0.7
const PATH_WEIGHT := 0.3

@export var max_evacuation_time: float = 120.0

var _graph: Node
var _player: Node3D

var _tracking := false
var _sample_timer := 0.0
var _elapsed_time := 0.0

var _last_position := Vector3.ZERO

var _start_offset := 0.0        # от игрока до ближайшей точки графа
var _actual_distance := 0.0

var _initial_point_id := -1
var _last_waypoint_id := -1
var _actual_path: Array[int] = []

# Результаты анализа выходов на старте
var _exit_distances: Dictionary = {}    # exit_id -> длина пути по графу (без start_offset)
var _acceptable_exits: Array[int] = []  # выходы в пределах допуска от лучшего
var _optimal_exit_id := -1
var _optimal_distance := INF            # по графу, без start_offset


func start_tracking(player: Node3D, graph: Node) -> bool:
	if player == null or graph == null:
		push_error("EvacuationTracker: не назначен игрок или граф.")
		return false

	if graph.astar.get_point_count() == 0:
		push_error("EvacuationTracker: граф не содержит точек.")
		return false

	_reset_tracking()

	_player = player
	_graph = graph
	_last_position = player.global_position

	var nearest := _find_nearest_point(_last_position)

	if nearest.id == -1:
		push_error("EvacuationTracker: не найдена начальная точка.")
		return false

	_initial_point_id = nearest.id
	_last_waypoint_id = nearest.id
	_start_offset = nearest.distance
	_actual_path.append(_initial_point_id)

	# Важно: вызывать ПОСЛЕ расстановки дыма, иначе оптимум посчитается
	# по графу, в котором выходы ещё не заблокированы.
	_analyze_exits()

	if _optimal_exit_id == -1:
		push_error("EvacuationTracker: не найден доступный выход.")
		return false

	_tracking = true

	print("EvacuationTracker: старт. Точка: %d, лучший выход: %d (%.1f м), допустимые: %s"
		% [_initial_point_id, _optimal_exit_id, _optimal_distance, _acceptable_exits])

	return true


func is_tracking() -> bool:
	return _tracking


func _reset_tracking() -> void:
	_tracking = false

	_sample_timer = 0.0
	_elapsed_time = 0.0
	_last_position = Vector3.ZERO

	_start_offset = 0.0
	_actual_distance = 0.0

	_initial_point_id = -1
	_last_waypoint_id = -1
	_actual_path.clear()

	_exit_distances.clear()
	_acceptable_exits.clear()
	_optimal_exit_id = -1
	_optimal_distance = INF


func _physics_process(delta: float) -> void:
	if not _tracking or not is_instance_valid(_player):
		return

	_elapsed_time += delta

	var position := _player.global_position

	_actual_distance += _last_position.distance_to(position)
	_last_position = position

	if _check_exit(position):
		return

	_sample_timer += delta

	if _sample_timer >= SAMPLE_INTERVAL:
		_sample_timer = 0.0
		_check_player_position(position)


# --------------------------------------------------
# ОБНАРУЖЕНИЕ ВЫХОДА
# --------------------------------------------------

func _check_exit(position: Vector3) -> bool:
	for exit_id in _graph.exits:
		var exit_position: Vector3 = _graph.astar.get_point_position(exit_id)

		if position.distance_to(exit_position) <= EXIT_RADIUS:
			finish_tracking(true, exit_id)
			return true

	return false


# Для внешней зоны выхода (её вызывает EvacuationManager.finish()).
# Определяет, через какой выход вышел игрок, по ближайшей точке выхода.
func reach_exit_at_player() -> void:
	if not _tracking or not is_instance_valid(_player):
		return

	finish_tracking(true, _resolve_exit(-1, _player.global_position))


func _resolve_exit(exit_id: int, position: Vector3) -> int:
	if exit_id != -1 and _graph.exits.has(exit_id):
		return exit_id

	var best := -1
	var best_distance := INF

	for e in _graph.exits:
		var d := position.distance_to(_graph.astar.get_point_position(e))

		if d < best_distance:
			best_distance = d
			best = e

	return best


# --------------------------------------------------
# АНАЛИЗ ВЫХОДОВ НА СТАРТЕ
# --------------------------------------------------

func _analyze_exits() -> void:
	_exit_distances.clear()
	_acceptable_exits.clear()
	_optimal_exit_id = -1
	_optimal_distance = INF

	for exit_id in _graph.exits:
		var d := _get_graph_distance(_initial_point_id, exit_id)

		if not is_finite(d):
			continue    # выход недостижим (дым и т.п.)

		_exit_distances[exit_id] = d

		if d < _optimal_distance:
			_optimal_distance = d
			_optimal_exit_id = exit_id

	if _optimal_exit_id == -1:
		return

	var threshold := _optimal_distance + _tie_tolerance()

	for exit_id in _exit_distances:
		if _exit_distances[exit_id] <= threshold:
			_acceptable_exits.append(exit_id)


func _tie_tolerance() -> float:
	return maxf(_optimal_distance * TIE_REL, TIE_ABS)


func _get_graph_distance(from_id: int, to_id: int) -> float:
	if from_id == -1 or to_id == -1:
		return INF

	if not _graph.astar.has_point(from_id) or not _graph.astar.has_point(to_id):
		return INF

	var path: PackedVector3Array = _graph.astar.get_point_path(from_id, to_id)

	if path.is_empty():
		return INF

	var distance := 0.0

	for i in range(path.size() - 1):
		distance += path[i].distance_to(path[i + 1])

	return distance


# --------------------------------------------------
# ЗАПИСЬ ФАКТИЧЕСКОГО МАРШРУТА
# --------------------------------------------------

func _check_player_position(position: Vector3) -> void:
	var nearest := _find_nearest_point(position)

	if nearest.id == -1 or nearest.distance > WAYPOINT_RADIUS:
		return

	if nearest.id != _last_waypoint_id:
		_last_waypoint_id = nearest.id

		if _actual_path.is_empty() or _actual_path.back() != nearest.id:
			_actual_path.append(nearest.id)


func _find_nearest_point(position: Vector3) -> Dictionary:
	var best_id := -1
	var best_distance := INF

	for point_id in _graph.astar.get_point_ids():
		var d: float = position.distance_to(_graph.astar.get_point_position(point_id))

		if d < best_distance:
			best_distance = d
			best_id = point_id

	return {"id": best_id, "distance": best_distance}


# --------------------------------------------------
# ОЦЕНКА
# --------------------------------------------------

# Оценка выбора выхода: score 0..100 и вердикт.
#   optimal    - лучший выход
#   acceptable - не лучший, но в пределах допуска (спорный случай)
#   suboptimal - заметно длиннее, оценка снижается линейно
#   blocked    - выход был недостижим по графу на старте (был закрыт дымом)
func _evaluate_exit(exit_id: int) -> Dictionary:
	if not _exit_distances.has(exit_id):
		return {"score": 0.0, "verdict": &"blocked"}

	if exit_id == _optimal_exit_id:
		return {"score": 100.0, "verdict": &"optimal"}

	if _acceptable_exits.has(exit_id):
		return {"score": 100.0, "verdict": &"acceptable"}

	var excess: float = _exit_distances[exit_id] - _optimal_distance - _tie_tolerance()
	var span := maxf(_optimal_distance, FALLOFF_MIN)

	return {
		"score": clampf(100.0 * (1.0 - excess / span), 0.0, 100.0),
		"verdict": &"suboptimal"
	}


func finish_tracking(reached_exit: bool, exit_id: int = -1) -> Dictionary:
	if not _tracking:
		return {}

	_tracking = false

	var chosen_exit := _resolve_exit(exit_id, _last_position) if reached_exit else -1

	var exit_score := 0.0
	var path_score := 0.0
	var verdict: StringName = &"not_reached"
	var chosen_distance := INF

	if reached_exit:
		var evaluation := _evaluate_exit(chosen_exit)
		exit_score = evaluation.score
		verdict = evaluation.verdict

		# Эталон для эффективности - путь до ВЫБРАННОГО выхода, чтобы
		# игрок не терял баллы за законный выбор второго направления.
		# Для заблокированного выхода берём лучший путь.
		chosen_distance = _start_offset + _exit_distances.get(chosen_exit, _optimal_distance)

		var allowed := chosen_distance * PATH_TOLERANCE + PATH_EXTRA

		if _actual_distance <= allowed:
			path_score = 100.0
		else:
			path_score = clampf(allowed / _actual_distance * 100.0, 0.0, 100.0)

	var score := roundf(exit_score * EXIT_WEIGHT + path_score * PATH_WEIGHT)

	# "Маршрут верный" = выбран оптимальный или допустимый выход.
	var route_correct := reached_exit and (verdict == &"optimal" or verdict == &"acceptable")

	var result := {
		"reached_exit": reached_exit,
		"exit_id": chosen_exit,
		"optimal_exit_id": _optimal_exit_id,
		"acceptable_exit_ids": _acceptable_exits.duplicate(),
		"ambiguous": _acceptable_exits.size() > 1,
		"exit_verdict": verdict,

		"exit_score": snappedf(exit_score, 1.0),
		"path_score": snappedf(path_score, 1.0),
		"score": score,
		"efficiency": snappedf(path_score, 1.0),
		"route_efficiency": snappedf(path_score, 1.0),
		"route_correct": route_correct,

		"elapsed_time": snappedf(_elapsed_time, 0.1),
		"optimal_distance": snappedf(_start_offset + _optimal_distance, 0.1),
		"chosen_exit_distance": snappedf(chosen_distance, 0.1) if is_finite(chosen_distance) else -1.0,
		"actual_distance": snappedf(_actual_distance, 0.1),

		"actual_path": _actual_path.duplicate()
	}

	print("Эвакуация завершена: ", result)

	tracking_finished.emit(result)

	return result


func get_result() -> Dictionary:
	return {
		"reached_exit": false,
		"elapsed_time": _elapsed_time,
		"optimal_distance": _start_offset + _optimal_distance if is_finite(_optimal_distance) else -1.0,
		"actual_distance": _actual_distance,
		"actual_path": _actual_path.duplicate()
	}
