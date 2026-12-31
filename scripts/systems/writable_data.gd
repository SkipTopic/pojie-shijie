extends RefCounted
## 可写数据目录解析（存档 / 设置 / 导出 / 结局记录共用）：
##  - 正常情况下用 user://（%APPDATA%\Godot\app_userdata\<项目名> 或 Android 内部目录）
##  - 若当前进程对 user:// 没有写权限（例如 Windows 上 exe 继承了所在文件夹的 Low Mandatory Level，
##    写 %APPDATA% 会被系统拒绝），自动回退到 exe 同目录的 save_data/ 子目录，存档、导出、设置、结局记录一起回退
##  - 回退模式下读取仍会兼容查看旧 user:// 里的存档/设置，旧存档不会丢

static var _resolved := false
static var _base := "user://"
static var _using_fallback := false


static func _to_abs(dir_path: String) -> String:
	var p := dir_path.replace("\\", "/")
	if p.begins_with("user://") or p.begins_with("res://"):
		p = ProjectSettings.globalize_path(p).replace("\\", "/")
	if not p.ends_with("/"):
		p += "/"
	return p


static func _dir_writable(dir_path: String) -> bool:
	var abs_path := _to_abs(dir_path)
	if not DirAccess.dir_exists_absolute(abs_path):
		DirAccess.make_dir_recursive_absolute(abs_path)
		if not DirAccess.dir_exists_absolute(abs_path):
			return false
	var probe := abs_path + ".write_test_%d" % OS.get_process_id()
	var f := FileAccess.open(probe, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string("ok")
	f.flush()
	var err := f.get_error()
	f.close()
	DirAccess.remove_absolute(probe)
	return err == OK


static func abs_path(p: String) -> String:
	if p.begins_with("user://") or p.begins_with("res://"):
		return ProjectSettings.globalize_path(p)
	return p


static func _resolve() -> void:
	if _resolved:
		return
	_resolved = true
	_using_fallback = false
	if _dir_writable("user://"):
		_base = "user://"
		return
	if OS.get_name() != "Android" and not OS.has_feature("editor"):
		var exe_dir := OS.get_executable_path().replace("\\", "/").get_base_dir()
		if exe_dir != "":
			var fb := exe_dir + "/save_data/"
			if _dir_writable(fb):
				_base = fb
				_using_fallback = true
				push_warning("user:// is not writable; using fallback data directory: " + fb)
				return
	_base = "user://"


static func base() -> String:
	_resolve()
	return _base


static func using_fallback() -> bool:
	_resolve()
	return _using_fallback


static func make_path(rel: String) -> String:
	_resolve()
	return _base + rel


## 读取候选路径：先写目录，再（回退模式下）兼容旧 user:// 路径
static func read_candidates(rel: String) -> Array:
	_resolve()
	var out: Array = [_base + rel]
	if _using_fallback:
		out.append("user://" + rel)
	return out
