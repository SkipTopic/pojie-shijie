extends Node
## 存档系统：只在存档点使用（镜中大厅终端 / 家里书桌 / 日常镜中大厅终端）；3 个槽位，存 user://save_N.json
## 设置面板里没有存档按钮（作者要求：不能随时自由存档）
## 明文存档：UTF-8 可读 JSON（2 空格缩进 + 换行，对应 Unity JsonUtility.ToJson(obj, true)），
## 不使用任何加密/二进制/混淆方式；可直接用记事本/VS Code 打开查看或备份。

const SLOTS := 3
const PATH_FMT := "user://save_%d.json"
const VERSION := 1
const READABLE_JSON := true    # true = 明文缩进 JSON（对应 Unity JsonUtility.ToJson(obj, true)）；false = 单行
const PRETTY_INDENT := "  "    # 2 空格缩进，方便用记事本 / VS Code 直接查看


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
	d["saved_unix"] = Time.get_unix_time_from_system()
	# 先写临时文件再替换，避免写到一半崩溃/磁盘满把旧存档写坏
	var path := slot_path(slot)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	var text := JSON.stringify(d, PRETTY_INDENT if READABLE_JSON else "")
	if not text.ends_with("\n"):
		text += "\n"
	f.store_string(text)
	f.flush()
	var err := f.get_error()
	f.close()
	if err != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return false
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var rerr := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))
	if rerr != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return false
	return true


func delete_slot(slot: int) -> bool:
	if not has_slot(slot):
		return true
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(slot_path(slot))) == OK


func latest_slot() -> int:
	var best := -1
	var best_t := -1.0
	var best_s := ""
	for s in range(1, SLOTS + 1):
		var d := read_slot(s)
		if d.is_empty():
			continue
		var t := float(d.get("saved_unix", -1.0))
		var st := str(d.get("saved_at", ""))
		if best == -1 or t > best_t or (t == best_t and st > best_s):
			best_t = t
			best_s = st
			best = s
	return best


func slot_summary(slot: int) -> Dictionary:
	var d := read_slot(slot)
	if d.is_empty():
		return {"empty": true}
	var date_text := str(d.get("date_text", ""))
	if date_text == "":
		date_text = str(d.get("story_date", ""))
	return {
		"empty": false,
		"saved_at": str(d.get("saved_at", "")),
		"date": date_text,
		"place": str(d.get("place_key", "")),
		"hp": int(d.get("hp", 0)),
	}
