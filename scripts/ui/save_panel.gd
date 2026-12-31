class_name SavePanel
extends BasePanel
## 存档点面板（只在存档点交互时打开）：15 个槽位（列表可上下滑动），存档 / 读档；v1.8 增加明文导出 / 导入（带版本校验）
## v2.7：槽位卡片升级为两行摘要（日期 · 地点[支持参数] · Lv.N · 第 N 层 / 队伍 · HP · 游玩时长），保存时间保留在卡片右上；
##       摘要字段全部来自 SaveSystem.slot_summary（旧档缺字段时显示默认值）；现有节点名/按钮/信号/导入页结构保持兼容。
##       v2.7 起继承 BasePanel（统一 ESC / 确认框让路 / 语言切换重建 / closed 信号）。

signal save_requested(slot: int)
signal load_requested(slot: int)
signal export_requested(slot: int)
signal import_requested(slot: int, path: String)

const CARD_W := 716.0
const CARD_H := 124.0
const CARD_GAP := 12.0
const CARD_TEXT_X := 18.0
const CARD_TEXT_W := 464.0
const CARD_BTN_Y := 36.0
const CARD_EXPORT_X := 492.0
const CARD_EXPORT_W := 96.0
const CARD_ACTION_X := 598.0
const CARD_ACTION_W := 104.0
const PANEL_POS := Vector2(230, 58)
const PANEL_SIZE := Vector2(820, 604)

var _root: Control = null
var _mode := "save"    # save / load
var _msg := ""
var _msg_ok := true
var _importing := false
var _import_selected := ""
var _scroll_node: ScrollContainer = null
var _scroll_node_key := ""
var _list_scroll_v := 0
var _import_scroll_v := 0


func open(mode := "save", msg := "") -> void:
	_mode = mode
	_msg = msg
	_msg_ok = true
	_importing = false
	_import_selected = ""
	_show_panel()
	_rebuild()


func _on_closed() -> void:
	_importing = false
	_import_selected = ""


func _on_escape() -> void:
	# 导入页 ESC 先退回槽位列表；槽位列表 ESC 再关闭面板
	if _importing:
		_importing = false
		_import_selected = ""
		_msg = ""
		_msg_ok = true
		_rebuild()
	else:
		close()


func set_message(msg: String, ok := true) -> void:
	_msg = msg
	_msg_ok = ok
	if _open:
		_rebuild()


func finish_import(msg: String) -> void:
	_importing = false
	_import_selected = ""
	_msg = msg
	_msg_ok = true
	if _open:
		_rebuild()


func set_import_message(msg: String, ok: bool) -> void:
	_msg = msg
	_msg_ok = ok
	if _open:
		_rebuild()


func _remember_scroll() -> void:
	if _scroll_node != null and is_instance_valid(_scroll_node):
		if _scroll_node_key == "import":
			_import_scroll_v = int(_scroll_node.scroll_vertical)
		elif _scroll_node_key == "list":
			_list_scroll_v = int(_scroll_node.scroll_vertical)
	_scroll_node = null
	_scroll_node_key = ""


func _restore_scroll(scroll: ScrollContainer, v: int) -> void:
	if v <= 0:
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(scroll) and scroll.is_inside_tree():
		scroll.scroll_vertical = v


func _style_scrollbar(scroll: ScrollContainer) -> void:
	var vs := scroll.get_v_scroll_bar()
	vs.custom_minimum_size = Vector2(14, 0)
	var sb_bg := StyleBoxFlat.new()
	sb_bg.bg_color = Color(0.1, 0.13, 0.2, 0.9)
	sb_bg.set_corner_radius_all(7)
	var sb_grab := StyleBoxFlat.new()
	sb_grab.bg_color = Color(0.55, 0.68, 0.92, 0.9)
	sb_grab.set_corner_radius_all(7)
	vs.add_theme_stylebox_override("scroll", sb_bg)
	vs.add_theme_stylebox_override("grabber", sb_grab)
	vs.add_theme_stylebox_override("grabber_highlight", sb_grab)
	vs.add_theme_stylebox_override("grabber_pressed", sb_grab)


func _rebuild() -> void:
	_remember_scroll()
	if _root != null:
		_root.queue_free()
	_root = Control.new()
	_root.name = "SaveRoot"
	_root.position = Vector2.ZERO
	_root.size = Vector2(1280, 720)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.58)
	dim.position = Vector2.ZERO
	dim.size = Vector2(1280, 720)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	var panel := UiKit.make_panel(_root, PANEL_POS, PANEL_SIZE)
	if _importing:
		_build_import_view(panel)
	else:
		_build_list_view(panel)


func _build_list_view(panel: Panel) -> void:
	UiKit.make_label(panel, Loc.t("save.title"), Vector2(40, 20), 38, Color(1, 1, 1), 400)
	UiKit.make_label(panel, Loc.t("save.tab_save" if _mode == "save" else "save.tab_load"), Vector2(600, 30), 24, UiKit.C_GOLD, 180, HORIZONTAL_ALIGNMENT_RIGHT)

	# 15 个槽位放进可上下滑动的列表（触摸拖动 / 滚轮 / 拖动右侧滚动条）
	var scroll := ScrollContainer.new()
	scroll.name = "SlotScroll"
	scroll.position = Vector2(40, 88)
	scroll.size = Vector2(740, 396)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.scroll_deadzone = 10
	scroll.add_theme_stylebox_override("panel", UiKit.panel_style(Color(0.035, 0.05, 0.09, 0.55), Color(0.28, 0.36, 0.54, 0.7), 10, 2))
	panel.add_child(scroll)
	_scroll_node = scroll
	_scroll_node_key = "list"
	_style_scrollbar(scroll)

	var list := VBoxContainer.new()
	list.name = "SlotList"
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	list.custom_minimum_size = Vector2(CARD_W, 0)
	list.add_theme_constant_override("separation", int(CARD_GAP))
	scroll.add_child(list)

	for s in range(1, SaveSystem.SLOTS + 1):
		var card := UiKit.make_panel(list, Vector2.ZERO, Vector2(CARD_W, CARD_H), Color(0.055, 0.075, 0.13, 0.92), Color(0.35, 0.45, 0.66, 0.8))
		card.name = "SlotCard_%d" % s
		card.custom_minimum_size = Vector2(CARD_W, CARD_H)
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		UiKit.make_label(card, Loc.tf("save.slot_fmt", {"n": s}), Vector2(CARD_TEXT_X, 9), 24, Color(1, 1, 1), 170)
		var sum := SaveSystem.slot_summary(s)
		var empty := bool(sum.get("empty", true))
		var compatible := bool(sum.get("compatible", true))
		if not empty:
			# 保存时间保留在卡片右上（空槽不显示）
			UiKit.make_label(card, _saved_at_text(sum), Vector2(190, 16), 13, Color(0.55, 0.64, 0.82), 292, HORIZONTAL_ALIGNMENT_RIGHT)
		if empty:
			UiKit.make_label(card, Loc.t("save.empty"), Vector2(CARD_TEXT_X, 54), 21, UiKit.C_DIM, CARD_TEXT_W)
		elif not compatible:
			var ekey := str(sum.get("error", "save.err_corrupt"))
			var eargs: Dictionary = sum.get("error_args", {}) if sum.get("error_args") is Dictionary else {}
			var etxt := Loc.t(ekey, eargs)
			UiKit.make_wrap_label(card, etxt, Vector2(CARD_TEXT_X, 44), 16, Color(1.0, 0.58, 0.48), CARD_TEXT_W, 68)
		else:
			var lines := _summary_lines(sum)
			var l1 := UiKit.make_label(card, str(lines.get("line1", "")), Vector2(CARD_TEXT_X, 46), 17, UiKit.C_TEXT, CARD_TEXT_W, HORIZONTAL_ALIGNMENT_LEFT, 26)
			_clip_label(l1)
			var l2 := UiKit.make_label(card, str(lines.get("line2", "")), Vector2(CARD_TEXT_X, 76), 16, Color(0.82, 0.89, 1.0), CARD_TEXT_W, HORIZONTAL_ALIGNMENT_LEFT, 24)
			_clip_label(l2)

		var exp_b := UiKit.make_button(card, Loc.t("save.export"), Vector2(CARD_EXPORT_X, CARD_BTN_Y), Vector2(CARD_EXPORT_W, 52), 19)
		exp_b.disabled = empty
		exp_b.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click.ogg", -9.0)
			export_requested.emit(s))

		if _mode == "save":
			var b := UiKit.make_button(card, Loc.t("save.tab_save"), Vector2(CARD_ACTION_X, CARD_BTN_Y), Vector2(CARD_ACTION_W, 52), 21)
			b.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui_confirm.ogg", -9.0)
				save_requested.emit(s))
		else:
			var b2 := UiKit.make_button(card, Loc.t("save.tab_load"), Vector2(CARD_ACTION_X, CARD_BTN_Y), Vector2(CARD_ACTION_W, 52), 21)
			b2.disabled = empty or not compatible
			b2.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui_confirm.ogg", -9.0)
				load_requested.emit(s))

	_restore_scroll(scroll, _list_scroll_v)

	if _msg != "":
		UiKit.make_wrap_label(panel, _msg, Vector2(40, 490), 17, Color(0.55, 0.95, 0.65) if _msg_ok else Color(1.0, 0.55, 0.45), 740, 40)
	var imp_btn := UiKit.make_button(panel, Loc.t("save.import"), Vector2(436, 536), Vector2(170, 48), 23)
	imp_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		_importing = true
		_msg = ""
		_msg_ok = true
		_import_selected = ""
		_import_scroll_v = 0
		_rebuild())
	var close_btn := UiKit.make_button(panel, Loc.t("ui.common.close"), Vector2(620, 536), Vector2(160, 48), 24)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		close())


func _build_import_view(panel: Panel) -> void:
	UiKit.make_label(panel, Loc.t("save.import_title"), Vector2(40, 18), 34, Color(1, 1, 1), 500)
	UiKit.make_wrap_label(panel, Loc.t("save.import_hint"), Vector2(40, 58), 17, UiKit.C_DIM, 740, 42)
	UiKit.make_wrap_label(panel, Loc.tf("save.import_dir_fmt", {"path": SaveSystem.export_dir_display()}), Vector2(40, 104), 14, Color(0.62, 0.74, 0.92), 740, 24)

	var files := SaveSystem.list_export_files()
	var scroll := ScrollContainer.new()
	scroll.name = "ImportScroll"
	scroll.position = Vector2(40, 134)
	scroll.size = Vector2(740, 126)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.scroll_deadzone = 8
	scroll.add_theme_stylebox_override("panel", UiKit.panel_style(Color(0.04, 0.055, 0.1, 0.9), Color(0.35, 0.45, 0.66, 0.8), 8, 2))
	panel.add_child(scroll)
	_scroll_node = scroll
	_scroll_node_key = "import"
	_style_scrollbar(scroll)
	var list := VBoxContainer.new()
	list.name = "ImportList"
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	list.custom_minimum_size = Vector2(716, 0)
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	if files.is_empty():
		UiKit.make_wrap_label(list, Loc.t("save.import_empty"), Vector2.ZERO, 18, UiKit.C_DIM, 700, 50)
	else:
		for item_v in files:
			var item: Dictionary = item_v
			var pth := str(item.get("path", ""))
			var label := str(item.get("name", ""))
			var b := UiKit.make_button(list, label, Vector2.ZERO, Vector2(716, 42), 18, pth == _import_selected)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui_click.ogg", -12.0)
				_import_selected = pth
				_msg = ""
				_msg_ok = true
				_rebuild())
	_restore_scroll(scroll, _import_scroll_v)

	var info_text := ""
	var info_col := UiKit.C_DIM
	var info_is_error := false
	var meta_text := ""
	if _import_selected == "":
		if not files.is_empty():
			info_text = Loc.t("save.import_pick_hint")
	else:
		var sel := {}
		for item_v in files:
			if item_v is Dictionary and str((item_v as Dictionary).get("path", "")) == _import_selected:
				sel = item_v
				break
		if sel.is_empty():
			info_text = Loc.t("save.import_pick_hint")
		elif not bool(sel.get("ok", false)):
			info_text = Loc.t(str(sel.get("error", "save.err_corrupt")), sel.get("error_args", {}))
			info_col = Color(1.0, 0.55, 0.45)
			info_is_error = true
		else:
			var date_s := str(sel.get("date", ""))
			if date_s == "":
				date_s = "-"
			var gv := str(sel.get("game_version", ""))
			if gv == "":
				gv = "-"
			info_text = Loc.tf("save.import_file_info_fmt", {"date": date_s, "slot": int(sel.get("slot", 0)), "game": gv, "save_v": int(sel.get("save_version", 1))})
			info_col = UiKit.C_TEXT
			meta_text = _import_meta_text(sel)
	if info_text != "":
		if info_is_error:
			UiKit.make_wrap_label(panel, info_text, Vector2(40, 262), 15, info_col, 740, 42)
		else:
			UiKit.make_label(panel, info_text, Vector2(40, 262), 16, info_col, 740, HORIZONTAL_ALIGNMENT_LEFT, 24)
	if meta_text != "":
		UiKit.make_label(panel, meta_text, Vector2(40, 286), 15, Color(0.78, 0.86, 1.0), 740, HORIZONTAL_ALIGNMENT_LEFT, 22)

	# 导入目标槽位：15 个按钮按 5 列 × 3 行排布（全部可见）
	var dest_box := UiKit.make_panel(panel, Vector2(40, 314), Vector2(740, 148), Color(0.035, 0.05, 0.09, 0.55), Color(0.28, 0.36, 0.54, 0.7))
	var grid := GridContainer.new()
	grid.name = "ImportSlotGrid"
	grid.columns = 5
	grid.position = Vector2(14, 10)
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	dest_box.add_child(grid)
	for s in range(1, SaveSystem.SLOTS + 1):
		var btn := UiKit.make_button(grid, Loc.tf("save.import_slot_fmt", {"n": s}), Vector2.ZERO, Vector2(136, 38), 19)
		btn.name = "ImportSlotBtn_%d" % s
		btn.custom_minimum_size = Vector2(136, 38)
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click.ogg", -9.0)
			if _import_selected == "":
				_msg = Loc.t("save.import_pick_hint")
				_msg_ok = false
				_rebuild()
				return
			import_requested.emit(s, _import_selected))

	if _msg != "":
		UiKit.make_wrap_label(panel, _msg, Vector2(40, 468), 17, Color(0.55, 0.95, 0.65) if _msg_ok else Color(1.0, 0.55, 0.45), 740, 38)
	var refresh_btn := UiKit.make_button(panel, Loc.t("save.import_refresh"), Vector2(40, 524), Vector2(170, 48), 22)
	refresh_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		_msg = ""
		_msg_ok = true
		_import_scroll_v = 0
		_scroll_node_key = ""   # 不把当前滚动位置记回去（刷新回到顶部）
		_import_selected = ""
		_rebuild())
	var back_btn := UiKit.make_button(panel, Loc.t("ui.common.back"), Vector2(620, 524), Vector2(160, 48), 24)
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		_importing = false
		_import_selected = ""
		_msg = ""
		_msg_ok = true
		_rebuild())


# ---------------------------------------------------------------- v2.7 存档卡片摘要（中英双语）

func _saved_at_text(sum: Dictionary) -> String:
	var raw := str(sum.get("saved_at", "")).strip_edges()
	if raw == "":
		return ""
	return Loc.tf("save.card.saved_at_fmt", {"time": raw})


func _clip_label(lbl: Label) -> void:
	lbl.clip_text = true
	lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


## 卡片两行摘要：line1 = 日期 · 地点（可带楼层参数）· Lv.N [· 第 N 层]；line2 = 队伍 · HP 当前/上限 · 游玩时长
func _summary_lines(sum: Dictionary) -> Dictionary:
	var date_txt := str(sum.get("date", "")).strip_edges()
	if date_txt == "":
		date_txt = "-"
	var level_n := int(sum.get("level", 1))
	if level_n < 1:
		level_n = 1
	var place_txt := _place_text(sum)
	var level_txt := Loc.tf("save.card.level_fmt", {"n": level_n})
	var line1 := ""
	var floor_n := int(sum.get("mirror_floor", 0))
	var pkey := str(sum.get("place", "")).strip_edges()
	# 地点 key 本身已编码楼层（dungeon_fmt / hall_daily_fmt / floor1）时不再追加“第 N 层”
	var place_has_floor := pkey == "save.place.dungeon_fmt" or pkey == "save.place.hall_daily_fmt" or pkey == "save.place.floor1"
	if floor_n > 0 and not place_has_floor:
		var floor_txt := Loc.tf("save.card.floor_fmt", {"n": floor_n})
		line1 = Loc.tf("save.card.line1_floor_fmt", {"date": date_txt, "place": place_txt, "level": level_txt, "floor": floor_txt})
	else:
		line1 = Loc.tf("save.card.line1_fmt", {"date": date_txt, "place": place_txt, "level": level_txt})
	var max_hp := int(sum.get("max_hp", 100))
	if max_hp <= 0:
		max_hp = 100
	var line2 := Loc.tf("save.card.line2_fmt", {
		"party": _party_text(sum),
		"hp": maxi(0, int(sum.get("hp", 0))),
		"max_hp": max_hp,
		"playtime": _playtime_text(float(sum.get("play_seconds", 0.0))),
	})
	return {"line1": line1, "line2": line2}


## 地点基础文案：place 是 i18n key（如 save.place.hall / save.place.dungeon_fmt），place_args 支持 {floor}/{hall_floor}
func _place_text(sum: Dictionary) -> String:
	var pkey := str(sum.get("place", "")).strip_edges()
	var pargs: Dictionary = sum.get("place_args", {}) if sum.get("place_args") is Dictionary else {}
	if pkey != "" and Loc.has_key(pkey):
		return Loc.t(pkey, pargs)
	return Loc.t("save.place.unknown")


## 地点文案 + 楼层（用于导入文件摘要；地点已自带楼层文案时不重复追加“第 N 层”）
func _place_display(sum: Dictionary) -> String:
	var place_txt := _place_text(sum)
	var floor_n := int(sum.get("mirror_floor", 0))
	var pkey := str(sum.get("place", "")).strip_edges()
	var place_has_floor := pkey == "save.place.dungeon_fmt" or pkey == "save.place.hall_daily_fmt" or pkey == "save.place.floor1"
	if floor_n > 0 and not place_has_floor:
		var floor_txt := Loc.tf("save.card.floor_fmt", {"n": floor_n})
		place_txt = Loc.tf("save.card.place_floor_fmt", {"place": place_txt, "floor": floor_txt})
	return place_txt


func _party_text(sum: Dictionary) -> String:
	var ids: Array = []
	if sum.get("party_ids") is Array:
		ids = sum.get("party_ids", [])
	var names: Array = []
	for id_v in ids:
		var cid := str(id_v).strip_edges()
		if cid == "":
			continue
		names.append(Loc.char_name(cid))
	var joined := ""
	if names.is_empty():
		joined = Loc.t("save.card.party_empty")
	else:
		joined = Loc.t("save.card.party_sep").join(names)
	return Loc.tf("save.card.party_fmt", {"names": joined})


func _playtime_text(seconds: float) -> String:
	return Loc.tf("save.card.playtime_fmt", {"time": SaveSystem.format_playtime(seconds)})


func _import_meta_text(sel: Dictionary) -> String:
	var place_sum := {
		"place": str(sel.get("place", "")),
		"place_args": sel.get("place_args", {}) if sel.get("place_args") is Dictionary else {},
		"mirror_floor": int(sel.get("mirror_floor", 0)),
	}
	var level_n := int(sel.get("level", 1))
	if level_n < 1:
		level_n = 1
	var max_hp := int(sel.get("max_hp", 100))
	if max_hp <= 0:
		max_hp = 100
	return Loc.tf("save.import_file_meta_fmt", {
		"place": _place_display(place_sum),
		"level": Loc.tf("save.card.level_fmt", {"n": level_n}),
		"hp": maxi(0, int(sel.get("hp", 0))),
		"max_hp": max_hp,
		"playtime": _playtime_text(float(sel.get("play_seconds", 0.0))),
	})
