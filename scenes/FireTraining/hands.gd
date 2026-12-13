extends Node3D

var left := Node3D.new()
var right := Node3D.new()
var nozzle := Node3D.new()
var tank := preload("res://models/office/firelom.glb").instantiate()
var powder := CPUParticles3D.new()

func tube(parent: Node3D, z: float, radius: float, length: float, tint: Color):
	var obj := MeshInstance3D.new()
	var tube_mesh := CylinderMesh.new()
	tube_mesh.top_radius=radius
	tube_mesh.bottom_radius=radius
	tube_mesh.height=length
	obj.mesh=tube_mesh
	obj.rotation.x=PI/2
	obj.position.z=z
	var mat := StandardMaterial3D.new()
	mat.albedo_color=tint
	mat.roughness=0.52
	obj.material_override=mat
	parent.add_child(obj)

func _ready():
	for side in [-1,1]:
		var hand := left if side < 0 else right
		add_child(hand)
		hand.position = Vector3(side*0.17,-0.16,-0.33)
		hand.rotation.y = side*0.42
		var grip := preload("res://scenes/FireTraining/grip.glb").instantiate()
		grip.scale.x=side
		hand.add_child(grip)
		for m in grip.find_children("*","MeshInstance3D",true,false):
			m.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	right.add_child(tank)
	tank.position=Vector3(0,-0.445,0)
	left.add_child(nozzle)
	tube(nozzle,-0.064,0.016,0.215,Color("28313a"))
	tube(nozzle,-0.175,0.021,0.025,Color("77818a"))
	tube(nozzle,-0.191,0.018,0.01,Color("171b21"))
	add_child(powder)
	powder.position=Vector3(-0.1,-0.115,-0.52)
	powder.emitting=false
	powder.amount=240
	powder.lifetime=0.42
	powder.direction=Vector3(0.1,0.115,-2.5).normalized()
	powder.gravity=Vector3(0,-0.45,0)
	powder.spread=4
	powder.initial_velocity_min=7.0
	powder.initial_velocity_max=8.0
	powder.mesh=SphereMesh.new()
	powder.scale_amount_min=0.035
	powder.scale_amount_max=0.095
	var mat := StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color=Color(1,0.98,0.9,0.38)
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	powder.material_override=mat
	equip(false)

func equip(active: bool):
	tank.visible=active
	nozzle.visible=active
	left.position.y=-0.125 if active else -0.145
	right.position.y=-0.105 if active else -0.145

func pull():
	var t := create_tween()
	t.tween_property(left,"position",Vector3(0.115,-0.08,-0.33),0.18)
	t.tween_property(left,"position",Vector3(-0.17,-0.125,-0.33),0.2)


