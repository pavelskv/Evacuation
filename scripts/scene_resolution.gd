extends Node
## Adjust 3D only. Control nodes, plans and the pause menu stay at native resolution.
const STEP := 0.16
const MIN_SCALE := 0.68
const SAMPLE_SECONDS := 2.0
const LOW_FPS := 34.0
const HIGH_FPS := 54.0

# The Web export starts conservatively. A choice in Pause survives a restart
# of the scenario for this session, without modifying global project settings.
static var office_mode := OS.has_feature("web")

var _view: Viewport
var _hands: SubViewport
var _original: float
var _elapsed := 0.0
var _frames := 0
var _fast_samples := 0
var _warmup := 3.0
var _last_size := Vector2i.ZERO
var _ceiling: float
var _trying_higher := false

func _ready() -> void:
	_view = get_viewport()
	_original = _view.scaling_3d_scale
	_reset_scale(get_window().size)
	if DisplayServer.get_name() == "headless" or (Engine.max_fps > 0 and Engine.max_fps < LOW_FPS):
		set_process(false)

func _exit_tree() -> void:
	if is_instance_valid(_view):
		_view.scaling_3d_scale = _original

func set_office_mode(enabled: bool) -> void:
	office_mode = enabled
	_reset_scale(get_window().size)
	get_tree().call_group("adaptive_effects", "set_office_mode", enabled)

func _maximum() -> float:
	if not office_mode:
		return _original
	return minf(_original, 720.0 / maxf(1.0, _last_size.y))

func _reset_scale(size: Vector2i) -> void:
	_last_size = size
	_ceiling = _maximum()
	_trying_higher = false
	_apply(_ceiling)
	_warmup = 3.0
	_elapsed = 0.0
	_frames = 0

func _process(delta: float) -> void:
	# Ignore loading, window resizing and stalls due to focus loss.
	var size := get_window().size
	if _last_size != size:
		_reset_scale(size)
	if _warmup > 0.0 or not get_window().has_focus():
		_warmup -= delta
		_elapsed = 0.0
		_frames = 0
		_fast_samples = 0
		return
	_elapsed += delta
	_frames += 1
	if _elapsed >= SAMPLE_SECONDS:
		_sample(_frames / _elapsed)
		_elapsed = 0.0
		_frames = 0

func _sample(fps: float) -> void:
	var current := _view.scaling_3d_scale
	var minimum := minf(_original, maxf(MIN_SCALE, 720.0 / maxf(1.0, _last_size.y)))
	if office_mode:
		minimum = minf(_original, 540.0 / maxf(1.0, _last_size.y))
	_fast_samples = _fast_samples + 1 if fps > HIGH_FPS else 0
	if fps < LOW_FPS and current > minimum:
		var next := maxf(minimum, current - STEP)
		if _trying_higher:
			_ceiling = next # Prevent alternating scales on a marginal GPU.
		_trying_higher = false
		_apply(next)
	elif _fast_samples >= 5 and current < _ceiling:
		_trying_higher = true
		_apply(minf(_ceiling, current + STEP))
	else:
		_trying_higher = false

func _apply(scale: float) -> void:
	_view.scaling_3d_scale = scale
	if is_instance_valid(_hands):
		_hands.scaling_3d_scale = scale
		_hands.msaa_3d = Viewport.MSAA_2X if not office_mode and scale >= .99 else Viewport.MSAA_DISABLED
	_fast_samples = 0

func track_hands(viewport: SubViewport) -> void:
	_hands = viewport
	_apply(_view.scaling_3d_scale)
