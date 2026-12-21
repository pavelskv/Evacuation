extends ColorRect

@onready var camera = $"../../Head/Camera3D"
var tween: Tween

var _density := 0.0
var _target := 1.0
static var _noise: ImageTexture

func _ready() -> void:
	material = material.duplicate()
	if not _noise:
		var bytes := PackedByteArray()
		bytes.resize(128 * 128)
		var random := RandomNumberGenerator.new()
		random.seed = 4217
		for i in bytes.size():
			bytes[i] = random.randi() & 255
		_noise = ImageTexture.create_from_image(Image.create_from_data(128, 128, false, Image.FORMAT_R8, bytes))
	material.set_shader_parameter("noise_table", _noise)
	add_to_group("adaptive_effects")
	set_office_mode(preload("res://scripts/scene_resolution.gd").office_mode)
	_set_density(0.0)

func set_office_mode(enabled: bool) -> void:
	material.set_shader_parameter("octaves", 4 if enabled else 8)

func _set_density(value: float) -> void:
	_density = value
	visible = value > 0.0
	material.set_shader_parameter("density", value)
	PlayerHealth.building_smoke = clampf(value / _target, 0.0, 1.0)

func fade_in_fog(duration: float = 5.0, target_alpha: float = 0.7) -> void:
	_target = target_alpha
	if tween and tween.is_valid():
		tween.kill()

	tween = create_tween()
	tween.tween_method(_set_density, _density, target_alpha, duration) \
		.set_trans(Tween.TRANS_LINEAR)
	tween.tween_callback(_on_fog_finished)

func _on_fog_finished() -> void:
	EvacuationManager.fail("Длительное нахождение в зоне задымления")

func fade_out_fog(duration: float = 3.0) -> void:
	if tween and tween.is_valid():
		tween.kill()

	tween = create_tween()
	tween.tween_method(_set_density, _density, 0.0, duration) \
		.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
