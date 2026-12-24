class_name CharacterRig
extends Node3D
## 程序化角色动画（无骨骼，靠分件 GLB 的关节节点旋转）：
##  - 走路：双腿前后迈步、双臂反相摆动 + 屈肘、身体起伏与侧摆、头部抵消晃动
##  - 待机：呼吸起伏、手臂微摆、随机小动作（张望 / 整理袖口 / 换重心 / 抬头 / 挠头）
##  - 对话：身体 + 头转向说话对象（或说话人）、说话手势与点头、倾听时偶尔点头
## 节点约定（tools/gen_models.py 导出）：Hips → Head / ArmL→ForeL / ArmR→ForeR / LegL / LegR

var hips: Node3D
var head: Node3D
var arm_l: Node3D
var arm_r: Node3D
var fore_l: Node3D
var fore_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var model_root: Node3D = null

var moving := false
var move_speed := 1.0
var talking := false
var look_node: Node3D = null
var sitting := false   # 坐姿（教室同学等）：降髋、屈腿前伸、手放桌面

# 实时动作战斗用的挥击/招架姿态（覆盖右臂/左臂/髋部旋转，结束后自动恢复）
var attack_t := -1.0
var attack_dur := 0.34
var attack_kind := 0   # 0=挥刀（抬臂-斜劈-收势）；1=震刀（双臂前架）；2=举枪射击（抬枪-后坐-收势）

# 手持武器（3D 模型 GLB 挂到右手 ForeR 上；v1.19）
var weapon_pivot: Node3D = null
var weapon_node: Node3D = null
var weapon_id := ""
var weapon_ranged := false
const WEAPON_DIR := "res://assets/models/weapons/"
const RANGED_MODELS := ["pistol", "shotgun", "ak47", "sniper"]

var _has_look_point := false
var _look_point := Vector3.ZERO
var _body_yaw := 0.0
var _head_yaw := 0.0
var _head_pitch := 0.0
var _phase := 0.0
var _t := 0.0
var _seed := 0.0
var _hips_y := 0.0
# 基础姿态（走路/待机/坐姿）：每帧先更新基准，再把对话/待机小动作偏移「基础 + 本帧偏移」写回关节。
# 偏移不能直接 += 到关节 rotation 上，否则会逐帧累积（高帧率下整身绕胯部滚转、手臂绕肩打转）。
var _base_arm_l_x := 0.0
var _base_arm_r_x := 0.0
var _base_fore_l_x := 0.0
var _base_fore_r_x := 0.0
var _base_hips_roll := 0.0
var _rng := RandomNumberGenerator.new()

var _idle_next := 2.0
var _idle_kind := 0
var _idle_t := -1.0
var _idle_dur := 2.0
var _nod_next := 1.2
var _nod_t := -1.0
var _gest_t := 0.0
var _ready_done := false


func setup(inst: Node3D) -> void:
	if inst == null:
		return
	model_root = inst
	add_child(inst)
	hips = inst.find_child("Hips", true, false)
	head = inst.find_child("Head", true, false)
	arm_l = inst.find_child("ArmL", true, false)
	arm_r = inst.find_child("ArmR", true, false)
	fore_l = inst.find_child("ForeL", true, false)
	fore_r = inst.find_child("ForeR", true, false)
	leg_l = inst.find_child("LegL", true, false)
	leg_r = inst.find_child("LegR", true, false)
	if hips != null:
		_hips_y = hips.position.y
	_rng.seed = int(absf(global_position.x) * 977.0 + absf(global_position.z) * 131.0) + 4321 if is_inside_tree() else int(absf(position.x) * 977.0 + absf(position.z) * 131.0) + 4321
	_seed = _rng.randf() * 10.0
	_idle_next = 1.2 + _rng.randf() * 3.2
	_nod_next = 0.7 + _rng.randf() * 1.5
	_ready_done = true
	_base_arm_l_x = 0.0
	_base_arm_r_x = 0.0
	_base_fore_l_x = 0.0
	_base_fore_r_x = 0.0
	_base_hips_roll = 0.0
	# setup 之前若已指定武器（如队友先 set_weapon 再 setup），此时补挂到右手
	if weapon_id != "":
		var wid := weapon_id
		weapon_id = ""
		set_weapon(wid)


# ---------------------------------------------------------------- 对外接口

## 在右手挂上一把 3D 武器模型（id 对应 data/weapons.json；空字符串 = 空手）
## 冷兵器斜握（+Y 斜向前下方）；热武器枪口对齐前臂（举枪时枪口朝前）
func set_weapon(id: String) -> void:
	if id == weapon_id and (weapon_node != null or id == ""):
		return
	weapon_id = id
	weapon_ranged = false
	if weapon_node != null:
		weapon_node.queue_free()
		weapon_node = null
	if fore_r == null or id == "":
		return
	var model := id
	var wtype := "melee"
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		var d: Dictionary = gs.weapon_def(id)
		if not d.is_empty():
			model = str(d.get("model", id))
			wtype = str(d.get("type", "melee"))
	if weapon_pivot == null:
		weapon_pivot = Node3D.new()
		weapon_pivot.name = "WeaponPivot"
		fore_r.add_child(weapon_pivot)
	weapon_pivot.position = Vector3(0.0, -0.31, 0.035)
	weapon_ranged = wtype == "ranged" or RANGED_MODELS.has(model)
	var path := WEAPON_DIR + model + ".glb"
	if not ResourceLoader.exists(path):
		weapon_ranged = false
		path = WEAPON_DIR + "iron_pipe.glb"
		if not ResourceLoader.exists(path):
			return
	if weapon_ranged:
		weapon_pivot.rotation = Vector3(PI, 0.0, 0.0)
		weapon_pivot.scale = Vector3.ONE
	else:
		weapon_pivot.rotation = Vector3(2.05, 0.0, 0.0)
		weapon_pivot.scale = Vector3.ONE * 0.92
	var ps: PackedScene = load(path) as PackedScene
	if ps == null:
		return
	var inst: Node3D = ps.instantiate() as Node3D
	if inst == null:
		return
	weapon_node = inst
	weapon_pivot.add_child(inst)


func has_weapon() -> bool:
	return weapon_node != null


func set_look(node: Node3D) -> void:
	look_node = node
	_has_look_point = false


func set_look_point(p: Vector3) -> void:
	look_node = null
	_look_point = p
	_has_look_point = true


func clear_look() -> void:
	look_node = null
	_has_look_point = false


func is_looking() -> bool:
	return look_node != null or _has_look_point


func set_talking(on: bool) -> void:
	talking = on
	if on:
		_gest_t = _rng.randf() * 2.0


## 播放一次挥击/招架姿态（kind: 0=挥刀 1=震刀）
func play_attack(kind := 0, dur := 0.34) -> void:
	attack_kind = kind
	attack_dur = dur
	attack_t = 0.0


# ---------------------------------------------------------------- 主循环

func _process(delta: float) -> void:
	if not _ready_done:
		return
	_t += delta

	# ---- 0. 坐姿（教室同学）：固定坐姿 + 轻微呼吸/张望 ----
	if sitting:
		var sk := clampf(delta * 8.0, 0.0, 1.0)
		if hips != null:
			hips.position.y = lerpf(hips.position.y, _hips_y - 0.42, sk)
			hips.rotation.z = lerpf(hips.rotation.z, 0.0, sk)
			_base_hips_roll = hips.rotation.z
		if leg_l != null:
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -1.42, sk)
		if leg_r != null:
			leg_r.rotation.x = lerpf(leg_r.rotation.x, -1.42, sk)
		if arm_l != null:
			arm_l.rotation.x = lerpf(arm_l.rotation.x, -0.55 + sin(_t * 1.4 + _seed) * 0.03, sk)
			arm_l.rotation.z = lerpf(arm_l.rotation.z, -0.05, sk)
			_base_arm_l_x = arm_l.rotation.x
		if arm_r != null:
			arm_r.rotation.x = lerpf(arm_r.rotation.x, -0.55 + sin(_t * 1.4 + _seed + 1.0) * 0.03, sk)
			arm_r.rotation.z = lerpf(arm_r.rotation.z, 0.05, sk)
			_base_arm_r_x = arm_r.rotation.x
		if fore_l != null:
			fore_l.rotation.x = lerpf(fore_l.rotation.x, -0.78, sk)
			_base_fore_l_x = fore_l.rotation.x
		if fore_r != null:
			fore_r.rotation.x = lerpf(fore_r.rotation.x, -0.78, sk)
			_base_fore_r_x = fore_r.rotation.x
		if head != null:
			head.rotation.y = lerpf(head.rotation.y, sin(_t * 0.45 + _seed) * 0.07, sk)
			head.rotation.x = lerpf(head.rotation.x, 0.04 + sin(_t * 0.8 + _seed) * 0.02, sk)
		if model_root != null:
			model_root.rotation.y = lerpf(model_root.rotation.y, 0.0, sk)
		return

	# ---- 1. 基础姿态：走路 / 待机 ----
	var o_arm_l := 0.0
	var o_arm_r := 0.0
	var o_fore_l := 0.0
	var o_fore_r := 0.0
	var o_arm_l_z := 0.0
	var o_arm_r_z := 0.0
	var o_head_yaw := 0.0
	var o_head_pitch := 0.0
	var o_hips_roll := 0.0

	if moving:
		_phase += delta * 10.2 * clampf(move_speed, 0.5, 1.4)
		var sw := sin(_phase)
		if leg_l != null:
			leg_l.rotation.x = sw * 0.62
		if leg_r != null:
			leg_r.rotation.x = -sw * 0.62
		_base_arm_l_x = -sw * 0.55
		_base_arm_r_x = sw * 0.55
		_base_fore_l_x = -0.35 - 0.28 * maxf(0.0, -sw)
		_base_fore_r_x = -0.35 - 0.28 * maxf(0.0, sw)
		_base_hips_roll = sw * 0.04
		o_arm_l_z = -0.07
		o_arm_r_z = 0.07
		if hips != null:
			hips.position.y = _hips_y + absf(sin(_phase)) * 0.032
		_head_pitch = lerpf(_head_pitch, -0.04 + sin(_phase * 2.0) * 0.015, clampf(delta * 10.0, 0.0, 1.0))
		_head_yaw = lerpf(_head_yaw, 0.0, clampf(delta * 8.0, 0.0, 1.0))
		_body_yaw = lerp_angle(_body_yaw, 0.0, clampf(delta * 6.0, 0.0, 1.0))
		_idle_t = -1.0
		_nod_t = -1.0
	else:
		_phase = 0.0
		var k := clampf(delta * 7.0, 0.0, 1.0)
		if hips != null:
			hips.position.y = lerpf(hips.position.y, _hips_y + sin(_t * 1.6 + _seed) * 0.008, k)
		_base_hips_roll = lerpf(_base_hips_roll, sin(_t * 0.8 + _seed) * 0.02, clampf(delta * 4.0, 0.0, 1.0))
		if leg_l != null:
			leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.0, k)
		if leg_r != null:
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.0, k)
		_base_arm_l_x = lerpf(_base_arm_l_x, 0.04 + sin(_t * 1.6 + _seed) * 0.03, k)
		_base_arm_r_x = lerpf(_base_arm_r_x, 0.04 + sin(_t * 1.6 + _seed + 1.0) * 0.03, k)
		_base_fore_l_x = lerpf(_base_fore_l_x, -0.14, k)
		_base_fore_r_x = lerpf(_base_fore_r_x, -0.14, k)
		o_arm_l_z = -0.05
		o_arm_r_z = 0.05
		_update_look(delta)
		_update_idle_action(delta)

	# ---- 2. 对话：说话手势 / 倾听点头 ----
	if talking:
		_gest_t += delta
		var g := 0.5 + 0.5 * sin(_gest_t * 3.4)
		o_arm_r += -(0.30 + 0.22 * g)
		o_fore_r += -(0.55 + 0.32 * g)
		o_arm_r_z += 0.12
		o_arm_l += -(0.06 + 0.06 * (1.0 - g))
		o_fore_l += -0.22
		o_head_pitch += sin(_t * 7.5) * 0.035
	elif is_looking():
		_update_listen_nod(delta)
		o_head_pitch += _nod_pitch_now()

	# ---- 3. 叠加待机小动作 ----
	if _idle_t >= 0.0 and not moving:
		var p := clampf(_idle_t / _idle_dur, 0.0, 1.0)
		var e := sin(p * PI)
		match _idle_kind:
			0:  # 左右张望
				o_head_yaw += e * sin(p * TAU) * 0.55
			1:  # 低头整理袖口
				o_head_pitch += e * 0.26
				o_arm_r += -e * 0.55
				o_fore_r += -e * 0.85
				o_arm_r_z += e * 0.10
			2:  # 换重心
				o_hips_roll += e * 0.07
				o_head_yaw += e * 0.18
				o_arm_l += e * 0.05
				o_arm_r += -e * 0.05
			3:  # 抬头望天
				o_head_pitch += -e * 0.22
				o_arm_l += e * 0.10
				o_arm_r += e * 0.10
			4:  # 挠头
				o_arm_r += -e * 1.70
				o_fore_r += -e * 1.20
				o_arm_r_z += -e * 0.10
				o_head_pitch += e * 0.14
				o_head_yaw += -e * 0.14

	# ---- 4. 写回关节（基础姿态 + 本帧偏移：每帧重新计算，不要 += 到关节上，否则偏移逐帧累积） ----
	if arm_l != null:
		arm_l.rotation.x = _base_arm_l_x + o_arm_l
		arm_l.rotation.z = lerpf(arm_l.rotation.z, o_arm_l_z, clampf(delta * 10.0, 0.0, 1.0))
	if arm_r != null:
		arm_r.rotation.x = _base_arm_r_x + o_arm_r
		arm_r.rotation.z = lerpf(arm_r.rotation.z, o_arm_r_z, clampf(delta * 10.0, 0.0, 1.0))
	if fore_l != null:
		fore_l.rotation.x = _base_fore_l_x + o_fore_l
	if fore_r != null:
		fore_r.rotation.x = _base_fore_r_x + o_fore_r
	if hips != null:
		hips.rotation.z = _base_hips_roll + o_hips_roll
	if head != null:
		head.rotation.y = _head_yaw + o_head_yaw
		head.rotation.x = _head_pitch + o_head_pitch
	if model_root != null:
		model_root.rotation.y = _body_yaw

	# ---- 5. 挥刀 / 震刀姿态覆盖（最后写入，优先于上面的基础姿态） ----
	if attack_t >= 0.0:
		attack_t += delta
		var ap := clampf(attack_t / maxf(attack_dur, 0.05), 0.0, 1.0)
		if attack_kind == 0:
			# 挥刀：0~0.28 抬臂 → 0.28~0.58 斜劈 → 0.58~1 收势
			var ax := 0.0
			if ap < 0.28:
				ax = lerpf(0.0, -2.35, ap / 0.28)
			elif ap < 0.58:
				ax = lerpf(-2.35, -0.45, (ap - 0.28) / 0.30)
			else:
				ax = lerpf(-0.45, 0.0, (ap - 0.58) / 0.42)
			if arm_r != null:
				arm_r.rotation.x = ax
				arm_r.rotation.z = 0.15 + sin(ap * PI) * 0.35
			if fore_r != null:
				fore_r.rotation.x = lerpf(-0.2, -0.85, sin(ap * PI))
			if arm_l != null:
				arm_l.rotation.x = -0.35 * sin(ap * PI)
			if fore_l != null:
				fore_l.rotation.x = -0.45 * sin(ap * PI)
			if hips != null:
				hips.rotation.y = sin(clampf((ap - 0.22) / 0.55, 0.0, 1.0) * PI) * 0.5
		elif attack_kind == 2:
			# 举枪射击：0~0.22 抬枪 → 0.22~0.5 后坐抖动 → 0.5~1 收枪
			var up := clampf(ap / 0.22, 0.0, 1.0)
			var down := clampf((ap - 0.55) / 0.45, 0.0, 1.0)
			var hold := up * (1.0 - down)
			var kick := 0.0
			if ap > 0.22:
				kick = sin(clampf((ap - 0.22) / 0.28, 0.0, 1.0) * PI)
			if arm_r != null:
				arm_r.rotation.x = -1.55 * hold - 0.20 * kick
				arm_r.rotation.z = 0.12 * hold
			if fore_r != null:
				fore_r.rotation.x = -0.08 * hold
			if arm_l != null:
				arm_l.rotation.x = -1.25 * hold
				arm_l.rotation.z = -0.34 * hold
			if fore_l != null:
				fore_l.rotation.x = -0.55 * hold
			if hips != null:
				hips.rotation.y = -0.12 * hold
		else:
			# 震刀：双臂前架、身体微沉
			var s := sin(ap * PI)
			if arm_r != null:
				arm_r.rotation.x = -1.55 * s
				arm_r.rotation.z = 0.25 * s
			if arm_l != null:
				arm_l.rotation.x = -1.35 * s
				arm_l.rotation.z = -0.25 * s
			if fore_r != null:
				fore_r.rotation.x = -1.15 * s
			if fore_l != null:
				fore_l.rotation.x = -1.0 * s
			if hips != null:
				hips.position.y = _hips_y - 0.07 * s
		if attack_t >= attack_dur:
			attack_t = -1.0
			if hips != null:
				hips.rotation.y = 0.0


# ---------------------------------------------------------------- 注视

func _update_look(delta: float) -> void:
	var tp := Vector3.ZERO
	var has := false
	if look_node != null and is_instance_valid(look_node):
		tp = look_node.global_position + Vector3(0.0, 1.35, 0.0)
		has = true
	elif _has_look_point:
		tp = _look_point
		has = true
	if has:
		var d := tp - global_position
		d.y = 0.0
		if d.length() > 0.05:
			var rel := wrapf(atan2(d.x, d.z) - global_rotation.y, -PI, PI)
			var want_body := clampf(rel, -0.85, 0.85)
			_body_yaw = lerp_angle(_body_yaw, want_body, clampf(delta * 5.0, 0.0, 1.0))
			var rem := clampf(rel - _body_yaw, -0.95, 0.95)
			_head_yaw = lerp_angle(_head_yaw, rem, clampf(delta * 7.0, 0.0, 1.0))
			var dy := tp.y - (global_position.y + 1.45)
			var want_pitch := clampf(-atan2(dy, maxf(0.4, d.length())) * 0.7, -0.35, 0.35)
			_head_pitch = lerpf(_head_pitch, want_pitch, clampf(delta * 6.0, 0.0, 1.0))
	else:
		_body_yaw = lerp_angle(_body_yaw, 0.0, clampf(delta * 4.0, 0.0, 1.0))
		_head_yaw = lerp_angle(_head_yaw, 0.0, clampf(delta * 5.0, 0.0, 1.0))
		_head_pitch = lerpf(_head_pitch, 0.0, clampf(delta * 5.0, 0.0, 1.0))


# ---------------------------------------------------------------- 待机小动作 / 倾听点头

func _update_idle_action(delta: float) -> void:
	if _idle_t >= 0.0:
		_idle_t += delta
		if _idle_t >= _idle_dur:
			_idle_t = -1.0
			_idle_next = 2.6 + _rng.randf() * 4.0
		return
	_idle_next -= delta
	if _idle_next <= 0.0 and not is_looking() and not talking:
		_idle_kind = _rng.randi_range(0, 4)
		_idle_dur = 1.6 + _rng.randf() * 0.9
		if _idle_kind == 4:
			_idle_dur = 1.3
		_idle_t = 0.0


func _update_listen_nod(delta: float) -> void:
	if _nod_t >= 0.0:
		_nod_t += delta
		if _nod_t >= 0.42:
			_nod_t = -1.0
			_nod_next = 1.1 + _rng.randf() * 1.6
		return
	_nod_next -= delta
	if _nod_next <= 0.0:
		_nod_t = 0.0


func _nod_pitch_now() -> float:
	if _nod_t < 0.0:
		return 0.0
	return 0.11 * sin(clampf(_nod_t / 0.42, 0.0, 1.0) * PI)
