extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var level = load("res://scenes/Floors/et_4.tscn").instantiate()
	root.add_child(level)
	var main: Node = load("res://scenes/Main/main.tscn").instantiate()
	var templates: Array = main.get_node("GameManager").cabinet_scenes
	var desks := 0
	var alarms := 0
	var added := 0
	for template in templates:
		var room: Node3D = template.instantiate()
		var originals := {}
		for entry in room.find_children("*","MeshInstance3D",true,false):
			if entry.name == "opoveshatel":
				alarms += 1
			elif String(entry.name).begins_with("table_"):
				desks += 1
			else:
				continue
			originals[entry] = entry.mesh
		root.add_child(room)
		for item in originals:
			assert(item.mesh == originals[item])
			assert(item.material_override == null)
			for index in item.mesh.get_surface_count():
				assert(item.get_surface_override_material(index) == null)
		# New furniture must stay inside the room and clear of its spawn
		# and the route from the spawn into the centre aisle.
		var spawn: Vector3 = room.get_node("PlayerSpawn").position
		for desk in room.find_children("table_009","MeshInstance3D",true,false):
			if originals.has(desk):
				continue
			var bounds: AABB = desk.global_transform * desk.get_aabb()
			var free_space := bounds.grow(.30)
			var near_wall := -9.89 if spawn.x < 0. else -1.03
			assert(bounds.position.x > near_wall and bounds.end.x < near_wall+11.8)
			assert(bounds.position.z > -5.72 and bounds.end.z < -.10)
			assert(free_space.intersects_segment(Vector3(spawn.x,.5,spawn.z), Vector3(spawn.x,.5,-2.45)) == null)
			assert(free_space.intersects_segment(Vector3(spawn.x,.5,-2.45), Vector3(.44,.5,-2.45)) == null)
			assert(free_space.intersects_segment(Vector3(.44,.5,-2.45), Vector3(.44,.5,0)) == null)
			added += 1
		room.free()
	main.free()
	assert(added==12)
	print('PASS: new desks clear of spawn and aisle, desks=',added)
	assert(alarms>0 and desks>0)
	print("PASS: original meshes and materials, desks=",desks," alarms=",alarms)
	var viewer = load("res://scenes/Plan/PlanViewer.tscn").instantiate()
	root.add_child(viewer)
	viewer.animation_duration = .002
	var maps = level.get_node("Plans").get_children()
	assert(maps.size()==8)
	for plan in maps:
		var path := "res://assets/images/plan%d.webp" % plan.floor_number
		assert(plan.plan_path == path)
		assert(not ResourceLoader.has_cached(path))
		plan.interact()
		assert(viewer.is_open and viewer.painting_texture.texture.resource_path == path)
		assert(viewer.painting_texture.texture.get_width() > 1300)
		while viewer._is_animating:
			await process_frame
		viewer.close_painting()
		await viewer.viewer_closed
		await process_frame
		assert(not ResourceLoader.has_cached(path))
	print("PASS: 8 plan interactions, one full-size image at a time")
	var camera := Camera3D.new()
	level.add_child(camera)
	camera.position = Vector3(71,-5.8,-1.1)
	camera.look_at(Vector3(57,-6,-.92))
	var policy := preload("res://scripts/scene_resolution.gd").new()
	level.add_child(policy)
	policy.set_process(false)
	var initial := root.scaling_3d_scale
	policy._last_size = Vector2i(1920,1080)
	policy._sample(25.0)
	policy._sample(25.0)
	assert(is_equal_approx(root.scaling_3d_scale,.68))
	for j in 3:
		await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(960,540,Image.INTERPOLATE_LANCZOS)
		img.save_png("res://.godot/scaled.png")
	for j in 10:
		policy._sample(60.0)
	assert(is_equal_approx(root.scaling_3d_scale,initial))
	policy._sample(18.0)
	level.free()
	assert(is_equal_approx(root.scaling_3d_scale,initial))
	print("PASS: frame-rate steps, recovery and viewport reset")
	viewer.free()
	quit()

