class_name DebugMenu
extends Control
## 调试菜单（主菜单左上 debug 与游戏内设置「调试」共用同一套界面与功能）：
##  - 章节直达（0..5，与主菜单/章节选择一致）
##  - 跳到星期六 / 跳到星期日（下一个周六/周日，方便测试周末）
##  - 传送到场景…（分类页 → 可滚动目的地列表：城镇/校园/家与日常/主线/剧情地图，含广场等全部地图）
##  - 无限金钱 / 无限血量 / 解除 20 层爬塔上限（写入 Settings 并即时生效；开始新游戏/读档后仍生效）
##  - 游戏内（in_game=true）额外显示：跳过当前日期（明天 +1 / 后天 +2）、跳转到指定楼层…、好感度拉满…（好感度页可逐个/全部设为 100）与当前日期
## 由父级（TitleMenu / SettingsPanel）把它挂到自己的全屏根节点上。

signal chapter_requested(idx: int)
signal jump_saturday_requested
signal jump_sunday_requested
signal skip_days_requested(days: int)
signal cheat_toggled(kind: String, on: bool)
signal teleport_requested(stage_id: String)
signal floor_up_requested
signal floor_down_requested
signal floor_jump_requested
signal closed

const VIEW_W := 1280.0
const VIEW_H := 720.0
const PANEL_POS := Vector2(24.0, 84.0)
const PANEL_W := 640.0
const BTN_W := 296.0
const BTN_H := 42.0
const ROW_STEP := 48.0
const FIRST_ROW_Y := 50.0
const CLOSE_H := 46.0
const CHAPTERS := [
	["ui.title.ch0", 0],
	["ui.title.ch1", 1],
	["ui.title.ch2", 2],
	["ui.title.ch3", 3],
	["ui.title.ch4", 4],
	["ui.title.ch5", 5],
]
## 调试传送目的地（分类 → stage_id 列表；全部走 main._debug_jump 的统一入口）
const TP_GROUPS := [
	{"id": "town", "items": ["town_plaza", "town_supermarket", "town_park", "school_walk", "town"]},
	{"id": "school", "items": [
		"school", "class_sit", "day1_class", "evening_study", "clean", "class_explore",
		"club_explore", "clubroom", "club_corridor", "campus",
		"zone_southmost", "zone_south", "zone_mid", "zone_office", "zone_north",
		"zone_east_upper", "zone_east_lower", "zone_clubs", "zone_garden",
	]},
	{"id": "home", "items": [
		"home", "home_night", "stealth", "daily_night", "daily_hall",
		"daily_party", "daily_stealth", "daily_ride", "daily_class",
	]},
	{"id": "main", "items": [
		"lab_entrance", "lab_corridor", "lab_room", "lab_accident", "corridor", "ride", "arena",
		"hall", "hall_lobby", "floor1", "dungeon", "dungeon_15", "dungeon_200", "end",
	]},
	{"id": "story", "items": [
		"car", "old_school", "old_school_basement", "hospital", "river_park",
		"graveyard", "qingshi_du", "repair_shop", "auditorium", "school_gate",
		"school_office", "street_shop", "mirror_lake",
	]},
]

var in_game := false
var in_dungeon := false      # 游戏内且当前在镜界地牢（显示快速升/下一层楼）
var dungeon_floor := 1
var _panel: Panel = null
var _date_label: Label = null
var _money_btn: Button = null
var _hp_btn: Button = null
var _no_floor_btn: Button = null
var _page := "main"       # main / tp_cat / tp_list / affection
var _tp_cat := ""


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(VIEW_W, VIEW_H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()


## 作弊开关变化 / 日期变化后重建面板（保持同一个 DebugMenu 节点与当前页）
func refresh() -> void:
	_build()


## 调试截图用：直接打开某个分类的传送列表页
func open_tp_category(cat_id: String) -> void:
	for g in TP_GROUPS:
		if str((g as Dictionary).get("id", "")) == cat_id:
			_tp_cat = cat_id
			_page = "tp_list"
			_build()
			return


## 调试截图/自检用：直接打开「好感度拉满」页
func open_affection() -> void:
	_page = "affection"
	_build()


func _build() -> void:
	if _panel != null and is_instance_valid(_panel):
		# 先移出树再释放，避免新旧面板同名导致新面板被自动改名为 DebugPanel2
		if _panel.get_parent() == self:
			remove_child(_panel)
		_panel.queue_free()
	_panel = null
	_date_label = null
	_money_btn = null
	_hp_btn = null
	_no_floor_btn = null
	match _page:
		"tp_cat":
			_build_tp_cat()
		"tp_list":
			_build_tp_list()
		"affection":
			_build_affection()
		_:
			_build_main()


func _build_main() -> void:
	# 行数：章节 3 行 + 周末/传送 2 行 + 作弊 2 行 = 7 行（无游戏内按钮时）
	# 游戏内额外 2 行：跳过日期 1 行 + 跳楼层/好感度 1 行；镜界地牢内再额外 1 行升/下一层楼 → 最多 10 行
	var total_rows := 7
	if in_game:
		total_rows += 2
	if in_game and in_dungeon:
		total_rows += 1
	var close_y := FIRST_ROW_Y + float(total_rows - 1) * ROW_STEP + BTN_H + 16.0
	var panel_h := close_y + CLOSE_H + 16.0
	_panel = UiKit.make_panel(self, PANEL_POS, Vector2(PANEL_W, panel_h), Color(0.04, 0.055, 0.10, 0.985), Color(0.55, 0.68, 0.92, 0.95))
	_panel.name = "DebugPanel"
	UiKit.make_label(_panel, Loc.t("ui.debug.hint"), Vector2(20.0, 14.0), 19, UiKit.C_DIM, 600)

	# ---- 章节直达（2 列 × 3 行）----
	for i in CHAPTERS.size():
		var col := i % 2
		var row := i / 2
		var key := str(CHAPTERS[i][0])
		var idx := int(CHAPTERS[i][1])
		var b := _menu_button_in(_panel, Loc.t(key), _row_pos(row, col), Vector2(BTN_W, BTN_H), 18)
		b.name = "Btn_Chapter%d" % idx
		b.clip_text = true
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_confirm.ogg", -8.0)
			chapter_requested.emit(idx))

	# ---- 周末跳转 ----
	var row_i := 3
	var sat := _menu_button_in(_panel, Loc.t("ui.debug.jump_saturday"), _row_pos(row_i, 0), Vector2(BTN_W, BTN_H), 18)
	sat.name = "Btn_Saturday"
	sat.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_confirm.ogg", -8.0)
		jump_saturday_requested.emit())
	var sun := _menu_button_in(_panel, Loc.t("ui.debug.jump_sunday"), _row_pos(row_i, 1), Vector2(BTN_W, BTN_H), 18)
	sun.name = "Btn_Sunday"
	sun.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_confirm.ogg", -8.0)
		jump_sunday_requested.emit())
	row_i += 1

	# ---- 传送到场景（分类页：广场 / 全部地图）----
	var tp := _menu_button_in(_panel, Loc.t("ui.debug.teleport"), _row_pos(row_i, 0), Vector2(BTN_W * 2.0 + 10.0, BTN_H), 18)
	tp.name = "Btn_Teleport"
	tp.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		_page = "tp_cat"
		_build())
	row_i += 1

	# ---- 游戏内：跳过当前日期（明天 / 后天）----
	if in_game:
		var sk1 := _menu_button_in(_panel, Loc.t("ui.debug.skip_day_1"), _row_pos(row_i, 0), Vector2(BTN_W, BTN_H), 18)
		sk1.name = "Btn_Skip1"
		sk1.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_confirm.ogg", -8.0)
			skip_days_requested.emit(1))
		var sk2 := _menu_button_in(_panel, Loc.t("ui.debug.skip_day_2"), _row_pos(row_i, 1), Vector2(BTN_W, BTN_H), 18)
		sk2.name = "Btn_Skip2"
		sk2.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_confirm.ogg", -8.0)
			skip_days_requested.emit(2))
		row_i += 1

	# ---- 游戏内：跳转到指定楼层 / 好感度拉满 ----
	if in_game:
		var fj := _menu_button_in(_panel, Loc.t("ui.debug.floor_jump"), _row_pos(row_i, 0), Vector2(BTN_W, BTN_H), 18)
		fj.name = "Btn_FloorJump"
		fj.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click.ogg", -9.0)
			floor_jump_requested.emit())
		var aff := _menu_button_in(_panel, Loc.t("ui.debug.affection"), _row_pos(row_i, 1), Vector2(BTN_W, BTN_H), 18)
		aff.name = "Btn_Affection"
		aff.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click.ogg", -9.0)
			_page = "affection"
			_build())
		row_i += 1

	# ---- 镜界地牢内：快速升一层楼 / 快速下一层楼 ----
	if in_game and in_dungeon:
		var fup := _menu_button_in(_panel, Loc.t("ui.debug.floor_up"), _row_pos(row_i, 0), Vector2(BTN_W, BTN_H), 18)
		fup.name = "Btn_FloorUp"
		fup.disabled = dungeon_floor >= 200
		fup.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_confirm.ogg", -8.0)
			floor_up_requested.emit())
		var fdn := _menu_button_in(_panel, Loc.t("ui.debug.floor_down"), _row_pos(row_i, 1), Vector2(BTN_W, BTN_H), 18)
		fdn.name = "Btn_FloorDown"
		fdn.disabled = dungeon_floor <= 1
		fdn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_confirm.ogg", -8.0)
			floor_down_requested.emit())
		row_i += 1

	# ---- 作弊开关（第 1 行：金钱 / 血量；第 2 行：解除 20 层爬塔上限）----
	var money_on := bool(Settings.debug_infinite_money)
	var hp_on := bool(Settings.debug_infinite_hp)
	_money_btn = _menu_button_in(_panel, _toggle_text("ui.debug.infinite_money", money_on), _row_pos(row_i, 0), Vector2(BTN_W, BTN_H), 18, money_on)
	_money_btn.name = "Btn_Money"
	_money_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -10.0)
		cheat_toggled.emit("money", not bool(Settings.debug_infinite_money)))
	_hp_btn = _menu_button_in(_panel, _toggle_text("ui.debug.infinite_hp", hp_on), _row_pos(row_i, 1), Vector2(BTN_W, BTN_H), 18, hp_on)
	_hp_btn.name = "Btn_Hp"
	_hp_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -10.0)
		cheat_toggled.emit("hp", not bool(Settings.debug_infinite_hp)))
	row_i += 1
	var floor_limit_on := bool(Settings.debug_no_floor_limit)
	_no_floor_btn = _menu_button_in(_panel, _toggle_text("ui.debug.no_floor_limit", floor_limit_on), _row_pos(row_i, 0), Vector2(BTN_W * 2.0 + 10.0, BTN_H), 18, floor_limit_on)
	_no_floor_btn.name = "Btn_NoFloorLimit"
	_no_floor_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -10.0)
		cheat_toggled.emit("floor_limit", not bool(Settings.debug_no_floor_limit)))

	# ---- 关闭 + 当前日期（游戏内）----
	var close_b := _menu_button_in(_panel, Loc.t("ui.common.close"), Vector2(PANEL_W - 20.0 - 140.0, close_y), Vector2(140.0, CLOSE_H), 21, false, false)
	close_b.name = "Btn_Close"
	close_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -12.0)
		closed.emit())
	if in_game:
		var date_txt := Loc.tf("ui.debug.current_date_fmt", {"date": TimeSystem.time_text()})
		var date_fs := 18
		if in_dungeon:
			# 地牢内加层数时缩短并略缩字号，避免和右下角「关闭」按钮重叠
			date_txt = Loc.tf("ui.debug.dungeon_floor_fmt", {"n": dungeon_floor}) + "  ·  " + TimeSystem.time_text()
			date_fs = 16
		if Loc.has_key("ui.debug.climb_fmt") and GameState.has_method("climb_today"):
			var climbed := int(GameState.climb_today())
			if climbed > 0:
				date_txt += "  ·  " + Loc.tf("ui.debug.climb_fmt", {"n": climbed})
				date_fs = mini(date_fs, 14)
		_date_label = UiKit.make_label(_panel, date_txt, Vector2(20.0, close_y + 10.0), date_fs, UiKit.C_GOLD, 440)
		_date_label.name = "DebugDate"
		_date_label.clip_text = true


func _build_tp_cat() -> void:
	var close_y := FIRST_ROW_Y + 2.0 * ROW_STEP + BTN_H + 16.0
	var panel_h := close_y + CLOSE_H + 16.0
	_panel = UiKit.make_panel(self, PANEL_POS, Vector2(PANEL_W, panel_h), Color(0.04, 0.055, 0.10, 0.985), Color(0.55, 0.68, 0.92, 0.95))
	_panel.name = "DebugPanel"
	UiKit.make_label(_panel, Loc.t("ui.debug.tp.title"), Vector2(20.0, 14.0), 19, UiKit.C_DIM, 600)
	for i in TP_GROUPS.size():
		var g: Dictionary = TP_GROUPS[i]
		var gid := str(g.get("id", ""))
		var col := i % 2
		var row := i / 2
		var b := _menu_button_in(_panel, Loc.t("ui.debug.tp.cat." + gid), _row_pos(row, col), Vector2(BTN_W, BTN_H), 19)
		b.name = "Btn_TpCat_" + gid
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click.ogg", -9.0)
			_tp_cat = gid
			_page = "tp_list"
			_build())
	var back_b := _menu_button_in(_panel, Loc.t("ui.debug.tp.back"), Vector2(20.0, close_y), Vector2(140.0, 46.0), 21, false, false)
	back_b.name = "Btn_TpBack"
	back_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -12.0)
		_page = "main"
		_build())
	var close_b := _menu_button_in(_panel, Loc.t("ui.common.close"), Vector2(PANEL_W - 20.0 - 140.0, close_y), Vector2(140.0, 46.0), 21, false, false)
	close_b.name = "Btn_Close"
	close_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -12.0)
		closed.emit())


func _build_tp_list() -> void:
	var panel_h := 602.0
	_panel = UiKit.make_panel(self, PANEL_POS, Vector2(PANEL_W, panel_h), Color(0.04, 0.055, 0.10, 0.985), Color(0.55, 0.68, 0.92, 0.95))
	_panel.name = "DebugPanel"
	var cat_label := Loc.t("ui.debug.tp.cat." + _tp_cat) if _tp_cat != "" else ""
	var hint_txt := Loc.t("ui.debug.tp.title") + ("  ·  " + cat_label if cat_label != "" else "")
	UiKit.make_label(_panel, hint_txt, Vector2(20.0, 14.0), 19, UiKit.C_DIM, 600)

	var scroll := ScrollContainer.new()
	scroll.name = "TpScroll"
	scroll.position = Vector2(20.0, 46.0)
	scroll.size = Vector2(602.0, 480.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_panel.add_child(scroll)

	var grid := GridContainer.new()
	grid.name = "TpGrid"
	grid.columns = 2
	grid.custom_minimum_size = Vector2(578.0, 0.0)
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)

	var items: Array = []
	for gv in TP_GROUPS:
		var g: Dictionary = gv
		if str(g.get("id", "")) == _tp_cat:
			items = g.get("items", [])
			break
	for id_v in items:
		var sid := str(id_v)
		var b := _menu_button_in(grid, Loc.t("ui.debug.tp." + sid), Vector2.ZERO, Vector2(284.0, 54.0), 16)
		b.name = "Btn_Tp_" + sid
		b.custom_minimum_size = Vector2(284.0, 54.0)
		b.clip_text = true
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_confirm.ogg", -8.0)
			teleport_requested.emit(sid))

	var back_b := _menu_button_in(_panel, Loc.t("ui.debug.tp.back"), Vector2(20.0, 540.0), Vector2(140.0, 46.0), 21, false, false)
	back_b.name = "Btn_TpBack"
	back_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -12.0)
		_page = "tp_cat"
		_build())
	var close_b := _menu_button_in(_panel, Loc.t("ui.common.close"), Vector2(PANEL_W - 20.0 - 140.0, 540.0), Vector2(140.0, 46.0), 21, false, false)
	close_b.name = "Btn_Close"
	close_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -12.0)
		closed.emit())


## 好感度拉满页：列出全部好感目标，点击某个角色设为 100（立即刷新显示），或一键全部拉满
func _build_affection() -> void:
	var close_y := 382.0
	var panel_h := close_y + CLOSE_H + 16.0
	_panel = UiKit.make_panel(self, PANEL_POS, Vector2(PANEL_W, panel_h), Color(0.04, 0.055, 0.10, 0.985), Color(0.55, 0.68, 0.92, 0.95))
	_panel.name = "DebugPanel"
	var title_l := UiKit.make_label(_panel, Loc.t("ui.debug.aff.title"), Vector2(20.0, 10.0), 22, UiKit.C_TEXT, 400.0)
	title_l.name = "AffTitle"
	var hint_l := UiKit.make_label(_panel, Loc.t("ui.debug.aff.hint"), Vector2(20.0, 40.0), 16, UiKit.C_DIM, 600.0)
	hint_l.name = "AffHint"

	var scroll := ScrollContainer.new()
	scroll.name = "AffScroll"
	scroll.position = Vector2(20.0, 66.0)
	scroll.size = Vector2(602.0, 302.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.scroll_deadzone = 8
	scroll.add_theme_stylebox_override("panel", UiKit.panel_style(Color(0.04, 0.055, 0.1, 0.9), Color(0.35, 0.45, 0.66, 0.8), 8, 2))
	_panel.add_child(scroll)

	var grid := GridContainer.new()
	grid.name = "AffGrid"
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)

	var targets: Array = GameState.affection_targets()
	for tv in targets:
		if not (tv is Dictionary):
			continue
		var tid := str((tv as Dictionary).get("id", ""))
		if tid == "":
			continue
		var txt := Loc.tf("ui.debug.aff.btn_fmt", {"name": Loc.char_name(tid), "val": GameState.aff_value(tid)})
		var b := _menu_button_in(grid, txt, Vector2.ZERO, Vector2(284.0, 52.0), 17)
		b.name = "Btn_Aff_" + tid
		b.custom_minimum_size = Vector2(284.0, 52.0)
		b.clip_text = true
		b.pressed.connect(_on_aff_pressed.bind(tid))

	var back_b := _menu_button_in(_panel, Loc.t("ui.debug.tp.back"), Vector2(20.0, close_y), Vector2(140.0, CLOSE_H), 21, false, false)
	back_b.name = "Btn_AffBack"
	back_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -12.0)
		_page = "main"
		_build())
	var all_b := _menu_button_in(_panel, Loc.t("ui.debug.aff.all"), Vector2(172.0, close_y), Vector2(188.0, CLOSE_H), 21, false, false)
	all_b.name = "Btn_AffAll"
	all_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_confirm.ogg", -8.0)
		for tv2 in GameState.affection_targets():
			if tv2 is Dictionary:
				var aid := str((tv2 as Dictionary).get("id", ""))
				if aid != "":
					GameState.set_affection(aid, 100)
		_build())
	var close_b := _menu_button_in(_panel, Loc.t("ui.common.close"), Vector2(PANEL_W - 20.0 - 140.0, close_y), Vector2(140.0, CLOSE_H), 21, false, false)
	close_b.name = "Btn_Close"
	close_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -12.0)
		closed.emit())


func _on_aff_pressed(id: String) -> void:
	AudioManager.play_sfx("ui_confirm.ogg", -8.0)
	GameState.set_affection(id, 100)
	_build()


func _row_pos(row: int, col: int) -> Vector2:
	return Vector2(20.0 + float(col) * (BTN_W + 10.0), FIRST_ROW_Y + float(row) * ROW_STEP)


func _toggle_text(name_key: String, on: bool) -> String:
	return Loc.tf("ui.debug.toggle_fmt", {
		"name": Loc.t(name_key),
		"state": Loc.t("ui.debug.state_on" if on else "ui.debug.state_off"),
	})


func _menu_button_in(parent: Control, text: String, pos: Vector2, sz: Vector2, fsize: int, active := false, align_left := true) -> Button:
	var b := UiKit.make_button(parent, text, pos, sz, fsize, active)
	if align_left:
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	# 允许收紧到指定尺寸：长文案（中/英文）也不会把按钮撑宽与相邻按钮重叠
	b.clip_text = true
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := b.get_theme_stylebox(st)
		if sb is StyleBoxFlat:
			var d := sb.duplicate() as StyleBoxFlat
			d.content_margin_left = 24
			d.content_margin_right = 16
			b.add_theme_stylebox_override(st, d)
	b.size = sz
	return b
