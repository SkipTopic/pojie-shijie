extends Node
## 存档系统：只在存档点使用（镜中大厅终端 / 家里书桌）；3 个槽位，存 user://save_N.json
## 设置面板里没有存档按钮（作者要求：不能随时自由存档）

const SLOTS := 3
const PATH_FMT := "user://save_%d.json"
const VERSION := 1


func slot_path(slot: int) -> String:
	return PATH_FMT % slot


func has_slot(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))


func read_slot(slot: int) -> Dictionary:
	if not has_slot(slot):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(slot_path(slot)))
	if d is Dictionary:
		return d
	return {}


func write_slot(slot: int, data: Dictionary) -> bool:
	var d := data.duplicate(true)
	d["version"] = VERSION
	d["saved_at"] = Time.get_datetime_string_from_system(false, true)
	var f := FileAccess.open(slot_path(slot), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d, "  "))
	f.close()
	return true


func delete_slot(slot: int) -> void:
	if has_slot(slot):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot_path(slot)))


func latest_slot() -> int:
	var best := -1
	var best_t := ""
	for s in range(1, SLOTS + 1):
		var d := read_slot(s)
		if d.is_empty():
			continue
		var t := str(d.get("saved_at", ""))
		if t >= best_t:
			best_t = t
			best = s
	return best


func slot_summary(slot: int) -> Dictionary:
	var d := read_slot(slot)
	if d.is_empty():
		return {"empty": true}
	return {
		"empty": false,
		"saved_at": str(d.get("saved_at", "")),
		"date": str(d.get("date_text", "")),
		"place": str(d.get("place_key", "")),
		"hp": int(d.get("hp", 0)),
	}
