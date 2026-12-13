@tool
extends EditorScenePostImport

const DIR := "res://models/shared_materials/"

func _post_import(scene: Node) -> Object:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var meshes := scene.find_children("*", "MeshInstance3D", true, false)
	if scene is MeshInstance3D:
		meshes.append(scene)
	for node in meshes:
		var mesh: Mesh = node.mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var mat := mesh.surface_get_material(i)
			if mat is StandardMaterial3D and mat.resource_path.is_empty() and not mat.resource_local_to_scene:
				mesh.surface_set_material(i, shared(mat))
	return scene

func shared(mat: StandardMaterial3D) -> Material:
	# Only share materials whose texture dependencies are external resources.
	for property in mat.get_property_list():
		if property.usage & PROPERTY_USAGE_STORAGE and property.type == TYPE_OBJECT:
			var value = mat.get(property.name)
			if value != null and (not value is Texture2D or value.resource_path.is_empty() or "::" in value.resource_path):
				return mat
	var copy := mat.duplicate()
	copy.resource_name = ""
	var temp := "res://.godot/glb_%s.tres" % copy.get_instance_id()
	if ResourceSaver.save(copy, temp) != OK:
		return mat
	var data := FileAccess.get_file_as_string(temp)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
	# ResourceSaver generates random external resource IDs for each save.
	var regex := RegEx.create_from_string(' id="([^"]+)"')
	var index := 0
	for match_id in regex.search_all(data):
		data = data.replace('"' + match_id.get_string(1) + '"', '"ref%d"' % index)
		index += 1
	var path := DIR + data.sha256_text() + ".tres"
	if not FileAccess.file_exists(path) and ResourceSaver.save(copy, path) != OK:
		return mat
	var result := load(path) as Material
	return result if result else mat


