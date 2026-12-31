class_name DailyLoopUI
extends CanvasLayer
## 日常循环面板（非关键日）：清晨车聊 / 上午课堂（抽问）/ 放学后 / 晚自习 / 晚饭 / 夜晚活动 / 凌晨镜界
##  - 显示 254 天城市气息与今日校园闲聊（data/daily/city_2009.json）
##  - 父母好感：日常互动封顶 80（心结解锁后锁定 100，由 GameState.add_parent_affection 处理）
##  - 一键快进到下一个关键日（自动安排中间日期）
##  - 只负责面板与当日数值结算；跨日/开面板/答题由 main 协调（信号）

signal day_finished
signal skip_done(target_date: String)
signal quiz_requested(subject: String)
signal town_requested
signal explore_requested(place: String)
signal save_requested

const CITY_PATH := "res://data/daily/city_2009.json"
const CHATTER_PATH := "res://data/daily/chatter_2009.json"
const QUIZ_PATH := "res://data/quiz_bank.json"
const SUBJECTS := ["chinese", "math", "english", "physics", "science"]
const END_DATE := "2009-11-09"

var main: Node = null
var _open := false
var _root: Control = null
var _date := ""
var _slots: Array = []
var _slot_i := 0
var _phase := "choose"        # choose / result / end / summary
var _result_text := ""
var _summary_text := ""
var _skip_target := ""
var _skip_days := 0
var _quiz_done := false
var _quiz_correct := false
var _city_days: Dictionary = {}
var _chatter_days: Dictionary = {}
var _quiz_subject_names: Dictionary = {}
var _quiz_loaded := false
var _loading_city := false


func _ready() -> void:
	layer = 34
	visible = false
	if not Loc.locale_changed.is_connected(_on_locale_changed):
		Loc.locale_changed.connect(_on_locale_changed)


func is_open() -> bool:
	return _open


func _on_locale_changed(_l: String) -> void:
	if _open:
		_rebuild()


func _ensure_data() -> void:
	if not _loading_city:
		_loading_city = true
		if FileAccess.file_exists(CITY_PATH):
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(CITY_PATH))
			if d is Dictionary:
				_city_days = (d as Dictionary).get("days", {})
		if FileAccess.file_exists(CHATTER_PATH):
			var c: Variant = JSON.parse_string(FileAccess.get_file_as_string(CHATTER_PATH))
			if c is Dictionary:
				_chatter_days = (c as Dictionary).get("days", {})
	if not _quiz_loaded:
		_quiz_loaded = true
		if FileAccess.file_exists(QUIZ_PATH):
			var q: Variant = JSON.parse_string(FileAccess.get_file_as_string(QUIZ_PATH))
			if q is Dictionary and (q as Dictionary).get("subject_names") is Dictionary:
				_quiz_subject_names = (q as Dictionary)["subject_names"]


func open_day(date_str: String) -> void:
	_ensure_data()
	_date = date_str
	_slots = _build_slots(date_str)
	_slot_i = 0
	_phase = "choose"
	_result_text = ""
	_refresh_quiz_state()
	_open = true
	visible = true
	_rebuild()


func close() -> void:
	_open = false
	visible = false
	if _root != null:
		_root.queue_free()
		_root = null


func on_quiz_closed() -> void:
	if not _open:
		return
	_refresh_quiz_state()
	if _phase == "choose":
		_rebuild()


# ---------------------------------------------------------------- 时段/抽问/外部跳转辅助

func _slot_by_id(sid: String) -> Dictionary:
	for s in _slots:
		if s is Dictionary and str((s as Dictionary).get("id", "")) == sid:
			return s
	return {}


func current_slot_id() -> String:
	if _slot_i >= 0 and _slot_i < _slots.size() and _slots[_slot_i] is Dictionary:
		return str((_slots[_slot_i] as Dictionary).get("id", ""))
	return ""


## 当前抽问属于上午还是下午（"am" / "pm"）：上下午各一次课堂抽问，分别记 flag
func current_quiz_slot() -> String:
	var slot := _slot_by_id(current_slot_id())
	return str(slot.get("quiz_slot", "am"))


func quiz_subject_for_current() -> String:
	_ensure_data()
	var idx := TimeSystem.date_index() * 2 + (1 if current_quiz_slot() == "pm" else 0)
	return SUBJECTS[idx % SUBJECTS.size()]


func _quiz_flags(slot: Dictionary) -> Array:
	if str(slot.get("quiz_slot", "")) == "pm":
		return ["daily_quiz_pm_" + _date, "daily_quiz_pm_ok_" + _date]
	return ["daily_quiz_" + _date, "daily_quiz_ok_" + _date]


func _refresh_quiz_state() -> void:
	var slot := _slot_by_id(current_slot_id())
	var fl := _quiz_flags(slot)
	_quiz_done = bool(GameState.get_flag(str(fl[0]), false))
	_quiz_correct = bool(GameState.get_flag(str(fl[1]), false))


## 外部 3D 流程结束/开始下一时段时：把面板指针跳到指定时段（不经过 result 页）
func jump_to_slot(sid: String) -> bool:
	for i in _slots.size():
		if _slots[i] is Dictionary and str((_slots[i] as Dictionary).get("id", "")) == sid:
			_slot_i = i
			_phase = "choose"
			_result_text = ""
			_refresh_quiz_state()
			return true
	return false


## 外部 3D 流程（校园探索 / 晚自习）完成某时段时记录选择
func mark_slot_done(slot_id: String, choice_id: String) -> void:
	GameState.set_flag("daily_slot_" + _date + "_" + slot_id, choice_id)


func _is_sunday(ds: String) -> bool:
	return TimeSystem._weekday_of(ds) == 7


# ---------------------------------------------------------------- 当日日程

## 供 3D 日常流程读取某天的时段/选项定义（不改变面板自身状态）
func slots_for_date(date_str: String) -> Array:
	_ensure_data()
	return _build_slots(date_str)


## 供 3D 日常流程读取某天的「今日校园 / 城市气息 / 今日闲聊」三行（已按当前语言取好）
func day_intro_lines(date_str: String) -> Array:
	_ensure_data()
	var out: Array = []
	var info: Dictionary = _city_days.get(date_str, {})
	var orig: Dictionary = info.get("orig", {})
	var city: Dictionary = info.get("city", {})
	if not orig.is_empty():
		out.append({"speaker": "narration", "text": Loc.t("ui.daily.school") + "：" + _daily_line_at(date_str, "orig", orig), "key": "__raw"})
	if not city.is_empty():
		out.append({"speaker": "narration", "text": Loc.t("ui.daily.city") + "：" + _daily_line_at(date_str, "city", city), "key": "__raw"})
	var chatter_line := _pick_chatter(date_str)
	if chatter_line != "":
		out.append({"speaker": "narration", "text": Loc.t("ui.daily.chatter") + "：" + chatter_line, "key": "__raw"})
	return out


func _daily_line_at(ds: String, field: String, info: Dictionary) -> String:
	var key := "daily." + ds + "." + field
	if Loc.has_key(key):
		return Loc.t(key)
	return _daily_speaker(str(info.get("speaker", "")), str(info.get("place", ""))) + "：" + str(info.get("text", ""))


func _build_slots(ds: String) -> Array:
	var kind := TimeSystem.day_kind(ds)
	var exam := TimeSystem.exam_kind(ds)
	var slots: Array = []
	var town_ok := _is_sunday(ds)   # 作者规则：城镇地图只有周日可以逛
	if kind == "school" and exam == "":
		# 上学日 6 时段（作者口述）：早上 → 上午上课（回答问题）→ 下午上课（也回答问题）→
		# 放学后（自由探索学校；离开学校直接进入晚自习）→ 晚自习（3D 教室闲聊；离开教室直接回家 → 凌晨）→ 凌晨
		slots.append({
			"id": "morning", "title_key": "ui.daily.morning",
			"choices": [
				{"id": "talk_school", "label_key": "ui.daily.dad.talk_school", "result_key": "ui.daily.dad.reply_school",
					"effect": {"parent_aff": {"lin_yue": 2}}},
				{"id": "ask_work", "label_key": "ui.daily.dad.ask_work", "result_key": "ui.daily.dad.reply_work",
					"effect": {"parent_aff": {"lin_yue": 1}}},
				{"id": "sleep", "label_key": "ui.daily.dad.sleep", "result_key": "ui.daily.dad.reply_sleep",
					"effect": {"stat": {"energy": 5}}},
			],
		})
		slots.append({
			"id": "class", "title_key": "ui.daily.class",
			"quiz": true, "quiz_slot": "am",
			"choices": [
				{"id": "listen", "label_key": "ui.daily.class.listen", "result_key": "ui.daily.class.reply_listen",
					"effect": {"stat": {"iq": 1}}},
				{"id": "sleep", "label_key": "ui.daily.class.sleep", "result_key": "ui.daily.class.reply_sleep",
					"effect": {"stat": {"energy": 5}}},
			],
		})
		slots.append({
			"id": "afternoon_class", "title_key": "ui.daily.afternoon",
			"quiz": true, "quiz_slot": "pm",
			"choices": [
				{"id": "listen", "label_key": "ui.daily.class.listen", "result_key": "ui.daily.class.reply_listen",
					"effect": {"stat": {"iq": 1}}},
				{"id": "sleep", "label_key": "ui.daily.class.sleep", "result_key": "ui.daily.class.reply_sleep",
					"effect": {"stat": {"energy": 5}}},
			],
		})
		slots.append({
			"id": "after_school", "title_key": "ui.daily.after_school",
			"choices": [
				# 放学后：进入 1 楼 9 分区自由探索（可进自己教室 / 魔术部）；走到学校出口离开 → 直接进入晚自习
				{"id": "campus", "label_key": "ui.daily.after.campus", "result_key": "ui.daily.after.reply_campus",
					"effect": {"stat": {"energy": -3}}, "explore": "campus"},
			],
		})
		slots.append({
			"id": "evening_study", "title_key": "ui.daily.evening",
			"choices": [
				# 正常流程由「离开学校」直接进入 3D 晚自习；此按钮仅作面板兜底入口
				{"id": "enter_classroom", "label_key": "ui.daily.evening.enter_class", "result_key": "ui.daily.evening.reply_study",
					"effect": {}, "explore": "evening_study"},
			],
		})
	elif kind == "school" and exam != "":
		# 考试日：早上 → 考试 → 放学后校园探索 → 晚自习 → 凌晨
		slots.append({
			"id": "morning", "title_key": "ui.daily.morning",
			"choices": [
				{"id": "talk_school", "label_key": "ui.daily.dad.talk_school", "result_key": "ui.daily.dad.reply_school",
					"effect": {"parent_aff": {"lin_yue": 2}}},
				{"id": "sleep", "label_key": "ui.daily.dad.sleep", "result_key": "ui.daily.dad.reply_sleep",
					"effect": {"stat": {"energy": 5}}},
			],
		})
		slots.append({
			"id": "class", "title_key": "ui.daily.class", "exam": exam,
			"choices": [
				{"id": "exam", "label_key": "ui.exam.start", "result_key": "ui.daily.exam_taken",
					"effect": {"stat": {"iq": 2, "energy": -10}}},
			],
		})
		slots.append({
			"id": "after_school", "title_key": "ui.daily.after_school",
			"choices": [
				{"id": "campus", "label_key": "ui.daily.after.campus", "result_key": "ui.daily.after.reply_campus",
					"effect": {"stat": {"energy": -3}}, "explore": "campus"},
			],
		})
		slots.append({
			"id": "evening_study", "title_key": "ui.daily.evening",
			"choices": [
				{"id": "enter_classroom", "label_key": "ui.daily.evening.enter_class", "result_key": "ui.daily.evening.reply_study",
					"effect": {}, "explore": "evening_study"},
			],
		})
	else:
		# 周末 / 法定假日 / 暑假：城镇地图只有周日（weekday=7）出现；其它日期只能自习/陪家人/和伙伴
		slots.append({
			"id": "morning", "title_key": "ui.daily.morning",
			"choices": [
				{"id": "help", "label_key": "ui.daily.mom.help", "result_key": "ui.daily.mom.reply_help",
					"effect": {"parent_aff": {"su_qing": 2, "lin_yue": 1}}},
				{"id": "sleep", "label_key": "ui.daily.dad.sleep", "result_key": "ui.daily.dad.reply_sleep",
					"effect": {"stat": {"energy": 8}}},
			],
		})
		var after_choices: Array = [
			{"id": "study", "label_key": "ui.daily.after.study", "result_key": "ui.daily.after.reply_study",
				"effect": {"stat": {"iq": 2, "energy": -5}}},
			{"id": "home", "label_key": "ui.daily.after.home", "result_key": "ui.daily.after.reply_home",
				"effect": {"parent_aff": {"su_qing": 1, "lin_yue": 1}}},
			{"id": "social", "label_key": "ui.daily.after.social", "result_key": "ui.daily.after.reply_social",
				"effect": {"affection": {"gu_qinglan": 1, "xia_zhi": 1, "zhou_hang": 1}}},
		]
		if town_ok:
			after_choices.append({"id": "town", "label_key": "ui.daily.after.town", "result_key": "ui.daily.after.reply_town",
				"effect": {}, "town": true})
		slots.append({
			"id": "after_school", "title_key": "ui.daily.after_school",
			"choices": after_choices,
		})
		slots.append({
			"id": "night_mom", "title_key": "ui.daily.night",
			"choices": [
				{"id": "talk", "label_key": "ui.daily.mom.talk", "result_key": "ui.daily.mom.reply_talk",
					"effect": {"parent_aff": {"su_qing": 2}}},
				{"id": "help", "label_key": "ui.daily.mom.help", "result_key": "ui.daily.mom.reply_help",
					"effect": {"parent_aff": {"su_qing": 2}}},
				{"id": "quiet", "label_key": "ui.daily.mom.quiet", "result_key": "ui.daily.mom.reply_quiet",
					"effect": {"parent_aff": {"su_qing": 1}}},
			],
		})
		slots.append({
			"id": "night_activity", "title_key": "ui.daily.night", "suffix": "activity",
			"choices": [
				{"id": "study", "label_key": "ui.daily.night.study", "result_key": "home.night.study_ok",
					"effect": {"stat": {"iq": 2, "energy": -10, "health": -2}}},
				{"id": "manga", "label_key": "ui.daily.night.manga", "result_key": "home.night.manga_ok",
					"effect": {"stat": {"eq": 2, "energy": -5}}},
				{"id": "family", "label_key": "ui.daily.night.family", "result_key": "ui.daily.mom.reply_talk",
					"effect": {"parent_aff": {"lin_yue": 1, "su_qing": 1}}},
				{"id": "sleep", "label_key": "ui.daily.night.sleep", "result_key": "ui.daily.late.reply_rest",
					"effect": {"stat": {"energy": 10}}},
			],
		})
	slots.append({
		"id": "late", "title_key": "ui.daily.late",
		"choices": [
			{"id": "go", "label_key": "ui.daily.late.go", "result_key": "ui.daily.late.reply_floor_fmt",
				"effect": {}, "late_go": true},
			{"id": "rest", "label_key": "ui.daily.late.rest", "result_key": "ui.daily.late.reply_rest",
				"effect": {"stat": {"energy": 10}}},
		],
	})
	# v1.5 每日变化：按日期追加一个「今日特殊选项」（上学日清晨车聊 / 周末自由活动），每天不同
	for sv in slots:
		if not (sv is Dictionary):
			continue
		var sid := str((sv as Dictionary).get("id", ""))
		if kind == "school" and sid == "morning":
			((sv as Dictionary).get("choices", []) as Array).append(DailyVariation.school_morning_extra(ds))
		elif kind != "school" and sid == "after_school":
			((sv as Dictionary).get("choices", []) as Array).append(DailyVariation.weekend_extra(ds))
	return slots


func _quiz_subject_today() -> String:
	return quiz_subject_for_current()


func _subject_name(subject: String) -> String:
	var key := "quiz.subject." + subject
	if Loc.has_key(key):
		return Loc.t(key)
	var n := str(_quiz_subject_names.get(subject, subject))
	return n


# ---------------------------------------------------------------- 选择结算

func _select_choice(ch: Dictionary) -> void:
	var slot: Dictionary = _slots[_slot_i] if _slot_i < _slots.size() else {}
	# v1.1：去临江街上逛逛 / 去学校走廊转转 → 不立即结算，先进入 3D 场景（离开/回家后再结算本时段）
	if bool(ch.get("town", false)):
		GameState.set_flag("daily_slot_" + _date + "_" + str(slot.get("id", "")), "town")
		AudioManager.play_sfx("ui_click.ogg", -10.0)
		town_requested.emit()
		return
	if str(ch.get("explore", "")) != "":
		GameState.set_flag("daily_slot_" + _date + "_" + str(slot.get("id", "")), str(ch.get("id", "")))
		var eff0: Variant = ch.get("effect", {})
		if eff0 is Dictionary and not (eff0 as Dictionary).is_empty():
			GameState.apply_effect(eff0)
		AudioManager.play_sfx("ui_click.ogg", -10.0)
		explore_requested.emit(str(ch.get("explore", "")))
		return
	var eff: Variant = ch.get("effect", {})
	if eff is Dictionary and not (eff as Dictionary).is_empty():
		GameState.apply_effect(eff)
	var rk := str(ch.get("result_key", ""))
	var rtext := Loc.t(rk) if Loc.has_key(rk) else rk
	if bool(ch.get("late_go", false)):
		var nf := mini(195, GameState.mirror_floor + 1)
		GameState.mirror_floor = maxi(GameState.mirror_floor, nf)
		GameState.set_flag("daily_mirror_" + _date, true)
		GameState.add_currency(randi_range(12, 24))
		GameState.add_stat("energy", -8)
		if rk == "ui.daily.late.reply_floor_fmt":
			rtext = Loc.tf(rk, {"n": GameState.mirror_floor})
	GameState.set_flag("daily_slot_" + _date + "_" + str(slot.get("id", "")), str(ch.get("id", "")))
	_result_text = rtext
	_phase = "result"
	AudioManager.play_sfx("ui_confirm.ogg", -10.0)
	_rebuild()


## v1.1：3D 场景探索结束后由 main 回调，结算当前时段的选择（结果页）
## choice_id = "town"（逛街回家）/ "school_walk"（放学后走廊散步结束）
func resolve_external(choice_id: String, result_key: String) -> void:
	if not _open or _slot_i >= _slots.size():
		return
	var slot: Dictionary = _slots[_slot_i]
	GameState.set_flag("daily_slot_" + _date + "_" + str(slot.get("id", "")), choice_id)
	_result_text = Loc.t(result_key) if Loc.has_key(result_key) else result_key
	_phase = "result"
	visible = true
	_rebuild()


func _continue() -> void:
	if _phase == "result":
		_slot_i += 1
		if _slot_i >= _slots.size():
			_phase = "end"
		else:
			_phase = "choose"
		_result_text = ""
		_refresh_quiz_state()
		AudioManager.play_sfx("ui_click.ogg", -12.0)
		_rebuild()
	elif _phase == "end":
		_finish_day()
	elif _phase == "summary":
		# 快进摘要确认 → 交给 main 进入目标日
		var target := _skip_target
		close()
		skip_done.emit(target)


func _finish_day() -> void:
	GameState.set_flag("daily_done_" + _date, true)
	close()
	day_finished.emit()


func _on_skip_pressed() -> void:
	_do_skip()


func _do_skip() -> void:
	# 以当前日期为起点，自动安排后续非关键日，直到下一个关键日（或 11/9 之后）
	var idx := TimeSystem.date_index()
	var cur_date := _date
	var cand := idx + 1
	var days := 0
	var guard := 0
	while cand < TimeSystem.days.size() and guard < 400:
		guard += 1
		var info: Dictionary = TimeSystem.days[cand]
		var ds := str(info.get("date", ""))
		if ds > END_DATE:
			break
		if main != null and main.story != null and main.story.has_day(ds):
			break
		_auto_day(ds)
		days += 1
		cand += 1
	if main != null and main.story != null and main.story.has_day(cur_date):
		# 当前日就是关键日：目标就是当前日
		cand = idx
	var target := cur_date
	if cand < TimeSystem.days.size():
		target = str(TimeSystem.days[cand].get("date", cur_date))
	if cand >= TimeSystem.days.size():
		target = END_DATE
	_skip_target = target
	_skip_days = days
	_summary_text = Loc.tf("ui.daily.summary_fmt", {"from": cur_date, "to": target, "days": days}) + "\n" + Loc.tf("ui.daily.summary_stats", {
		"dad": GameState.aff_value("lin_yue"),
		"mom": GameState.aff_value("su_qing"),
		"floor": GameState.mirror_floor,
		"iq": GameState.stat("iq"),
	})
	# v2.7：快进说明（自动安排的日子也按日程/夜晚词条记档；key 缺失时跳过）
	if Loc.has_key("schedule.skip.note"):
		_summary_text += "\n" + Loc.t("schedule.skip.note")
	_phase = "summary"
	AudioManager.play_sfx("ui_confirm.ogg", -10.0)
	_rebuild()


func _auto_day(ds: String) -> void:
	GameState.add_parent_affection("lin_yue", 2)
	GameState.add_parent_affection("su_qing", 2)
	GameState.add_stat("iq", 1)
	GameState.add_currency(12)
	GameState.mirror_floor = mini(195, GameState.mirror_floor + 1)
	# v2.7 快进一致性：按日期确定性记下当晚镜界词条（与 main._enter_mirror_dungeon 同 flag 格式/取值）
	GameState.set_flag("nightmod_" + ds, true)
	GameState.set_flag("nightmod_val_" + ds, NightModifier.roll_for_date(ds))
	var kind := TimeSystem.day_kind(ds)
	if TimeSystem.is_exam_day(ds):
		GameState.add_stat("iq", 1)
	if kind == "school":
		# v2.7 今日契合：用日常好感入口（带 1.5 倍向上取整；旧版 GameState 回退原 add_affection）
		for cid in ["gu_qinglan", "xia_zhi", "zhou_hang"]:
			if GameState.has_method("add_affection_daily"):
				GameState.add_affection_daily(cid, 1, ds)
			else:
				GameState.add_affection(cid, 1)
	GameState.set_flag("daily_auto_" + ds, true)


# ---------------------------------------------------------------- 重建界面

func _el(key: String, fallback := "") -> String:
	return Loc.t(key) if Loc.has_key(key) else (key if fallback == "" else fallback)


func _rebuild() -> void:
	if _root != null:
		_root.queue_free()
	_root = Control.new()
	_root.name = "DailyRoot"
	_root.position = Vector2.ZERO
	_root.size = Vector2(1280, 720)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.035, 0.86)
	dim.position = Vector2.ZERO
	dim.size = Vector2(1280, 720)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	var panel := UiKit.make_panel(_root, Vector2(96, 28), Vector2(1088, 664), Color(0.045, 0.06, 0.11, 0.96), Color(0.42, 0.56, 0.86, 0.9))

	# 头部：日期 + 事件 + 倒计时
	var dtxt := TimeSystem.time_text()
	if _date != "" and TimeSystem.date_str() != _date:
		# 展示的是当前打开日期的时段（非关键日固定为上午）
		var parts := _date.split("-")
		if parts.size() >= 3:
			dtxt = Loc.t("time.date_fmt", {"y": parts[0], "m": int(parts[1]), "d": int(parts[2]),
				"weekday": Loc.t("date.weekday.%d" % TimeSystem._weekday_of(_date)), "slot": Loc.t("date.slot.morning")})
	UiKit.make_label(panel, dtxt, Vector2(36, 18), 30, Color(1, 1, 1), 620, HORIZONTAL_ALIGNMENT_LEFT)
	var tag := TimeSystem.event_name(_date)
	if tag != "" and Loc.has_key("event." + tag):
		tag = Loc.t("event." + tag)
	var kind := TimeSystem.day_kind(_date)
	var tag_txt := ""
	if tag != "":
		tag_txt = tag
	if kind == "holiday":
		tag_txt = "假期" if tag == "" else tag
	var days_left := TimeSystem.days_between(_date, "2009-11-01")
	var cd_txt := ""
	if days_left > 0:
		cd_txt = Loc.tf("ui.daily.countdown_fmt", {"n": days_left})
	elif days_left == 0:
		cd_txt = Loc.t("ui.daily.nov1")
	UiKit.make_label(panel, tag_txt, Vector2(670, 24), 22, Color(1.0, 0.86, 0.55), 180, HORIZONTAL_ALIGNMENT_LEFT)
	UiKit.make_label(panel, cd_txt, Vector2(790, 26), 20, Color(0.72, 0.8, 0.94), 260, HORIZONTAL_ALIGNMENT_RIGHT)

	# 今日校园 / 城市气息 / 今日闲聊（VBox 自适应换行，英文最多两行）
	var info_box := UiKit.make_panel(panel, Vector2(36, 68), Vector2(1016, 164), Color(0.055, 0.075, 0.13, 0.9), Color(0.3, 0.4, 0.6, 0.7))
	var day_info: Dictionary = _city_days.get(_date, {})
	var orig: Dictionary = day_info.get("orig", {})
	var city: Dictionary = day_info.get("city", {})
	var l1 := ""
	var l2 := ""
	var l3 := ""
	if not orig.is_empty():
		l1 = Loc.t("ui.daily.school") + "：" + _daily_line("orig", orig)
	if not city.is_empty():
		l2 = Loc.t("ui.daily.city") + "：" + _daily_line("city", city)
	if l1 == "" and l2 == "":
		l1 = Loc.t("ui.daily.weekend" if kind != "school" else "ui.daily.title")
	var chatter_line := _pick_chatter(_date)
	if chatter_line != "":
		l3 = Loc.t("ui.daily.chatter") + "：" + chatter_line
	var info_vb := VBoxContainer.new()
	info_vb.name = "DailyInfoBox"
	info_vb.position = Vector2(16, 6)
	info_vb.size = Vector2(984, 152)
	info_vb.add_theme_constant_override("separation", 1)
	info_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_box.add_child(info_vb)
	var info_lines := [
		["DailySchoolLine", l1, Color(0.84, 0.9, 1.0)],
		["DailyCityLine", l2, Color(0.86, 0.82, 0.68)],
		["DailyChatterLine", l3, Color(0.76, 0.86, 0.82)],
	]
	for item in info_lines:
		if str(item[1]) == "":
			continue
		var lab := Label.new()
		lab.name = str(item[0])
		lab.add_theme_font_override("font", Loc.font())
		lab.add_theme_font_size_override("font_size", 18)
		lab.add_theme_color_override("font_color", item[2])
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lab.custom_minimum_size = Vector2(980, 0)
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_vb.add_child(lab)
		lab.text = str(item[1])

	# 中部内容
	var y0 := 242.0
	if _phase == "choose" and _slot_i < _slots.size():
		var slot: Dictionary = _slots[_slot_i]
		var title := Loc.t(str(slot.get("title_key", "ui.daily.title")))
		if str(slot.get("id", "")) == "night_activity":
			title += " · 夜晚活动"
		elif str(slot.get("id", "")) == "night_mom":
			title += " · 晚饭"
		elif str(slot.get("id", "")) == "late":
			title += " · 今晚要不要去镜界？"
		UiKit.make_label(panel, title, Vector2(36, y0), 26, Color(1.0, 0.9, 0.62), 900, HORIZONTAL_ALIGNMENT_LEFT)
		UiKit.make_label(panel, "%d / %d" % [_slot_i + 1, _slots.size()], Vector2(940, y0 + 4), 18, Color(0.6, 0.68, 0.82), 110, HORIZONTAL_ALIGNMENT_RIGHT)
		var choices: Array = slot.get("choices", [])
		var by := y0 + 44.0
		# 课堂：抽问按钮（优先显示）
		if bool(slot.get("quiz", false)) and not _quiz_done:
			var subj := _quiz_subject_today()
			var qb := UiKit.make_button(panel, Loc.tf("ui.daily.class.quiz", {"subject": _subject_name(subj)}), Vector2(70, by), Vector2(948, 54), 23)
			qb.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui_click.ogg", -10.0)
				quiz_requested.emit(subj))
			by += 64.0
		elif bool(slot.get("quiz", false)) and _quiz_done:
			var qtxt := "今天已经回答过抽问了（%s）。" % ("答对了" if _quiz_correct else "听完了讲解")
			UiKit.make_label(panel, qtxt, Vector2(70, by), 20, Color(0.7, 0.82, 0.96), 900, HORIZONTAL_ALIGNMENT_LEFT)
			by += 46.0
		if bool(slot.has("exam")) and str(slot.get("exam", "")) != "":
			var ek := str(slot.get("exam", ""))
			var ek_map: Dictionary = {"final": "期末考试", "monthly": "月考", "midterm": "期中考试"}
			var ek_name: String = Loc.t("exam.kind." + ek) if Loc.has_key("exam.kind." + ek) else str(ek_map.get(ek, ek))
			UiKit.make_label(panel, Loc.tf("ui.daily.exam_fmt", {"kind": ek_name}), Vector2(70, by), 20, Color(1.0, 0.84, 0.55), 900, HORIZONTAL_ALIGNMENT_LEFT)
			by += 42.0
		for ch_v in choices:
			if not (ch_v is Dictionary):
				continue
			var ch: Dictionary = ch_v
			var lbl := Loc.t(str(ch.get("label_key", "ui.story.continue"))) if Loc.has_key(str(ch.get("label_key", ""))) else str(ch.get("label_key", ""))
			var b := UiKit.make_button(panel, lbl, Vector2(70, by), Vector2(948, 54), 23)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.pressed.connect(_select_choice.bind(ch))
			by += 62.0
	elif _phase == "result":
		UiKit.make_label(panel, Loc.t(str((_slots[_slot_i] as Dictionary).get("title_key", "ui.daily.title"))), Vector2(36, y0), 26, Color(1.0, 0.9, 0.62), 900, HORIZONTAL_ALIGNMENT_LEFT)
		var res_box := UiKit.make_panel(panel, Vector2(70, y0 + 52), Vector2(948, 180), Color(0.06, 0.08, 0.14, 0.92), Color(0.35, 0.46, 0.68, 0.8))
		UiKit.make_wrap_label(res_box, _result_text, Vector2(22, 18), 23, Color(0.9, 0.94, 1.0), 904, 120)
		UiKit.make_wrap_label(res_box, Loc.tf("ui.daily.aff_fmt", {"dad": GameState.aff_value("lin_yue"), "mom": GameState.aff_value("su_qing"), "energy": GameState.stat("energy")}), Vector2(22, 132), 18, Color(0.65, 0.76, 0.92), 904, 32)
		var cb := UiKit.make_button(panel, Loc.t("ui.story.continue"), Vector2(890, 470), Vector2(170, 56), 24)
		cb.pressed.connect(_continue)
	elif _phase == "end":
		UiKit.make_label(panel, Loc.t("ui.daily.day_done"), Vector2(36, y0), 28, Color(1.0, 0.9, 0.62), 980, HORIZONTAL_ALIGNMENT_LEFT)
		UiKit.make_wrap_label(panel, Loc.tf("ui.daily.aff_fmt", {"dad": GameState.aff_value("lin_yue"), "mom": GameState.aff_value("su_qing"), "energy": GameState.stat("energy")}) + "\n镜界：第 %d 层 · 镜币：%d · 智商：%d" % [GameState.mirror_floor, GameState.currency, GameState.stat("iq")], Vector2(70, y0 + 56), 22, Color(0.84, 0.9, 1.0), 940, 80)
		var eb := UiKit.make_button(panel, Loc.t("ui.daily.next"), Vector2(840, 470), Vector2(220, 58), 24)
		eb.pressed.connect(_continue)
	elif _phase == "summary":
		UiKit.make_label(panel, Loc.t("ui.daily.summary_title"), Vector2(36, y0), 28, Color(1.0, 0.9, 0.62), 980, HORIZONTAL_ALIGNMENT_LEFT)
		var sbox := UiKit.make_panel(panel, Vector2(70, y0 + 52), Vector2(948, 210), Color(0.06, 0.08, 0.14, 0.92), Color(0.35, 0.46, 0.68, 0.8))
		UiKit.make_wrap_label(sbox, _summary_text, Vector2(22, 20), 23, Color(0.9, 0.94, 1.0), 904, 150)
		var sb := UiKit.make_button(panel, Loc.t("ui.daily.continue"), Vector2(840, 470), Vector2(220, 58), 24)
		sb.pressed.connect(_continue)

	# 底部按钮：快进 / 存档 / 结束今天
	var skip_b := UiKit.make_button(panel, Loc.t("ui.daily.skip_day"), Vector2(36, 588), Vector2(330, 54), 22)
	skip_b.pressed.connect(_on_skip_pressed)
	if _phase == "choose":
		var is_night := false
		if _slot_i < _slots.size():
			var sid := str((_slots[_slot_i] as Dictionary).get("id", ""))
			is_night = sid == "night_mom" or sid == "night_activity" or sid == "late"
		if is_night and not bool(GameState.get_flag("daily_saved_" + _date, false)):
			var save_b := UiKit.make_button(panel, "存档（书桌）", Vector2(386, 588), Vector2(210, 54), 21)
			save_b.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui_click.ogg", -10.0)
				save_requested.emit())
	if _phase == "end":
		var end_b := UiKit.make_button(panel, Loc.t("ui.daily.next"), Vector2(860, 588), Vector2(200, 54), 23)
		end_b.pressed.connect(_continue)


func _daily_speaker(spk: String, place: String) -> String:
	var s := spk
	if place != "":
		s += "（%s）" % place
	return s


func _daily_text(field: String, fallback: String) -> String:
	var key := "daily." + _date + "." + field
	if Loc.has_key(key):
		return Loc.t(key)
	return fallback


func _daily_line(field: String, info: Dictionary) -> String:
	var key := "daily." + _date + "." + field
	if Loc.has_key(key):
		return Loc.t(key)
	return _daily_speaker(str(info.get("speaker", "")), str(info.get("place", ""))) + "：" + str(info.get("text", ""))


func _pick_chatter(ds: String) -> String:
	var arr_v: Variant = _chatter_days.get(ds, [])
	if not (arr_v is Array):
		return ""
	var arr: Array = arr_v
	if arr.is_empty():
		return ""
	var n := arr.size()
	var start := TimeSystem.date_index() % n
	for k in n:
		var idx := (start + k) % n
		var it: Variant = arr[idx]
		if not (it is Dictionary):
			continue
		var cond := str((it as Dictionary).get("cond", ""))
		if cond.begins_with("【条件】") or cond.begins_with("[条件]"):
			continue
		var key := "chatter.%s.%d" % [ds, idx]
		if Loc.has_key(key):
			return Loc.t(key)
		return _daily_speaker(str(it.get("speaker", "")), str(it.get("place", ""))) + "：" + str(it.get("text", ""))
	return ""
