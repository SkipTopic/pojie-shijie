extends Node
## 全局游戏状态：目标提示、标记、对话计数、数值（stats）、好感（affection）、背包/武器/镜币
## 数据表：data/items.json、data/weapons.json、data/affection.json、data/shops.json

signal objective_changed(text: String)
signal stats_changed
signal grades_changed
signal inventory_changed
signal affection_changed
signal currency_changed

const ITEMS_PATH := "res://data/items.json"
const WEAPONS_PATH := "res://data/weapons.json"
const AFFECTION_PATH := "res://data/affection.json"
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
	"chen_li": {"lv": 5, "hp": "110 / 110", "atk": 12, "def": 8},
	"lin_yue": {"lv": 4, "hp": "120 / 120", "atk": 14, "def": 12},
	"su_qing": {"lv": 4, "hp": "100 / 100", "atk": 10, "def": 10},
}
## 无独立模型时的替代模型（周航用学生模型 student_c）
const CHAR_MODEL_OVERRIDE := {"zhou_hang": "student_c"}
## 大厅「队伍编成」可选队友（最多上阵 2 人；默认顾清岚 + 夏栀）
const PARTY_CANDIDATES := ["gu_qinglan", "xia_zhi", "zhou_hang"]
const PARTY_DEFAULT := ["gu_qinglan", "xia_zhi"]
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
# 调试作弊（从 Settings 同步；不进存档：开新游戏/读档时按 Settings 重新套用）
var debug_infinite_money := false
var debug_infinite_hp := false

# ---- 数据表缓存 ----
static var _items: Dictionary = {}
static var _weapons: Dictionary = {}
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
		"atk": 20, "def": 10,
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


func reset() -> void:
	flags.clear()
	talk_count.clear()
	objective = ""
	_obj_key = ""
	_obj_args = {}
	_init_defaults()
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


# ---------------------------------------------------------------- 五项评级（个人状态栏）

func grade(key: String) -> String:
	return str(grades.get(key, GRADE_DEFAULTS.get(key, "-")))


func set_grade(key: String, value: String) -> void:
	grades[key] = value
	grades_changed.emit()


# ---------------------------------------------------------------- 人物卡（社交 / 队友状态展示）

func char_def(id: String) -> Dictionary:
	_load_tables()
	return _characters.get(id, {})


func char_model_path(id: String) -> String:
	if CHAR_MODEL_OVERRIDE.has(id):
		return "res://assets/models/characters/" + str(CHAR_MODEL_OVERRIDE[id]) + ".glb"
	var d := char_def(id)
	var m := str(d.get("model", ""))
	if m == "":
		m = "res://assets/models/characters/" + id + ".glb"
	return m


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
## 林昼取实时数值（等级 / 血量 / 当前武器 / 攻防）；其余人取 CHAR_BASE，好感对象叠加好感等级与加成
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
		out.lv = 1 + int((stat("iq") + stat("eq")) / 40.0)
		out.hp_text = "%d / %d" % [stat("hp"), stat("max_hp")]
		out.weapon = Loc.t("weapon." + equipped_weapon + ".name")
		out.atk = total_atk()
		out.def = total_def()
		return out
	var base: Dictionary = CHAR_BASE.get(id, {})
	var lv := int(base.get("lv", 1))
	var atk := int(base.get("atk", 10))
	var df := int(base.get("def", 10))
	if affection.has(id):
		out.aff = aff_value(id)
		lv += aff_rank(id) - 1
		var b := aff_bonus(id)
		atk = int(round(float(atk) * (1.0 + float(b.get("atk", 0)) / 100.0)))
		df = int(round(float(df) * (1.0 + float(b.get("def", 0)) / 100.0)))
		var rel := _aff_relation(id)
		if rel != "":
			out.relation = Loc.t("aff.relation." + rel)
	out.lv = lv
	out.atk = atk
	out.def = df
	out.hp_text = str(base.get("hp", "100 / 100"))
	var w := str(d.get("weapon", ""))
	out.weapon = w if w != "" else "—"
	return out


func damage_player(amount: int) -> int:
	if debug_infinite_hp:
		stats["hp"] = stat("max_hp")
		stats_changed.emit()
		return 0
	# 防御力：def 10 为基准（不减免），超过 10 的部分按比例减伤
	var d := maxi(0, stat("def") - 10)
	var final_dmg := maxi(1, int(round(float(amount) * 100.0 / (100.0 + float(d)))))
	stats["hp"] = maxi(0, stat("hp") - final_dmg)
	stats_changed.emit()
	return final_dmg


# ---------------------------------------------------------------- 好感

func aff_value(id: String) -> int:
	return int(affection.get(id, 0))


func aff_rank(id: String) -> int:
	return clampi(1 + int(aff_value(id) / 20), 1, 5)


func add_affection(id: String, delta: int) -> void:
	if not affection.has(id):
		return
	if heart_unlocked(id):
		affection[id] = 100
		affection_changed.emit()
		return
	affection[id] = clampi(int(affection[id]) + delta, 0, 100)
	affection_changed.emit()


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
	if heart_unlocked(id):
		affection[id] = 100
		affection_changed.emit()
		return
	var cur := int(affection[id])
	if cur >= 100:
		return
	# 日常只增不减；上限为 max(当前值, cap)，避免已超过 80 时被日常互动拉回 80
	var limit := maxi(cur, mini(cap, 99))
	if delta <= 0:
		return
	affection[id] = clampi(cur + delta, 0, limit)
	affection_changed.emit()


## 直接设定好感值（用于心结 → 100 锁定等剧情效果）
func set_affection(id: String, value: int) -> void:
	if not affection.has(id):
		return
	affection[id] = clampi(value, 0, 100)
	affection_changed.emit()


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
		affection[id] = 100
		affection_changed.emit()


## 统一应用剧情效果（对白选项 / 台词行 / 日常循环 / 剧情导演共用）
## 支持：flag、flags、affection、parent_aff、parent_aff_short、set_affection、unlock_heart、
##       stat、items、weapon、weapons、equip、currency、mirror_floor、counter；未知 key 当作 flag 写入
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
	var r := aff_rank(id) - 1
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


## 玩家当前总攻击力（基础 + 武器 + 好感加成）
func total_atk() -> int:
	var w := weapon_def(equipped_weapon)
	var base_atk := stat("atk") + int(w.get("atk", 0)) - 20
	var b := party_bonus()
	return maxi(1, int(round(float(maxi(1, base_atk)) * (1.0 + float(b.get("atk", 0)) / 100.0))))


## 实际防御力（基础 + 好感加成）
func total_def() -> int:
	var b := party_bonus()
	return maxi(0, int(round(float(stat("def")) * (1.0 + float(b.get("def", 0)) / 100.0))))


## 战斗伤害：武器攻击 + (攻击力属性 - 20) 后按好感加成放大
func attack_damage(weapon_id: String) -> float:
	var w := weapon_def(weapon_id)
	var base := float(int(w.get("atk", 20))) + float(stat("atk") - 20)
	var b := party_bonus()
	return maxf(1.0, base * (1.0 + float(b.get("atk", 0)) / 100.0))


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
	add_item(id, -1)
	return {"ok": true, "reason": "", "effect": eff}


func own_weapon(id: String) -> bool:
	return weapons.has(id)


func add_weapon(id: String) -> bool:
	if weapons.has(id) or weapon_def(id).is_empty():
		return false
	weapons.append(id)
	inventory_changed.emit()
	return true


func equip_weapon(id: String) -> bool:
	if not weapons.has(id):
		return false
	equipped_weapon = id
	inventory_changed.emit()
	return true


func add_currency(n: int) -> void:
	currency = maxi(0, currency + n)
	if debug_infinite_money:
		currency = maxi(currency, DEBUG_INFINITE_MONEY)
	currency_changed.emit()


# ---------------------------------------------------------------- 队伍编成（镜中大厅）

## 当前生效的队友列表（过滤非法 id / 去重 / 最多 2 人；为空则回退默认）
func party_ids_effective() -> Array:
	var out: Array = []
	for id_v in party_ids:
		var id := str(id_v)
		if PARTY_CANDIDATES.has(id) and not out.has(id):
			out.append(id)
		if out.size() >= 2:
			break
	if out.is_empty():
		out = PARTY_DEFAULT.duplicate()
	return out


## 设置上阵队友（最多 2 人；空/非法回退默认）
func set_party(ids: Array) -> void:
	var out: Array = []
	for id_v in ids:
		var id := str(id_v)
		if PARTY_CANDIDATES.has(id) and not out.has(id):
			out.append(id)
		if out.size() >= 2:
			break
	if out.is_empty():
		out = PARTY_DEFAULT.duplicate()
	party_ids = out


func buy_weapon(id: String) -> Dictionary:
	var d := weapon_def(id)
	if d.is_empty():
		return {"ok": false, "reason": "ui.common.error"}
	if weapons.has(id):
		return {"ok": false, "reason": "ui.shop.owned"}
	var price := int(d.get("price", 0))
	if currency < price:
		return {"ok": false, "reason": "ui.shop.no_money"}
	add_currency(-price)
	add_weapon(id)
	return {"ok": true, "reason": ""}


func buy_item(id: String, n: int = 1) -> Dictionary:
	var d := item_def(id)
	if d.is_empty():
		return {"ok": false, "reason": "ui.common.error"}
	var price := int(d.get("price", 0)) * n
	if currency < price:
		return {"ok": false, "reason": "ui.shop.no_money"}
	add_currency(-price)
	add_item(id, n)
	return {"ok": true, "reason": ""}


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
	}


func from_dict(d: Dictionary) -> void:
	_init_defaults()
	flags = (d.get("flags", {}) as Dictionary).duplicate(true)
	# JSON 读回的数字全是 float：整数值统一还原成 int，避免存档后显示/比较出现 12.0 之类的值
	for fk in flags.keys():
		var fv: Variant = flags[fk]
		if fv is float and float(fv) == float(int(fv)):
			flags[fk] = int(fv)
	talk_count = (d.get("talk_count", {}) as Dictionary).duplicate(true)
	for tk in talk_count.keys():
		talk_count[tk] = int(talk_count[tk])
	_obj_key = str(d.get("obj_key", ""))
	_obj_args = (d.get("obj_args", {}) as Dictionary).duplicate(true)
	for ok in _obj_args.keys():
		var ov: Variant = _obj_args[ok]
		if ov is float and float(ov) == float(int(ov)):
			_obj_args[ok] = int(ov)
	objective = str(d.get("objective", ""))
	stats = (d.get("stats", stats) as Dictionary).duplicate(true)
	for sk in stats.keys():
		stats[sk] = int(stats[sk])
	grades = (d.get("grades", GRADE_DEFAULTS) as Dictionary).duplicate(true)
	affection = (d.get("affection", affection) as Dictionary).duplicate(true)
	for ak in affection.keys():
		affection[ak] = int(affection[ak])
	items = (d.get("items", items) as Dictionary).duplicate(true)
	for ik in items.keys():
		items[ik] = int(items[ik])
	weapons = (d.get("weapons", weapons) as Array).duplicate()
	equipped_weapon = str(d.get("equipped_weapon", "iron_pipe"))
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
	sync_debug_cheats()
	objective_changed.emit(objective_text())
	stats_changed.emit()
	grades_changed.emit()
	inventory_changed.emit()
	affection_changed.emit()
	currency_changed.emit()
