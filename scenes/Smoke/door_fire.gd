extends Node3D

var elapsed := 0.0

func _process(delta: float) -> void:
	elapsed += delta
	$Light.light_energy = 1.92 + 0.32*sin(9.1*elapsed) + 0.22*sin(17.6*elapsed) + 0.19*sin(31.7*elapsed)
