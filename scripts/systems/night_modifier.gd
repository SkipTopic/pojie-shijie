class_name NightModifier
extends RefCounted
## 地牢夜晚词条（v2.4）：normal（约55%）/ surge 镜潮（怪更凶、清房镜币×2）/
## quiet 安静（战斗房少 1 只，最少 1）/ echo 回音（第 100 层起走廊浮现 echo_lines 碎片，镜币×1.1）。
## 由 DUN 子代理实现；主代理在 nightly 地牢入口 roll 一次（同晚稳定）并传入场景/难度/HUD。
##  - roll_for_date 用日期字符串的 FNV 哈希确定性分配（同一天结果固定，读档/重进一致）
##  - display_key 返回 i18n key（nightmod.normal/surge/quiet/echo），主代理用 Loc.t(...) 取词条名

const MOD_NORMAL := "normal"
const MOD_SURGE := "surge"
const MOD_QUIET := "quiet"
const MOD_ECHO := "echo"
const MODS := ["normal", "surge", "quiet", "echo"]

# 权重（合计 100）：normal 55 / surge 15 / quiet 15 / echo 15
const _ROLL_NORMAL_MAX := 55
const _ROLL_SURGE_MAX := 70
const _ROLL_QUIET_MAX := 85


static func _h(s: String) -> int:
	# FNV 风格哈希（与 DailyVariation._h 同写法），保证跨平台/跨次运行确定
	var v := 2166136261
	for i in s.length():
		v = (v ^ s.unicode_at(i)) & 0x7fffffff
		v = (v * 16777619) & 0x7fffffff
	return v


static func normalize(mod: String) -> String:
	var m := str(mod).strip_edges().to_lower()
	if MODS.has(m):
		return m
	return MOD_NORMAL


static func roll_for_date(date_str: String) -> String:
	var ds := str(date_str).strip_edges()
	if ds == "":
		return MOD_NORMAL
	var r := _h(ds + "|night_mod") % 100
	if r < _ROLL_NORMAL_MAX:
		return MOD_NORMAL
	if r < _ROLL_SURGE_MAX:
		return MOD_SURGE
	if r < _ROLL_QUIET_MAX:
		return MOD_QUIET
	return MOD_ECHO


static func display_key(mod: String) -> String:
	match normalize(mod):
		"surge":
			return "nightmod.surge"
		"quiet":
			return "nightmod.quiet"
		"echo":
			return "nightmod.echo"
	return "nightmod.normal"


static func desc_key(mod: String) -> String:
	match normalize(mod):
		"surge":
			return "nightmod.desc.surge"
		"quiet":
			return "nightmod.desc.quiet"
		"echo":
			return "nightmod.desc.echo"
	return "nightmod.desc.normal"


static func enemy_mult(mod: String) -> float:
	if normalize(mod) == MOD_SURGE:
		return 1.25
	return 1.0


static func coin_mult(mod: String) -> float:
	match normalize(mod):
		"surge":
			return 2.0
		"echo":
			return 1.1
	return 1.0


static func combat_delta(mod: String) -> int:
	if normalize(mod) == MOD_QUIET:
		return -1
	return 0
