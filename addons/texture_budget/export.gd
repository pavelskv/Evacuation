@tool
extends EditorExportPlugin

# Filter unused model textures, the legacy smoke effect and reference thumbnails.
# Floor plans, shared atlases and baked lighting are outside these directories.
const SOURCES := ["res://models/arch", "res://models/decals", "res://models/doors",
	"res://models/level", "res://models/rooms"]
# This old sprite material is not used by the current door-fire scene.
# Keep all its dependencies if any scene or script starts using it again.
const OLD_SMOKE := "res://scenes/Smoke/SmokeMaterial.tres"
var smoke_dependencies := {}
var used := {}
var skipped := 0

func _get_name() -> String:
	return "EvacuationTextureExport"

func _export_begin(_features: PackedStringArray, _debug: bool, _path: String, _flags: int) -> void:
	used.clear()
	smoke_dependencies.clear()
	skipped = 0
	collect(EditorInterface.get_resource_filesystem().get_filesystem())
	if used.has(OLD_SMOKE.to_lower()):
		used.merge(smoke_dependencies)

func collect(folder: EditorFileSystemDirectory) -> void:
	for i in folder.get_file_count():
		var path := folder.get_file_path(i)
		if path.begins_with("res://addons/texture_budget/"):
			continue
		if path.get_extension().to_lower() in ["jpg","jpeg","png","webp","svg","ttf","ogg","wav","mp3","exr"]:
			continue
		var targets := smoke_dependencies if path == OLD_SMOKE else used
		for entry in ResourceLoader.get_dependencies(path):
			var dep := entry.get_slice("::",0)
			if dep.begins_with("uid://"):
				var uid := ResourceUID.text_to_id(dep)
				dep = ResourceUID.get_id_path(uid) if ResourceUID.has_id(uid) else entry.get_slice("::",2)
			targets[dep.to_lower()] = true
		# Also keep literal paths for runtime load() and exported file fields.
		if path.get_extension() in ["gd","tscn","tres"]:
			var file := FileAccess.open(path,FileAccess.READ)
			if file:
				while file.get_position()<file.get_length():
					var line := file.get_line()
					if "res://" in line:
						for part in line.replace("'",'"').split('"'):
							if part.begins_with("res://"):
								targets[part.to_lower()] = true
	for i in folder.get_subdir_count():
		collect(folder.get_subdir(i))

func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
	if used.has(path.to_lower()):
		return
	if not used.has("res://models/level/4_et_pol_kab.png"):
		return # No reliable dependency index yet. Preserve the complete export.
	if path == OLD_SMOKE:
		skip()
		return
	if path.get_extension().to_lower() not in ["png","jpg","jpeg"]:
		return
	var legacy_image := path.begins_with("res://assets/images/thumbnail_") or smoke_dependencies.has(path.to_lower())
	if legacy_image or path.get_base_dir() in SOURCES or path.get_base_dir()=="res://models/decals/4et":
		skipped += 1
		skip()

func _export_end() -> void:
	print("Unused textures omitted: ",skipped)
	used.clear()
