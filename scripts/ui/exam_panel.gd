class_name ExamPanel
extends CanvasLayer
## 期中考试面板（data/exam_midterm.json：5 科 × 8 题 = 40 题）：
##  - open_paper(paper) → 开场介绍页 → 逐科逐题四选一 → 科目完成过渡 → 成绩报告页
##  - 考试中不显示对错 / 解析；每题选择后才能下一题；可返回上一题检查（本科目内）
##  - 报告页点「继续」发出 finished(result) 后关闭（并发出 closed）
##  - auto = true（自动化测试）：自动开始、自动选对、每 0.05s 推进一题，最后自动 finished + closed
##  - auto_wrong_ratio（可选）：auto 模式下按确定性序列让约该比例的题选错（0=全对，1=全错）
##  - 文本翻译：优先 Loc.has_key("mid.<qid>.q/.o0-.o3/.p/.e") / "quiz.subject.<id>"，缺失时回退数据原文

signal finished(result: Dictionary)
signal closed

const C_AUTO_STEP := 0.05
const C_PANEL_POS := Vector2(120, 16)
const C_PANEL_SIZE := Vector2(1040, 688)
const C_BODY_W := 940.0
const C_MARGIN_X := 14
const C_MARGIN_Y := 10
const C_TEXT_COLOR := Color(0.96, 0.97, 1.0)
const C_INSET_BG := Color(0.04, 0.055, 0.10, 0.72)
const C_INSET_BORDER := Color(0.30, 0.40, 0.60, 0.7)
const C_PRIMARY_BG := Color(0.16, 0.28, 0.48, 0.98)
const C_PRIMARY_BORDER := Color(0.95, 0.86, 0.55, 0.95)
const C_DISABLED_BG := Color(0.07, 0.09, 0.15, 0.92)
const C_DISABLED_BORDER := Color(0.30, 0.36, 0.50, 0.8)
const C_DISABLED_TEXT := Color(0.46, 0.51, 0.62)

## 自动化测试：true 时自动开始、自动选对、每 0.05s 推进一题，最后自动 finished + 关闭
var auto := false
## 可选（配合 auto）：按黄金比例序列决定约该比例的题选错（0.0 全对 / 1.0 全错），便于测试各评级
var auto_wrong_ratio := 0.0

var _root: Control = null
var _scroll: ScrollContainer = null
var _option_btns: Array = []
var _next_btn: Button = null
var _progress_lbl: Label = null
var _open := false
var _paper: Dictionary = {}
var _subjects: Array = []
var _phase := "intro"  # intro / question / subject_done / report
var _si := 0
var _qi := 0
var _answers: Dictionary = {}  # "si:qi" -> chosen index
var _result: Dictionary = {}
var _finished_emitted := false
var _auto_t := 0.0
var _auto_roll := 0


func _ready() -> void:
	layer = 38
	visible = false
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)


func is_open() -> bool:
	return _open


## 开始整场考试。paper 为 data/exam_midterm.json 的内容（含 subjects[].questions[]）。
func open_paper(paper: Dictionary) -> void:
	_paper = paper.duplicate(true)
	_subjects = []
	var subs: Variant = _paper.get("subjects", [])
	if subs is Array:
		_subjects = (subs as Array).duplicate(true)
	_phase = "intro"
	_si = 0
	_qi = 0
	_answers.clear()
	_result = {}
	_finished_emitted = false
	_auto_t = 0.0
	_auto_roll = 0
	_open = true
	visible = true
	_rebuild()


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	_auto_t = 0.0
	if _root != null:
		_root.queue_free()
		_root = null
	_scroll = null
	_option_btns.clear()
	_next_btn = null
	_progress_lbl = null
	closed.emit()


func _on_locale_changed(_loc: String) -> void:
	if _open:
		_rebuild()


func _process(delta: float) -> void:
	if not _open or not auto:
		return
	_auto_t += delta
	if _auto_t < C_AUTO_STEP:
		return
	_auto_t -= C_AUTO_STEP
	if _auto_t > C_AUTO_STEP:
		_auto_t = 0.0
	_auto_step()


func _auto_step() -> void:
	match _phase:
		"intro":
			_start_exam()
		"question":
			var q := _current_question()
			var opts := _options_of(q)
			var ans := int(q.get("answer", 0))
			var pick := ans
			if auto_wrong_ratio > 0.0 and opts.size() > 1 and _auto_should_wrong():
				pick = (ans + 1) % opts.size()
			if opts.size() > 0:
				pick = clampi(pick, 0, opts.size() - 1)
			_answers[_ans_key(_si, _qi)] = pick
			_next_question()
		"subject_done":
			_continue_subject()
		"report":
			_finish_exam()


func _auto_should_wrong() -> bool:
	_auto_roll += 1
	var r := fposmod(float(_auto_roll) * 0.6180339887498949, 1.0)
	return r < clampf(auto_wrong_ratio, 0.0, 1.0)


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		if _phase == "intro":
			_sfx("ui_click.ogg", -12.0)
			close()
			get_viewport().set_input_as_handled()
		elif _phase == "report":
			_sfx("ui_confirm.ogg", -9.0)
			_finish_exam()
			get_viewport().set_input_as_handled()
		# 考试进行中忽略 Esc，避免误触丢失进度（程序可调用 close()）
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		match _phase:
			"intro":
				_sfx("ui_confirm.ogg", -8.0)
				_start_exam()
				get_viewport().set_input_as_handled()
			"question":
				if _next_btn != null and is_instance_valid(_next_btn) and not _next_btn.disabled:
					_sfx("ui_click.ogg", -12.0)
					_next_question()
					get_viewport().set_input_as_handled()
			"subject_done":
				_sfx("ui_confirm.ogg", -9.0)
				_continue_subject()
				get_viewport().set_input_as_handled()
			"report":
				_sfx("ui_confirm.ogg", -9.0)
				_finish_exam()
				get_viewport().set_input_as_handled()
	elif _phase == "question" and event.keycode >= KEY_1 and event.keycode <= KEY_4:
		var idx := int(event.keycode - KEY_1)
		if idx < _option_btns.size():
			_on_option_pressed(idx)
			get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- 页面构建

func _rebuild() -> void:
	if _root != null:
		_root.queue_free()
	_root = Control.new()
	_root.name = "ExamRoot"
	_root.position = Vector2.ZERO
	_root.size = Vector2(1280, 720)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.035, 0.76)
	dim.position = Vector2.ZERO
	dim.size = Vector2(1280, 720)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	match _phase:
		"question":
			_build_question()
		"subject_done":
			_build_subject_done()
		"report":
			_build_report()
		_:
			_build_intro()


func _build_intro() -> void:
	var panel := UiKit.make_panel(_root, Vector2(320, 170), Vector2(640, 380))
	UiKit.make_label(panel, Loc.t("ui.exam.title"), Vector2(30, 42), 40, Color(1, 1, 1), 580, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.make_wrap_label(panel, Loc.t("ui.exam.intro"), Vector2(50, 132), 24, UiKit.C_TEXT, 540, 120, HORIZONTAL_ALIGNMENT_CENTER)
	var start_btn := _make_button(panel, Loc.t("ui.exam.start"), Vector2(210, 282), Vector2(220, 64), 28, true)
	start_btn.pressed.connect(func() -> void:
		_sfx("ui_confirm.ogg", -8.0)
		_start_exam())


func _build_question() -> void:
	_option_btns.clear()
	_next_btn = null
	_progress_lbl = null
	var subj := _current_subject()
	var qs := _current_questions()
	var q := _current_question()
	var total_q := qs.size()
	var idx := clampi(_qi, 0, maxi(total_q - 1, 0))
	var panel := UiKit.make_panel(_root, C_PANEL_POS, C_PANEL_SIZE)
	var head_text := Loc.tf("ui.exam.subject_fmt", {"subject": _subject_name(subj), "n": idx + 1, "total": total_q})
	UiKit.make_label(panel, head_text, Vector2(32, 14), 30, Color(1, 1, 1), 680)

	var passage := _qtext("mid.", q, "p", str(q.get("passage", "")))
	var body_y := 62.0
	var body_h := 548.0
	if passage != "":
		_add_passage_box(panel, passage)
		body_y = 220.0
		body_h = 390.0

	var scroll := ScrollContainer.new()
	scroll.name = "ExamScroll"
	scroll.position = Vector2(28, body_y)
	scroll.size = Vector2(984, body_h)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.scroll_deadzone = 10
	scroll.add_theme_stylebox_override("panel", UiKit.panel_style(Color(0.04, 0.055, 0.10, 0.6), Color(0.28, 0.36, 0.54, 0.7), 10, 2))
	panel.add_child(scroll)
	_scroll = scroll
	_style_scrollbar(scroll)

	var body_margin := MarginContainer.new()
	body_margin.name = "BodyMargin"
	body_margin.add_theme_constant_override("margin_left", C_MARGIN_X)
	body_margin.add_theme_constant_override("margin_right", C_MARGIN_X)
	body_margin.add_theme_constant_override("margin_top", C_MARGIN_Y)
	body_margin.add_theme_constant_override("margin_bottom", C_MARGIN_Y)
	scroll.add_child(body_margin)
	var body := VBoxContainer.new()
	body.name = "Body"
	body.custom_minimum_size = Vector2(C_BODY_W, 0)
	body.add_theme_constant_override("separation", 12)
	body_margin.add_child(body)

	var qtext := _qtext("mid.", q, "q", str(q.get("question", "")))
	body.add_child(_make_wrap(qtext, 24, C_TEXT_COLOR, C_BODY_W))

	var opts := _options_of(q)
	for i in opts.size():
		var b := _make_option_button(i, q)
		body.add_child(b)
		_option_btns.append(b)

	var prev_btn := _make_button(panel, Loc.t("ui.common.back"), Vector2(28, 620), Vector2(170, 52), 24, false, idx <= 0)
	prev_btn.pressed.connect(func() -> void:
		_sfx("ui_click.ogg", -12.0)
		_prev_question())
	_next_btn = _make_button(panel, Loc.t("ui.quiz.next"), Vector2(812, 620), Vector2(200, 52), 24, true)
	_next_btn.pressed.connect(func() -> void:
		_sfx("ui_click.ogg", -12.0)
		_next_question())
	_progress_lbl = UiKit.make_label(panel, "", Vector2(420, 632), 20, UiKit.C_DIM, 200, HORIZONTAL_ALIGNMENT_CENTER)
	_refresh_question()


func _build_subject_done() -> void:
	var panel := UiKit.make_panel(_root, Vector2(330, 210), Vector2(620, 300))
	var text := Loc.tf("ui.exam.subject_done", {"subject": _subject_name(_current_subject())})
	UiKit.make_wrap_label(panel, text, Vector2(30, 62), 34, Color(1, 1, 1), 560, 100, HORIZONTAL_ALIGNMENT_CENTER)
	var back := _make_button(panel, Loc.t("ui.common.back"), Vector2(46, 206), Vector2(220, 58), 26)
	back.pressed.connect(func() -> void:
		_sfx("ui_click.ogg", -12.0)
		_prev_question())
	var cont := _make_button(panel, Loc.t("ui.exam.continue"), Vector2(354, 206), Vector2(220, 58), 26, true)
	cont.pressed.connect(func() -> void:
		_sfx("ui_confirm.ogg", -9.0)
		_continue_subject())


func _build_report() -> void:
	var panel := UiKit.make_panel(_root, Vector2(310, 70), Vector2(660, 580))
	UiKit.make_label(panel, Loc.t("ui.exam.report_title"), Vector2(30, 24), 38, Color(1, 1, 1), 600, HORIZONTAL_ALIGNMENT_CENTER)
	var scores: Dictionary = _result.get("scores", {})
	var y := 106.0
	for si in _subjects.size():
		var subj := _subject_at(si)
		var sid := str(subj.get("id", "subject_%d" % si))
		var sc := int(scores.get(sid, 0))
		var line := Loc.tf("ui.exam.score_fmt", {"subject": _subject_name(subj), "score": sc})
		UiKit.make_label(panel, line, Vector2(30, y), 27, UiKit.C_TEXT, 600, HORIZONTAL_ALIGNMENT_CENTER)
		y += 50.0
	var avg_text := _fmt_avg(float(_result.get("avg", 0.0)))
	var rank_key := "ui.exam.rank_" + str(_result.get("rank", "low"))
	var avg_line := Loc.tf("ui.exam.total_fmt", {"avg": avg_text, "rank": Loc.t(rank_key)})
	UiKit.make_label(panel, avg_line, Vector2(30, y + 14.0), 30, UiKit.C_GOLD, 600, HORIZONTAL_ALIGNMENT_CENTER)
	var cont := _make_button(panel, Loc.t("ui.exam.continue"), Vector2(230, 494), Vector2(200, 58), 26, true)
	cont.pressed.connect(func() -> void:
		_sfx("ui_confirm.ogg", -9.0)
		_finish_exam())


func _make_option_button(i: int, q: Dictionary) -> Button:
	var opts := _options_of(q)
	var fb := str(opts[i]) if i >= 0 and i < opts.size() else ""
	var text := _qtext("mid.", q, "o%d" % i, fb)
	var b := Button.new()
	b.name = "Option%d" % i
	b.text = "%s. %s" % [_letter(i), text]
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 48)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(_on_option_pressed.bind(i))
	_paint_btn(b, 20, UiKit.C_BTN, Color(0.60, 0.74, 0.98, 0.95), Color(1, 1, 1), false)
	return b


func _refresh_question() -> void:
	var chosen := int(_answers.get(_ans_key(_si, _qi), -1))
	for i in _option_btns.size():
		var b: Button = _option_btns[i]
		if i == chosen:
			_paint_btn(b, 20, Color(0.22, 0.34, 0.56, 0.98), Color(0.95, 0.86, 0.55, 0.95), Color(1.0, 0.97, 0.82), false)
		else:
			_paint_btn(b, 20, UiKit.C_BTN, Color(0.60, 0.74, 0.98, 0.95), Color(1, 1, 1), false)
	if _next_btn != null and is_instance_valid(_next_btn):
		var ready := chosen >= 0
		_style_action(_next_btn, 24, true, not ready)
	if _progress_lbl != null and is_instance_valid(_progress_lbl):
		_progress_lbl.text = "%d / %d" % [_answered_total(), _total_questions()]


# ---------------------------------------------------------------- 交互 / 流程

func _on_option_pressed(i: int) -> void:
	if not _open or _phase != "question":
		return
	var q := _current_question()
	var opts := _options_of(q)
	if i < 0 or i >= opts.size():
		return
	_answers[_ans_key(_si, _qi)] = i
	_sfx("ui_click.ogg", -12.0)
	_refresh_question()


func _start_exam() -> void:
	if not _open or _phase != "intro":
		return
	var start_si := 0
	while start_si < _subjects.size() and _questions_of(_subject_at(start_si)).is_empty():
		start_si += 1
	if start_si >= _subjects.size():
		_make_report()
		_phase = "report"
		_rebuild()
		return
	_si = start_si
	_qi = 0
	_phase = "question"
	_rebuild()


func _prev_question() -> void:
	if not _open:
		return
	if _phase == "subject_done":
		_phase = "question"
		_qi = maxi(_current_questions().size() - 1, 0)
		_rebuild()
	elif _phase == "question" and _qi > 0:
		_qi -= 1
		_rebuild()


func _next_question() -> void:
	if not _open or _phase != "question":
		return
	var key := _ans_key(_si, _qi)
	if not _answers.has(key) or int(_answers[key]) < 0:
		return
	var n := _current_questions().size()
	if _qi + 1 < n:
		_qi += 1
		_rebuild()
	else:
		_phase = "subject_done"
		_rebuild()


func _continue_subject() -> void:
	if not _open or _phase != "subject_done":
		return
	var next_si := _si + 1
	while next_si < _subjects.size() and _questions_of(_subject_at(next_si)).is_empty():
		next_si += 1
	if next_si < _subjects.size():
		_si = next_si
		_qi = 0
		_phase = "question"
		_rebuild()
	else:
		_make_report()
		_phase = "report"
		_rebuild()


func _make_report() -> void:
	var scores := {}
	var total := 0
	for si in _subjects.size():
		var subj := _subject_at(si)
		var sid := str(subj.get("id", "subject_%d" % si))
		var qs := _questions_of(subj)
		var sc := 0
		for qi in qs.size():
			var qv: Variant = qs[qi]
			if not (qv is Dictionary):
				continue
			var q: Dictionary = qv
			var chosen := int(_answers.get(_ans_key(si, qi), -1))
			if chosen >= 0 and chosen == int(q.get("answer", -1)):
				sc += int(q.get("score", 10))
		scores[sid] = sc
		total += sc
	var n := _subjects.size()
	var avg := 0.0
	if n > 0:
		avg = roundf(float(total) / float(n) * 100.0) / 100.0
	_result = {
		"scores": scores,
		"total": total,
		"avg": avg,
		"rank": _rank_for(avg),
	}


func _finish_exam() -> void:
	if not _open or _finished_emitted or _phase != "report":
		return
	_finished_emitted = true
	var res: Dictionary = _result.duplicate(true)
	finished.emit(res)
	close()


# ---------------------------------------------------------------- 数据 / 文本 helper

func _qtext(prefix: String, q: Dictionary, suffix: String, fallback: String) -> String:
	var qid := str(q.get("id", ""))
	if qid != "":
		var k := prefix + qid + "." + suffix
		if Loc.has_key(k):
			return Loc.t(k)
	return fallback


func _subject_at(i: int) -> Dictionary:
	if i < 0 or i >= _subjects.size():
		return {}
	var v: Variant = _subjects[i]
	if v is Dictionary:
		var d: Dictionary = v
		return d
	return {}


func _current_subject() -> Dictionary:
	return _subject_at(_si)


func _questions_of(subj: Dictionary) -> Array:
	var v: Variant = subj.get("questions", [])
	if v is Array:
		var arr: Array = v
		return arr
	return []


func _current_questions() -> Array:
	return _questions_of(_current_subject())


func _current_question() -> Dictionary:
	var qs := _current_questions()
	if _qi < 0 or _qi >= qs.size():
		return {}
	var v: Variant = qs[_qi]
	if v is Dictionary:
		var d: Dictionary = v
		return d
	return {}


func _options_of(q: Dictionary) -> Array:
	var v: Variant = q.get("options", [])
	if v is Array:
		var arr: Array = v
		return arr
	return []


func _ans_key(si: int, qi: int) -> String:
	return "%d:%d" % [si, qi]


func _subject_name(subj: Dictionary) -> String:
	var sid := str(subj.get("id", ""))
	if sid != "" and Loc.has_key("quiz.subject." + sid):
		return Loc.t("quiz.subject." + sid)
	var nm := str(subj.get("name", ""))
	return nm if nm != "" else sid


func _total_questions() -> int:
	var n := 0
	for si in _subjects.size():
		n += _questions_of(_subject_at(si)).size()
	return n


func _answered_total() -> int:
	var n := 0
	for k in _answers.keys():
		if int(_answers[k]) >= 0:
			n += 1
	return n


func _letter(i: int) -> String:
	if i < 0 or i >= 26:
		return "?"
	return String.chr(65 + i)


func _rank_for(avg: float) -> String:
	if avg >= 90.0:
		return "high"
	if avg >= 80.0:
		return "excellent"
	if avg >= 70.0:
		return "good"
	if avg >= 60.0:
		return "pass"
	return "low"


func _fmt_avg(v: float) -> String:
	var r := roundf(v * 10.0) / 10.0
	if absf(r - roundf(r)) < 0.0001:
		return str(int(roundf(r)))
	return "%.1f" % r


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


func _sfx(file: String, vol: float = -9.0) -> void:
	if auto:
		return
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.play_sfx(file, vol)
