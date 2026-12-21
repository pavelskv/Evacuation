extends Node3D

@onready var pause_menu: CanvasLayer = $PauseMenu

const Resolution := preload("res://scripts/scene_resolution.gd")
var graphics := Resolution.new()

func _ready() -> void:
	add_child(graphics)
	var button: Button = $PauseMenu/Control/VBoxContainerMenu/Graphics
	button.set_pressed_no_signal(Resolution.office_mode)
	_update_graphics_label(button)
	button.toggled.connect(func(enabled: bool):
		graphics.set_office_mode(enabled)
		_update_graphics_label(button)
	)
	GameState.set_state(GameState.State.PLAYING)
	pause_menu.visible = false
	BrowserInputFixes.pointer_lock_lost.connect(_on_pointer_lock_lost)
	Debug.i("Уровень загружен")
	
func _update_graphics_label(button: Button) -> void:
	button.text = "ГРАФИКА • ОФИС" if button.button_pressed else "ГРАФИКА • АВТО"

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_toggle_pause()
		
	if event.is_action_pressed("ui_focus_next"):
		EvacuationManager.complete_scenario()
		
	if event is InputEventMouseButton and event.pressed \
		and event.button_index == MOUSE_BUTTON_LEFT \
		and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		
func _toggle_pause() -> void:
	if GameState.is_playing():
		pause_menu.open()
	elif GameState.is_paused():
		pause_menu.close()
		
func _on_pointer_lock_lost() -> void:
	if GameState.is_playing():
		pause_menu.open()
