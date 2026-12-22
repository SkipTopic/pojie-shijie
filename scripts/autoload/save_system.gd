extends Node
## 存档系统：只在存档点使用（镜中大厅终端 / 家里书桌 / 日常镜中大厅终端）；3 个槽位
## 设置面板里没有存档按钮（作者要求：不能随时自由存档）
## 明文存档：UTF-8 可读 JSON（2 空格缩进 + 换行，对应 Unity JsonUtility.ToJson(obj, true)），
## 不使用任何加密/二进制/混淆方式；可直接用记事本 / VS Code 打开查看或备份。
## 路径：
##  - Windows / 其他桌面：user://save_N.json（%APPDATA%\Godot\app_userdata\破裂的世界\）
##  - Android：使用应用外部专属目录 Android/data/com.pojieshijie.mobile/files/save_N.json
##    （等价于 Unity 的 Application.persistentDataPath，文件管理器可在 Android/data 下直接看到）
##    Godot 默认 user:// 是应用内部私有目录 /data/user/0/<包名>/files（文件管理器不可见），
##    这里通过 OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP, false) 拿到 Context.getExternalFilesDir(null)。

const SLOTS := 3
const PATH_FMT := "save_%d.json"
const LEGACY_PATH_FMT := "user://save_%d.json"
const VERSION := 1
const READABLE_JSON := true    # true = 明文缩进 JSON（对应 Unity JsonUtility.ToJson(obj, true)）；false = 单行
const PRETTY_INDENT := "  "    # 2 空格缩进，方便用记事本 / VS Code 直接查看

var _base_dir := "user://"


func _ready() -> void:
	_base_dir = _resolve_save_dir()
	_ensure_dir(_base_dir)
	_migrate_legacy_to_external()


## 存档目录：Android 用外部专属目录（Android/data/<包名>/files/），其它平台维持 user://
func _resolve_save_dir() -> String:
	if OS.get_name() == "Android":
		# Godot Android 实现：shared_storage=false 时调用 Context.getExternalFilesDir(null)
		var ext := OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP, false)
		if ext != "":
			var p := ext.replace("\\", "/")
			if not p.ends_with("/"):
				p += "/"
			if _ensure_dir(p):
				return p
	return "user://"


func _ensure_dir(dir_path: String) -> bool:
	var abs_path := _abs(dir_path)
	if DirAccess.dir_exists_absolute(abs_path):
		return true
	var err := DirAccess.make_dir_recursive_absolute(abs_path)
	return err == OK or DirAccess.dir_exists_absolute(abs_path)


func _abs(p: String) -> String:
	if p.begins_with("user://") or p.begins_with("res://"):
		return ProjectSettings.globalize_path(p)
	return p


func save_dir() -> String:
	return _base_dir


func slot_path(slot: int) -> String:
	return _base_dir + (PATH_FMT % slot)


func _legacy_slot_path(slot: int) -> String:
	return LEGACY_PATH_FMT % slot


## 旧版内部 user:// 存档迁移到外部可见目录（Android 升级到 v1.7.1 时自动搬运一次）
func _migrate_legacy_to_external() -> void:
	if _base_dir == "user://":
		return
	for s in range(1, SLOTS + 1):
		var dst := slot_path(s)
		var src := _legacy_slot_path(s)
		if FileAccess.file_exists(dst) or not FileAccess.file_exists(src):
			continue
		var txt := FileAccess.get_file_as_string(src)
		if txt == "":
			continue
		var f := FileAccess.open(dst, FileAccess.WRITE)
		if f != null:
			f.store_string(txt)
			f.flush()
			f.close()


func has_slot(slot: int) -> bool:
	if FileAccess.file_exists(slot_path(slot)):
		return true
	if _base_dir != "user://" and FileAccess.file_exists(_legacy_slot_path(slot)):
		return true
	return false


func read_slot(slot: int) -> Dictionary:
	var path := slot_path(slot)
	if not FileAccess.file_exists(path):
		if _base_dir != "user://" and FileAccess.file_exists(_legacy_slot_path(slot)):
			path = _legacy_slot_path(slot)
		else:
			return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if d is Dictionary:
		return d
	return {}


func write_slot(slot: int, data: Dictionary) -> bool:
	var d := data.duplicate(true)
	d["version"] = VERSION
	d["saved_at"] = Time.get_datetime_string_from_system(false, true)
	d["saved_unix"] = Time.get_unix_time_from_system()
	# 先写临时文件再替换，避免写到一半崩溃/磁盘满把旧存档写坏
	_ensure_dir(_base_dir)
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
		DirAccess.remove_absolute(_abs(tmp))
		return false
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(_abs(path))
	var rerr := DirAccess.rename_absolute(_abs(tmp), _abs(path))
	if rerr != OK:
		DirAccess.remove_absolute(_abs(tmp))
		return false
	return true


func delete_slot(slot: int) -> bool:
	var ok := true
	var p := slot_path(slot)
	if FileAccess.file_exists(p):
		if DirAccess.remove_absolute(_abs(p)) != OK:
			ok = false
	if _base_dir != "user://":
		var lp := _legacy_slot_path(slot)
		if FileAccess.file_exists(lp):
			if DirAccess.remove_absolute(_abs(lp)) != OK:
				ok = false
	return ok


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
