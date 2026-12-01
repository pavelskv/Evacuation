extends Control

@export var slide_left := true       # true: выезжает влево (индикатор справа), false: вправо
@export var open_width := 300.0      # ширина плашки в раскрытом виде
@export var bubble_height := 56.0    # высота плашки
@export var slide_time := 0.5       # скорость выезда/заезда
@export var default_duration := 10.0  # сколько секунд висит сообщение

@onready var bubble: PanelContainer = $Bubble
@onready var label: Label = $Bubble/Label

var _tween: Tween
var _width := 0.0
var _center_x := 0.0


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Плашка прижата к тому краю, из которого выезжает (к кругу)
	if slide_left:
		bubble.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		bubble.offset_left = -open_width
		bubble.offset_right = 0.0
	else:
		bubble.set_anchors_preset(Control.PRESET_TOP_LEFT)
		bubble.offset_left = 0.0
		bubble.offset_right = open_width
	bubble.offset_top = 0.0
	bubble.offset_bottom = bubble_height

	_place()
	_set_width(0.0)
	modulate.a = 0.0


# Край плашки совпадает с центром круга, по высоте центрируем
func _place() -> void:
	var p := get_parent() as Control
	if p == null:
		return
	_center_x = p.size.x * 0.5
	position.y = (p.size.y - bubble_height) * 0.5
	size.y = bubble_height
	_set_width(_width)


func _set_width(w: float) -> void:
	_width = w
	size.x = w
	position.x = _center_x - w if slide_left else _center_x


func show_message(text: String, duration := -1.0) -> void:
	if duration < 0.0:
		duration = default_duration
	label.text = text
	_place()

	if _tween:
		_tween.kill()
	_tween = create_tween()

	# выезд
	_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate:a", 1.0, 0.15)
	_tween.parallel().tween_method(_set_width, _width, open_width, slide_time)

	# пауза
	_tween.tween_interval(duration)

	# заезд обратно в круг
	_tween.set_ease(Tween.EASE_IN)
	_tween.tween_method(_set_width, open_width, 0.0, slide_time * 0.8)
	_tween.parallel().tween_property(self, "modulate:a", 0.0, slide_time * 0.8)


func hide_message() -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_method(_set_width, _width, 0.0, slide_time * 0.8)
	_tween.parallel().tween_property(self, "modulate:a", 0.0, slide_time * 0.8)
