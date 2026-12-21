extends Node
## 多语言（i18n）：简体中文 zh_CN（默认）/ English en（结构通用：新增语言只需在 SUPPORTED/LOCALE_NAMES 加代码并补 data/i18n/<code>.json）
##  - 所有玩家可见文字都走 key（占位符）：Loc.t("ui.settings.title") / Loc.tf("obj.x", {"n": 1})
##  - 翻译文件：data/i18n/<locale>.json（扁平 key -> 文本）+ data/i18n/dialogue_<locale>.json（对白）
##  - 缺失时回退 zh_CN；仍缺失返回 ⟦key⟧（validate.py 会检查三语 key 完整性）
##  - 字体：按语言返回像素字体（zh_CN 用现有 zh_hans；ja 用 ja 变体；en 用拉丁像素字体）

signal locale_changed(locale: String)

const SUPPORTED := ["zh_CN", "en"]
const LOCALE_NAMES := {"zh_CN": "简体中文", "en": "English"}
const I18N_DIR := "res://data/i18n/"
const FONT_ZH := "res://assets/fonts/fusion-pixel-12px-zh_hans.woff2"
const FONT_EN := "res://assets/fonts/fusion-pixel-12px-latin.woff2"

var locale := "zh_CN"
var _tables: Dictionary = {}      # locale -> {key: text}
var _fonts: Dictionary = {}       # locale -> Font


func _ready() -> void:
	_load_all()


func _load_all() -> void:
	for loc_v in SUPPORTED:
		var loc: String = str(loc_v)
		var table: Dictionary = {}
		var files: Array = [loc + ".json", "dialogue_" + loc + ".json"]
		# 附加内容表（只对非 zh_CN 语言）：quiz_<loc>.json（题库英译）、daily_<loc>.json（254 天城市气息英译）
		if loc != "zh_CN":
			files.append("quiz_" + loc + ".json")
			files.append("daily_" + loc + ".json")
			files.append("chatter_" + loc + ".json")
			files.append("npc_" + loc + ".json")
		for fname_v in files:
			var path: String = I18N_DIR + str(fname_v)
			if not FileAccess.file_exists(path):
				continue
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if data is Dictionary:
				var dd: Dictionary = data
				for k in dd.keys():
					table[str(k)] = str(dd[k])
		_tables[loc] = table


func _raw(key: String) -> String:
	var t: Dictionary = _tables.get(locale, {})
	if t.has(key):
		return str(t[key])
	var zh: Dictionary = _tables.get("zh_CN", {})
	if zh.has(key):
		return str(zh[key])
	return ""


func has_key(key: String) -> bool:
	var t: Dictionary = _tables.get(locale, {})
	if t.has(key):
		return true
	var zh: Dictionary = _tables.get("zh_CN", {})
	return zh.has(key)


## 取当前语言文本；缺失时回退 zh_CN；仍缺失返回 ⟦key⟧
func t(key: String, args: Dictionary = {}) -> String:
	var s := _raw(key)
	if s == "":
		return "⟦" + key + "⟧"
	if not args.is_empty():
		for k in args.keys():
			s = s.replace("{" + str(k) + "}", str(args[k]))
	return s


## 带参数的快捷方式：Loc.tf("obj.school.talk", {"n": 1, "total": 3})
func tf(key: String, args: Dictionary) -> String:
	return t(key, args)


## 取当前语言文本，缺失时返回 fallback（用于对白：中文原文在 dialogue JSON 里）
func t_or(key: String, fallback: String) -> String:
	var s := _raw(key)
	if s == "":
		return fallback
	return s


func set_locale(loc: String) -> void:
	if not SUPPORTED.has(loc):
		loc = "zh_CN"
	if locale == loc:
		return
	locale = loc
	locale_changed.emit(locale)


func locale_name(loc: String = "") -> String:
	var l := loc if loc != "" else locale
	return str(LOCALE_NAMES.get(l, l))


## 按语言返回字体（带缓存）：zh_CN -> zh_hans；en -> 拉丁像素字体（缺失回退 zh_hans）；新增语言可在 LOCALE_FONTS 里加映射
func font(loc: String = "") -> Font:
	var l := loc if loc != "" else locale
	if _fonts.has(l):
		return _fonts[l]
	var path: String = FONT_ZH
	if l == "en" and ResourceLoader.exists(FONT_EN):
		path = FONT_EN
	var f: Font = null
	if ResourceLoader.exists(path):
		f = load(path) as Font
	if f == null:
		f = load(FONT_ZH) as Font
	_fonts[l] = f
	return f


## 角色名（characters.json / monsters.json 对应的 key：char.<id>.name / mon.<id>.name）
func char_name(id: String) -> String:
	var k := "char." + id + ".name"
	if has_key(k):
		return t(k)
	var mk := "mon." + id + ".name"
	if has_key(mk):
		return t(mk)
	return id


func char_title(id: String) -> String:
	var k := "char." + id + ".title"
	return t(k) if has_key(k) else ""


func char_bio(id: String) -> String:
	var k := "char." + id + ".bio"
	return t(k) if has_key(k) else ""
