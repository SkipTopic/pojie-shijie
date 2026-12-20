class_name BackpackPanel
extends CanvasLayer
## 背包面板（简约列表风，参考 P1/P2）：左侧可拖动滚动清单 + 右侧详情 + 使用/装备
## 规则：usable_in = mirror_only 的道具只能在镜世界使用（日常禁用并提示）

signal closed
signal return_hub_requested

var _root: Control = null
var _open := false
var _tab := "items"       # items / weapons
var _selected := ""
var _msg := ""
var _msg_ok := true


func _ready() -> void:
	layer = 38
	visible = false
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)
	if not GameState.inventory_changed.is_connected(_on_inventory_changed):
		GameState.inventory_changed.connect(_on_inventory_changed)
	if not GameState.currency_changed.is_connected(_on_currency_changed):
		GameState.currency_changed.connect(_on_currency_changed)


func is_open() -> bool:
	return _open


func open() -> void:
	_open = true
	visible = true
	_msg = ""
	_pick_default()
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


func _on_inventory_changed() -> void:
	if _open:
		_pick_default()
		_rebuild()


func _on_currency_changed() -> void:
	if _open:
		_rebuild()


func _item_list() -> Array:
	var out: Array = []
	for id in GameState.item_ids():
		if GameState.item_count(str(id)) > 0:
			out.append(str(id))
	return out


func _pick_default() -> void:
	if _tab == "items":
		var ids := _item_list()
		if not ids.has(_selected):
			_selected = str(ids[0]) if not ids.is_empty() else ""
	else:
		if not GameState.weapons.has(_selected):
			_selected = str(GameState.weapons[0]) if not GameState.weapons.is_empty() else ""


func _rebuild() -> void:
	if _root != null:
		_root.queue_free()
	_root = Control.new()
	_root.name = "BackpackRoot"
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

	UiKit.make_label(panel, Loc.t("ui.backpack.title"), Vector2(40, 20), 38, Color(1, 1, 1), 300)
	UiKit.make_label(panel, Loc.tf("ui.backpack.currency", {"n": GameState.currency}), Vector2(700, 30), 24, UiKit.C_GOLD, 280, HORIZONTAL_ALIGNMENT_RIGHT)

	# 页签
	var tab_items := UiKit.make_button(panel, Loc.t("ui.backpack.tab_items"), Vector2(40, 84), Vector2(150, 46), 22, _tab == "items")
	tab_items.pressed.connect(func() -> void:
		_tab = "items"
		_msg = ""
		_pick_default()
		_rebuild())
	var tab_weapons := UiKit.make_button(panel, Loc.t("ui.backpack.tab_weapons"), Vector2(202, 84), Vector2(150, 46), 22, _tab == "weapons")
	tab_weapons.pressed.connect(func() -> void:
		_tab = "weapons"
		_msg = ""
		_pick_default()
		_rebuild())

	# 左侧清单（ScrollContainer：可拖动滚动 / 滚轮）
	var scroll := ScrollContainer.new()
	scroll.name = "ListScroll"
	scroll.position = Vector2(40, 148)
	scroll.size = Vector2(430, 360)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.scroll_deadzone = 10
	var sb := UiKit.panel_style(Color(0.06, 0.08, 0.14, 0.9), Color(0.35, 0.45, 0.66, 0.8), 8, 2)
	scroll.add_theme_stylebox_override("panel", sb)
	panel.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "List"
	list.custom_minimum_size = Vector2(396, 0)
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	var ids: Array = _item_list() if _tab == "items" else GameState.weapons
	if ids.is_empty():
		UiKit.make_label(list, Loc.t("ui.backpack.empty" if _tab == "items" else "ui.backpack.empty_weapons"), Vector2(16, 16), 22, UiKit.C_DIM, 360, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		if _selected == "":
			_selected = str(ids[0])
		for id_v in ids:
			var id := str(id_v)
			var label := ""
			if _tab == "items":
				label = "%s  ×%d" % [Loc.t("item." + id + ".name"), GameState.item_count(id)]
			else:
				label = Loc.t("weapon." + id + ".name")
				if GameState.equipped_weapon == id:
					label += "  · " + Loc.t("ui.common.equipped")
			var b := UiKit.make_button(list, label, Vector2.ZERO, Vector2(392, 52), 22, id == _selected)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.pressed.connect(func() -> void:
				_selected = id
				_msg = ""
				AudioManager.play_sfx("ui_click.ogg", -12.0)
				_rebuild())

	# 右侧详情
	var detail := UiKit.make_panel(panel, Vector2(494, 148), Vector2(486, 360), Color(0.055, 0.075, 0.13, 0.92), Color(0.35, 0.45, 0.66, 0.8))
	if _selected == "":
		UiKit.make_label(detail, Loc.t("ui.backpack.empty" if _tab == "items" else "ui.backpack.empty_weapons"), Vector2(0, 150), 24, UiKit.C_DIM, 486, HORIZONTAL_ALIGNMENT_CENTER)
	elif _tab == "items":
		_build_item_detail(detail, _selected)
	else:
		_build_weapon_detail(detail, _selected)

	# 底部提示 / 关闭
	if _msg != "":
		UiKit.make_label(panel, _msg, Vector2(40, 528), 22, Color(0.55, 0.95, 0.65) if _msg_ok else Color(1.0, 0.55, 0.45), 720)
	var close_btn := UiKit.make_button(panel, Loc.t("ui.common.close"), Vector2(838, 524), Vector2(150, 52), 24)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		close())


func _build_item_detail(parent: Control, id: String) -> void:
	var d := GameState.item_def(id)
	UiKit.make_label(parent, Loc.t("item." + id + ".name"), Vector2(26, 22), 32, Color(1, 1, 1), 430)
	var cat := str(d.get("category", "consumable"))
	UiKit.make_label(parent, Loc.t("ui.backpack.cat." + cat), Vector2(26, 66), 20, UiKit.C_DIM, 430)
	var desc := UiKit.make_label(parent, Loc.t("item." + id + ".desc"), Vector2(26, 104), 22, UiKit.C_TEXT, 430, HORIZONTAL_ALIGNMENT_LEFT, 100)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var effect_key := "item." + id + ".effect"
	if Loc.has_key(effect_key):
		UiKit.make_label(parent, Loc.t(effect_key), Vector2(26, 216), 20, UiKit.C_GOLD, 430)
	UiKit.make_label(parent, Loc.tf("ui.backpack.count", {"n": GameState.item_count(id)}), Vector2(26, 250), 20, UiKit.C_DIM, 430)

	var usable_in := str(d.get("usable_in", "never"))
	if usable_in == "never":
		UiKit.make_label(parent, Loc.t("ui.common.never_usable"), Vector2(26, 306), 22, UiKit.C_DIM, 200)
	else:
		var btn := UiKit.make_button(parent, Loc.t("ui.common.use"), Vector2(326, 296), Vector2(134, 48), 24)
		btn.pressed.connect(func() -> void: _on_use_item(id))
		if not GameState.can_use_item(id):
			UiKit.make_label(parent, Loc.t("ui.backpack.mirror_only"), Vector2(26, 308), 18, Color(1.0, 0.72, 0.5), 290)


func _build_weapon_detail(parent: Control, id: String) -> void:
	var d := GameState.weapon_def(id)
	UiKit.make_label(parent, Loc.t("weapon." + id + ".name"), Vector2(26, 22), 32, Color(1, 1, 1), 430)
	UiKit.make_label(parent, Loc.t("ui.backpack.type." + str(d.get("type", "melee"))), Vector2(26, 66), 20, UiKit.C_DIM, 430)
	var desc := UiKit.make_label(parent, Loc.t("weapon." + id + ".desc"), Vector2(26, 104), 22, UiKit.C_TEXT, 430, HORIZONTAL_ALIGNMENT_LEFT, 100)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var stats := Loc.tf("ui.backpack.weapon_stats", {
		"atk": int(d.get("atk", 0)),
		"range": "%.2f" % float(d.get("range", 0.0)),
		"cd": "%.2f" % float(d.get("cooldown", 0.0)),
	})
	UiKit.make_label(parent, stats, Vector2(26, 216), 20, UiKit.C_GOLD, 430)
	if GameState.equipped_weapon == id:
		UiKit.make_label(parent, Loc.t("ui.common.equipped"), Vector2(26, 306), 24, UiKit.C_GOLD, 200)
	else:
		var btn := UiKit.make_button(parent, Loc.t("ui.common.equip"), Vector2(310, 296), Vector2(150, 48), 24)
		btn.pressed.connect(func() -> void:
			GameState.equip_weapon(id)
			_msg = Loc.t("ui.backpack.equipped_msg", {"name": Loc.t("weapon." + id + ".name")})
			_msg_ok = true
			AudioManager.play_sfx("ui_confirm.ogg", -9.0)
			_rebuild())


func _on_use_item(id: String) -> void:
	var res := GameState.use_item(id)
	if not bool(res.get("ok", false)):
		_msg = Loc.t(str(res.get("reason", "ui.common.error")))
		_msg_ok = false
		_rebuild()
		return
	var eff: Dictionary = res.get("effect", {})
	AudioManager.play_sfx("ui_confirm.ogg", -9.0)
	if bool(eff.get("return_hub", false)):
		close()
		return_hub_requested.emit()
		return
	_msg = Loc.tf("ui.backpack.used_fmt", {"name": Loc.t("item." + id + ".name")})
	_msg_ok = true
	_pick_default()
	_rebuild()


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
