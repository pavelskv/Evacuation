extends SceneTree

# Extract only the first storey in the coordinate system of room 105.
func _initialize():
	var building = load("res://scenes/Floors/et_4.tscn").instantiate()
	var doors = building.get_node("Doors/Et1")
	var origin: Transform3D = doors.get_node("4_et_door110").transform.affine_inverse()
	var source = building.get_node("4_et").get_child(0)
	var t: Transform3D = origin * source.transform
	var result := ArrayMesh.new()
	for surface in source.mesh.get_surface_count():
		var a = source.mesh.surface_get_arrays(surface)
		var indices = a[Mesh.ARRAY_INDEX]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(source.mesh.surface_get_material(surface))
		var count := 0
		for i in range(0,indices.size(),3):
			var tri := []
			for j in range(i,i+3):
				var k = indices[j]
				tri.append([t*a[0][k],t.basis*a[1][k],a[Mesh.ARRAY_TEX_UV][k]])
			for plane in [Plane(Vector3.UP,-0.84),Plane(Vector3.DOWN,-3.31)]:
				var clipped := []
				for j in tri.size():
					var p = tri[j-1]
					var q = tri[j]
					var u = plane.distance_to(p[0])
					var v = plane.distance_to(q[0])
					if (u>=0)!=(v>=0):
						var w = u/(u-v)
						clipped.append([p[0].lerp(q[0],w),p[1].lerp(q[1],w),p[2].lerp(q[2],w)])
					if v>=0: clipped.append(q)
				tri = clipped
			for j in range(2,tri.size()):
				for p in [tri[0],tri[j-1],tri[j]]:
					st.set_normal(p[1].normalized())
					st.set_uv(p[2])
					st.add_vertex(p[0])
					count += 1
		if count:
			st.index()
			st.generate_tangents()
			st.commit(result)
	print(result.get_aabb())
	var dir := "res://scenes/FireTraining/"
	ResourceSaver.save(result,dir+"floor.res",ResourceSaver.FLAG_COMPRESS)
	var root := MeshInstance3D.new()
	root.mesh=load(dir+"floor_lit.res") if ResourceLoader.exists(dir+"floor_lit.res") else load(dir+"floor.res")
	root.name="Floor1"
	for door in doors.get_children():
		if door.name=="4_et_door110": continue
		var instance = load("res://models/doors/4_et_door.glb").instantiate()
		instance.transform=origin*door.transform
		root.add_child(instance,true)
		instance.owner=root
	var packed := PackedScene.new()
	packed.pack(root)
	ResourceSaver.save(packed,dir+"floor.tscn")
	root.free()
	building.free()
	quit()


