class_name WeaponPanel
extends CanvasLayer
## 武器面板（状态面板 → 武器）：左侧已拥有武器清单 + 右侧图标 / 武器介绍 / 装备按钮 + 右上「返回」
## 与背包面板同一套版式（按手绘「背包」示意图）

signal closed

const C_BOX := Color(0.055, 0.075, 0.13, 0.94)
const C_BOX_BORDER := Color(0.35, 0.45, 0.66, 0.85)

var _root: Control = null
var _open := false
var _selected := ""
var _msg := ""


func _ready() -> void:
	layer = 38
	visible = false
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)
	if not GameState.inventory_changed.is_connected(_on_inventory_changed):
		GameState.inventory_changed.connect(_on_inventory_changed)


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


func _pick_default() -> void:
	if not GameState.weapons.has(_selected):
		if GameState.weapons.has(GameState.equipped_weapon):
			_selected = GameState.equipped_weapon
		else:
			_selected = str(GameState.weapons[0]) if not GameState.weapons.is_empty() else ""


func _rebuild() -> void:
	if _root != null:
		_root.queue_free()
	_root = Control.new()
	_root.name = "WeaponRoot"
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

	var list_panel := UiKit.make_panel(_root, Vector2(36, 40), Vector2(660, 632), C_BOX, C_BOX_BORDER)
	var scroll := ScrollContainer.new()
	scroll.name = "ListScroll"
	scroll.position = Vector2(14, 14)
	scroll.size = Vector2(632, 604)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.scroll_deadzone = 10
	scroll.add_theme_stylebox_override("panel", UiKit.panel_style(Color(0.04, 0.055, 0.10, 0.6), Color(0.28, 0.36, 0.54, 0.7), 10, 2))
	list_panel.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "List"
	list.custom_minimum_size = Vector2(596, 0)
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

	if GameState.weapons.is_empty():
		UiKit.make_label(list, Loc.t("ui.backpack.empty_weapons"), Vector2(16, 16), 24, UiKit.C_DIM, 560, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		if _selected == "":
			_selected = str(GameState.weapons[0])
		for id_v in GameState.weapons:
			var id := str(id_v)
			var label := Loc.t("weapon." + id + ".name")
			if GameState.equipped_weapon == id:
				label += "　· " + Loc.t("ui.common.equipped")
			var b := UiKit.make_button(list, label, Vector2.ZERO, Vector2(596, 60), 24, id == _selected)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.pressed.connect(func() -> void:
				_selected = id
				_msg = ""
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

	var icon_box := UiKit.make_panel(_root, Vector2(748, 44), Vector2(300, 280), C_BOX, C_BOX_BORDER)
	var desc_box := UiKit.make_panel(_root, Vector2(700, 340), Vector2(496, 332), C_BOX, C_BOX_BORDER)
	if _selected == "":
		UiKit.make_label(desc_box, Loc.t("ui.backpack.empty_weapons"), Vector2(0, 130), 26, UiKit.C_DIM, 496, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_build_detail(icon_box, desc_box, _selected)

	var close_btn := UiKit.make_button(_root, Loc.t("ui.common.back"), Vector2(1090, 36), Vector2(140, 58), 26)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		close())


func _build_detail(icon_box: Control, parent: Control, id: String) -> void:
	var d := GameState.weapon_def(id)
	var wtype := str(d.get("type", "melee"))
	var tex := UiKit.item_icon_texture("pistol" if wtype == "ranged" else "blade", Color(0.95, 0.9, 0.78))
	var tr := TextureRect.new()
	tr.name = "WeaponIcon"
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.position = Vector2(70, 30)
	tr.size = Vector2(160, 160)
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_box.add_child(tr)
	UiKit.make_label(icon_box, Loc.tf("ui.weapons.atk_big", {"atk": int(d.get("atk", 0))}), Vector2(0, 212), 28, UiKit.C_GOLD, 300, HORIZONTAL_ALIGNMENT_CENTER)

	UiKit.make_label(parent, Loc.t("weapon." + id + ".name"), Vector2(26, 16), 30, Color(1, 1, 1), 444)
	UiKit.make_label(parent, Loc.t("ui.backpack.type." + wtype), Vector2(26, 56), 20, UiKit.C_DIM, 444)
	UiKit.make_wrap_label(parent, Loc.t("weapon." + id + ".desc"), Vector2(26, 84), 21, UiKit.C_TEXT, 444, 84)
	var stats := Loc.tf("ui.backpack.weapon_stats", {
		"atk": int(d.get("atk", 0)),
		"range": "%.2f" % float(d.get("range", 0.0)),
		"cd": "%.2f" % float(d.get("cooldown", 0.0)),
	})
	UiKit.make_label(parent, stats, Vector2(26, 176), 20, UiKit.C_GOLD, 444)
	var trait_col := Color(1.0, 0.72, 0.45) if wtype == "ranged" else Color(0.62, 0.95, 0.72)
	UiKit.make_label(parent, Loc.t("shop.trait.ranged" if wtype == "ranged" else "shop.trait.melee"), Vector2(26, 204), 18, trait_col, 444)
	UiKit.make_label(parent, Loc.t("ui.weapons.hint"), Vector2(26, 230), 17, UiKit.C_DIM, 444)
	if _msg != "":
		UiKit.make_label(parent, _msg, Vector2(26, 250), 18, Color(0.55, 0.95, 0.65), 444)
	if GameState.equipped_weapon == id:
		UiKit.make_label(parent, Loc.t("ui.common.equipped"), Vector2(176, 280), 24, UiKit.C_GOLD, 144, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var btn := UiKit.make_button(parent, Loc.t("ui.common.equip"), Vector2(176, 274), Vector2(144, 48), 24)
		btn.pressed.connect(func() -> void:
			GameState.equip_weapon(id)
			_msg = Loc.t("ui.backpack.equipped_msg", {"name": Loc.t("weapon." + id + ".name")})
			AudioManager.play_sfx("ui_confirm.ogg", -9.0)
			_rebuild())


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
