extends Node

signal changed(ratio: float)   # 1 = здоров, 0 = мёртв
signal died

@export var max_health := 100.0
var regen_rate := 3.0          # в секунду на чистом воздухе
var building_rate := 8    # в секунду при полном задымлении здания
var zone_rate := 12.0          # в секунду внутри зоны дыма

var health := 100.0
var building_smoke := 0.0      # 0..1, выставляет скрипт общего дыма
var zones_inside := 0
var active := false
var _dead := false

func reset() -> void:
	health = max_health
	building_smoke = 0.0
	zones_inside = 0
	_dead = false
	changed.emit(1.0)

## Насколько общий дым в одиночку может снизить здоровье (0..1).
## 0.7 = при полном задымлении здоровье опускается до 30%. 1.0 = до нуля (смерть).
var smoke_max_loss := 1

func _process(delta: float) -> void:
	if not active or _dead:
		return

	# Нижняя граница, которую задаёт общий дым
	var floor_hp := max_health * (1.0 - building_smoke * smoke_max_loss)

	if zones_inside > 0:
		health -= zone_rate * delta                       # зона бьёт ниже границы
	elif health > floor_hp:
		health = move_toward(health, floor_hp, building_rate * delta)   # догоняем границу
	else:
		health = move_toward(health, floor_hp, regen_rate * delta)      # лечимся до границы

	health = clampf(health, 0.0, max_health)
	changed.emit(health / max_health)

	if health <= 0.0:
		_dead = true
		died.emit()
		EvacuationManager.fail("Длительное нахождение в зоне задымления")
