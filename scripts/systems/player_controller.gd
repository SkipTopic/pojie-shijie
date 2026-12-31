class_name PlayerController
extends Node3D
## 玩家控制器：虚拟摇杆 / 键盘移动 + 边界与障碍限制 + 模型朝向与走路起伏

const SeasonOutfit := preload("res://scripts/systems/season_outfit.gd")

var speed := 3.4
var bounds := Rect2(-2.0, -2.0, 4.0, 4.0)  # XZ 平面：x, z, w, d
var obstacles: Array[Rect2] = []
var dynamic_blockers: Array = []   # [{node: Node3D, radius: float}] 游走 NPC 等动态碰撞体
var joystick: TouchJoystick = null
var locked := false
var model: Node3D = null
var rig: CharacterRig = null
var body_radius := 0.28


func setup(model_path: String, spawn: Vector3, walk_bounds: Rect2, obs: Array[Rect2] = []) -> void:
	bounds = walk_bounds
	obstacles = obs
	position = spawn
	set_model(model_path)


func set_model(model_path: String) -> void:
	if rig != null:
		rig.queue_free()
		rig = null
		model = null
	rig = CharacterRig.new()
	rig.name = "Rig"
	add_child(rig)
	model = rig
	var resolved := SeasonOutfit.resolve_path(model_path)
	var ps: PackedScene = load(resolved)
	var inst: Node3D = ps.instantiate() if ps != null else Node3D.new()
	rig.setup(inst)


func _physics_process(delta: float) -> void:
	if model == null:
		return
	var dir := Vector2.ZERO
	if not locked:
		if joystick != null:
			dir += joystick.value
		var kx := 0.0
		var ky := 0.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			kx -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			kx += 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			ky -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			ky += 1.0
		dir += Vector2(kx, ky)
	if dir.length() > 1.0:
		dir = dir.normalized()
	if dir.length() > 0.05 and not locked:
		var dx := dir.x * speed * delta
		var dz := dir.y * speed * delta
		var nx := clampf(position.x + dx, bounds.position.x + body_radius, bounds.position.x + bounds.size.x - body_radius)
		var nz := clampf(position.z + dz, bounds.position.y + body_radius, bounds.position.y + bounds.size.y - body_radius)
		if not _blocked(nx, position.z):
			position.x = nx
		if not _blocked(position.x, nz):
			position.z = nz
		var target_yaw := atan2(dir.x, dir.y)
		model.rotation.y = lerp_angle(model.rotation.y, target_yaw, clampf(delta * 12.0, 0.0, 1.0))
		if rig != null:
			rig.moving = true
			rig.move_speed = dir.length()
	else:
		if rig != null:
			rig.moving = false


func _blocked(x: float, z: float) -> bool:
	for r in obstacles:
		if r.grow(body_radius).has_point(Vector2(x, z)):
			return true
	for b in dynamic_blockers:
		var bn: Node3D = b.get("node") as Node3D
		if bn == null or not is_instance_valid(bn):
			continue
		var dx := x - bn.position.x
		var dz := z - bn.position.z
		var rr := body_radius + float(b.get("radius", 0.32))
		if dx * dx + dz * dz < rr * rr:
			return true
	return false
