extends Node3D

# Blender timeline. Adjacent clips share a boundary frame.
const PICKUP := 48.0
const SEAL := 72.0
const PIN := 105.0
const AIM := 184.0
const PRESS := 204.0

var model := preload("res://scenes/FireTraining/OU5/OU5_hands.glb").instantiate() as Node3D
var empty_hands := Node3D.new()
var jet := CPUParticles3D.new()
var player: AnimationPlayer
var mouth: Node3D
var frame := 30.0
var goal := PICKUP
var equipped := false
var spraying := false

func _ready():
	# A separate depth buffer keeps the hands visible next to walls and doors.
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	var display := SubViewportContainer.new()
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display.stretch = true
	layer.add_child(display)
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_2X
	display.add_child(viewport)
	var resolution := preload("res://scripts/scene_resolution.gd").new()
	add_child(resolution)
	resolution.track_hands(viewport)
	var camera := Camera3D.new()
	camera.fov = (get_parent() as Camera3D).fov
	camera.near = 0.016
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("fff4ea")
	camera.environment.ambient_light_energy = 0.62
	viewport.add_child(camera)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-45,-38,0)
	key.light_energy = 1.12
	viewport.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20,148,0)
	fill.light_color = Color("d1e1ff")
	fill.light_energy = 0.72
	viewport.add_child(fill)
	viewport.add_child(empty_hands)
	viewport.add_child(model)
	# Use the same wrist-length meshes before and after pickup.
	for side in [-1,1]:
		var path := "OU5/Left • ring and grip" if side < 0 else "OU5/Right • lever"
		var source := model.get_node(path) as MeshInstance3D
		var hand := MeshInstance3D.new()
		hand.mesh = source.mesh
		hand.position = Vector3(side * 0.195, -0.151, -0.245)
		hand.rotation = Vector3(0.12, side * 0.42, 0 if side > 0 else PI)
		hand.scale = Vector3.ONE * 0.00115
		if side > 0:
			hand.set_blend_shape_value(hand.find_blend_shape_by_name("Reach"), 1.0)
		empty_hands.add_child(hand)
	player = model.get_node("AnimationPlayer")
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	mouth = model.get_node("OU5/Horn • grip/Mouth")
	model.hide()
	_create_jet()

func _create_jet():
	jet.emitting = false
	jet.local_coords = false
	jet.amount = 185
	jet.lifetime = 0.43
	jet.direction = Vector3.FORWARD
	jet.gravity = Vector3(0,-0.25,0)
	jet.spread = 4.0
	jet.initial_velocity_min = 7.4
	jet.initial_velocity_max = 8.6
	jet.scale_amount_min = 0.08
	jet.scale_amount_max = 0.17
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0,0.1,0.65,1])
	fade.colors = PackedColorArray([Color(1,1,1,0.28), Color(0.89,0.96,1,0.48), Color(0.87,0.93,1,0.19), Color(1,1,1,0)])
	jet.color_ramp = fade
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	var texture := GradientTexture2D.new()
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5,0.5)
	texture.fill_to = Vector2(1.0,0.5)
	texture.gradient = Gradient.new()
	texture.gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,0)])
	material.albedo_texture = texture
	jet.mesh = QuadMesh.new()
	jet.mesh.material = material
	add_child(jet)

func equip():
	empty_hands.hide()
	model.show()
	equipped = true
	_pose()

func break_seal():
	goal = SEAL

func pull_pin():
	goal = AIM

func ready_to_aim() -> bool:
	return equipped and frame >= AIM

func _pose():
	var clip := &"PullPin"
	var first := 1.0
	if frame >= AIM:
		clip = &"Squeeze"
		first = AIM
	elif frame >= PIN:
		clip = &"AimHorn"
		first = PIN
	if player.current_animation != clip:
		player.play(clip)
	player.seek((frame - first) / 30.0, true)
	var lift := smoothstep(30.0, PICKUP, frame)
	var aiming := smoothstep(117.0, AIM, frame)
	model.rotation.y = lerpf(0.52,0.0,aiming)
	model.position = Vector3(0.045,-0.717,-0.417).lerp(Vector3(0.10,-0.763,-0.40), aiming)
	model.position.y -= (1.0-lift)*0.24
	# Raise the cylinder in view while reaching for the grip.
	var reach := smoothstep(82.0, 115.0, frame) * (1.0 - smoothstep(130.0, 175.0, frame))
	model.position += Vector3(0.06,0.105,-0.17) * reach

func advance(dt: float, trigger: bool, distance: float) -> bool:
	if not equipped:
		empty_hands.position.y = position.y
		return false
	var previous := frame
	if ready_to_aim():
		frame = move_toward(frame, PRESS if trigger else AIM, dt*105.0)
	else:
		frame = move_toward(frame, goal, dt*49.0)
	if previous != frame:
		_pose()
	spraying = trigger and frame >= PRESS
	if spraying:
		# Map the viewmodel's muzzle back to camera space, converging on the crosshair.
		jet.position = mouth.global_position - position
		jet.look_at(get_parent().to_global(Vector3.FORWARD*distance))
	jet.emitting = spraying
	return spraying

func stop():
	jet.emitting = false
	spraying = false
	if frame > AIM:
		frame = AIM
		_pose()

