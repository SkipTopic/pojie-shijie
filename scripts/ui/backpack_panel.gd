class_name BackpackPanel
extends CanvasLayer
## 背包面板（按手绘「背包」示意图重排）：
## 左侧可拖动滚动清单（物品名字 × 数量）+ 右侧图标框 / 物品介绍 / 使用按钮 + 右上「返回」
## 规则：usable_in = mirror_only 的道具只能在镜世界使用（日常禁用并提示）
## 武器列表已移到独立的「武器」面板（状态面板 → 武器）

signal closed
signal return_hub_requested
signal effect_applied(id: String, effect: Dictionary)   # 使用道具后的战斗内效果（如无敌药剂）
signal revive_requested                                 # 使用复活药剂（由 main 判断阵亡队友并扣道具）

const C_BOX := Color(0.055, 0.075, 0.13, 0.94)
const C_BOX_BORDER := Color(0.35, 0.45, 0.66, 0.85)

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
	var ids := _item_list()
	if not ids.has(_selected):
		_selected = str(ids[0]) if not ids.is_empty() else ""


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
	dim.color = Color(0.01, 0.015, 0.035, 0.82)
	dim.position = Vector2.ZERO
	dim.size = Vector2(1280, 720)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	# 左侧清单（可拖动滚动 / 滚轮）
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

	var ids := _item_list()
	if ids.is_empty():
		UiKit.make_label(list, Loc.t("ui.backpack.empty"), Vector2(16, 16), 24, UiKit.C_DIM, 560, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		if _selected == "":
			_selected = str(ids[0])
		for id_v in ids:
			var id := str(id_v)
			var label := "%s　× %d" % [Loc.t("item." + id + ".name"), GameState.item_count(id)]
			var b := UiKit.make_button(list, label, Vector2.ZERO, Vector2(596, 60), 24, id == _selected)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.pressed.connect(func() -> void:
				_selected = id
				_msg = ""
				AudioManager.play_sfx("ui_click.ogg", -12.0)
				_rebuild())
	# 细滚动条样式（贴近草图的竖条）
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

	# 右上：图标框
	var icon_box := UiKit.make_panel(_root, Vector2(748, 44), Vector2(300, 280), C_BOX, C_BOX_BORDER)
	# 右下：物品介绍
	var desc_box := UiKit.make_panel(_root, Vector2(700, 340), Vector2(496, 332), C_BOX, C_BOX_BORDER)

	if _selected == "":
		UiKit.make_label(desc_box, Loc.t("ui.backpack.empty"), Vector2(0, 130), 26, UiKit.C_DIM, 496, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_build_item_detail(icon_box, desc_box, _selected)

	# 右上「返回」
	var close_btn := UiKit.make_button(_root, Loc.t("ui.common.back"), Vector2(1090, 36), Vector2(140, 58), 26)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		close())


func _build_item_detail(icon_box: Control, parent: Control, id: String) -> void:
	var d := GameState.item_def(id)
	# 图标（像素图标放大）+ 持有数量
	var icon_id := str(d.get("icon", "shard"))
	var tex := UiKit.item_icon_texture(icon_id, Color(0.82, 0.9, 1.0))
	var tr := TextureRect.new()
	tr.name = "ItemIcon"
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.position = Vector2(70, 36)
	tr.size = Vector2(160, 160)
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_box.add_child(tr)
	UiKit.make_label(icon_box, Loc.tf("ui.backpack.currency", {"n": GameState.currency}), Vector2(0, 226), 20, UiKit.C_GOLD, 300, HORIZONTAL_ALIGNMENT_CENTER)

	UiKit.make_label(parent, Loc.t("item." + id + ".name"), Vector2(26, 16), 30, Color(1, 1, 1), 444)
	var cat := str(d.get("category", "consumable"))
	UiKit.make_label(parent, Loc.t("ui.backpack.cat." + cat), Vector2(26, 56), 20, UiKit.C_DIM, 444)
	UiKit.make_wrap_label(parent, Loc.t("item." + id + ".desc"), Vector2(26, 88), 22, UiKit.C_TEXT, 444, 96)
	var effect_key := "item." + id + ".effect"
	if Loc.has_key(effect_key):
		UiKit.make_label(parent, Loc.t(effect_key), Vector2(26, 190), 20, UiKit.C_GOLD, 444)
	UiKit.make_label(parent, Loc.tf("ui.backpack.count", {"n": GameState.item_count(id)}), Vector2(26, 216), 20, UiKit.C_DIM, 444)
	if _msg != "":
		UiKit.make_label(parent, _msg, Vector2(26, 244), 19, Color(0.55, 0.95, 0.65) if _msg_ok else Color(1.0, 0.55, 0.45), 444)

	var usable_in := str(d.get("usable_in", "never"))
	if usable_in == "never":
		UiKit.make_label(parent, Loc.t("ui.common.never_usable"), Vector2(176, 278), 22, UiKit.C_DIM, 144, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var btn := UiKit.make_button(parent, Loc.t("ui.common.use"), Vector2(176, 272), Vector2(144, 48), 24)
		btn.pressed.connect(func() -> void: _on_use_item(id))
		if not GameState.can_use_item(id):
			UiKit.make_wrap_label(parent, Loc.t("ui.backpack.mirror_only"), Vector2(26, 272), 17, Color(1.0, 0.72, 0.5), 146, 46)


## 由 main 调用：在背包详情页显示一条提示（如「没有阵亡的队友」）
func show_message(text: String, ok := true) -> void:
	_msg = text
	_msg_ok = ok
	if _open:
		_rebuild()


func _on_use_item(id: String) -> void:
	var d := GameState.item_def(id)
	var eff_pre: Dictionary = d.get("effect", {})
	if eff_pre.has("revive_teammate"):
		_msg = ""
		revive_requested.emit()
		return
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
	effect_applied.emit(id, eff)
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
