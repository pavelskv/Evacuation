extends CanvasLayer
class_name ControlsHint

signal learned

@export var hide_after_move := 1.5     # сколько секунд движения до скрытия
@export var learn_time := 4.0          # сколько секунд движения до полного отключения
## Встроенные действия Godot (стрелки / стик). Если используешь свои, впиши их в Inspector.
@export var move_actions: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right"]

# Запасной вариант: считаем движением и сами клавиши, даже если действий в InputMap нет
const MOVE_KEYS := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT]

const COL_KEY_BORDER := Color(0.42, 0.42, 0.46)
const COL_LMB_DIM := Color(1.0, 0.84, 0.1, 0.35)
const COL_LMB_ON := Color(1.0, 0.84, 0.1, 1.0)

@onready var panel: PanelContainer = $Root/Panel
@onready var mouse_body: Panel = $Root/Panel/VBox/Row/MouseGroup/Holder/MouseBody
@onready var lmb_button: Panel = $Root/Panel/VBox/Row/MouseGroup/Holder/MouseBody/LeftButton

@onready var key_nodes: Array[PanelContainer] = [
	$Root/Panel/VBox/Row/MoveGroup/Holder/Grid/KeyW,
	$Root/Panel/VBox/Row/MoveGroup/Holder/Grid/KeyA,
	$Root/Panel/VBox/Row/MoveGroup/Holder/Grid/KeyS,
	$Root/Panel/VBox/Row/MoveGroup/Holder/Grid/KeyD,
	$Root/Panel/VBox/Row/ShiftGroup/Holder/KeyShift,
]

var _pulse_styles: Array[StyleBoxFlat] = []
var _lmb_style: StyleBoxFlat
var _pulse_tween: Tween
var _wobble_tween: Tween
var _fade_tween: Tween

var _active := false
var _shown := false
var _moved := 0.0
var _learned := false


func _ready() -> void:
	# У каждой клавиши своя копия стиля, чтобы пульсация не меняла ресурс в сцене
	for node in key_nodes:
		var sb: StyleBoxFlat = node.get_theme_stylebox("panel").duplicate()
		node.add_theme_stylebox_override("panel", sb)
		_pulse_styles.append(sb)

	var mouse_sb: StyleBoxFlat = mouse_body.get_theme_stylebox("panel").duplicate()
	mouse_body.add_theme_stylebox_override("panel", mouse_sb)
	_pulse_styles.append(mouse_sb)

	_lmb_style = lmb_button.get_theme_stylebox("panel").duplicate()
	lmb_button.add_theme_stylebox_override("panel", _lmb_style)

	panel.modulate.a = 0.0
	set_process(false)


## Вызывать, когда игроку отдали управление.
func activate() -> void:
	_active = true
	_learned = false
	_moved = 0.0
	_show_hint()
	set_process(true)

func deactivate() -> void:
	_active = false
	set_process(false)
	_hide_hint()

func _is_moving() -> bool:
	for a in move_actions:
		if InputMap.has_action(a) and Input.is_action_pressed(a):
			return true
	for k in MOVE_KEYS:
		if Input.is_physical_key_pressed(k):
			return true
	return false


func _process(delta: float) -> void:
	if not _active:
		return

	if _is_moving():
		_moved += delta
		if _shown and _moved >= hide_after_move:
			_hide_hint()
		if _moved >= learn_time and not _learned:
			_learned = true
			learned.emit()
			deactivate()

func _show_hint() -> void:
	_shown = true
	if _fade_tween:
		_fade_tween.kill()
	panel.pivot_offset = panel.size / 2.0
	panel.scale = Vector2(0.95, 0.95)
	_fade_tween = create_tween().set_parallel(true)
	_fade_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_fade_tween.tween_property(panel, "modulate:a", 1.0, 0.5)
	_fade_tween.tween_property(panel, "scale", Vector2.ONE, 0.5)
	_start_pulse()
	_start_wobble()


func _hide_hint() -> void:
	if not _shown:
		return
	_shown = false
	if _fade_tween:
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_fade_tween.tween_property(panel, "modulate:a", 0.0, 0.4)
	_fade_tween.tween_callback(func():
		_stop_pulse()
		_stop_wobble())


func _start_pulse() -> void:
	_stop_pulse()
	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_method(_set_pulse, 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	_pulse_tween.tween_method(_set_pulse, 1.0, 0.0, 0.7).set_trans(Tween.TRANS_SINE)


func _stop_pulse() -> void:
	if _pulse_tween:
		_pulse_tween.kill()
		_pulse_tween = null


func _set_pulse(t: float) -> void:
	var c := COL_KEY_BORDER.lerp(Color.WHITE, t)
	for sb in _pulse_styles:
		sb.border_color = c
	# ЛКМ мягко мигает, показывая, что на неё можно нажать
	_lmb_style.bg_color = COL_LMB_DIM.lerp(COL_LMB_ON, t * 0.6)


func _start_wobble() -> void:
	_stop_wobble()
	_wobble_tween = create_tween().set_loops()
	_wobble_tween.tween_property(mouse_body, "rotation_degrees", 6.0, 0.8).set_trans(Tween.TRANS_SINE)
	_wobble_tween.tween_property(mouse_body, "rotation_degrees", -6.0, 1.6).set_trans(Tween.TRANS_SINE)
	_wobble_tween.tween_property(mouse_body, "rotation_degrees", 0.0, 0.8).set_trans(Tween.TRANS_SINE)


func _stop_wobble() -> void:
	if _wobble_tween:
		_wobble_tween.kill()
		_wobble_tween = null
	mouse_body.rotation_degrees = 0.0
