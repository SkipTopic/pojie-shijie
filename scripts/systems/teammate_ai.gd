class_name TeammateAI
extends Node3D
## 队友 AI（镜中世界）：跟随玩家 + 自动攻击最近的敌人 + 受击 / 阵亡（v1.19 起阵亡跨层保持，需复活药剂或离开迷宫）
## v1.20：按 GameState 装备读取武器（近战/远程）、弹药/换弹、防御减伤、最大生命（防具/好感）

const SeasonOutfit := preload("res://scripts/systems/season_outfit.gd")
const DEFAULT_WEAPON := {
	"gu_qinglan": "frost_line",
	"xia_zhi": "orange_flame",
	"zhou_hang": "iron_pipe",
	"shen_yan": "raven",
	"lu_zhao": "gui_mirror",
}

var member_id := ""
var rig: CharacterRig = null
var weapon_id := ""
var hp := 80
var max_hp := 80
var alive := true
var attack_cd := 0.0
var attack_interval := 1.0
var move_speed := 2.6
var attack_range := 1.5
var body_radius := 0.3
var _moving := false
# v1.20：武器 / 防御 / 远程弹药
var weapon_type := "melee"
var weapon_atk := 10.0
var weapon_range := 1.5
var weapon_cd := 1.0
var weapon_dur := 0.30
var weapon_spread := 0.0
var weapon_element := "slash"   # v2.7：当前武器属性（data/weapons.json element；缺省近战 slash / 远程 pierce）
var mag_size := 0
var ammo := 0
var reserve := 0          # v2.8：备弹（有限；只有镜中大厅补满）
var reload_time := 0.0
var reloading := false
var _reload_t := 0.0
var defense := 10
# v2.8：队友专属技能冷却 / 护盾无敌计时 / 施法站定计时
var skill_cds: Dictionary = {}
var invincible_t := 0.0
var cast_lock_t := 0.0


func setup(p_id: String, model_id: String, pos: Vector3, p_weapon := "") -> void:
	member_id = p_id
	name = "Teammate_" + p_id
	position = pos
	rig = CharacterRig.new()
	rig.name = "Rig"
	add_child(rig)
	var ps: PackedScene = load("res://assets/models/characters/" + SeasonOutfit.resolve_model_id(model_id) + ".glb")
	var inst: Node3D = ps.instantiate() if ps != null else Node3D.new()
	rig.setup(inst)
	rig.moving = false
	weapon_id = p_weapon
	if weapon_id == "":
		var gs0 := get_node_or_null("/root/GameState")
		if gs0 != null and gs0.has_method("weapon_of"):
			weapon_id = str(gs0.weapon_of(p_id))
		if weapon_id == "":
			weapon_id = str(DEFAULT_WEAPON.get(p_id, "iron_pipe"))
	_load_weapon_stats()
	# 防御 / 生命上限（若 GameState 已提供；ActionCombat.spawn_party 会再显式覆盖）
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		if gs.has_method("max_hp_for"):
			max_hp = maxi(1, int(gs.max_hp_for(p_id)))
			hp = max_hp
			if gs.has_method("total_def"):
				defense = int(gs.total_def(p_id))
	rig.set_weapon(weapon_id)


## 按 GameState.weapon_def(weapon_id) 读取武器数值；近战 attack_range=range+0.2（1.5–2.5），
## 远程 attack_range=min(range,6.0)、初始满弹匣；attack_interval=max(cooldown,0.35)
func _load_weapon_stats() -> void:
	weapon_type = "melee"
	weapon_atk = 10.0
	weapon_range = 1.5
	weapon_cd = 1.0
	weapon_dur = 0.30
	weapon_spread = 0.0
	weapon_element = "slash"
	mag_size = 0
	ammo = 0
	reserve = 0
	reload_time = 0.0
	reloading = false
	_reload_t = 0.0
	skill_cds = {}
	invincible_t = 0.0
	cast_lock_t = 0.0
	attack_range = 1.5
	attack_interval = 1.0
	var d: Dictionary = {}
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("weapon_def"):
		d = gs.weapon_def(weapon_id)
	if d.is_empty():
		return
	weapon_type = str(d.get("type", "melee"))
	weapon_element = _resolve_weapon_element(str(d.get("element", "")), weapon_type)
	weapon_atk = float(d.get("atk", 10.0))
	weapon_range = float(d.get("range", 1.5))
	weapon_cd = float(d.get("cooldown", 1.0))
	weapon_dur = float(d.get("dur", 0.30))
	weapon_spread = float(d.get("spread", 0.0))
	attack_interval = maxf(weapon_cd, 0.35)
	if weapon_type == "ranged":
		attack_range = minf(weapon_range, 6.0)
		mag_size = maxi(1, int(d.get("magazine", 1)))
		reload_time = maxf(0.05, float(d.get("reload", 2.0)))
		# v2.8：弹匣/备弹从 GameState 读（默认满）；只有大厅补满
		ammo = mag_size
		reserve = 0
		if gs != null:
			if gs.has_method("teammate_ammo_for"):
				ammo = clampi(int(gs.teammate_ammo_for(member_id, weapon_id)), 0, mag_size)
			if gs.has_method("teammate_reserve_for"):
				reserve = maxi(0, int(gs.teammate_reserve_for(member_id, weapon_id)))
	else:
		attack_range = clampf(weapon_range + 0.2, 1.5, 2.5)
		mag_size = 0
		ammo = 0
		reserve = 0


## v2.8：把当前弹匣/备弹写回 GameState（跨房间/跨层/存档保持；仅大厅补满）
func write_ammo_state() -> void:
	if weapon_type != "ranged" or member_id == "" or weapon_id == "":
		return
	var gs := get_node_or_null("/root/GameState")
	if gs == null:
		return
	if gs.has_method("set_teammate_ammo"):
		gs.set_teammate_ammo(member_id, weapon_id, ammo)
	if gs.has_method("set_teammate_reserve"):
		gs.set_teammate_reserve(member_id, weapon_id, reserve)


## v2.8：远程队友是否彻底没子弹（弹匣空且备弹空）
func out_of_ammo() -> bool:
	return weapon_type == "ranged" and ammo <= 0 and reserve <= 0


## v2.8：开始换弹（有备弹且弹匣未满才允许）
func begin_reload() -> bool:
	if weapon_type != "ranged" or mag_size <= 0 or reloading:
		return false
	if ammo >= mag_size or reserve <= 0:
		return false
	reloading = true
	_reload_t = maxf(0.05, reload_time)
	set_moving(false)
	return true


## v2.8：换弹完成：从备弹补满弹匣（CS 式：丢弃弹匣余弹，按备弹量装填）
func finish_reload() -> void:
	reloading = false
	_reload_t = 0.0
	if weapon_type != "ranged" or mag_size <= 0:
		return
	if reserve <= 0:
		return
	var loaded := mini(mag_size, reserve)
	reserve -= loaded
	ammo = loaded
	write_ammo_state()


## 武器属性：优先 data/weapons.json element；缺省近战 slash / 远程 pierce（与 ActionCombat 一致）
func _resolve_weapon_element(el: String, wtype: String) -> String:
	var e := el.strip_edges().to_lower()
	if e in ["slash", "blunt", "pierce", "fire", "thunder", "ice", "light", "dark"]:
		return e
	return "pierce" if wtype == "ranged" else "slash"


func set_moving(on: bool) -> void:
	_moving = on
	if rig != null:
		rig.moving = on


func face_yaw(yaw: float, delta: float, rate := 8.0) -> void:
	rotation.y = lerp_angle(rotation.y, yaw, clampf(delta * rate, 0.0, 1.0))


## 受击：扣血并在归零时阵亡（返回本次是否刚阵亡）
func take_damage(dmg: int) -> bool:
	if not alive:
		return false
	hp = maxi(0, hp - dmg)
	if hp <= 0:
		alive = false
		if rig != null:
			rig.visible = false
		set_moving(false)
		return true
	return false


## 复活（复活药剂）：恢复指定生命并重新显示模型
func revive(hp_value: int) -> void:
	alive = true
	hp = clampi(hp_value, 1, max_hp)
	if rig != null:
		rig.visible = true
	set_moving(false)


## v1.20.1：队友升级 / 换防具后刷新上限与防御；上限变高时存活队友把差值补进当前生命
func refresh_from_state(heal_gain := true) -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs == null:
		return
	if gs.has_method("total_def"):
		defense = int(gs.total_def(member_id))
	if gs.has_method("max_hp_for"):
		var new_max := maxi(1, int(gs.max_hp_for(member_id)))
		if new_max != max_hp:
			var diff := new_max - max_hp
			max_hp = new_max
			if alive:
				var add_hp := diff if (heal_gain and diff > 0) else 0
				hp = clampi(hp + add_hp, 1, max_hp)
