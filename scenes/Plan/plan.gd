extends Interactable

@export var floor_number: int = 1
@export_file("*.webp") var plan_path: String

var is_viewed: bool = false

func on_focus(value: bool) -> void:
	#$MeshInstance3D.material_overlay = outline if value else null
	pass

func get_message() -> String:
	return "Посмотреть план эвакуации (%d-й этаж)  " % floor_number
	
func get_training_task_id() -> StringName:
	return &"view_plan"
	
func is_task_completed() -> bool:
	return is_viewed

func _ready() -> void:
	add_to_group("training_task_objects")

func interact():
	var viewer := get_tree().get_first_node_in_group(
		"plan_viewer"
	)
	if not viewer or plan_path.is_empty() or viewer.is_open:
		return
	# Only the viewer retains the full-resolution image until it closes.
	var image := load(plan_path) as Texture2D
	if image == null:
		return
	viewer.show_painting(image)
	is_viewed = true
	notify_state_changed()
