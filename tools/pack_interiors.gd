extends SceneTree
const DIR := "res://models/interiors/"
func _initialize():
	var raw=JSON.parse_string(FileAccess.get_file_as_string("res://.godot/kit.json"))
	var material=ShaderMaterial.new()
	material.shader=load(DIR+"office.gdshader")
	material.set_shader_parameter("atlas",load(DIR+"detail.png"))
	material.set_shader_parameter("relief",load(DIR+"detail_normal.png"))
	material.set_shader_parameter("grain",load(DIR+"surface_tile.png"))
	var catalog=Node3D.new()
	catalog.name="Interiors"
	for id in raw:
		# Keep prototypes in Blender only. These have original GLB assets.
		if id in ["Desk","Return","Corner","Speaker"]:
			continue
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(material)
		var verts=raw[id]
		for i in range(0,verts.size(),3):
			for j in [0,2,1]:
				var e=verts[i+j]
				st.set_normal(Vector3(e[3],e[4],e[5]).normalized())
				st.set_uv(Vector2(e[6],e[7]))
				var rgb := Color(e[8])
				st.set_color(Color(rgb.r*e[9],rgb.g*e[9],rgb.b*e[9]))
				st.add_vertex(Vector3(e[0],e[1],e[2]))
		st.index()
		st.generate_tangents()
		var m=MeshInstance3D.new()
		m.name=id
		m.mesh=st.commit()
		catalog.add_child(m)
		m.owner=catalog
	var scene=PackedScene.new()
	scene.pack(catalog)
	print("Kit: ",catalog.get_child_count()," ",error_string(ResourceSaver.save(scene,DIR+"office.scn",ResourceSaver.FLAG_COMPRESS)))
	catalog.free()
	quit()
