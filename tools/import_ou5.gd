@tool
extends "res://tools/shared_materials.gd"

# The two GLBs are self-contained for exchange. Reuse the project's textures on import.
func shared(mat: StandardMaterial3D) -> Material:
	match mat.resource_name:
		"Factory label":
			mat.albedo_texture = load("res://scenes/FireTraining/OU5/OU5_reference.png")
		"Skin":
			mat.albedo_texture = load("res://scenes/FireTraining/grip_new_diff.png")
	return super.shared(mat)
