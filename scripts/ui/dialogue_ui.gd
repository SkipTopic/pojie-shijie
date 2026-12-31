class_name DialogueUI
extends CanvasLayer
## 对话界面：底部面板 + 打字机 + 点击/按键继续 + 选项分支

signal finished(scene_id: String)
signal line_started(speaker: String)

const FONT_PATH := "res://assets/fonts/fusion-pixel-12px-zh_hans.woff2"
const CPS := 42.0  # 每秒显示字数

var _font: Font
var active := false
var auto_play := false
var speaker_alias: Dictionary = {}   # speaker id -> 显示用替代名（第一天还没对话的同学显示「同班同学」）
var _auto_cd := 0
var _scene_id := ""
var _lines: Array = []
var _index := -1
var _typing := false
var _shown := 0.0
var _text_len := 0
var _choices_visible := false
var _t := 0.0

var _root: Control
var _panel: Panel
var _name_label: Label
var _text_label: Label
var _hint_label: Label
var _choices_box: VBoxContainer
var _cur_line: Dictionary = {}
var _cur_choices: Array = []
var _cur_choice_line_index := 0   # 当前选项行在加载时的原始下标（回复行插入后仍用它拼选项/回复 key）
var _shown_choice_idx: Array = []   # 当前显示的选项在 _cur_choices 中的原始下标（用于 i18n key / reply key）
var _line_effects_done: Dictionary = {}  # 已应用 effect 的行下标（防语言切换时重复结算）


func _ready() -> void:
	layer = 30
	_font = Loc.font()
	visible = false
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)

	_root = Control.new()
	_root.name = "DialogueRoot"
	_root.position = Vector2.ZERO
	_root.size = Vector2(1280, 720)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(_on_root_gui_input)
	add_child(_root)

	# 底部面板
	_panel = Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.045, 0.08, 0.94)
	sb.border_color = Color(0.55, 0.68, 0.92, 0.9)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.position = Vector2(48, 498)
	_panel.size = Vector2(1184, 198)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_panel)

	_name_label = Label.new()
	_name_label.position = Vector2(30, 12)
	_name_label.add_theme_font_override("font", _font)
	_name_label.add_theme_font_size_override("font_size", 26)
	_name_label.add_theme_color_override("font_color", Color(1, 1, 1))
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_name_label)

	_text_label = Label.new()
	_text_label.position = Vector2(30, 54)
	_text_label.size = Vector2(1120, 120)
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.add_theme_font_override("font", _font)
	_text_label.add_theme_font_size_override("font_size", 26)
	_text_label.add_theme_color_override("font_color", Color(0.93, 0.95, 1.0))
	_text_label.add_theme_constant_override("line_spacing", 8)
	_text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_text_label)

	_hint_label = Label.new()
	_hint_label.position = Vector2(1000, 158)
	_hint_label.size = Vector2(160, 30)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_label.text = Loc.t("ui.dialogue.hint")
	_hint_label.add_theme_font_override("font", _font)
	_hint_label.add_theme_font_size_override("font_size", 18)
	_hint_label.add_theme_color_override("font_color", Color(0.7, 0.78, 0.9))
	_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_hint_label)

	_choices_box = VBoxContainer.new()
	_choices_box.position = Vector2(340, 250)
	_choices_box.size = Vector2(600, 200)
	_choices_box.add_theme_constant_override("separation", 14)
	_choices_box.visible = false
	_root.add_child(_choices_box)


func _make_choice_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(600, 58)
	b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", 26)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.14, 0.24, 0.96)
	sb.border_color = Color(0.60, 0.74, 0.98, 0.95)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	b.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate()
	sbh.bg_color = Color(0.20, 0.30, 0.50, 0.98)
	b.add_theme_stylebox_override("hover", sbh)
	b.add_theme_stylebox_override("pressed", sbh)
	b.add_theme_stylebox_override("focus", sbh)
	b.add_theme_color_override("font_color", Color(1, 1, 1))
	b.add_theme_color_override("font_hover_color", Color(1, 0.95, 0.7))
	return b


func play_scene(scene_id: String) -> void:
	var sc := DialogueDB.scene(scene_id)
	if sc.is_empty():
		push_warning("DialogueUI: scene not found: " + scene_id)
		finished.emit(scene_id)
		return
	play_lines(sc.get("lines", []), scene_id)


## 预标记原始下标 key：避免选项回复插入行后数组下标偏移导致英文取错行（dlg.<scene>.<index>）
## 返回深拷贝，不修改 DialogueDB 缓存/调用方传入的行字典；每一行都记 __line_index（原下标），
## 缺 key 且不是 choice 的普通行在 scene_id 非空时写入显式 key；已有显式 key 保持不变。
static func prepare_lines(lines: Array, scene_id: String) -> Array:
	var out: Array = lines.duplicate(true)
	for i in out.size():
		if not (out[i] is Dictionary):
			continue
		var ln: Dictionary = out[i]
		ln["__line_index"] = i
		if scene_id == "" or ln.has("choice"):
			continue
		if str(ln.get("key", "")) != "":
			continue
		ln["key"] = "dlg.%s.%03d" % [scene_id, i]
	return out


func play_lines(lines: Array, scene_id: String = "") -> void:
	_scene_id = scene_id
	_lines = prepare_lines(lines, scene_id)
	_index = -1
	_cur_choice_line_index = 0
	active = true
	visible = true
	_choices_visible = false
	_choices_box.visible = false
	_line_effects_done.clear()
	_clear_choices()
	_next_line()


func _clear_choices() -> void:
	for c in _choices_box.get_children():
		c.queue_free()


func _next_line() -> void:
	while true:
		_index += 1
		if _index >= _lines.size():
			_end()
			return
		var ln: Dictionary = _lines[_index]
		if ln.has("if") and not StoryCond.check(ln.get("if")):
			continue
		if ln.has("choice"):
			if _show_choices(ln.get("choice", []), int(ln.get("__line_index", _index))):
				return
			continue
		_show_line(ln)
		return


func _show_line(ln: Dictionary) -> void:
	_cur_line = ln
	_cur_choices = []
	# 台词行自带 effect（道具/武器/flag 等）：每行只结算一次
	if ln.has("effect") and not _line_effects_done.has(_index):
		_line_effects_done[_index] = true
		var leff: Variant = ln.get("effect")
		if leff is Dictionary:
			GameState.apply_effect(leff)
	var speaker := str(ln.get("speaker", "narration"))
	var text := DialogueDB.text_for(_scene_id, _index, ln)
	var is_think := bool(ln.get("think", false))
	var is_narration := speaker == "narration" or speaker == ""
	if is_narration:
		_name_label.text = ""
		_name_label.visible = false
		_text_label.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
	else:
		_name_label.visible = true
		var shown_name := str(speaker_alias.get(speaker, ""))
		if shown_name == "":
			shown_name = DialogueDB.char_name(speaker)
		_name_label.text = shown_name + (Loc.t("ui.dialogue.think") if is_think else "")
		_name_label.add_theme_color_override("font_color", DialogueDB.char_color(speaker))
		if is_think:
			_text_label.add_theme_color_override("font_color", Color(0.72, 0.84, 1.0))
		else:
			_text_label.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0))
	_text_label.text = text
	_text_len = text.length()
	_shown = 0.0
	_typing = true
	_text_label.visible_characters = 0
	_hint_label.visible = false
	line_started.emit(speaker)


func _show_choices(choices: Array, line_index: int = -1) -> bool:
	_cur_line = {}
	_cur_choices = choices
	if line_index >= 0:
		_cur_choice_line_index = line_index
	_choices_visible = true
	_clear_choices()
	_shown_choice_idx.clear()
	for j in choices.size():
		var ch: Variant = choices[j]
		if not (ch is Dictionary):
			continue
		if (ch as Dictionary).has("if") and not StoryCond.check((ch as Dictionary).get("if")):
			continue
		_shown_choice_idx.append(j)
		var b := _make_choice_button(DialogueDB.choice_text(_scene_id, _cur_choice_line_index, j, ch))
		b.pressed.connect(_on_choice_pressed.bind(ch, j))
		_choices_box.add_child(b)
	if _choices_box.get_child_count() == 0:
		_choices_visible = false
		_choices_box.visible = false
		return false
	line_started.emit("__choice__")
	_choices_box.visible = true
	_hint_label.visible = false
	# 面板上显示提示语
	_name_label.visible = false
	_text_label.text = Loc.t("ui.dialogue.ellipsis")
	_text_label.visible_characters = -1
	_text_label.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
	return true


func _on_choice_pressed(ch: Dictionary, j: int = 0) -> void:
	if not _choices_visible:
		return
	AudioManager.play_sfx("ui_select.ogg", -8.0)
	_choices_visible = false
	_choices_box.visible = false
	_clear_choices()
	var eff: Variant = ch.get("effect", {})
	if eff is Dictionary:
		GameState.apply_effect(eff)
	var reply := str(ch.get("reply", ""))
	if reply != "":
		var rkey := str(ch.get("reply_key", ""))
		if rkey == "":
			rkey = DialogueDB.reply_key(_scene_id, _cur_choice_line_index, j)
		_lines.insert(_index + 1, {"speaker": "narration", "text": reply, "key": rkey})
	_next_line()


func advance() -> void:
	if not active or _choices_visible:
		return
	if _typing:
		_typing = false
		_text_label.visible_characters = -1
		_hint_label.visible = true
		return
	_next_line()


## 强制结束当前对话（调试传送/异常清理用）：结束界面并唤醒所有 await finished 的协程
func cancel(emit_finished := true) -> void:
	if not active and not visible:
		return
	active = false
	visible = false
	_choices_visible = false
	_typing = false
	_choices_box.visible = false
	_clear_choices()
	_lines = []
	_index = -1
	_cur_choice_line_index = 0
	_cur_choices = []
	_shown_choice_idx = []
	_cur_line = {}
	if emit_finished:
		finished.emit(_scene_id)


func _end() -> void:
	active = false
	visible = false
	_choices_visible = false
	_choices_box.visible = false
	_clear_choices()
	finished.emit(_scene_id)


func _on_root_gui_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()
		_root.accept_event()


func _input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E]:
			advance()
			get_viewport().set_input_as_handled()


func is_choices_visible() -> bool:
	return _choices_visible


## 语言切换：更新字体与当前显示内容（对白/选项即时切换）
func _on_locale_changed(_loc: String) -> void:
	_font = Loc.font()
	for n in [_name_label, _text_label, _hint_label]:
		if n != null:
			n.add_theme_font_override("font", _font)
	_hint_label.text = Loc.t("ui.dialogue.hint")
	if not active:
		return
	if _choices_visible:
		_show_choices(_cur_choices)
	elif not _cur_line.is_empty():
		var keep_t := _shown
		var was_typing := _typing
		_show_line(_cur_line)
		if not was_typing:
			_typing = false
			_text_label.visible_characters = -1
			_hint_label.visible = true
		else:
			_shown = keep_t
			_text_label.visible_characters = int(_shown)


func choose_first() -> void:
	if _choices_visible and _choices_box.get_child_count() > 0:
		var pick := 0
		# 调试/自动回归钩子：GameState.flags["debug_auto_choice"] 指定要选的选项 id（如 --story-test=e2 选 persuade_fail）
		var dbg_id := str(GameState.get_flag("debug_auto_choice", ""))
		var matched := false
		if dbg_id != "":
			for idx in _shown_choice_idx.size():
				var j := int(_shown_choice_idx[idx])
				if j >= 0 and j < _cur_choices.size() and _cur_choices[j] is Dictionary:
					if str((_cur_choices[j] as Dictionary).get("id", "")) == dbg_id:
						pick = idx
						matched = true
						break
		if not matched:
			# 自动播放时优先选带 "prefer": true 的选项（例如终章第 200 层避免误入 Bad End）
			for idx in _shown_choice_idx.size():
				var j := int(_shown_choice_idx[idx])
				if j >= 0 and j < _cur_choices.size() and _cur_choices[j] is Dictionary:
					if bool((_cur_choices[j] as Dictionary).get("prefer", false)):
						pick = idx
						break
		var b := _choices_box.get_child(pick) as Button
		if b != null:
			b.emit_signal("pressed")


func _process(delta: float) -> void:
	if not active:
		return
	_t += delta
	if auto_play:
		_auto_cd -= 1
		if _auto_cd <= 0:
			_auto_cd = 3
			if _choices_visible:
				choose_first()
			elif _typing:
				_typing = false
				_text_label.visible_characters = -1
				_hint_label.visible = true
			else:
				advance()
	if _typing:
		_shown += delta * CPS
		var n := int(_shown)
		if n >= _text_len:
			_typing = false
			_text_label.visible_characters = -1
			_hint_label.visible = true
		else:
			_text_label.visible_characters = n
	if _hint_label.visible:
		_hint_label.modulate.a = 0.55 + 0.45 * absf(sin(_t * 5.0))
