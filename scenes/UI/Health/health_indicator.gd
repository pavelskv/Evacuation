extends Control

@export var good_color := Color("8fe3cf")
@export var bad_color := Color("e0453a")

@onready var ring: ColorRect = $Ring

var _target := 1.0
var _shown := 1.0
var _mat: ShaderMaterial

func _ready() -> void:
	ring.material = ring.material.duplicate()
	_mat = ring.material as ShaderMaterial
	PlayerHealth.changed.connect(func(r: float) -> void: _target = r)
	_update()

func _process(delta: float) -> void:
	_shown = move_toward(_shown, _target, delta * 0.5)
	_update()

func _update() -> void:
	var c := bad_color.lerp(good_color, _shown)
	_mat.set_shader_parameter("progress", _shown)
	_mat.set_shader_parameter("progress_color", c)
	$Icon.modulate = c
	
func show_message():
	$Message.show_message("Следите за состоянием")
