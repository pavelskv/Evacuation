@tool
extends EditorPlugin

var optimizer := preload("res://addons/texture_budget/export.gd").new()

func _enter_tree() -> void:
	add_export_plugin(optimizer)

func _exit_tree() -> void:
	remove_export_plugin(optimizer)
