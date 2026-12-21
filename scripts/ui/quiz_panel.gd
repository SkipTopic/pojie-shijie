class_name QuizPanel
extends CanvasLayer
## 课堂抽问面板（每日 1 题四选一）：
##  - open_question(q, subject_name, teacher_name)：显示题干（可选原文 passage）+ A/B/C/D 四选项
##  - 点「确定」后禁用选项、显示对错 / 解析 / 奖励文案，并发出 answered(qid, chosen, correct) 一次
##  - 点「完成」或 Esc 关闭并发出 closed；未结算时 Esc 关闭不会发出 answered
##  - auto = true（自动化测试）：延迟几帧自动选正确答案并结算，随后自动关闭
##  - 奖励数值由调用方按 answered 结算；面板只按题目 level 显示 ui.quiz.gain_fmt 文案
##  - 文本翻译：优先 Loc.has_key("quiz.<qid>.q/.o0-.o3/.p/.e") / "quiz.subject.<id>"，缺失时回退数据原文

signal answered(qid: String, chosen: int, correct: bool)
signal closed

const C_PANEL_POS := Vector2(120, 16)
const C_PANEL_SIZE := Vector2(1040, 688)
const C_BODY_W := 940.0
const C_MARGIN_X := 14
const C_MARGIN_Y := 10
const C_TEXT_COLOR := Color(0.96, 0.97, 1.0)
const C_OK := Color(0.62, 0.98, 0.7)
const C_BAD := Color(1.0, 0.66, 0.56)
const C_INSET_BG := Color(0.04, 0.055, 0.10, 0.72)
const C_INSET_BORDER := Color(0.30, 0.40, 0.60, 0.7)
const C_PRIMARY_BG := Color(0.16, 0.28, 0.48, 0.98)
const C_PRIMARY_BORDER := Color(0.95, 0.86, 0.55, 0.95)
const C_DISABLED_BG := Color(0.07, 0.09, 0.15, 0.92)
const C_DISABLED_BORDER := Color(0.30, 0.36, 0.50, 0.8)
const C_DISABLED_TEXT := Color(0.46, 0.51, 0.62)

## 自动化测试：true 时自动选正确答案并结算，随后自动关闭（不需要点击）
var auto := false
## 可选：调用方在 open_question 前设置当前连对次数（含本题）；答对且 >= 2 时显示 ui.quiz.streak_fmt
var streak := 0

var _root: Control = null
var _scroll: ScrollContainer = null
var _body: VBoxContainer = null
var _option_btns: Array = []
var _action_btn: Button = null
var _open := false
var _q: Dictionary = {}
var _subject_name := ""
var _teacher_name := ""
var _chosen := -1
var _submitted := false
var _answered_emitted := false
var _auto_t := 0.0
var _auto_stage := 0  # 0=等待选答 1=等待自动关闭 2=已关闭


func _ready() -> void:
	layer = 38
	visible = false
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)


func is_open() -> bool:
	return _open


## 显示一道抽问题目。q 为 data/quiz_bank.json 里的题目 dict。
func open_question(q: Dictionary, subject_name: String, teacher_name: String = "") -> void:
	_q = q.duplicate(true)
	_subject_name = subject_name
	_teacher_name = teacher_name
	_chosen = -1
	_submitted = false
	_answered_emitted = false
	_auto_t = 0.0
	_auto_stage = 0
	_open = true
	visible = true
	_rebuild()


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	_auto_stage = 0
	if _root != null:
		_root.queue_free()
		_root = null
	_scroll = null
	_body = null
	_action_btn = null
	_option_btns.clear()
	closed.emit()


func _on_locale_changed(_loc: String) -> void:
	if _open:
		_rebuild()


func _process(delta: float) -> void:
	if not _open or not auto:
		return
	if _auto_stage == 0:
		_auto_t += delta
		if _auto_t >= 0.05:
			_auto_t = 0.0
			_auto_pick_and_submit()
			_auto_stage = 1
	elif _auto_stage == 1:
		_auto_t += delta
		if _auto_t >= 0.15:
			_auto_t = 0.0
			_auto_stage = 2
			close()


func _auto_pick_and_submit() -> void:
	if not _open:
		return
	if _chosen < 0:
		var n := _option_count()
		var ans := _answer_index()
		if n > 0:
			ans = clampi(ans, 0, n - 1)
		_chosen = maxi(ans, 0)
		_refresh_options()
	if not _submitted:
		_submit()


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_sfx("ui_click.ogg", -12.0)
			close()
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			if _submitted:
				_on_action_pressed()
			elif _chosen >= 0:
				_submit()
			get_viewport().set_input_as_handled()
		elif not _submitted and event.keycode >= KEY_1 and event.keycode <= KEY_4:
			var idx := int(event.keycode - KEY_1)
			if idx < _option_count():
				_on_option_pressed(idx)
				get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- 构建界面

func _rebuild() -> void:
	if _root != null:
		_root.queue_free()
	_root = Control.new()
	_root.name = "QuizRoot"
	_root.position = Vector2.ZERO
	_root.size = Vector2(1280, 720)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.035, 0.72)
	dim.position = Vector2.ZERO
	dim.size = Vector2(1280, 720)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	var panel := UiKit.make_panel(_root, C_PANEL_POS, C_PANEL_SIZE)
	UiKit.make_label(panel, Loc.tf("ui.quiz.subject_fmt", {"subject": _display_subject()}), Vector2(32, 14), 30, Color(1, 1, 1), 640)
	if _teacher_name != "":
		var t_text := _teacher_name
		if Loc.has_key("ui.quiz.teacher_line"):
			t_text = Loc.tf("ui.quiz.teacher_fmt", {"teacher": _teacher_name, "line": Loc.t("ui.quiz.teacher_line")})
		UiKit.make_label(panel, t_text, Vector2(620, 20), 20, UiKit.C_GOLD, 388, HORIZONTAL_ALIGNMENT_RIGHT)

	var passage := _qtext("quiz.", _q, "p", str(_q.get("passage", "")))
	var body_y := 62.0
	var body_h := 548.0
	if passage != "":
		_add_passage_box(panel, passage)
		body_y = 220.0
		body_h = 390.0

	_scroll = ScrollContainer.new()
	_scroll.name = "QuizScroll"
	_scroll.position = Vector2(28, body_y)
	_scroll.size = Vector2(984, body_h)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.scroll_deadzone = 10
	_scroll.add_theme_stylebox_override("panel", UiKit.panel_style(Color(0.04, 0.055, 0.10, 0.6), Color(0.28, 0.36, 0.54, 0.7), 10, 2))
	panel.add_child(_scroll)
	_style_scrollbar(_scroll)

	var body_margin := MarginContainer.new()
	body_margin.name = "BodyMargin"
	body_margin.add_theme_constant_override("margin_left", C_MARGIN_X)
	body_margin.add_theme_constant_override("margin_right", C_MARGIN_X)
	body_margin.add_theme_constant_override("margin_top", C_MARGIN_Y)
	body_margin.add_theme_constant_override("margin_bottom", C_MARGIN_Y)
	_scroll.add_child(body_margin)
	_body = VBoxContainer.new()
	_body.name = "Body"
	_body.custom_minimum_size = Vector2(C_BODY_W, 0)
	_body.add_theme_constant_override("separation", 12)
	body_margin.add_child(_body)

	var qtext := _qtext("quiz.", _q, "q", str(_q.get("question", "")))
	_body.add_child(_make_wrap(qtext, 24, C_TEXT_COLOR, C_BODY_W))

	_option_btns.clear()
	var opts := _options()
	for i in opts.size():
		var b := _make_option_button(i)
		_body.add_child(b)
		_option_btns.append(b)
	if _submitted:
		_build_result(_body)

	_action_btn = _make_button(panel, Loc.t("ui.quiz.submit"), Vector2(812, 620), Vector2(200, 52), 24, true)
	_action_btn.pressed.connect(_on_action_pressed)
	_refresh_options()
	if _submitted:
		_scroll_to_result()


func _add_passage_box(panel: Control, text: String) -> void:
	var box := UiKit.make_panel(panel, Vector2(28, 62), Vector2(984, 150), C_INSET_BG, C_INSET_BORDER)
	var sc := ScrollContainer.new()
	sc.name = "PassageScroll"
	sc.position = Vector2(12, 10)
	sc.size = Vector2(956, 130)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sc.scroll_deadzone = 10
	sc.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	box.add_child(sc)
	_style_scrollbar(sc)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	sc.add_child(margin)
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(900, 0)
	margin.add_child(vb)
	vb.add_child(_make_wrap(text, 18, Color(0.84, 0.89, 0.97), 900))


func _make_option_button(i: int) -> Button:
	var b := Button.new()
	b.name = "Option%d" % i
	b.text = "%s. %s" % [_letter(i), _option_text(i)]
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 48)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(_on_option_pressed.bind(i))
	_style_option_button(b, i)
	return b


func _build_result(parent: VBoxContainer) -> void:
	if parent == null:
		return
	var ok := _is_correct()
	var pc := PanelContainer.new()
	pc.name = "ResultBox"
	pc.add_theme_stylebox_override("panel", UiKit.panel_style(Color(0.055, 0.08, 0.14, 0.94), Color(0.55, 0.95, 0.65, 0.9) if ok else Color(1.0, 0.6, 0.5, 0.9), 10, 2))
	var mc := MarginContainer.new()
	mc.add_theme_constant_override("margin_left", 16)
	mc.add_theme_constant_override("margin_right", 16)
	mc.add_theme_constant_override("margin_top", 12)
	mc.add_theme_constant_override("margin_bottom", 12)
	pc.add_child(mc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	mc.add_child(vb)

	var head_text := Loc.t("ui.quiz.correct") if ok else Loc.tf("ui.quiz.wrong", {"answer": _letter(_answer_index())})
	vb.add_child(_make_wrap(head_text, 26, C_OK if ok else C_BAD, 900))
	var explain := _qtext("quiz.", _q, "e", str(_q.get("explain", "")))
	if explain != "":
		vb.add_child(_make_wrap(Loc.tf("ui.quiz.explain", {"text": explain}), 20, Color(0.88, 0.92, 1.0), 900))
	if ok:
		vb.add_child(_make_wrap(Loc.tf("ui.quiz.gain_fmt", _gain_for_level(int(_q.get("level", 1)))), 21, UiKit.C_GOLD, 900))
		if streak >= 2:
			vb.add_child(_make_wrap(Loc.tf("ui.quiz.streak_fmt", {"n": streak}), 20, Color(1.0, 0.82, 0.55), 900))
	else:
		vb.add_child(_make_wrap(Loc.t("ui.quiz.gain_wrong"), 20, UiKit.C_DIM, 900))
	parent.add_child(pc)


func _refresh_options() -> void:
	for i in _option_btns.size():
		_style_option_button(_option_btns[i], i)
	if _action_btn == null or not is_instance_valid(_action_btn):
		return
	if _submitted:
		_action_btn.text = Loc.t("ui.quiz.finish")
		_style_action(_action_btn, 24, true, false)
	else:
		_action_btn.text = Loc.t("ui.quiz.submit")
		_style_action(_action_btn, 24, true, _chosen < 0)


func _style_option_button(b: Button, i: int) -> void:
	var is_correct := i == _answer_index()
	var is_chosen := i == _chosen
	if _submitted:
		if is_correct:
			_paint_btn(b, 20, Color(0.14, 0.32, 0.22, 0.97), Color(0.55, 0.95, 0.65, 0.95), Color(0.85, 1.0, 0.88), true)
		elif is_chosen:
			_paint_btn(b, 20, Color(0.36, 0.14, 0.14, 0.97), Color(1.0, 0.58, 0.48, 0.95), Color(1.0, 0.86, 0.8), true)
		else:
			_paint_btn(b, 20, Color(0.07, 0.09, 0.15, 0.92), Color(0.34, 0.40, 0.54, 0.8), Color(0.62, 0.67, 0.78), true)
	elif is_chosen:
		_paint_btn(b, 20, Color(0.22, 0.34, 0.56, 0.98), Color(0.95, 0.86, 0.55, 0.95), Color(1.0, 0.97, 0.82), false)
	else:
		_paint_btn(b, 20, UiKit.C_BTN, Color(0.60, 0.74, 0.98, 0.95), Color(1, 1, 1), false)


# ---------------------------------------------------------------- 交互

func _on_option_pressed(i: int) -> void:
	if not _open or _submitted:
		return
	if i < 0 or i >= _option_count():
		return
	_chosen = i
	_sfx("ui_click.ogg", -12.0)
	_refresh_options()


func _on_action_pressed() -> void:
	if not _open:
		return
	if _submitted:
		_sfx("ui_click.ogg", -9.0)
		close()
	else:
		_submit()


func _submit() -> void:
	if not _open or _submitted or _chosen < 0:
		return
	_submitted = true
	var ok := _is_correct()
	if not auto:
		_sfx("ui_confirm.ogg" if ok else "ui_error.ogg", -9.0)
	_refresh_options()
	_build_result(_body)
	_scroll_to_result()
	if not _answered_emitted:
		_answered_emitted = true
		answered.emit(str(_q.get("id", "")), _chosen, ok)


# ---------------------------------------------------------------- 数据 / 文本 helper

func _qtext(prefix: String, q: Dictionary, suffix: String, fallback: String) -> String:
	var qid := str(q.get("id", ""))
	if qid != "":
		var k := prefix + qid + "." + suffix
		if Loc.has_key(k):
			return Loc.t(k)
	return fallback


func _display_subject() -> String:
	var sid := str(_q.get("subject", ""))
	if sid != "" and Loc.has_key("quiz.subject." + sid):
		return Loc.t("quiz.subject." + sid)
	if _subject_name != "":
		return _subject_name
	return sid


func _options() -> Array:
	var v: Variant = _q.get("options", [])
	if v is Array:
		var arr: Array = v
		return arr
	return []


func _option_count() -> int:
	return _options().size()


func _option_text(i: int) -> String:
	var opts := _options()
	var fb := str(opts[i]) if i >= 0 and i < opts.size() else ""
	return _qtext("quiz.", _q, "o%d" % i, fb)


func _answer_index() -> int:
	return int(_q.get("answer", 0))


func _is_correct() -> bool:
	return _chosen >= 0 and _chosen == _answer_index()


func _letter(i: int) -> String:
	if i < 0 or i >= 26:
		return "?"
	return String.chr(65 + i)


## 答对奖励文案（面板只显示；数值结算由调用方按 answered 做）
func _gain_for_level(lv: int) -> Dictionary:
	match lv:
		2:
			return {"iq": 1, "skill": 3, "imp": 2}
		3:
			return {"iq": 2, "skill": 4, "imp": 2}
		_:
			return {"iq": 1, "skill": 2, "imp": 1}


# ---------------------------------------------------------------- 小工具

func _make_wrap(text: String, fsize: int, color: Color, width: float, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", Loc.font())
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("line_spacing", 6)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.custom_minimum_size = Vector2(width, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.text = text
	return l


func _make_button(parent: Control, text: String, pos: Vector2, sz: Vector2, fsize: int, primary := false, disabled := false) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = sz
	b.focus_mode = Control.FOCUS_NONE
	parent.add_child(b)
	_style_action(b, fsize, primary, disabled)
	return b


func _style_action(b: Button, fsize: int, primary: bool, disabled: bool) -> void:
	if disabled:
		_paint_btn(b, fsize, C_DISABLED_BG, C_DISABLED_BORDER, C_DISABLED_TEXT, true)
	elif primary:
		_paint_btn(b, fsize, C_PRIMARY_BG, C_PRIMARY_BORDER, Color(1, 1, 1), false)
	else:
		_paint_btn(b, fsize, Color(0.10, 0.14, 0.24, 0.96), Color(0.60, 0.74, 0.98, 0.95), Color(1, 1, 1), false)


func _paint_btn(b: Button, fsize: int, bg: Color, border: Color, font_col: Color, disabled: bool) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Loc.font())
	b.add_theme_font_size_override("font_size", fsize)
	var sb := UiKit.panel_style(bg, border, 8, 2)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	var hover_bg := Color(minf(bg.r + 0.06, 1.0), minf(bg.g + 0.08, 1.0), minf(bg.b + 0.12, 1.0), bg.a)
	var sbh := UiKit.panel_style(hover_bg, border, 8, 2)
	sbh.content_margin_left = 14
	sbh.content_margin_right = 14
	sbh.content_margin_top = 6
	sbh.content_margin_bottom = 6
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb if disabled else sbh)
	b.add_theme_stylebox_override("pressed", sb if disabled else sbh)
	b.add_theme_stylebox_override("focus", sb if disabled else sbh)
	b.add_theme_stylebox_override("disabled", sb)
	b.add_theme_color_override("font_color", font_col)
	b.add_theme_color_override("font_hover_color", font_col)
	b.add_theme_color_override("font_pressed_color", font_col)
	b.add_theme_color_override("font_focus_color", font_col)
	b.add_theme_color_override("font_disabled_color", font_col)
	b.disabled = disabled


func _style_scrollbar(scroll: ScrollContainer) -> void:
	var vs := scroll.get_v_scroll_bar()
	vs.custom_minimum_size = Vector2(12, 0)
	var sb_bg := StyleBoxFlat.new()
	sb_bg.bg_color = Color(0.1, 0.13, 0.2, 0.9)
	sb_bg.set_corner_radius_all(6)
	var sb_grab := StyleBoxFlat.new()
	sb_grab.bg_color = Color(0.55, 0.68, 0.92, 0.9)
	sb_grab.set_corner_radius_all(6)
	vs.add_theme_stylebox_override("scroll", sb_bg)
	vs.add_theme_stylebox_override("grabber", sb_grab)
	vs.add_theme_stylebox_override("grabber_highlight", sb_grab)
	vs.add_theme_stylebox_override("grabber_pressed", sb_grab)


## 结算后把结果框滚动到可见位置（内容放得下时不滚动）
func _scroll_to_result() -> void:
	if _scroll == null or _body == null:
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if _scroll == null or _body == null or not is_instance_valid(_scroll) or not is_instance_valid(_body):
		return
	var rb := _body.get_node_or_null("ResultBox") as Control
	var max_scroll := int(_scroll.get_v_scroll_bar().max_value)
	var target := max_scroll
	if rb != null:
		target = int(float(_scroll.scroll_vertical) + (rb.global_position.y - (_scroll.global_position.y + 12.0)))
	_scroll.scroll_vertical = clampi(target, 0, max_scroll)


func _sfx(file: String, vol: float = -9.0) -> void:
	if auto:
		return
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.play_sfx(file, vol)
