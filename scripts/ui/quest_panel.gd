class_name QuestPanel
extends CanvasLayer
## 周任务 / 委托板面板（v2.4）：显示本周委托、进度与奖励，进度达标后可领取奖励。
## 数据与逻辑全部走 WeeklyQuests（scripts/systems/weekly_quests.gd）+ data/quests/weekly.json。
## 独立面板样板同 PartyPanel：layer=38、_ready 里隐藏、is_open()/open()/close()、close() 末尾发 closed。
## 打开/关闭时的玩家锁定由 main 负责；关闭后 main 可调用 WeeklyQuests.progress() 刷新提示。

signal closed

const C_BOX := Color(0.055, 0.075, 0.13, 0.94)
const C_BOX_BORDER := Color(0.35, 0.45, 0.66, 0.85)

var _root: Control = null
var _open := false
var _msg := ""
var _msg_ok := true


func _ready() -> void:
	layer = 38
	visible = false
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)


func is_open() -> bool:
	return _open


func open() -> void:
	_open = true
	visible = true
	_msg = ""
	_msg_ok = true
	_rebuild()


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	closed.emit()


## 面板打开期间外部进度变化时刷新（可选；关闭状态无操作）
func refresh() -> void:
	if _open:
		_rebuild()


func _on_locale_changed(_loc: String) -> void:
	if _open:
		_rebuild()


func _rebuild() -> void:
	if _root != null:
		_root.queue_free()
	_root = Control.new()
	_root.name = "QuestRoot"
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

	var panel := UiKit.make_panel(_root, Vector2(170, 70), Vector2(940, 580), C_BOX, C_BOX_BORDER)
	UiKit.make_label(panel, Loc.t("quest.title"), Vector2(40, 18), 34, Color(0.95, 0.97, 1.0), 500)
	UiKit.make_wrap_label(panel, Loc.t("quest.prompt"), Vector2(40, 64), 19, UiKit.C_DIM, 860, 48)

	var prog := WeeklyQuests.progress()
	var quest: Dictionary = {}
	if prog.get("quest") is Dictionary:
		quest = prog.get("quest")
	if quest.is_empty():
		UiKit.make_wrap_label(panel, Loc.t("quest.none"), Vector2(40, 170), 24, UiKit.C_DIM, 860, 60)
	else:
		var need := maxi(0, int(prog.get("need", 0)))
		var done := clampi(int(prog.get("done", 0)), 0, maxi(0, need))
		var claimed := bool(prog.get("claimed", false))
		UiKit.make_wrap_label(panel, WeeklyQuests.quest_title(quest), Vector2(40, 122), 28, UiKit.C_GOLD, 860, 54)
		UiKit.make_wrap_label(panel, WeeklyQuests.quest_desc(quest), Vector2(40, 176), 20, UiKit.C_TEXT, 860, 92)
		var prog_txt := Loc.t("quest.progress_label") + "  " + Loc.tf("quest.progress_fmt", {"done": done, "need": need})
		UiKit.make_label(panel, prog_txt, Vector2(40, 276), 21, UiKit.C_TEXT, 500)
		# 进度条：底槽 + 金色填充（按 done/need 比例）
		var bar_bg := UiKit.make_panel(panel, Vector2(40, 314), Vector2(860, 26), Color(0.07, 0.1, 0.17, 0.95), Color(0.35, 0.45, 0.66, 0.8))
		bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ratio := clampf(float(done) / float(maxi(1, need)), 0.0, 1.0)
		if ratio > 0.0:
			var fill := Panel.new()
			fill.position = Vector2(3, 3)
			fill.size = Vector2(maxf(4.0, 854.0 * ratio), 20)
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(1.0, 0.84, 0.42, 0.95)
			sb.set_corner_radius_all(6)
			fill.add_theme_stylebox_override("panel", sb)
			fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bar_bg.add_child(fill)
		var reward: Dictionary = {}
		if quest.get("reward") is Dictionary:
			reward = quest.get("reward")
		var rtext := WeeklyQuests.reward_text(reward)
		UiKit.make_wrap_label(panel, Loc.tf("quest.reward_fmt", {"reward": rtext}), Vector2(40, 354), 22, UiKit.C_GOLD, 860, 36)
		if claimed:
			UiKit.make_label(panel, Loc.t("quest.claimed"), Vector2(40, 430), 24, Color(0.55, 0.95, 0.65), 400)
		elif need > 0 and done >= need:
			var claim_btn := UiKit.make_button(panel, Loc.t("quest.claim"), Vector2(40, 418), Vector2(240, 56), 24, true)
			claim_btn.pressed.connect(func() -> void:
				var res := WeeklyQuests.claim()
				if bool(res.get("ok", false)):
					AudioManager.play_sfx("ui_confirm.ogg", -9.0)
					var rw: Dictionary = {}
					if res.get("reward") is Dictionary:
						rw = res.get("reward")
					_msg = Loc.tf("quest.claim_ok_fmt", {"reward": WeeklyQuests.reward_text(rw)})
					_msg_ok = true
				else:
					AudioManager.play_sfx("ui_error.ogg", -10.0)
					_msg = Loc.t("ui.common.error")
					_msg_ok = false
				_rebuild())
		else:
			UiKit.make_label(panel, Loc.t("quest.in_progress"), Vector2(40, 430), 22, UiKit.C_DIM, 400)

	if _msg != "":
		UiKit.make_wrap_label(panel, _msg, Vector2(40, 494), 20, Color(0.55, 0.95, 0.65) if _msg_ok else Color(1.0, 0.55, 0.45), 640, 34)

	var back_btn := UiKit.make_button(panel, Loc.t("ui.common.back"), Vector2(740, 500), Vector2(160, 52), 24)
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click.ogg", -9.0)
		close())


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
