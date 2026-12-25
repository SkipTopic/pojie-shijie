class_name WeaponPanel
extends CanvasLayer
## 装备面板（状态面板 → 武器，v1.20：每角色 × 武器/防具）
##  - 顶部：角色切换（林昼 / 顾清岚 / 夏栀 / 周航；v2.3 陆昭 4/1 入队后追加）+ 类型切换（武器 / 防具）+ 右上「返回」
##  - 左侧：当前角色 / 类型已拥有的装备清单（可滚动；当前装备显示「已装备」）
##  - 右上：图标 + 关键数值框；右下：详情 / 装备按钮

signal closed

const C_BOX := Color(0.055, 0.075, 0.13, 0.94)
const C_BOX_BORDER := Color(0.35, 0.45, 0.66, 0.85)
const CHARS := ["lin_zhou", "gu_qinglan", "xia_zhi", "zhou_hang"]
const LU_ZHAO_ID := "lu_zhao"

var _root: Control = null
var _open := false
var _char := "lin_zhou"
var _kind := "weapon"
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
	_char = "lin_zhou"
	_kind = "weapon"
	_selected = ""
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


func _owned_ids() -> Array:
	var out: Array = []
	var src: Array = GameState.owned_armors_for(_char) if _kind == "armor" else GameState.owned_weapons_for(_char)
	for id_v in src:
		out.append(str(id_v))
	return out


func _equipped_id() -> String:
	if _kind == "armor":
		return str(GameState.armor_of(_char))
	return str(GameState.weapon_of(_char))


func _pick_default() -> void:
	var owned := _owned_ids()
	if _selected != "" and owned.has(_selected):
		return
	var eq := _equipped_id()
	if eq != "" and owned.has(eq):
		_selected = eq
		return
	_selected = str(owned[0]) if not owned.is_empty() else ""


func _on_char_pressed(cid: String) -> void:
	if cid == _char:
		return
	_char = cid
	_selected = ""
	_msg = ""
	_pick_default()
	AudioManager.play_sfx("ui_click.ogg", -12.0)
	_rebuild()


func _on_kind_pressed(kind: String) -> void:
	if kind == _kind:
		return
	_kind = kind
	_selected = ""
	_msg = ""
	_pick_default()
	AudioManager.play_sfx("ui_click.ogg", -12.0)
	_rebuild()


func _on_equip(id: String) -> void:
	var ok := false
	var nm := ""
	if _kind == "armor":
		ok = GameState.equip_armor_for(_char, id)
		nm = Loc.t("armor." + id + ".name")
	else:
		ok = GameState.equip_weapon_for(_char, id)
		nm = Loc.t("weapon." + id + ".name")
	if ok:
		_msg = Loc.t("ui.backpack.equipped_msg", {"name": nm})
		AudioManager.play_sfx("ui_confirm.ogg", -9.0)
	else:
		_msg = Loc.t("ui.common.error")
		AudioManager.play_sfx("ui_error.ogg", -10.0)
	_rebuild()


## v2.3：可选角色页签（陆昭 4/1 入队 flag lu_zhao_joined 之前不显示，避免提前暴露）
func _char_ids() -> Array:
	var ids: Array = CHARS.duplicate()
	if GameState.party_unlocked(LU_ZHAO_ID) and not ids.has(LU_ZHAO_ID):
		ids.append(LU_ZHAO_ID)
	return ids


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

	# 顶部：角色选择（v2.3：陆昭 4/1 入队后 5 个页签，收窄避免压到右侧类型切换）
	var char_ids := _char_ids()
	var tab_n := char_ids.size()
	var tab_w := 116.0 if tab_n >= 5 else 144.0
	var tab_step := 124.0 if tab_n >= 5 else 150.0
	var tab_x0 := 24.0 if tab_n >= 5 else 36.0
	for i in tab_n:
		var cid := str(char_ids[i])
		var cb := UiKit.make_button(_root, Loc.char_name(cid), Vector2(tab_x0 + float(i) * tab_step, 22.0), Vector2(tab_w, 52.0), 19, cid == _char)
		cb.name = "CharTab_" + cid
		cb.clip_text = true
		cb.pressed.connect(func() -> void: _on_char_pressed(cid))

	# 顶部：类型切换（武器 / 防具）
	var kw := UiKit.make_button(_root, Loc.t("ui.weapons.tab_weapon"), Vector2(748, 22), Vector2(140, 52), 20, _kind == "weapon")
	kw.name = "Kind_weapon"
	kw.pressed.connect(func() -> void: _on_kind_pressed("weapon"))
	var ka := UiKit.make_button(_root, Loc.t("ui.weapons.tab_armor"), Vector2(896, 22), Vector2(140, 52), 20, _kind == "armor")
	ka.name = "Kind_armor"
	ka.pressed.connect(func() -> void: _on_kind_pressed("armor"))

	var close_btn := UiKit.make_button(_root, Loc.t("ui.common.back"), Vector2(1090, 22), Vector2(150, 52), 24)
	close_btn.name = "BtnBack"
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		close())

	# 左侧：已拥有清单（可滚动）
	var list_panel := UiKit.make_panel(_root, Vector2(36, 86), Vector2(660, 586), C_BOX, C_BOX_BORDER)
	list_panel.name = "ListPanel"
	var scroll := ScrollContainer.new()
	scroll.name = "ListScroll"
	scroll.position = Vector2(14, 14)
	scroll.size = Vector2(632, 558)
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

	var owned := _owned_ids()
	if _selected == "" or not owned.has(_selected):
		_pick_default()
	var empty_key := "ui.backpack.empty_armors" if _kind == "armor" else "ui.backpack.empty_weapons"
	if owned.is_empty():
		UiKit.make_label(list, Loc.t(empty_key), Vector2(16, 16), 24, UiKit.C_DIM, 560, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var cur := _equipped_id()
		for id_v in owned:
			var id := str(id_v)
			var label := Loc.t(("armor." if _kind == "armor" else "weapon.") + id + ".name")
			if cur == id:
				label += "　· " + Loc.t("ui.common.equipped")
			var b := UiKit.make_button(list, label, Vector2.ZERO, Vector2(596, 60), 24, id == _selected)
			b.name = "Row_" + id
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.clip_text = true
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

	# 右侧：图标 / 数值框 + 详情框
	var icon_box := UiKit.make_panel(_root, Vector2(748, 86), Vector2(300, 264), C_BOX, C_BOX_BORDER)
	icon_box.name = "IconBox"
	var desc_box := UiKit.make_panel(_root, Vector2(700, 366), Vector2(496, 306), C_BOX, C_BOX_BORDER)
	desc_box.name = "DetailBox"
	if _selected == "":
		UiKit.make_label(desc_box, Loc.t(empty_key), Vector2(0, 130), 26, UiKit.C_DIM, 496, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_build_detail(icon_box, desc_box, _selected)


func _build_detail(icon_box: Control, parent: Control, id: String) -> void:
	var is_armor := _kind == "armor"
	var d: Dictionary = GameState.armor_def(id) if is_armor else GameState.weapon_def(id)
	var prefix := "armor." if is_armor else "weapon."
	var wtype := str(d.get("type", "melee"))
	var icon_key := "bandage"
	var icon_col := Color(0.85, 0.92, 1.0)
	if is_armor:
		icon_key = str(d.get("icon", "bandage"))
	else:
		if wtype == "ranged":
			icon_key = "pistol"
			icon_col = Color(1.0, 0.86, 0.66)
		else:
			icon_key = "blade"
			icon_col = Color(0.95, 0.9, 0.78)
	var tex := UiKit.item_icon_texture(icon_key, icon_col)
	var tr := TextureRect.new()
	tr.name = "WeaponIcon"
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.position = Vector2(70, 16)
	tr.size = Vector2(160, 160)
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_box.add_child(tr)
	if is_armor:
		UiKit.make_label(icon_box, Loc.tf("shop.armor_stats", {"def": int(d.get("def", 0)), "hp": int(d.get("hp", 0))}), Vector2(0, 182), 20, UiKit.C_GOLD, 300, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		UiKit.make_label(icon_box, Loc.tf("ui.weapons.atk_big", {"atk": int(d.get("atk", 0))}), Vector2(0, 182), 28, UiKit.C_GOLD, 300, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.make_label(icon_box, Loc.tf("ui.weapons.target_fmt", {"name": Loc.char_name(_char)}), Vector2(0, 224), 16, UiKit.C_DIM, 300, HORIZONTAL_ALIGNMENT_CENTER)

	UiKit.make_label(parent, Loc.t(prefix + id + ".name"), Vector2(26, 6), 27, Color(1, 1, 1), 444)
	var kind_text := ""
	if is_armor:
		kind_text = Loc.t("ui.weapons.tab_armor")
	else:
		kind_text = Loc.t("ui.backpack.type." + wtype)
	UiKit.make_label(parent, kind_text, Vector2(26, 42), 16, UiKit.C_DIM, 444)
	UiKit.make_wrap_label(parent, Loc.t(prefix + id + ".desc"), Vector2(26, 64), 18, UiKit.C_TEXT, 444, 72)

	var stats := ""
	var trait_text := ""
	var hint_text := ""
	if is_armor:
		stats = Loc.tf("shop.armor_stats", {"def": int(d.get("def", 0)), "hp": int(d.get("hp", 0))})
		hint_text = Loc.t("ui.weapons.armor_hint")
	else:
		var atk := int(d.get("atk", 0))
		var rng := "%.2f" % float(d.get("range", 0.0))
		var cd := "%.2f" % float(d.get("cooldown", 0.0))
		if wtype == "ranged":
			stats = Loc.tf("ui.backpack.weapon_stats_ranged", {
				"atk": atk,
				"range": rng,
				"cd": cd,
				"mag": int(d.get("magazine", 0)),
				"reload": "%.1f" % float(d.get("reload", 0.0)),
			})
		else:
			stats = Loc.tf("ui.backpack.weapon_stats", {"atk": atk, "range": rng, "cd": cd})
		trait_text = Loc.t("shop.trait.ranged" if wtype == "ranged" else "shop.trait.melee")
		hint_text = Loc.t("ui.weapons.hint")
	var stats_fs := 15 if (not is_armor and wtype == "ranged") else 18
	UiKit.make_label(parent, stats, Vector2(26, 140), stats_fs, UiKit.C_GOLD, 444)
	if trait_text != "":
		UiKit.make_label(parent, trait_text, Vector2(26, 166), 15, UiKit.C_DIM, 444)
	UiKit.make_wrap_label(parent, hint_text, Vector2(26, 186), 13, UiKit.C_DIM, 444, 30)
	if _msg != "":
		UiKit.make_label(parent, _msg, Vector2(26, 222), 15, Color(0.55, 0.95, 0.65), 444)

	var equipped_id := _equipped_id()
	if equipped_id == id:
		UiKit.make_label(parent, Loc.t("ui.common.equipped"), Vector2(166, 256), 22, UiKit.C_GOLD, 164, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var btn := UiKit.make_button(parent, Loc.t("ui.common.equip"), Vector2(166, 248), Vector2(164, 46), 22)
		btn.name = "BtnEquip"
		btn.pressed.connect(func() -> void: _on_equip(id))


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
