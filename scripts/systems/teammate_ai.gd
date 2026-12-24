class_name TeammateAI
extends Node3D
## 队友 AI（镜中世界）：跟随玩家 + 自动攻击最近的敌人 + 受击 / 阵亡（v1.19 起阵亡跨层保持，需复活药剂或离开迷宫）

const DEFAULT_WEAPON := {
	"gu_qinglan": "frost_line",
	"xia_zhi": "orange_flame",
	"zhou_hang": "iron_pipe",
	"shen_yan": "raven",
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


func setup(p_id: String, model_id: String, pos: Vector3, p_weapon := "") -> void:
	member_id = p_id
	name = "Teammate_" + p_id
	position = pos
	rig = CharacterRig.new()
	rig.name = "Rig"
	add_child(rig)
	var ps: PackedScene = load("res://assets/models/characters/" + model_id + ".glb")
	var inst: Node3D = ps.instantiate() if ps != null else Node3D.new()
	rig.setup(inst)
	rig.moving = false
	weapon_id = p_weapon
	if weapon_id == "":
		weapon_id = str(DEFAULT_WEAPON.get(p_id, "iron_pipe"))
	rig.set_weapon(weapon_id)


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
