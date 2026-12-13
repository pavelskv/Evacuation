extends SceneTree
const DIR = "res://scenes/FireTraining/"
var bvh := TriangleMesh.new()
var samples := PackedVector3Array()

func illumination(p: Vector3, n: Vector3) -> Color:
	p += n*0.025
	var open := 0.0
	for dir in samples:
		var ray := dir if dir.dot(n)>0 else -dir
		if bvh.intersect_segment(p,p+ray*0.92).is_empty(): open+=1
	var ambient := 0.24+0.37*open/samples.size()
	var direct := 0.0
	var nearest := roundf(p.x/4.5)*4.5
	for offset in [-4.5,0.0,4.5]:
		var lamp := Vector3(nearest+offset,3.06,1.76)
		var v := lamp-p
		var cosine := n.dot(v.normalized())
		if cosine<=0 or v.length_squared()>42: continue
		if bvh.intersect_segment(p,lamp).is_empty():
			direct+=cosine*4.2/(1.7+v.length_squared())
	return Color(1,0.97,0.93)*ambient+Color(0.92,0.97,1)*direct

func _initialize():
	var mesh = load(DIR+"floor.res").duplicate()
	if mesh.lightmap_unwrap(Transform3D.IDENTITY,0.12)!=OK: quit(1); return
	var size: Vector2i = mesh.lightmap_size_hint
	print(size)
	bvh.create_from_faces(mesh.get_faces())
	for i in 24:
		var y := (i+0.5)/24.0
		var radius := sqrt(1-y*y)
		samples.append(Vector3(radius*cos(i*2.39996),y,radius*sin(i*2.39996)))
	var image := Image.create_empty(size.x,size.y,false,Image.FORMAT_RGBAH)
	for s in mesh.get_surface_count():
		var arr=mesh.surface_get_arrays(s)
		var idx=arr[Mesh.ARRAY_INDEX]
		var uv: PackedVector2Array=arr[Mesh.ARRAY_TEX_UV2]
		for i in uv.size(): uv[i]=uv[i]*Vector2(size)-Vector2(0.5,0.5)
		for i in range(0,idx.size(),3):
			var a=idx[i]
			var b=idx[i+1]
			var c=idx[i+2]
			var rect=Rect2(uv[a],Vector2.ZERO).expand(uv[b]).expand(uv[c])
			var tr=Transform2D(uv[b]-uv[a],uv[c]-uv[a],uv[a])
			if absf(tr.determinant())<0.00001: continue
			var inv=tr.affine_inverse()
			for y in range(ceili(rect.position.y),floori(rect.end.y)+1):
				for x in range(ceili(rect.position.x),floori(rect.end.x)+1):
					var w=inv*Vector2(x,y)
					if w.x<0 or w.y<0 or w.x+w.y>1: continue
					var p=arr[0][a]*(1-w.x-w.y)+arr[0][b]*w.x+arr[0][c]*w.y
					var n=arr[1][a]*(1-w.x-w.y)+arr[1][b]*w.x+arr[1][c]*w.y
					var color=illumination(p,n.normalized())
					color.a=1
					image.set_pixel(x,y,color)
	for pass_index in 3:
		var old=image.duplicate()
		for y in size.y:
			for x in size.x:
				if old.get_pixel(x,y).a>0: continue
				for step in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
					var q=Vector2i(x,y)+step
					if Rect2i(Vector2i.ZERO,size).has_point(q) and old.get_pixelv(q).a>0:
						image.set_pixel(x,y,old.get_pixelv(q))
						break
	image.convert(Image.FORMAT_RGBH)
	print(image.save_exr(DIR+"corridor.exr"))
	var data=LightmapGIData.new()
	data.user_data=[NodePath("../Floor"),Rect2(0,0,1,1),0,-1]
	var probes=data.probe_data
	probes.bounds=mesh.get_aabb()
	probes.interior=true
	data.probe_data=probes
	print(ResourceSaver.save(mesh,DIR+"floor_lit.res",ResourceSaver.FLAG_COMPRESS))
	print(ResourceSaver.save(data,DIR+"light.res",ResourceSaver.FLAG_COMPRESS))
	quit()
