extends Node
## 时间系统：2009 年日历（data/calendar/2009.json）+ 日期 / 星期 / 时段
##  - 起始 2009-03-01（周日，作者指定作为特殊开学第一天照常上课）
##  - 周一至周六上课；周日自由活动（城镇地图）
##  - 时段：上午 morning → 下午 afternoon → 放学后自由 after_school（仅学校）→ 晚自习 evening_study → 夜晚 night（家）→ 凌晨 late_night（潜入）

signal time_changed
signal day_changed

const CAL_PATH := "res://data/calendar/2009.json"
const START_DATE := "2009-03-01"
const SLOTS := ["morning", "afternoon", "after_school", "evening_study", "night", "late_night"]

var active := false
var days: Array = []
var index := 0
var slot := "morning"
var _date_map: Dictionary = {}


func _ready() -> void:
	_load()


func _load() -> void:
	if not FileAccess.file_exists(CAL_PATH):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAL_PATH))
	if d is Dictionary:
		days = (d as Dictionary).get("days", [])
		for i in days.size():
			if days[i] is Dictionary:
				_date_map[str(days[i].get("date", ""))] = i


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


func day_info() -> Dictionary:
	if index >= 0 and index < days.size() and days[index] is Dictionary:
		return days[index]
	return {}


func date_str() -> String:
	return str(day_info().get("date", START_DATE))


func weekday() -> int:
	return int(day_info().get("weekday", 1))


func is_school_day() -> bool:
	return bool(day_info().get("school_day", true))


func is_free_day() -> bool:
	return not is_school_day()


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
	active = bool(d.get("active", true))
	time_changed.emit()
