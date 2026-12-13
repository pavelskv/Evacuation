extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var f=load("res://scenes/FireTraining/training.tscn").instantiate()
	root.add_child(f)
	await process_frame
	await process_frame
	print("START ",f.step," ",f.view.position," ",f.door.get_child(0).transform*f.door.get_child(0).get_aabb())
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		capture("start")
	f.act(KEY_F)
	f.act(KEY_3)
	assert(f.digits=="")
	for key in [KEY_1,KEY_1,KEY_2]: f.act(key)
	f.act(KEY_2)
	assert(f.step==f.Step.CALL)
	f.act(KEY_1)
	f.view.position=Vector3(0.44,1.59,-0.6)
	assert(not f.walkable(Vector3(0.44,1.59,0)))
	f.act(KEY_E)
	for i in range(-6,17):
		assert(f.walkable(Vector3(0.44,1.59,i*0.1)))
	if DisplayServer.get_name()!="headless":
		f.view.position=Vector3(0.44,1.59,2.15)
		f.view.look_at(Vector3(2.55,1.1,0.89))
		await process_frame
		await RenderingServer.frame_post_draw
		capture("corridor")
	f.view.position=Vector3(2.4,1.59,1.7)
	f.act(KEY_E)
	assert(f.step==f.Step.CHECK)
	for key in [KEY_1,KEY_Q,KEY_R]: f.act(key)
	f.view.position=Vector3(0.42,1.59,-0.45)
	if DisplayServer.get_name()!="headless":
		await create_timer(0.55).timeout
		f.view.look_at(f.FIRE)
		await process_frame
		await RenderingServer.frame_post_draw
		capture("aim")
	for i in 3:
		f.view.look_at(f.FIRE+Vector3((i-1)*0.32,0,0))
		assert(f.aim_zone()==i)
		f.spray(0.7,i)
	assert(f.step==f.Step.LEAVE)
	f.view.position=Vector3(0.4,1.59,1.3)
	f.act(KEY_E)
	print("SUCCESS ",f.result)
	f.step=f.Step.AIM
	f.zones=[1.0,1.0,1.0]
	f.spray(9,-1)
	print("EMPTY ",f.result)
	f.step=f.Step.ALERT
	f.act(KEY_X)
	print("EXIT ",f.result)
	f.free()
	quit()

func capture(file: String):
	var im=root.get_texture().get_image()
	im.resize(760,428)
	im.save_png("res://.godot/"+file+".png")


