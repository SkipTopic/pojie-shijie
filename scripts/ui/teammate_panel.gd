class_name TeammatePanel
extends BasePanel
## 队友状态（按手绘「队友状态第一 / 第二」示意图）：
## 第一页：7 个高矮宽窄不一的竖条头像（选择要查看状态的队友）；
## 第二页：左侧选中头像 + 正面照 + 姓名/等级/血量/武器/攻击力/防御力 + 个人介绍；右上「返回」
## v2.7 起继承 BasePanel；关闭时重置回选择页（_page=0）、ESC 详情页先退回选择页。

const C_BOX := Color(0.055, 0.075, 0.13, 0.94)
const C_BOX_BORDER := Color(0.35, 0.45, 0.66, 0.85)
## v2.8：队友技能表（只读取名字用于详情页展示）
const TeammateSkillsScript := preload("res://scripts/systems/teammate_skills.gd")
## 7 个竖条：宽、高、顶部偏移（刻意不一致）
const STRIP_SIZES := [
	Vector2(148, 520), Vector2(132, 470), Vector2(156, 540), Vector2(140, 490),
	Vector2(150, 510), Vector2(136, 460), Vector2(152, 530),
]
const STRIP_TOP := [128.0, 152.0, 118.0, 140.0, 124.0, 158.0, 134.0]
const STRIP_GAP := 20.0
const STRIP_X0 := 74.0

var _root: Control = null
var _page := 0            # 0 = 选择队友；1 = 详情
var _selected := "xia_zhi"


func open() -> void:
	_show_panel()
	_rebuild()


func _on_closed() -> void:
	_page = 0


func _on_escape() -> void:
	if _page == 1:
		_page = 0
		_rebuild()
	else:
		close()


func select_char(id: String) -> void:
	_selected = id
	_page = 1
	if _open:
		_rebuild()


func _rebuild() -> void:
	if _root != null:
		_root.queue_free()
	_root = Control.new()
	_root.name = "TeammateRoot"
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
	# v2.3：4/1 陆昭入队（lu_zhao_joined）后才在选择页追加第 8 个竖条；之前不暴露
	if GameState.party_unlocked("lu_zhao"):
		ids.append("lu_zhao")
	if _selected == "" or (not ids.has(_selected) and GameState.char_def(_selected).is_empty()):
		_selected = str(ids[0])

	if _page == 0:
		_build_select(ids)
	else:
		_build_detail()

	# 右上「返回」
	var back := UiKit.make_button(_root, Loc.t("ui.common.back"), Vector2(1074, 36), Vector2(150, 62), 28)
	back.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		if _page == 1:
			_page = 0
			_rebuild()
		else:
			close())


func _build_select(ids: Array) -> void:
	UiKit.make_label(_root, Loc.t("ui.teammates.title"), Vector2(74, 46), 30, Color(0.95, 0.97, 1.0), 700)
	var many := ids.size() > STRIP_SIZES.size()
	var x := 44.0 if many else STRIP_X0
	var gap := 12.0 if many else STRIP_GAP
	for i in ids.size():
		var id := str(ids[i])
		var sz: Vector2 = STRIP_SIZES[i % STRIP_SIZES.size()]
		if many and i >= STRIP_SIZES.size():
			sz = Vector2(126.0, 500.0)
		var top := float(STRIP_TOP[i % STRIP_TOP.size()])
		var b := Button.new()
		b.name = "Strip_" + id
		b.position = Vector2(x, top)
		b.size = sz
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_stylebox_override("normal", UiKit.panel_style(Color(0.06, 0.085, 0.15, 0.95), Color(0.42, 0.52, 0.74, 0.88), 12, 3))
		var sbh := UiKit.panel_style(Color(0.15, 0.22, 0.4, 0.97), Color(1.0, 0.9, 0.62, 0.95), 12, 3)
		b.add_theme_stylebox_override("hover", sbh)
		b.add_theme_stylebox_override("pressed", sbh)
		b.add_theme_stylebox_override("focus", sbh)
		b.pressed.connect(func() -> void:
			_selected = id
			_page = 1
			AudioManager.play_sfx("ui_click.ogg", -10.0)
			_rebuild())
		_root.add_child(b)
		var pv := CharPreview.new()
		pv.setup(GameState.char_model_path(id), Vector2(sz.x - 14.0, sz.y - 46.0), "full", true, 0.0, 0.0, 0.0)
		pv.position = Vector2(7, 8)
		b.add_child(pv)
		var l := Label.new()
		l.text = Loc.char_name(id)
		l.position = Vector2(0, sz.y - 36.0)
		l.size = Vector2(sz.x, 28.0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", Loc.font())
		l.add_theme_font_size_override("font_size", 19)
		l.add_theme_color_override("font_color", Color(0.9, 0.94, 1.0))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
		x += sz.x + gap


func _build_detail() -> void:
	var prof := GameState.char_profile(_selected)
	# 左：选中的图片（竖长条头像）
	var left := UiKit.make_panel(_root, Vector2(52, 100), Vector2(170, 580), C_BOX, C_BOX_BORDER)
	var pv := CharPreview.new()
	pv.setup(GameState.char_model_path(_selected), Vector2(150, 486), "full", true, 0.0, 0.0, 0.0)
	pv.position = Vector2(10, 14)
	left.add_child(pv)
	UiKit.make_label(left, str(prof.name), Vector2(0, 520), 24, Color(1.0, 0.92, 0.66), 170, HORIZONTAL_ALIGNMENT_CENTER)

	# 中上：正面照
	var photo := UiKit.make_panel(_root, Vector2(240, 100), Vector2(260, 268), C_BOX, C_BOX_BORDER)
	UiKit.make_label(photo, Loc.t("ui.teammates.photo"), Vector2(0, 6), 16, Color(0.55, 0.62, 0.78), 260, HORIZONTAL_ALIGNMENT_CENTER)
	var pv2 := CharPreview.new()
	pv2.setup(GameState.char_model_path(_selected), Vector2(236, 224), "bust", true, 0.0, 0.0, 0.0)
	pv2.position = Vector2(12, 32)
	photo.add_child(pv2)

	# 右上：姓名 / 等级 / 血量 / 武器 / 防具 / 攻击力 / 防御力
	var info := UiKit.make_panel(_root, Vector2(512, 100), Vector2(664, 268), C_BOX, C_BOX_BORDER)
	UiKit.make_label(info, str(prof.name), Vector2(26, 12), 34, Color(1, 1, 1), 320)
	UiKit.make_label(info, Loc.tf("ui.teammates.lv_fmt", {"n": int(prof.lv)}), Vector2(420, 18), 26, UiKit.C_GOLD, 220, HORIZONTAL_ALIGNMENT_RIGHT)
	var armor_id := str(GameState.armor_of(_selected))
	var armor_name := Loc.t("armor." + armor_id + ".name") if armor_id != "" else Loc.t("ui.common.none")
	var xp_txt := Loc.t("ui.teammates.xp_max")
	if not bool(prof.get("xp_max", false)):
		xp_txt = Loc.tf("ui.teammates.xp_fmt", {"xp": int(prof.get("xp", 0)), "next": int(prof.get("xp_next", 0))})
	# v2.8：可上阵队友的专属技能名列表（如「霜花绽放、镜盾庇护」）；非战斗角色不显示兜底技能
	var skill_names: Array = []
	if GameState.PARTY_CANDIDATES.has(_selected):
		for sk_v in TeammateSkillsScript.skills_for(_selected):
			if sk_v is Dictionary:
				var nk := str((sk_v as Dictionary).get("name_key", ""))
				if nk != "":
					skill_names.append(Loc.t(nk))
	var skills_txt := ""
	if not skill_names.is_empty():
		var sep := Loc.t("ui.teammates.skill_sep")
		if sep == "" or sep == "ui.teammates.skill_sep":
			sep = "、"
		skills_txt = sep.join(PackedStringArray(skill_names))
	var rows := [
		["ui.teammates.hp", str(prof.hp_text)],
		["ui.teammates.xp", xp_txt],
		["ui.teammates.weapon", str(prof.weapon)],
		["__armor__", Loc.tf("ui.party.armor_fmt", {"name": armor_name})],
		["ui.teammates.atk", str(int(prof.atk))],
		["ui.teammates.def", str(int(prof.def))],
		["ui.teammates.skills", skills_txt],
	]
	for i in rows.size():
		var y := 52.0 + i * 30.5
		if str(rows[i][0]) == "__armor__":
			UiKit.make_label(info, str(rows[i][1]), Vector2(26, y), 21, UiKit.C_TEXT, 600)
			continue
		var is_skills_row := str(rows[i][0]) == "ui.teammates.skills"
		UiKit.make_label(info, Loc.t(str(rows[i][0])), Vector2(26, y), 21, UiKit.C_TEXT, 140)
		var val := str(rows[i][1])
		if is_skills_row and val == "":
			val = Loc.t("ui.common.none")
		UiKit.make_label(info, val, Vector2(150, y), 19 if is_skills_row else 21, Color(0.94, 0.96, 1.0), 490)

	# 下方：个人介绍
	var intro := UiKit.make_panel(_root, Vector2(240, 384), Vector2(936, 296), C_BOX, C_BOX_BORDER)
	UiKit.make_label(intro, Loc.t("ui.teammates.intro"), Vector2(26, 16), 20, UiKit.C_DIM, 400)
	UiKit.make_wrap_label(intro, str(prof.bio), Vector2(26, 52), 26, UiKit.C_TEXT, 884, 160)
	if str(prof.title) != "":
		UiKit.make_label(intro, str(prof.title), Vector2(26, 224), 20, UiKit.C_DIM, 884)
	if int(prof.aff) >= 0:
		# v2.7：关系等级 / 好感进度一行（关系名 · 关系等级 n/10 · 称号 · 好感 val/100 · 距下一级）
		var prog := GameState.aff_rank_progress(_selected)
		var max_rank := GameState.aff_rank_max()
		var val := int(prog.get("value", 0))
		var is_max := bool(prog.get("is_max", false))
		var prog_txt := ""
		if is_max:
			prog_txt = Loc.t("ui.affection.rank_max_short")
		else:
			var need := maxi(0, int(prog.get("next_threshold", 0)) - val)
			prog_txt = Loc.tf("ui.affection.rank_need_fmt", {"n": need})
		var aff_line := Loc.tf("ui.affection.rank_summary_fmt", {
			"rel": str(prof.relation),
			"lv": int(prog.get("rank", 1)),
			"max": max_rank,
			"rank": Loc.t(GameState.aff_rank_name_key(_selected)),
			"val": val,
			"progress": prog_txt,
		})
		var al := UiKit.make_label(intro, aff_line, Vector2(26, 258), 19, Color(1.0, 0.78, 0.82), 884, HORIZONTAL_ALIGNMENT_LEFT, 28)
		al.name = "AffLine"
