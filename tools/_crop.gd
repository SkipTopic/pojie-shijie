extends SceneTree
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var img := Image.load_from_file(a[0])
	var x := int(a[2]); var y := int(a[3]); var w := int(a[4]); var h := int(a[5]); var k := float(a[6])
	var reg := img.get_region(Rect2i(x, y, w, h))
	reg.resize(int(w * k), int(h * k), Image.INTERPOLATE_NEAREST)
	reg.save_png(a[1])
	print("CROP_OK")
	quit()
