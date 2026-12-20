class_name HudUI
extends CanvasLayer
## 游戏 HUD：目标提示、交互提示、警报横幅、章节标题卡、黑屏文字、淡入淡出、闪屏

const FONT_PATH := "res://assets/fonts/fusion-pixel-12px-zh_hans.woff2"

var _font: Font
var objective_label: Label
var time_label: Label
var prompt_label: Label
var alarm_label: Label
var alarm_bg: Panel
var title_label: Label
var subtitle_label: Label
var black_text_label: Label
var fade_rect: ColorRect
var flash_rect: ColorRect
var _alarm_on := false
var _t := 0.0


func _ready() -> void:
	layer = 25
	_font = Loc.font()
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)
	var root := Control.new()
	root.name = "HudRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# 闪屏 / 黑幕（放最底层，但位于 HUD 内部）
	flash_rect = ColorRect.new()
	flash_rect.color = Color(1, 1, 1, 1)
	flash_rect.modulate = Color(1, 1, 1, 0)
	flash_rect.position = Vector2.ZERO
	flash_rect.size = Vector2(1280, 720)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash_rect)

	fade_rect = ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 1)
	fade_rect.modulate = Color(1, 1, 1, 0)
	fade_rect.position = Vector2.ZERO
	fade_rect.size = Vector2(1280, 720)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade_rect)

	objective_label = _make_label(root, Vector2(28, 18), 24, Color(1.0, 0.95, 0.72))
	objective_label.size = Vector2(760, 40)
	objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	time_label = _make_label(root, Vector2(28, 56), 20, Color(0.84, 0.9, 1.0))
	time_label.size = Vector2(760, 28)
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	time_label.text = ""

	# 警报横幅：深红半透明底衬 + 闪烁红字（避免直接压在场景亮部上读不清）
	alarm_bg = Panel.new()
	alarm_bg.position = Vector2(640 - 270, 54)
	alarm_bg.size = Vector2(540, 62)
	alarm_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var alarm_sb := StyleBoxFlat.new()
	alarm_sb.bg_color = Color(0.24, 0.03, 0.03, 0.82)
	alarm_sb.border_color = Color(1.0, 0.3, 0.24, 0.95)
	alarm_sb.border_width_left = 6
	alarm_sb.border_width_right = 6
	alarm_sb.set_corner_radius_all(6)
	alarm_bg.add_theme_stylebox_override("panel", alarm_sb)
	alarm_bg.visible = false
	root.add_child(alarm_bg)

	alarm_label = _make_label(root, Vector2(0, 64), 36, Color(1.0, 0.42, 0.36))
	alarm_label.size = Vector2(1280, 50)
	alarm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	alarm_label.text = ""
	alarm_label.visible = false

	prompt_label = _make_label(root, Vector2(0, 470), 24, Color(1.0, 0.92, 0.55))
	prompt_label.size = Vector2(1280, 40)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.text = ""

	title_label = _make_label(root, Vector2(0, 232), 72, Color(1, 1, 1))
	title_label.size = Vector2(1280, 90)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.modulate = Color(1, 1, 1, 0)

	subtitle_label = _make_label(root, Vector2(0, 330), 30, Color(0.82, 0.88, 1.0))
	subtitle_label.size = Vector2(1280, 44)
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.modulate = Color(1, 1, 1, 0)

	black_text_label = _make_label(root, Vector2(0, 320), 36, Color(1, 1, 1))
	black_text_label.size = Vector2(1280, 60)
	black_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	black_text_label.modulate = Color(1, 1, 1, 0)
	black_text_label.text = ""


func _make_label(parent: Control, pos: Vector2, fsize: int, color: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _process(delta: float) -> void:
	_t += delta
	if _alarm_on:
		alarm_label.modulate.a = 0.45 + 0.55 * absf(sin(_t * 7.0))


func show_objective(text: String) -> void:
	objective_label.text = "" if text == "" else Loc.tf("ui.hud.objective", {"text": text})


func set_prompt(text: String) -> void:
	prompt_label.text = text
	prompt_label.visible = text != ""


func set_alarm(on: bool, text: String = "") -> void:
	_alarm_on = on
	alarm_bg.visible = on
	alarm_label.visible = on
	if on:
		alarm_label.text = text if text != "" else Loc.t("ui.hud.alarm")
	else:
		alarm_label.text = ""
	alarm_label.modulate.a = 1.0


func set_time_text(text: String) -> void:
	if time_label != null:
		time_label.text = text
		time_label.visible = text != ""


func _on_locale_changed(_loc: String) -> void:
	_font = Loc.font()
	for l in [objective_label, time_label, prompt_label, alarm_label, title_label, subtitle_label, black_text_label]:
		if l != null:
			l.add_theme_font_override("font", _font)
	if _alarm_on:
		alarm_label.text = Loc.t("ui.hud.alarm")
	if objective_label.text != "":
		show_objective(GameState.objective_text())
	if TimeSystem.active:
		set_time_text(TimeSystem.time_text())


func fade_to(alpha: float, duration: float) -> void:
	if duration <= 0.0:
		fade_rect.modulate.a = alpha
		return
	var tw := create_tween()
	tw.tween_property(fade_rect, "modulate:a", alpha, duration)
	await tw.finished


func flash(color: Color = Color(1, 1, 1), duration: float = 0.35) -> void:
	flash_rect.color = color
	flash_rect.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(flash_rect, "modulate:a", 0.0, duration)
	await tw.finished


func title_card(text: String, sub: String = "", hold: float = 1.6) -> void:
	title_label.text = text
	subtitle_label.text = sub
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(title_label, "modulate:a", 1.0, 0.35)
	tw.tween_property(subtitle_label, "modulate:a", 1.0, 0.45)
	await tw.finished
	await get_tree().create_timer(hold).timeout
	var tw2 := create_tween()
	tw2.set_parallel(true)
	tw2.tween_property(title_label, "modulate:a", 0.0, 0.4)
	tw2.tween_property(subtitle_label, "modulate:a", 0.0, 0.4)
	await tw2.finished


func black_text(text: String, hold: float = 1.5) -> void:
	black_text_label.text = text
	var tw := create_tween()
	tw.tween_property(black_text_label, "modulate:a", 1.0, 0.3)
	await tw.finished
	await get_tree().create_timer(hold).timeout
	var tw2 := create_tween()
	tw2.tween_property(black_text_label, "modulate:a", 0.0, 0.3)
	await tw2.finished
	black_text_label.text = ""
