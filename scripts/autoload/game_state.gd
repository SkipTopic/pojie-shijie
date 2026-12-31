extends Node
## 全局游戏状态：目标提示、标记、对话计数、数值（stats）、好感（affection）、背包/武器/镜币
## 数据表：data/items.json、data/weapons.json、data/armors.json、data/skills.json、data/affection.json、data/shops.json
## v1.20：等级/经验、每角色武器与防具、弹药、技能解锁、12 级评级序列、每日爬塔计数

signal objective_changed(text: String)
signal stats_changed
signal grades_changed
signal inventory_changed
signal affection_changed
signal affection_increased(id: String, delta: int, value: int)   # 好感度实际上升（delta>0）时发出，供提示框显示
signal affection_rank_up(id: String, new_rank: int, old_rank: int)   # v2.7：关系等级（10 档派生）上升时发出，供升级提示卡显示
var suppress_affection_notify := false   # 准备剧情状态/测试批量设置时临时压制提示
signal currency_changed
signal leveled_up(new_level: int)
signal teammate_leveled_up(member_id: String, new_level: int)

const ITEMS_PATH := "res://data/items.json"
const WEAPONS_PATH := "res://data/weapons.json"
const ARMORS_PATH := "res://data/armors.json"
const SKILLS_PATH := "res://data/skills.json"
const AFFECTION_PATH := "res://data/affection.json"
## v2.7：关系等级 10 档（派生展示，不改原始好感数值）；配置字段缺失/非法时用以下默认值
const DEFAULT_RANK_THRESHOLDS := [0, 10, 20, 30, 40, 50, 60, 70, 80, 100]
const DEFAULT_RANK_NAME_KEYS := [
	"aff.rank.1", "aff.rank.2", "aff.rank.3", "aff.rank.4", "aff.rank.5",
	"aff.rank.6", "aff.rank.7", "aff.rank.8", "aff.rank.9", "aff.rank.10",
]
const SeasonOutfit := preload("res://scripts/systems/season_outfit.gd")
const SHOPS_PATH := "res://data/shops.json"
const CHARACTERS_PATH := "res://data/characters.json"
const MONSTERS_PATH := "res://data/monsters.json"

## 个人状态栏五项评级（默认值按手绘示意图：成绩 C+ / 勇气 D+ / 手工 C+ / 自我 C+ / 睡眠 B）
const GRADE_KEYS := ["study", "courage", "hand", "self", "sleep"]
const GRADE_DEFAULTS := {"study": "C+", "courage": "D+", "hand": "C+", "self": "C+", "sleep": "B"}
## 社交 / 队友状态展示名单（7 人，顺序与手绘 7 个竖条一致）
const SOCIAL_IDS := ["lin_zhou", "gu_qinglan", "xia_zhi", "zhou_hang", "chen_li", "lin_yue", "su_qing"]
## 展示用基础数值（队友/熟人；林昼的数值实时取自 GameState）
const CHAR_BASE := {
	"gu_qinglan": {"lv": 3, "hp": "120 / 120", "atk": 28, "def": 14},
	"xia_zhi": {"lv": 2, "hp": "100 / 100", "atk": 24, "def": 10},
	"zhou_hang": {"lv": 2, "hp": "90 / 90", "atk": 8, "def": 6},
	"lu_zhao": {"lv": 3, "hp": "110 / 110", "atk": 26, "def": 12},
	"chen_li": {"lv": 5, "hp": "110 / 110", "atk": 12, "def": 8},
	"lin_yue": {"lv": 4, "hp": "120 / 120", "atk": 14, "def": 12},
	"su_qing": {"lv": 4, "hp": "100 / 100", "atk": 10, "def": 10},
}
## 无独立模型时的替代模型（周航用学生模型 student_c）
const CHAR_MODEL_OVERRIDE := {"zhou_hang": "student_c"}
## 大厅「队伍编成」可选队友（最多上阵 2 人；默认顾清岚 + 夏栀）
## v2.3：陆昭 4/1 起入队（flag lu_zhao_joined），未解锁前不显示、不能被编入
const PARTY_CANDIDATES := ["gu_qinglan", "xia_zhi", "zhou_hang", "lu_zhao"]
const PARTY_DEFAULT := ["gu_qinglan", "xia_zhi"]
## v1.20：可装备角色（林昼 + 队友，每人 1 武器槽 + 1 防具槽）
const EQUIP_CHARS := ["lin_zhou", "gu_qinglan", "xia_zhi", "zhou_hang", "lu_zhao"]
## v1.20：队友默认武器（初始拥有并装备）
const TEAMMATE_DEFAULT_WEAPONS := {"gu_qinglan": "frost_line", "xia_zhi": "orange_flame", "zhou_hang": "iron_pipe", "lu_zhao": "gui_mirror"}
## v1.20.1：队友基础等级（与 CHAR_BASE 展示一致；之后靠自身击杀经验与每日自然经验升级，规则同主角）
const TEAMMATE_BASE_LEVEL := {"gu_qinglan": 3, "xia_zhi": 2, "zhou_hang": 2, "lu_zhao": 3}
## v1.20.2：队友每过一天自然获得的经验（只此两种来源：自己击杀怪物 + 每天自然 20 经验）
const TEAMMATE_DAILY_XP := 20
## v1.20：五项评级的 12 级序列（index 0 = A+ 最好，末尾 D- 最差）
const GRADE_ORDER := ["A+", "A", "A-", "B+", "B", "B-", "C+", "C", "C-", "D+", "D", "D-"]
# ---- v1.20 成长 / 防御 / 爬塔常量 ----
const MAX_LEVEL := 20
const XP_BASE := 80
const XP_PER_LEVEL := 40
const HP_PER_LEVEL := 15
const DEF_PER_LEVEL := 2
## 技能按钮槽位数量（右下角 3 个技能按钮，可在「技能设置」里自由装配）
const SKILL_SLOT_COUNT := 3
const TEAMMATE_BASE_HP := 80
const CLIMB_LIMIT := 20
## 调试作弊（Settings.debug_infinite_money / debug_infinite_hp）：金钱无限时货币保持至少这个数且不会被扣到以下
const DEBUG_INFINITE_MONEY := 99999

var flags: Dictionary = {}
var objective: String = ""
var _obj_key := ""
var _obj_args: Dictionary = {}
var talk_count: Dictionary = {}

# ---- 数值 / 评级 / 好感 / 背包 / 武器 / 货币 ----
var stats: Dictionary = {}
var grades: Dictionary = {}         # 五项评级：study 成绩 / courage 勇气 / hand 手工 / self 自我 / sleep 睡眠
var affection: Dictionary = {}
var items: Dictionary = {}          # item_id -> count
var weapons: Array = []             # 已拥有武器 id
var equipped_weapon := "iron_pipe"
var currency := 0                   # 镜币
var in_mirror_world := false        # 当前是否在镜世界（背包道具使用限制）
var mirror_floor := 1               # 镜界已清理到第几层（第 1 层 = 第一天 3/1 已清）
var party_ids: Array = []           # 当前上阵队友（大厅队伍编成选择，最多 2 人，入存档）
var monsters_seen: Dictionary = {}  # 怪物图鉴：怪物 id -> 遭遇次数（入存档）
# ---- v1.20：等级 / 经验 / 技能 / 每角色武器与防具 / 弹药 / 每日爬塔 ----
var level := 1
var xp := 0                             # 当前等级内已积累经验
var active_skill := "parry"             # 兼容旧接口的「当前技能」id（ActionCombat.try_skill 读取）
var skill_slots: Array = []             # 3 个技能按钮槽位：slot 0/1/2 -> 技能 id（""=空），入存档
var weapon_ammo: Dictionary = {}        # weapon_id -> 当前弹匣内子弹数（不存则默认满弹匣）
var weapon_reserve: Dictionary = {}     # v2.8：weapon_id -> 备弹数（不存则默认满备弹；仅大厅补满）
var teammate_weapon_ammo: Dictionary = {}     # v2.8：char_id -> {weapon_id: 弹匣内子弹数}
var teammate_weapon_reserve: Dictionary = {}  # v2.8：char_id -> {weapon_id: 备弹数}
var teammate_weapons: Dictionary = {}   # char_id -> 当前装备武器 id
var teammate_owned_weapons: Dictionary = {} # char_id -> [已拥有武器 id]
var teammate_levels: Dictionary = {}    # v1.20.1：char_id -> 队友等级（1..MAX_LEVEL）
var teammate_xp: Dictionary = {}        # v1.20.1：char_id -> 队友当前等级内经验
var owned_armors: Dictionary = {}       # char_id -> [已拥有防具 id]
var equipped_armors: Dictionary = {}    # char_id -> 当前防具 id（"" = 无）
var mirror_climb_date := ""             # 爬塔计数所属日期（YYYY-MM-DD）
var mirror_climb_count := 0             # 当天已爬层数（每天最多 CLIMB_LIMIT 层）
# 调试作弊（从 Settings 同步；不进存档：开新游戏/读档时按 Settings 重新套用）
var debug_infinite_money := false
var debug_infinite_hp := false

# ---- 数据表缓存 ----
static var _items: Dictionary = {}
static var _weapons: Dictionary = {}
static var _armors: Dictionary = {}
static var _armor_order: Array = []
static var _skills: Dictionary = {}
static var _skill_order: Array = []
static var _affection_cfg: Dictionary = {}
static var _shops: Dictionary = {}
static var _characters: Dictionary = {}
static var _monsters: Dictionary = {}
static var _monster_order: Array = []
static var _tables_loaded := false


func _ready() -> void:
	_init_defaults()


func _load_tables() -> void:
	if _tables_loaded:
		return
	_tables_loaded = true
	var d: Variant = _read_json(ITEMS_PATH)
	if d is Dictionary:
		for it in d.get("items", []):
			if it is Dictionary:
				_items[str(it.get("id", ""))] = it
	d = _read_json(WEAPONS_PATH)
	if d is Dictionary:
		for w in d.get("weapons", []):
			if w is Dictionary:
				_weapons[str(w.get("id", ""))] = w
	d = _read_json(ARMORS_PATH)
	if d is Dictionary:
		for a in d.get("armors", []):
			if a is Dictionary:
				var aid := str(a.get("id", ""))
				if aid != "" and not _armors.has(aid):
					_armors[aid] = a
					_armor_order.append(aid)
	d = _read_json(SKILLS_PATH)
	if d is Dictionary:
		for sk_v in d.get("skills", []):
			if sk_v is Dictionary:
				var sid := str(sk_v.get("id", ""))
				if sid != "" and not _skills.has(sid):
					_skills[sid] = sk_v
					_skill_order.append(sid)
	d = _read_json(AFFECTION_PATH)
	if d is Dictionary:
		_affection_cfg = d
	d = _read_json(SHOPS_PATH)
	if d is Dictionary:
		for s in d.get("shops", []):
			if s is Dictionary:
				_shops[str(s.get("id", ""))] = s
	d = _read_json(CHARACTERS_PATH)
	if d is Dictionary:
		for c in d.get("characters", []):
			if c is Dictionary:
				_characters[str(c.get("id", ""))] = c
	d = _read_json(MONSTERS_PATH)
	if d is Dictionary:
		for m in d.get("monsters", []):
			if m is Dictionary:
				var mid := str(m.get("id", ""))
				if mid != "" and not _monsters.has(mid):
					_monsters[mid] = m
					_monster_order.append(mid)


func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _init_defaults() -> void:
	_load_tables()
	stats = {
		"hp": 100, "max_hp": 100,
		"def": 10,
		"iq": 30, "eq": 30,
		"health": 80, "energy": 100,
	}
	grades = GRADE_DEFAULTS.duplicate(true)
	affection = {}
	for t in _affection_cfg.get("targets", []):
		if t is Dictionary:
			affection[str(t.get("id", ""))] = int(t.get("initial", 0))
	items = {"bandage": 2, "return_orb": 1, "shard_fragment": 3, "coffee": 1}
	weapons = []
	for wid in _weapons.keys():
		if bool(_weapons[wid].get("initial", false)):
			weapons.append(wid)
	if weapons.is_empty():
		weapons = ["iron_pipe"]
	equipped_weapon = str(weapons[0])
	currency = 0
	in_mirror_world = false
	mirror_floor = 1
	party_ids = PARTY_DEFAULT.duplicate()
	monsters_seen = {}
	# ---- v1.20：等级 / 经验 / 技能 / 弹药 ----
	level = 1
	xp = 0
	active_skill = "parry"
	skill_slots = []
	_normalize_skill_slots()
	weapon_ammo = {}
	weapon_reserve = {}
	teammate_weapon_ammo = {}
	teammate_weapon_reserve = {}
	# ---- v1.20：队友默认武器（初始拥有并装备）----
	teammate_weapons = {}
	teammate_owned_weapons = {}
	for cid_v in PARTY_CANDIDATES:
		var cid := str(cid_v)
		var dw := _default_teammate_weapon(cid)
		var owned_w: Array = []
		if dw != "":
			owned_w.append(dw)
		teammate_owned_weapons[cid] = owned_w
		teammate_weapons[cid] = dw
	# ---- v1.20.1：队友等级 / 经验（初始为基础等级，0 经验）----
	teammate_levels = {}
	teammate_xp = {}
	for cid_v in PARTY_CANDIDATES:
		var cid2 := str(cid_v)
		teammate_levels[cid2] = teammate_base_level(cid2)
		teammate_xp[cid2] = 0
	# ---- v1.20：防具初始全空（不自动给任何防具）----
	owned_armors = {}
	equipped_armors = {}
	for ec_v in EQUIP_CHARS:
		var ec := str(ec_v)
		owned_armors[ec] = []
		equipped_armors[ec] = ""
	# ---- v1.20：每日爬塔计数 ----
	mirror_climb_date = ""
	mirror_climb_count = 0


## 队友默认武器 id（数据缺省/无效时回退铁管；全无则返回空串）
func _default_teammate_weapon(char_id: String) -> String:
	var dw := str(TEAMMATE_DEFAULT_WEAPONS.get(char_id, "iron_pipe"))
	if not weapon_def(dw).is_empty():
		return dw
	if not weapon_def("iron_pipe").is_empty():
		return "iron_pipe"
	return ""


func reset() -> void:
	flags.clear()
	talk_count.clear()
	objective = ""
	_obj_key = ""
	_obj_args = {}
	_init_defaults()
	_sync_player_max_hp(false)
	sync_debug_cheats()


## 按 Settings 的调试作弊开关同步到运行期状态（开始新游戏/读档/开关切换时调用）
func sync_debug_cheats() -> void:
	var st := get_node_or_null("/root/Settings")
	if st == null:
		debug_infinite_money = false
		debug_infinite_hp = false
		return
	debug_infinite_money = bool(st.debug_infinite_money)
	debug_infinite_hp = bool(st.debug_infinite_hp)
	if debug_infinite_money and currency < DEBUG_INFINITE_MONEY:
		currency = DEBUG_INFINITE_MONEY
		currency_changed.emit()
	if debug_infinite_hp:
		var mh := stat("max_hp")
		if stat("hp") != mh:
			stats["hp"] = mh
			stats_changed.emit()


# ---------------------------------------------------------------- 目标提示

func set_objective(text: String) -> void:
	objective = text
	_obj_key = ""
	_obj_args = {}
	objective_changed.emit(text)


## 用 i18n key 设置目标（切换语言时自动重译）
func set_objective_key(key: String, args: Dictionary = {}) -> void:
	_obj_key = key
	_obj_args = args.duplicate()
	objective = Loc.t(key, args)
	objective_changed.emit(objective)


func objective_text() -> String:
	if _obj_key != "":
		return Loc.t(_obj_key, _obj_args)
	return objective


func refresh_locale() -> void:
	objective = objective_text()
	objective_changed.emit(objective)


# ---------------------------------------------------------------- 标记 / 对话

func set_flag(key: String, value: Variant = true) -> void:
	flags[key] = value


func get_flag(key: String, default_value: Variant = false) -> Variant:
	return flags.get(key, default_value)


func add_talk(npc_id: String) -> int:
	talk_count[npc_id] = int(talk_count.get(npc_id, 0)) + 1
	return talk_count[npc_id]


func talked(npc_id: String) -> bool:
	return int(talk_count.get(npc_id, 0)) > 0


# ---------------------------------------------------------------- 数据表查询

func item_def(id: String) -> Dictionary:
	_load_tables()
	return _items.get(id, {})


func item_ids() -> Array:
	_load_tables()
	return _items.keys()


func weapon_def(id: String) -> Dictionary:
	_load_tables()
	return _weapons.get(id, {})


func weapon_ids() -> Array:
	_load_tables()
	return _weapons.keys()


func armor_def(id: String) -> Dictionary:
	_load_tables()
	return _armors.get(id, {})


func armor_ids() -> Array:
	_load_tables()
	return _armor_order.duplicate()


func skill_def(id: String) -> Dictionary:
	_load_tables()
	return _skills.get(id, {})


## 按 data/skills.json 顺序返回全部技能 id
func skill_ids() -> Array:
	_load_tables()
	return _skill_order.duplicate()


## 技能是否已解锁：unlock_level <= 当前等级
func skill_unlocked(id: String) -> bool:
	var d := skill_def(id)
	if d.is_empty():
		return false
	return int(d.get("unlock_level", 1)) <= level


## 已解锁的技能定义数组（按 skills.json 顺序）
func skill_defs_unlocked() -> Array:
	_load_tables()
	var out: Array = []
	for sid_v in _skill_order:
		var sid := str(sid_v)
		if skill_unlocked(sid):
			out.append(_skills[sid])
	return out


## 设置当前技能（未解锁/不存在返回 false）
## 兼容旧接口：3 技能按钮玩法实际读取 skill_slots（见下面），active_skill 仅保留给 try_skill / 旧测试
func set_active_skill(id: String) -> bool:
	if not skill_unlocked(id):
		return false
	active_skill = id
	return true


# ---------------------------------------------------------------- 技能按钮槽位（3 个）

## 按顺序把已解锁技能填入空槽（最多 SKILL_SLOT_COUNT 个），保持已有槽位并去重/剔除未解锁
func _skill_slots_normalized(base: Array) -> Array:
	_load_tables()
	var out: Array = []
	for i in SKILL_SLOT_COUNT:
		var sid := ""
		if i < base.size():
			sid = str(base[i])
		if sid != "" and (not skill_unlocked(sid) or out.has(sid)):
			sid = ""
		out.append(sid)
	for id_v in _skill_order:
		if out.find("") < 0:
			break
		var sid2 := str(id_v)
		if skill_unlocked(sid2) and not out.has(sid2):
			var empty_i := out.find("")
			if empty_i >= 0:
				out[empty_i] = sid2
	return out


func _normalize_skill_slots() -> void:
	skill_slots = _skill_slots_normalized(skill_slots)


## 当前生效的 3 个技能按钮槽位（长度固定 3，已解锁且不重复；空槽自动用未装上的已解锁技能补齐）
func skill_slots_effective() -> Array:
	return _skill_slots_normalized(skill_slots)


## 第 slot 个技能按钮（0/1/2）当前对应的技能 id；空槽返回 ""
func skill_slot_id(slot: int) -> String:
	if slot < 0 or slot >= SKILL_SLOT_COUNT:
		return ""
	var eff := skill_slots_effective()
	return str(eff[slot])


## 技能当前装配在哪个按钮（0/1/2）；未装配返回 -1
func skill_slot_of(id: String) -> int:
	if id == "":
		return -1
	return skill_slots_effective().find(id)


## 把技能 id 装到第 slot 个按钮（0..2）；已装在别的按钮则交换；未解锁/不存在返回 false
## id="" 表示清空该槽（会自动用其它未装上的已解锁技能补齐）
func set_skill_slot(slot: int, id: String) -> bool:
	if slot < 0 or slot >= SKILL_SLOT_COUNT:
		return false
	if id != "" and not skill_unlocked(id):
		return false
	var eff := skill_slots_effective()
	if id != "":
		var old_slot := eff.find(id)
		var cur := str(eff[slot])
		if old_slot == slot:
			return true
		if old_slot >= 0:
			eff[old_slot] = cur
		eff[slot] = id
	else:
		eff[slot] = ""
	skill_slots = _skill_slots_normalized(eff)
	return true


## 升级后把新解锁的技能自动填进空槽（已有 3 个槽位满则不动，由玩家在技能设置里更换）
func _autofill_skill_slots_after_unlock() -> void:
	_normalize_skill_slots()



func shop_def(id: String) -> Dictionary:
	_load_tables()
	return _shops.get(id, {})


func affection_targets() -> Array:
	_load_tables()
	return _affection_cfg.get("targets", [])


# ---------------------------------------------------------------- 数值

func stat(key: String) -> int:
	return int(stats.get(key, 0))


func add_stat(key: String, delta: int) -> void:
	if key == "hp" and debug_infinite_hp:
		stats[key] = stat("max_hp")
		stats_changed.emit()
		return
	stats[key] = int(stats.get(key, 0)) + delta
	if key == "hp":
		stats[key] = clampi(int(stats[key]), 0, stat("max_hp"))
	if key == "energy":
		stats[key] = clampi(int(stats[key]), 0, 100)
	stats_changed.emit()


func heal(amount: int) -> void:
	add_stat("hp", amount)


# ---------------------------------------------------------------- 等级 / 经验（v1.20）

## 林昼基础最大生命（不含防具）：100 + (level-1) * 15
func base_max_hp() -> int:
	return 100 + maxi(0, level - 1) * HP_PER_LEVEL


## 升到下一级所需经验：80 + (lv-1) * 40；lv<0 用当前 level；满级返回 0
func xp_to_next(lv: int = -1) -> int:
	var l := level if lv < 0 else lv
	if l >= MAX_LEVEL:
		return 0
	l = maxi(1, l)
	return XP_BASE + (l - 1) * XP_PER_LEVEL


## 增加经验并升级：返回本次共升了几级
## 升级效果：level+1、max_hp+15、hp+15；满 20 级后溢出经验清零；emit leveled_up(level) + stats_changed
## v1.20.2：主角经验不共享给队友——队友经验只来自「自己击杀怪物」（ActionCombat._kill_enemy 按击杀者给）
##   与「每过一天自然 +20」（grant_daily_teammate_xp）
func add_xp(n: int) -> int:
	if level >= MAX_LEVEL:
		xp = 0
		return 0
	if n <= 0:
		return 0
	xp += n
	var gained := 0
	while level < MAX_LEVEL:
		var need := xp_to_next(level)
		if need <= 0 or xp < need:
			break
		xp -= need
		level += 1
		gained += 1
		stats["max_hp"] = int(stats.get("max_hp", 100)) + HP_PER_LEVEL
		stats["hp"] = int(stats.get("hp", 0)) + HP_PER_LEVEL
		stats["hp"] = clampi(int(stats["hp"]), 0, int(stats["max_hp"]))
	if level >= MAX_LEVEL:
		level = MAX_LEVEL
		xp = 0
	if gained > 0:
		_autofill_skill_slots_after_unlock()
		leveled_up.emit(level)
		stats_changed.emit()
	return gained


## v1.20.1：队友基础等级（新档 / 旧档缺字段时的初始等级）
func teammate_base_level(char_id: String) -> int:
	return clampi(int(TEAMMATE_BASE_LEVEL.get(char_id, 1)), 1, MAX_LEVEL)


## v1.20.1：队友当前等级（1..MAX_LEVEL）
func teammate_level(char_id: String) -> int:
	if teammate_levels.has(char_id):
		return clampi(int(teammate_levels[char_id]), 1, MAX_LEVEL)
	return teammate_base_level(char_id)


## v1.20.1：队友当前等级内的经验值
func teammate_xp_value(char_id: String) -> int:
	if teammate_xp.has(char_id):
		return maxi(0, int(teammate_xp[char_id]))
	return 0


## v1.20.1：队友升到下一级所需经验（满级返回 0）
func teammate_xp_to_next(char_id: String) -> int:
	return xp_to_next(teammate_level(char_id))


## v1.20.1：给单个队友加经验并升级（满 20 级溢出清零）；返回本次升了几级
func add_teammate_xp(char_id: String, n: int) -> int:
	if not PARTY_CANDIDATES.has(char_id) or n <= 0:
		return 0
	var lv := teammate_level(char_id)
	if lv >= MAX_LEVEL:
		teammate_levels[char_id] = MAX_LEVEL
		teammate_xp[char_id] = 0
		return 0
	var cur := teammate_xp_value(char_id) + n
	var gained := 0
	while lv < MAX_LEVEL:
		var need := xp_to_next(lv)
		if need <= 0 or cur < need:
			break
		cur -= need
		lv += 1
		gained += 1
	if lv >= MAX_LEVEL:
		lv = MAX_LEVEL
		cur = 0
	teammate_levels[char_id] = lv
	teammate_xp[char_id] = cur
	if gained > 0:
		teammate_leveled_up.emit(char_id, lv)
	return gained


## v1.20.2：每过一天，所有队友自然获得 TEAMMATE_DAILY_XP（20）经验；同一天只发一次（flag 入存档）
## 返回本次共升了几级（已解锁队友合计；v2.3：陆昭 4/1 入队前不发放）
func grant_daily_teammate_xp(date_str: String) -> int:
	if date_str == "":
		return 0
	var fkey := "teammate_daily_xp_" + date_str
	if bool(get_flag(fkey, false)):
		return 0
	set_flag(fkey, true)
	var total_gained := 0
	for cid_v in PARTY_CANDIDATES:
		var cid := str(cid_v)
		if not party_unlocked(cid):
			continue
		total_gained += add_teammate_xp(cid, TEAMMATE_DAILY_XP)
	return total_gained


# ---------------------------------------------------------------- 五项评级（个人状态栏）

func grade(key: String) -> String:
	return str(grades.get(key, GRADE_DEFAULTS.get(key, "-")))


func set_grade(key: String, value: String) -> void:
	grades[key] = value
	grades_changed.emit()


## 评级在 GRADE_ORDER 中的序号（0 = A+ 最好，11 = D- 最差；未知返回 -1）
func grade_index(g: String) -> int:
	return GRADE_ORDER.find(g)


## 调整评级：delta +1 = 变好（向 A+），-1 = 变差（向 D-）；clamp 在 12 级序列内；emit grades_changed
func shift_grade(key: String, delta: int) -> String:
	var cur := grade(key)
	var idx := GRADE_ORDER.find(cur)
	if idx < 0:
		idx = GRADE_ORDER.find(str(GRADE_DEFAULTS.get(key, "C")))
	if idx < 0:
		idx = GRADE_ORDER.size() - 1
	var nidx := clampi(idx - delta, 0, GRADE_ORDER.size() - 1)
	var out := str(GRADE_ORDER[nidx])
	grades[key] = out
	grades_changed.emit()
	return out


func sleep_grade() -> String:
	return grade("sleep")


## 睡眠评级调整：+1 = 变好（向 A+），-1 = 变差（向 D-）
func shift_sleep_grade(delta: int) -> String:
	return shift_grade("sleep", delta)


## 睡眠是否已到最差（D-）：此时凌晨再选去打怪会猝死
func is_sleep_exhausted() -> bool:
	return sleep_grade() == "D-"


# ---------------------------------------------------------------- 人物卡（社交 / 队友状态展示）

func char_def(id: String) -> Dictionary:
	_load_tables()
	return _characters.get(id, {})


func char_model_path(id: String) -> String:
	var base := ""
	if CHAR_MODEL_OVERRIDE.has(id):
		base = "res://assets/models/characters/" + str(CHAR_MODEL_OVERRIDE[id]) + ".glb"
	else:
		var d := char_def(id)
		var m := str(d.get("model", ""))
		if m == "":
			m = "res://assets/models/characters/" + id + ".glb"
		base = m
	return SeasonOutfit.resolve_path(base)


# ---------------------------------------------------------------- 怪物图鉴

func monster_def(id: String) -> Dictionary:
	_load_tables()
	return _monsters.get(id, {})


func monster_ids() -> Array:
	_load_tables()
	return _monster_order.duplicate()


func monster_seen(id: String) -> bool:
	return int(monsters_seen.get(id, 0)) > 0


func monster_seen_count(id: String) -> int:
	return int(monsters_seen.get(id, 0))


## 记录一次怪物遭遇（由 ActionCombat._spawn_enemy 在怪物实际生成时调用；随存档保存）
func mark_monster_seen(id: String, n: int = 1) -> void:
	_load_tables()
	if id == "" or n <= 0 or not _monsters.has(id):
		return
	monsters_seen[id] = int(monsters_seen.get(id, 0)) + n


func monsters_seen_total() -> int:
	var c := 0
	for k in monsters_seen.keys():
		if int(monsters_seen[k]) > 0:
			c += 1
	return c


## 怪物图鉴是否已由钟博士交给主角：3/2 镜中大厅对话结尾设置 flag；3/3 起（含旧存档/调试章节）自动解锁
func compendium_unlocked() -> bool:
	if bool(get_flag("monster_compendium", false)):
		return true
	var ts := get_node_or_null("/root/TimeSystem")
	if ts != null and bool(ts.active) and str(ts.date_str()) >= "2009-03-03":
		return true
	return false


func _aff_relation(id: String) -> String:
	for t in affection_targets():
		if t is Dictionary and str(t.get("id", "")) == id:
			return str(t.get("relation", ""))
	return ""


## 展示用人物卡：{id, name, title, lv, hp_text, weapon, atk, def, bio, relation, aff, is_player}
## 林昼：lv = level，hp/max_hp 实时，weapon = 当前装备武器名，atk = 武器攻击，def = total_def()
## 队友（顾清岚/夏栀/周航）：lv = 实际等级（v1.20.1 起随共享经验升级），weapon = 当前装备武器名（无 "—"），
##   atk = 武器 atk（无武器回退 CHAR_BASE 基础 atk），def = total_def(id)，hp = 80 + (lv-1)*15 + 防具 hp
##   v1.20.1 额外返回 xp / xp_next / xp_max（队友经验条）
## 其余人取 CHAR_BASE，好感对象叠加好感等级与攻击/防御百分比加成
func char_profile(id: String) -> Dictionary:
	var d := char_def(id)
	var bio := Loc.char_bio(id)
	if bio == "":
		bio = str(d.get("bio", ""))
	var out := {
		"id": id,
		"name": Loc.char_name(id),
		"title": Loc.char_title(id),
		"lv": 1,
		"hp_text": "100 / 100",
		"weapon": "—",
		"atk": 10,
		"def": 10,
		"bio": bio,
		"relation": "",
		"aff": -1,
		"is_player": id == "lin_zhou",
	}
	if id == "lin_zhou":
		out.lv = level
		out.hp_text = "%d / %d" % [stat("hp"), stat("max_hp")]
		if equipped_weapon != "" and not weapon_def(equipped_weapon).is_empty():
			out.weapon = Loc.t("weapon." + equipped_weapon + ".name")
		else:
			out.weapon = "—"
		out.atk = total_atk()
		out.def = total_def()
		return out
	var base: Dictionary = CHAR_BASE.get(id, {})
	var lv := int(base.get("lv", 1))
	var atk := int(base.get("atk", 10))
	if affection.has(id):
		out.aff = aff_value(id)
		lv += aff_tier(id)   # v2.7：沿用旧 5 档等效加成（0..4），显示等级不变
		var rel := _aff_relation(id)
		if rel != "":
			out.relation = Loc.t("aff.relation." + rel)
	if EQUIP_CHARS.has(id):
		# 队友：武器决定攻击；血量 = 80 + 防具 hp；防御含防具/好感加成
		var wid := weapon_of(id)
		if wid != "" and not weapon_def(wid).is_empty():
			out.weapon = Loc.t("weapon." + wid + ".name")
			atk = total_atk(wid)
		else:
			out.weapon = "—"
		var tlv := teammate_level(id)
		out.lv = tlv
		out.xp = teammate_xp_value(id)
		out.xp_next = xp_to_next(tlv)
		out.xp_max = tlv >= MAX_LEVEL
		out.atk = atk
		out.def = total_def(id)
		var mh := max_hp_for(id)
		out.hp_text = "%d / %d" % [mh, mh]
		return out
	if affection.has(id):
		var b := aff_bonus(id)
		atk = int(round(float(atk) * (1.0 + float(b.get("atk", 0)) / 100.0)))
	out.lv = lv
	out.atk = atk
	out.def = total_def(id)
	out.hp_text = str(base.get("hp", "100 / 100"))
	var w := str(d.get("weapon", ""))
	out.weapon = w if w != "" else "—"
	return out


func damage_player(amount: int) -> int:
	if debug_infinite_hp:
		stats["hp"] = stat("max_hp")
		stats_changed.emit()
		return 0
	# 防御力：total_def()（含等级成长/防具/好感加成），def 10 为基准（不减免），超过 10 的部分按比例减伤
	var d := maxi(0, total_def() - 10)
	var final_dmg := maxi(1, int(round(float(amount) * 100.0 / (100.0 + float(d)))))
	stats["hp"] = maxi(0, stat("hp") - final_dmg)
	stats_changed.emit()
	return final_dmg


# ---------------------------------------------------------------- 好感

func aff_value(id: String) -> int:
	return int(affection.get(id, 0))


## v2.7：关系等级阈值表（从 data/affection.json 的 rank_thresholds 读取；缺失/非法回退 10 档默认）
func _aff_rank_thresholds() -> Array:
	_load_tables()
	var out: Array = []
	var parsed_ok := true
	var raw_v: Variant = _affection_cfg.get("rank_thresholds", null)
	if raw_v is Array:
		for tv in (raw_v as Array):
			if tv is int or tv is float:
				out.append(int(tv))
			else:
				parsed_ok = false
	var ok := parsed_ok and out.size() >= 2 and int(out[0]) == 0
	if ok:
		for i in range(1, out.size()):
			if int(out[i]) <= int(out[i - 1]):
				ok = false
				break
	if not ok:
		out = DEFAULT_RANK_THRESHOLDS.duplicate()
	return out


## v2.7：关系等级称号 key 列表（与阈值数量一致；缺失/数量不符/空 key 回退默认 aff.rank.N）
func _aff_rank_name_keys() -> Array:
	_load_tables()
	var n := _aff_rank_thresholds().size()
	var out: Array = []
	var raw_v: Variant = _affection_cfg.get("rank_names_key", null)
	if raw_v is Array:
		for kv in (raw_v as Array):
			out.append(str(kv))
	if out.size() != n:
		out = []
		for i in n:
			if i < DEFAULT_RANK_NAME_KEYS.size():
				out.append(str(DEFAULT_RANK_NAME_KEYS[i]))
			else:
				out.append("aff.rank.%d" % (i + 1))
	else:
		for i in n:
			if str(out[i]).strip_edges() == "":
				if i < DEFAULT_RANK_NAME_KEYS.size():
					out[i] = str(DEFAULT_RANK_NAME_KEYS[i])
				else:
					out[i] = "aff.rank.%d" % (i + 1)
	return out


## v2.7：按任意好感数值算关系等级（1..N；默认 10 档）
func aff_rank_for_value(value: int) -> int:
	var th := _aff_rank_thresholds()
	var rank := 1
	for i in range(1, th.size()):
		if value >= int(th[i]):
			rank = i + 1
		else:
			break
	return rank


## v2.7：关系等级 1..10（派生展示，不改原始好感）
func aff_rank(id: String) -> int:
	return aff_rank_for_value(aff_value(id))


## v2.7：关系等级上限（默认 10）
func aff_rank_max() -> int:
	return _aff_rank_thresholds().size()


## v2.7：某角色当前关系等级的称号 i18n key（如 aff.rank.5）
func aff_rank_name_key(id: String) -> String:
	var r := aff_rank(id)
	var keys := _aff_rank_name_keys()
	var k := ""
	if not keys.is_empty():
		k = str(keys[clampi(r - 1, 0, keys.size() - 1)])
	if k == "":
		k = "aff.rank.%d" % r
	return k


## v2.7：关系等级进度：{rank, value, cur_threshold, next_threshold, pct, is_max}
## pct ∈ [0,1]（到下一门槛的比例；满级为 1.0）；is_max 时 next_threshold = cur_threshold
func aff_rank_progress(id: String) -> Dictionary:
	var th := _aff_rank_thresholds()
	var val := aff_value(id)
	var rank := aff_rank_for_value(val)
	var idx := clampi(rank - 1, 0, th.size() - 1)
	var cur_t := int(th[idx])
	var is_max := rank >= th.size()
	var next_t := cur_t
	var pct := 1.0
	if not is_max:
		next_t = int(th[idx + 1])
		var span := next_t - cur_t
		pct = clampf(float(val - cur_t) / float(maxi(1, span)), 0.0, 1.0)
	return {
		"rank": rank,
		"value": val,
		"cur_threshold": cur_t,
		"next_threshold": next_t,
		"pct": pct,
		"is_max": is_max,
	}


## v2.7：把 10 档关系等级映射回旧 5 档战斗加成序号（0..rank_bonus.size()-1）
## 默认 10 档 → 1–2→0、3–4→1、5–6→2、7–8→3、9–10→4（旧 20/40/60/80 门槛处数值完全一致）
func aff_tier_for_rank(rank: int) -> int:
	_load_tables()
	var n := maxi(1, _aff_rank_thresholds().size())
	var bonus_n := 5
	var rb_v: Variant = _affection_cfg.get("rank_bonus", [])
	if rb_v is Array and not (rb_v as Array).is_empty():
		bonus_n = (rb_v as Array).size()
	var r := clampi(rank, 1, n)
	return clampi(int(((r - 1) * bonus_n) / n), 0, bonus_n - 1)


## v2.7：角色当前好感对应的旧 5 档加成序号（也用于 char_profile 旧等级加成保持）
func aff_tier(id: String) -> int:
	return aff_tier_for_rank(aff_rank(id))


## v2.7：是否父母（父母好感不参与今日契合，沿用 add_parent_affection 上限规则）
func _is_affection_parent(id: String) -> bool:
	if id == "lin_yue" or id == "su_qing":
		return true
	var rel := _aff_relation(id)
	return rel == "father" or rel == "mother"


## 今日契合目标是否可用：必须是好感表里的非父母目标；lu_zhao 需 party_unlocked
func _focus_target_usable(id: String) -> bool:
	if id == "" or _is_affection_parent(id):
		return false
	var found := false
	for t in affection_targets():
		if t is Dictionary and str(t.get("id", "")) == id:
			found = true
			break
	if not found:
		return false
	if id == "lu_zhao" and not party_unlocked("lu_zhao"):
		return false
	return true


## 任意 2009 日期算星期几（1=周一 … 7=周日；不依赖 TimeSystem 是否已加载日历）
func _weekday_for_date(ds: String) -> int:
	var parts := ds.split("-")
	if parts.size() != 3:
		return 7
	if not parts[0].is_valid_int() or not parts[1].is_valid_int() or not parts[2].is_valid_int():
		return 7
	var y := int(parts[0])
	var m := int(parts[1])
	var d := int(parts[2])
	if m < 1 or m > 12 or d < 1 or d > 31:
		return 7
	var t := [0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4]
	if m < 3:
		y -= 1
	var dow0 := (y + int(y / 4) - int(y / 100) + int(y / 400) + int(t[m - 1]) + d) % 7
	return 7 if dow0 == 0 else dow0


## v2.7：某日期的「今日契合」目标（按 weekday_focus；非父母目标循环；lu_zhao 未解锁回退下一个可用目标）
func affection_focus_for_date(date_str: String = "") -> String:
	_load_tables()
	var ds := date_str
	if ds == "":
		var ts := get_node_or_null("/root/TimeSystem")
		if ts != null and ts.has_method("date_str"):
			ds = str(ts.date_str())
	if ds == "":
		return ""
	var wd := _weekday_for_date(ds)
	var raw_focus: Variant = _affection_cfg.get("weekday_focus", {})
	if not (raw_focus is Dictionary):
		return ""
	var map: Dictionary = raw_focus
	var configured := ""
	if map.has(wd):
		configured = str(map[wd])
	elif map.has(str(wd)):
		configured = str(map[str(wd)])
	else:
		for k in map.keys():
			var ks := str(k)
			if ks.is_valid_int() and int(ks) == wd:
				configured = str(map[k])
				break
	if configured == "":
		return ""
	if _focus_target_usable(configured):
		return configured
	# 回退：按好感表非父母目标的顺序，从配置目标的下一个开始找第一个可用目标
	var candidates: Array = []
	for t in affection_targets():
		if t is Dictionary:
			var cid := str(t.get("id", ""))
			if cid != "" and not _is_affection_parent(cid):
				candidates.append(cid)
	if candidates.is_empty():
		return ""
	var start_idx := candidates.find(configured)
	for i in range(1, candidates.size() + 1):
		var idx := 0
		if start_idx >= 0:
			idx = (start_idx + i) % candidates.size()
		else:
			idx = (i - 1) % candidates.size()
		var cid2 := str(candidates[idx])
		if _focus_target_usable(cid2):
			return cid2
	return ""


## v2.7：好感倍率：今日契合目标 1.5，其余（含父母）1.0
func affection_boost_mul(id: String, date_str: String = "") -> float:
	if id == "" or _is_affection_parent(id):
		return 1.0
	var focus := affection_focus_for_date(date_str)
	if focus != "" and focus == id:
		return 1.5
	return 1.0


## v2.7：日常好感增加（非父母目标按今日契合倍率向上取整；delta<=0 不加成；仍走 add_affection 触发提示/升级）
## 父母误入时安全走 add_parent_affection（保持 80 封顶 / 心结 100 规则，不放大）
func add_affection_daily(id: String, delta: int, date_str: String = "") -> int:
	if not affection.has(id):
		return 0
	var old := int(affection[id])
	if delta <= 0:
		if delta == 0:
			return 0
		# 负向 delta 不加成，普通角色与父母都走 add_affection（与直接扣减语义一致）
		add_affection(id, delta)
		return int(affection[id]) - old
	if _is_affection_parent(id):
		add_parent_affection(id, delta)
		return int(affection[id]) - old
	var mul := affection_boost_mul(id, date_str)
	var add_n := delta
	if mul > 1.0:
		add_n = int(ceil(float(delta) * mul))
	add_affection(id, add_n)
	return int(affection[id]) - old


func _notify_affection_increase(id: String, old_value: int, new_value: int) -> void:
	if suppress_affection_notify:
		return
	if new_value > old_value:
		affection_increased.emit(id, new_value - old_value, new_value)
		var old_rank := aff_rank_for_value(old_value)
		var new_rank := aff_rank_for_value(new_value)
		if new_rank > old_rank:
			affection_rank_up.emit(id, new_rank, old_rank)


func add_affection(id: String, delta: int) -> void:
	if not affection.has(id):
		return
	var old := int(affection[id])
	if heart_unlocked(id):
		affection[id] = 100
		affection_changed.emit()
		_notify_affection_increase(id, old, 100)
		return
	affection[id] = clampi(old + delta, 0, 100)
	affection_changed.emit()
	_notify_affection_increase(id, old, int(affection[id]))


## 父母心结是否已解锁（100% 锁定）：su_qing -> mom_heart_unlocked；lin_yue -> dad_heart_unlocked
func heart_unlocked(id: String) -> bool:
	if id == "su_qing":
		return bool(get_flag("mom_heart_unlocked", false))
	if id == "lin_yue":
		return bool(get_flag("dad_heart_unlocked", false))
	return false


## 父母好感日常增长：未解锁心结时封顶 cap（默认 80）；已解锁则保持 100 不变
func add_parent_affection(id: String, delta: int, cap: int = 80) -> void:
	if not affection.has(id):
		return
	var old := int(affection[id])
	if heart_unlocked(id):
		affection[id] = 100
		affection_changed.emit()
		_notify_affection_increase(id, old, 100)
		return
	var cur := old
	if cur >= 100:
		return
	# 日常只增不减；上限为 max(当前值, cap)，避免已超过 80 时被日常互动拉回 80
	var limit := maxi(cur, mini(cap, 99))
	if delta <= 0:
		return
	affection[id] = clampi(cur + delta, 0, limit)
	affection_changed.emit()
	_notify_affection_increase(id, old, int(affection[id]))


## 直接设定好感值（用于心结 → 100 锁定等剧情效果）
func set_affection(id: String, value: int) -> void:
	if not affection.has(id):
		return
	var old := int(affection[id])
	affection[id] = clampi(value, 0, 100)
	affection_changed.emit()
	_notify_affection_increase(id, old, int(affection[id]))


## 解锁心结：好感置 100 并锁定（flag 由效果表另行设置或此处补上）
func unlock_heart(id: String) -> void:
	var flag := ""
	if id == "su_qing" or id == "mom":
		id = "su_qing"
		flag = "mom_heart_unlocked"
	elif id == "lin_yue" or id == "dad":
		id = "lin_yue"
		flag = "dad_heart_unlocked"
	if flag != "":
		flags[flag] = true
	if affection.has(id):
		var old := int(affection[id])
		affection[id] = 100
		affection_changed.emit()
		_notify_affection_increase(id, old, 100)


## 统一应用剧情效果（对白选项 / 台词行 / 日常循环 / 剧情导演共用）
## 支持：flag、flags、affection、affection_daily（v2.7 日常好感带今日契合倍率）、parent_aff、parent_aff_short、
##       set_affection、unlock_heart、stat、items、weapon、weapons、equip、currency、mirror_floor、xp、sleep_grade、counter；
##       未知 key 当作 flag 写入
func apply_effect(eff: Dictionary) -> void:
	if eff.is_empty():
		return
	for k in eff.keys():
		var ks := str(k)
		var v: Variant = eff[k]
		match ks:
			"flag":
				if v is String and str(v) != "":
					flags[str(v)] = true
			"flags":
				if v is Array:
					for f in v:
						flags[str(f)] = true
			"affection":
				if v is Dictionary:
					for aid in (v as Dictionary).keys():
						add_affection(str(aid), int((v as Dictionary)[aid]))
			"affection_daily":
				if v is Dictionary:
					for aid in (v as Dictionary).keys():
						add_affection_daily(str(aid), int((v as Dictionary)[aid]))
			"parent_aff":
				if v is Dictionary:
					for aid in (v as Dictionary).keys():
						add_parent_affection(str(aid), int((v as Dictionary)[aid]), 80)
			"parent_aff_short":
				if v is Dictionary:
					for aid in (v as Dictionary).keys():
						var cap := 89 if str(aid) == "su_qing" else 99
						add_parent_affection(str(aid), int((v as Dictionary)[aid]), cap)
			"set_affection":
				if v is Dictionary:
					for aid in (v as Dictionary).keys():
						set_affection(str(aid), int((v as Dictionary)[aid]))
			"unlock_heart":
				if v is Array:
					for aid in v:
						unlock_heart(str(aid))
				elif v is String:
					unlock_heart(str(v))
			"stat":
				if v is Dictionary:
					for sk in (v as Dictionary).keys():
						add_stat(str(sk), int((v as Dictionary)[sk]))
			"items":
				if v is Dictionary:
					for iid in (v as Dictionary).keys():
						add_item(str(iid), int((v as Dictionary)[iid]))
			"weapon":
				add_weapon(str(v))
			"weapons":
				if v is Array:
					for wid in v:
						add_weapon(str(wid))
			"equip":
				equip_weapon(str(v))
			"currency":
				add_currency(int(v))
			"mirror_floor":
				mirror_floor = maxi(mirror_floor, int(v))
			"xp":
				add_xp(int(v))
			"sleep_grade":
				shift_sleep_grade(int(v))
			"counter":
				if v is Dictionary:
					for ck in (v as Dictionary).keys():
						var meta_key := "counter_" + str(ck)
						set_meta(meta_key, int(get_meta(meta_key, 0)) + int((v as Dictionary)[ck]))
			_:
				flags[ks] = v


## 某好感对象当前等级的战斗加成（百分比） {atk, def}
func aff_bonus(id: String) -> Dictionary:
	_load_tables()
	var arr: Array = _affection_cfg.get("rank_bonus", [])
	var r := aff_tier(id)   # v2.7：10 档关系等级映射回旧 5 档战斗加成，数值与旧版一致
	if r >= 0 and r < arr.size() and arr[r] is Dictionary:
		return {"atk": int(arr[r].get("atk", 0)), "def": int(arr[r].get("def", 0))}
	return {"atk": 0, "def": 0}


## 队伍（队友）好感合计加成（百分比）
func party_bonus() -> Dictionary:
	var out := {"atk": 0, "def": 0}
	for t in affection_targets():
		if t is Dictionary and bool(t.get("teammate", false)):
			var b := aff_bonus(str(t.get("id", "")))
			out["atk"] = int(out["atk"]) + int(b.get("atk", 0))
			out["def"] = int(out["def"]) + int(b.get("def", 0))
	return out


## 玩家当前总攻击力：只看当前武器攻击（weapon_id 空 = equipped_weapon；空/无效返回 1）
func total_atk(weapon_id: String = "") -> int:
	var wid := weapon_id
	if wid == "":
		wid = equipped_weapon
	var d := weapon_def(wid)
	if d.is_empty():
		return 1
	return maxi(1, int(d.get("atk", 1)))


## 战斗伤害：纯武器攻击（不再加旧 stats.atk，不再乘好感攻击加成）
func attack_damage(weapon_id: String) -> float:
	var d := weapon_def(weapon_id)
	if d.is_empty():
		return 1.0
	return maxf(1.0, float(d.get("atk", 1)))


## 实际防御力：
##  林昼 = stats.def + (level-1)*2 + 防具 def，再乘好感防御百分比加成（队伍好感）
##  队友 = CHAR_BASE 基础 def + (队友等级-1)*2 + 防具 def，再乘该角色好感防御百分比加成
func total_def(char_id: String = "lin_zhou") -> int:
	if char_id == "lin_zhou":
		var bd := stat("def") + maxi(0, level - 1) * DEF_PER_LEVEL + armor_def_bonus("lin_zhou", "def")
		var pb := party_bonus()
		var def_pct := float(pb.get("def", 0))
		return maxi(0, int(round(float(bd) * (1.0 + def_pct / 100.0))))
	var base: Dictionary = CHAR_BASE.get(char_id, {})
	var tlv := teammate_level(char_id)
	var d := int(base.get("def", 10)) + maxi(0, tlv - 1) * DEF_PER_LEVEL + armor_def_bonus(char_id, "def")
	var b := aff_bonus(char_id)
	var def_pct2 := int(b.get("def", 0))
	if def_pct2 != 0:
		d = int(round(float(d) * (1.0 + float(def_pct2) / 100.0)))
	return maxi(0, d)


## 最大生命上限：林昼 = 100 + (level-1)*15 + 防具 hp；队友 = 80 + (队友等级-1)*15 + 防具 hp
func max_hp_for(char_id: String) -> int:
	if char_id == "lin_zhou":
		return base_max_hp() + armor_def_bonus("lin_zhou", "hp")
	var tlv := teammate_level(char_id)
	return TEAMMATE_BASE_HP + maxi(0, tlv - 1) * HP_PER_LEVEL + armor_def_bonus(char_id, "hp")


# ---------------------------------------------------------------- 防具（v1.20：每角色 1 槽）

func armor_of(char_id: String) -> String:
	var a := str(equipped_armors.get(char_id, ""))
	if a != "" and armor_def(a).is_empty():
		return ""
	return a


## 当前防具提供的属性加成（key: "def" / "hp"）
func armor_def_bonus(char_id: String, key: String) -> int:
	var a := armor_of(char_id)
	if a == "":
		return 0
	return int(armor_def(a).get(key, 0))


func owned_armors_for(char_id: String) -> Array:
	var v: Variant = owned_armors.get(char_id, [])
	if v is Array:
		return (v as Array).duplicate()
	return []


func owns_armor(char_id: String, id: String) -> bool:
	if id == "":
		return false
	return owned_armors_for(char_id).has(id)


func add_armor_for(char_id: String, id: String, auto_equip: bool = false) -> bool:
	if not EQUIP_CHARS.has(char_id) or id == "" or armor_def(id).is_empty():
		return false
	if owns_armor(char_id, id):
		return false
	if not owned_armors.has(char_id) or not (owned_armors[char_id] is Array):
		owned_armors[char_id] = []
	var arr: Array = owned_armors[char_id]
	arr.append(id)
	inventory_changed.emit()
	if auto_equip:
		equip_armor_for(char_id, id)
	return true


## 装备/卸下防具（id "" = 卸下）；林昼换防具时同步 stats.max_hp（变高时 hp 同加差值，变低时 clamp）
func equip_armor_for(char_id: String, id: String) -> bool:
	if not EQUIP_CHARS.has(char_id):
		return false
	if id != "":
		if armor_def(id).is_empty() or not owns_armor(char_id, id):
			return false
	var prev := armor_of(char_id)
	if prev == id:
		inventory_changed.emit()
		return true
	equipped_armors[char_id] = id
	inventory_changed.emit()
	if char_id == "lin_zhou":
		_sync_player_max_hp(true)
		stats_changed.emit()
	return true


## 林昼别名
func equip_armor(id: String) -> bool:
	return equip_armor_for("lin_zhou", id)


## 为角色购买防具（成功后自动装备）；price_override >= 0 时覆盖定义价格
func buy_armor_for(char_id: String, id: String, price_override: int = -1) -> Dictionary:
	var d := armor_def(id)
	if d.is_empty() or not EQUIP_CHARS.has(char_id):
		return {"ok": false, "reason": "ui.common.error"}
	if owns_armor(char_id, id):
		return {"ok": false, "reason": "ui.shop.owned"}
	var price := int(d.get("price", 0)) if price_override < 0 else price_override
	if currency < price:
		return {"ok": false, "reason": "ui.shop.no_money"}
	add_currency(-price)
	add_armor_for(char_id, id, true)
	return {"ok": true, "reason": ""}


## 校正林昼 stats.max_hp = max_hp_for("lin_zhou")
## gain_hp=true 且上限变高时把差值同步加到当前 hp（换防具）；否则只 clamp（不回血）
func _sync_player_max_hp(gain_hp: bool = false) -> void:
	var old_max := int(stats.get("max_hp", 0))
	var new_max := max_hp_for("lin_zhou")
	stats["max_hp"] = new_max
	var cur := int(stats.get("hp", 0))
	if gain_hp and new_max > old_max:
		cur += new_max - old_max
	stats["hp"] = clampi(cur, 0, maxi(0, new_max))


# ---------------------------------------------------------------- 每角色武器（v1.20：1 武器槽）

## 已拥有武器列表：林昼沿用 weapons；队友读 teammate_owned_weapons
func owned_weapons_for(char_id: String) -> Array:
	if char_id == "lin_zhou":
		return weapons.duplicate()
	var v: Variant = teammate_owned_weapons.get(char_id, [])
	if v is Array:
		return (v as Array).duplicate()
	return []


func owns_weapon(char_id: String, id: String) -> bool:
	if id == "":
		return false
	return owned_weapons_for(char_id).has(id)


## 当前装备武器：林昼 -> equipped_weapon；队友 -> teammate_weapons
func weapon_of(char_id: String) -> String:
	if char_id == "lin_zhou":
		return equipped_weapon
	return str(teammate_weapons.get(char_id, ""))


func add_weapon_for(char_id: String, id: String, auto_equip: bool = false) -> bool:
	if not EQUIP_CHARS.has(char_id) or id == "" or weapon_def(id).is_empty():
		return false
	if char_id == "lin_zhou":
		if weapons.has(id):
			return false
		weapons.append(id)
	else:
		if not teammate_owned_weapons.has(char_id) or not (teammate_owned_weapons[char_id] is Array):
			teammate_owned_weapons[char_id] = []
		var arr: Array = teammate_owned_weapons[char_id]
		if arr.has(id):
			return false
		arr.append(id)
	inventory_changed.emit()
	if auto_equip:
		equip_weapon_for(char_id, id)
	return true


func equip_weapon_for(char_id: String, id: String) -> bool:
	if not EQUIP_CHARS.has(char_id) or id == "":
		return false
	if not owns_weapon(char_id, id):
		return false
	if char_id == "lin_zhou":
		equipped_weapon = id
	else:
		teammate_weapons[char_id] = id
	inventory_changed.emit()
	return true


## 为角色购买武器（成功后自动装备）；price_override >= 0 时覆盖定义价格
func buy_weapon_for(char_id: String, id: String, price_override: int = -1) -> Dictionary:
	var d := weapon_def(id)
	if d.is_empty() or not EQUIP_CHARS.has(char_id):
		return {"ok": false, "reason": "ui.common.error"}
	if owns_weapon(char_id, id):
		return {"ok": false, "reason": "ui.shop.owned"}
	var price := int(d.get("price", 0)) if price_override < 0 else price_override
	if currency < price:
		return {"ok": false, "reason": "ui.shop.no_money"}
	add_currency(-price)
	add_weapon_for(char_id, id, true)
	return {"ok": true, "reason": ""}


# ---------------------------------------------------------------- 弹药（v2.8：有限弹匣 + 有限备弹，仅镜中大厅补满）

## 热兵器弹匣容量（冷兵器/无效武器 0）
func magazine_size(weapon_id: String) -> int:
	var d := weapon_def(weapon_id)
	if d.is_empty():
		return 0
	if str(d.get("type", "melee")) != "ranged":
		return 0
	return maxi(0, int(d.get("magazine", 0)))


## 当前弹匣内子弹数（weapon_ammo 里没有则返回满弹匣；冷兵器 0）
func ammo_for(weapon_id: String) -> int:
	var mag := magazine_size(weapon_id)
	if mag <= 0:
		return 0
	if weapon_ammo.has(weapon_id):
		return clampi(int(weapon_ammo[weapon_id]), 0, mag)
	return mag


func set_ammo(weapon_id: String, n: int) -> void:
	var mag := magazine_size(weapon_id)
	if mag <= 0:
		weapon_ammo.erase(weapon_id)
		return
	weapon_ammo[weapon_id] = clampi(n, 0, mag)


# ---------------------------------------------------------------- 备弹（v2.8：有限备弹，仅镜中大厅补满）

## 备弹上限（data/weapons.json 的 reserve；未配置时按弹匣×3 兜底；冷兵器/无效武器 0）
func reserve_max(weapon_id: String) -> int:
	var d := weapon_def(weapon_id)
	if d.is_empty():
		return 0
	if str(d.get("type", "melee")) != "ranged":
		return 0
	var mag := maxi(0, int(d.get("magazine", 0)))
	if mag <= 0:
		return 0
	return maxi(0, int(d.get("reserve", mag * 3)))


## 玩家当前备弹数（weapon_reserve 里没有则返回满备弹；冷兵器 0）
func reserve_for(weapon_id: String) -> int:
	var rmax := reserve_max(weapon_id)
	if rmax <= 0:
		return 0
	if weapon_reserve.has(weapon_id):
		return clampi(int(weapon_reserve[weapon_id]), 0, rmax)
	return rmax


func set_reserve(weapon_id: String, n: int) -> void:
	var rmax := reserve_max(weapon_id)
	if rmax <= 0:
		weapon_reserve.erase(weapon_id)
		return
	weapon_reserve[weapon_id] = clampi(n, 0, rmax)


## 队友当前弹匣内子弹数（char_id + weapon_id；无记录默认满弹匣）
func teammate_ammo_for(char_id: String, weapon_id: String) -> int:
	var mag := magazine_size(weapon_id)
	if mag <= 0:
		return 0
	var dm: Variant = teammate_weapon_ammo.get(char_id, null)
	if dm is Dictionary and (dm as Dictionary).has(weapon_id):
		return clampi(int((dm as Dictionary)[weapon_id]), 0, mag)
	return mag


func set_teammate_ammo(char_id: String, weapon_id: String, n: int) -> void:
	if char_id == "" or magazine_size(weapon_id) <= 0:
		return
	if not (teammate_weapon_ammo.get(char_id, null) is Dictionary):
		teammate_weapon_ammo[char_id] = {}
	(teammate_weapon_ammo[char_id] as Dictionary)[weapon_id] = clampi(n, 0, magazine_size(weapon_id))


## 队友当前备弹数（无记录默认满备弹；冷兵器 0）
func teammate_reserve_for(char_id: String, weapon_id: String) -> int:
	var rmax := reserve_max(weapon_id)
	if rmax <= 0:
		return 0
	var dr: Variant = teammate_weapon_reserve.get(char_id, null)
	if dr is Dictionary and (dr as Dictionary).has(weapon_id):
		return clampi(int((dr as Dictionary)[weapon_id]), 0, rmax)
	return rmax


func set_teammate_reserve(char_id: String, weapon_id: String, n: int) -> void:
	if char_id == "" or reserve_max(weapon_id) <= 0:
		return
	if not (teammate_weapon_reserve.get(char_id, null) is Dictionary):
		teammate_weapon_reserve[char_id] = {}
	(teammate_weapon_reserve[char_id] as Dictionary)[weapon_id] = clampi(n, 0, reserve_max(weapon_id))


## v2.8：镜中大厅补满所有弹药（玩家 + 全部队友候选人的所有已配置远程武器：弹匣满 + 备弹满）
## 返回实际发生变化的条目数（0 表示本来就是满的）
func refill_ammo() -> int:
	_load_tables()
	var changed := 0
	for wid_v in _weapons.keys():
		var wid := str(wid_v)
		var mag := magazine_size(wid)
		if mag <= 0:
			continue
		var rmax := reserve_max(wid)
		if ammo_for(wid) != mag or reserve_for(wid) != rmax:
			changed += 1
		weapon_ammo[wid] = mag
		weapon_reserve[wid] = rmax
	for cid_v in PARTY_CANDIDATES:
		var cid := str(cid_v)
		for wid2_v in _weapons.keys():
			var wid2 := str(wid2_v)
			var mag2 := magazine_size(wid2)
			if mag2 <= 0:
				continue
			var rmax2 := reserve_max(wid2)
			if teammate_ammo_for(cid, wid2) != mag2 or teammate_reserve_for(cid, wid2) != rmax2:
				changed += 1
			set_teammate_ammo(cid, wid2, mag2)
			set_teammate_reserve(cid, wid2, rmax2)
	return changed


# ---------------------------------------------------------------- 每日爬塔计数（v1.20：每天 20 层）

## 今天已爬层数；跨天自动清零（按 TimeSystem.date_str()）
func climb_today() -> int:
	var ts := get_node_or_null("/root/TimeSystem")
	if ts == null:
		return mirror_climb_count
	var ds := str(ts.date_str())
	if mirror_climb_date != ds:
		mirror_climb_date = ds
		mirror_climb_count = 0
	return mirror_climb_count


func climb_add(n: int = 1) -> int:
	climb_today()
	mirror_climb_count = maxi(0, mirror_climb_count + n)
	return mirror_climb_count


func climb_remaining() -> int:
	return maxi(0, CLIMB_LIMIT - climb_today())


# ---------------------------------------------------------------- 背包 / 武器 / 货币

func add_item(id: String, n: int = 1) -> void:
	if not _items.has(id):
		_load_tables()
	items[id] = int(items.get(id, 0)) + n
	if int(items[id]) <= 0:
		items.erase(id)
	inventory_changed.emit()


func item_count(id: String) -> int:
	return int(items.get(id, 0))


func has_item(id: String) -> bool:
	return int(items.get(id, 0)) > 0


## 当前是否允许使用该道具（usable_in: mirror_only / always / never）
func can_use_item(id: String) -> bool:
	var d := item_def(id)
	if d.is_empty():
		return false
	if int(items.get(id, 0)) <= 0:
		return false
	match str(d.get("usable_in", "never")):
		"always":
			return true
		"mirror_only":
			return in_mirror_world
		_:
			return false


## 使用道具：返回 {ok: bool, reason: key, effect: {...}}（不处理传送等场景效果，由调用方处理）
## v1.20：effect.xp 在此直接结算（满级返回 ui.backpack.level_max 且不消耗）；
##        mystery_box / regen / invincible 仍扣道具并返回 effect，由 main 的 effect_applied 处理
func use_item(id: String) -> Dictionary:
	var d := item_def(id)
	if d.is_empty() or int(items.get(id, 0)) <= 0:
		return {"ok": false, "reason": "ui.backpack.no_item"}
	if not can_use_item(id):
		return {"ok": false, "reason": "ui.backpack.mirror_only"}
	var eff: Dictionary = d.get("effect", {})
	if eff.has("heal"):
		if stat("hp") >= stat("max_hp"):
			return {"ok": false, "reason": "ui.backpack.hp_full"}
		add_stat("hp", int(eff["heal"]))
	if eff.has("energy"):
		if stat("energy") >= 100:
			return {"ok": false, "reason": "ui.backpack.energy_full"}
		add_stat("energy", int(eff["energy"]))
	if eff.has("xp"):
		if level >= MAX_LEVEL:
			return {"ok": false, "reason": "ui.backpack.level_max"}
		add_xp(int(eff["xp"]))
	add_item(id, -1)
	return {"ok": true, "reason": "", "effect": eff}


func own_weapon(id: String) -> bool:
	return weapons.has(id)


## 玩家旧接口：委托给 add_weapon_for("lin_zhou", id)
func add_weapon(id: String) -> bool:
	return add_weapon_for("lin_zhou", id)


## 玩家旧接口：委托给 equip_weapon_for("lin_zhou", id)
func equip_weapon(id: String) -> bool:
	return equip_weapon_for("lin_zhou", id)


func add_currency(n: int) -> void:
	currency = maxi(0, currency + n)
	if debug_infinite_money:
		currency = maxi(currency, DEBUG_INFINITE_MONEY)
	currency_changed.emit()


# ---------------------------------------------------------------- 队伍编成（镜中大厅）

## v2.3：队友是否已解锁（陆昭需 flag lu_zhao_joined：2009-04-01 入队；其余候选默认解锁）
func party_unlocked(id: String) -> bool:
	if not PARTY_CANDIDATES.has(id):
		return false
	if id == "lu_zhao":
		return bool(get_flag("lu_zhao_joined", false))
	return true


## v2.3：当前可编成的队友 id（保持 PARTY_CANDIDATES 顺序；4/1 前不含陆昭）
func party_available_ids() -> Array:
	var out: Array = []
	for id_v in PARTY_CANDIDATES:
		var id := str(id_v)
		if party_unlocked(id):
			out.append(id)
	return out


## 当前生效的队友列表（过滤非法/未解锁 id / 去重 / 最多 2 人；为空则回退默认）
func party_ids_effective() -> Array:
	var out: Array = []
	for id_v in party_ids:
		var id := str(id_v)
		if PARTY_CANDIDATES.has(id) and party_unlocked(id) and not out.has(id):
			out.append(id)
		if out.size() >= 2:
			break
	if out.is_empty():
		out = PARTY_DEFAULT.duplicate()
	return out


## 设置上阵队友（最多 2 人；未解锁/非法 id 被忽略；空/非法回退默认）
func set_party(ids: Array) -> void:
	var out: Array = []
	for id_v in ids:
		var id := str(id_v)
		if PARTY_CANDIDATES.has(id) and party_unlocked(id) and not out.has(id):
			out.append(id)
		if out.size() >= 2:
			break
	if out.is_empty():
		out = PARTY_DEFAULT.duplicate()
	party_ids = out


## 玩家旧接口：= buy_weapon_for("lin_zhou", id)（购买成功后自动装备）
func buy_weapon(id: String) -> Dictionary:
	return buy_weapon_for("lin_zhou", id)


## 按指定单价购买道具（price 为单价，总价 = price * n）
func buy_item_at(id: String, price: int, n: int = 1) -> Dictionary:
	var d := item_def(id)
	if d.is_empty() or n <= 0:
		return {"ok": false, "reason": "ui.common.error"}
	var total := maxi(0, price) * n
	if currency < total:
		return {"ok": false, "reason": "ui.shop.no_money"}
	add_currency(-total)
	add_item(id, n)
	return {"ok": true, "reason": ""}


## 玩家旧接口：按道具定义价格调用 buy_item_at
func buy_item(id: String, n: int = 1) -> Dictionary:
	var d := item_def(id)
	if d.is_empty() or n <= 0:
		return {"ok": false, "reason": "ui.common.error"}
	return buy_item_at(id, int(d.get("price", 0)), n)


# ---------------------------------------------------------------- 存档序列化

func to_dict() -> Dictionary:
	return {
		"flags": flags.duplicate(true),
		"talk_count": talk_count.duplicate(true),
		"objective": objective,
		"obj_key": _obj_key,
		"obj_args": _obj_args.duplicate(true),
		"stats": stats.duplicate(true),
		"grades": grades.duplicate(true),
		"affection": affection.duplicate(true),
		"items": items.duplicate(true),
		"weapons": weapons.duplicate(),
		"equipped_weapon": equipped_weapon,
		"currency": currency,
		"mirror_floor": mirror_floor,
		"in_mirror_world": in_mirror_world,
		"party_ids": party_ids_effective(),
		"monsters_seen": monsters_seen.duplicate(true),
		# ---- v1.20 新字段 ----
		"level": level,
		"xp": xp,
		"active_skill": active_skill,
		"skill_slots": skill_slots_effective(),
		"weapon_ammo": weapon_ammo.duplicate(true),
		"weapon_reserve": weapon_reserve.duplicate(true),
		"teammate_weapon_ammo": teammate_weapon_ammo.duplicate(true),
		"teammate_weapon_reserve": teammate_weapon_reserve.duplicate(true),
		"teammate_weapons": teammate_weapons.duplicate(true),
		"teammate_owned_weapons": teammate_owned_weapons.duplicate(true),
		"teammate_levels": teammate_levels.duplicate(true),
		"teammate_xp": teammate_xp.duplicate(true),
		"owned_armors": owned_armors.duplicate(true),
		"equipped_armors": equipped_armors.duplicate(true),
		"mirror_climb_date": mirror_climb_date,
		"mirror_climb_count": mirror_climb_count,
	}


func from_dict(d: Dictionary) -> void:
	_init_defaults()
	flags = {}
	if d.get("flags") is Dictionary:
		flags = (d.get("flags") as Dictionary).duplicate(true)
	# JSON 读回的数字全是 float：整数值统一还原成 int，避免存档后显示/比较出现 12.0 之类的值
	for fk in flags.keys():
		var fv: Variant = flags[fk]
		if fv is float and float(fv) == float(int(fv)):
			flags[fk] = int(fv)
	talk_count = {}
	if d.get("talk_count") is Dictionary:
		talk_count = (d.get("talk_count") as Dictionary).duplicate(true)
	for tk in talk_count.keys():
		talk_count[tk] = int(talk_count[tk])
	_obj_key = str(d.get("obj_key", ""))
	_obj_args = {}
	if d.get("obj_args") is Dictionary:
		_obj_args = (d.get("obj_args") as Dictionary).duplicate(true)
	for ok in _obj_args.keys():
		var ov: Variant = _obj_args[ok]
		if ov is float and float(ov) == float(int(ov)):
			_obj_args[ok] = int(ov)
	objective = str(d.get("objective", ""))
	if d.get("stats") is Dictionary:
		stats = (d.get("stats") as Dictionary).duplicate(true)
	for sk in stats.keys():
		stats[sk] = int(stats[sk])
	# v1.20：攻击力只看武器，旧存档里的 stats.atk 丢弃
	stats.erase("atk")
	if d.get("grades") is Dictionary:
		grades = (d.get("grades") as Dictionary).duplicate(true)
	if d.get("affection") is Dictionary:
		affection = (d.get("affection") as Dictionary).duplicate(true)
		for ak in affection.keys():
			affection[ak] = int(affection[ak])
	if d.get("items") is Dictionary:
		items = (d.get("items") as Dictionary).duplicate(true)
		for ik in items.keys():
			items[ik] = int(items[ik])
	# ---- 林昼武器（旧字段 weapons / equipped_weapon 迁移为林昼的拥有 / 装备）----
	if d.get("weapons") is Array:
		weapons = []
		for wv in (d.get("weapons") as Array):
			var wid := str(wv)
			if wid != "" and not weapon_def(wid).is_empty() and not weapons.has(wid):
				weapons.append(wid)
	if weapons.is_empty() and not weapon_def("iron_pipe").is_empty():
		weapons = ["iron_pipe"]
	equipped_weapon = str(d.get("equipped_weapon", equipped_weapon))
	if not weapons.has(equipped_weapon):
		equipped_weapon = str(weapons[0]) if not weapons.is_empty() else "iron_pipe"
	currency = int(d.get("currency", 0))
	mirror_floor = maxi(1, int(d.get("mirror_floor", 1)))
	in_mirror_world = bool(d.get("in_mirror_world", false))
	party_ids = PARTY_DEFAULT.duplicate()
	var saved_party: Variant = d.get("party_ids", [])
	if saved_party is Array:
		set_party(saved_party)
	monsters_seen = {}
	if d.get("monsters_seen") is Dictionary:
		var msaved: Dictionary = d.get("monsters_seen", {})
		for mk in msaved.keys():
			var mcnt := int(msaved[mk])
			if mcnt > 0 and _monsters.has(str(mk)):
				monsters_seen[str(mk)] = mcnt
	elif mirror_floor >= 2 or bool(flags.get("ch1_done", false)) or bool(flags.get("stealth_tutorial_done", false)):
		# 旧存档迁移：至少已经遭遇过教学/前两层必出现的镜屑
		monsters_seen["mirror_shard"] = 1
	# ---- v1.20：等级 / 经验 / 技能 / 弹药（旧档缺省用默认值）----
	level = clampi(int(d.get("level", 1)), 1, MAX_LEVEL)
	xp = maxi(0, int(d.get("xp", 0)))
	if level >= MAX_LEVEL:
		xp = 0
	active_skill = "parry"
	var asaved := str(d.get("active_skill", "parry"))
	if asaved != "" and skill_unlocked(asaved):
		active_skill = asaved
	# 3 技能按钮槽位（旧档缺 skill_slots → 按已解锁顺序自动填前 3 个）
	skill_slots = []
	var ssaved: Variant = d.get("skill_slots", null)
	if ssaved is Array:
		for sv in (ssaved as Array):
			skill_slots.append(str(sv))
	_normalize_skill_slots()
	weapon_ammo = {}
	weapon_reserve = {}
	teammate_weapon_ammo = {}
	teammate_weapon_reserve = {}
	if d.get("weapon_ammo") is Dictionary:
		var wasaved: Dictionary = d.get("weapon_ammo", {})
		for wk in wasaved.keys():
			var wid2 := str(wk)
			var mag := magazine_size(wid2)
			if mag > 0:
				weapon_ammo[wid2] = clampi(int(wasaved[wk]), 0, mag)
	if d.get("weapon_reserve") is Dictionary:
		var wrsaved: Dictionary = d.get("weapon_reserve", {})
		for wrk in wrsaved.keys():
			var widr := str(wrk)
			var rmax := reserve_max(widr)
			if rmax > 0:
				weapon_reserve[widr] = clampi(int(wrsaved[wrk]), 0, rmax)
	if d.get("teammate_weapon_ammo") is Dictionary:
		var twa: Dictionary = d.get("teammate_weapon_ammo", {})
		for tck in twa.keys():
			var tcid := str(tck)
			var tdict_v: Variant = twa[tck]
			if not (tdict_v is Dictionary):
				continue
			for twk in (tdict_v as Dictionary).keys():
				var twid := str(twk)
				if magazine_size(twid) > 0:
					set_teammate_ammo(tcid, twid, int((tdict_v as Dictionary)[twk]))
	if d.get("teammate_weapon_reserve") is Dictionary:
		var twr: Dictionary = d.get("teammate_weapon_reserve", {})
		for trk in twr.keys():
			var trcid := str(trk)
			var trdict_v: Variant = twr[trk]
			if not (trdict_v is Dictionary):
				continue
			for trwk in (trdict_v as Dictionary).keys():
				var trwid := str(trwk)
				if reserve_max(trwid) > 0:
					set_teammate_reserve(trcid, trwid, int((trdict_v as Dictionary)[trwk]))
	# ---- v1.20：队友武器（缺字段 → 默认武器；装备不在已拥有列表 → 回退默认）----
	teammate_weapons = {}
	teammate_owned_weapons = {}
	var saved_tow: Variant = d.get("teammate_owned_weapons", null)
	var saved_tw: Variant = d.get("teammate_weapons", null)
	for cid_v in PARTY_CANDIDATES:
		var cid := str(cid_v)
		var dw := _default_teammate_weapon(cid)
		var owned_w: Array = []
		if saved_tow is Dictionary and (saved_tow as Dictionary).has(cid):
			var ow_v: Variant = (saved_tow as Dictionary)[cid]
			if ow_v is Array:
				for wv2 in (ow_v as Array):
					var wid3 := str(wv2)
					if wid3 != "" and not weapon_def(wid3).is_empty() and not owned_w.has(wid3):
						owned_w.append(wid3)
		# 队友始终拥有默认武器（旧档/损坏存档兜底）
		if dw != "" and not owned_w.has(dw):
			owned_w.append(dw)
		teammate_owned_weapons[cid] = owned_w
		var eq := ""
		if saved_tw is Dictionary and (saved_tw as Dictionary).has(cid):
			eq = str((saved_tw as Dictionary)[cid])
		if eq != "" and owned_w.has(eq) and not weapon_def(eq).is_empty():
			teammate_weapons[cid] = eq
		elif dw != "" and owned_w.has(dw):
			teammate_weapons[cid] = dw
		elif not owned_w.is_empty():
			teammate_weapons[cid] = str(owned_w[0])
		else:
			teammate_weapons[cid] = ""
	# ---- v1.20.1：队友等级 / 经验（旧档缺字段 → 基础等级 / 0 经验）----
	teammate_levels = {}
	teammate_xp = {}
	var saved_tl: Variant = d.get("teammate_levels", null)
	var saved_tx: Variant = d.get("teammate_xp", null)
	for cid3_v in PARTY_CANDIDATES:
		var cid3 := str(cid3_v)
		var tlv2 := teammate_base_level(cid3)
		if saved_tl is Dictionary and (saved_tl as Dictionary).has(cid3):
			tlv2 = clampi(int((saved_tl as Dictionary)[cid3]), 1, MAX_LEVEL)
		teammate_levels[cid3] = tlv2
		var tx2 := 0
		if saved_tx is Dictionary and (saved_tx as Dictionary).has(cid3):
			tx2 = maxi(0, int((saved_tx as Dictionary)[cid3]))
		if tlv2 >= MAX_LEVEL:
			tx2 = 0
		teammate_xp[cid3] = tx2
	# ---- v1.20：防具（旧档缺字段 → 全空，不自动给任何防具）----
	owned_armors = {}
	equipped_armors = {}
	var saved_oa: Variant = d.get("owned_armors", null)
	var saved_ea: Variant = d.get("equipped_armors", null)
	for ec_v in EQUIP_CHARS:
		var ec := str(ec_v)
		var oa: Array = []
		if saved_oa is Dictionary and (saved_oa as Dictionary).has(ec):
			var oa_v: Variant = (saved_oa as Dictionary)[ec]
			if oa_v is Array:
				for av in (oa_v as Array):
					var aid := str(av)
					if aid != "" and not armor_def(aid).is_empty() and not oa.has(aid):
						oa.append(aid)
		owned_armors[ec] = oa
		var ea := ""
		if saved_ea is Dictionary and (saved_ea as Dictionary).has(ec):
			ea = str((saved_ea as Dictionary)[ec])
		if ea != "" and oa.has(ea) and not armor_def(ea).is_empty():
			equipped_armors[ec] = ea
		else:
			equipped_armors[ec] = ""
	# ---- v1.20：每日爬塔计数 ----
	mirror_climb_date = str(d.get("mirror_climb_date", ""))
	mirror_climb_count = maxi(0, int(d.get("mirror_climb_count", 0)))
	# 校正林昼最大生命（100 + 等级成长 + 防具 hp），hp 只做 clamp、不自动回血
	_sync_player_max_hp(false)
	sync_debug_cheats()
	objective_changed.emit(objective_text())
	stats_changed.emit()
	grades_changed.emit()
	inventory_changed.emit()
	affection_changed.emit()
	currency_changed.emit()
