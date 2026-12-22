class_name NpcDialogueDB
extends RefCounted
## NPC 日期对话档案（data/npc_dialogues/，作者 2026-12-21 口述设计）
## 规则：地图 NPC 被激活（玩家对话 / 旁听）→ 先向 TimeSystem 询问今天的日期（YYYY-MM-DD）→
##       在 data/npc_dialogues/<npc_id>.json 里找 from <= 今天 <= to 的条目 → 播放该条目台词；找不到则播 default。
## 文件夹结构：index.json（files 列表）+ 每个 NPC 一个文件：
##   { id, name, name_en, model, place, role, role_en,
##     entries: [ { id, from, to, source, lines: [ { speaker, text, key } ] } ],
##     default: [ { speaker, text, key } ] }
## 台词文本：中文原文在 text；英译在 data/i18n/npc_en.json（key = npc.<npc_id>.<entry_id>.<i>），由 Loc 额外加载。

const DIR := "res://data/npc_dialogues/"
const INDEX_PATH := "res://data/npc_dialogues/index.json"

static var _defs: Dictionary = {}
static var _order: Array = []
static var _loaded := false


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(INDEX_PATH):
		push_warning("NpcDialogueDB: missing index " + INDEX_PATH)
		return
	var idx: Variant = JSON.parse_string(FileAccess.get_file_as_string(INDEX_PATH))
	if not (idx is Dictionary):
		return
	for fname_v in (idx as Dictionary).get("files", []):
		var fname := str(fname_v)
		var path := DIR + fname
		if not FileAccess.file_exists(path):
			push_warning("NpcDialogueDB: missing file " + path)
			continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if d is Dictionary:
			var dd: Dictionary = d
			var id := str(dd.get("id", ""))
			if id != "":
				_defs[id] = dd
				_order.append(id)


static func reload() -> void:
	_loaded = false
	_defs.clear()
	_order.clear()
	_ensure_loaded()


static func has_npc(id: String) -> bool:
	_ensure_loaded()
	return _defs.has(id)


static func ids() -> Array:
	_ensure_loaded()
	return _order.duplicate()


static func def(id: String) -> Dictionary:
	_ensure_loaded()
	return _defs.get(id, {})


## 按日期解析 NPC 今天该说的话：返回 {id, entry, from, to, lines: [...]}
static func resolve(id: String, date_str: String) -> Dictionary:
	_ensure_loaded()
	var d: Dictionary = _defs.get(id, {})
	if d.is_empty():
		return {}
	for e_v in d.get("entries", []):
		if not (e_v is Dictionary):
			continue
		var e: Dictionary = e_v
		var f := str(e.get("from", ""))
		var t := str(e.get("to", ""))
		if f != "" and date_str < f:
			continue
		if t != "" and date_str > t:
			continue
		var lines: Array = e.get("lines", [])
		if not lines.is_empty():
			return {"id": id, "entry": str(e.get("id", "")), "from": f, "to": t, "lines": lines}
	# 轮换台词池（pools：按 id + 日期确定性地挑一条，每天/每次不同；学校游走 NPC 用）
	var pools_v: Variant = d.get("pools", [])
	if pools_v is Array and not (pools_v as Array).is_empty():
		var pools: Array = pools_v
		var idx := _hash(id + "|" + date_str) % pools.size()
		var pv: Variant = pools[idx]
		if pv is Dictionary:
			var plines: Array = (pv as Dictionary).get("lines", [])
			if not plines.is_empty():
				return {"id": id, "entry": "pool_%d" % idx, "from": "", "to": "", "lines": plines}
	var dlines: Array = d.get("default", [])
	return {"id": id, "entry": "default", "from": "", "to": "", "lines": dlines}


static func _hash(s: String) -> int:
	var v := 2166136261
	for i in s.length():
		v = (v ^ s.unicode_at(i)) & 0x7fffffff
		v = (v * 16777619) & 0x7fffffff
	return v


## 某 NPC 的条目总数（自测/调试用）
static func entry_count(id: String) -> int:
	_ensure_loaded()
	var d: Dictionary = _defs.get(id, {})
	return (d.get("entries", []) as Array).size() + (d.get("pools", []) as Array).size() + 1
