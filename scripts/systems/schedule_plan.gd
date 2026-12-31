class_name SchedulePlan
extends RefCounted
## v2.7 日程总表（只读、无副作用、不改存档）
##  - day_plan(date)：某天日程信息（校历类型 / 考试 / 节假节气 / 关键日与标题 / 天气 / 今晚镜界词条 /
##    今日契合 / 固定日期事件 / 伙伴支线窗口状态 / 时段概要）
##  - night_brief(date)：夜晚简报（词条 / 睡眠评级 / 今日爬塔计数与剩余层数）
##  - format_plan(plan, loc)：--schedule 调试打印用的多行文本（zh_CN / en）
##  - yearbook_lines(date)：CollectionPanel 临江年鉴详情追加的本地化文本行（不剧透支线内容）
##  - day_tag_text(date, loc)：年鉴/日程顶部的合并标签（节日/节气/假期/考试/关键日标题）
##  - 所有读取对缺文件/字段安全降级；不依赖 main；通过 /root 节点访问 autoload，便于 --check-only。

const AFFECTION_PATH := "res://data/affection.json"
const DATE_EVENTS_PATH := "res://data/daily/date_events.json"
const FRIEND_EVENTS_PATH := "res://data/daily/friend_events.json"
const CALENDAR_PATH := "res://data/calendar/2009.json"
const EVENTS_PATH := "res://data/calendar/2009_events.json"
const I18N_DIR := "res://data/i18n/"
const FLOW_EN_PATH := "res://data/i18n/flow_en.json"
const FLOW_PATHS := [
	"res://data/story/flow_vol1.json",
	"res://data/story/flow_vol2.json",
	"res://data/story/flow_vol3.json",
	"res://data/story/flow_vol4.json",
	"res://data/story/flow_vol5.json",
]
const FOCUS_BONUS_PCT := 50
const CLIMB_LIMIT_DEFAULT := 20
const START_DATE := "2009-03-01"
const PARENT_IDS := ["lin_yue", "su_qing"]
const PARTNER_ORDER := ["xia_zhi", "zhou_hang", "gu_qinglan", "shen_yan", "lu_zhao"]
const DEFAULT_FOCUS_ROTATION := ["gu_qinglan", "xia_zhi", "zhou_hang"]

const FALLBACK_HOLIDAYS := [
	{"start": "2009-04-04", "end": "2009-04-06", "name": "清明节"},
	{"start": "2009-05-01", "end": "2009-05-03", "name": "劳动节"},
	{"start": "2009-05-28", "end": "2009-05-30", "name": "端午节"},
	{"start": "2009-10-01", "end": "2009-10-08", "name": "国庆节、中秋节"},
]
const FALLBACK_WORKDAYS := ["2009-05-31", "2009-09-27", "2009-10-10"]
const FALLBACK_SPECIAL_DAYS := ["2009-03-01"]
const FALLBACK_SUMMER := {"start": "2009-07-01", "end": "2009-08-31"}
const FALLBACK_EXAMS := {"2009-04-19": "midterm", "2009-06-29": "final", "2009-06-30": "final", "2009-09-27": "monthly"}

## v27 新文案的中英内置回退（与 tools/i18n_src/v27_schedule.json 保持一致；未合并/缺失时仍可显示）
const BUILTIN := {
	"schedule.log.title_fmt": {"zh": "日程总表 {date} {weekday}", "en": "Schedule {date} {weekday}"},
	"schedule.log.kind_fmt": {"zh": "类型：{kind}", "en": "Kind: {kind}"},
	"schedule.log.exam_fmt": {"zh": "考试：{kind}", "en": "Exam: {kind}"},
	"schedule.log.tag_fmt": {"zh": "标签：{tag}", "en": "Tag: {tag}"},
	"schedule.log.keyday_fmt": {"zh": "关键日：{id} · {title}", "en": "Key day: {id} · {title}"},
	"schedule.log.weather_fmt": {"zh": "天气：{weather}", "en": "Weather: {weather}"},
	"schedule.log.focus_fmt": {"zh": "今日契合：{name}（好感获取 +{pct}%）", "en": "Today's focus: {name} (+{pct}% affinity gain)"},
	"schedule.log.climb_fmt": {"zh": "今日爬塔：{used}/{limit} 层（剩余 {remaining}）· 睡眠评级 {grade}", "en": "Climb today: {used}/{limit} (remaining {remaining}) · Sleep grade {grade}"},
	"schedule.log.fixed_header": {"zh": "固定事件：", "en": "Fixed events:"},
	"schedule.log.fixed_none": {"zh": "固定事件：无", "en": "Fixed events: none"},
	"schedule.log.friends_header": {"zh": "伙伴支线：", "en": "Side stories:"},
	"schedule.log.friend_line_fmt": {"zh": "  - {name}：{state}（{from} ~ {to}，需好感 {need}，当前 {cur}）", "en": "  - {name}: {state} ({from} ~ {to}, need {need}, now {cur})"},
	"schedule.log.slots_fmt": {"zh": "行程：{slots}", "en": "Slots: {slots}"},
	"schedule.kind.school": {"zh": "上课日", "en": "School day"},
	"schedule.kind.weekend": {"zh": "周末", "en": "Weekend"},
	"schedule.kind.holiday": {"zh": "假期", "en": "Holiday"},
	"schedule.kind.summer": {"zh": "暑假", "en": "Summer break"},
	"schedule.badge.festival": {"zh": "节日", "en": "Festival"},
	"schedule.badge.solar_term": {"zh": "节气", "en": "Solar term"},
	"schedule.badge.summer": {"zh": "暑假", "en": "Summer"},
	"schedule.badge.key_day": {"zh": "关键日", "en": "Key day"},
	"schedule.night.normal_desc": {"zh": "一切如常", "en": "calm as usual"},
	"schedule.night.surge_desc": {"zh": "敌人更强、镜币更多", "en": "stronger foes, more coins"},
	"schedule.night.quiet_desc": {"zh": "每个镜室少一只怪物", "en": "one fewer monster per room"},
	"schedule.night.echo_desc": {"zh": "深处低语、镜币略增", "en": "whispers below, slightly more coins"},
	"schedule.yearbook.night_fmt": {"zh": "今晚镜界：{mod} —— {desc}", "en": "Tonight's mirror: {mod} — {desc}"},
	"schedule.yearbook.focus_fmt": {"zh": "今日契合：{name}（好感获取 +{pct}%）", "en": "Today's focus: {name} (+{pct}% affinity gain)"},
	"schedule.yearbook.friend_ready_fmt": {"zh": "可推进：{names}的伙伴支线", "en": "Side story ready: {names}"},
	"schedule.yearbook.friend_aff_fmt": {"zh": "还差好感：{list}", "en": "Needs more affinity: {list}"},
	"schedule.friend.rank_part_fmt": {"zh": "{name}（关系 Lv.{cur}/{need}）", "en": "{name} (Bond Lv.{cur}/{need})"},
	"schedule.yearbook.friend_date_fmt": {"zh": "伙伴支线：{name}（{from} 起）", "en": "Side story: {name} (from {from})"},
	"schedule.yearbook.friend_expired_fmt": {"zh": "伙伴支线：{name} 已错过", "en": "Side story: {name} — window passed"},
	"schedule.yearbook.friend_locked": {"zh": "伙伴支线：还有未满足的条件", "en": "Side story: conditions not met yet"},
	"schedule.yearbook.friend_done_all": {"zh": "伙伴支线：已全部完成", "en": "Side stories: all complete"},
	"schedule.yearbook.events_done_fmt": {"zh": "今日固定事件：已触发（{n}/{total}）", "en": "Fixed event today: played ({n}/{total})"},
	"schedule.yearbook.events_pending_fmt": {"zh": "今日固定事件：待触发（{n} 件）", "en": "Fixed event today: pending ({n})"},
	"schedule.yearbook.events_pending_family_fmt": {"zh": "今日固定事件：待触发（{n} 件 · 家庭事件夜）", "en": "Fixed event today: pending ({n} · family night)"},
	"schedule.yearbook.events_mixed_fmt": {"zh": "今日固定事件：已触发 {played}/{total} · 待触发 {n} 件", "en": "Fixed event today: played {played}/{total} · pending {n}"},
	"schedule.yearbook.events_mixed_locked_fmt": {"zh": "今日固定事件：已触发 {played}/{total} · 其余条件未满足", "en": "Fixed event today: played {played}/{total} · others locked"},
	"schedule.yearbook.events_locked_fmt": {"zh": "今日固定事件：条件未满足", "en": "Fixed event today: conditions not met"},
	"schedule.friend.state_done": {"zh": "已完成", "en": "Done"},
	"schedule.friend.state_ready": {"zh": "可推进", "en": "Ready"},
	"schedule.friend.state_waiting_aff": {"zh": "还差好感", "en": "Needs affinity"},
	"schedule.friend.state_waiting_date": {"zh": "日期未到", "en": "Date not yet"},
	"schedule.friend.state_expired": {"zh": "日期已过", "en": "Window passed"},
	"schedule.friend.state_locked_prev": {"zh": "未解锁", "en": "Locked"},
	"schedule.friend.aff_part_fmt": {"zh": "{name}（{cur}/{need}）", "en": "{name} ({cur}/{need})"},
	"schedule.fixed.line_fmt": {"zh": "  - {scene}（{phase}）· {state}", "en": "  - {scene} ({phase}) · {state}"},
	"schedule.fixed.state_played": {"zh": "已触发", "en": "Played"},
	"schedule.fixed.state_pending": {"zh": "待触发", "en": "Pending"},
	"schedule.fixed.state_locked": {"zh": "条件未满足", "en": "Conditions not met"},
	"schedule.fixed.family_suffix": {"zh": "（家庭事件夜）", "en": " (family night)"},
	"schedule.skip.note": {"zh": "自动安排的日子也按当天日程与镜界词条记档。", "en": "Auto-planned days follow each day's schedule and night modifier too."},
	"schedule.hud.climb_left_fmt": {"zh": "今日爬塔剩余：{remaining}/{limit}", "en": "Climbs left today: {remaining}/{limit}"},
	"schedule.night.choice_hint_fmt": {"zh": "{mod} · 今日爬塔剩余 {remaining}/{limit} 层", "en": "{mod} · {remaining}/{limit} climbs left today"},
	"schedule.night.brief_fmt": {"zh": "今晚镜界：{mod}（今日剩余 {remaining}/{limit} 层）", "en": "Tonight's mirror: {mod} ({remaining}/{limit} climbs left today)"},
}

const CHAR_FALLBACK := {
	"gu_qinglan": {"zh": "顾清岚", "en": "Gu Qinglan"},
	"xia_zhi": {"zh": "夏栀", "en": "Xia Zhi"},
	"zhou_hang": {"zh": "周航", "en": "Zhou Hang"},
	"shen_yan": {"zh": "沈砚", "en": "Shen Yan"},
	"lu_zhao": {"zh": "陆昭", "en": "Lu Zhao"},
	"lin_yue": {"zh": "林岳", "en": "Lin Yue"},
	"su_qing": {"zh": "苏晴", "en": "Su Qing"},
}

static var _json_cache: Dictionary = {}
static var _i18n_cache: Dictionary = {}
static var _flow_loaded := false
static var _flow_titles: Dictionary = {}
static var _flow_en: Dictionary = {}
static var _cal_loaded := false
static var _cal_days: Dictionary = {}
static var _events_cfg_loaded := false
static var _events_cfg_cache: Dictionary = {}
static var _aff_cfg_loaded := false
static var _aff_cfg_cache: Dictionary = {}


# ---------------------------------------------------------------- 基础工具（节点/JSON/本地化）

## 清空进程内只读缓存（数据表热更新 / 测试用；正常流程无需调用）
static func clear_cache() -> void:
	_json_cache = {}
	_i18n_cache = {}
	_flow_loaded = false
	_flow_titles = {}
	_flow_en = {}
	_cal_loaded = false
	_cal_days = {}
	_events_cfg_loaded = false
	_events_cfg_cache = {}
	_aff_cfg_loaded = false
	_aff_cfg_cache = {}


static func _node(node_name: String) -> Node:
	var ml := Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null(NodePath(node_name))
	return null


static func _read_json(path: String) -> Variant:
	if _json_cache.has(path):
		return _json_cache[path]
	var out: Variant = null
	if FileAccess.file_exists(path):
		var txt := FileAccess.get_file_as_string(path)
		if txt.strip_edges() != "":
			out = JSON.parse_string(txt)
	_json_cache[path] = out
	return out


static func _read_dict(path: String) -> Dictionary:
	var v: Variant = _read_json(path)
	if v is Dictionary:
		return v
	return {}


static func _aff_cfg() -> Dictionary:
	if _aff_cfg_loaded:
		return _aff_cfg_cache
	_aff_cfg_loaded = true
	_aff_cfg_cache = _read_dict(AFFECTION_PATH)
	return _aff_cfg_cache


static func _truthy(v: Variant) -> bool:
	if v is bool:
		return bool(v)
	if v is int or v is float:
		return float(v) != 0.0
	if v is String:
		var s := str(v)
		return s != "" and s != "false" and s != "0"
	if v == null:
		return false
	return true


static func _gs() -> Node:
	return _node("GameState")


static func _flag_value(key: String, default_value: Variant = false) -> Variant:
	var gs := _gs()
	if gs == null or key == "" or not gs.has_method("get_flag"):
		return default_value
	return gs.call("get_flag", key, default_value)


static func _flag(key: String, default_value: bool = false) -> bool:
	return _truthy(_flag_value(key, default_value))


static func _aff_value(id: String) -> int:
	var gs := _gs()
	if gs == null or not gs.has_method("aff_value"):
		return 0
	return int(gs.call("aff_value", id))


## 与 GameState.aff_rank_for_value 一致的关系等级（1..10；无 GameState 时回退旧 1 + aff/20 封顶 5）
static func _aff_rank_for_value(value: int) -> int:
	var gs := _gs()
	if gs != null and gs.has_method("aff_rank_for_value"):
		return int(gs.call("aff_rank_for_value", value))
	return clampi(1 + int(value / 20), 1, 5)


static func _today_str() -> String:
	var ts := _node("TimeSystem")
	if ts != null and ts.has_method("date_str"):
		var s := str(ts.call("date_str"))
		if s != "":
			return s
	return START_DATE


static func _norm_loc(loc: String) -> String:
	var l := str(loc).strip_edges()
	if l == "":
		var loc_node := _node("Loc")
		if loc_node != null:
			var cur: Variant = loc_node.get("locale")
			if cur != null:
				l = str(cur)
	if l == "":
		l = "zh_CN"
	if l != "en":
		l = "zh_CN"
	return l


static func _i18n_table(loc: String) -> Dictionary:
	var l := _norm_loc(loc)
	if _i18n_cache.has(l):
		return _i18n_cache[l]
	var tbl: Dictionary = {}
	var fname := "zh_CN.json" if l == "zh_CN" else l + ".json"
	var path := I18N_DIR + fname
	var v: Variant = _read_json(path)
	if v is Dictionary:
		var d: Dictionary = v
		for k in d.keys():
			tbl[str(k)] = str(d[k])
	_i18n_cache[l] = tbl
	return tbl


static func _loc_key_exists(key: String, loc: String) -> bool:
	if key == "":
		return false
	var l := _norm_loc(loc)
	if BUILTIN.has(key):
		return true
	var loc_node := _node("Loc")
	if loc_node != null:
		var cur_v: Variant = loc_node.get("locale")
		var cur := str(cur_v) if cur_v != null else "zh_CN"
		if cur == l and loc_node.has_method("has_key") and bool(loc_node.call("has_key", key)):
			return true
	var tbl := _i18n_table(l)
	return tbl.has(key)


## 取本地化文本（优先 Loc.t；其次 data/i18n/<loc>.json；最后内置中英回退）
static func _tr(key: String, loc: String = "", args: Dictionary = {}) -> String:
	var l := _norm_loc(loc)
	var s := ""
	var loc_node := _node("Loc")
	if loc_node != null:
		var cur_v: Variant = loc_node.get("locale")
		var cur := str(cur_v) if cur_v != null else "zh_CN"
		if cur == l and loc_node.has_method("has_key") and bool(loc_node.call("has_key", key)):
			s = str(loc_node.call("t", key))
	if s == "":
		var tbl := _i18n_table(l)
		if tbl.has(key):
			s = str(tbl[key])
	if s == "":
		var b: Variant = BUILTIN.get(key, null)
		if b is Dictionary:
			var bd: Dictionary = b
			s = str(bd.get(l, bd.get("zh", "")))
	if s == "":
		return "⟦" + key + "⟧"
	if not args.is_empty():
		for k in args.keys():
			s = s.replace("{" + str(k) + "}", str(args[k]))
	return s


static func _tr_optional(key: String, loc: String) -> String:
	if key == "" or not _loc_key_exists(key, loc):
		return ""
	return _tr(key, loc)


static func _char_name(id: String, loc: String) -> String:
	if id == "":
		return ""
	var key := "char." + id + ".name"
	var s := _tr_optional(key, loc)
	if s != "" and not s.contains("⟦"):
		return s
	var fb: Variant = CHAR_FALLBACK.get(id, null)
	if fb is Dictionary:
		var fbd: Dictionary = fb
		return str(fbd.get(_norm_loc(loc), fbd.get("zh", id)))
	return id


static func _join(arr: Array, sep: String) -> String:
	var out := ""
	for i in arr.size():
		if i > 0:
			out += sep
		out += str(arr[i])
	return out


static func _append_unique(arr: Array, value: String) -> void:
	if value != "" and not arr.has(value):
		arr.append(value)


static func _event_text(raw: String, loc: String) -> String:
	if raw == "":
		return ""
	var key := "event." + raw
	if _loc_key_exists(key, loc):
		var s := _tr(key, loc)
		if s != "" and not s.contains("⟦"):
			return s
	return raw


# ---------------------------------------------------------------- 校历 / 事件表兜底读取

static func _ensure_calendar() -> void:
	if _cal_loaded:
		return
	_cal_loaded = true
	_cal_days = {}
	var d := _read_dict(CALENDAR_PATH)
	var days_v: Variant = d.get("days", [])
	if days_v is Array:
		for dv in (days_v as Array):
			if dv is Dictionary:
				var ds := str((dv as Dictionary).get("date", ""))
				if ds != "":
					_cal_days[ds] = dv


static func _events_cfg() -> Dictionary:
	if _events_cfg_loaded:
		return _events_cfg_cache
	_events_cfg_loaded = true
	var out := {
		"holidays": FALLBACK_HOLIDAYS.duplicate(true),
		"adjusted_workdays": FALLBACK_WORKDAYS.duplicate(),
		"special_school_days": FALLBACK_SPECIAL_DAYS.duplicate(),
		"summer": FALLBACK_SUMMER.duplicate(true),
		"exam_days": FALLBACK_EXAMS.duplicate(true),
		"festivals": {},
		"solar_terms": {},
		"key_days": {},
	}
	var dd := _read_dict(EVENTS_PATH)
	if not dd.is_empty():
		var h_v: Variant = dd.get("holidays", null)
		if h_v is Array and not (h_v as Array).is_empty():
			out["holidays"] = (h_v as Array).duplicate(true)
		var aw_v: Variant = dd.get("adjusted_workdays", null)
		if aw_v is Array:
			out["adjusted_workdays"] = (aw_v as Array).duplicate(true)
		var ss_v: Variant = dd.get("special_school_days", null)
		if ss_v is Array:
			out["special_school_days"] = (ss_v as Array).duplicate(true)
		var su_v: Variant = dd.get("summer", null)
		if su_v is Dictionary:
			out["summer"] = (su_v as Dictionary).duplicate(true)
		for k in ["exam_days", "festivals", "solar_terms", "key_days"]:
			var kv: Variant = dd.get(k, null)
			if kv is Dictionary:
				out[k] = (kv as Dictionary).duplicate(true)
	_events_cfg_cache = out
	return out


static func _weekday_of(ds: String) -> int:
	var ts := _node("TimeSystem")
	if ts != null and ts.has_method("_weekday_of"):
		return int(ts.call("_weekday_of", ds))
	_ensure_calendar()
	if _cal_days.has(ds):
		var info: Variant = _cal_days[ds]
		if info is Dictionary:
			return int((info as Dictionary).get("weekday", 7))
	var parts := ds.split("-")
	if parts.size() != 3 or not parts[0].is_valid_int() or not parts[1].is_valid_int() or not parts[2].is_valid_int():
		return 7
	var y := int(parts[0])
	var m := int(parts[1])
	var d := int(parts[2])
	if m < 1 or m > 12 or d < 1 or d > 31:
		return 7
	var t := [0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4]
	if m < 3:
		y -= 1
	var dow0 := (y + int(y / 4.0) - int(y / 100.0) + int(y / 400.0) + int(t[m - 1]) + d) % 7
	return 7 if dow0 == 0 else dow0


static func _in_ranges(ds: String, ranges: Array) -> Dictionary:
	for r_v in ranges:
		if not (r_v is Dictionary):
			continue
		var r: Dictionary = r_v
		var start := str(r.get("start", ""))
		var end := str(r.get("end", ""))
		if start != "" and end != "" and ds >= start and ds <= end:
			return r
	return {}


static func _calendar_info(ds: String) -> Dictionary:
	var cfg := _events_cfg()
	var ts := _node("TimeSystem")
	var wd := _weekday_of(ds)
	var holidays: Array = []
	var h_v: Variant = cfg.get("holidays", [])
	if h_v is Array:
		holidays = h_v
	var adjusted: Array = []
	var aw_v: Variant = cfg.get("adjusted_workdays", [])
	if aw_v is Array:
		adjusted = aw_v
	var special: Array = []
	var ss_v: Variant = cfg.get("special_school_days", [])
	if ss_v is Array:
		special = ss_v
	var summer: Dictionary = {}
	var su_v: Variant = cfg.get("summer", {})
	if su_v is Dictionary:
		summer = su_v
	var festivals: Dictionary = {}
	var f_v: Variant = cfg.get("festivals", {})
	if f_v is Dictionary:
		festivals = f_v
	var solar: Dictionary = {}
	var so_v: Variant = cfg.get("solar_terms", {})
	if so_v is Dictionary:
		solar = so_v
	var exams: Dictionary = {}
	var ex_v: Variant = cfg.get("exam_days", {})
	if ex_v is Dictionary:
		exams = ex_v
	var key_days: Dictionary = {}
	var kd_v: Variant = cfg.get("key_days", {})
	if kd_v is Dictionary:
		key_days = kd_v
	if ts != null:
		# 以 TimeSystem 的当前校历为准（若字段存在）；缺失时保留上面从 JSON 读到的兜底
		var tsf: Variant = ts.get("festivals")
		if tsf is Dictionary:
			festivals = tsf
		var tss: Variant = ts.get("solar_terms")
		if tss is Dictionary:
			solar = tss
		var tsa: Variant = ts.get("adjusted_workdays")
		if tsa is Array:
			adjusted = tsa
		var tssp: Variant = ts.get("special_school_days")
		if tssp is Array:
			special = tssp
		var tsh: Variant = ts.get("holidays")
		if tsh is Array and not (tsh as Array).is_empty():
			holidays = tsh
		var tssu: Variant = ts.get("summer")
		if tssu is Dictionary:
			summer = tssu
		var tse: Variant = ts.get("exam_days")
		if tse is Dictionary:
			exams = tse
		var tsk: Variant = ts.get("key_days")
		if tsk is Dictionary:
			key_days = tsk
	var hol_info := _in_ranges(ds, holidays)
	var is_hol := not hol_info.is_empty()
	var is_summer_day := false
	if not summer.is_empty():
		var s_start := str(summer.get("start", ""))
		var s_end := str(summer.get("end", ""))
		if s_start != "" and s_end != "" and ds >= s_start and ds <= s_end:
			is_summer_day = true
	var kind := "weekend"
	if special.has(ds) or adjusted.has(ds):
		kind = "school"
	elif is_hol:
		kind = "holiday"
	elif is_summer_day:
		kind = "summer"
	else:
		kind = "school" if wd >= 1 and wd <= 6 else "weekend"
	var exam := str(exams.get(ds, ""))
	var event_raw := ""
	if festivals.has(ds):
		event_raw = str(festivals[ds])
	elif solar.has(ds):
		event_raw = str(solar[ds])
	elif not hol_info.is_empty():
		event_raw = str(hol_info.get("name", ""))
	var key_id := str(key_days.get(ds, ""))
	if ts != null:
		if ts.has_method("day_kind"):
			kind = str(ts.call("day_kind", ds))
		if ts.has_method("exam_kind"):
			exam = str(ts.call("exam_kind", ds))
		if ts.has_method("is_holiday"):
			is_hol = bool(ts.call("is_holiday", ds))
		if ts.has_method("event_name"):
			event_raw = str(ts.call("event_name", ds))
		if ts.has_method("key_day_id"):
			key_id = str(ts.call("key_day_id", ds))
	return {
		"weekday": wd,
		"day_kind": kind,
		"exam_kind": exam,
		"is_holiday": is_hol,
		"event_name": event_raw,
		"key_day_id": key_id,
		"is_festival": festivals.has(ds),
		"is_solar_term": solar.has(ds),
		"is_special_school_day": special.has(ds),
		"is_adjusted_workday": adjusted.has(ds),
	}


# ---------------------------------------------------------------- 关键日标题（flow_vol*.json）

static func _ensure_flow() -> void:
	if _flow_loaded:
		return
	_flow_loaded = true
	_flow_titles = {}
	_flow_en = {}
	var fe := _read_dict(FLOW_EN_PATH)
	if not fe.is_empty():
		for k in fe.keys():
			_flow_en[str(k)] = str(fe[k])
	for path_v in FLOW_PATHS:
		var path := str(path_v)
		var d := _read_dict(path)
		var days_v: Variant = d.get("days", [])
		if not (days_v is Array):
			continue
		for day_v in (days_v as Array):
			if not (day_v is Dictionary):
				continue
			var day: Dictionary = day_v
			var ds := str(day.get("date", ""))
			if ds == "" or _flow_titles.has(ds):
				continue
			var title_raw := ""
			var steps_v: Variant = day.get("steps", [])
			if steps_v is Array:
				for st_v in (steps_v as Array):
					if not (st_v is Dictionary):
						continue
					var t_v: Variant = (st_v as Dictionary).get("title", null)
					if t_v is Array and not (t_v as Array).is_empty():
						var first: Variant = (t_v as Array)[0]
						if first is String and str(first) != "":
							title_raw = str(first)
							break
					elif t_v is String and str(t_v) != "":
						title_raw = str(t_v)
						break
			_flow_titles[ds] = {"raw": title_raw, "id": str(day.get("id", ""))}


static func _title_parts(ds: String) -> Dictionary:
	_ensure_flow()
	var info: Dictionary = _flow_titles.get(ds, {})
	var raw := str(info.get("raw", ""))
	var out := {"raw": raw, "zh": "", "en": "", "id": str(info.get("id", ""))}
	if raw == "":
		return out
	# title 可能是 i18n key（如 title.ride），也可能是中文原文
	if _loc_key_exists(raw, "zh_CN") or _loc_key_exists(raw, "en"):
		out["zh"] = _tr(raw, "zh_CN")
		out["en"] = _tr(raw, "en")
		return out
	out["zh"] = raw
	var en := str(_flow_en.get(raw, ""))
	if en == "":
		en = raw
	out["en"] = en
	return out


static func _title_for_loc(plan: Dictionary, loc: String) -> String:
	if _norm_loc(loc) == "en":
		return str(plan.get("title_en", plan.get("title", "")))
	return str(plan.get("title_zh", plan.get("title", "")))


# ---------------------------------------------------------------- 今日契合

static func _affection_target_ids() -> Array:
	var cfg := _aff_cfg()
	var out: Array = []
	var tv: Variant = cfg.get("targets", [])
	if tv is Array:
		for t_v in (tv as Array):
			if t_v is Dictionary:
				var cid := str((t_v as Dictionary).get("id", ""))
				if cid != "":
					out.append(cid)
	return out


static func _focus_usable(cid: String) -> bool:
	if cid == "" or PARENT_IDS.has(cid):
		return false
	var targets := _affection_target_ids()
	if not targets.is_empty() and not targets.has(cid):
		return false
	if cid == "lu_zhao":
		var gs := _gs()
		if gs != null and gs.has_method("party_unlocked"):
			return bool(gs.call("party_unlocked", "lu_zhao"))
		return _flag("lu_zhao_joined", false)
	return true


static func _focus_self(ds: String) -> String:
	var cfg := _aff_cfg()
	var wd := _weekday_of(ds)
	var configured := ""
	var wf: Variant = cfg.get("weekday_focus", null)
	if wf is Dictionary:
		var map: Dictionary = wf
		if map.has(wd):
			configured = str(map[wd])
		elif map.has(str(wd)):
			configured = str(map[str(wd)])
		else:
			for k in map.keys():
				var ks := str(k)
				if ks.is_valid_int() and int(ks) == wd:
					configured = str(map[k])
					break
	elif wf is Array:
		var arr: Array = wf
		if not arr.is_empty():
			configured = str(arr[(wd - 1) % arr.size()])
	if configured != "" and _focus_usable(configured):
		return configured
	var cands: Array = []
	for cid_v in _affection_target_ids():
		var cid := str(cid_v)
		if not PARENT_IDS.has(cid) and _focus_usable(cid):
			cands.append(cid)
	if cands.is_empty():
		for d_v in DEFAULT_FOCUS_ROTATION:
			var did := str(d_v)
			if _focus_usable(did):
				cands.append(did)
	if cands.is_empty():
		return ""
	var start := cands.find(configured)
	for i in range(1, cands.size() + 1):
		var idx := 0
		if start >= 0:
			idx = (start + i) % cands.size()
		else:
			idx = (i - 1) % cands.size()
		var cand := str(cands[idx])
		if _focus_usable(cand):
			return cand
	return ""


static func _focus_for_date(ds: String) -> String:
	var gs := _gs()
	if gs != null and gs.has_method("affection_focus_for_date"):
		var r: Variant = gs.call("affection_focus_for_date", ds)
		var cid := ""
		if r is String:
			cid = str(r)
		elif r is Dictionary:
			var rd: Dictionary = r
			cid = str(rd.get("id", rd.get("focus_id", rd.get("focus", ""))))
		elif r is Array and not (r as Array).is_empty():
			cid = str((r as Array)[0])
		cid = cid.strip_edges()
		if cid != "" and _focus_usable(cid):
			return cid
	return _focus_self(ds)


# ---------------------------------------------------------------- 固定日期事件 / 伙伴支线窗口

static func _fixed_events_for(ds: String) -> Array:
	var out: Array = []
	var data := _read_dict(DATE_EVENTS_PATH)
	var arr_v: Variant = data.get("events", [])
	if not (arr_v is Array):
		return out
	for ev_v in (arr_v as Array):
		if not (ev_v is Dictionary):
			continue
		var ev: Dictionary = ev_v
		if str(ev.get("date", "")) != ds:
			continue
		var eid := str(ev.get("id", ""))
		var phase := str(ev.get("phase", ""))
		var scene := str(ev.get("scene", ""))
		if eid == "" or phase == "" or scene == "":
			continue
		var played := _flag("ev_" + eid, false)
		var cond_ok := true
		var cond_v: Variant = ev.get("cond", null)
		if cond_v != null:
			cond_ok = bool(StoryCond.check(cond_v))
		out.append({
			"id": eid,
			"phase": phase,
			"scene": scene,
			"played": played,
			"family_night": bool(ev.get("family_night", false)),
			"cond_ok": cond_ok,
		})
	return out


static func _friend_windows(ds: String) -> Array:
	var out: Array = []
	var data := _read_dict(FRIEND_EVENTS_PATH)
	var chars_v: Variant = data.get("chars", {})
	if not (chars_v is Dictionary):
		return out
	var chars: Dictionary = chars_v
	var order: Array = []
	for cid_v in PARTNER_ORDER:
		var cid_s := str(cid_v)
		if chars.has(cid_s) and not order.has(cid_s):
			order.append(cid_s)
	for k in chars.keys():
		var ks := str(k)
		if not order.has(ks):
			order.append(ks)
	for cid_v2 in order:
		var cid := str(cid_v2)
		var chain_v: Variant = chars.get(cid, [])
		if not (chain_v is Array):
			continue
		var chain: Array = chain_v
		if chain.is_empty():
			continue
		var total := chain.size()
		var done := 0
		var next_node: Dictionary = {}
		var malformed := false
		for node_v in chain:
			if not (node_v is Dictionary):
				malformed = true
				break
			var node: Dictionary = node_v
			var nid := str(node.get("id", ""))
			var nflag := str(node.get("once_flag", ""))
			if nflag == "" and nid != "":
				nflag = "fe_%s_done" % nid
			if nflag == "":
				malformed = true
				break
			if _flag(nflag, false):
				done += 1
				continue
			next_node = node
			break
		var cur_aff := _aff_value(cid)
		if next_node.is_empty():
			if malformed and done < total:
				var bad_node: Dictionary = {}
				var bn_v: Variant = chain[done]
				if bn_v is Dictionary:
					bad_node = bn_v
				out.append({
					"char_id": cid,
					"done": done,
					"total": total,
					"next_id": str(bad_node.get("id", "")),
					"state": "locked_prev",
					"need_aff": int(bad_node.get("min_aff", 0)),
					"cur_aff": cur_aff,
					"from": str(bad_node.get("from", "")),
					"to": str(bad_node.get("to", "")),
					"place": str(bad_node.get("place", "")),
					"cond_ok": false,
					"expired": false,
				})
				continue
			var last_node: Dictionary = {}
			var ln_v: Variant = chain[total - 1]
			if ln_v is Dictionary:
				last_node = ln_v
			out.append({
				"char_id": cid,
				"done": done,
				"total": total,
				"next_id": "",
				"state": "done",
				"need_aff": int(last_node.get("min_aff", 0)),
				"cur_aff": cur_aff,
				"from": str(last_node.get("from", "")),
				"to": str(last_node.get("to", "")),
				"place": str(last_node.get("place", "")),
				"cond_ok": true,
				"expired": false,
			})
			continue
		var nid2 := str(next_node.get("id", ""))
		var need := int(next_node.get("min_aff", 0))
		var need_rank := int(next_node.get("min_rank", 0))
		var cur_rank := _aff_rank_for_value(cur_aff)
		var from_d := str(next_node.get("from", ""))
		var to_d := str(next_node.get("to", ""))
		var place := str(next_node.get("place", ""))
		var date_ok := (from_d == "" or ds >= from_d) and (to_d == "" or ds <= to_d)
		var expired := to_d != "" and ds > to_d
		# v2.7：与 DateEvents._friend_scene 一致，min_aff 与可选 min_rank 同时满足才可推进
		var aff_ok := cur_aff >= need and (need_rank <= 0 or cur_rank >= need_rank)
		var cond_ok2 := true
		var cond_v: Variant = next_node.get("cond", null)
		if cond_v != null:
			cond_ok2 = bool(StoryCond.check(cond_v))
		var state := "ready"
		if not cond_ok2:
			state = "locked_prev"
		elif not date_ok:
			state = "waiting_date"
		elif not aff_ok:
			state = "waiting_aff"
		out.append({
			"char_id": cid,
			"done": done,
			"total": total,
			"next_id": nid2,
			"state": state,
			"need_aff": need,
			"cur_aff": cur_aff,
			"need_rank": need_rank,
			"cur_rank": cur_rank,
			"from": from_d,
			"to": to_d,
			"place": place,
			"cond_ok": cond_ok2,
			"expired": expired,
		})
	return out


# ---------------------------------------------------------------- 行程概要（静态规则，与 DailyLoopUI._build_slots 对应）

static func _slots_summary(kind: String, exam: String) -> Array:
	var out: Array = []
	if kind == "school" and exam == "":
		out = [
			{"id": "morning", "title_key": "ui.daily.morning"},
			{"id": "class", "title_key": "ui.daily.class"},
			{"id": "afternoon_class", "title_key": "ui.daily.afternoon"},
			{"id": "after_school", "title_key": "ui.daily.after_school"},
			{"id": "evening_study", "title_key": "ui.daily.evening"},
			{"id": "late", "title_key": "ui.daily.late"},
		]
	elif kind == "school":
		out = [
			{"id": "morning", "title_key": "ui.daily.morning"},
			{"id": "class", "title_key": "ui.daily.class", "exam": exam},
			{"id": "after_school", "title_key": "ui.daily.after_school"},
			{"id": "evening_study", "title_key": "ui.daily.evening"},
			{"id": "late", "title_key": "ui.daily.late"},
		]
	else:
		out = [
			{"id": "morning", "title_key": "ui.daily.morning"},
			{"id": "after_school", "title_key": "ui.daily.after_school"},
			{"id": "night_mom", "title_key": "ui.daily.night"},
			{"id": "night_activity", "title_key": "ui.daily.night"},
			{"id": "late", "title_key": "ui.daily.late"},
		]
	return out


# ---------------------------------------------------------------- 今晚词条（与 main 的 nightmod_* flag 一致）

static func _stored_or_rolled_mod(ds: String) -> String:
	var stored := str(_flag_value("nightmod_val_" + ds, "")).strip_edges().to_lower()
	if stored != "":
		return NightModifier.normalize(stored)
	return NightModifier.roll_for_date(ds)


# ---------------------------------------------------------------- 对外 API

## 某天的日程总表（只读）
## 返回键：date, weekday(1..7), day_kind(school/weekend/holiday/summer), exam_kind, is_holiday,
##   event_name(原文), key_day_id, is_key_day, title/title_zh/title_en/title_key,
##   is_festival, is_solar_term, weather_id/weather_key/weather_name,
##   night_mod/night_mod_key/night_mod_desc_key, focus_id,
##   fixed_events[{id,phase,scene,played,family_night,cond_ok}],
##   friend_windows[{char_id,done,total,next_id,state,need_aff,cur_aff,from,to,place,cond_ok,expired}],
##   slots_summary[{id,title_key,exam?}]
static func day_plan(date_str: String) -> Dictionary:
	var ds := str(date_str).strip_edges()
	if ds == "":
		ds = _today_str()
	var info := _calendar_info(ds)
	var wd := int(info.get("weekday", 7))
	var kind := str(info.get("day_kind", "weekend"))
	var exam := str(info.get("exam_kind", ""))
	var event_raw := str(info.get("event_name", ""))
	var key_id := str(info.get("key_day_id", ""))
	var tp := _title_parts(ds)
	if key_id == "":
		key_id = str(tp.get("id", ""))
	var is_key := key_id != ""
	var weather_id := DailyVariation.weather_id(ds)
	var weather_key := "weather." + weather_id
	var cur_loc := _norm_loc("")
	var mod := _stored_or_rolled_mod(ds)
	var title_zh := str(tp.get("zh", ""))
	var title_en := str(tp.get("en", ""))
	return {
		"date": ds,
		"weekday": wd,
		"day_kind": kind,
		"exam_kind": exam,
		"is_holiday": bool(info.get("is_holiday", false)),
		"event_name": event_raw,
		"key_day_id": key_id,
		"is_key_day": is_key,
		"title": title_en if cur_loc == "en" else title_zh,
		"title_zh": title_zh,
		"title_en": title_en,
		"title_key": str(tp.get("raw", "")),
		"is_festival": bool(info.get("is_festival", false)),
		"is_solar_term": bool(info.get("is_solar_term", false)),
		"weather_id": weather_id,
		"weather_key": weather_key,
		"weather_name": _tr(weather_key, cur_loc),
		"night_mod": mod,
		"night_mod_key": NightModifier.display_key(mod),
		"night_mod_display_key": NightModifier.display_key(mod),
		"night_mod_desc_key": NightModifier.desc_key(mod),
		"focus_id": _focus_for_date(ds),
		"fixed_events": _fixed_events_for(ds),
		"friend_windows": _friend_windows(ds),
		"slots_summary": _slots_summary(kind, exam),
	}


## 夜晚简报（只读；不改 mirror_climb_* 缓存）
## 返回：date, night_mod, night_mod_key, night_mod_desc_key, sleep_grade, sleep_exhausted,
##   climb_used, climb_limit, remaining
static func night_brief(date_str: String) -> Dictionary:
	var ds := str(date_str).strip_edges()
	if ds == "":
		ds = _today_str()
	var mod := _stored_or_rolled_mod(ds)
	var gs := _gs()
	var sleep_grade := "-"
	var exhausted := false
	var limit := CLIMB_LIMIT_DEFAULT
	var used := 0
	if gs != null:
		if gs.has_method("sleep_grade"):
			sleep_grade = str(gs.call("sleep_grade"))
		else:
			var gv: Variant = gs.get("grades")
			if gv is Dictionary:
				sleep_grade = str((gv as Dictionary).get("sleep", "-"))
		if gs.has_method("is_sleep_exhausted"):
			exhausted = bool(gs.call("is_sleep_exhausted"))
		var scr_v: Variant = gs.get_script()
		if scr_v is Script:
			var cmap_v: Variant = (scr_v as Script).get_script_constant_map()
			if cmap_v is Dictionary and (cmap_v as Dictionary).has("CLIMB_LIMIT"):
				limit = int((cmap_v as Dictionary)["CLIMB_LIMIT"])
		var cdate_v: Variant = gs.get("mirror_climb_date")
		var ccount_v: Variant = gs.get("mirror_climb_count")
		var cdate := str(cdate_v) if cdate_v != null else ""
		var ccount := int(ccount_v) if ccount_v != null else 0
		# 只读 mirror_climb_date/count（不调用 climb_today()，避免它顺手把旧日期计数清零的副作用）；
		# 计数不属于该日期（含新的一天还没爬）一律按 0 算。
		if cdate == ds:
			used = clampi(ccount, 0, limit)
		else:
			used = 0
	return {
		"date": ds,
		"night_mod": mod,
		"night_mod_key": NightModifier.display_key(mod),
		"night_mod_display_key": NightModifier.display_key(mod),
		"night_mod_desc_key": NightModifier.desc_key(mod),
		"sleep_grade": sleep_grade,
		"sleep_exhausted": exhausted,
		"climb_used": used,
		"climb_limit": limit,
		"remaining": maxi(0, limit - used),
	}


## 年鉴/日程顶部合并标签（节日 / 节气 / 假期 / 暑假 / 考试 / 关键日标题 / 关键日）
static func day_tag_text(date_str: String, loc: String = "") -> String:
	var l := _norm_loc(loc)
	var ds := str(date_str).strip_edges()
	if ds == "":
		ds = _today_str()
	var p := day_plan(ds)
	var event_raw := str(p.get("event_name", ""))
	var event_txt := _event_text(event_raw, l)
	var exam := str(p.get("exam_kind", ""))
	var exam_txt := ""
	if exam != "":
		var ek := "exam.kind." + exam
		exam_txt = _tr(ek, l) if _loc_key_exists(ek, l) else exam
	var title := _title_for_loc(p, l)
	var is_key := bool(p.get("is_key_day", false))
	var parts: Array = []
	# 关键日：标题优先放最前（标签单行显示，超出会省略尾部）
	if is_key and title != "":
		parts.append(title)
	if event_txt != "":
		var skip_event := is_key and title != "" and (title == event_txt or title.contains(event_txt))
		if not skip_event:
			_append_unique(parts, event_txt)
	if bool(p.get("is_festival", false)):
		_append_unique(parts, _tr("schedule.badge.festival", l))
	if bool(p.get("is_solar_term", false)):
		_append_unique(parts, _tr("schedule.badge.solar_term", l))
	if bool(p.get("is_holiday", false)):
		_append_unique(parts, _tr("schedule.kind.holiday", l))
	elif str(p.get("day_kind", "")) == "summer":
		_append_unique(parts, _tr("schedule.badge.summer", l))
	if exam_txt != "":
		_append_unique(parts, exam_txt)
	if is_key:
		_append_unique(parts, _tr("schedule.badge.key_day", l))
	return _join(parts, " · ")


static func _night_line(mod: String, loc: String) -> String:
	var m := NightModifier.normalize(mod)
	var mod_name := _tr(NightModifier.display_key(m), loc)
	var desc_key := "schedule.night." + m + "_desc"
	if not _loc_key_exists(desc_key, loc):
		desc_key = NightModifier.desc_key(m)
	var desc := _tr(desc_key, loc)
	return _tr("schedule.yearbook.night_fmt", loc, {"mod": mod_name, "desc": desc})


static func _name_sep(loc: String) -> String:
	return "、" if _norm_loc(loc) == "zh_CN" else ", "


static func _friend_summary_line(plan: Dictionary, loc: String) -> String:
	var fw_v: Variant = plan.get("friend_windows", [])
	if not (fw_v is Array):
		return ""
	var fw: Array = fw_v
	if fw.is_empty():
		return ""
	var ready_names: Array = []
	var aff_parts: Array = []
	var next_date: Dictionary = {}
	var expired_win: Dictionary = {}
	var locked_any := false
	var done_all := true
	for w_v in fw:
		if not (w_v is Dictionary):
			done_all = false
			continue
		var w: Dictionary = w_v
		var state := str(w.get("state", ""))
		if state != "done":
			done_all = false
		if state == "locked_prev":
			locked_any = true
		var cname := _char_name(str(w.get("char_id", "")), loc)
		if state == "ready":
			ready_names.append(cname)
		elif state == "waiting_aff":
			var need_rank := int(w.get("need_rank", 0))
			if int(w.get("cur_aff", 0)) >= int(w.get("need_aff", 0)) and need_rank > 0:
				aff_parts.append(_tr("schedule.friend.rank_part_fmt", loc, {
					"name": cname,
					"cur": int(w.get("cur_rank", 1)),
					"need": need_rank,
				}))
			else:
				aff_parts.append(_tr("schedule.friend.aff_part_fmt", loc, {
					"name": cname,
					"cur": int(w.get("cur_aff", 0)),
					"need": int(w.get("need_aff", 0)),
				}))
		elif state == "waiting_date":
			if bool(w.get("expired", false)):
				if expired_win.is_empty() or str(w.get("to", "")) < str(expired_win.get("to", "")):
					expired_win = w
			else:
				if next_date.is_empty() or str(w.get("from", "")) < str(next_date.get("from", "")):
					next_date = w
	if not ready_names.is_empty():
		return _tr("schedule.yearbook.friend_ready_fmt", loc, {"names": _join(ready_names, _name_sep(loc))})
	if not aff_parts.is_empty():
		return _tr("schedule.yearbook.friend_aff_fmt", loc, {"list": _join(aff_parts, " · ")})
	if done_all:
		return _tr("schedule.yearbook.friend_done_all", loc)
	if not next_date.is_empty():
		return _tr("schedule.yearbook.friend_date_fmt", loc, {
			"name": _char_name(str(next_date.get("char_id", "")), loc),
			"from": str(next_date.get("from", "")),
		})
	if not expired_win.is_empty():
		return _tr("schedule.yearbook.friend_expired_fmt", loc, {
			"name": _char_name(str(expired_win.get("char_id", "")), loc),
		})
	if locked_any:
		return _tr("schedule.yearbook.friend_locked", loc)
	return ""


static func _events_summary_line(plan: Dictionary, loc: String) -> String:
	var fe_v: Variant = plan.get("fixed_events", [])
	if not (fe_v is Array):
		return ""
	var total := 0
	var played := 0
	var pending := 0
	var pending_family := false
	for ev_v in (fe_v as Array):
		if not (ev_v is Dictionary):
			continue
		total += 1
		var ev: Dictionary = ev_v
		if bool(ev.get("played", false)):
			played += 1
		elif bool(ev.get("cond_ok", true)):
			pending += 1
			if bool(ev.get("family_night", false)):
				pending_family = true
	if total == 0:
		return ""
	if played >= total:
		return _tr("schedule.yearbook.events_done_fmt", loc, {"n": played, "total": total})
	if pending > 0:
		if played > 0:
			return _tr("schedule.yearbook.events_mixed_fmt", loc, {"played": played, "total": total, "n": pending})
		if pending_family:
			return _tr("schedule.yearbook.events_pending_family_fmt", loc, {"n": pending})
		return _tr("schedule.yearbook.events_pending_fmt", loc, {"n": pending})
	if played > 0:
		# 已有触发记录、其余事件条件不满足：不能把已触发的抹掉只写“条件未满足”
		return _tr("schedule.yearbook.events_mixed_locked_fmt", loc, {"played": played, "total": total})
	return _tr("schedule.yearbook.events_locked_fmt", loc)


## 临江年鉴详情追加的本地化文本行数组（不剧透伙伴支线内容）
static func yearbook_lines(date_str: String) -> Array:
	var l := _norm_loc("")
	var ds := str(date_str).strip_edges()
	if ds == "":
		ds = _today_str()
	var p := day_plan(ds)
	var lines: Array = []
	lines.append(_night_line(str(p.get("night_mod", "normal")), l))
	var fid := str(p.get("focus_id", ""))
	if fid != "":
		lines.append(_tr("schedule.yearbook.focus_fmt", l, {"name": _char_name(fid, l), "pct": FOCUS_BONUS_PCT}))
	var fl := _friend_summary_line(p, l)
	if fl != "":
		lines.append(fl)
	var el := _events_summary_line(p, l)
	if el != "":
		lines.append(el)
	return lines


static func _friend_state_text(w: Dictionary, loc: String) -> String:
	var state := str(w.get("state", ""))
	if state == "done":
		return _tr("schedule.friend.state_done", loc)
	if state == "ready":
		return _tr("schedule.friend.state_ready", loc)
	if state == "waiting_aff":
		return _tr("schedule.friend.state_waiting_aff", loc)
	if state == "waiting_date":
		if bool(w.get("expired", false)):
			return _tr("schedule.friend.state_expired", loc)
		return _tr("schedule.friend.state_waiting_date", loc)
	return _tr("schedule.friend.state_locked_prev", loc)


static func _fixed_event_state_text(ev: Dictionary, loc: String) -> String:
	if bool(ev.get("played", false)):
		return _tr("schedule.fixed.state_played", loc)
	if not bool(ev.get("cond_ok", true)):
		return _tr("schedule.fixed.state_locked", loc)
	return _tr("schedule.fixed.state_pending", loc)


static func _slots_text(plan: Dictionary, loc: String) -> String:
	var sv: Variant = plan.get("slots_summary", [])
	if not (sv is Array):
		return ""
	var parts: Array = []
	for s_v in (sv as Array):
		if not (s_v is Dictionary):
			continue
		var s: Dictionary = s_v
		var tk := str(s.get("title_key", ""))
		var txt := _tr(tk, loc) if tk != "" and _loc_key_exists(tk, loc) else str(s.get("id", ""))
		var ex := str(s.get("exam", ""))
		if ex != "":
			var ex_key := "exam.kind." + ex
			var ex_txt := _tr(ex_key, loc) if _loc_key_exists(ex_key, loc) else ex
			txt += "（" + ex_txt + "）" if _norm_loc(loc) == "zh_CN" else " (" + ex_txt + ")"
		parts.append(txt)
	return _join(parts, " · ")


## --schedule 调试打印用多行文本（zh_CN / en）
static func format_plan(plan: Dictionary, loc: String = "zh_CN") -> String:
	var l := _norm_loc(loc)
	var p: Dictionary = plan
	if p.is_empty():
		p = day_plan("")
	var lines: Array = []
	var ds := str(p.get("date", ""))
	var wd := int(p.get("weekday", 7))
	var kind := str(p.get("day_kind", "school"))
	var wd_txt := _tr("date.weekday.%d" % wd, l)
	lines.append(_tr("schedule.log.title_fmt", l, {"date": ds, "weekday": wd_txt}))
	var kind_txt := _tr("schedule.kind." + kind, l)
	var kind_line := _tr("schedule.log.kind_fmt", l, {"kind": kind_txt})
	var exam := str(p.get("exam_kind", ""))
	if exam != "":
		var ek := "exam.kind." + exam
		var ex_txt := _tr(ek, l) if _loc_key_exists(ek, l) else exam
		kind_line += " · " + _tr("schedule.log.exam_fmt", l, {"kind": ex_txt})
	lines.append(kind_line)
	var tag := day_tag_text(ds, l)
	if tag != "":
		lines.append(_tr("schedule.log.tag_fmt", l, {"tag": tag}))
	if bool(p.get("is_key_day", false)):
		var title := _title_for_loc(p, l)
		if title == "":
			title = "-"
		lines.append(_tr("schedule.log.keyday_fmt", l, {"id": str(p.get("key_day_id", "")), "title": title}))
	var weather_key := str(p.get("weather_key", "weather.sunny"))
	lines.append(_tr("schedule.log.weather_fmt", l, {"weather": _tr(weather_key, l)}))
	lines.append(_night_line(str(p.get("night_mod", "normal")), l))
	var fid := str(p.get("focus_id", ""))
	if fid != "":
		lines.append(_tr("schedule.log.focus_fmt", l, {"name": _char_name(fid, l), "pct": FOCUS_BONUS_PCT}))
	var nb := night_brief(ds)
	lines.append(_tr("schedule.log.climb_fmt", l, {
		"used": int(nb.get("climb_used", 0)),
		"limit": int(nb.get("climb_limit", CLIMB_LIMIT_DEFAULT)),
		"remaining": int(nb.get("remaining", 0)),
		"grade": str(nb.get("sleep_grade", "-")),
	}))
	var fe_v: Variant = p.get("fixed_events", [])
	if fe_v is Array and not (fe_v as Array).is_empty():
		lines.append(_tr("schedule.log.fixed_header", l))
		for ev_v in (fe_v as Array):
			if not (ev_v is Dictionary):
				continue
			var ev: Dictionary = ev_v
			var st_txt := _fixed_event_state_text(ev, l)
			if bool(ev.get("family_night", false)):
				st_txt += _tr("schedule.fixed.family_suffix", l)
			lines.append(_tr("schedule.fixed.line_fmt", l, {
				"scene": str(ev.get("scene", "")),
				"phase": str(ev.get("phase", "")),
				"state": st_txt,
			}))
	else:
		lines.append(_tr("schedule.log.fixed_none", l))
	var fw_v: Variant = p.get("friend_windows", [])
	if fw_v is Array and not (fw_v as Array).is_empty():
		lines.append(_tr("schedule.log.friends_header", l))
		for w_v in (fw_v as Array):
			if not (w_v is Dictionary):
				continue
			var w: Dictionary = w_v
			var from_s := str(w.get("from", ""))
			var to_s := str(w.get("to", ""))
			if from_s == "":
				from_s = "-"
			if to_s == "":
				to_s = "-"
			lines.append(_tr("schedule.log.friend_line_fmt", l, {
				"name": _char_name(str(w.get("char_id", "")), l),
				"state": _friend_state_text(w, l),
				"from": from_s,
				"to": to_s,
				"need": int(w.get("need_aff", 0)),
				"cur": int(w.get("cur_aff", 0)),
			}))
	var slots_txt := _slots_text(p, l)
	if slots_txt != "":
		lines.append(_tr("schedule.log.slots_fmt", l, {"slots": slots_txt}))
	return _join(lines, "\n")
