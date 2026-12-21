extends ColorRect

## Здоровье выше этого значения (0..1) виньетку не показывает
@export var start_at := 0.7
## Скорость, с которой затемнение догоняет здоровье (в секунду)
@export var follow_speed := 0.5

var _target := 0.0
var _shown := 0.0
var _mat: ShaderMaterial

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = material.duplicate()
	_mat = material as ShaderMaterial
	_mat.set_shader_parameter("intensity", 0.0)
	PlayerHealth.changed.connect(_on_health)

func _on_health(ratio: float) -> void:
	# 0 пока здоровье выше start_at, потом растёт до 1 при нулевом здоровье
	_target = clampf((start_at - ratio) / start_at, 0.0, 1.0)

func _process(delta: float) -> void:
	visible = _target > 0.0 or _shown > 0.0
	if not visible:
		return
	_shown = move_toward(_shown, _target, delta * follow_speed)
	_mat.set_shader_parameter("intensity", _shown)
