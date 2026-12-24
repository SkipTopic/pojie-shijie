class_name QuizPanel
extends CanvasLayer
## 非关键日 3D 课堂的口头点名问答：
##  - 沿用 DialogueUI 同款底部对话框：点名 → 老师提问（四选一，点选即交）→ 对错点评 → 逐句讲解 → 再点一次结束
##  - 点名/题目/点评/讲解每段都在 1120×120@26px 的旧对话框内分页（不改字号、不加高框），完整保留原文
##  - 保持原接口：open_question(q, subject_name, teacher_name)、is_open()、close()
##  - 信号语义：选定答案立即 emit answered(qid, chosen, correct) 一次；closed 在讲解结束/手动关闭时 emit
##  - auto = true：短延迟自动选正确答案 → 自动经过讲解 → 自动关闭
##  - 未作答时 Esc/外部 close() 只发 closed，不发 answered
##  - 奖励与 flag 由 main._on_quiz_answered 结算；面板不显示得分、奖励、试卷标题或解析框

signal answered(qid: String, chosen: int, correct: bool)
signal closed

const C_SCREEN_SIZE := Vector2(1280, 720)
## 以下对话框尺寸/位置/字号/颜色与 scripts/ui/dialogue_ui.gd 完全一致（不要改样式）。
const C_DIALOGUE_POS := Vector2(48, 498)
const C_DIALOGUE_SIZE := Vector2(1184, 198)
const C_NAME_POS := Vector2(30, 12)
const C_TEXT_POS := Vector2(30, 54)
const C_TEXT_SIZE := Vector2(1120, 120)
const C_HINT_POS := Vector2(1000, 158)
const C_HINT_SIZE := Vector2(160, 30)
const C_DIALOGUE_FS := 26
const C_DIALOGUE_LINE_SPACING := 8
const C_HINT_FS := 18
const C_DIALOGUE_BG := Color(0.035, 0.045, 0.08, 0.94)
const C_DIALOGUE_BORDER := Color(0.55, 0.68, 0.92, 0.9)
const C_DIALOGUE_TEXT := Color(0.93, 0.95, 1.0)
const C_HINT_COLOR := Color(0.7, 0.78, 0.9)
## 问答板在旧对话框上方，底部不越过对话框顶边（498）。
const C_BOARD_POS := Vector2(48, 32)
const C_BOARD_SIZE := Vector2(1184, 446)
const C_TEXT_COLOR := Color(0.95, 0.96, 1.0)
const C_TEXT_DIM := Color(0.68, 0.76, 0.9)
const C_GOLD := Color(0.98, 0.86, 0.55)
const C_BORDER := Color(0.52, 0.67, 0.93, 0.95)
const C_BG := Color(0.035, 0.048, 0.088, 0.96)
const C_BOARD_BG := Color(0.045, 0.06, 0.108, 0.95)
const C_ACCENT := Color(0.45, 0.67, 0.98, 0.95)
const C_CLOSERS := "”’」』）)]》\"'"
const C_AUTO_STEP := 0.06

## 自动化测试：true 时自动选正确答案，自动经过讲解，随后自动关闭
var auto := false
## 保留原接口（奖励由 main 结算，面板不再显示连对/奖励文字）
var streak := 0

var _root: Control = null
var _option_btns: Array = []
var _hint_label: Label = null
var _open := false
var _q: Dictionary = {}
var _subject_name := ""
var _teacher_name := ""
var _chosen := -1
var _submitted := false
var _answered_emitted := false
var _phase := "roll"              # roll / question / result / explain
var _explain_lines: Array = []
var _explain_index := 0
var _roll_pages: Array = []
var _question_pages: Array = []
var _result_pages: Array = []
var _explain_pages: Array = []
var _roll_page := 0
var _question_page := 0
var _result_page := 0
var _explain_page := 0
var _auto_t := 0.0
var _t := 0.0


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
	_phase = "roll"
	_explain_index = 0
	_explain_lines = []
	_roll_page = 0
	_question_page = 0
	_result_page = 0
	_explain_page = 0
	_auto_t = 0.0
	_t = 0.0
	_open = true
	visible = true
	_repaginate()
	_rebuild()


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	_phase = ""
	_auto_t = 0.0
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_option_btns.clear()
	_hint_label = null
	_roll_pages = []
	_question_pages = []
	_result_pages = []
	_explain_pages = []
	closed.emit()


func _on_locale_changed(_loc: String) -> void:
	if not _open:
		return
	_repaginate()
	if _phase == "roll":
		_roll_page = 0
	elif _phase == "question":
		_question_page = 0
	elif _phase == "result":
		_result_page = 0
	elif _phase == "explain":
		if _explain_lines.is_empty():
			_phase = "result"
			_result_page = 0
		else:
			_explain_index = clampi(_explain_index, 0, _explain_lines.size() - 1)
			_refresh_explain_pages()
			_explain_page = 0
	_rebuild()


func _process(delta: float) -> void:
	if not _open:
		return
	_t += delta
	if _hint_label != null and is_instance_valid(_hint_label):
		_hint_label.modulate.a = 0.55 + 0.45 * absf(sin(_t * 5.0))
	if not auto:
		return
	_auto_t += delta
	var wait := C_AUTO_STEP
	if _phase == "question" or _phase == "explain":
		wait = C_AUTO_STEP + 0.02
	if _auto_t < wait:
		return
	_auto_t = 0.0
	match _phase:
		"roll":
			_advance()
		"question":
			if _options_active():
				_auto_pick_and_submit()
			else:
				_advance()
		"result":
			_advance()
		"explain":
			_advance()


func _auto_pick_and_submit() -> void:
	if not _open or _phase != "question" or _submitted:
		return
	if _chosen < 0:
		_chosen = _answer_index()
	_select_option(_chosen)


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key := (event as InputEventKey).keycode
	if key == KEY_ESCAPE:
		_sfx("ui_click.ogg", -12.0)
		close()
		get_viewport().set_input_as_handled()
		return
	if key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		if _phase == "question":
			if not _options_active():
				_advance()
			get_viewport().set_input_as_handled()
			return
		_advance()
		get_viewport().set_input_as_handled()
		return
	if _phase == "question":
		if _options_active() and key >= KEY_1 and key <= KEY_4:
			_select_option(int(key - KEY_1))
			get_viewport().set_input_as_handled()


func _on_root_gui_input(event: InputEvent) -> void:
	if not _open:
		return
	if not (event is InputEventMouseButton) or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if _phase == "question" and _options_active():
		return
	# 先 accept_event 再 _advance：_advance 最后一页会 close() 并把 _root 置空。
	_root.accept_event()
	_advance()


func _advance() -> void:
	if not _open:
		return
	match _phase:
		"roll":
			_sfx("ui_click.ogg", -12.0)
			if _roll_page < _roll_pages.size() - 1:
				_roll_page += 1
				_rebuild()
			else:
				_phase = "question"
				_question_page = 0
				_rebuild()
		"question":
			if _options_active():
				return
			_sfx("ui_click.ogg", -12.0)
			if _question_page < _question_pages.size() - 1:
				_question_page += 1
				_rebuild()
		"result":
			_sfx("ui_click.ogg", -12.0)
			if _result_page < _result_pages.size() - 1:
				_result_page += 1
				_rebuild()
			elif _explain_lines.is_empty():
				close()
			else:
				_phase = "explain"
				_explain_index = 0
				_explain_page = 0
				_refresh_explain_pages()
				_rebuild()
		"explain":
			if _explain_page < _explain_pages.size() - 1:
				_sfx("ui_click.ogg", -12.0)
				_explain_page += 1
				_rebuild()
			elif _explain_index < _explain_lines.size() - 1:
				_sfx("ui_click.ogg", -12.0)
				_explain_index += 1
				_explain_page = 0
				_refresh_explain_pages()
				_rebuild()
			else:
				_sfx("ui_click.ogg", -12.0)
				close()


func _on_option_pressed(i: int) -> void:
	_select_option(i)


func _select_option(i: int) -> void:
	if not _open or _phase != "question" or _submitted:
		return
	if i < 0 or i >= _option_count():
		return
	_chosen = i
	_submitted = true
	var ok := _is_correct()
	if not auto:
		_sfx("ui_confirm.ogg" if ok else "ui_error.ogg", -9.0)
	_phase = "result"
	_result_pages = _paginate_text(_result_text())
	_result_page = 0
	if not _answered_emitted:
		_answered_emitted = true
		answered.emit(str(_q.get("id", "")), _chosen, ok)
	if _open and _phase == "result":
		_rebuild()


# ---------------------------------------------------------------- 构建界面

func _rebuild() -> void:
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = Control.new()
	_root.name = "QuizRoot"
	_root.position = Vector2.ZERO
	_root.size = C_SCREEN_SIZE
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(_on_root_gui_input)
	add_child(_root)
	_option_btns.clear()
	_hint_label = null

	if _phase == "question" and _options_active():
		_build_question_stage()
	else:
		_build_dialogue_stage()


func _build_dialogue_stage() -> void:
	_add_dialogue_panel(_root, _display_text())


func _build_question_stage() -> void:
	var board := Panel.new()
	board.name = "QuestionBoard"
	board.position = C_BOARD_POS
	board.size = C_BOARD_SIZE
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_theme_stylebox_override("panel", _panel_style(C_BOARD_BG, C_BORDER, 14, 2))
	_root.add_child(board)

	var accent := ColorRect.new()
	accent.name = "BoardAccent"
	accent.color = Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.85)
	accent.position = Vector2(24, 0)
	accent.size = Vector2(C_BOARD_SIZE.x - 48, 3)
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(accent)

	var subj := _display_subject().strip_edges()
	if subj != "":
		var subj_lbl := Label.new()
		subj_lbl.name = "SubjectTag"
		subj_lbl.text = subj
		subj_lbl.position = Vector2(26, 11)
		subj_lbl.size = Vector2(420, 28)
		subj_lbl.add_theme_font_override("font", Loc.font())
		subj_lbl.add_theme_font_size_override("font_size", 20)
		subj_lbl.add_theme_color_override("font_color", C_GOLD)
		subj_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		board.add_child(subj_lbl)

	var choose_lbl := Label.new()
	choose_lbl.name = "ChooseHint"
	choose_lbl.text = Loc.t("ui.quiz.oral_choose_hint")
	choose_lbl.position = Vector2(C_BOARD_SIZE.x - 566.0, 12)
	choose_lbl.size = Vector2(540, 26)
	choose_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	choose_lbl.add_theme_font_override("font", Loc.font())
	choose_lbl.add_theme_font_size_override("font_size", 18)
	choose_lbl.add_theme_color_override("font_color", Color(0.68, 0.76, 0.9))
	choose_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(choose_lbl)

	var passage := _qtext("quiz.", _q, "p", str(_q.get("passage", "")))
	var content_h := C_BOARD_SIZE.y - 60.0
	if passage.strip_edges() != "":
		_add_passage_pane(board, passage, Vector2(20, 44), Vector2(438, content_h))
		_add_option_scroll(board, Vector2(478, 44), Vector2(686, content_h), 650.0)
	else:
		_add_option_scroll(board, Vector2(28, 44), Vector2(1128, content_h), 1088.0)

	_add_dialogue_panel(_root, _display_text())


func _add_dialogue_panel(parent: Control, text: String) -> Panel:
	var panel := Panel.new()
	panel.name = "DialoguePanel"
	panel.position = C_DIALOGUE_POS
	panel.size = C_DIALOGUE_SIZE
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_DIALOGUE_BG
	sb.border_color = C_DIALOGUE_BORDER
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	parent.add_child(panel)

	var name_label := Label.new()
	name_label.name = "NameLabel"
	name_label.position = C_NAME_POS
	name_label.add_theme_font_override("font", Loc.font())
	name_label.add_theme_font_size_override("font_size", C_DIALOGUE_FS)
	name_label.add_theme_color_override("font_color", Color(1, 1, 1))
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.text = _teacher_name.strip_edges()
	name_label.visible = name_label.text != ""
	panel.add_child(name_label)

	var text_label := Label.new()
	text_label.name = "DialogueText"
	text_label.position = C_TEXT_POS
	text_label.size = C_TEXT_SIZE
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.add_theme_font_override("font", Loc.font())
	text_label.add_theme_font_size_override("font_size", C_DIALOGUE_FS)
	text_label.add_theme_color_override("font_color", C_DIALOGUE_TEXT)
	text_label.add_theme_constant_override("line_spacing", C_DIALOGUE_LINE_SPACING)
	text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_label.text = text
	text_label.visible_characters = -1
	panel.add_child(text_label)

	var hint := Label.new()
	hint.name = "HintLabel"
	hint.position = C_HINT_POS
	hint.size = C_HINT_SIZE
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.text = Loc.t("ui.dialogue.hint")
	hint.add_theme_font_override("font", Loc.font())
	hint.add_theme_font_size_override("font_size", C_HINT_FS)
	hint.add_theme_color_override("font_color", C_HINT_COLOR)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.visible = not _options_active()
	panel.add_child(hint)
	_hint_label = hint
	return panel


func _add_passage_pane(board: Control, passage: String, pos: Vector2, sz: Vector2) -> void:
	var pane := Panel.new()
	pane.name = "PassagePane"
	pane.position = pos
	pane.size = sz
	pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pane.add_theme_stylebox_override("panel", _panel_style(Color(0.07, 0.10, 0.17, 0.78), Color(0.28, 0.38, 0.58, 0.72), 9, 1))
	board.add_child(pane)

	var tag := Label.new()
	tag.name = "PassageTag"
	tag.text = Loc.t("ui.quiz.oral_passage_tag")
	tag.position = Vector2(16, 10)
	tag.size = Vector2(sz.x - 32.0, 24)
	tag.add_theme_font_override("font", Loc.font())
	tag.add_theme_font_size_override("font_size", 18)
	tag.add_theme_color_override("font_color", C_GOLD)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pane.add_child(tag)

	var sc := ScrollContainer.new()
	sc.name = "PassageScroll"
	sc.position = Vector2(16, 38)
	sc.size = Vector2(sz.x - 32.0, sz.y - 48.0)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sc.scroll_deadzone = 10
	sc.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	pane.add_child(sc)
	_style_scrollbar(sc)

	var margin := MarginContainer.new()
	margin.name = "PassageMargin"
	margin.custom_minimum_size = Vector2(sz.x - 62.0, 0)
	margin.add_theme_constant_override("margin_left", 6)
	margin.add_theme_constant_override("margin_right", 6)
	margin.add_theme_constant_override("margin_top", 2)
	margin.add_theme_constant_override("margin_bottom", 6)
	sc.add_child(margin)
	var wrap_w := sz.x - 78.0
	var lbl := _make_wrap(passage, 21 if not _is_en() else 20, Color(0.87, 0.91, 0.98), wrap_w)
	lbl.name = "PassageText"
	margin.add_child(lbl)


func _add_option_scroll(board: Control, pos: Vector2, sz: Vector2, content_w: float) -> void:
	var sc := ScrollContainer.new()
	sc.name = "OptionScroll"
	sc.position = pos
	sc.size = sz
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sc.scroll_deadzone = 10
	sc.follow_focus = false
	sc.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	board.add_child(sc)
	_style_scrollbar(sc)

	var vb := VBoxContainer.new()
	vb.name = "OptionList"
	vb.custom_minimum_size = Vector2(content_w, 0)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)

	for i in _option_count():
		var b := _make_option_button(i)
		vb.add_child(b)
		_option_btns.append(b)


func _make_option_button(i: int) -> Button:
	var b := Button.new()
	b.name = "Option%d" % i
	b.text = "%s.  %s" % [_letter(i), _option_text(i)]
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 54)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(_on_option_pressed.bind(i))
	_style_option_button(b)
	return b


func _style_option_button(b: Button) -> void:
	b.focus_mode = Control.FOCUS_NONE
	var fs := 24 if not _is_en() else 22
	b.add_theme_font_override("font", Loc.font())
	b.add_theme_font_size_override("font_size", fs)
	var base_bg := Color(0.07, 0.105, 0.19, 0.97)
	var base_border := Color(0.42, 0.56, 0.82, 0.85)
	var sb := _button_style(base_bg, base_border, 9, 2, 16, 12)
	var hover_bg := Color(0.16, 0.26, 0.46, 0.99)
	var sbh := _button_style(hover_bg, Color(0.98, 0.86, 0.55, 0.98), 9, 2, 16, 12)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sbh)
	b.add_theme_stylebox_override("pressed", sbh)
	b.add_theme_stylebox_override("focus", sbh)
	b.add_theme_stylebox_override("disabled", sb)
	b.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.75))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.95, 0.75))
	b.add_theme_color_override("font_focus_color", Color(1.0, 0.95, 0.75))


func _button_style(bg: Color, border: Color, radius: int, bw: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var sb := UiKit.panel_style(bg, border, radius, bw)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


func _panel_style(bg: Color, border: Color, radius: int, bw: int) -> StyleBoxFlat:
	var sb := UiKit.panel_style(bg, border, radius, bw)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
	sb.shadow_size = 7
	sb.shadow_offset = Vector2(0, 3)
	return sb


func _style_scrollbar(scroll: ScrollContainer) -> void:
	var vs := scroll.get_v_scroll_bar()
	vs.custom_minimum_size = Vector2(12, 0)
	var sb_bg := StyleBoxFlat.new()
	sb_bg.bg_color = Color(0.10, 0.13, 0.21, 0.9)
	sb_bg.set_corner_radius_all(6)
	var sb_grab := StyleBoxFlat.new()
	sb_grab.bg_color = Color(0.55, 0.68, 0.92, 0.9)
	sb_grab.set_corner_radius_all(6)
	vs.add_theme_stylebox_override("scroll", sb_bg)
	vs.add_theme_stylebox_override("grabber", sb_grab)
	vs.add_theme_stylebox_override("grabber_highlight", sb_grab)
	vs.add_theme_stylebox_override("grabber_pressed", sb_grab)


# ---------------------------------------------------------------- 文本 / 状态 helper

func _display_text() -> String:
	match _phase:
		"roll":
			return _page_text(_roll_pages, _roll_page)
		"question":
			return _page_text(_question_pages, _question_page)
		"result":
			return _page_text(_result_pages, _result_page)
		"explain":
			return _page_text(_explain_pages, _explain_page)
	return ""


func _page_text(pages: Array, idx: int) -> String:
	if idx >= 0 and idx < pages.size():
		return str(pages[idx])
	return ""


## 只有题目最后一页才显示问答板/选项并接受 1–4 作答。
func _options_active() -> bool:
	return _phase == "question" and not _question_pages.is_empty() and _question_page >= _question_pages.size() - 1


func _roll_text() -> String:
	return Loc.tf("ui.quiz.oral_call_fmt", {"name": _student_name()})


func _refresh_explain_pages() -> void:
	if _explain_index >= 0 and _explain_index < _explain_lines.size():
		_explain_pages = _paginate_text(str(_explain_lines[_explain_index]))
	else:
		_explain_pages = []


func _repaginate() -> void:
	_roll_pages = _paginate_text(_roll_text())
	_question_pages = _paginate_text(_question_text())
	_explain_lines = _split_explain()
	_result_pages = _paginate_text(_result_text()) if _submitted else []
	_refresh_explain_pages()


func _student_name() -> String:
	return Loc.char_name("lin_zhou")


func _question_text() -> String:
	return _qtext("quiz.", _q, "q", str(_q.get("question", "")))


func _result_text() -> String:
	var args := {"name": _student_name(), "answer": _correct_option_text()}
	if _is_correct():
		return Loc.tf("ui.quiz.oral_correct_fmt", args)
	return Loc.tf("ui.quiz.oral_wrong_fmt", args)


## 旧 DialogueUI 文本框只有 1120×120@26px / 行距 8：放不下就按句子/标点/英文单词边界对半切，
## 递归二分到每一页都能放进原框。结果页每页都保持 26px，不做缩字号或加高。
func _text_fits_one_page(text: String) -> bool:
	var t := text.strip_edges()
	if t == "":
		return true
	var f: Font = Loc.font()
	var fh := maxf(1.0, f.get_height(C_DIALOGUE_FS))
	var flags := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	var measured := f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, C_TEXT_SIZE.x, C_DIALOGUE_FS, -1, flags)
	var lines := maxi(1, int(round(measured.y / fh)))
	var need := float(lines) * fh + float(maxi(0, lines - 1)) * float(C_DIALOGUE_LINE_SPACING)
	return need <= C_TEXT_SIZE.y - 2.0


func _paginate_text(raw: String) -> Array:
	var text := raw.replace("\r\n", "\n").replace("\r", "\n").strip_edges()
	if text == "":
		return [""]
	var out: Array = []
	_paginate_into(text, out, 0)
	if out.is_empty():
		out.append(text)
	return out


func _paginate_into(text: String, out: Array, depth: int) -> void:
	var t := text.strip_edges()
	if t == "":
		return
	if depth >= 32 or t.length() <= 1 or _text_fits_one_page(t):
		out.append(t)
		return
	var halves := _split_page_halves(t)
	if halves.size() != 2:
		var mid := int(t.length() / 2)
		if mid <= 0 or mid >= t.length():
			out.append(t)
			return
		halves = [t.substr(0, mid).strip_edges(), t.substr(mid).strip_edges()]
	var a := str(halves[0]).strip_edges()
	var b := str(halves[1]).strip_edges()
	if a == "" or b == "" or a == t or b == t:
		out.append(t)
		return
	_paginate_into(a, out, depth + 1)
	_paginate_into(b, out, depth + 1)


func _split_page_halves(text: String) -> Array:
	var n := text.length()
	if n < 2:
		return []
	var mid := int(n / 2)
	var cut := _find_cut_at_break(text, mid, true)
	if cut < 0:
		cut = _find_cut_at_break(text, mid, false)
	if cut < 0 and _is_en():
		cut = _find_cut_at_space(text, mid)
	if cut <= 0 or cut >= n:
		return []
	var a := text.substr(0, cut).strip_edges()
	var b := text.substr(cut).strip_edges()
	if a == "" or b == "":
		return []
	return [a, b]


func _find_cut_at_break(text: String, mid: int, sentence_only: bool) -> int:
	var n := text.length()
	var best := -1
	var best_dist := 1 << 30
	var i := 0
	while i < n:
		var c := text[i]
		var hit := false
		if sentence_only:
			hit = _is_sentence_break(text, i) or c == "\n"
		else:
			hit = _is_sentence_break(text, i) or c in ["，", ",", "：", ":", "、", "…", "—", "\n"]
		if hit:
			var j := i + 1
			while j < n and (C_CLOSERS.find(text[j]) != -1 or text[j] in ["。", "！", "？", "!", "?"]):
				j += 1
			if j < n and text.substr(0, j).strip_edges() != "" and text.substr(j).strip_edges() != "":
				var d := absi(j - mid)
				if d < best_dist:
					best_dist = d
					best = j
			i = j
			continue
		i += 1
	return best


## 英文优先在单词间空白处切；不会把一个英文单词从中间切断（除非整段没有空白）。
func _find_cut_at_space(text: String, mid: int) -> int:
	var n := text.length()
	var best := -1
	var best_dist := 1 << 30
	var i := 0
	while i < n:
		if text[i] in [" ", "\t", "\n"]:
			var j := i + 1
			while j < n and text[j] in [" ", "\t", "\n"]:
				j += 1
			if j < n and text.substr(0, j).strip_edges() != "" and text.substr(j).strip_edges() != "":
				var d := absi(j - mid)
				if d < best_dist:
					best_dist = d
					best = j
		i += 1
	return best


func _split_explain() -> Array:
	var raw := _qtext("quiz.", _q, "e", str(_q.get("explain", "")))
	raw = raw.replace("\r\n", "\n").replace("\r", "\n").strip_edges()
	if raw == "":
		return []
	var units := _split_sentence_units(raw)
	if units.is_empty():
		units = [raw]
	# 句号/分号/换行切出来单条太长时，再按逗号/冒号（英文按空格）细分，
	# 最后合并成 2-4 条对白；只在显示端切分，不改题库原文。
	var max_pref := 220 if _is_en() else 110
	var guard := 0
	while guard < 40:
		guard += 1
		var li := -1
		var lv := 0
		for i in units.size():
			var ln := str(units[i]).length()
			if ln > lv:
				lv = ln
				li = i
		if li < 0 or lv <= max_pref:
			break
		var subs := _split_unit_further(str(units[li]))
		if subs.size() <= 1:
			break
		units.remove_at(li)
		for j in subs.size():
			units.insert(li + j, subs[j])
	# 极短且没有标点的单句也至少要有两句，保证“点名→点评→讲课”的节奏。
	if units.size() == 1:
		var only := _split_unit_further(str(units[0]))
		if only.size() > 1:
			units = only
	if units.size() > 4:
		return _group_units(units, 4)
	return units


func _split_sentence_units(text: String) -> Array:
	var out: Array = []
	var cur := ""
	var i := 0
	var n := text.length()
	while i < n:
		var c := text[i]
		if c == "\n":
			if cur.strip_edges() != "":
				out.append(cur.strip_edges())
			cur = ""
			i += 1
			continue
		cur += c
		if _is_sentence_break(text, i):
			i += 1
			while i < n:
				var cc := text[i]
				if C_CLOSERS.find(cc) != -1 or cc in ["。", "！", "？", "!", "?"]:
					cur += cc
					i += 1
				else:
					break
			if cur.strip_edges() != "":
				out.append(cur.strip_edges())
			cur = ""
			continue
		i += 1
	if cur.strip_edges() != "":
		out.append(cur.strip_edges())
	return out


func _is_sentence_break(text: String, i: int) -> bool:
	var c := text[i]
	if c in ["。", "；", ";", "！", "？", "!", "?"]:
		return true
	if c == ".":
		if i >= text.length() - 1:
			return true
		var nx := text[i + 1]
		return nx == " " or nx == "\n" or nx == "\t" or nx == "\r"
	return false


func _split_unit_further(unit: String) -> Array:
	var soft := _split_soft_units(unit)
	if soft.size() > 1:
		return soft
	var n := unit.length()
	if n < 2:
		return [unit]
	var mid := int(n / 2)
	var cut := mid
	if _is_en():
		var li := unit.rfind(" ", mid)
		var ri := unit.find(" ", mid)
		if li > 0 and ri > 0:
			cut = li if mid - li <= ri - mid else ri
		elif li > 0:
			cut = li
		elif ri > 0:
			cut = ri
	if cut <= 0 or cut >= n:
		cut = mid
	var a := unit.substr(0, cut).strip_edges()
	var b := unit.substr(cut + (1 if _is_en() and unit[cut] == " " else 0)).strip_edges()
	var out: Array = []
	if a != "":
		out.append(a)
	if b != "":
		out.append(b)
	if out.is_empty():
		out.append(unit)
	return out


func _split_soft_units(text: String) -> Array:
	var out: Array = []
	var cur := ""
	var i := 0
	var n := text.length()
	while i < n:
		var c := text[i]
		cur += c
		i += 1
		if c in ["，", ",", "：", ":"]:
			while i < n and C_CLOSERS.find(text[i]) != -1:
				cur += text[i]
				i += 1
			if cur.strip_edges() != "":
				out.append(cur.strip_edges())
			cur = ""
	if cur.strip_edges() != "":
		out.append(cur.strip_edges())
	return out


func _group_units(units: Array, k: int) -> Array:
	var n := units.size()
	k = clampi(k, 1, n)
	if k <= 1:
		return [_join_units(units, 0, n)]
	var lens: Array = []
	var rem_total := 0
	for u in units:
		var ln := str(u).length()
		lens.append(ln)
		rem_total += ln
	var sep_len := 1 if _is_en() else 0
	var out: Array = []
	var idx := 0
	for g in range(k):
		var left := k - g
		var target := float(rem_total) / float(left)
		var cur_len := 0
		var start := idx
		while idx < n - (left - 1):
			var take: int = int(lens[idx]) + (sep_len if idx > start else 0)
			if left > 1 and idx > start and float(cur_len + take) > target and float(cur_len) >= target * 0.5:
				break
			cur_len += take
			rem_total -= int(lens[idx])
			idx += 1
			if left > 1 and float(cur_len) >= target:
				break
		out.append(_join_units(units, start, idx))
	return out


func _join_units(units: Array, start_i: int, end_i: int) -> String:
	var sep := " " if _is_en() else ""
	var out := ""
	for i in range(start_i, end_i):
		var p := str(units[i]).strip_edges()
		if p == "":
			continue
		if out != "" and sep != "":
			out += sep
		out += p
	return out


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
	return clampi(int(_q.get("answer", 0)), 0, maxi(0, _option_count() - 1))


func _is_correct() -> bool:
	return _chosen >= 0 and _chosen == _answer_index()


func _correct_option_text() -> String:
	if _option_count() == 0:
		return ""
	return _option_text(_answer_index())


func _letter(i: int) -> String:
	if i < 0 or i >= 26:
		return "?"
	return String.chr(65 + i)


func _is_en() -> bool:
	return str(Loc.locale).begins_with("en")


func _make_wrap(text: String, fsize: int, color: Color, width: float) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", Loc.font())
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("line_spacing", 5)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.custom_minimum_size = Vector2(width, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.text = text
	return l


func _sfx(file: String, vol: float = -9.0) -> void:
	if auto:
		return
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.play_sfx(file, vol)
