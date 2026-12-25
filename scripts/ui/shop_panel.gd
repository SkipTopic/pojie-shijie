class_name ShopPanel
extends CanvasLayer
## 商店面板（v1.20：镜中大厅商店 + 地牢商人）
##  - 一本书：左页商品清单（每页 5 项），右页选中商品详情 + 购买 / 装备
##  - 分类页签：医疗用品 / 武器 / 防具 / 道具；每类可多页，底部「上一页 / 下一页」或键盘 ←/→ 翻页，1..4 切换分类
##  - 支持 item / weapon / armor 三类条目；武器 / 防具可选择给予角色（主角或队友），按角色购买与装备
##  - open() 打开镜中大厅商店（hall_shop）；open_merchant(shop_data) 打开地牢商人等自定义商店数据

signal closed

const C_COVER := Color(0.115, 0.085, 0.135, 0.985)
const C_COVER_BORDER := Color(0.82, 0.66, 0.36, 0.95)
const C_PAGE_L := Color(0.07, 0.082, 0.135, 0.98)
const C_PAGE_R := Color(0.085, 0.098, 0.16, 0.98)
const C_PAGE_BORDER := Color(0.46, 0.56, 0.82, 0.85)
const C_TAB_BG := Color(0.14, 0.12, 0.2, 0.96)

const PAGE_TOP := 120.0
const LEFT_PAGE_X := 36.0
const RIGHT_PAGE_X := 604.0
const PAGE_W := 500.0
const PAGE_H := 432.0
const ROW_H := 66.0
const ROW_GAP := 8.0

const TARGETS := ["lin_zhou", "gu_qinglan", "xia_zhi", "zhou_hang"]
const LU_ZHAO_ID := "lu_zhao"

var _root: Control = null
var _page_root: Control = null
var _open := false
var _cat := ""
var _page := 0
var _selected := ""
var _msg := ""
var _msg_ok := true
var _flip_dir := 0
var _target := "lin_zhou"
var _custom_shop: Dictionary = {}
var _merchant_mode := false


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
	_custom_shop = {}
	_merchant_mode = false
	_open = true
	visible = true
	_msg = ""
	_msg_ok = true
	_flip_dir = 0
	if not _target_ids().has(_target):
		_target = "lin_zhou"
	var cats := _categories()
	if _cat_index(_cat) < 0:
		_cat = str((cats[0] as Dictionary).get("id", "")) if not cats.is_empty() else ""
	_page = clampi(_page, 0, _page_count() - 1)
	_ensure_selected()
	_rebuild()


## 打开自定义商店（例如地牢商人 MerchantDB.build_shop 生成的数据）
func open_merchant(shop_data: Dictionary) -> void:
	if shop_data.is_empty():
		open()
		return
	_custom_shop = shop_data.duplicate(true)
	_merchant_mode = true
	_open = true
	visible = true
	_cat = ""
	_page = 0
	_selected = ""
	_msg = ""
	_msg_ok = true
	_flip_dir = 0
	var cats := _categories()
	if not cats.is_empty() and cats[0] is Dictionary:
		_cat = str((cats[0] as Dictionary).get("id", ""))
	_page = clampi(_page, 0, _page_count() - 1)
	_ensure_selected()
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


# ---------------------------------------------------------------- 数据

## v2.3：可购买/装备的角色（陆昭 4/1 入队 flag lu_zhao_joined 之前不显示）
func _target_ids() -> Array:
	var ids: Array = TARGETS.duplicate()
	if GameState.party_unlocked(LU_ZHAO_ID) and not ids.has(LU_ZHAO_ID):
		ids.append(LU_ZHAO_ID)
	return ids


func _shop() -> Dictionary:
	if not _custom_shop.is_empty():
		return _custom_shop
	return GameState.shop_def("hall_shop")


func _categories() -> Array:
	var s := _shop()
	return s.get("categories", [])


func _cat_index(cat_id: String) -> int:
	var cats := _categories()
	for i in cats.size():
		if cats[i] is Dictionary and str((cats[i] as Dictionary).get("id", "")) == cat_id:
			return i
	return -1


func _cat_def() -> Dictionary:
	var i := _cat_index(_cat)
	if i < 0:
		return {}
	return _categories()[i]


func _entries() -> Array:
	return _cat_def().get("entries", [])


func _page_size() -> int:
	return maxi(1, int(_shop().get("page_size", 5)))


func _page_count() -> int:
	return maxi(1, int(ceil(float(_entries().size()) / float(_page_size()))))


func _page_entries() -> Array:
	var all := _entries()
	var ps := _page_size()
	var out: Array = []
	for i in range(_page * ps, mini(all.size(), (_page + 1) * ps)):
		if all[i] is Dictionary:
			out.append(all[i])
	return out


func _find_entry(id: String) -> Dictionary:
	for e_v in _entries():
		if e_v is Dictionary and str((e_v as Dictionary).get("id", "")) == id:
			return e_v
	return {}


func _ensure_selected() -> void:
	if _selected != "" and not _find_entry(_selected).is_empty():
		return
	var pe := _page_entries()
	if not pe.is_empty():
		_selected = str((pe[0] as Dictionary).get("id", ""))
		return
	var all := _entries()
	_selected = str((all[0] as Dictionary).get("id", "")) if not all.is_empty() else ""


func _entry_type(e: Dictionary) -> String:
	var t := str(e.get("type", "item"))
	if t == "weapon" or t == "armor":
		return t
	return "item"


func _def_of(e: Dictionary) -> Dictionary:
	var id := str(e.get("id", ""))
	match _entry_type(e):
		"weapon":
			return GameState.weapon_def(id)
		"armor":
			return GameState.armor_def(id)
		_:
			return GameState.item_def(id)


func _name_of(e: Dictionary) -> String:
	var id := str(e.get("id", ""))
	return Loc.t(_entry_type(e) + "." + id + ".name")


func _price_of(e: Dictionary) -> int:
	if e.has("price"):
		return int(e.get("price", 0))
	var d := _def_of(e)
	return int(d.get("price", 0))


func _weapon_stats_text(d: Dictionary) -> String:
	var atk := int(d.get("atk", 0))
	var rng := "%.2f" % float(d.get("range", 0.0))
	var cd := "%.2f" % float(d.get("cooldown", 0.0))
	if str(d.get("type", "melee")) == "ranged":
		return Loc.tf("ui.backpack.weapon_stats_ranged", {
			"atk": atk,
			"range": rng,
			"cd": cd,
			"mag": int(d.get("magazine", 0)),
			"reload": "%.1f" % float(d.get("reload", 0.0)),
		})
	return Loc.tf("ui.backpack.weapon_stats", {"atk": atk, "range": rng, "cd": cd})


func _armor_stats_text(d: Dictionary) -> String:
	return Loc.tf("shop.armor_stats", {"def": int(d.get("def", 0)), "hp": int(d.get("hp", 0))})


func _sub_of(e: Dictionary, d: Dictionary) -> String:
	match _entry_type(e):
		"weapon":
			return _weapon_stats_text(d)
		"armor":
			return _armor_stats_text(d)
		_:
			var ek := "item." + str(e.get("id", "")) + ".effect"
			return Loc.t(ek) if Loc.has_key(ek) else ""


func _shop_title() -> String:
	if not _custom_shop.is_empty():
		var tk := str(_custom_shop.get("title_key", ""))
		if tk != "":
			var ta_v: Variant = _custom_shop.get("title_args", {})
			var ta: Dictionary = ta_v if ta_v is Dictionary else {}
			return Loc.tf(tk, ta)
		var nk := str(_custom_shop.get("name_key", ""))
		if nk != "":
			return Loc.t(nk)
		return Loc.t("shop.merchant.name")
	return Loc.t("shop.hall.name")


# ---------------------------------------------------------------- 构建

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
	dim.color = Color(0, 0, 0, 0.6)
	dim.position = Vector2.ZERO
	dim.size = Vector2(1280, 720)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	# 书壳
	var cover := Panel.new()
	cover.name = "BookCover"
	cover.position = Vector2(64, 38)
	cover.size = Vector2(1152, 644)
	var csb := UiKit.panel_style(C_COVER, C_COVER_BORDER, 16, 4)
	cover.add_theme_stylebox_override("panel", csb)
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(cover)
	# 书壳内侧金色细线
	var inner := Panel.new()
	inner.position = Vector2(9, 9)
	inner.size = Vector2(1134, 626)
	inner.add_theme_stylebox_override("panel", UiKit.panel_style(Color(0, 0, 0, 0), Color(0.82, 0.66, 0.36, 0.32), 10, 2))
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(inner)

	UiKit.make_label(cover, _shop_title(), Vector2(36, 16), 32, UiKit.C_GOLD, 440)
	UiKit.make_label(cover, Loc.tf("shop.currency", {"n": GameState.currency}), Vector2(740, 24), 23, UiKit.C_GOLD, 270, HORIZONTAL_ALIGNMENT_RIGHT)
	var close_btn := UiKit.make_button(cover, Loc.t("ui.common.close"), Vector2(1026, 14), Vector2(110, 44), 22)
	close_btn.name = "BtnClose"
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		close())

	# 分类页签（最多 4 个：36 + i*204，宽 192 → 到 x=840）
	var cats := _categories()
	for i in cats.size():
		if not (cats[i] is Dictionary):
			continue
		var c: Dictionary = cats[i]
		var cid := str(c.get("id", ""))
		var cname := Loc.t(str(c.get("name_key", "shop.cat.item")))
		var centries: Array = c.get("entries", [])
		var tab := UiKit.make_button(cover, "%s（%d）" % [cname, centries.size()], Vector2(36 + i * 204, 72), Vector2(192, 44), 21, cid == _cat)
		tab.name = "Tab_" + cid
		tab.pressed.connect(func() -> void: _on_tab(cid))

	_page_root = Control.new()
	_page_root.name = "BookPages"
	_page_root.position = Vector2.ZERO
	_page_root.size = Vector2(1152, 644)
	_page_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(_page_root)

	# 书脊
	var spine := ColorRect.new()
	spine.color = Color(0.03, 0.025, 0.05, 0.75)
	spine.position = Vector2(LEFT_PAGE_X + PAGE_W + 4.0, PAGE_TOP - 4.0)
	spine.size = Vector2(RIGHT_PAGE_X - (LEFT_PAGE_X + PAGE_W) - 8.0, PAGE_H + 8.0)
	spine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page_root.add_child(spine)
	var spine_line := ColorRect.new()
	spine_line.color = Color(0.82, 0.66, 0.36, 0.45)
	spine_line.position = Vector2(570.0, PAGE_TOP)
	spine_line.size = Vector2(2.0, PAGE_H)
	spine_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page_root.add_child(spine_line)

	_build_left_page()
	_build_right_page()
	_build_footer(cover)

	# 翻页动画：新页从翻页方向滑入并淡入
	if _flip_dir != 0 and _page_root != null:
		var dir := _flip_dir
		_flip_dir = 0
		_page_root.modulate = Color(1, 1, 1, 0.0)
		_page_root.position.x = 56.0 * float(dir)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(_page_root, "modulate:a", 1.0, 0.16)
		tw.tween_property(_page_root, "position:x", 0.0, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _build_left_page() -> void:
	var page := Panel.new()
	page.name = "LeftPage"
	page.position = Vector2(LEFT_PAGE_X, PAGE_TOP)
	page.size = Vector2(PAGE_W, PAGE_H)
	page.add_theme_stylebox_override("panel", UiKit.panel_style(C_PAGE_L, C_PAGE_BORDER, 10, 2))
	page.mouse_filter = Control.MOUSE_FILTER_STOP
	_page_root.add_child(page)

	var cname := Loc.t(str(_cat_def().get("name_key", "shop.cat.item")))
	UiKit.make_label(page, cname, Vector2(22, 10), 22, UiKit.C_DIM, 300)
	UiKit.make_label(page, Loc.tf("shop.page_fmt", {"p": _page + 1, "n": _page_count()}), Vector2(300, 12), 19, UiKit.C_DIM, 178, HORIZONTAL_ALIGNMENT_RIGHT)
	var sep := ColorRect.new()
	sep.color = Color(0.46, 0.56, 0.82, 0.35)
	sep.position = Vector2(22, 44)
	sep.size = Vector2(456, 2)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(sep)

	var rows := _page_entries()
	if rows.is_empty():
		UiKit.make_label(page, Loc.t("shop.empty"), Vector2(22, 180), 24, UiKit.C_DIM, 456, HORIZONTAL_ALIGNMENT_CENTER)
		return
	for i in rows.size():
		_make_entry_row(page, rows[i] as Dictionary, 54.0 + float(i) * (ROW_H + ROW_GAP))


func _make_entry_row(page: Control, e: Dictionary, y: float) -> void:
	var id := str(e.get("id", ""))
	var etype := _entry_type(e)
	var is_w := etype == "weapon"
	var is_a := etype == "armor"
	var d := _def_of(e)
	var b := UiKit.make_button(page, "", Vector2(22, y), Vector2(456, ROW_H), 22, id == _selected)
	b.name = "Row_" + id
	b.pressed.connect(func() -> void: _on_select(id))
	var ic := TextureRect.new()
	ic.texture = _entry_icon(e, d)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.position = Vector2(12, 14)
	ic.size = Vector2(38, 38)
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ic)
	var nm := UiKit.make_label(b, _name_of(e), Vector2(60, 6), 22, Color(1, 1, 1), 250)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sub := _sub_of(e, d)
	var sub_fs := 15
	if is_w:
		sub_fs = 14
	if is_w and str(d.get("type", "melee")) == "ranged":
		# 左侧列表空间有限：热兵器用紧凑一行（完整属性在右页详情）
		sub = Loc.tf("shop.weapon_row_ranged", {
			"atk": int(d.get("atk", 0)),
			"range": "%.2f" % float(d.get("range", 0.0)),
			"mag": int(d.get("magazine", 0)),
		})
		sub_fs = 14
	var sl := UiKit.make_label(b, sub, Vector2(60, 36), sub_fs, UiKit.C_DIM, 250)
	sl.clip_text = true
	sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var right_text := ""
	var right_col := UiKit.C_GOLD
	if is_w:
		if GameState.owns_weapon(_target, id):
			right_text = Loc.t("shop.owned")
			right_col = Color(0.62, 0.92, 0.7)
		else:
			right_text = Loc.tf("shop.price", {"n": _price_of(e)})
	elif is_a:
		if GameState.owns_armor(_target, id):
			right_text = Loc.t("shop.owned")
			right_col = Color(0.62, 0.92, 0.7)
		else:
			right_text = Loc.tf("shop.price", {"n": _price_of(e)})
	else:
		if GameState.item_count(id) > 0:
			right_text = "×%d  ·  %s" % [GameState.item_count(id), Loc.tf("shop.price", {"n": _price_of(e)})]
		else:
			right_text = Loc.tf("shop.price", {"n": _price_of(e)})
	var rl := UiKit.make_label(b, right_text, Vector2(316, 19), 18, right_col, 126, HORIZONTAL_ALIGNMENT_RIGHT)
	rl.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build_right_page() -> void:
	var page := Panel.new()
	page.name = "RightPage"
	page.position = Vector2(RIGHT_PAGE_X, PAGE_TOP)
	page.size = Vector2(PAGE_W, PAGE_H)
	page.add_theme_stylebox_override("panel", UiKit.panel_style(C_PAGE_R, C_PAGE_BORDER, 10, 2))
	page.mouse_filter = Control.MOUSE_FILTER_STOP
	_page_root.add_child(page)

	var sel := _find_entry(_selected)
	if sel.is_empty():
		UiKit.make_label(page, Loc.t("shop.empty"), Vector2(24, 190), 24, UiKit.C_DIM, 452, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var id := str(sel.get("id", ""))
	var etype := _entry_type(sel)
	var is_w := etype == "weapon"
	var is_a := etype == "armor"
	var is_gear := is_w or is_a
	var d := _def_of(sel)

	# 标题 y12 / 类别 y46
	UiKit.make_label(page, _name_of(sel), Vector2(24, 10), 26, Color(1, 1, 1), 452)
	var kind_text := ""
	if is_w:
		var wtype_a := str(d.get("type", "melee"))
		kind_text = Loc.t("ui.backpack.type.ranged" if wtype_a == "ranged" else "ui.backpack.type.melee")
	elif is_a:
		kind_text = Loc.t("ui.weapons.tab_armor")
	else:
		kind_text = Loc.t("ui.backpack.cat." + str(d.get("category", "consumable")))
	UiKit.make_label(page, kind_text, Vector2(24, 46), 17, UiKit.C_DIM, 452)

	# 描述 y70..148（最多约 3 行）
	var desc := UiKit.make_wrap_label(page, Loc.t(etype + "." + id + ".desc"), Vector2(24, 70), 18, UiKit.C_TEXT, 452, 78)
	desc.name = "DetailDesc"
	var div := ColorRect.new()
	div.color = Color(0.46, 0.56, 0.82, 0.35)
	div.position = Vector2(24, 156)
	div.size = Vector2(452, 2)
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(div)

	# 数值行 y164 / y190
	if is_w:
		var wtype_b := str(d.get("type", "melee"))
		var stats := _weapon_stats_text(d)
		UiKit.make_label(page, stats, Vector2(24, 164), 15 if wtype_b == "ranged" else 19, UiKit.C_GOLD, 452)
		var trait_text := Loc.t("shop.trait.ranged" if wtype_b == "ranged" else "shop.trait.melee")
		UiKit.make_label(page, trait_text, Vector2(24, 190), 15 if wtype_b == "ranged" else 17, UiKit.C_DIM, 452)
	elif is_a:
		UiKit.make_label(page, _armor_stats_text(d), Vector2(24, 164), 20, UiKit.C_GOLD, 452)
		var cur_aid := str(GameState.armor_of(_target))
		var cur_text := Loc.t("ui.weapons.empty_armor")
		if cur_aid != "":
			cur_text = Loc.tf("ui.party.armor_fmt", {"name": Loc.t("armor." + cur_aid + ".name")})
		UiKit.make_label(page, cur_text, Vector2(24, 190), 16, UiKit.C_DIM, 452)
	else:
		var ek := "item." + id + ".effect"
		if Loc.has_key(ek):
			var eff := UiKit.make_label(page, Loc.t(ek), Vector2(24, 164), 18, UiKit.C_GOLD, 452)
			eff.clip_text = true

	# 价格 y216
	UiKit.make_label(page, Loc.tf("shop.price_fmt", {"n": _price_of(sel)}), Vector2(24, 214), 21, UiKit.C_GOLD, 452)

	# 持有 / 已拥有（含是否已装备）y242
	var owned := false
	var equipped := false
	if is_gear:
		if is_w:
			owned = GameState.owns_weapon(_target, id)
			equipped = str(GameState.weapon_of(_target)) == id
		else:
			owned = GameState.owns_armor(_target, id)
			equipped = str(GameState.armor_of(_target)) == id
		if owned:
			var ot := Loc.tf("shop.owned_for_fmt", {"name": Loc.char_name(_target)})
			if equipped:
				ot += " · " + Loc.t("ui.common.equipped")
			UiKit.make_label(page, ot, Vector2(24, 242), 17, Color(0.62, 0.92, 0.7), 452)
	else:
		UiKit.make_label(page, Loc.tf("ui.backpack.count", {"n": GameState.item_count(id)}), Vector2(24, 242), 17, UiKit.C_DIM, 452)

	# 目标选择 y272..310（仅武器 / 防具；v2.3：陆昭 4/1 入队后 5 个目标，收窄避免溢出右页）
	if is_gear:
		UiKit.make_label(page, Loc.t("shop.target_label"), Vector2(20, 277), 17, UiKit.C_DIM, 44)
		var tids := _target_ids()
		var tn := tids.size()
		var tb_x := 64.0
		var tb_step := 104.0
		var tb_w := 100.0
		var tb_fs := 15
		if tn >= 5:
			tb_x = 50.0
			tb_step = 88.0
			tb_w = 84.0
			tb_fs = 13
		for i in tn:
			var tid := str(tids[i])
			var tb := UiKit.make_button(page, Loc.char_name(tid), Vector2(tb_x + float(i) * tb_step, 272.0), Vector2(tb_w, 38.0), tb_fs, tid == _target)
			tb.name = "Btn_Target_" + tid
			tb.clip_text = true
			tb.pressed.connect(func() -> void: _on_target(tid))

	# 操作按钮 y326..372
	if is_gear:
		if equipped:
			UiKit.make_label(page, Loc.t("ui.common.equipped"), Vector2(24, 334), 22, UiKit.C_GOLD, 190, HORIZONTAL_ALIGNMENT_CENTER)
		elif owned:
			var eq := UiKit.make_button(page, Loc.t("ui.common.equip"), Vector2(24, 326), Vector2(190, 46), 22)
			eq.name = "BtnEquip"
			eq.pressed.connect(func() -> void: _on_equip(id))
		else:
			var buy_btn := UiKit.make_button(page, Loc.tf("shop.buy_for_fmt", {"name": Loc.char_name(_target)}), Vector2(24, 326), Vector2(190, 46), 20)
			buy_btn.name = "BtnBuy"
			buy_btn.clip_text = true
			buy_btn.pressed.connect(func() -> void: _on_buy(id, is_w))
	else:
		var buy_item_btn := UiKit.make_button(page, Loc.t("shop.buy"), Vector2(24, 326), Vector2(190, 46), 22)
		buy_item_btn.name = "BtnBuy"
		buy_item_btn.pressed.connect(func() -> void: _on_buy(id, false))

	# 消息 y382..426
	if _msg != "":
		var ml := UiKit.make_wrap_label(page, _msg, Vector2(24, 382), 16, Color(0.55, 0.95, 0.65) if _msg_ok else Color(1.0, 0.55, 0.45), 452, 44)
		ml.name = "MsgLabel"


func _build_footer(cover: Control) -> void:
	var prev := UiKit.make_button(cover, "◀ " + Loc.t("shop.prev_page"), Vector2(36, 570), Vector2(158, 48), 22)
	prev.name = "BtnPrev"
	prev.disabled = _page <= 0
	prev.pressed.connect(func() -> void: _flip(-1))
	var next := UiKit.make_button(cover, Loc.t("shop.next_page") + " ▶", Vector2(958, 570), Vector2(158, 48), 22)
	next.name = "BtnNext"
	next.disabled = _page >= _page_count() - 1
	next.pressed.connect(func() -> void: _flip(1))
	UiKit.make_label(cover, Loc.tf("shop.page_fmt", {"p": _page + 1, "n": _page_count()}), Vector2(426, 582), 22, UiKit.C_GOLD, 300, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.make_label(cover, Loc.t("shop.flip_hint"), Vector2(210, 588), 15, UiKit.C_DIM, 210, HORIZONTAL_ALIGNMENT_RIGHT)
	UiKit.make_label(cover, Loc.t("shop.flip_hint"), Vector2(732, 588), 15, UiKit.C_DIM, 210, HORIZONTAL_ALIGNMENT_LEFT)


func _entry_icon(e: Dictionary, d: Dictionary) -> Texture2D:
	match _entry_type(e):
		"weapon":
			if str(d.get("type", "melee")) == "ranged":
				return UiKit.item_icon_texture("pistol", Color(1.0, 0.86, 0.66))
			return UiKit.item_icon_texture("blade", Color(0.95, 0.9, 0.78))
		"armor":
			return UiKit.item_icon_texture(str(d.get("icon", "bandage")), Color(0.85, 0.92, 1.0))
		_:
			return UiKit.item_icon_texture(str(d.get("icon", "shard")), Color(0.82, 0.9, 1.0))


# ---------------------------------------------------------------- 交互

func _on_tab(cat_id: String) -> void:
	if cat_id == _cat:
		return
	_cat = cat_id
	_page = 0
	_selected = ""
	_msg = ""
	_flip_dir = 0
	_ensure_selected()
	AudioManager.play_sfx("ui_click.ogg", -12.0)
	_rebuild()


func _on_select(id: String) -> void:
	if id == _selected:
		return
	_selected = id
	_msg = ""
	AudioManager.play_sfx("ui_click.ogg", -14.0)
	_rebuild()


func _on_target(tid: String) -> void:
	if tid == _target:
		return
	_target = tid
	_msg = ""
	AudioManager.play_sfx("ui_click.ogg", -13.0)
	_rebuild()


func _flip(delta: int) -> void:
	var np := clampi(_page + delta, 0, _page_count() - 1)
	if np == _page:
		return
	_page = np
	_selected = ""
	_msg = ""
	_ensure_selected()
	_flip_dir = delta
	AudioManager.play_sfx("ui_click.ogg", -13.0)
	_rebuild()


func _on_buy(id: String, is_weapon: bool) -> void:
	var e := _find_entry(id)
	var etype := "item"
	if not e.is_empty():
		etype = _entry_type(e)
	elif is_weapon:
		etype = "weapon"
	if e.is_empty():
		e = {"type": etype, "id": id}
	var price := _price_of(e)
	var res: Dictionary
	match etype:
		"weapon":
			res = GameState.buy_weapon_for(_target, id, price)
		"armor":
			res = GameState.buy_armor_for(_target, id, price)
		_:
			res = GameState.buy_item_at(id, price)
	if bool(res.get("ok", false)):
		_msg = Loc.tf("shop.buy_ok", {"name": Loc.t(etype + "." + id + ".name")})
		_msg_ok = true
		AudioManager.play_sfx("ui_confirm.ogg", -9.0)
	else:
		_msg = Loc.t(str(res.get("reason", "ui.common.error")))
		_msg_ok = false
		AudioManager.play_sfx("ui_error.ogg", -10.0)
	_rebuild()


func _on_equip(id: String) -> void:
	var e := _find_entry(id)
	var etype := _entry_type(e) if not e.is_empty() else "weapon"
	var ok := false
	if etype == "armor":
		ok = GameState.equip_armor_for(_target, id)
	elif etype == "weapon":
		ok = GameState.equip_weapon_for(_target, id)
	if ok:
		_msg = Loc.t("ui.backpack.equipped_msg", {"name": Loc.t(etype + "." + id + ".name")})
		_msg_ok = true
		AudioManager.play_sfx("ui_confirm.ogg", -9.0)
	else:
		_msg = Loc.t("ui.common.error")
		_msg_ok = false
		AudioManager.play_sfx("ui_error.ogg", -10.0)
	_rebuild()


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			close()
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_LEFT, KEY_A]:
			_flip(-1)
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_RIGHT, KEY_D]:
			_flip(1)
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_1, KEY_2, KEY_3, KEY_4]:
			var idx := int(event.keycode - KEY_1)
			var cats := _categories()
			if idx >= 0 and idx < cats.size() and cats[idx] is Dictionary:
				_on_tab(str((cats[idx] as Dictionary).get("id", "")))
				get_viewport().set_input_as_handled()
