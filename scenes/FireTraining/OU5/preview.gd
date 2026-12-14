extends Node3D

const CLIPS := [&"PullPin", &"AimHorn", &"Squeeze"]
@onready var player: AnimationPlayer = $Model/AnimationPlayer
@onready var camera: Camera3D = $Camera3D

func _ready():
	replay()

func replay():
	player.stop()
	player.play(CLIPS[0])
	player.queue(CLIPS[1])
	player.queue(CLIPS[2])

func _unhandled_key_input(event: InputEvent):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				replay()
			KEY_1, KEY_2, KEY_3:
				player.stop()
				player.play(CLIPS[event.keycode - KEY_1])

func _process(_delta):
	var clip := player.current_animation
	if clip.is_empty():
		return
	var time := player.current_animation_position
	var focus := Vector3(-0.17, 0.5, 0)
	var angle := -155.0
	var width := 0.97
	if clip == CLIPS[0]:
		var zoom := smoothstep(0.55, 1.7, time)
		focus = Vector3(-0.05, 0.34, 0).lerp(Vector3(-0.035, 0.6, 0.07), zoom)
		angle = -33.0 * zoom
		width = lerpf(1.38, 0.55, zoom) + smoothstep(2.9, 3.46, time) * 0.26
	elif clip == CLIPS[2]:
		var zoom := smoothstep(0.0, 0.37, time) * (1.0 - smoothstep(1.2, 1.85, time))
		focus = focus.lerp(Vector3(0.025, 0.61, 0), zoom)
		angle -= 15 * zoom
		width -= 0.48 * zoom
	camera.size = width * maxf(1.0, camera.get_viewport().get_visible_rect().size.aspect() / 1.78)
	camera.position = focus + Vector3(0, 0.36, 1.6).rotated(Vector3.UP, deg_to_rad(angle))
	camera.look_at(focus)
