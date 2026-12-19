extends SceneTree
## 从概念图裁切主角头像生成 Android 启动图标（192 与 432）
func _init() -> void:
	var src := "res://generated-images/bosses_lineup.png"
	var img := Image.load_from_file(ProjectSettings.globalize_path(src))
	print("src size=", img.get_size())
	var crop := img.get_region(Rect2i(891, 0, 380, 380))
	var i192 := crop.duplicate()
	i192.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	i192.save_png(ProjectSettings.globalize_path("res://assets/icon_192.png"))
	var i432 := crop.duplicate()
	i432.resize(432, 432, Image.INTERPOLATE_LANCZOS)
	i432.save_png(ProjectSettings.globalize_path("res://assets/icon_432.png"))
	print("ICON_OK")
	quit()
