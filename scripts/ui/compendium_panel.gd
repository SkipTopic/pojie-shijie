class_name CompendiumPanel
extends BasePanel
## 怪物图鉴（状态面板 → 怪物图鉴）
## 记录在镜界实际遭遇过的怪物（GameState.monsters_seen，随存档保存）；
## 3/2 镜中大厅钟博士对话结尾交给主角（flag: monster_compendium），3/3 起生效。
## 未遭遇的条目显示为「？？？」，遭遇后显示名字 / 分类 / 弱点 / 耐性 / 破防提示 / 遭遇次数 / 图鉴描述。
## v2.7 起继承 BasePanel（统一 ESC / 确认框让路 / 语言切换重建 / closed 信号）。

const C_BOX := Color(0.055, 0.075, 0.13, 0.94)
const C_BOX_BORDER := Color(0.35, 0.45, 0.66, 0.85)
const GRID_COLS := 2
const ENTRY_SIZE := Vector2(268, 64)
const ELEMENT_IDS := ["slash", "blunt", "pierce", "fire", "thunder", "ice", "light", "dark"]

var _root: Control = null
var _selected := ""
var _locked := false


func is_locked() -> bool:
	return _locked


func open() -> void:
	_show_panel()
	_rebuild()


func select_monster(id: String) -> void:
	_selected = id
	if _open:
		_rebuild()


func _monster_name(id: String) -> String:
	var k := "mon." + id + ".name"
	if Loc.has_key(k):
		return Loc.t(k)
	return str(GameState.monster_def(id).get("name", id))


func _monster_text(id: String, field: String) -> String:
	var k := "mon.%s.%s" % [id, field]
	if Loc.has_key(k):
		return Loc.t(k)
	return str(GameState.monster_def(id).get(field, ""))


func _monster_color(id: String) -> Color:
	var d := GameState.monster_def(id)
	var s := str(d.get("color", ""))
	if s.begins_with("#") and (s.length() == 7 or s.length() == 9):
		return Color.html(s)
	return Color(0.62, 0.76, 0.98)


## v2.7：元素 id → 当前语言名称（element.<id>；未知或 key 未合并返回 ""）
func _element_name(el: Variant) -> String:
	var e := str(el).strip_edges().to_lower() if el != null else ""
	if e == "" or not ELEMENT_IDS.has(e):
		return ""
	var k := "element." + e
	if Loc.has_key(k):
		return Loc.t(k)
	return ""


## 弱点显示名：优先 weak_element → element.<id>；缺省回退旧 mon.<id>.weak 文本
func _monster_weak_name(id: String) -> String:
	var md := GameState.monster_def(id)
	var nm := _element_name(md.get("weak_element", ""))
	if nm != "":
		return nm
	return _monster_text(id, "weak")


## 耐性显示名（无耐性或 key 未合并返回 ""）
func _monster_resist_name(id: String) -> String:
	var md := GameState.monster_def(id)
	return _element_name(md.get("resist_element", ""))


## 破防所需弱点命中次数（data/monsters.json break_hits；缺省按 role 兜底 小怪2 / 精英3 / Boss4）
func _monster_break_hits(id: String) -> int:
	var md := GameState.monster_def(id)
	var raw: Variant = md.get("break_hits", 0)
	var n := int(raw) if raw != null else 0
	if n > 0:
		return n
	var role := str(md.get("role", ""))
	if role.contains("Boss"):
		return 4
	if role == "精英":
		return 3
	return 2


func _rebuild() -> void:
	if _root != null:
		_root.queue_free()
	_root = Control.new()
	_root.name = "CompendiumRoot"
	_root.position = Vector2.ZERO
	_root.size = Vector2(1280, 720)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.035, 0.82)
	dim.position = Vector2.ZERO
	dim.size = Vector2(1280, 720)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	_locked = not GameState.compendium_unlocked()
	# 顶部标题栏（实体面板盖住左上角 HUD 目标/日期，避免文字叠在标题上）
	var header := UiKit.make_panel(_root, Vector2(36, 16), Vector2(1208, 84), C_BOX, C_BOX_BORDER)
	header.name = "HeaderPanel"
	UiKit.make_label(_root, Loc.t("ui.bestiary.title"), Vector2(60, 30), 38, Color(1, 1, 1), 420)
	var ids: Array = GameState.monster_ids()
	if not _locked:
		var total := int(ids.size())
		var seen_n := GameState.monsters_seen_total()
		var prog_l := UiKit.make_label(_root, Loc.tf("ui.bestiary.progress_fmt", {"n": seen_n, "total": total}), Vector2(450, 42), 22, UiKit.C_GOLD, 240)
		prog_l.name = "ProgressLabel"
		UiKit.make_label(_root, Loc.t("ui.bestiary.hint"), Vector2(700, 46), 18, Color(0.58, 0.66, 0.82), 380, HORIZONTAL_ALIGNMENT_RIGHT)
	var back := UiKit.make_button(_root, Loc.t("ui.common.back"), Vector2(1112, 30), Vector2(118, 52), 26)
	back.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		close())
	if _locked:
		_build_locked()
	else:
		_build_unlocked()


func _build_locked() -> void:
	var panel := UiKit.make_panel(_root, Vector2(340, 170), Vector2(600, 360), C_BOX, C_BOX_BORDER)
	panel.name = "LockedPanel"
	UiKit.make_label(panel, Loc.t("ui.bestiary.unknown"), Vector2(0, 40), 76, Color(0.62, 0.7, 0.86), 600, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.make_label(panel, Loc.t("ui.bestiary.locked_title"), Vector2(0, 142), 32, Color(0.95, 0.97, 1.0), 600, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.make_wrap_label(panel, Loc.t("ui.bestiary.locked"), Vector2(70, 204), 23, UiKit.C_DIM, 460, 110, HORIZONTAL_ALIGNMENT_CENTER)


func _build_unlocked() -> void:
	var ids: Array = GameState.monster_ids()
	if ids.is_empty():
		return
	if _selected == "" or not ids.has(_selected):
		_selected = str(ids[0])
		for id_v in ids:
			if GameState.monster_seen(str(id_v)):
				_selected = str(id_v)
				break

	# ---- 左侧：全部怪物条目（未遭遇显示 ？？？）
	var list_panel := UiKit.make_panel(_root, Vector2(36, 112), Vector2(600, 576), C_BOX, C_BOX_BORDER)
	var scroll := ScrollContainer.new()
	scroll.name = "MonsterScroll"
	scroll.position = Vector2(14, 14)
	scroll.size = Vector2(572, 548)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.scroll_deadzone = 10
	scroll.add_theme_stylebox_override("panel", UiKit.panel_style(Color(0.04, 0.055, 0.10, 0.6), Color(0.28, 0.36, 0.54, 0.7), 10, 2))
	list_panel.add_child(scroll)
	var grid := GridContainer.new()
	grid.name = "MonsterGrid"
	grid.columns = GRID_COLS
	grid.custom_minimum_size = Vector2(548, 0)
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	for i in ids.size():
		var id := str(ids[i])
		var seen := GameState.monster_seen(id)
		var label := Loc.tf("ui.bestiary.entry_fmt", {"n": "%02d" % (i + 1), "name": _monster_name(id) if seen else Loc.t("ui.bestiary.unknown")})
		var b := UiKit.make_button(grid, label, Vector2.ZERO, ENTRY_SIZE, 21, id == _selected)
		b.name = "Monster_" + id
		b.custom_minimum_size = ENTRY_SIZE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		if not seen:
			b.add_theme_color_override("font_color", Color(0.55, 0.62, 0.76))
			b.add_theme_color_override("font_hover_color", Color(0.86, 0.9, 1.0))
		b.pressed.connect(func() -> void:
			_selected = id
			AudioManager.play_sfx("ui_click.ogg", -12.0)
			_rebuild())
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

	# ---- 右侧：选中怪物详情（右上为怪物 3D 形象）
	var detail := UiKit.make_panel(_root, Vector2(652, 112), Vector2(592, 576), C_BOX, C_BOX_BORDER)
	var accent := ColorRect.new()
	accent.color = _monster_color(_selected)
	accent.position = Vector2(2, 2)
	accent.size = Vector2(588, 8)
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail.add_child(accent)
	var seen_sel := GameState.monster_seen(_selected)
	var dname := _monster_name(_selected) if seen_sel else Loc.t("ui.bestiary.unknown")
	var name_l := UiKit.make_wrap_label(detail, dname, Vector2(28, 26), 34, Color(1, 1, 1), 310, 88)
	name_l.name = "DetailName"
	# 右上：3D 形象框（已遭遇显示旋转模型，未遭遇显示占位「？」）
	var preview_box := UiKit.make_panel(detail, Vector2(356, 24), Vector2(212, 212), Color(0.025, 0.038, 0.075, 0.94), Color(0.3, 0.4, 0.62, 0.85))
	preview_box.name = "PreviewBox"
	if seen_sel:
		var mdef := GameState.monster_def(_selected)
		var mpath := str(mdef.get("model", ""))
		var pv := MonsterPreview.new()
		pv.name = "MonsterPreview"
		pv.setup(mpath, Vector2(200, 200), 0.45)
		pv.position = Vector2(6, 6)
		preview_box.add_child(pv)
	else:
		var q_l := UiKit.make_label(preview_box, "？", Vector2(0, 30), 96, Color(0.55, 0.62, 0.76), 212, HORIZONTAL_ALIGNMENT_CENTER)
		q_l.name = "PreviewPlaceholder"
	if seen_sel:
		var role := _monster_text(_selected, "role")
		var weak := _monster_weak_name(_selected)
		var role_l := UiKit.make_label(detail, Loc.tf("ui.bestiary.role_fmt", {"role": role}), Vector2(28, 122), 22, UiKit.C_DIM, 310)
		role_l.name = "DetailRole"
		var weak_l := UiKit.make_label(detail, Loc.tf("ui.bestiary.weak_fmt", {"weak": weak}), Vector2(28, 156), 22, UiKit.C_GOLD, 310)
		weak_l.name = "DetailWeak"
		var info_y := 184.0
		# v2.7：耐性（resist_element → element.<id>；无 key 时静默跳过）
		var resist_name := _monster_resist_name(_selected)
		if resist_name != "" and Loc.has_key("ui.bestiary.resist_fmt"):
			var resist_l := UiKit.make_label(detail, Loc.tf("ui.bestiary.resist_fmt", {"resist": resist_name}), Vector2(28, info_y), 20, Color(0.62, 0.8, 0.98), 310)
			resist_l.name = "DetailResist"
			info_y += 23.0
		# v2.7：破防提示（弱点命中 N 次后破防）
		var break_hits := _monster_break_hits(_selected)
		if break_hits > 0 and Loc.has_key("ui.bestiary.break_fmt"):
			var break_l := UiKit.make_label(detail, Loc.tf("ui.bestiary.break_fmt", {"n": break_hits}), Vector2(28, info_y), 17, Color(0.9, 0.76, 0.48), 310)
			break_l.name = "DetailBreak"
			info_y += 21.0
		var cnt_l := UiKit.make_label(detail, Loc.tf("ui.bestiary.seen_fmt", {"n": GameState.monster_seen_count(_selected)}), Vector2(28, info_y), 19, Color(0.66, 0.78, 0.96), 310)
		cnt_l.name = "DetailSeen"
		var bio := _monster_text(_selected, "bio")
		var bio_l := UiKit.make_wrap_label(detail, bio, Vector2(28, 252), 24, UiKit.C_TEXT, 536, 250)
		bio_l.name = "DetailBio"
	else:
		var bio_l2 := UiKit.make_wrap_label(detail, Loc.t("ui.bestiary.unknown_bio"), Vector2(28, 252), 24, UiKit.C_DIM, 520, 180)
		bio_l2.name = "DetailBio"
	UiKit.make_label(detail, Loc.t("ui.bestiary.detail_hint"), Vector2(28, 530), 18, Color(0.55, 0.62, 0.78), 536)
