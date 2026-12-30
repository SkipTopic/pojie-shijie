class_name RingTossGame
extends CanvasLayer
## v2.4 周日小游戏 · 广场套圈摊（评审条目 12）
## 玩法（触屏友好，一局约 15–30 秒）：
##   - 一根在奖区条上来回移动的指针；玩家点「掷！」停下指针 → 落在哪个奖区就套中哪个奖品。
##   - 共三投，取三投里最好的一次（plush_bear > coffee > coins > none）。
##   - 奖区宽度按权重：镜币 55%（左右两段各 27.5%）/ 咖啡 30%（两段各 15%）/ 橙色小熊 15%（正中 15%）。
##   - 三投结束：显示结果约 1.4 秒 → 自动 close() 并 emit finished(最好奖品)；提前按「收手离开」/ESC
##     则按已投出的最好成绩立即结算（一投未投 = "none"）。
##   - 主代理接线：main._open_ring_toss_game() 打开并锁定玩家；finished(prize_id) 里发奖并解锁。
## 本类不修改 GameState（奖品结算与「首次赢小熊」判定全部由 main 的 finished 处理器完成）。

signal finished(prize_id: String)

const MAX_THROWS := 3
const BAR_W := 960.0
const BOX_POS := Vector2(140.0, 56.0)
const BOX_SIZE := Vector2(1000.0, 420.0)
const BAR_LOCAL := Vector2(20.0, 118.0)
const BAR_H := 132.0
const POINTER_H := 148.0
const POINTER_W := 10.0
const SETTLE_DELAY := 1.4
const PRIZE_RANK := {"none": 0, "coins": 1, "coffee": 2, "plush_bear": 3}
## 奖区（像素，相对奖区条左端；总宽 960：镜币 528=55%、咖啡 288=30%、小熊 144=15%）
const ZONES := [
	{"prize": "coins", "x0": 0.0, "x1": 264.0},
	{"prize": "coffee", "x0": 264.0, "x1": 408.0},
	{"prize": "plush_bear", "x0": 408.0, "x1": 552.0},
	{"prize": "coffee", "x0": 552.0, "x1": 696.0},
	{"prize": "coins", "x0": 696.0, "x1": 960.0},
]
const ZONE_COLORS := {
	"coins": Color(0.82, 0.62, 0.24, 0.96),
	"coffee": Color(0.52, 0.37, 0.24, 0.96),
	"plush_bear": Color(0.88, 0.5, 0.22, 0.96),
}
const ZONE_BORDERS := {
	"coins": Color(1.0, 0.88, 0.55, 0.95),
	"coffee": Color(0.86, 0.72, 0.54, 0.95),
	"plush_bear": Color(1.0, 0.8, 0.6, 0.95),
}
const ZONE_ICONS := {"coins": "orb", "coffee": "coffee", "plush_bear": "bear"}
## 奖品 id → i18n key 后缀（plush_bear 的文案 key 是 prize_bear）
const PRIZE_KEY := {"plush_bear": "bear"}

var _root: Control = null
var _open := false
var _state := "idle"        # idle / aim / result / done
var _throws_done := 0
var _results: Array = []    # 已投出的奖品 id（数组序 = 投掷顺序）
var _best := "none"
var _pointer_x := 480.0
var _pointer_dir := 1.0
var _pointer_speed := 380.0
var _settle_cd := 0.0
var _pointer: Control = null
var _throw_btn: Button = null
var _progress_lbl: Label = null
var _history_lbl: Label = null
var _result_panel: Panel = null
var _result_lbl: Label = null
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	layer = 39
	visible = false
	_rng.randomize()
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)


func is_open() -> bool:
	return _open


## 当前局状态（测试/调试用）：aim / result / done / idle
func state() -> String:
	return _state


func best_prize() -> String:
	return _best


func throws_done() -> int:
	return _throws_done


## 开始一局（由 main._open_ring_toss_game 调用；玩家已由 main 锁定）
func open() -> void:
	if _open:
		_start_round()
		return
	_open = true
	visible = true
	_start_round()


## 关闭面板（不结算、不发信号；正常结算请通过 _finish / 提前收手按钮）
func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	_state = "idle"


func _on_locale_changed(_loc: String) -> void:
	if _open:
		_rebuild()


func _start_round() -> void:
	_state = "aim"
	_throws_done = 0
	_results.clear()
	_best = "none"
	_settle_cd = 0.0
	_roll_pointer(0)
	_rebuild()


## 每次投掷前重置指针起点、方向与速度（速度逐投略加快；真小游戏，随机即可）
func _roll_pointer(throw_idx: int) -> void:
	_pointer_speed = 380.0 + 45.0 * float(throw_idx)
	_pointer_dir = 1.0 if _rng.randf() < 0.5 else -1.0
	_pointer_x = _rng.randf_range(90.0, BAR_W - 90.0)


func _prize_at(px: float) -> String:
	for z_v in ZONES:
		var z: Dictionary = z_v
		if px >= float(z.get("x0", 0.0)) and px < float(z.get("x1", 0.0)):
			return str(z.get("prize", "coins"))
	return "coins"


## 奖品 id → i18n key 后缀（plush_bear → bear；其它原样）
static func prize_key(prize: String) -> String:
	return str(PRIZE_KEY.get(prize, prize))


func _process(delta: float) -> void:
	if not _open:
		return
	var dt := minf(delta, 0.05)
	if _state == "aim":
		_pointer_x += _pointer_dir * _pointer_speed * dt
		if _pointer_x <= 0.0:
			_pointer_x = -_pointer_x
			_pointer_dir = 1.0
		elif _pointer_x >= BAR_W:
			_pointer_x = BAR_W - (_pointer_x - BAR_W)
			_pointer_dir = -1.0
		if _pointer != null and is_instance_valid(_pointer):
			_pointer.position = Vector2(BOX_POS.x + BAR_LOCAL.x + _pointer_x - POINTER_W * 0.5, BOX_POS.y + BAR_LOCAL.y - 8.0)
	elif _state == "result":
		_settle_cd -= delta
		if _settle_cd <= 0.0:
			_finish()


## 按「掷！」：停下指针，结算本次奖区；三投投满进入 result 状态
## （供按钮与测试调用）
func throw_now() -> void:
	if not _open or _state != "aim":
		return
	AudioManager.play_sfx("ui_click.ogg", -10.0)
	var prize := _prize_at(_pointer_x)
	_results.append(prize)
	if int(PRIZE_RANK.get(prize, 0)) > int(PRIZE_RANK.get(_best, 0)):
		_best = prize
	_throws_done += 1
	if _throws_done >= MAX_THROWS:
		_state = "result"
		_settle_cd = SETTLE_DELAY
		AudioManager.play_sfx("ui_confirm.ogg", -8.0)
	else:
		_roll_pointer(_throws_done)
	_refresh_dynamic()


func _on_throw_pressed() -> void:
	throw_now()


func _on_leave_pressed() -> void:
	if not _open:
		return
	if _state == "aim" or _state == "result":
		AudioManager.play_sfx("ui_click.ogg", -10.0)
		_finish()
	else:
		close()


## 结算：先关闭面板，再发 finished（main 收到后发奖、恢复顶部图标并解锁玩家）
func _finish() -> void:
	if not _open:
		return
	var prize := _best if PRIZE_RANK.has(_best) else "none"
	_state = "done"
	close()
	finished.emit(prize)


func _history_text() -> String:
	if _results.is_empty():
		return Loc.t("minigame.ringtoss.history_none")
	var parts := PackedStringArray()
	for r_v in _results:
		parts.append(Loc.t("minigame.ringtoss.prize_" + prize_key(str(r_v))))
	return Loc.tf("minigame.ringtoss.history_fmt", {"list": " · ".join(parts)})


func _result_text() -> String:
	if _best == "none":
		return Loc.t("minigame.ringtoss.result_none")
	return Loc.tf("minigame.ringtoss.result_fmt", {"prize": Loc.t("minigame.ringtoss.prize_" + prize_key(_best))})


func _refresh_dynamic() -> void:
	var settled := _state == "result" or _state == "done"
	if _progress_lbl != null and is_instance_valid(_progress_lbl):
		if settled:
			_progress_lbl.text = Loc.t("minigame.ringtoss.throw_done")
		else:
			_progress_lbl.text = Loc.tf("minigame.ringtoss.throw_fmt", {"n": _throws_done + 1})
	if _history_lbl != null and is_instance_valid(_history_lbl):
		_history_lbl.text = _history_text()
	if _throw_btn != null and is_instance_valid(_throw_btn):
		_throw_btn.disabled = settled
		_throw_btn.visible = not settled
	if _result_panel != null and is_instance_valid(_result_panel):
		_result_panel.visible = settled
	if _result_lbl != null and is_instance_valid(_result_lbl):
		_result_lbl.text = _result_text()


# ---------------------------------------------------------------- 界面

func _rebuild() -> void:
	if _root != null:
		_root.queue_free()
	_pointer = null
	_throw_btn = null
	_progress_lbl = null
	_history_lbl = null
	_result_panel = null
	_result_lbl = null
	_root = Control.new()
	_root.name = "RingTossRoot"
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

	# ---- 摊位主面板
	var stall := UiKit.make_panel(_root, BOX_POS, BOX_SIZE, Color(0.055, 0.075, 0.13, 0.96), Color(0.42, 0.56, 0.86, 0.9))
	stall.name = "StallPanel"
	UiKit.make_label(stall, Loc.t("minigame.ringtoss.title"), Vector2(28, 14), 34, UiKit.C_GOLD, 620)
	var hint := UiKit.make_wrap_label(stall, Loc.t("minigame.ringtoss.hint"), Vector2(28, 60), 19, UiKit.C_DIM, 920, 50)
	hint.name = "HintLabel"
	var leave := UiKit.make_button(stall, Loc.t("minigame.ringtoss.close"), Vector2(822, 16), Vector2(150, 46), 20)
	leave.name = "BtnLeave"
	leave.pressed.connect(_on_leave_pressed)

	# 奖区条（五段：镜币 / 咖啡 / 小熊 / 咖啡 / 镜币）
	for z_v in ZONES:
		var z: Dictionary = z_v
		var prize := str(z.get("prize", "coins"))
		var x0 := float(z.get("x0", 0.0))
		var x1 := float(z.get("x1", 0.0))
		var w := x1 - x0
		var zp := Panel.new()
		zp.name = "Zone_%s_%d" % [prize, int(x0)]
		zp.position = BAR_LOCAL + Vector2(x0, 0.0)
		zp.size = Vector2(w, BAR_H)
		var bg_col: Color = ZONE_COLORS.get(prize, Color(0.5, 0.5, 0.5))
		var bd_col: Color = ZONE_BORDERS.get(prize, Color(1, 1, 1))
		zp.add_theme_stylebox_override("panel", UiKit.panel_style(bg_col, bd_col, 6, 2))
		zp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stall.add_child(zp)
		var icon_id := str(ZONE_ICONS.get(prize, "orb"))
		var icon_col := Color(1.0, 0.95, 0.8)
		if prize == "coffee":
			icon_col = Color(1.0, 0.9, 0.78)
		elif prize == "plush_bear":
			icon_col = Color(1.0, 0.88, 0.72)
		var tr := TextureRect.new()
		tr.name = "ZoneIcon"
		tr.texture = UiKit.item_icon_texture(icon_id, icon_col)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.position = Vector2(w * 0.5 - 24.0, 16.0)
		tr.size = Vector2(48, 48)
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		zp.add_child(tr)
		var zl := Label.new()
		zl.name = "ZoneLabel"
		zl.text = Loc.t("minigame.ringtoss.prize_" + prize_key(prize))
		zl.position = Vector2(4, 78)
		zl.size = Vector2(w - 8.0, 30)
		zl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		zl.add_theme_font_override("font", Loc.font())
		zl.add_theme_font_size_override("font_size", 18)
		zl.add_theme_color_override("font_color", Color(1, 1, 1))
		zl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		zp.add_child(zl)

	# 指针（白色 + 金色描边，盖在奖区上方）
	_pointer = Control.new()
	_pointer.name = "Pointer"
	_pointer.position = Vector2(BOX_POS.x + BAR_LOCAL.x + _pointer_x - POINTER_W * 0.5, BOX_POS.y + BAR_LOCAL.y - 8.0)
	_pointer.size = Vector2(POINTER_W, POINTER_H)
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_pointer)
	var p_out := ColorRect.new()
	p_out.color = Color(1.0, 0.86, 0.5, 0.95)
	p_out.position = Vector2.ZERO
	p_out.size = Vector2(POINTER_W, POINTER_H)
	p_out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.add_child(p_out)
	var p_in := ColorRect.new()
	p_in.color = Color(1.0, 0.98, 0.9, 1.0)
	p_in.position = Vector2(2.5, 0.0)
	p_in.size = Vector2(5.0, POINTER_H)
	p_in.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.add_child(p_in)

	_progress_lbl = UiKit.make_label(stall, "", Vector2(28, 268), 24, Color(0.95, 0.97, 1.0), 520)
	_progress_lbl.name = "ProgressLabel"
	_history_lbl = UiKit.make_label(stall, "", Vector2(28, 304), 20, UiKit.C_DIM, 760)
	_history_lbl.name = "HistoryLabel"
	_throw_btn = UiKit.make_button(stall, Loc.t("minigame.ringtoss.throw"), Vector2(360, 344), Vector2(280, 64), 30)
	_throw_btn.name = "BtnThrow"
	_throw_btn.pressed.connect(_on_throw_pressed)

	# ---- 结算横幅（三投结束自动显示约 1.4 秒，随后自动关闭并发 finished）
	_result_panel = UiKit.make_panel(_root, Vector2(340, 494), Vector2(600, 150), Color(0.07, 0.095, 0.16, 0.97), Color(0.95, 0.86, 0.55, 0.92))
	_result_panel.name = "ResultPanel"
	_result_panel.visible = false
	_result_lbl = UiKit.make_label(_result_panel, "", Vector2(0, 18), 30, Color(1, 1, 1), 600, HORIZONTAL_ALIGNMENT_CENTER)
	_result_lbl.name = "ResultLabel"
	UiKit.make_label(_result_panel, Loc.t("minigame.ringtoss.result_wait"), Vector2(0, 80), 19, UiKit.C_DIM, 600, HORIZONTAL_ALIGNMENT_CENTER)

	_refresh_dynamic()


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_on_leave_pressed()
		get_viewport().set_input_as_handled()
