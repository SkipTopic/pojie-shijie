extends Control
## 字体渲染测试：用 Fusion Pixel 12px 渲染中文，保存截图。
## 用法： godot --path . res://tests/font_test.tscn -- --out=docs/reports/font_test.png

var _out_path := "res://docs/reports/font_test.png"
var _frame := 0
var _saved := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out_path = a.substr(6)
	var font: FontFile = load("res://assets/fonts/fusion-pixel-12px-zh_hans.woff2")
	print("FONT loaded=", font != null, " name=", font.get_font_name() if font != null else "null")

	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.08, 0.13)
	bg.position = Vector2.ZERO
	bg.size = Vector2(640, 360)
	add_child(bg)

	var title := Label.new()
	title.add_theme_font_override("font", font)
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", Color(1, 1, 1))
	title.position = Vector2(16, 14)
	title.text = "破裂的世界 — 双面生活"
	add_child(title)

	var body := Label.new()
	body.add_theme_font_override("font", font)
	body.add_theme_font_size_override("font_size", 12)
	body.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))
	body.position = Vector2(16, 44)
	body.text = "林昼：……这是哪儿？\n顾清岚：不可能。太危险了。\n夏栀：装置只剩最后一个了，学姐。\n钟怀远：外面一小时，这里八小时。\n【镜界研究所】镜钥 / 裂镜 / 倒影·林昼"
	add_child(body)


func _process(_delta: float) -> void:
	_frame += 1
	if _frame == 12 and not _saved:
		_saved = true
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var err := img.save_png(_out_path)
		print("FONT save_err=", err, " out=", _out_path)
		get_tree().quit()
