class_name TeammateSkills
extends RefCounted
## 队友技能表 + 纯逻辑 AI 决策（v2.8）
## 数据：res://data/teammate_skills.json（members: member_id -> [技能定义]；未知/空成员回退 "_default"）
## 本类为纯静态工具：只依赖 FileAccess / JSON，不引用任何 autoload，可 preload 或直接调用。
## 技能 kind 白名单（实际伤害/治疗/减速/无敌由 ActionCombat 按这些 kind 实现）：
##   aoe_self / frost_nova / fireball / heal_party / party_guard
## AI 决策见 pick_skill：按每条技能 ai 字段（priority / min_enemies / max_dist / ally_hp_below /
##   boss_or_elite / near_telegraph / telegraph_threat）通用评估，不写死任何技能 id。
## 冷却由调用方保管（ctx.skill_cds），本类只读不写；数值见 skills_for 返回的定义（深拷贝）。

const DEFS_PATH := "res://data/teammate_skills.json"
const DEFAULT_MEMBER := "_default"
const VALID_KINDS := ["aoe_self", "frost_nova", "fireball", "heal_party", "party_guard"]
const DAMAGE_KINDS := ["aoe_self", "frost_nova", "fireball"]
const AOE_KINDS := ["aoe_self", "frost_nova"]
const SUPPORT_KINDS := ["heal_party", "party_guard"]
const ELEMENT_DEFAULT := {"fireball": "fire", "frost_nova": "ice"}
const MIN_COOLDOWN := 1.5
const LEVEL_CD_STEP := 0.025
const LEVEL_CD_FLOOR := 0.75
const FIREBALL_DEFAULT_RANGE := 8.0
const AOE_HIT_MARGIN := 0.15
const DEFAULT_CAST_TIME := 0.4
const DEFAULT_COLOR := [0.8, 0.9, 1.0]
const AI_KEYS := ["priority", "min_enemies", "max_dist", "ally_hp_below", "boss_or_elite", "near_telegraph", "telegraph_threat"]

static var _members: Dictionary = {}
static var _loaded := false


## 清缓存重读（数据改动 / 测试用）
static func reload() -> void:
	_members = {}
	_loaded = false


## 该队友的技能定义数组（深拷贝副本；未知 id / 空数据回退 "_default"；无数据返回 []）
static func skills_for(member_id: String) -> Array:
	_ensure_loaded()
	var mid := str(member_id).strip_edges()
	var arr: Variant = null
	if _members.has(mid):
		arr = _members[mid]
	if (not (arr is Array)) or (arr as Array).is_empty():
		arr = _members.get(DEFAULT_MEMBER, [])
	if not (arr is Array):
		return []
	return (arr as Array).duplicate(true)


## 取该队友某个技能定义（深拷贝副本）；找不到返回 {}
static func skill_def(member_id: String, skill_id: String) -> Dictionary:
	var sid := str(skill_id).strip_edges()
	if sid == "":
		return {}
	for s in skills_for(member_id):
		if s is Dictionary and str((s as Dictionary).get("id", "")) == sid:
			return s
	return {}


## 该队友全部技能 id（按表内顺序；UI 用）
static func all_skill_ids(member_id: String) -> Array:
	var out: Array = []
	for s in skills_for(member_id):
		if s is Dictionary:
			var sid := str((s as Dictionary).get("id", ""))
			if sid != "":
				out.append(sid)
	return out


## 冷却随等级微减：cooldown * clampf(1.0 - 0.025 * (level - 1), 0.75, 1.0)，最少 1.5s
static func effective_cooldown(def: Dictionary, level: int) -> float:
	var base := _as_float(def.get("cooldown", 0.0), 0.0)
	if base <= 0.0:
		return 0.0
	var lv := maxi(1, level)
	var scale := clampf(1.0 - LEVEL_CD_STEP * float(lv - 1), LEVEL_CD_FLOOR, 1.0)
	return maxf(MIN_COOLDOWN, base * scale)


## 根据 ctx 返回本帧应释放的技能定义（副本）；没有就绪技能返回 {}
## 规则：① 冷却中或 kind 不认识 → 跳过；② 按 ai 字段判断触发条件；③ 取 priority 最高（同分取靠前）。
## ctx 字段（全部容错，缺省按安全值）：
##   skill_cds: Dictionary(skill_id -> 剩余冷却秒数)；
##   self_hp_ratio / player_hp_ratio: float 0..1；
##   ally_hp_ratios: Array[float]（全队存活成员，含玩家/自己/另一队友）；
##   near_enemies: Array[{dist, hp_ratio, is_boss, is_elite, telegraphing}]（存活敌人）；
##   enemy_count / nearest_dist / weapon_type / weapon_atk / weapon_ammo / weapon_reserve / reloading；
##   enemy_near_player_telegraph / enemy_near_self_telegraph: bool
static func pick_skill(member_id: String, ctx: Dictionary) -> Dictionary:
	var skills := skills_for(member_id)
	if skills.is_empty():
		return {}
	var c := _read_ctx(ctx)
	var best: Dictionary = {}
	var best_pri := -2147483647
	for s in skills:
		if not (s is Dictionary):
			continue
		var def: Dictionary = s
		var sid := str(def.get("id", ""))
		var kind := str(def.get("kind", ""))
		if sid == "" or not VALID_KINDS.has(kind):
			continue
		if _skill_on_cooldown(sid, c):
			continue
		if not _is_ready(def, c):
			continue
		var ai := _ai_of(def)
		var pri := _as_int(ai.get("priority", 0), 0)
		if best.is_empty() or pri > best_pri:
			best = def
			best_pri = pri
	return best


## 可选辅助：给定技能定义与 ctx，判断本帧是否应当优先于普通武器攻击释放该技能。
## 语义与 pick_skill 单条评估一致（kind 合法、冷却已好、ai 触发条件满足）；主代理只用 pick_skill 也可以。
static func should_skill_before_weapon(def: Dictionary, ctx: Dictionary) -> bool:
	if def.is_empty():
		return false
	var sid := str(def.get("id", ""))
	var kind := str(def.get("kind", ""))
	if sid == "" or not VALID_KINDS.has(kind):
		return false
	var c := _read_ctx(ctx)
	if _skill_on_cooldown(sid, c):
		return false
	return _is_ready(def, c)


static func is_valid_kind(kind: String) -> bool:
	return VALID_KINDS.has(str(kind).strip_edges().to_lower())


# ───────────────────────── 数据加载 ─────────────────────────

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_members = {}
	if not FileAccess.file_exists(DEFS_PATH):
		return
	var f := FileAccess.open(DEFS_PATH, FileAccess.READ)
	if f == null:
		return
	var txt := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		return
	var root: Dictionary = parsed
	var raw_members: Variant = root.get("members", {})
	if not (raw_members is Dictionary):
		return
	for member_key in (raw_members as Dictionary).keys():
		var mid := str(member_key).strip_edges()
		if mid == "":
			continue
		var raw_list: Variant = raw_members[member_key]
		if not (raw_list is Array):
			continue
		var skills: Array = []
		var seen: Dictionary = {}
		for raw_skill in (raw_list as Array):
			if not (raw_skill is Dictionary):
				continue
			var def := _normalize_skill(raw_skill as Dictionary)
			if def.is_empty():
				continue
			var sid := str(def.get("id", ""))
			if seen.has(sid):
				continue
			seen[sid] = true
			skills.append(def)
		_members[mid] = skills


## 把 JSON 原始条目补全为字段齐全的定义（缺字段按 kind 给默认值；坏条目返回 {}）
static func _normalize_skill(raw: Dictionary) -> Dictionary:
	var id := str(raw.get("id", "")).strip_edges()
	if id == "":
		return {}
	var kind := str(raw.get("kind", "")).strip_edges().to_lower()
	var element := str(raw.get("element", "")).strip_edges().to_lower()
	if element == "":
		element = str(ELEMENT_DEFAULT.get(kind, ""))
	var def := raw.duplicate(true)
	def["id"] = id
	def["kind"] = kind
	def["element"] = element
	def["name_key"] = str(raw.get("name_key", "tskill.%s.name" % id))
	def["desc_key"] = str(raw.get("desc_key", "tskill.%s.desc" % id))
	def["cooldown"] = maxf(0.0, _as_float(raw.get("cooldown", 0.0), 0.0))
	def["mult"] = maxf(0.0, _as_float(raw.get("mult", 0.0), 0.0))
	def["radius"] = maxf(0.0, _as_float(raw.get("radius", 0.0), 0.0))
	def["range"] = maxf(0.0, _as_float(raw.get("range", 0.0), 0.0))
	def["slow"] = clampf(_as_float(raw.get("slow", 0.5 if kind == "frost_nova" else 0.0), 0.0), 0.0, 1.0)
	def["slow_dur"] = maxf(0.0, _as_float(raw.get("slow_dur", 3.0 if kind == "frost_nova" else 0.0), 0.0))
	def["heal_ratio"] = clampf(_as_float(raw.get("heal_ratio", 0.0), 0.0), 0.0, 1.0)
	def["invincible"] = maxf(0.0, _as_float(raw.get("invincible", 0.0), 0.0))
	def["cast_anim"] = _as_int(raw.get("cast_anim", _default_cast_anim(kind)), _default_cast_anim(kind))
	def["cast_time"] = maxf(0.05, _as_float(raw.get("cast_time", DEFAULT_CAST_TIME), DEFAULT_CAST_TIME))
	def["color"] = _normalize_color(raw.get("color", DEFAULT_COLOR))
	def["ai"] = _normalize_ai(raw.get("ai", {}), def)
	return def


static func _default_cast_anim(kind: String) -> int:
	match kind:
		"party_guard":
			return 1
		"fireball", "heal_party":
			return 2
	return 0


static func _normalize_color(v: Variant) -> Array:
	var out: Array = [float(DEFAULT_COLOR[0]), float(DEFAULT_COLOR[1]), float(DEFAULT_COLOR[2])]
	if v is Array and (v as Array).size() >= 3:
		var arr: Array = v
		for i in 3:
			out[i] = clampf(_as_float(arr[i], float(DEFAULT_COLOR[i])), 0.0, 1.0)
	return out


static func _normalize_ai(raw: Variant, def: Dictionary) -> Dictionary:
	var ai: Dictionary = raw if raw is Dictionary else {}
	var def_range := _as_float(def.get("range", 0.0), 0.0)
	var default_max := def_range if def_range > 0.0 else FIREBALL_DEFAULT_RANGE
	return {
		"priority": _as_int(ai.get("priority", 0), 0),
		"min_enemies": maxi(0, _as_int(ai.get("min_enemies", 1), 1)),
		"max_dist": maxf(0.0, _as_float(ai.get("max_dist", default_max), default_max)),
		"ally_hp_below": clampf(_as_float(ai.get("ally_hp_below", 0.0), 0.0), 0.0, 1.0),
		"boss_or_elite": _as_bool(ai.get("boss_or_elite", false), false),
		"near_telegraph": _as_bool(ai.get("near_telegraph", false), false),
		"telegraph_threat": _as_bool(ai.get("telegraph_threat", false), false),
	}


# ───────────────────────── 决策 ─────────────────────────

## ctx 规范化：缺失字段给安全默认值，数值 clamp，敌人条目只保留决策需要的 5 个字段
static func _read_ctx(ctx: Dictionary) -> Dictionary:
	var c: Dictionary = {}
	var cds: Variant = ctx.get("skill_cds", {})
	c["skill_cds"] = cds if cds is Dictionary else {}
	var self_hp := clampf(_as_float(ctx.get("self_hp_ratio", 1.0), 1.0), 0.0, 1.0)
	var player_hp := clampf(_as_float(ctx.get("player_hp_ratio", 1.0), 1.0), 0.0, 1.0)
	c["self_hp_ratio"] = self_hp
	c["player_hp_ratio"] = player_hp
	var ratios: Array = []
	var raw_ratios: Variant = ctx.get("ally_hp_ratios", null)
	if raw_ratios is Array:
		for r in (raw_ratios as Array):
			ratios.append(clampf(_as_float(r, 1.0), 0.0, 1.0))
	if ratios.is_empty():
		ratios = [self_hp, player_hp]
	c["ally_hp_ratios"] = ratios
	var enemies: Array = []
	var raw_enemies: Variant = ctx.get("near_enemies", [])
	if raw_enemies is Array:
		for e in (raw_enemies as Array):
			if not (e is Dictionary):
				continue
			var ed: Dictionary = e
			enemies.append({
				"dist": maxf(0.0, _as_float(ed.get("dist", 999.0), 999.0)),
				"hp_ratio": clampf(_as_float(ed.get("hp_ratio", 1.0), 1.0), 0.0, 1.0),
				"is_boss": _as_bool(ed.get("is_boss", false), false),
				"is_elite": _as_bool(ed.get("is_elite", false), false),
				"telegraphing": _as_bool(ed.get("telegraphing", false), false),
			})
	c["near_enemies"] = enemies
	c["enemy_count"] = maxi(0, _as_int(ctx.get("enemy_count", enemies.size()), enemies.size()))
	c["nearest_dist"] = maxf(0.0, _as_float(ctx.get("nearest_dist", 999.0), 999.0))
	var wtype := str(ctx.get("weapon_type", "melee")).strip_edges().to_lower()
	c["weapon_type"] = "ranged" if wtype == "ranged" else "melee"
	c["weapon_atk"] = maxf(0.0, _as_float(ctx.get("weapon_atk", 0.0), 0.0))
	c["weapon_ammo"] = maxi(0, _as_int(ctx.get("weapon_ammo", 0), 0))
	c["weapon_reserve"] = maxi(0, _as_int(ctx.get("weapon_reserve", 0), 0))
	c["reloading"] = _as_bool(ctx.get("reloading", false), false)
	c["enemy_near_player_telegraph"] = _as_bool(ctx.get("enemy_near_player_telegraph", false), false)
	c["enemy_near_self_telegraph"] = _as_bool(ctx.get("enemy_near_self_telegraph", false), false)
	return c


static func _skill_on_cooldown(skill_id: String, c: Dictionary) -> bool:
	var cds: Dictionary = c.get("skill_cds", {})
	if not cds.has(skill_id):
		return false
	return _as_float(cds[skill_id], 0.0) > 0.0


## 远程队友「彻底没子弹」：远程武器且弹匣与备弹都为 0
static func _ranged_out_of_ammo(c: Dictionary) -> bool:
	if str(c.get("weapon_type", "melee")) != "ranged":
		return false
	return int(c.get("weapon_ammo", 0)) <= 0 and int(c.get("weapon_reserve", 0)) <= 0


static func _ai_of(def: Dictionary) -> Dictionary:
	var raw: Variant = def.get("ai", {})
	if raw is Dictionary:
		return raw as Dictionary
	return {}


## 单条技能触发条件（详见 docs/design/2026-12-31-v2.8-teammate-skills.md）
static func _is_ready(def: Dictionary, c: Dictionary) -> bool:
	var kind := str(def.get("kind", ""))
	var ai := _ai_of(def)
	var min_enemies := maxi(1, _as_int(ai.get("min_enemies", 1), 1))
	var boss_or_elite := _as_bool(ai.get("boss_or_elite", false), false)
	var near_telegraph := _as_bool(ai.get("near_telegraph", false), false)
	var ally_hp_below := clampf(_as_float(ai.get("ally_hp_below", 0.0), 0.0), 0.0, 1.0)
	var telegraph_threat := _as_bool(ai.get("telegraph_threat", false), false)
	var enemies: Array = c.get("near_enemies", [])
	var ranged_empty := _ranged_out_of_ammo(c)
	match kind:
		"aoe_self", "frost_nova":
			var reach := maxf(0.0, _as_float(def.get("radius", 0.0), 0.0)) + AOE_HIT_MARGIN
			var n := 0
			var has_boss := false
			var has_tele := false
			for e in enemies:
				if not (e is Dictionary):
					continue
				var ed: Dictionary = e
				if float(ed.get("dist", 999.0)) > reach:
					continue
				n += 1
				if bool(ed.get("is_boss", false)) or bool(ed.get("is_elite", false)):
					has_boss = true
				if bool(ed.get("telegraphing", false)):
					has_tele = true
			if n <= 0:
				return false
			if n >= min_enemies:
				return true
			if boss_or_elite and has_boss:
				return true
			if near_telegraph and has_tele:
				return true
			if ranged_empty:
				return true
			return false
		"fireball":
			var max_dist := _as_float(ai.get("max_dist", 0.0), 0.0)
			if max_dist <= 0.0:
				max_dist = _as_float(def.get("range", 0.0), 0.0)
			if max_dist <= 0.0:
				max_dist = FIREBALL_DEFAULT_RANGE
			var n2 := 0
			var has_boss2 := false
			for e in enemies:
				if not (e is Dictionary):
					continue
				var ed2: Dictionary = e
				if float(ed2.get("dist", 999.0)) > max_dist:
					continue
				n2 += 1
				if bool(ed2.get("is_boss", false)) or bool(ed2.get("is_elite", false)):
					has_boss2 = true
			if n2 <= 0:
				return false
			if n2 >= maxi(1, min_enemies):
				return true
			if boss_or_elite and has_boss2:
				return true
			if ranged_empty:
				return true
			return false
		"heal_party", "party_guard":
			# v2.8 审计修复：场上没有存活敌人时不释放治疗/护盾（避免空房间/清房后白刷冷却）
			if int(c.get("enemy_count", 0)) <= 0:
				return false
			# 必须有 ally_hp_below > 0 或已配置的 telegraph_threat；否则绝不无条件放治疗
			if ally_hp_below > 0.0:
				for r in (c.get("ally_hp_ratios", []) as Array):
					if _as_float(r, 1.0) <= ally_hp_below:
						return true
			if telegraph_threat and (bool(c.get("enemy_near_player_telegraph", false)) or bool(c.get("enemy_near_self_telegraph", false))):
				return true
			return false
	return false


# ───────────────────────── 类型安全取值 ─────────────────────────

static func _as_float(v: Variant, fallback: float = 0.0) -> float:
	if v is float or v is int:
		return float(v)
	if v is bool:
		return 1.0 if bool(v) else 0.0
	if v is String:
		var s := (v as String).strip_edges()
		if s.is_valid_float():
			return s.to_float()
	return fallback


static func _as_int(v: Variant, fallback: int = 0) -> int:
	if v is int:
		return int(v)
	if v is float:
		return int(v)
	if v is bool:
		return 1 if bool(v) else 0
	if v is String:
		var s := (v as String).strip_edges()
		if s.is_valid_int():
			return s.to_int()
		if s.is_valid_float():
			return int(round(s.to_float()))
	return fallback


static func _as_bool(v: Variant, fallback: bool = false) -> bool:
	if v is bool:
		return bool(v)
	if v is int or v is float:
		return float(v) != 0.0
	if v is String:
		var s := (v as String).strip_edges().to_lower()
		if s == "true" or s == "1" or s == "yes":
			return true
		if s == "false" or s == "0" or s == "no" or s == "":
			return false
	return fallback
