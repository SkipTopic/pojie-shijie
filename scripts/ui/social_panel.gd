class_name SocialPanel
extends BasePanel
## 社交面板（按手绘「社交，左边上下滚动」示意图）：
## 左侧可上下滚动的人物头像列（框有大有小、不整齐）+ 中间选中人物大立绘；
## 右侧：姓名 / 攻击力·防御力·生命 / 个人介绍 + 右上「返回」
## v2.7 起继承 BasePanel（统一 ESC / 确认框让路 / 语言切换重建 / closed 信号）。

const C_BOX := Color(0.055, 0.075, 0.13, 0.94)
const C_BOX_BORDER := Color(0.35, 0.45, 0.66, 0.85)
## 头像框尺寸（宽、高）：刻意不一致，避免整齐排列
const CARD_SIZES := [
	Vector2(184, 178), Vector2(168, 210), Vector2(186, 166), Vector2(172, 198),
	Vector2(180, 180), Vector2(164, 214), Vector2(188, 172),
]

var _root: Control = null
var _selected := "xia_zhi"


func open() -> void:
	_show_panel()
	_rebuild()


func select_char(id: String) -> void:
	_selected = id
	if _open:
		_rebuild()


func _rebuild() -> void:
	if _root != null:
		_root.queue_free()
	_root = Control.new()
	_root.name = "SocialRoot"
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

	var ids: Array = GameState.SOCIAL_IDS.duplicate()
	# v2.3：4/1 陆昭入队后才在头像列追加陆昭；之前不暴露
	if GameState.party_unlocked("lu_zhao"):
		ids.append("lu_zhao")
	if _selected == "" or (not ids.has(_selected) and GameState.char_def(_selected).is_empty()):
		_selected = str(ids[0])

	# ---- 左侧大框：头像列（可上下滚动）+ 选中人物大立绘
	var left_panel := UiKit.make_panel(_root, Vector2(36, 40), Vector2(580, 640), C_BOX, C_BOX_BORDER)
	var scroll := ScrollContainer.new()
	scroll.name = "AvatarScroll"
	scroll.position = Vector2(14, 14)
	scroll.size = Vector2(212, 612)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.scroll_deadzone = 10
	scroll.add_theme_stylebox_override("panel", UiKit.panel_style(Color(0.04, 0.055, 0.10, 0.6), Color(0.28, 0.36, 0.54, 0.7), 10, 2))
	left_panel.add_child(scroll)
	var col := VBoxContainer.new()
	col.name = "AvatarList"
	col.custom_minimum_size = Vector2(190, 0)
	col.add_theme_constant_override("separation", 14)
	scroll.add_child(col)
	for i in ids.size():
		var id := str(ids[i])
		var cs: Vector2 = CARD_SIZES[i % CARD_SIZES.size()]
		col.add_child(_avatar_card(id, cs, id == _selected))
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

	# 中间：选中人物大立绘
	var stage := UiKit.make_panel(left_panel, Vector2(236, 14), Vector2(330, 612), Color(0.04, 0.055, 0.10, 0.75), Color(0.28, 0.36, 0.54, 0.7))
	var big := CharPreview.new()
	big.name = "BigPreview"
	big.setup(GameState.char_model_path(_selected), Vector2(310, 580), "full", false, 0.0, 0.2, 0.0)
	big.position = Vector2(10, 16)
	stage.add_child(big)

	# ---- 右侧：姓名 / 数值 / 个人介绍
	var prof := GameState.char_profile(_selected)
	var name_box := UiKit.make_panel(_root, Vector2(640, 44), Vector2(380, 92), C_BOX, C_BOX_BORDER)
	UiKit.make_label(name_box, str(prof.name), Vector2(22, 8), 34, Color(1, 1, 1), 340)
	UiKit.make_label(name_box, str(prof.title), Vector2(22, 52), 16, UiKit.C_DIM, 340)

	var stats_box := UiKit.make_panel(_root, Vector2(640, 152), Vector2(560, 160), C_BOX, C_BOX_BORDER)
	var lines := [
		["ui.social.atk", int(prof.atk)],
		["ui.social.def", int(prof.def)],
		["ui.social.hp", str(prof.hp_text)],
	]
	for i in lines.size():
		var y := 12.0 + i * 46.0
		UiKit.make_label(stats_box, Loc.t(str(lines[i][0])), Vector2(26, y), 28, UiKit.C_TEXT, 200)
		UiKit.make_label(stats_box, str(lines[i][1]), Vector2(230, y), 28, UiKit.C_GOLD, 300)

	var bio_box := UiKit.make_panel(_root, Vector2(640, 326), Vector2(560, 356), C_BOX, C_BOX_BORDER)
	if int(prof.aff) < 0:
		UiKit.make_wrap_label(bio_box, str(prof.bio), Vector2(26, 22), 24, UiKit.C_TEXT, 508, 236)
	else:
		# v2.7：好感区占掉更多高度，简介收窄到 166（英文最长约 6 行）
		UiKit.make_wrap_label(bio_box, str(prof.bio), Vector2(26, 14), 20, UiKit.C_TEXT, 508, 166)
		_build_affection_block(bio_box, prof)

	# 右上「返回」
	var back := UiKit.make_button(_root, Loc.t("ui.common.back"), Vector2(1096, 40), Vector2(148, 62), 28)
	back.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		close())


## v2.7：好感区（关系名 + 关系等级 n/10 · 称号 + 进度条 + 还差多少/已满级 + 伙伴支线进度）
## 全部用显式 position/size 排布（不依赖容器），并保留 HeartHint 节点名
func _build_affection_block(parent: Control, prof: Dictionary) -> void:
	var prog := GameState.aff_rank_progress(_selected)
	var max_rank := GameState.aff_rank_max()
	var rank := int(prog.get("rank", 1))
	var val := int(prog.get("value", 0))
	var pct := float(prog.get("pct", 0.0))
	var is_max := bool(prog.get("is_max", false))
	var rank_name := Loc.t(GameState.aff_rank_name_key(_selected))
	var rank_text := Loc.tf("ui.social.rank_line_fmt", {
		"rel": str(prof.get("relation", "")),
		"lv": rank,
		"max": max_rank,
		"rank": rank_name,
	})
	var line := UiKit.make_label(parent, rank_text, Vector2(26, 182), 20, Color(1.0, 0.78, 0.82), 508, HORIZONTAL_ALIGNMENT_LEFT, 28)
	line.name = "RankLine"

	# 进度条：外框 + 填充（到下一门槛的比例）
	var bar_bg := Panel.new()
	bar_bg.name = "RankBarBg"
	bar_bg.position = Vector2(26, 211)
	bar_bg.size = Vector2(508, 14)
	bar_bg.add_theme_stylebox_override("panel", UiKit.panel_style(Color(0.10, 0.08, 0.12, 0.95), Color(0.62, 0.46, 0.52, 0.85), 6, 2))
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bar_bg)
	var fill_w := 0.0
	if pct > 0.0:
		fill_w = clampf(502.0 * pct, 4.0, 502.0)
	var bar_fill := ColorRect.new()
	bar_fill.name = "RankBarFill"
	bar_fill.color = Color(1.0, 0.86, 0.55) if is_max else Color(1.0, 0.66, 0.72)
	bar_fill.position = Vector2(3, 3)
	bar_fill.size = Vector2(fill_w, 8)
	bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.add_child(bar_fill)

	# 进度文字：还差多少 / 已满级
	var prog_text := ""
	if is_max:
		prog_text = Loc.tf("ui.social.rank_max_fmt", {"val": val})
	else:
		var need := maxi(0, int(prog.get("next_threshold", 0)) - val)
		prog_text = Loc.tf("ui.social.rank_next_fmt", {"val": val, "n": need})
	var pl := UiKit.make_label(parent, prog_text, Vector2(26, 230), 17, UiKit.C_DIM, 508, HORIZONTAL_ALIGNMENT_LEFT, 24)
	pl.name = "RankProgressText"

	# 伙伴支线进度（有链才显示；只显示已触发节点数，不透露场景内容）
	var fe := DateEvents.friend_events_progress(_selected)
	var ftotal := int(fe.get("total", 0))
	if ftotal > 0:
		var fdone := int(fe.get("done", 0))
		var fkey := "ui.social.friend_progress_done_fmt" if fdone >= ftotal else "ui.social.friend_progress_fmt"
		var fl := UiKit.make_label(parent, Loc.tf(fkey, {"done": fdone, "total": ftotal}), Vector2(26, 256), 17, Color(0.74, 0.84, 1.0), 508, HORIZONTAL_ALIGNMENT_LEFT, 24)
		fl.name = "FriendProgress"

	# v2.4 评审条目 6：11/1 结算透明化——父母「心结」未解时好感止步 80，解结后可至 100（仅父母显示）
	if _selected == "lin_yue" or _selected == "su_qing":
		var heart_on := GameState.heart_unlocked(_selected)
		var heart_key := "ui.social.heart_unlocked" if heart_on else "ui.social.heart_locked"
		var heart_col := Color(1.0, 0.84, 0.58) if heart_on else Color(0.7, 0.78, 0.94)
		var heart_l := UiKit.make_wrap_label(parent, Loc.t(heart_key), Vector2(26, 280), 17, heart_col, 508, 64)
		heart_l.name = "HeartHint"


func _avatar_card(id: String, sz: Vector2, selected: bool) -> Button:
	var b := Button.new()
	b.name = "Avatar_" + id
	b.custom_minimum_size = sz
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", UiKit.panel_style(Color(0.06, 0.085, 0.15, 0.95) if not selected else Color(0.16, 0.24, 0.42, 0.97), Color(0.95, 0.86, 0.55, 0.95) if selected else Color(0.4, 0.5, 0.72, 0.85), 12, 3))
	var sbh := UiKit.panel_style(Color(0.14, 0.2, 0.36, 0.97), Color(1.0, 0.9, 0.62, 0.95), 12, 3)
	b.add_theme_stylebox_override("hover", sbh)
	b.add_theme_stylebox_override("pressed", sbh)
	b.add_theme_stylebox_override("focus", sbh)
	b.pressed.connect(func() -> void:
		_selected = id
		AudioManager.play_sfx("ui_click.ogg", -12.0)
		_rebuild())
	var pv := CharPreview.new()
	pv.setup(GameState.char_model_path(id), Vector2(sz.x - 16.0, sz.y - 42.0), "bust", true, 0.0, 0.0, 0.0)
	pv.position = Vector2(8, 6)
	b.add_child(pv)
	var nm := Loc.char_name(id)
	var l := Label.new()
	l.text = nm
	l.position = Vector2(0, sz.y - 34.0)
	l.size = Vector2(sz.x, 28.0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Loc.font())
	l.add_theme_font_size_override("font_size", 19)
	l.add_theme_color_override("font_color", Color(1.0, 0.92, 0.66) if selected else Color(0.88, 0.92, 1.0))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	return b
