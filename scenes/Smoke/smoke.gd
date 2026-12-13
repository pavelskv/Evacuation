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

# Keep the area used by PlayerHealth and include the opening itself if the
# nearest corridor waypoint is offset from the burning door.
func hazard_bounds(room: Node3D, smoke_position: Vector3) -> AABB:
	var collider: CollisionShape3D = $Area3D/CollisionShape3D
	var size := (collider.shape as BoxShape3D).size
	var box: AABB = $Area3D.transform * collider.transform * AABB(-size * 0.5, size)
	box.position += smoke_position
	var width := _door_width(room)
	var opening := room.global_transform * AABB(Vector3(0, -0.1, 0.76), Vector3(width, 0.6, 2.0))
	return box.merge(opening)


func _door_width(room: Node3D) -> float:
	return 0.88 if room.has_node("Door") else 1.44


func place_fire(room: Node3D) -> void:
	var door = room.get_node_or_null("Door")
	var width := _door_width(room)
	if door:
		door.set_burning()
	$DoorFire.global_transform = room.global_transform.translated_local(Vector3(width*0.5,0,0.76))
	$DoorFire.scale.x = width/0.88
