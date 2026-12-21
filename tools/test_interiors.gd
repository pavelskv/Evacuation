extends SceneTree
# Run twice with a graphics driver. Pass -- --control to skip the interior kit.
func _initialize():
	if DisplayServer.get_name()=="headless":
		push_error("The comparison needs a graphics renderer.")
		quit(1)
		return
	run.call_deferred()

func run():
	var control := "--control" in OS.get_cmdline_user_args()
	var label := "control" if control else "interiors"
	var main=load("res://scenes/Main/main.tscn").instantiate()
	var scenes=main.get_node("GameManager").cabinet_scenes
	main.set_script(null)
	for child in main.get_children():
		if child.name not in ["Et_4","WorldEnvironment","Exterior","firelom","firelom2","RearRailings"]:child.free()
	if control:
		main.get_node("Et_4").set_script(null)
	root.add_child(main)
	var pc: Node3D
	var templates := {}
	var anchor:Node3D
	var count=0
	for d in get_nodes_in_group("cabinet_doors"):
		var room=scenes[d.cabinet_id-1].instantiate()
		templates[d.cabinet_id]=true
		if d.door_id==409:
			pc=room.player_computer
		if control:
			room.set_script(null)
		room.transform=d.global_transform
		main.add_child(room)
		if d.door_id==409:anchor=room
		d.queue_free()
		count+=1
	print(label," rooms ",count, " templates ",templates.size()," size ",root.size)
	if not pc or templates.size()!=scenes.size():
		push_error("Missing PC or incomplete room coverage")
		quit(1)
		return
	pc.set_screen(true,false)
	var cam=Camera3D.new()
	main.add_child(cam)
	cam.current=true
	cam.fov=70
	var shots=[
	[anchor.to_global(Vector3(-.38,1.57,-2.3)),anchor.to_global(Vector3(-2.5,1.18,-4.89))],
	[anchor.to_global(Vector3(-2.99,1.37,-.95)),anchor.to_global(Vector3(-2.39,1.01,-.94))],
	[Vector3(67,1.62,-.9),Vector3(74,1.4,-1.15)],
	[Vector3(71,-5.8,-1.1),Vector3(57,-6,-.92)],
	[Vector3(38.4,-10.35,-12.17),Vector3(44,-10.3,-19.8)],
	[Vector3(53.12,-9.48,6.52),Vector3(51.25,-10.01,9.27)],
	[anchor.to_global(Vector3(.38,1.58,-.81)),anchor.to_global(Vector3(-1,.98,-4.48))],
	[Vector3(44.7,-10.35,-12.1),Vector3(45,-10.18,-20)],
	[Vector3(63.7,-2.12,-1.66),Vector3(62.46,-2.25,0)],
	[anchor.to_global(Vector3(-1.7,1.61,-2.47)),anchor.to_global(Vector3(-2.36,1.03,-.92))]]
	await process_frame
	for i in shots.size():
		cam.global_position=shots[i][0]
		cam.look_at(shots[i][1])
		for j in 12:await process_frame
		var start=Time.get_ticks_usec()
		for j in 80:await process_frame
		print("shot ",i," ms ",snappedf((Time.get_ticks_usec()-start)/80000.0,.01)," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," tris ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," tex ",int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576))
		await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		img.resize(960,540,Image.INTERPOLATE_LANCZOS)
		img.save_png("res://.godot/%s%d.png"%[label,i])
	main.free()
	quit()
