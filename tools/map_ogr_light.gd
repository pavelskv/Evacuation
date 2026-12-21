extends SceneTree
# Copy the matching stairwell's lightmap charts to the new mirrored partition.
# The wall and rail geometry and the collision body still come from ogr.glb.
const DIR := "res://scenes/Floors/"
const TARGET := NodePath("../Stairs/ogr/4et_001")
const SOURCE := NodePath("../4_et/4et_014")

func _initialize():
	# Headless rendering discards the irradiance probes when saving the bake.
	if DisplayServer.get_name() == "headless":
		push_error("Run with a graphics renderer to preserve light probes.")
		quit(1)
		return
	var building = load("res://models/level/4_et.glb").instantiate()
	var partition = load("res://models/level/ogr.glb").instantiate()
	var source: MeshInstance3D = building.get_child(0)
	var target: MeshInstance3D = partition.get_child(0)
	var src = source.mesh.surface_get_arrays(2)
	var dst = target.mesh.surface_get_arrays(0)
	var mirror := Transform3D(Basis.from_scale(Vector3(-1,1,1)),Vector3(53.8727,-7.4,-2.67))
	var wall := SurfaceTool.new()
	wall.begin(Mesh.PRIMITIVE_TRIANGLES)
	wall.set_material(source.mesh.surface_get_material(2))
	var candidate_faces := []
	for i in range(0,src[Mesh.ARRAY_INDEX].size(),3):
		var pt: Vector3 = source.transform*src[0][src[Mesh.ARRAY_INDEX][i]]
		if absf(pt.x-53.675)<.22 and pt.y< -4 and pt.y> -7.42 and pt.z< -2.64 and pt.z> -8.43:
			candidate_faces.append(i)
	# The two meshes use opposite quad diagonals. Project each triangle
	# through the atlas chart of the face containing its mirrored centroid.
	for j in range(0,dst[Mesh.ARRAY_INDEX].size(),3):
		var face := PackedVector3Array()
		for k in 3:
			var id = dst[Mesh.ARRAY_INDEX][j+k]
			face.append(mirror*(target.transform*dst[0][id]))
		var center := (face[0]+face[1]+face[2])/3.0
		var normal: Vector3 = mirror.basis*target.transform.basis*dst[1][dst[Mesh.ARRAY_INDEX][j]]
		var best := INF
		var uv := PackedVector2Array()
		for i in candidate_faces:
			var ids = src[Mesh.ARRAY_INDEX].slice(i,i+3)
			if normal.dot(source.transform.basis*src[1][ids[0]])<.99:continue
			var tri := PackedVector3Array()
			for id in ids:tri.append(source.transform*src[0][id])
			var weights := Geometry3D.get_triangle_barycentric_coords(center,tri[0],tri[1],tri[2]).maxf(0)
			weights /= weights.x+weights.y+weights.z
			var nearest := tri[0]*weights.x+tri[1]*weights.y+tri[2]*weights.z
			var error := center.distance_to(nearest)
			if error>=best:continue
			best=error
			uv.clear()
			for p in face:
				var w := Geometry3D.get_triangle_barycentric_coords(p,tri[0],tri[1],tri[2])
				var coord := Vector2.ZERO
				for k in 3:coord+=src[Mesh.ARRAY_TEX_UV2][ids[k]]*w[k]
				uv.append(coord)
		if best>.012:
			push_error("Unmatched partition triangle %s" % j)
			quit(1)
			return
		for k in 3:
			var v = dst[Mesh.ARRAY_INDEX][j+k]
			wall.set_uv(dst[Mesh.ARRAY_TEX_UV][v])
			wall.set_uv2(uv[k])
			wall.set_normal(dst[Mesh.ARRAY_NORMAL][v])
			wall.add_vertex(dst[0][v])
	wall.index()
	wall.generate_tangents()
	var mesh := wall.commit()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,target.mesh.surface_get_arrays(1))
	mesh.surface_set_material(1,load(DIR+"central_inset.res").surface_get_material(0))
	mesh.lightmap_size_hint = source.mesh.lightmap_size_hint
	var data: LightmapGIData=load("res://scenes/Main/main.lmbake")
	var users=data.user_data
	var source_index := users.find(SOURCE)
	assert(source_index >= 0 and source_index%4 == 0 and not data.uses_spherical_harmonics)
	var error := ResourceSaver.save(mesh,DIR+"ogr_lit.res",ResourceSaver.FLAG_COMPRESS)
	if error==OK and not users.has(TARGET):
		users.append_array([TARGET,users[source_index+1],users[source_index+2],-1])
		data.user_data=users
		assert(data.user_data.size()==users.size())
		error=ResourceSaver.save(data,data.resource_path,ResourceSaver.FLAG_COMPRESS)
	print("Partition: ",error_string(error)," lightmap entries ",data.user_data.size()/4)
	building.free()
	partition.free()
	quit(error)
