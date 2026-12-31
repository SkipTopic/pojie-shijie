extends Node
## 存档系统：只在存档点使用（镜中大厅终端 / 家里书桌 / 学校中间花园小猫 / 日常镜中大厅终端）；15 个槽位，存 user://save_N.json
## 设置面板里没有存档按钮（作者要求：不能随时自由存档）
## 明文存档：UTF-8 可读 JSON（2 空格缩进 + 换行，对应 Unity JsonUtility.ToJson(obj, true)），
## 不使用任何加密/二进制/混淆方式；可直接用记事本 / VS Code 打开查看或备份。
## 版本兼容规则：高版本游戏可读取旧版本存档（VERSION 升级只追加字段/做兜底），
## 低版本游戏读取更高版本的存档（version 更高或 game_version 更高）会拒绝并提示“请更新游戏”。
## 导出/导入（v1.8.1）：导出把存档写成带版本号的明文 JSON 文件，直接放到 Android 可见的导出目录
##   Android：/storage/emulated/0/Android/data/com.pojieshijie.mobile/files/export_slot_<槽位>_<时间>.json
##   桌面：user://exports/export_slot_<槽位>_<时间>.json
## 导入时扫描导出目录里的 export_*.json 文件，选中后导入指定槽位（校验版本与结构）。

const SLOTS := 15
const PATH_FMT := "user://save_%d.json"   # 默认路径格式；实际路径由 WritableData 解析（user:// 不可写时回退 exe 同目录 save_data/）
const WritableData := preload("res://scripts/systems/writable_data.gd")
const VERSION := 2                 # 存档结构版本（v1.7 及以前为 1）
const MIN_READABLE_VERSION := 1
const EXPORT_FORMAT := "pojie_save_export"
const EXPORT_FORMAT_VERSION := 1
const EXPORT_FILE_PREFIX := "export_slot_"
const READABLE_JSON := true        # true = 明文缩进 JSON（对应 Unity JsonUtility.ToJson(obj, true)）；false = 单行
const PRETTY_INDENT := "  "        # 2 空格缩进，方便用记事本 / VS Code 直接查看
const ENDING_RECORD_PATH := "user://ending_record.json"   # 结局通关记录（二周目「陆昭的批注」解锁判定用；明文 JSON）

var _export_dir := "user://exports/"


func _ready() -> void:
	_export_dir = _resolve_export_dir()
	_ensure_dir(_export_dir)


## 导出目录：Android 用应用外部专属目录（文件管理器可见的 Android/data/<包名>/files/），其它平台 user://exports/
func _resolve_export_dir() -> String:
	if OS.get_name() == "Android":
		var ext := OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP, false)
		if ext != "":
			var p := ext.replace("\\", "/")
			if not p.ends_with("/"):
				p += "/"
			if _ensure_dir(p):
				return p
	return WritableData.make_path("exports/")


func _ensure_dir(dir_path: String) -> bool:
	var abs_path := _abs(dir_path)
	if DirAccess.dir_exists_absolute(abs_path):
		return true
	var err := DirAccess.make_dir_recursive_absolute(abs_path)
	return err == OK or DirAccess.dir_exists_absolute(abs_path)


func _abs(p: String) -> String:
	return WritableData.abs_path(p)


func game_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "1.8.1"))


func export_dir() -> String:
	return _export_dir


## 给界面显示用的短路径（Android 显示 Android/data/.../files/）
func export_dir_display() -> String:
	var d := _export_dir
	var idx := d.find("Android/data/")
	if idx >= 0:
		return d.substr(idx)
	return d


func slot_path(slot: int) -> String:
	return WritableData.make_path("save_%d.json" % slot)


func _slot_read_paths(slot: int) -> Array:
	return WritableData.read_candidates("save_%d.json" % slot)


## 读取候选路径（写目录 + 回退模式下的旧 user:// 路径），供读档/测试备份使用
func slot_read_paths(slot: int) -> Array:
	return _slot_read_paths(slot)


func has_slot(slot: int) -> bool:
	for p in _slot_read_paths(slot):
		if FileAccess.file_exists(str(p)):
			return true
	return false


func read_slot(slot: int) -> Dictionary:
	var best: Dictionary = {}
	var best_t := -1.0e18
	for p in _slot_read_paths(slot):
		var path := str(p)
		if not FileAccess.file_exists(path):
			continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if d is Dictionary:
			var t := float((d as Dictionary).get("saved_unix", 0.0))
			if best.is_empty() or t >= best_t:
				best = d
				best_t = t
	return best


## 写入文本文件：优先 .tmp + rename 原子写；受限目录（如 Windows 低完整性/禁止删除子项）rename 失败时回退直接覆盖写
func _write_text_file(path: String, text: String) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
		f.flush()
		var err := f.get_error()
		f.close()
		if err == OK:
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(_abs(path))
			var rerr := DirAccess.rename_absolute(_abs(tmp), _abs(path))
			if rerr == OK:
				return true
			push_warning("SaveSystem: rename failed err=%d path=%s" % [rerr, path])
			DirAccess.remove_absolute(_abs(tmp))
		else:
			push_warning("SaveSystem: write tmp failed err=%d path=%s" % [err, tmp])
			DirAccess.remove_absolute(_abs(tmp))
	else:
		push_warning("SaveSystem: open tmp failed err=%d path=%s" % [FileAccess.get_open_error(), tmp])
	# 回退：直接写最终文件（覆盖已有内容，不依赖临时文件/重命名）
	var f2 := FileAccess.open(path, FileAccess.WRITE)
	if f2 == null:
		push_warning("SaveSystem: direct open failed err=%d path=%s" % [FileAccess.get_open_error(), path])
		return false
	f2.store_string(text)
	f2.flush()
	var err2 := f2.get_error()
	f2.close()
	if err2 != OK:
		push_warning("SaveSystem: direct write failed err=%d path=%s" % [err2, path])
		return false
	return true


func write_slot(slot: int, data: Dictionary) -> bool:
	var d := data.duplicate(true)
	d["version"] = VERSION
	d["game_version"] = game_version()
	d["saved_at"] = Time.get_datetime_string_from_system(false, true)
	d["saved_unix"] = Time.get_unix_time_from_system()
	var text := JSON.stringify(d, PRETTY_INDENT if READABLE_JSON else "")
	if not text.ends_with("\n"):
		text += "\n"
	return _write_text_file(slot_path(slot), text)


# ---------------------------------------------------------------- 结局通关记录（二周目钩子；独立明文 JSON，与存档槽位无关）

func ending_record_path() -> String:
	return WritableData.make_path("ending_record.json")


func _ending_read_paths() -> Array:
	return WritableData.read_candidates("ending_record.json")


## 读取结局记录；不存在/损坏时返回 {"endings": [], "count": 0}
func read_ending_record() -> Dictionary:
	var found := ""
	for p in _ending_read_paths():
		if FileAccess.file_exists(str(p)):
			found = str(p)
			break
	if found == "":
		return {"endings": [], "count": 0}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(found))
	if not (parsed is Dictionary):
		return {"endings": [], "count": 0}
	var d: Dictionary = (parsed as Dictionary).duplicate(true)
	var out: Dictionary = d
	if not (out.get("endings") is Array):
		out["endings"] = []
	out["count"] = int(out.get("count", 0))
	return out


## 写入结局记录（明文 2 空格缩进 JSON + 换行；先写 .tmp 再替换，原子写）
func write_ending_record(data: Dictionary) -> bool:
	var d := data.duplicate(true)
	if not (d.get("endings") is Array):
		d["endings"] = []
	d["count"] = int(d.get("count", 0))
	d["updated_at"] = Time.get_datetime_string_from_system(false, true)
	var text := JSON.stringify(d, PRETTY_INDENT if READABLE_JSON else "")
	if not text.ends_with("\n"):
		text += "\n"
	return _write_text_file(ending_record_path(), text)


## 记录一次通关结局（endings 去重追加 mode；count 每次 +1）；失败静默（不影响结局流程）
func record_ending(mode: String) -> void:
	var m := mode.strip_edges()
	if m == "":
		return
	var rec := read_ending_record()
	var endings: Array = rec.get("endings", [])
	if not endings.has(m):
		endings.append(m)
	rec["endings"] = endings
	rec["count"] = int(rec.get("count", 0)) + 1
	rec["last_ending"] = m
	rec["last_at"] = Time.get_datetime_string_from_system(false, true)
	write_ending_record(rec)


## 是否已有任意通关结局（二周目解锁判定用）
func has_any_ending() -> bool:
	var rec := read_ending_record()
	if int(rec.get("count", 0)) > 0:
		return true
	var endings: Variant = rec.get("endings", [])
	return endings is Array and not (endings as Array).is_empty()


func delete_slot(slot: int) -> bool:
	var removed_all := true
	for p in _slot_read_paths(slot):
		var path := str(p)
		if not FileAccess.file_exists(path):
			continue
		if DirAccess.remove_absolute(_abs(path)) != OK:
			removed_all = false
	return removed_all


func latest_slot() -> int:
	var best := -1
	var best_t := -1.0
	var best_s := ""
	for s in range(1, SLOTS + 1):
		var d := read_slot(s)
		if d.is_empty():
			continue
		if not bool(check_save_data(d).get("ok", false)):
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
	return _summary_from_data(d)


## 存档字典 → 摘要（slot_summary / 导出文件列表共用；只读，不修改 d）。
## v2.7 只追加字段：旧档缺 level/max_hp/mirror_floor/party_ids/play_seconds 等时给默认值，不改存档结构/版本校验。
func _summary_from_data(d: Dictionary) -> Dictionary:
	var game: Dictionary = {}
	if d.get("game") is Dictionary:
		game = d.get("game", {})
	var stats: Dictionary = {}
	if game.get("stats") is Dictionary:
		stats = game.get("stats", {})
	var date_text := str(d.get("date_text", ""))
	if date_text == "":
		date_text = str(d.get("story_date", ""))
	var chk := check_save_data(d)
	var hp := maxi(0, _num_int(d.get("hp", 0), 0))
	var max_hp := _num_int(stats.get("max_hp", 100), 100)
	if max_hp <= 0:
		max_hp = 100
	var level := maxi(1, _num_int(game.get("level", 1), 1))
	var mirror_floor := maxi(0, _num_int(game.get("mirror_floor", 0), 0))
	var currency := maxi(0, _num_int(game.get("currency", 0), 0))
	var hall_daily_floor := maxi(0, _num_int(d.get("hall_daily_floor", 0), 0))
	return {
		"empty": false,
		"saved_at": str(d.get("saved_at", "")),
		"date": date_text,
		"place": str(d.get("place_key", "")),
		"hp": hp,
		"compatible": bool(chk.get("ok", false)),
		"error": str(chk.get("error", "")),
		"error_args": chk.get("args", {}),
		"save_version": _num_int(d.get("version", 1), 1),
		"game_version": str(d.get("game_version", "")),
		# ---- v2.7 存档摘要追加字段（旧档缺字段时给默认值）----
		"level": level,
		"max_hp": max_hp,
		"mirror_floor": mirror_floor,
		"currency": currency,
		"party_ids": _norm_party_ids(game.get("party_ids", [])),
		"play_seconds": maxf(0.0, _num_float(d.get("play_seconds", 0.0), 0.0)),
		"stage": str(d.get("stage", "")),
		"daily3d_phase": str(d.get("daily3d_phase", "")),
		"story_mode": bool(d.get("story_mode", false)),
		"hall_state": str(d.get("hall_state", "")),
		"hall_daily_active": bool(d.get("hall_daily_active", false)),
		"place_args": {"floor": mirror_floor, "hall_floor": hall_daily_floor},
	}


## 把游玩秒数格式化为 mm:ss（≥1 小时显示 h:mm:ss；负数/无效值按 0 处理）
static func format_playtime(seconds: Variant) -> String:
	var total := int(floor(maxf(0.0, _num_float(seconds, 0.0))))
	var h := int(floor(float(total) / 3600.0))
	var m := int(floor(float(total % 3600) / 60.0))
	var s := total % 60
	if h > 0:
		return "%d:%02d:%02d" % [h, m, s]
	return "%02d:%02d" % [m, s]


## 安全转 int（JSON 读回的数字可能是 float/字符串；非法值回退默认值）
static func _num_int(v: Variant, def: int = 0) -> int:
	if v is int:
		return int(v)
	if v is float:
		var ff := float(v)
		if is_nan(ff) or is_inf(ff):
			return def
		return int(ff)
	if v is bool:
		return 1 if v else 0
	if v is String:
		var s := (v as String).strip_edges()
		if s.is_valid_int():
			return int(s)
		if s.is_valid_float():
			var f := float(s)
			if not is_nan(f) and not is_inf(f):
				return int(f)
	return def


## 安全转 float（非法/NaN/Inf 回退默认值）
static func _num_float(v: Variant, def: float = 0.0) -> float:
	var f := def
	if v is int:
		f = float(v)
	elif v is float:
		f = float(v)
	elif v is String:
		var s := (v as String).strip_edges()
		if s.is_valid_float() or s.is_valid_int():
			f = float(s)
	if is_nan(f) or is_inf(f):
		return def
	return f


## 队伍 id 数组规范化：字符串化、去空、去重、保序（非法/缺失 → []）
static func _norm_party_ids(v: Variant) -> Array:
	var out: Array = []
	if not (v is Array):
		return out
	for item in (v as Array):
		if item == null:
			continue
		var s := str(item).strip_edges()
		if s == "" or out.has(s):
			continue
		out.append(s)
	return out


# ---------------------------------------------------------------- 版本兼容（高版本兼容低版本，低版本拒绝高版本）

static func _version_tuple(v: String) -> Array:
	var out: Array = []
	for part in v.split("."):
		var s := str(part).strip_edges()
		out.append(int(s) if s.is_valid_int() else 0)
	return out


## 返回 -1 / 0 / 1（a < b / a == b / a > b），支持 "1.8"、"1.10.2" 这类版本号
static func version_compare(a: String, b: String) -> int:
	var ta := _version_tuple(a)
	var tb := _version_tuple(b)
	var n := maxi(ta.size(), tb.size())
	for i in n:
		var x := int(ta[i]) if i < ta.size() else 0
		var y := int(tb[i]) if i < tb.size() else 0
		if x < y:
			return -1
		if x > y:
			return 1
	return 0


## 校验存档是否可被当前游戏版本读取。返回 {ok, error(key), args}
func check_save_data(d: Dictionary) -> Dictionary:
	if d.is_empty():
		return {"ok": false, "error": "save.err_empty", "args": {}}
	var sv := int(d.get("version", 1))
	if sv < MIN_READABLE_VERSION:
		return {"ok": false, "error": "save.err_old_version", "args": {"save_v": sv, "game_v": game_version()}}
	if sv > VERSION:
		return {"ok": false, "error": "save.err_newer_version", "args": {"save_v": sv, "game_v": game_version()}}
	var gv := str(d.get("game_version", ""))
	if gv != "" and version_compare(gv, game_version()) > 0:
		return {"ok": false, "error": "save.err_newer_game", "args": {"save_game": gv, "game_v": game_version()}}
	if not (d.get("game") is Dictionary) or not (d.get("time") is Dictionary):
		return {"ok": false, "error": "save.err_corrupt", "args": {}}
	return {"ok": true, "error": "", "args": {}}


## 把槽位存档包装成可导出的明文 JSON 文本（包含格式/存档版本/游戏版本）
func build_export_text(slot: int) -> String:
	var d := read_slot(slot)
	if d.is_empty():
		return ""
	var payload := {
		"format": EXPORT_FORMAT,
		"export_format_version": EXPORT_FORMAT_VERSION,
		"save_version": int(d.get("version", 1)),
		"game_version": str(d.get("game_version", "")),
		"exported_by": game_version(),
		"exported_at": Time.get_datetime_string_from_system(false, true),
		"data": d,
	}
	var text := JSON.stringify(payload, PRETTY_INDENT if READABLE_JSON else "")
	if not text.ends_with("\n"):
		text += "\n"
	return text


## 解析导入文本：支持导出的包装格式，也支持直接粘贴原始 save_N.json
func parse_export_text(text: String) -> Dictionary:
	var t := text.strip_edges()
	if t == "":
		return {"ok": false, "error": "save.err_import_empty", "args": {}}
	var j := JSON.new()
	if j.parse(t) != OK:
		return {"ok": false, "error": "save.err_import_json", "args": {}}
	var parsed: Variant = j.data
	if not (parsed is Dictionary):
		return {"ok": false, "error": "save.err_import_json", "args": {}}
	var root: Dictionary = parsed
	var data: Dictionary = root
	if str(root.get("format", "")) == EXPORT_FORMAT:
		var dv: Variant = root.get("data", null)
		if not (dv is Dictionary):
			return {"ok": false, "error": "save.err_corrupt", "args": {}}
		var wsv := int(root.get("save_version", 0))
		var cwsv := int(root.get("export_format_version", 0))
		if cwsv > EXPORT_FORMAT_VERSION:
			return {"ok": false, "error": "save.err_newer_version", "args": {"save_v": wsv, "game_v": game_version()}}
		if wsv > VERSION:
			return {"ok": false, "error": "save.err_newer_version", "args": {"save_v": wsv, "game_v": game_version()}}
		var wgv := str(root.get("game_version", ""))
		if wgv != "" and version_compare(wgv, game_version()) > 0:
			return {"ok": false, "error": "save.err_newer_game", "args": {"save_game": wgv, "game_v": game_version()}}
		data = dv
	var chk := check_save_data(data)
	if not bool(chk.get("ok", false)):
		return chk
	return {"ok": true, "error": "", "args": {}, "data": data}


## 导入文本到指定槽位（校验版本/结构 → 写入；新版本写入时会更新为当前版本号）
func import_text_to_slot(slot: int, text: String) -> Dictionary:
	var parsed := parse_export_text(text)
	if not bool(parsed.get("ok", false)):
		return parsed
	var data: Dictionary = (parsed.get("data", {}) as Dictionary).duplicate(true)
	var ok := write_slot(slot, data)
	if not ok:
		return {"ok": false, "error": "ui.common.error", "args": {}}
	return {"ok": true, "error": "", "args": {}, "slot": slot}


## 把槽位存档导出为独立文件（明文 JSON + 版本号），写到导出目录；返回 {ok, path, name, display_path}
func export_slot_to_file(slot: int) -> Dictionary:
	var text := build_export_text(slot)
	if text == "":
		return {"ok": false, "error": "save.err_empty", "args": {}}
	_ensure_dir(_export_dir)
	var stamp := Time.get_datetime_string_from_system(false, true).replace("-", "").replace(":", "").replace(" ", "_")
	var base := "%s%d_%s" % [EXPORT_FILE_PREFIX, slot, stamp]
	var fname := base + ".json"
	var n := 2
	while FileAccess.file_exists(_export_dir + fname):
		fname = "%s_%d.json" % [base, n]
		n += 1
	var path := _export_dir + fname
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": "ui.common.error", "args": {}}
	f.store_string(text)
	f.flush()
	var err := f.get_error()
	f.close()
	if err != OK:
		return {"ok": false, "error": "ui.common.error", "args": {}}
	return {"ok": true, "error": "", "args": {}, "path": path, "name": fname, "display_path": export_dir_display() + fname}


## 扫描导出目录里的 export_*.json；返回按修改时间倒序的数组
## 每项含 name/path/ok/error/date/slot/game_version/save_version（旧字段）+ v2.7 摘要字段 level/mirror_floor/place/place_args/hp/max_hp/party_ids/play_seconds
func list_export_files() -> Array:
	var out: Array = []
	if not DirAccess.dir_exists_absolute(_abs(_export_dir)):
		return out
	var da := DirAccess.open(_abs(_export_dir))
	if da == null:
		return out
	for f_v in da.get_files():
		var fname := str(f_v)
		if not fname.begins_with(EXPORT_FILE_PREFIX) or not fname.ends_with(".json"):
			continue
		var path := _export_dir + fname
		var abs_path := _abs(path)
		var txt := FileAccess.get_file_as_string(abs_path)
		var parsed := parse_export_text(txt)
		var info := {
			"name": fname, "path": path, "mtime": int(FileAccess.get_modified_time(abs_path)),
			"ok": bool(parsed.get("ok", false)), "error": str(parsed.get("error", "")),
			"error_args": parsed.get("args", {}), "date": "", "slot": 0,
			"game_version": "", "save_version": 0,
			# v2.7：导出文件摘要追加字段（旧导出文件/旧档缺字段给默认值；原有字段不变）
			"level": 1, "mirror_floor": 0, "place": "", "place_args": {},
			"hp": 0, "max_hp": 100, "party_ids": [], "play_seconds": 0.0,
		}
		var parts := fname.split("_")
		if parts.size() >= 3 and parts[2].is_valid_int():
			info["slot"] = int(parts[2])
		if bool(info["ok"]):
			var data: Dictionary = parsed.get("data", {})
			var sm := _summary_from_data(data)
			info["date"] = str(sm.get("date", ""))
			info["game_version"] = str(data.get("game_version", ""))
			info["save_version"] = int(sm.get("save_version", 1))
			info["level"] = int(sm.get("level", 1))
			info["mirror_floor"] = int(sm.get("mirror_floor", 0))
			info["place"] = str(sm.get("place", ""))
			info["place_args"] = sm.get("place_args", {})
			info["hp"] = int(sm.get("hp", 0))
			info["max_hp"] = int(sm.get("max_hp", 100))
			info["party_ids"] = sm.get("party_ids", [])
			info["play_seconds"] = float(sm.get("play_seconds", 0.0))
		out.append(info)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.get("mtime", 0)) == int(b.get("mtime", 0)):
			return str(a.get("name", "")) > str(b.get("name", ""))
		return int(a.get("mtime", 0)) > int(b.get("mtime", 0)))
	return out


## 从导出文件导入到指定槽位
func import_file_to_slot(slot: int, path: String) -> Dictionary:
	if path == "" or not FileAccess.file_exists(path):
		return {"ok": false, "error": "save.err_import_empty", "args": {}}
	return import_text_to_slot(slot, FileAccess.get_file_as_string(path))
