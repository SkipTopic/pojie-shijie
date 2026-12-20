class_name StatusPanel
extends CanvasLayer
## 状态面板：个人状态（HP/攻击/防御/智商/情商/健康/精力 + 装备 + 队伍好感加成）与羁绊（父母 / 队友好感度）

signal closed

var _root: Control = null
var _open := false
var _tab := "person"   # person / bonds


func _ready() -> void:
	layer = 38
	visible = false
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)
	if not GameState.stats_changed.is_connected(_on_changed):
		GameState.stats_changed.connect(_on_changed)
	if not GameState.affection_changed.is_connected(_on_changed):
		GameState.affection_changed.connect(_on_changed)
	if not GameState.inventory_changed.is_connected(_on_changed):
		GameState.inventory_changed.connect(_on_changed)


func is_open() -> bool:
	return _open


func open() -> void:
	_open = true
	visible = true
	_rebuild()


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	closed.emit()


func _on_locale_changed(_loc: String) -> void:
	if _open:
		_rebuild()


func _on_changed() -> void:
	if _open:
		_rebuild()


func _rebuild() -> void:
	if _root != null:
		_root.queue_free()
	_root = Control.new()
	_root.name = "StatusRoot"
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

	var panel := UiKit.make_panel(_root, Vector2(130, 60), Vector2(1020, 600))
	UiKit.make_label(panel, Loc.t("ui.status.title"), Vector2(40, 20), 38, Color(1, 1, 1), 300)

	var tab_person := UiKit.make_button(panel, Loc.t("ui.status.tab_person"), Vector2(40, 84), Vector2(170, 46), 22, _tab == "person")
	tab_person.pressed.connect(func() -> void:
		_tab = "person"
		_rebuild())
	var tab_bonds := UiKit.make_button(panel, Loc.t("ui.status.tab_bonds"), Vector2(222, 84), Vector2(170, 46), 22, _tab == "bonds")
	tab_bonds.pressed.connect(func() -> void:
		_tab = "bonds"
		_rebuild())

	if _tab == "person":
		_build_person(panel)
	else:
		_build_bonds(panel)

	var close_btn := UiKit.make_button(panel, Loc.t("ui.common.close"), Vector2(838, 524), Vector2(150, 52), 24)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		close())


func _build_person(panel: Control) -> void:
	# 左：角色信息
	var card := UiKit.make_panel(panel, Vector2(40, 148), Vector2(310, 360), Color(0.055, 0.075, 0.13, 0.92), Color(0.35, 0.45, 0.66, 0.8))
	UiKit.make_label(card, Loc.char_name("lin_zhou"), Vector2(24, 22), 34, Color(1, 1, 1), 262)
	UiKit.make_label(card, Loc.char_title("lin_zhou"), Vector2(24, 70), 18, UiKit.C_DIM, 262, HORIZONTAL_ALIGNMENT_LEFT, 48).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiKit.make_label(card, Loc.t("ui.status.weapon"), Vector2(24, 134), 18, UiKit.C_DIM, 262)
	UiKit.make_label(card, Loc.t("weapon." + GameState.equipped_weapon + ".name"), Vector2(24, 160), 24, UiKit.C_GOLD, 262)
	UiKit.make_label(card, Loc.tf("ui.status.currency", {"n": GameState.currency}), Vector2(24, 204), 20, UiKit.C_TEXT, 262)
	var b := GameState.party_bonus()
	var bonus_text := Loc.tf("ui.status.party_bonus", {"atk": int(b.get("atk", 0)), "def": int(b.get("def", 0))})
	UiKit.make_label(card, bonus_text, Vector2(24, 238), 18, Color(0.62, 0.9, 0.72), 262, HORIZONTAL_ALIGNMENT_LEFT, 48).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiKit.make_label(card, Loc.t("ui.status.bio_hint"), Vector2(24, 304), 17, Color(0.55, 0.62, 0.76), 262, HORIZONTAL_ALIGNMENT_LEFT, 44).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	# 右：数值列表
	var list := UiKit.make_panel(panel, Vector2(366, 148), Vector2(614, 360), Color(0.055, 0.075, 0.13, 0.92), Color(0.35, 0.45, 0.66, 0.8))
	var keys := ["hp", "atk", "def", "iq", "eq", "health", "energy"]
	var y := 16.0
	for k in keys:
		var val := ""
		match k:
			"hp":
				val = "%d / %d" % [GameState.stat("hp"), GameState.stat("max_hp")]
			"atk":
				val = str(GameState.total_atk())
			"def":
				val = str(GameState.total_def())
			_:
				val = str(GameState.stat(k))
		UiKit.make_label(list, Loc.t("stat." + k), Vector2(24, y), 24, UiKit.C_TEXT, 130)
		UiKit.make_label(list, val, Vector2(160, y), 24, UiKit.C_GOLD, 110, HORIZONTAL_ALIGNMENT_RIGHT)
		UiKit.make_label(list, Loc.t("stat.desc." + k), Vector2(292, y + 4), 17, UiKit.C_DIM, 306)
		y += 47.0


func _build_bonds(panel: Control) -> void:
	var y := 148.0
	for t in GameState.affection_targets():
		if not (t is Dictionary):
			continue
		var id := str(t.get("id", ""))
		var val := GameState.aff_value(id)
		var rank := GameState.aff_rank(id)
		var is_team := bool(t.get("teammate", false))
		var card := UiKit.make_panel(panel, Vector2(40, y), Vector2(940, 78), Color(0.055, 0.075, 0.13, 0.92), Color(0.35, 0.45, 0.66, 0.8))
		UiKit.make_label(card, Loc.char_name(id), Vector2(22, 12), 26, Color(1, 1, 1), 170)
		UiKit.make_label(card, Loc.t("aff.relation." + str(t.get("relation", ""))), Vector2(22, 44), 17, UiKit.C_DIM, 170)
		# 好感条
		var bar_bg := ColorRect.new()
		bar_bg.color = Color(0.12, 0.14, 0.2, 0.95)
		bar_bg.position = Vector2(200, 26)
		bar_bg.size = Vector2(300, 22)
		card.add_child(bar_bg)
		var fill := ColorRect.new()
		fill.color = Color(1.0, 0.62, 0.72, 1.0) if is_team else Color(0.55, 0.8, 1.0, 1.0)
		fill.position = Vector2(2, 2)
		fill.size = Vector2(296.0 * clampf(float(val) / 100.0, 0.0, 1.0), 18)
		bar_bg.add_child(fill)
		UiKit.make_label(card, "Lv.%d  %d/100" % [rank, val], Vector2(516, 22), 22, UiKit.C_GOLD, 160)
		var bonus := GameState.aff_bonus(id)
		var effect_text := ""
		if is_team:
			effect_text = Loc.tf("ui.status.bond_bonus", {"atk": int(bonus.get("atk", 0)), "def": int(bonus.get("def", 0))})
		else:
			effect_text = Loc.t("ui.status.bond_daily")
		UiKit.make_label(card, effect_text, Vector2(676, 24), 19, Color(0.62, 0.9, 0.72) if is_team else UiKit.C_DIM, 250)
		y += 88.0


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
