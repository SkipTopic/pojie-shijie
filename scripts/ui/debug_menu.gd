class_name DebugMenu
extends Control
## 调试菜单（主菜单左上 debug 与游戏内设置「调试」共用同一套界面与功能）：
##  - 章节直达（0..5，与主菜单/章节选择一致）
##  - 跳到星期六 / 跳到星期日（下一个周六/周日，方便测试周末）
##  - 无限金钱 / 无限血量（写入 Settings 并即时生效；开始新游戏/读档后仍生效）
##  - 游戏内（in_game=true）额外显示：跳过当前日期（明天 +1 / 后天 +2）与当前日期
## 由父级（TitleMenu / SettingsPanel）把它挂到自己的全屏根节点上。

signal chapter_requested(idx: int)
signal jump_saturday_requested
signal jump_sunday_requested
signal skip_days_requested(days: int)
signal cheat_toggled(kind: String, on: bool)
signal closed

const VIEW_W := 1280.0
const VIEW_H := 720.0
const PANEL_POS := Vector2(24.0, 84.0)
const PANEL_W := 640.0
const BTN_W := 296.0
const BTN_H := 54.0
const ROW_STEP := 62.0
const FIRST_ROW_Y := 50.0
const CHAPTERS := [
	["ui.title.ch0", 0],
	["ui.title.ch1", 1],
	["ui.title.ch2", 2],
	["ui.title.ch3", 3],
	["ui.title.ch4", 4],
	["ui.title.ch5", 5],
]

var in_game := false
var _panel: Panel = null
var _date_label: Label = null
var _money_btn: Button = null
var _hp_btn: Button = null


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(VIEW_W, VIEW_H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()


## 作弊开关变化 / 日期变化后重建面板（保持同一个 DebugMenu 节点）
func refresh() -> void:
	_build()


func _build() -> void:
	if _panel != null and is_instance_valid(_panel):
		_panel.queue_free()
	_panel = null
	_date_label = null
	_money_btn = null
	_hp_btn = null
	# 行数：章节 3 行 + 操作行（主菜单 2 行；游戏内多一行「跳过当前日期」）
	var action_rows := 3 if in_game else 2
	var rows := 3 + action_rows
	var close_y := FIRST_ROW_Y + float(rows - 1) * ROW_STEP + BTN_H + 16.0
	var panel_h := close_y + 46.0 + 16.0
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

	# ---- 作弊开关（金钱 / 血量）----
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

	# ---- 关闭 + 当前日期（游戏内）----
	var close_b := _menu_button_in(_panel, Loc.t("ui.common.close"), Vector2(PANEL_W - 20.0 - 140.0, close_y), Vector2(140.0, 46.0), 21, false, false)
	close_b.name = "Btn_Close"
	close_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -12.0)
		closed.emit())
	if in_game:
		var date_txt := Loc.tf("ui.debug.current_date_fmt", {"date": TimeSystem.time_text()})
		_date_label = UiKit.make_label(_panel, date_txt, Vector2(20.0, close_y + 10.0), 18, UiKit.C_GOLD, 440)
		_date_label.name = "DebugDate"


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
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := b.get_theme_stylebox(st)
		if sb is StyleBoxFlat:
			var d := sb.duplicate() as StyleBoxFlat
			d.content_margin_left = 24
			d.content_margin_right = 16
			b.add_theme_stylebox_override(st, d)
	return b
