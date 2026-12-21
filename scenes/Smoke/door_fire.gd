extends Node3D

var elapsed := 0.0

func _ready() -> void:
	$Plume.material_override = $Plume.mesh.material.duplicate()
	add_to_group("adaptive_effects")
	set_office_mode(preload("res://scripts/scene_resolution.gd").office_mode)

func set_office_mode(enabled: bool) -> void:
	$Plume.material_override.set_shader_parameter("sample_count", 18 if enabled else 64)
	$Sparks.amount = 24 if enabled else 46

func _process(delta: float) -> void:
	elapsed += delta
	$Light.light_energy = 1.92 + 0.32*sin(9.1*elapsed) + 0.22*sin(17.6*elapsed) + 0.19*sin(31.7*elapsed)
