extends Node3D

@onready var area: Area3D = $Area3D

func _ready() -> void:
	area.body_entered.connect(_on_enter)
	area.body_exited.connect(_on_exit)

func _on_enter(body: Node3D) -> void:
	if body.is_in_group("player"):
		PlayerHealth.zones_inside += 1
		body.start_cough()

func _on_exit(body: Node3D) -> void:
	if body.is_in_group("player"):
		PlayerHealth.zones_inside -= 1
		if PlayerHealth.zones_inside <= 0:
			body.stop_cough()
