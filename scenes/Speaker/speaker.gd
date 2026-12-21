extends Node3D

@onready var audio_player: AudioStreamPlayer3D = $AudioStreamPlayer3D
var alarm_time := -1.0
var _next_check := 0.0

func _ready() -> void:
	add_to_group("speaker")
	set_process(false)

func play_sound(elapsed := 0.0) -> void:
	alarm_time = elapsed
	set_process(true)
	_update_listener()

func _process(delta: float) -> void:
	alarm_time += delta
	_next_check -= delta
	if _next_check <= 0.0:
		_update_listener()

func _update_listener() -> void:
	_next_check = 0.2
	var listener := get_viewport().get_camera_3d()
	if not listener:
		return
	# Keep the loop in sync when crossing the audible radius. Start slightly
	# outside the attenuation limit so sprinting past a door never clips it.
	var radius := audio_player.max_distance
	if radius > 0.0 and listener.global_position.distance_to(global_position) > radius + 1.5:
		if audio_player.playing:
			audio_player.stop()
	elif not audio_player.playing:
		audio_player.play(fmod(alarm_time, audio_player.stream.get_length()))
