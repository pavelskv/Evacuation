extends SceneTree
## Optional offline build. Godot --headless --script tools/build_gallery_atlas.gd
## The source JPGs are in the project reference archive, never loaded during play.
var atlas := Image.create_empty(2048,1024,false,Image.FORMAT_RGB8)
var archive := ZIPReader.new()

func photo(time:String) -> Image:
	var img := Image.new()
	var err := img.load_jpg_from_buffer(archive.read_file("archive/2026-10-16 11-"+time+".JPG"))
	assert(err == OK)
	return img

# Inverse projective mapping from a rectangular UV island to the four
# corners on the wall. Duplicate the edge texels in the mip gutters.
func patch(img:Image, dst:Rect2i, a:Vector2,b:Vector2,c:Vector2,d:Vector2) -> void:
	var m := Transform2D(b-c,d-c,Vector2.ZERO).affine_inverse()*(a-b+c-d)
	var tx := b*(1.+m.x)-a
	var ty := d*(1.+m.y)-a
	for y in range(-6,dst.size.y+6):
		var v := clampf((y+.5)/dst.size.y,0.,1.)
		for x in range(-6,dst.size.x+6):
			var u := clampf((x+.5)/dst.size.x,0.,1.)
			var pt := (a+tx*u+ty*v)/(1.+m.x*u+m.y*v)
			var i := int(pt.x)
			var j := int(pt.y)
			var top := img.get_pixel(i,j).lerp(img.get_pixel(i+1,j),pt.x-i)
			var bottom := img.get_pixel(i,j+1).lerp(img.get_pixel(i+1,j+1),pt.x-i)
			atlas.set_pixel(dst.position.x+x,dst.position.y+y,top.lerp(bottom,pt.y-j))

func _initialize():
	var err := archive.open("res://Фото из реального здания.zip")
	assert(err == OK)
	var board := photo("24-08")
	var right := photo("23-44")
	var left := photo("24-19")
	var hall := photo("23-18")
	patch(board,Rect2i(8,8,2032,512), Vector2(630,463),Vector2(3018,427),Vector2(2982,1086),Vector2(659,1014))
	patch(left,Rect2i(8,536,240,352),Vector2(1616,515),Vector2(1829,515),Vector2(1832,824),Vector2(1620,824))
	patch(left,Rect2i(264,536,240,352),Vector2(2041,515),Vector2(2256,515),Vector2(2253,823),Vector2(2040,823))
	patch(right,Rect2i(520,536,240,352),Vector2(700,1584),Vector2(905,1584),Vector2(907,1880),Vector2(704,1882))
	patch(right,Rect2i(776,536,240,352),Vector2(1174,1569),Vector2(1375,1566),Vector2(1371,1873),Vector2(1174,1874))
	patch(left,Rect2i(1032,536,640,480),Vector2(1258,858),Vector2(2243,858),Vector2(2243,1457),Vector2(1258,1457))
	patch(left,Rect2i(1688,536,112,480),Vector2(2337,680),Vector2(2549,680),Vector2(2546,1499),Vector2(2335,1499))
	patch(right,Rect2i(1816,536,112,480),Vector2(300,1770),Vector2(513,1770),Vector2(522,2660),Vector2(315,2660))
	patch(hall,Rect2i(1944,536,96,136),Vector2(1445,651),Vector2(1500,651),Vector2(1503,726),Vector2(1449,725))
	patch(board,Rect2i(1944,688,96,208),Vector2(3395,716),Vector2(3534,711),Vector2(3518,1060),Vector2(3374,1025))
	patch(board,Rect2i(8,904,216,112),Vector2(2905,1363),Vector2(3139,1419),Vector2(3077,1497),Vector2(2839,1430))
	archive.close()
	err = atlas.save_png("res://models/interiors/gallery.png")
	assert(err == OK)
	quit()

