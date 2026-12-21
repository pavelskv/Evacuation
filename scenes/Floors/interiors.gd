extends Node3D

const Kit := preload("res://models/interiors/kit.gd")

func _ready() -> void:
	var building: MeshInstance3D = $"4_et/4et_014"
	if not OS.has_feature("web"):
		get_viewport().use_occlusion_culling = true
	Kit.occlude(building)
	Kit.finish(building,2,0,"d1d0cb")
	Kit.finish(building,3,0,"91adb0")
	Kit.finish(building,5,1,"93918f")
	Kit.finish(building,7,1,"bdc0bc")
	Kit.finish(building,14,2,"f4e3c9")
	Kit.finish(building,15,2,"f4e3c9")
	Kit.finish(building,19,7,"ffffff")
	Kit.finish($"Stairs/ogr/4et_001",0,0,"d1d0cb")
	for light in find_children("lamp_cor*","Node3D",false,false):
		var shape := light.get_child(0) as MeshInstance3D
		if shape:
			shape.layers=0
			if light.name!=&"lamp_cor3":
				Kit.place(light,"Strip",Vector3.ZERO,0.,45.)
	# The upholstered seats and planting sit outside the crossing paths.
	var seat := Kit.place(self,"Bench",Vector3(50.94,-11.1,8.65),-PI*.5,24.)
	var seat_shape := BoxShape3D.new()
	seat_shape.size = Vector3(1.68,.72,.59)
	add_collision(seat,seat_shape,.36)
	var pot := CylinderShape3D.new()
	pot.height = .36
	pot.radius = .19
	for point in [Vector3(51.05,-11.1,10.24),Vector3(36.43,-11.95,-11.95),Vector3(53.03,-11.95,-11.95)]:
		var plant := Kit.place(self,"Ficus",point,0.,22.)
		add_collision(plant,pot,.18)

	add_hydrant_frames()
	Kit.contact(self,Vector3(50.94,-11.085,8.65),Vector2(1.05,2.18),.48)
	Kit.contact(self,Vector3(51.05,-11.085,10.24),Vector2(.69,.69),.55)
	for x in [36.43,53.03]:
		Kit.contact(self,Vector3(x,-11.936,-11.95),Vector2(.7,.7),.56)
	# Dimensions and pitch come from the glazed lobby and 600 mm grid.
	var lights := MultiMeshInstance3D.new()
	var panels := MultiMesh.new()
	panels.transform_format = MultiMesh.TRANSFORM_3D
	panels.mesh = Kit.mesh("Panel")
	panels.instance_count = 20
	var index := 0
	for x in [39.32,41.72,44.12,46.52,48.92]:
		for z in [-12.9,-15.3,-17.7,-20.1]:
			panels.set_instance_transform(index,Transform3D(Basis.IDENTITY,Vector3(x,-8.68,z)))
			index += 1
	lights.multimesh = panels
	lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lights.visibility_range_end = 36.0
	add_child(lights)

func add_collision(item: Node3D, shape: Shape3D, height: float) -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = height
	body.add_child(collider)
	item.add_child(body)

func add_hydrant_frames() -> void:
	# Only the fire cabinet part of the DECAL texture has this UV centre.
	var sheet: MeshInstance3D = $"DECAL/4et_014"
	var arrays := sheet.mesh.surface_get_arrays(0)
	var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for start in range(0,ids.size()-5,6):
		var uv := Vector2.ZERO
		var center := Vector3.ZERO
		for k in 6:
			var vertex := ids[start+k]
			uv += arrays[Mesh.ARRAY_TEX_UV][vertex]/6.
			center += arrays[Mesh.ARRAY_VERTEX][vertex]/6.
		if (uv*1024.).posmod(1024).distance_to(Vector2(174.,835.))<5.:
			var p := to_local(sheet.to_global(center))
			Kit.place(self,"Hydrant",p,PI if p.z> -1. else 0.)
