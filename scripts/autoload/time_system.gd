extends Node
## 时间系统：2009 年日历（data/calendar/2009.json）+ 日期 / 星期 / 时段
##  - 起始 2009-03-01（周日，作者指定作为特殊开学第一天照常上课）
##  - 周一至周六上课；周日自由活动（城镇地图）；法定节假日按 2009 国办安排放假；调休日上课；7/1–8/31 暑假
##  - 时段：上午 morning → 下午 afternoon → 放学后自由 after_school（仅学校）→ 晚自习 evening_study → 夜晚 night（家）→ 凌晨 late_night（潜入）
##  - 节假日/校历事件表：data/calendar/2009_events.json（city 数据代理生成；缺失时用内置兜底）

signal time_changed
signal day_changed

const CAL_PATH := "res://data/calendar/2009.json"
const EVENTS_PATH := "res://data/calendar/2009_events.json"
const START_DATE := "2009-03-01"
const END_DATE := "2009-11-09"
const SLOTS := ["morning", "afternoon", "after_school", "evening_study", "night", "late_night"]

## 兜底节假安排（2009 国办发明电〔2008〕42 号）：start inclusive, end inclusive
const FALLBACK_HOLIDAYS := [
	{"start": "2009-04-04", "end": "2009-04-06", "name": "清明节"},
	{"start": "2009-05-01", "end": "2009-05-03", "name": "劳动节"},
	{"start": "2009-05-28", "end": "2009-05-30", "name": "端午节"},
	{"start": "2009-10-01", "end": "2009-10-08", "name": "国庆节、中秋节"},
]
const FALLBACK_WORKDAYS := ["2009-05-31", "2009-09-27", "2009-10-10"]
const FALLBACK_SPECIAL_SCHOOL_DAYS := ["2009-03-01"]
const FALLBACK_SUMMER := {"start": "2009-07-01", "end": "2009-08-31"}

var active := false
var days: Array = []
var index := 0
var slot := "morning"
var _date_map: Dictionary = {}
# 校历事件表
var holidays: Array = []
var adjusted_workdays: Array = []
var special_school_days: Array = []
var summer := {"start": "2009-07-01", "end": "2009-08-31"}
var exam_days: Dictionary = {}
var festivals: Dictionary = {}
var solar_terms: Dictionary = {}
var key_days: Dictionary = {}


func _ready() -> void:
	_load()


func _load() -> void:
	if FileAccess.file_exists(CAL_PATH):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAL_PATH))
		if d is Dictionary:
			days = (d as Dictionary).get("days", [])
			for i in days.size():
				if days[i] is Dictionary:
					_date_map[str(days[i].get("date", ""))] = i
	_load_events()


func _load_events() -> void:
	holidays = FALLBACK_HOLIDAYS.duplicate(true)
	adjusted_workdays = FALLBACK_WORKDAYS.duplicate()
	special_school_days = FALLBACK_SPECIAL_SCHOOL_DAYS.duplicate()
	summer = FALLBACK_SUMMER.duplicate()
	exam_days = {"2009-04-19": "midterm", "2009-06-29": "final", "2009-06-30": "final", "2009-09-27": "monthly"}
	festivals = {}
	solar_terms = {}
	key_days = {}
	if not FileAccess.file_exists(EVENTS_PATH):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(EVENTS_PATH))
	if not (d is Dictionary):
		return
	var dd: Dictionary = d
	if dd.get("holidays") is Array and not (dd["holidays"] as Array).is_empty():
		holidays = dd["holidays"]
	if dd.get("adjusted_workdays") is Array:
		adjusted_workdays = dd["adjusted_workdays"]
	if dd.get("special_school_days") is Array:
		special_school_days = dd["special_school_days"]
	if dd.get("summer") is Dictionary:
		summer = dd["summer"]
	if dd.get("exam_days") is Dictionary:
		exam_days = dd["exam_days"]
	if dd.get("festivals") is Dictionary:
		festivals = dd["festivals"]
	if dd.get("solar_terms") is Dictionary:
		solar_terms = dd["solar_terms"]
	if dd.get("key_days") is Dictionary:
		key_days = dd["key_days"]


func reset() -> void:
	active = false
	index = int(_date_map.get(START_DATE, 0))
	slot = "morning"
	time_changed.emit()


func begin(date_str: String = START_DATE, slot_name: String = "morning") -> void:
	active = true
	index = clampi(int(_date_map.get(date_str, _date_map.get(START_DATE, 0))), 0, maxi(0, days.size() - 1))
	slot = slot_name
	time_changed.emit()


func set_date(date_str: String) -> void:
	if _date_map.has(date_str):
		index = int(_date_map[date_str])
		time_changed.emit()


func day_info() -> Dictionary:
	if index >= 0 and index < days.size() and days[index] is Dictionary:
		return days[index]
	return {}


func date_str() -> String:
	return str(day_info().get("date", START_DATE))


func weekday() -> int:
	return int(day_info().get("weekday", 1))


func _in_range(date: String, start: String, end: String) -> bool:
	return date >= start and date <= end


func holiday_info(date: String = "") -> Dictionary:
	var ds := date if date != "" else date_str()
	for h in holidays:
		if h is Dictionary and _in_range(ds, str(h.get("start", "")), str(h.get("end", ""))):
			return h
	return {}


func is_holiday(date: String = "") -> bool:
	return not holiday_info(date).is_empty()


func is_summer(date: String = "") -> bool:
	var ds := date if date != "" else date_str()
	if summer is Dictionary and str(summer.get("start", "")) != "":
		return _in_range(ds, str(summer.get("start", "")), str(summer.get("end", "")))
	return false


## 校历类型：school（上课）/ weekend（周日）/ holiday（法定假日）/ summer（暑假）
func day_kind(date: String = "") -> String:
	var ds := date if date != "" else date_str()
	if special_school_days.has(ds) or adjusted_workdays.has(ds):
		return "school"
	if is_holiday(ds):
		return "holiday"
	if is_summer(ds):
		return "summer"
	var wd := weekday() if date == "" else _weekday_of(ds)
	return "school" if wd >= 1 and wd <= 6 else "weekend"


func _weekday_of(ds: String) -> int:
	if date_str() == ds:
		return weekday()
	var idx := int(_date_map.get(ds, -1))
	if idx >= 0 and idx < days.size() and days[idx] is Dictionary:
		return int(days[idx].get("weekday", 7))
	return 7


func is_school_day(date: String = "") -> bool:
	return day_kind(date) == "school"


func is_free_day(date: String = "") -> bool:
	return not is_school_day(date)


func exam_kind(date: String = "") -> String:
	var ds := date if date != "" else date_str()
	return str(exam_days.get(ds, ""))


func is_exam_day(date: String = "") -> bool:
	return exam_kind(date) != ""


func key_day_id(date: String = "") -> String:
	var ds := date if date != "" else date_str()
	return str(key_days.get(ds, ""))


func event_name(date: String = "") -> String:
	var ds := date if date != "" else date_str()
	if festivals.has(ds):
		return str(festivals[ds])
	if solar_terms.has(ds):
		return str(solar_terms[ds])
	var h := holiday_info(ds)
	if not h.is_empty():
		return str(h.get("name", ""))
	return ""


func lunar() -> String:
	return str(day_info().get("lunar", ""))


func festival() -> String:
	return str(day_info().get("festival", ""))


func set_slot(s: String) -> void:
	if not SLOTS.has(s):
		return
	slot = s
	time_changed.emit()


func advance_slot() -> void:
	var i := SLOTS.find(slot)
	if i >= 0 and i < SLOTS.size() - 1:
		slot = SLOTS[i + 1]
	time_changed.emit()


func next_day() -> void:
	index = mini(index + 1, days.size() - 1)
	slot = "morning"
	time_changed.emit()
	day_changed.emit()


func add_days(n: int) -> bool:
	var before := index
	index = clampi(index + n, 0, days.size() - 1)
	slot = "morning"
	if index != before:
		time_changed.emit()
		day_changed.emit()
	return index != before


func date_index() -> int:
	return index


func days_between(a: String, b: String) -> int:
	if not _date_map.has(a) or not _date_map.has(b):
		return 0
	return int(_date_map[b]) - int(_date_map[a])


func time_text() -> String:
	if days.is_empty():
		return ""
	var parts := date_str().split("-")
	if parts.size() < 3:
		return date_str()
	var loc := get_node_or_null("/root/Loc")
	if loc != null:
		return str(loc.t("time.date_fmt", {
			"y": parts[0],
			"m": int(parts[1]),
			"d": int(parts[2]),
			"weekday": loc.t("date.weekday.%d" % weekday()),
			"slot": loc.t("date.slot." + slot),
		}))
	return date_str()


func to_dict() -> Dictionary:
	return {"index": index, "slot": slot, "active": active}


func from_dict(d: Dictionary) -> void:
	index = clampi(int(d.get("index", 0)), 0, maxi(0, days.size() - 1))
	slot = str(d.get("slot", "morning"))
	if not SLOTS.has(slot):
		slot = "morning"
	active = bool(d.get("active", true))
	time_changed.emit()
	day_changed.emit()
