class_name WandererNpc
extends Node3D
## 背景游走 NPC（v0.3）：在指定区域内随机走动，不可对话，有碰撞体积。
## 碰撞由 PlayerController 的 dynamic_blockers 处理（玩家会被挡住）；自己也会避开障碍、玩家与其他游走者。

const SeasonOutfit := preload("res://scripts/systems/season_outfit.gd")

var rig: CharacterRig = null
var bounds := Rect2(-1.5, -10.0, 3.0, 9.0)   # XZ 平面：x, z, w, d
var obstacles: Array[Rect2] = []
var player: Node3D = null
var others: Array = []                        # 其他游走者节点（互相避让）
var avoid: Array = []                         # 额外要避让的静止节点（站着的可对话 NPC 等）
var speed := 0.85
var radius := 0.34
var target := Vector3.ZERO
var _pause := 0.0
var _rng := RandomNumberGenerator.new()
var _active := true
# 可对话游走 NPC（学校 1 楼分区）：talk_npc 指向 StageBase.npcs 里的字典，每帧同步位置；
# 玩家靠近到 talk_radius 时停下并面向玩家，方便点「对话」；普通背景游走者保持 talkable=false
var talkable := false
var talk_radius := 2.0
var talk_npc: Dictionary = {}


func setup(id: String, model_id: String, pos: Vector3, walk_bounds: Rect2, walk_speed := 0.85) -> void:
	name = "Wanderer_" + id
	position = pos
	bounds = walk_bounds
	speed = walk_speed
	_rng.seed = hash(id) + 7919
	rig = CharacterRig.new()
	rig.name = "Rig"
	add_child(rig)
	var ps: PackedScene = load("res://assets/models/characters/" + SeasonOutfit.resolve_model_id(model_id) + ".glb")
	var inst: Node3D = ps.instantiate() if ps != null else Node3D.new()
	rig.setup(inst)
	rig.move_speed = 0.6
	rig.rotation.y = _rng.randf_range(-PI, PI)
	_pick_target()
	_pause = _rng.randf_range(0.2, 1.6)


func set_active(on: bool) -> void:
	_active = on
	if rig != null:
		rig.moving = false


func _pick_target() -> void:
	for i in 10:
		var tx := _rng.randf_range(bounds.position.x, bounds.position.x + bounds.size.x)
		var tz := _rng.randf_range(bounds.position.y, bounds.position.y + bounds.size.y)
		var p := Vector3(tx, 0.0, tz)
		if _spot_blocked(p):
			continue
		target = p
		return
	target = Vector3(position.x, 0.0, position.z)


func _spot_blocked(p: Vector3) -> bool:
	for r in obstacles:
		if r.grow(radius + 0.12).has_point(Vector2(p.x, p.z)):
			return true
	return false


func _process(delta: float) -> void:
	if not _active or rig == null:
		return
	if not talk_npc.is_empty():
		talk_npc["pos"] = position
	if talkable and player != null and is_instance_valid(player):
		var px := player.position.x - position.x
		var pz := player.position.z - position.z
		if px * px + pz * pz < talk_radius * talk_radius:
			rig.moving = false
			var yaw := atan2(px, pz)
			rig.rotation.y = lerp_angle(rig.rotation.y, yaw, clampf(delta * 6.0, 0.0, 1.0))
			return
	if _pause > 0.0:
		_pause -= delta
		rig.moving = false
		if _pause <= 0.0:
			_pick_target()
		return
	var d := target - position
	d.y = 0.0
	var dist := d.length()
	if dist < 0.18:
		_pause = _rng.randf_range(1.0, 2.8)
		rig.moving = false
		return
	var dir := d / dist
	var step := minf(speed * delta, dist)
	var next := position + dir * step
	next.x = clampf(next.x, bounds.position.x, bounds.position.x + bounds.size.x)
	next.z = clampf(next.z, bounds.position.y, bounds.position.y + bounds.size.y)
	if _spot_blocked(next) or _near_other(next):
		_pause = _rng.randf_range(0.5, 1.2)
		rig.moving = false
		_pick_target()
		return
	position = next
	var yaw := atan2(dir.x, dir.z)
	rig.rotation.y = lerp_angle(rig.rotation.y, yaw, clampf(delta * 7.0, 0.0, 1.0))
	rig.moving = true
	rig.move_speed = 0.6


func _near_other(p: Vector3) -> bool:
	# 避让玩家：不让玩家被堵在死角（玩家靠近时暂停并换目标）
	if player != null and is_instance_valid(player):
		var dx := p.x - player.position.x
		var dz := p.z - player.position.z
		if dx * dx + dz * dz < 1.0 * 1.0:
			return true
	# 避让其他游走者
	for o in others:
		var w := o as Node3D
		if w == null or w == self or not is_instance_valid(w):
			continue
		var ox := p.x - w.position.x
		var oz := p.z - w.position.z
		if ox * ox + oz * oz < 0.8 * 0.8:
			return true
	# 避让静止的 NPC（避免从站着说话的同学身上穿过去）
	for a in avoid:
		var av := a as Node3D
		if av == null or not is_instance_valid(av):
			continue
		var ax := p.x - av.position.x
		var az := p.z - av.position.z
		if ax * ax + az * az < 0.85 * 0.85:
			return true
	return false
