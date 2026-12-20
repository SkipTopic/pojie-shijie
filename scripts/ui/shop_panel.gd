class_name ShopPanel
extends CanvasLayer
## 镜中大厅商店：用镜币购买武器 / 道具（绷带、返地灵、咖啡）

signal closed

var _root: Control = null
var _open := false
var _selected := ""
var _msg := ""
var _msg_ok := true


func _ready() -> void:
	layer = 38
	visible = false
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)
	if not GameState.currency_changed.is_connected(_on_changed):
		GameState.currency_changed.connect(_on_changed)
	if not GameState.inventory_changed.is_connected(_on_changed):
		GameState.inventory_changed.connect(_on_changed)


func is_open() -> bool:
	return _open


func open() -> void:
	_open = true
	visible = true
	_msg = ""
	if _selected == "":
		_selected = "knife"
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


func _entries() -> Array:
	var s := GameState.shop_def("hall_shop")
	return s.get("entries", [])


func _def_of(e: Dictionary) -> Dictionary:
	if str(e.get("type", "")) == "weapon":
		return GameState.weapon_def(str(e.get("id", "")))
	return GameState.item_def(str(e.get("id", "")))


func _name_of(e: Dictionary) -> String:
	var id := str(e.get("id", ""))
	return Loc.t(("weapon." if str(e.get("type", "")) == "weapon" else "item.") + id + ".name")


func _rebuild() -> void:
	if _root != null:
		_root.queue_free()
	_root = Control.new()
	_root.name = "ShopRoot"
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
	UiKit.make_label(panel, Loc.t("shop.hall.name"), Vector2(40, 20), 36, Color(1, 1, 1), 500)
	UiKit.make_label(panel, Loc.tf("shop.currency", {"n": GameState.currency}), Vector2(680, 28), 24, UiKit.C_GOLD, 300, HORIZONTAL_ALIGNMENT_RIGHT)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(40, 84)
	scroll.size = Vector2(460, 440)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.scroll_deadzone = 10
	scroll.add_theme_stylebox_override("panel", UiKit.panel_style(Color(0.06, 0.08, 0.14, 0.9), Color(0.35, 0.45, 0.66, 0.8), 8, 2))
	panel.add_child(scroll)
	var list := VBoxContainer.new()
	list.custom_minimum_size = Vector2(426, 0)
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	for e_v in _entries():
		if not (e_v is Dictionary):
			continue
		var e: Dictionary = e_v
		var id := str(e.get("id", ""))
		var d := _def_of(e)
		var label := "%s  ·  %s" % [_name_of(e), Loc.tf("shop.price", {"n": int(d.get("price", 0))})]
		var owned := false
		if str(e.get("type", "")) == "weapon":
			owned = GameState.own_weapon(id)
		if owned:
			label += "  ·  " + Loc.t("shop.owned")
		var b := UiKit.make_button(list, label, Vector2.ZERO, Vector2(422, 50), 21, id == _selected)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func() -> void:
			_selected = id
			_msg = ""
			AudioManager.play_sfx("ui_click.ogg", -12.0)
			_rebuild())

	var detail := UiKit.make_panel(panel, Vector2(524, 84), Vector2(456, 440), Color(0.055, 0.075, 0.13, 0.92), Color(0.35, 0.45, 0.66, 0.8))
	var sel_e := {}
	for e_v in _entries():
		if e_v is Dictionary and str((e_v as Dictionary).get("id", "")) == _selected:
			sel_e = e_v
			break
	if not sel_e.is_empty():
		var id := str(sel_e.get("id", ""))
		var is_w := str(sel_e.get("type", "")) == "weapon"
		var d := _def_of(sel_e)
		UiKit.make_label(detail, _name_of(sel_e), Vector2(24, 20), 30, Color(1, 1, 1), 400)
		UiKit.make_label(detail, Loc.t("ui.backpack.type.melee" if is_w and str(d.get("type", "melee")) == "melee" else ("ui.backpack.type.ranged" if is_w else "ui.backpack.cat." + str(d.get("category", "consumable")))), Vector2(24, 64), 19, UiKit.C_DIM, 400)
		var desc := UiKit.make_label(detail, Loc.t(("weapon." if is_w else "item.") + id + ".desc"), Vector2(24, 102), 21, UiKit.C_TEXT, 400, HORIZONTAL_ALIGNMENT_LEFT, 130)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if is_w:
			var stats := Loc.tf("ui.backpack.weapon_stats", {"atk": int(d.get("atk", 0)), "range": "%.2f" % float(d.get("range", 0.0)), "cd": "%.2f" % float(d.get("cooldown", 0.0))})
			UiKit.make_label(detail, stats, Vector2(24, 246), 19, UiKit.C_GOLD, 400)
		else:
			var ek := ("item." + id + ".effect")
			if Loc.has_key(ek):
				UiKit.make_label(detail, Loc.t(ek), Vector2(24, 246), 19, UiKit.C_GOLD, 400)
		UiKit.make_label(detail, Loc.tf("shop.price", {"n": int(d.get("price", 0))}), Vector2(24, 296), 24, UiKit.C_GOLD, 200)
		var owned := is_w and GameState.own_weapon(id)
		var buy := UiKit.make_button(detail, Loc.t("shop.owned") if owned else Loc.t("shop.buy"), Vector2(286, 286), Vector2(146, 50), 24)
		buy.disabled = owned
		buy.pressed.connect(func() -> void: _on_buy(id, is_w))

	if _msg != "":
		UiKit.make_label(panel, _msg, Vector2(40, 534), 22, Color(0.55, 0.95, 0.65) if _msg_ok else Color(1.0, 0.55, 0.45), 700)
	var close_btn := UiKit.make_button(panel, Loc.t("ui.common.close"), Vector2(838, 532), Vector2(150, 52), 24)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		close())


func _on_buy(id: String, is_weapon: bool) -> void:
	var res: Dictionary
	if is_weapon:
		res = GameState.buy_weapon(id)
	else:
		res = GameState.buy_item(id, 1)
	if bool(res.get("ok", false)):
		_msg = Loc.tf("shop.buy_ok", {"name": Loc.t(("weapon." if is_weapon else "item.") + id + ".name")})
		_msg_ok = true
		AudioManager.play_sfx("ui_confirm.ogg", -9.0)
	else:
		_msg = Loc.t(str(res.get("reason", "ui.common.error")))
		_msg_ok = false
		AudioManager.play_sfx("ui_error.ogg", -10.0)
	_rebuild()


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
