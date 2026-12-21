extends RefCounted

const LIBRARY := preload("res://models/interiors/office.scn")
const SURFACE := preload("res://models/interiors/surface.gdshader")
const TILE := preload("res://models/interiors/surface_tile.png")
static var meshes := {}
static var materials := {}

static func mesh(id: String) -> Mesh:
	if meshes.is_empty():
		var library := LIBRARY.instantiate()
		for item in library.get_children():
			meshes[String(item.name)] = item.mesh
		library.free()
	return meshes[id]

static func place(parent: Node3D, id: String, pos: Vector3, angle := 0.0, distance := 14.0) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh(id)
	item.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.rotation.y = angle
	item.position = pos
	item.visibility_range_end = distance
	item.visibility_range_end_margin = 1.0
	parent.add_child(item)
	return item

static func finish(node: MeshInstance3D, idx: int, kind: int, paint: String) -> void:
	var old := node.mesh.surface_get_material(idx) as StandardMaterial3D
	if old == null:
		return
	var key := "%s:%s:%d" % [old.resource_path,paint,kind]
	if not materials.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = SURFACE
		mat.set_shader_parameter("tile", TILE)
		mat.set_shader_parameter("finish", old.albedo_texture if old.albedo_texture else TILE)
		mat.set_shader_parameter("kind", kind)
		mat.set_shader_parameter("paint", Color(paint))
		materials[key] = mat
	node.set_surface_override_material(idx,materials[key])

# Reuse existing scene nodes so switches, pivots, collisions, and highlights
# stay on the same objects. Only the mesh resource is replaced.
static var shadow_material: ShaderMaterial
static var shadow_planes := {}
static var trunking: BoxMesh

static func contact(parent: Node3D, pos: Vector3, size: Vector2, amount: float) -> void:
	if shadow_material==null:
		shadow_material=ShaderMaterial.new()
		shadow_material.shader=preload("res://models/interiors/contact.gdshader")
	var key := Vector3(size.x,size.y,amount)
	if not shadow_planes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(shadow_material)
		for uv: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			st.set_color(Color(1.,1.,1.,amount))
			st.set_uv(uv)
			st.add_vertex(Vector3((uv.x-.5)*size.x,0.,(uv.y-.5)*size.y))
		shadow_planes[key]=st.commit()
	var shadow := MeshInstance3D.new()
	shadow.mesh=shadow_planes[key]
	shadow.position=pos
	shadow.visibility_range_end=8.
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(shadow)

const COMPONENTS := {
	"Plane_002":"Chair","shkaf_002":"Cupboard","rozetka":"Socket","vikl":"Switch",
	"monitor_2":"Workstation",
	"shkaf_005":"Wardrobe","shkaf_006":"Left","shkaf_007":"Right",
	"Cube_003":"Drawers","Cube_001":"Books","shmot":"Folder"
}

static func dress_room(room: Node3D) -> void:
	var desks: Array[MeshInstance3D] = []
	var equipment: Array[MeshInstance3D] = []
	var windows: Array[MeshInstance3D] = []
	var walls := AABB()
	var alarm: MeshInstance3D
	var shell: MeshInstance3D
	for node in room.find_children("*","MeshInstance3D",true,false):
		var item := node as MeshInstance3D
		var id := String(item.name)
		# The original desks and alarm units already have their own UVs,
		# lightmaps and materials. Keep those meshes intact.
		if id in ["table_005","table_009","table_015","table_013","opoveshatel"]:
			item.visibility_range_end = 13.0
			if id=="table_009":
				desks.append(item)
			elif id=="opoveshatel":
				alarm = item
		elif id in COMPONENTS:
			if id.begins_with("Cube") and item.get_parent().scene_file_path.get_base_dir()!="res://models/office":
				continue
			item.mesh = mesh(COMPONENTS[id])
			item.visibility_range_end = 13.0
			match id:
				"Plane_002":contact(item,Vector3(0.,.013,0.),Vector2(.84,.84),.31)
				"monitor_2":
					contact(item,Vector3(0.,.001,0.),Vector2(.39,.33),.38)
					contact(item,Vector3(-.015,.001,-.265),Vector2(.56,.23),.33)
				"shkaf_005":contact(item,Vector3(0.,.015,0.),Vector2(.97,1.56),.42)
				"shmot":contact(item,Vector3(.084,-.001,0.),Vector2(.48,.38),.36)
			if id=="monitor_2" or id=="shmot":
				equipment.append(item)
		elif id=="4et_008":
			windows.append(item)
		elif id=="Screen":
			item.visibility_range_end = 13.0
		elif id=="wall_door_038":
			occlude(item)
			place(item,"DoorTrim",Vector3.ZERO)
		elif id.begins_with("4et_") and item.mesh.get_surface_count()>=3:
			shell = item
			walls = (room.global_transform.affine_inverse() * item.global_transform) * item.get_aabb()
			occlude(item)
			for idx in item.mesh.get_surface_count():
				var mat := item.mesh.surface_get_material(idx) as StandardMaterial3D
				if not mat: continue
				if mat.albedo_texture and "pol_kab" in mat.albedo_texture.resource_path:
					finish(item,idx,3,"c2ae9a")
				elif mat.normal_texture and "oboi" in mat.normal_texture.resource_path:
					finish(item,idx,5,"d8c6bc")
				elif not mat.albedo_texture and absf(mat.albedo_color.r-.9063)<.002 and absf(mat.albedo_color.b-.9063)<.002:
					finish(item,idx,6,"c2c8cc")
		elif id.begins_with("Decal") and item.mesh is PlaneMesh:
			item.visibility_range_end = 20.0
			if item.position.y<1.0 and item.mesh.size.x>1.0 and item.position.z< -5.0:
				item.layers=0
				place(item.get_parent(),"Radiator",item.position+Vector3.BACK*.014)
	if not shell:
		return
	if desks.is_empty() and walls.size.x > 11.0:
		_add_workstations(room, walls, desks, equipment)
	_dress_desks(desks, equipment)
	# The moving sash is on the right. The stack of blinds and the pot
	# occupy the fixed left section of each window only.
	for i in windows.size():
		var w := windows[i]
		var sill := room.to_local(w.to_global(w.get_aabb().get_center()))
		sill.y = 1.25
		place(room, "Blinds", sill + Vector3(0,0,.195), 0., 12.)
		if i % 2 == 0 or windows.size() == 2:
			place(room, "Plant", sill + Vector3(-.13,0,.208), float(i)*1.8, 9.)
	place(room, "Notes", Vector3(walls.end.x-.005,1.565,-2.81), -PI*.5, 10.)
	if shell.mesh.get_surface_count()==5:
		for depth in [-1.8,-3.99]:
			var socket := place(room,"Socket",Vector3(walls.end.x-.037,.943,depth),0.,6.)
			socket.rotation.z = -PI*.5
	if alarm:
		var location := room.to_local(alarm.global_position)
		var start := location.y+.091
		if not trunking:
			trunking = BoxMesh.new()
			var plastic := StandardMaterial3D.new()
			plastic.albedo_color = Color("cacdcc")
			plastic.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			trunking.material = plastic
		var wire_cover := MeshInstance3D.new()
		wire_cover.mesh = trunking
		wire_cover.scale = Vector3(.026,2.785-start,.056)
		wire_cover.position = Vector3(walls.end.x-.013,(2.785+start)*.5,location.z)
		wire_cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wire_cover.visibility_range_end = 10.
		room.add_child(wire_cover)
	if room.scene_file_path.ends_with("cabinet_3_big.tscn"):
		place(room,"Chair",Vector3(-4.82,0,-4.05),-PI*.5)
		place(room,"Chair",Vector3(-.24,0,-3.47),PI*.63)
	if room.scene_file_path.ends_with("cabinet_3_big_left.tscn"):
		place(room,"Chair",Vector3(5.12,0,-4.12),PI*.5)
	if room.scene_file_path.ends_with("cabinet_2.tscn") or walls.size.x > 11.:
		_add_shelf(room,Vector3(walls.position.x+.203,0,-2.93),PI*.5)

static func _add_shelf(room: Node3D, pos: Vector3, angle: float) -> void:
	var shelf := place(room,"Shelving",pos,angle,14.)
	var box := BoxShape3D.new()
	box.size = Vector3(.86,1.93,.38)
	var body := StaticBody3D.new()
	var hit := CollisionShape3D.new()
	hit.position.y = .965
	hit.shape = box
	body.add_child(hit)
	shelf.add_child(body)
	contact(shelf, Vector3(0,.012,0),Vector2(1.11,.61),.47)

# The two four-window rooms have no original desk nodes. Use the same
# unmodified desk scene with a wide aisle down the middle of each room.
static func _add_workstations(room: Node3D, walls: AABB, desks: Array[MeshInstance3D], equipment: Array[MeshInstance3D]) -> void:
	var columns := [-8.73,-6.26,-3.79] if walls.end.x < 2.0 else [2.22,4.54,8.24]
	for row in 2:
		for column in 3:
			var table := preload("res://models/office/table2.glb").instantiate() as Node3D
			# Counteract table2.glb's built-in half-turn on the mesh node.
			table.rotation.y = PI
			table.position = Vector3(columns[column],0,-.18-row*3.36)
			room.add_child(table)
			var desk := table.get_node("table_009") as MeshInstance3D
			desk.visibility_range_end = 13.
			# Added after the lighting bake. Reuse the original GLB maps,
			# with ambient fill only on these previously empty desks.
			var surface := desk.mesh.surface_get_material(0) as StandardMaterial3D
			if not materials.has("unbaked_desk"):
				var fill := surface.duplicate() as StandardMaterial3D
				fill.emission_enabled = true
				fill.emission_texture = surface.albedo_texture
				fill.emission_energy_multiplier = .77
				materials["unbaked_desk"] = fill
			desk.material_override = materials["unbaked_desk"]
			desks.append(desk)
			var pc := place(desk,"Workstation",Vector3(.265,.755,-.65),-PI*.5,13.)
			pc.name = "Desktop"
			equipment.append(pc)
			place(desk,"Chair",Vector3(1.13,0,-.68),PI*.5,13.)
			contact(desk,Vector3(.44,.012,-.65),Vector2(1.25,1.75),.35)
			contact(desk,Vector3(1.13,.012,-.68),Vector2(.86,.86),.32)
			if table.find_children("*","CollisionShape3D",true,false).is_empty():
				var shape := BoxShape3D.new()
				shape.size = Vector3(.8,.755,1.3)
				var body := StaticBody3D.new()
				var hit := CollisionShape3D.new()
				hit.shape = shape
				hit.position = Vector3(.4,.3775,-.65)
				body.add_child(hit)
				desk.add_child(body)

static func _footprint(bounds: AABB) -> Rect2:
	return Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z)

# Check the complete desk footprint, including angled keyboards, mouse pads
# and the interactive document folder. Never cover an existing task object.
static func _dress_desks(desks: Array[MeshInstance3D], equipment: Array[MeshInstance3D]) -> void:
	var phone_count := 0
	var fan_count := 0
	for i in desks.size():
		var desk := desks[i]
		var occupied: Array[Rect2] = []
		var worktop := Rect2(.013,-1.287,.774,1.274)
		var has_pc := false
		var orientation := -PI*.5
		for item in equipment:
			var t := desk.global_transform.affine_inverse() * item.global_transform
			var bounds := item.get_aabb()
			if item.name != &"shmot":
				# The loose cable hangs below the rear edge of the desktop.
				bounds = AABB(Vector3(-.38,0,-.34),Vector3(.647,.5,.499))
				if worktop.has_point(Vector2(t.origin.x,t.origin.z)):
					has_pc = true
					orientation = t.basis.get_euler().y
			var footprint := _footprint(t * bounds)
			if worktop.intersects(footprint):
				occupied.append(footprint.grow(.012))
		var options := ["Phone","Stationery"] if has_pc else ["Files","Stationery","Fan"]
		if not has_pc and i%2 == 1:
			options.reverse()
		var count := 0
		for id: String in options:
			if (id == "Phone" and phone_count >= 2) or (id == "Fan" and fan_count >= 1):
				continue
			var angle := orientation + (.12 if id == "Phone" else -.07)
			var area := _footprint(Transform3D(Basis(Vector3.UP,angle),Vector3.ZERO) * mesh(id).get_aabb())
			for pos: Vector2 in [Vector2(.265,-.20),Vector2(.285,-1.09),Vector2(.565,-1.11),Vector2(.57,-.19),Vector2(.38,-.71),Vector2(.57,-.99)]:
				var slot := Rect2(pos-area.size*.5,area.size)
				if not worktop.encloses(slot):
					continue
				var free := true
				for rect in occupied:
					if rect.intersects(slot):
						free = false
						break
				if not free:
					continue
				var center := pos-area.get_center()
				place(desk,id,Vector3(center.x,.756,center.y),angle,7.5)
				occupied.append(slot.grow(.012))
				if id == "Phone": phone_count += 1
				if id == "Fan": fan_count += 1
				count += 1
				break
			if count == 2 or (not has_pc and i%3 == 2):
				break

# Use the opaque wall/floor polygons themselves, including door and window
# openings. Each template shares one resource across all of its instances.
static var occluders := {}

static func occlude(item: MeshInstance3D) -> void:
	if OS.has_feature("web"):
		return
	var source := item.mesh
	if not occluders.has(source):
		var vertices := PackedVector3Array()
		var indices := PackedInt32Array()
		for i in source.get_surface_count():
			var mat := source.surface_get_material(i) as StandardMaterial3D
			if not mat or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			var arrays := source.surface_get_arrays(i)
			var base := vertices.size()
			vertices.append_array(arrays[Mesh.ARRAY_VERTEX])
			var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for index in ids:
				indices.append(base + index)
		var shape := ArrayOccluder3D.new()
		shape.set_arrays(vertices, indices)
		occluders[source] = shape
	var instance := OccluderInstance3D.new()
	instance.occluder = occluders[source]
	item.add_child(instance)
