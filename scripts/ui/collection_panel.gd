class_name CollectionPanel
extends BasePanel
## v2.4 收藏册（状态面板 → 收藏册；评审条目 11）
## 三个标签页：
##   相册     —— 纪念品照片墙：photo_family / photo_tanabata / photo_festival / plush_bear
##                已获得：像素图标 + 名称 + 一句描述；未获得：灰色？？？ + collect.album_locked
##   临江年鉴 —— data/daily/city_2009.json（254 天）：只显示 date <= 今天 的日期，每行「日期 · 城市一句」，
##                右侧显示该日城市气息与校园一句（取法与 DailyLoopUI.day_intro_lines 一致）；
##                v2.7 追加 SchedulePlan.yearbook_lines（今晚词条 / 今日契合 / 伙伴支线状态 / 固定事件）
##                与合并标签（节日·节气·假期·考试·关键日），点选仍只增量刷新右侧详情。
##   武器架   —— data/weapons.json（15 把）：图标 + 名称 + 已拥有 / 镜中大厅商店有售 / 尚未获得
## 数据全部只读 GameState / 数据表；不修改任何状态。v2.7 起继承 BasePanel。

const C_BOX := Color(0.055, 0.075, 0.13, 0.94)
const C_BOX_BORDER := Color(0.35, 0.45, 0.66, 0.85)
const CITY_PATH := "res://data/daily/city_2009.json"
const TABS := ["album", "yearbook", "weapons"]
const ALBUM_IDS := ["photo_family", "photo_tanabata", "photo_festival", "plush_bear"]
const CONTENT_Y := 162.0
const CONTENT_H := 534.0

var _root: Control = null
var _tab := "album"
var _selected_date := ""
# 临江年鉴（城市气息 254 天）缓存
var _city_loaded := false
var _city_days: Dictionary = {}
var _city_dates: Array = []
# 年鉴列表滚动恢复（重建后回到原位置 / 打开时滚到底部）
var _year_scroll: ScrollContainer = null
var _year_scroll_v := -1.0
var _scroll_pending_bottom := false
var _scroll_retry := 0
# 临江年鉴点选优化：行按钮与右侧详情控件引用（点选只刷新高亮/详情，不整页重建 254 行）
var _year_rows: Dictionary = {}
var _year_detail: Panel = null
var _year_date_label: Label = null
var _year_tag_label: Label = null
var _year_city_label: Label = null
var _year_school_label: Label = null
var _year_schedule_label: Label = null   # v2.7：日程总表附加行（今晚词条 / 今日契合 / 伙伴支线 / 固定事件）


func _on_panel_ready() -> void:
	if not GameState.inventory_changed.is_connected(_on_inventory_changed):
		GameState.inventory_changed.connect(_on_inventory_changed)


func tab_id() -> String:
	return _tab


func selected_date() -> String:
	return _selected_date


## tab 可选（album / yearbook / weapons）；空串保留当前标签页（首次默认 album）
func open(tab: String = "") -> void:
	if tab != "" and TABS.has(tab):
		_tab = tab
	elif not TABS.has(_tab):
		_tab = "album"
	_selected_date = ""
	_scroll_pending_bottom = true
	_scroll_retry = 0
	_year_scroll_v = -1.0
	_show_panel()
	_rebuild()


func open_tab(tab: String) -> void:
	open(tab)


func select_tab(tab: String) -> void:
	if not TABS.has(tab):
		return
	if _tab != tab:
		_tab = tab
		if tab == "yearbook":
			_scroll_pending_bottom = true
			_scroll_retry = 0
	if _open:
		_rebuild()


func select_date(ds: String) -> void:
	var prev_ds := _selected_date
	_selected_date = ds
	if not _open or _tab != "yearbook":
		return
	# 年鉴已构建时只刷新选中行高亮与右侧详情，不整页重建
	var new_btn: Variant = _year_rows.get(ds, null)
	if new_btn is Button and is_instance_valid(new_btn):
		if prev_ds != ds:
			var old_btn: Variant = _year_rows.get(prev_ds, null)
			if old_btn is Button and is_instance_valid(old_btn):
				_set_year_row_selected(old_btn as Button, false)
		_set_year_row_selected(new_btn as Button, true)
		_refresh_year_detail()
		return
	if _year_rows.is_empty() and _year_detail != null:
		# 无解锁日期（列表为空）：没有行可点，保持现状
		return
	_rebuild()


func _on_inventory_changed() -> void:
	if _open:
		_rebuild()


## 测试/外部重置缓存（数据表热更新时用；正常流程无需调用）
func clear_cache() -> void:
	_city_loaded = false
	_city_days = {}
	_city_dates = []


# ---------------------------------------------------------------- 数据读取

func _ensure_city() -> void:
	if _city_loaded:
		return
	_city_loaded = true
	_city_days = {}
	_city_dates = []
	if not FileAccess.file_exists(CITY_PATH):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(CITY_PATH))
	if d is Dictionary:
		var days_v: Variant = (d as Dictionary).get("days", {})
		if days_v is Dictionary:
			var dd: Dictionary = days_v
			_city_days = dd
			for k in dd.keys():
				_city_dates.append(str(k))
			_city_dates.sort()


## 已解锁（<= 今天）的年鉴日期列表（升序）
func _unlocked_dates() -> Array:
	_ensure_city()
	var today := TimeSystem.date_str()
	var out: Array = []
	for dv in _city_dates:
		var ds := str(dv)
		if ds <= today:
			out.append(ds)
	if out.is_empty() and not _city_dates.is_empty():
		out.append(str(_city_dates[0]))
	return out


## 取某天的城市气息 / 校园一句（与 DailyLoopUI._daily_line_at 完全一致：英译 key -> daily.<date>.<field>，缺失回退原文）
func _daily_line_at(ds: String, field: String, info: Dictionary) -> String:
	var key := "daily." + ds + "." + field
	if Loc.has_key(key):
		return Loc.t(key)
	return _daily_speaker(str(info.get("speaker", "")), str(info.get("place", ""))) + "：" + str(info.get("text", ""))


func _daily_speaker(spk: String, place: String) -> String:
	var s := spk
	if place != "":
		s += "（%s）" % place
	return s


func _city_line(ds: String) -> String:
	_ensure_city()
	var info: Dictionary = _city_days.get(ds, {})
	if not (info.get("city") is Dictionary):
		return ""
	var city: Dictionary = info.get("city", {})
	if city.is_empty():
		return ""
	return _daily_line_at(ds, "city", city)


func _orig_line(ds: String) -> String:
	_ensure_city()
	var info: Dictionary = _city_days.get(ds, {})
	if not (info.get("orig") is Dictionary):
		return ""
	var orig: Dictionary = info.get("orig", {})
	if orig.is_empty():
		return ""
	return _daily_line_at(ds, "orig", orig)


## 大厅商店有售的武器 id 集合（data/shops.json hall_shop → categories[].entries[type=weapon]）
func _shop_weapons() -> Dictionary:
	var out := {}
	var shop := GameState.shop_def("hall_shop")
	var cats_v: Variant = shop.get("categories", [])
	if not (cats_v is Array):
		return out
	for cat_v in cats_v:
		if not (cat_v is Dictionary):
			continue
		var entries_v: Variant = (cat_v as Dictionary).get("entries", [])
		if not (entries_v is Array):
			continue
		for e_v in entries_v:
			if e_v is Dictionary and str((e_v as Dictionary).get("type", "")) == "weapon":
				out[str((e_v as Dictionary).get("id", ""))] = true
	return out


func _weekday_text(ds: String) -> String:
	var wd := TimeSystem._weekday_of(ds)
	return Loc.t("date.weekday.%d" % wd)


# ---------------------------------------------------------------- 界面

func _rebuild() -> void:
	if _root != null:
		_root.queue_free()
	_year_scroll = null
	_year_rows = {}
	_year_detail = null
	_year_date_label = null
	_year_tag_label = null
	_year_city_label = null
	_year_school_label = null
	_year_schedule_label = null
	_root = Control.new()
	_root.name = "CollectionRoot"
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

	# 顶部标题栏
	var header := UiKit.make_panel(_root, Vector2(36, 16), Vector2(1208, 84), C_BOX, C_BOX_BORDER)
	header.name = "HeaderPanel"
	UiKit.make_label(_root, Loc.t("ui.hub.collection"), Vector2(60, 30), 38, Color(1, 1, 1), 360)
	var back := UiKit.make_button(_root, Loc.t("ui.common.back"), Vector2(1112, 30), Vector2(118, 52), 26)
	back.name = "BtnBack"
	back.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		close())

	# 三个标签页（样式同商店分类页签）
	for i in TABS.size():
		var tid := str(TABS[i])
		var tab := UiKit.make_button(_root, Loc.t("collect.tab_" + tid), Vector2(36 + i * 204, 108), Vector2(192, 44), 21, tid == _tab)
		tab.name = "Tab_" + tid
		tab.pressed.connect(func() -> void: _on_tab_pressed(tid))

	match _tab:
		"yearbook":
			_build_yearbook()
		"weapons":
			_build_weapons()
		_:
			_build_album()

	if _tab == "album":
		# 顶部进度（已收集 n/4）
		var owned_n := 0
		for id_v in ALBUM_IDS:
			if GameState.has_item(str(id_v)):
				owned_n += 1
		var prog := UiKit.make_label(_root, Loc.tf("collect.album_progress_fmt", {"n": owned_n, "total": ALBUM_IDS.size()}), Vector2(430, 42), 22, UiKit.C_GOLD, 420)
		prog.name = "ProgressLabel"
	elif _tab == "yearbook":
		var unlocked := _unlocked_dates()
		var prog2 := UiKit.make_label(_root, Loc.tf("collect.yearbook_fmt", {"n": unlocked.size()}), Vector2(430, 42), 22, UiKit.C_GOLD, 420)
		prog2.name = "ProgressLabel"
	else:
		var ids_all: Array = GameState.weapon_ids()
		var owned_w := 0
		for wid_v in ids_all:
			if GameState.own_weapon(str(wid_v)):
				owned_w += 1
		var prog3 := UiKit.make_label(_root, Loc.tf("collect.weapons_fmt", {"n": owned_w, "total": ids_all.size()}), Vector2(430, 42), 22, UiKit.C_GOLD, 420)
		prog3.name = "ProgressLabel"


func _on_tab_pressed(tab_id: String) -> void:
	if _tab == tab_id:
		return
	_tab = tab_id
	if _tab == "yearbook":
		_scroll_pending_bottom = true
		_scroll_retry = 0
	AudioManager.play_sfx("ui_click.ogg", -12.0)
	_rebuild()


# ---------------------------------------------------------------- 相册

func _build_album() -> void:
	var card_w := 596.0
	var card_h := 259.0
	var gap := 16.0
	for i in ALBUM_IDS.size():
		var id := str(ALBUM_IDS[i])
		var col := i % 2
		var row := int(i / 2.0)
		var pos := Vector2(36.0 + float(col) * (card_w + gap), CONTENT_Y + float(row) * (card_h + gap))
		var owned := GameState.has_item(id)
		var d := GameState.item_def(id)
		var icon_id := str(d.get("icon", "photo"))
		var accent := Color(0.4, 0.44, 0.54, 0.8)
		if owned:
			accent = Color(0.98, 0.66, 0.34, 0.95) if icon_id == "bear" else Color(0.86, 0.74, 0.44, 0.95)
		var card := UiKit.make_panel(_root, pos, Vector2(card_w, card_h), Color(0.06, 0.08, 0.14, 0.94), accent)
		card.name = "AlbumCard_" + id
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		var strip := ColorRect.new()
		strip.color = accent
		strip.position = Vector2(2, 2)
		strip.size = Vector2(card_w - 4, 6)
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(strip)
		# 图标（已获得：亮色像素图标；未获得：灰色？）
		if owned:
			var tr := TextureRect.new()
			tr.name = "AlbumIcon_" + id
			tr.texture = UiKit.item_icon_texture(icon_id, Color(0.96, 0.92, 0.82) if icon_id != "bear" else Color(0.98, 0.72, 0.4))
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.position = Vector2(30, 40)
			tr.size = Vector2(92, 92)
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(tr)
			var nm := UiKit.make_label(card, Loc.t("item." + id + ".name"), Vector2(144, 38), 32, Color(1, 1, 1), 428)
			nm.name = "AlbumName_" + id
			var badge := UiKit.make_label(card, Loc.t("collect.album_owned"), Vector2(144, 82), 18, Color(0.98, 0.86, 0.6), 428)
			badge.name = "AlbumOwned_" + id
			var desc := UiKit.make_wrap_label(card, Loc.t("item." + id + ".desc"), Vector2(30, 150), 23, UiKit.C_TEXT, 536, 92)
			desc.name = "AlbumDesc_" + id
		else:
			var q := UiKit.make_label(card, "？", Vector2(30, 28), 76, Color(0.46, 0.5, 0.62), 92, HORIZONTAL_ALIGNMENT_CENTER)
			q.name = "AlbumLockedIcon_" + id
			var nm2 := UiKit.make_label(card, "？？？", Vector2(144, 42), 32, Color(0.56, 0.62, 0.76), 428)
			nm2.name = "AlbumName_" + id
			var locked := UiKit.make_wrap_label(card, Loc.t("collect.album_locked"), Vector2(30, 150), 23, Color(0.58, 0.64, 0.78), 536, 92)
			locked.name = "AlbumDesc_" + id


# ---------------------------------------------------------------- 临江年鉴

func _build_yearbook() -> void:
	_year_rows = {}
	_year_detail = null
	_year_date_label = null
	_year_tag_label = null
	_year_city_label = null
	_year_school_label = null
	_year_schedule_label = null
	var unlocked := _unlocked_dates()
	if _selected_date == "" or not unlocked.has(_selected_date):
		_selected_date = str(unlocked[unlocked.size() - 1]) if not unlocked.is_empty() else ""

	# 左侧：可滚动日期列表（v2.7：宽度 700→640，给右侧日程详情留出空间）
	var list_panel := UiKit.make_panel(_root, Vector2(36, CONTENT_Y), Vector2(640, CONTENT_H), C_BOX, C_BOX_BORDER)
	list_panel.name = "YearbookListPanel"
	var scroll := ScrollContainer.new()
	scroll.name = "YearScroll"
	scroll.position = Vector2(14, 14)
	scroll.size = Vector2(612, 506)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.scroll_deadzone = 10
	scroll.add_theme_stylebox_override("panel", UiKit.panel_style(Color(0.04, 0.055, 0.10, 0.6), Color(0.28, 0.36, 0.54, 0.7), 10, 2))
	list_panel.add_child(scroll)
	_year_scroll = scroll
	var vbox := VBoxContainer.new()
	vbox.name = "YearList"
	vbox.custom_minimum_size = Vector2(580, 0)
	vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(vbox)
	for dv in unlocked:
		var ds := str(dv)
		var cl := _city_line(ds)
		var label := ds if cl == "" else "%s · %s" % [ds, cl]
		var b := UiKit.make_button(vbox, label, Vector2.ZERO, Vector2(580, 54), 19, ds == _selected_date)
		b.name = "YearRow_" + ds
		b.custom_minimum_size = Vector2(580, 54)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if ds != _selected_date:
			b.add_theme_color_override("font_color", Color(0.84, 0.88, 0.98))
		b.pressed.connect(func() -> void: _on_year_row_pressed(ds))
		_year_rows[ds] = b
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

	# 右侧：选中日期详情（v2.7：宽 492→552；下方新增日程总表附加行）
	var detail := UiKit.make_panel(_root, Vector2(692, CONTENT_Y), Vector2(552, CONTENT_H), C_BOX, C_BOX_BORDER)
	detail.name = "YearbookDetailPanel"
	_year_detail = detail
	var ds2 := _selected_date
	if ds2 == "":
		UiKit.make_wrap_label(detail, Loc.t("collect.yearbook_empty"), Vector2(24, 200), 24, UiKit.C_DIM, 504, 120, HORIZONTAL_ALIGNMENT_CENTER)
		return
	# v2.7：中英长文本自适应布局（英文城市气息最长 160 字符约 4–5 行 ×30px；原有拥挤行距会与下方标题重叠）
	var date_l := UiKit.make_label(detail, "%s　%s" % [ds2, _weekday_text(ds2)], Vector2(24, 10), 30, Color(1, 1, 1), 504)
	date_l.name = "YearDetailDate"
	_year_date_label = date_l
	var tag := _year_tag_text(ds2)
	var tag_l := UiKit.make_label(detail, tag, Vector2(24, 52), 18, _year_tag_color(ds2), 504)
	tag_l.name = "YearDetailTag"
	tag_l.clip_text = true
	tag_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_year_tag_label = tag_l
	var div := ColorRect.new()
	div.color = Color(0.32, 0.42, 0.62, 0.6)
	div.position = Vector2(24, 82)
	div.size = Vector2(504, 2)
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail.add_child(div)
	UiKit.make_label(detail, Loc.t("ui.daily.city"), Vector2(24, 88), 20, UiKit.C_DIM, 504)
	var city_l := UiKit.make_wrap_label(detail, _city_line(ds2), Vector2(24, 110), 21, Color(0.9, 0.88, 0.78), 504, 156)
	city_l.name = "YearDetailCity"
	_year_city_label = city_l
	UiKit.make_label(detail, Loc.t("ui.daily.school"), Vector2(24, 262), 20, UiKit.C_DIM, 504)
	var orig_l := UiKit.make_wrap_label(detail, _orig_line(ds2), Vector2(24, 284), 21, Color(0.84, 0.9, 1.0), 504, 126)
	orig_l.name = "YearDetailSchool"
	_year_school_label = orig_l
	var sched_l := UiKit.make_wrap_label(detail, _schedule_text(ds2), Vector2(24, 408), 16, Color(0.8, 0.9, 1.0), 504, 122)
	sched_l.name = "YearDetailSchedule"
	sched_l.add_theme_constant_override("line_spacing", 1)
	_year_schedule_label = sched_l

	# 恢复/定位滚动位置（重建后延迟一帧）
	_apply_year_scroll.call_deferred()


func _on_year_row_pressed(ds: String) -> void:
	if _year_scroll != null and is_instance_valid(_year_scroll):
		_year_scroll_v = float(_year_scroll.scroll_vertical)
	_scroll_pending_bottom = false
	_scroll_retry = 0
	var prev_ds := _selected_date
	_selected_date = ds
	if prev_ds != ds:
		var old_btn: Variant = _year_rows.get(prev_ds, null)
		if old_btn is Button and is_instance_valid(old_btn):
			_set_year_row_selected(old_btn as Button, false)
		var new_btn: Variant = _year_rows.get(ds, null)
		if new_btn is Button and is_instance_valid(new_btn):
			_set_year_row_selected(new_btn as Button, true)
	_refresh_year_detail()
	AudioManager.play_sfx("ui_click.ogg", -12.0)


## 行按钮选中/未选中外观（与 UiKit.make_button / _build_yearbook 初始样式一致）
func _set_year_row_selected(b: Button, selected: bool) -> void:
	if b == null or not is_instance_valid(b):
		return
	UiKit.style_button(b, 19, selected)
	if not selected:
		b.add_theme_color_override("font_color", Color(0.84, 0.88, 0.98))


## 只刷新右侧详情文本（不重建节点）：日期/星期、合并 tag、城市气息、校园一句、日程总表附加行
func _refresh_year_detail() -> void:
	if _year_detail == null or not is_instance_valid(_year_detail):
		return
	var ds := _selected_date
	if ds == "":
		return
	if _year_date_label != null and is_instance_valid(_year_date_label):
		_year_date_label.text = "%s　%s" % [ds, _weekday_text(ds)]
	if _year_tag_label != null and is_instance_valid(_year_tag_label):
		_year_tag_label.text = _year_tag_text(ds)
		_year_tag_label.add_theme_color_override("font_color", _year_tag_color(ds))
	if _year_city_label != null and is_instance_valid(_year_city_label):
		_year_city_label.text = _city_line(ds)
	if _year_school_label != null and is_instance_valid(_year_school_label):
		_year_school_label.text = _orig_line(ds)
	if _year_schedule_label != null and is_instance_valid(_year_schedule_label):
		_year_schedule_label.text = _schedule_text(ds)


## v2.7：年鉴顶部合并标签（节日/节气/假期/暑假/考试/关键日标题/关键日）
func _year_tag_text(ds: String) -> String:
	return SchedulePlan.day_tag_text(ds)


## v2.7：关键日/考试标签用亮金色，其余沿用金色
func _year_tag_color(ds: String) -> Color:
	var p := SchedulePlan.day_plan(ds)
	if bool(p.get("is_key_day", false)) or str(p.get("exam_kind", "")) != "":
		return Color(1.0, 0.8, 0.36)
	return UiKit.C_GOLD


## v2.7：年鉴详情附加行（今晚词条 / 今日契合 / 伙伴支线状态 / 固定事件）
func _schedule_text(ds: String) -> String:
	var lines: Array = SchedulePlan.yearbook_lines(ds)
	var out := ""
	for i in lines.size():
		if i > 0:
			out += "\n"
		out += str(lines[i])
	return out


## 重建后延迟一帧恢复/定位滚动位置；打开年鉴时滚到底部（今天）
func _apply_year_scroll() -> void:
	if _year_scroll == null or not is_instance_valid(_year_scroll):
		return
	if _scroll_pending_bottom:
		_year_scroll.scroll_vertical = 99999
		_scroll_retry += 1
		if _year_scroll.scroll_vertical < 1 and _scroll_retry <= 4:
			_apply_year_scroll.call_deferred()
		else:
			_scroll_pending_bottom = false
			_scroll_retry = 0
	elif _year_scroll_v >= 0.0:
		_year_scroll.scroll_vertical = int(_year_scroll_v)


# ---------------------------------------------------------------- 武器架

func _weapon_icon(id: String) -> Texture2D:
	var d := GameState.weapon_def(id)
	if str(d.get("type", "melee")) == "ranged":
		return UiKit.item_icon_texture("pistol", Color(0.98, 0.86, 0.66))
	return UiKit.item_icon_texture("blade", Color(0.95, 0.9, 0.78))


func _build_weapons() -> void:
	var panel := UiKit.make_panel(_root, Vector2(36, CONTENT_Y), Vector2(1208, CONTENT_H), C_BOX, C_BOX_BORDER)
	panel.name = "WeaponRackPanel"
	UiKit.make_label(panel, Loc.t("collect.tab_weapons"), Vector2(22, 10), 22, UiKit.C_GOLD, 400)
	var ids: Array = GameState.weapon_ids()
	var shop_set := _shop_weapons()
	var col_w := 582.0
	var cell_h := 54.0
	var gap_x := 12.0
	var gap_y := 6.0
	var top := 44.0
	for i in ids.size():
		var id := str(ids[i])
		var col := i % 2
		var row := int(i / 2.0)
		var owned := GameState.own_weapon(id)
		var in_shop := shop_set.has(id)
		var border := Color(0.28, 0.34, 0.48, 0.6)
		var status_key := "collect.weapon_missing"
		var status_col := Color(0.62, 0.62, 0.7)
		if owned:
			border = Color(0.82, 0.7, 0.4, 0.7)
			status_key = "collect.weapon_owned"
			status_col = Color(0.55, 0.95, 0.65)
		elif in_shop:
			status_key = "collect.weapon_shop"
			status_col = Color(0.72, 0.84, 1.0)
		var cell := UiKit.make_panel(panel, Vector2(18.0 + float(col) * (col_w + gap_x), top + float(row) * (cell_h + gap_y)), Vector2(col_w, cell_h), Color(0.05, 0.07, 0.125, 0.9), border)
		cell.name = "WeaponRow_" + id
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		var tr := TextureRect.new()
		tr.name = "WeaponIcon_" + id
		tr.texture = _weapon_icon(id)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.position = Vector2(10, 7)
		tr.size = Vector2(40, 40)
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.modulate = Color(1, 1, 1, 1.0) if owned else Color(1, 1, 1, 0.62)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(tr)
		var nm := UiKit.make_label(cell, Loc.t("weapon." + id + ".name"), Vector2(60, 4), 22, Color(1, 1, 1) if owned else Color(0.7, 0.76, 0.88), 420)
		nm.name = "WeaponName_" + id
		var st := UiKit.make_label(cell, Loc.t(status_key), Vector2(60, 30), 16, status_col, 500)
		st.name = "WeaponStatus_" + id
