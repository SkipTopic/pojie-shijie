class_name TeammateAI
extends Node3D
## 队友 AI（镜中世界）：跟随玩家 + 自动攻击最近的敌人 + 受击 / 倒地

var member_id := ""
var rig: CharacterRig = null
var hp := 80
var max_hp := 80
var alive := true
var attack_cd := 0.0
var attack_interval := 1.0
var move_speed := 2.6
var attack_range := 1.5
var _moving := false


func setup(p_id: String, model_id: String, pos: Vector3) -> void:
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


func set_moving(on: bool) -> void:
	_moving = on
	if rig != null:
		rig.moving = on


func face_yaw(yaw: float, delta: float, rate := 8.0) -> void:
	rotation.y = lerp_angle(rotation.y, yaw, clampf(delta * rate, 0.0, 1.0))


func take_damage(dmg: int) -> void:
	if not alive:
		return
	hp = maxi(0, hp - dmg)
	if hp <= 0:
		alive = false
		if rig != null:
			rig.visible = false
		set_moving(false)
