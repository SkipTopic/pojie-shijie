class_name MonsterRig
extends Node3D
## 程序化怪物动画控制器（纯 GDScript，无骨骼依赖，不实现 _process）
##
## 用法：
##   var anim := MonsterRig.new()
##   anim.name = "MonsterRig"
##   root.add_child(anim)
##   anim.setup(inst, style)               # inst 为实例化的 GLB 根节点；style 为空时按关节名自动探测
##   anim.tick(delta, state, moving)       # ActionCombat 每帧调用；面板暂停时不调用，动画自然冻结
##
## 支持风格：
##   humanoid（Hips / LegL / LegR / ArmL / ArmR / Head）
##   spider  （Body / LegLF / LegLB / LegRF / LegRB）
##   bat     （Body / WingL / WingR）
##   waddle  （Body / LegL / LegR）
##   hover / robe（无关节，整体局部浮动、摆动、倾斜）
##
## 约定与注意：
##   - 模型面朝 +Z；x 左右、y 上、z 前。setup 时保存每个受控节点的初始局部 rotation / position
##     （以及 reset_pose 用的 scale），之后每一帧都从基准重新写，绝不在当前 rotation 上累加，
##     避免高帧率下关节旋转逐帧累积。
##   - 不假设 model_root 原点在脚底：Hips / Body 可以自带骨盆或胸腔高度，所有位移都是相对基准的偏移。
##   - 只修改 anim 的子节点（model_root 与各关节）的局部变换；ActionCombat 控制的敌人 root 节点
##     （position / rotation / scale，包括蓄力膨胀、硬直 rotation.z 晃动、远程怪 root.position.y）完全不碰。
##   - 关节缺失时静默降级（不报错）：humanoid 没有成对腿时退化为整体轻微摆动；
##     spider / bat / waddle 没有 Body 时用 model_root 代替；没有翅膀 / 腿时仅保留身体动作或整体摆动。
##   - 状态切换用权重平滑（约 delta*10），步态相位与各状态姿态均基于初始局部变换计算。

const STYLES := ["humanoid", "spider", "bat", "waddle", "hover", "robe"]
const STATES := ["chase", "telegraph", "strike", "recover", "stagger", "sleep"]
const DEFAULT_STATE := "chase"
const SMOOTH_RATE := 10.0
const HUMAN_WALK_RATE := 8.5
const SPIDER_WALK_RATE := 12.0
const WADDLE_WALK_RATE := 8.0
const BAT_FLAP_MOVING_RATE := 12.0
const BAT_FLAP_IDLE_RATE := 4.0
const STRIKE_DURATION := 0.20
const HOVER_IDLE_RATE := 2.4
const HOVER_MOVE_RATE := 4.6
const ROBE_IDLE_RATE := 2.6
const ROBE_MOVE_RATE := 4.2

# ---- 模型与关节引用 ----
var _model_root: Node3D = null
var _style := "hover"

var _hips: Node3D = null
var _head: Node3D = null
var _leg_l: Node3D = null
var _leg_r: Node3D = null
var _arm_l: Node3D = null
var _arm_r: Node3D = null
var _body: Node3D = null
var _leg_lf: Node3D = null
var _leg_lb: Node3D = null
var _leg_rf: Node3D = null
var _leg_rb: Node3D = null
var _wing_l: Node3D = null
var _wing_r: Node3D = null

# ---- 基准局部变换（键为 Node3D 引用） ----
var _base_rot: Dictionary = {}
var _base_pos: Dictionary = {}
var _base_scale: Dictionary = {}
var _tracked: Array[Node3D] = []

# ---- 动画运行状态 ----
var _speed_factor := 1.0
var _phase := 0.0
var _t := 0.0
var _seed := 0.0
var _moving := false
var _state := DEFAULT_STATE
var _state_time := 0.0
var _move_blend := 0.0
var _weights: Dictionary = {}


func _init() -> void:
	_reset_weights()


# ================================================================ 对外接口

## 绑定模型。inst 可以已经挂在任意父节点下（例如敌人 root）；setup 会把它重新挂到本节点下，
## 并保持它原来的局部 transform（不是全局 transform，因为 anim 继承敌人 root 的缩放 / 朝向）。
func setup(inst: Node3D, style: String = "") -> void:
	_clear_joint_refs()
	_tracked.clear()
	_base_rot.clear()
	_base_pos.clear()
	_base_scale.clear()
	_model_root = inst

	if inst == null:
		_style = _resolve_style(style, null)
		_seed = 0.0
		_reset_anim_state()
		return

	# 种子只用于让同屏怪物略微错开呼吸 / 浮动的相位（确定性，无随机数）。
	var key := str(inst.name)
	var owner_node: Node = get_parent()
	if owner_node == null:
		owner_node = inst.get_parent()
	if owner_node != null:
		key += "|" + str(owner_node.name)
	_seed = fposmod(float(key.hash()), 1000.0) * 0.01

	var saved_xform: Transform3D = inst.transform
	var old_parent: Node = inst.get_parent()
	if old_parent != null and old_parent != self:
		old_parent.remove_child(inst)
	if inst.get_parent() != self:
		add_child(inst)
	inst.transform = saved_xform

	_capture_base(inst)
	_style = _resolve_style(style, inst)
	_bind_joints(inst)
	_reset_anim_state()


## 每帧驱动（由 ActionCombat 调用）。delta 为秒；state 取 chase / telegraph / strike / recover /
## stagger / sleep；moving 表示本帧在水平移动（仅在 chase 状态参与步态，其他状态保持姿态）。
func tick(delta: float, state: String = "chase", moving: bool = false) -> void:
	var dt := maxf(delta, 0.0)
	var st := state.strip_edges().to_lower()
	if not _weights.has(st):
		st = DEFAULT_STATE

	_moving = moving
	if st != _state:
		_state = st
		_state_time = 0.0
	_state_time += dt
	_t += dt

	# 状态权重与移动权重一起平滑，避免状态切换瞬间跳变。
	var smooth := clampf(dt * SMOOTH_RATE, 0.0, 1.0)
	for key in STATES:
		var target_w := 1.0 if key == _state else 0.0
		_weights[key] = lerpf(float(_weights.get(key, 0.0)), target_w, smooth)
	var want_move := (_state == "chase" and moving)
	_move_blend = lerpf(_move_blend, 1.0 if want_move else 0.0, smooth)

	if _model_root == null or not is_instance_valid(_model_root):
		return

	# 关键：每帧先把所有受控节点写回基准局部变换，再叠加本帧偏移，绝不 += 累积。
	_restore_tick_base()

	match _style:
		"humanoid":
			_tick_humanoid(dt, moving)
		"spider":
			_tick_spider(dt, moving)
		"bat":
			_tick_bat(dt, moving)
		"waddle":
			_tick_waddle(dt, moving)
		"robe":
			_tick_robe(dt, moving)
		_:
			_tick_hover(dt, moving)


## 按怪物速度倍率调整步频 / 扇翅 / 浮动节奏（默认 1.0；<=0 回退 1.0）。
func set_speed_factor(f: float) -> void:
	if f > 0.0:
		_speed_factor = clampf(f, 0.05, 5.0)
	else:
		_speed_factor = 1.0


## 清回 setup 时保存的初始姿态与初始动画状态（速度倍率保留；模型根节点 / 关节局部变换全部复位）。
func reset_pose() -> void:
	for node in _tracked:
		if node == null or not is_instance_valid(node):
			continue
		node.rotation = _base_rot.get(node, node.rotation)
		node.position = _base_pos.get(node, node.position)
		node.scale = _base_scale.get(node, node.scale)
	_reset_anim_state()


## 测试 / 调试用：返回当前风格、相位、运动状态与主要关节的当前局部数值。
func get_animation_debug() -> Dictionary:
	var hips_rot: Vector3 = _node_rot(_hips)
	var hips_pos: Vector3 = _node_pos(_hips)
	var head_rot: Vector3 = _node_rot(_head)
	var leg_l_rot: Vector3 = _node_rot(_leg_l)
	var leg_r_rot: Vector3 = _node_rot(_leg_r)
	var arm_l_rot: Vector3 = _node_rot(_arm_l)
	var arm_r_rot: Vector3 = _node_rot(_arm_r)
	var leg_lf_rot: Vector3 = _node_rot(_leg_lf)
	var leg_lb_rot: Vector3 = _node_rot(_leg_lb)
	var leg_rf_rot: Vector3 = _node_rot(_leg_rf)
	var leg_rb_rot: Vector3 = _node_rot(_leg_rb)
	var wing_l_rot: Vector3 = _node_rot(_wing_l)
	var wing_r_rot: Vector3 = _node_rot(_wing_r)
	var body_node: Node3D = _body_node()
	var body_pos: Vector3 = _node_pos(body_node)
	var body_rot: Vector3 = _node_rot(body_node)
	var model_pos: Vector3 = _node_pos(_model_root)
	var model_rot: Vector3 = _node_rot(_model_root)

	var d: Dictionary = {
		"style": _style,
		"phase": _phase,
		"moving": _moving,
		"state": _state,
		"speed_factor": _speed_factor,
		"t": _t,
		"state_time": _state_time,
		"move_blend": _move_blend,
		"seed": _seed,
		"hips_y": hips_pos.y,
		"hips_rot_x": hips_rot.x,
		"hips_rot_z": hips_rot.z,
		"leg_l_x": leg_l_rot.x,
		"leg_r_x": leg_r_rot.x,
		"arm_l_x": arm_l_rot.x,
		"arm_r_x": arm_r_rot.x,
		"head_x": head_rot.x,
		"leg_lf_y": leg_lf_rot.y,
		"leg_lb_y": leg_lb_rot.y,
		"leg_rf_y": leg_rf_rot.y,
		"leg_rb_y": leg_rb_rot.y,
		"wing_l_z": wing_l_rot.z,
		"wing_r_z": wing_r_rot.z,
		"body_y": body_pos.y,
		"body_rot_x": body_rot.x,
		"body_rot_y": body_rot.y,
		"body_rot_z": body_rot.z,
		"model_y": model_pos.y,
		"model_z": model_pos.z,
		"model_rot_x": model_rot.x,
		"model_rot_z": model_rot.z,
	}
	return d


# ================================================================ humanoid

func _tick_humanoid(dt: float, moving: bool) -> void:
	if _state == "chase" and moving:
		_phase += dt * HUMAN_WALK_RATE * _speed_factor

	var swing := sin(_phase)
	var w_chase := float(_weights.get("chase", 0.0))
	var w_tele := float(_weights.get("telegraph", 0.0))
	var w_strike := float(_weights.get("strike", 0.0))
	var w_recover := float(_weights.get("recover", 0.0))
	var w_stagger := float(_weights.get("stagger", 0.0))
	var w_sleep := float(_weights.get("sleep", 0.0))
	var both_legs := _valid(_leg_l) and _valid(_leg_r)

	var hips_pos := Vector3.ZERO
	var hips_rot := Vector3.ZERO
	var head_rot := Vector3.ZERO
	var leg_l_rot := Vector3.ZERO
	var leg_r_rot := Vector3.ZERO
	var arm_l_rot := Vector3.ZERO
	var arm_r_rot := Vector3.ZERO
	var root_pos := Vector3.ZERO
	var root_rot := Vector3.ZERO

	# ---- chase：走路迈步 / 站立呼吸 ----
	if w_chase > 0.0001:
		var breath := sin(_t * 1.9 + _seed)
		var sway := sin(_t * 0.85 + _seed * 1.3)
		var wb := _move_blend
		var idle_w := 1.0 - wb
		# 腿：左腿 +sin，右腿 -sin（正 x 旋转把下垂腿摆向 -Z / 后方，负值向前；左右反相）
		# 手臂与同侧腿反相：左臂 -sin，右臂 +sin
		hips_pos += Vector3(0.0, breath * 0.011 * idle_w + absf(swing) * 0.03 * wb, 0.0) * w_chase
		hips_rot += Vector3(breath * 0.008 * idle_w, 0.0, sway * 0.014 * idle_w + swing * 0.04 * wb) * w_chase
		leg_l_rot += Vector3(swing * 0.62 * wb, 0.0, 0.0) * w_chase
		leg_r_rot += Vector3(-swing * 0.62 * wb, 0.0, 0.0) * w_chase
		var arm_idle := (0.02 + breath * 0.035) * idle_w
		arm_l_rot += Vector3(arm_idle - swing * 0.45 * wb, 0.0, -0.025 * idle_w) * w_chase
		arm_r_rot += Vector3(arm_idle + swing * 0.45 * wb, 0.0, 0.025 * idle_w) * w_chase
		head_rot += Vector3(0.0, sin(_t * 0.7 + _seed) * 0.035 * idle_w, 0.0) * w_chase
		if not both_legs:
			# 缺腿降级：整体轻微起伏 + 左右摇摆，仍能看出在移动。
			root_pos += Vector3(0.0, breath * 0.006 + absf(swing) * 0.024 * wb, 0.0) * w_chase
			root_rot += Vector3(0.0, 0.0, sway * 0.012 + swing * 0.05 * wb) * w_chase

	# ---- telegraph：下蹲蓄力、后仰蓄势、双臂举起、小幅颤抖 ----
	if w_tele > 0.0001:
		var ramp := clampf(_state_time / 0.55, 0.0, 1.0)
		var trem := sin(_t * 36.0 + _seed) * (0.35 + 0.65 * ramp)
		hips_pos += Vector3(0.0, -0.085 + trem * 0.008, -0.015) * w_tele
		hips_rot += Vector3(-0.10 + trem * 0.012, 0.0, trem * 0.022) * w_tele
		leg_l_rot += Vector3(0.10, 0.0, -0.14) * w_tele
		leg_r_rot += Vector3(-0.10, 0.0, 0.14) * w_tele
		arm_l_rot += Vector3(-2.05 + trem * 0.04, 0.0, -0.24) * w_tele
		arm_r_rot += Vector3(-2.30 - trem * 0.04, 0.0, 0.22) * w_tele
		head_rot += Vector3(0.06, 0.0, 0.0) * w_tele
		if not both_legs:
			root_pos += Vector3(0.0, -0.04 + trem * 0.006, -0.01) * w_tele
			root_rot += Vector3(-0.04, 0.0, trem * 0.018) * w_tele

	# ---- strike：突进前倾，双臂从举起的位置向前劈下（按状态时间平滑过渡） ----
	if w_strike > 0.0001:
		var sp := clampf(_state_time / STRIKE_DURATION, 0.0, 1.0)
		var se := sp * sp * (3.0 - 2.0 * sp)
		hips_pos += Vector3(0.0, lerpf(-0.075, -0.025, se), lerpf(0.0, 0.10, se)) * w_strike
		hips_rot += Vector3(lerpf(-0.09, 0.25, se), lerpf(0.0, -0.14, se), 0.0) * w_strike
		leg_l_rot += Vector3(lerpf(0.10, -0.34, se), 0.0, -0.07) * w_strike
		leg_r_rot += Vector3(lerpf(-0.10, 0.30, se), 0.0, 0.07) * w_strike
		arm_l_rot += Vector3(lerpf(-2.05, -0.55, se), 0.0, lerpf(-0.24, 0.08, se)) * w_strike
		arm_r_rot += Vector3(lerpf(-2.30, -0.25, se), 0.0, lerpf(0.22, -0.12, se)) * w_strike
		head_rot += Vector3(lerpf(0.06, -0.10, se), 0.0, 0.0) * w_strike
		if not both_legs:
			root_pos += Vector3(0.0, lerpf(-0.035, -0.01, se), lerpf(0.0, 0.07, se)) * w_strike
			root_rot += Vector3(lerpf(-0.04, 0.10, se), 0.0, 0.0) * w_strike

	# ---- recover：收势，平滑回到站姿（权重交叉淡出到 chase） ----
	if w_recover > 0.0001:
		hips_pos += Vector3(0.0, -0.012, 0.02) * w_recover
		hips_rot += Vector3(0.045, 0.0, 0.0) * w_recover
		arm_l_rot += Vector3(-0.07, 0.0, 0.0) * w_recover
		arm_r_rot += Vector3(-0.09, 0.0, 0.0) * w_recover
		if not both_legs:
			root_rot += Vector3(0.02, 0.0, 0.0) * w_recover

	# ---- stagger：腿软、双臂下垂、低头 ----
	if w_stagger > 0.0001:
		var sw := sin(_t * 20.0 + _seed)
		hips_pos += Vector3(sw * 0.015, -0.075, 0.0) * w_stagger
		hips_rot += Vector3(0.16, 0.0, sw * 0.05) * w_stagger
		leg_l_rot += Vector3(0.12, 0.0, -0.20) * w_stagger
		leg_r_rot += Vector3(-0.14, 0.0, 0.20) * w_stagger
		arm_l_rot += Vector3(0.16, 0.0, -0.15) * w_stagger
		arm_r_rot += Vector3(0.10, 0.0, 0.15) * w_stagger
		head_rot += Vector3(0.30, sw * 0.05, sw * 0.06) * w_stagger
		if not both_legs:
			root_pos += Vector3(sw * 0.012, -0.03, 0.0) * w_stagger
			root_rot += Vector3(0.05, 0.0, sw * 0.04) * w_stagger

	# ---- sleep：蹲伏 / 蜷身，缓慢呼吸 ----
	if w_sleep > 0.0001:
		var br := sin(_t * 1.15 + _seed)
		hips_pos += Vector3(0.0, -0.24 + br * 0.012, 0.0) * w_sleep
		hips_rot += Vector3(0.30 + br * 0.018, 0.0, 0.0) * w_sleep
		leg_l_rot += Vector3(-0.50, 0.0, -0.22) * w_sleep
		leg_r_rot += Vector3(-0.50, 0.0, 0.22) * w_sleep
		arm_l_rot += Vector3(-0.35, 0.0, -0.10) * w_sleep
		arm_r_rot += Vector3(-0.35, 0.0, 0.10) * w_sleep
		head_rot += Vector3(0.25 + br * 0.02, 0.0, 0.0) * w_sleep
		if not both_legs:
			root_pos += Vector3(0.0, -0.10 + br * 0.01, 0.0) * w_sleep
			root_rot += Vector3(0.12, 0.0, 0.0) * w_sleep

	_apply(_hips, hips_rot, hips_pos)
	_apply(_head, head_rot)
	_apply(_leg_l, leg_l_rot)
	_apply(_leg_r, leg_r_rot)
	_apply(_arm_l, arm_l_rot)
	_apply(_arm_r, arm_r_rot)
	_apply(_model_root, root_rot, root_pos)


# ================================================================ spider

func _tick_spider(dt: float, moving: bool) -> void:
	if _state == "chase" and moving:
		_phase += dt * SPIDER_WALK_RATE * _speed_factor

	var swing := sin(_phase)
	var w_chase := float(_weights.get("chase", 0.0))
	var w_tele := float(_weights.get("telegraph", 0.0))
	var w_strike := float(_weights.get("strike", 0.0))
	var w_recover := float(_weights.get("recover", 0.0))
	var w_stagger := float(_weights.get("stagger", 0.0))
	var w_sleep := float(_weights.get("sleep", 0.0))
	var body_n: Node3D = _body_node()

	var body_pos := Vector3.ZERO
	var body_rot := Vector3.ZERO
	var lf_rot := Vector3.ZERO
	var lb_rot := Vector3.ZERO
	var rf_rot := Vector3.ZERO
	var rb_rot := Vector3.ZERO

	# ---- chase：对角步态（LF+RB 同相，LB+RF 反相，绕 y 轴水平扫动） ----
	if w_chase > 0.0001:
		var wb := _move_blend
		var idle_w := 1.0 - wb
		var breath := sin(_t * 2.0 + _seed)
		body_pos += Vector3(0.0, breath * 0.006 * idle_w + absf(sin(_phase * 2.0)) * 0.025 * wb, 0.0) * w_chase
		body_rot += Vector3(0.035 * wb, 0.0, sin(_t * 1.1 + _seed) * 0.012 * idle_w) * w_chase
		lf_rot.y += swing * 0.22 * wb * w_chase
		rb_rot.y += swing * 0.22 * wb * w_chase
		lb_rot.y += -swing * 0.22 * wb * w_chase
		rf_rot.y += -swing * 0.22 * wb * w_chase

	# ---- telegraph：身体压低、腿向外张开、快速颤动 ----
	if w_tele > 0.0001:
		var ramp := clampf(_state_time / 0.5, 0.0, 1.0)
		var trem := sin(_t * 34.0 + _seed) * (0.4 + 0.6 * ramp)
		body_pos += Vector3(0.0, -0.06 + trem * 0.005, -0.015) * w_tele
		body_rot += Vector3(0.07 + trem * 0.01, 0.0, trem * 0.015) * w_tele
		lf_rot.y += (-0.14 + trem * 0.02) * w_tele
		lb_rot.y += (0.14 - trem * 0.02) * w_tele
		rf_rot.y += (0.14 + trem * 0.02) * w_tele
		rb_rot.y += (-0.14 - trem * 0.02) * w_tele

	# ---- strike：身体前冲、前腿向前收拢 ----
	if w_strike > 0.0001:
		var sp := clampf(_state_time / 0.18, 0.0, 1.0)
		var se := sp * sp * (3.0 - 2.0 * sp)
		body_pos += Vector3(0.0, lerpf(-0.045, -0.015, se), lerpf(0.0, 0.11, se)) * w_strike
		body_rot += Vector3(lerpf(-0.04, 0.16, se), 0.0, 0.0) * w_strike
		lf_rot.y += lerpf(-0.12, 0.32, se) * w_strike
		rf_rot.y += lerpf(0.12, -0.32, se) * w_strike
		lb_rot.y += lerpf(0.0, 0.10, se) * w_strike
		rb_rot.y += lerpf(0.0, -0.10, se) * w_strike

	# ---- recover：收势回站姿 ----
	if w_recover > 0.0001:
		body_pos += Vector3(0.0, -0.008, 0.02) * w_recover
		body_rot += Vector3(0.03, 0.0, 0.0) * w_recover

	# ---- stagger：身体压低、腿摊开、左右轻晃 ----
	if w_stagger > 0.0001:
		var sw := sin(_t * 20.0 + _seed)
		body_pos += Vector3(sw * 0.015, -0.06, 0.0) * w_stagger
		body_rot += Vector3(0.11, 0.0, sw * 0.09) * w_stagger
		lf_rot.y += -0.18 * w_stagger
		lb_rot.y += 0.18 * w_stagger
		rf_rot.y += 0.18 * w_stagger
		rb_rot.y += -0.18 * w_stagger

	# ---- sleep：伏地蜷缩、缓慢呼吸 ----
	if w_sleep > 0.0001:
		var br := sin(_t * 1.2 + _seed)
		body_pos += Vector3(0.0, -0.085 + br * 0.008, 0.0) * w_sleep
		body_rot += Vector3(0.08, 0.0, 0.0) * w_sleep
		lf_rot.y += -0.22 * w_sleep
		lb_rot.y += 0.22 * w_sleep
		rf_rot.y += 0.22 * w_sleep
		rb_rot.y += -0.22 * w_sleep

	_apply(body_n, body_rot, body_pos)
	_apply(_leg_lf, lf_rot)
	_apply(_leg_lb, lb_rot)
	_apply(_leg_rf, rf_rot)
	_apply(_leg_rb, rb_rot)


# ================================================================ bat

func _tick_bat(dt: float, moving: bool) -> void:
	var flap_rate := BAT_FLAP_MOVING_RATE if moving else BAT_FLAP_IDLE_RATE
	_phase += dt * flap_rate * _speed_factor

	var swing := sin(_phase)
	var w_chase := float(_weights.get("chase", 0.0))
	var w_tele := float(_weights.get("telegraph", 0.0))
	var w_strike := float(_weights.get("strike", 0.0))
	var w_recover := float(_weights.get("recover", 0.0))
	var w_stagger := float(_weights.get("stagger", 0.0))
	var w_sleep := float(_weights.get("sleep", 0.0))
	var body_n: Node3D = _body_node()
	var has_wings := _valid(_wing_l) or _valid(_wing_r)

	var body_pos := Vector3.ZERO
	var body_rot := Vector3.ZERO
	var wing_l_rot := Vector3.ZERO
	var wing_r_rot := Vector3.ZERO

	# ---- chase：双翼绕 z 轴上下扇动（左 +sin、右 -sin），身体轻微浮动 ----
	if w_chase > 0.0001:
		var wb := _move_blend
		var idle_w := 1.0 - wb
		body_pos += Vector3(0.0, sin(_phase + 0.7) * 0.015 + sin(_t * 2.1 + _seed) * 0.012 * idle_w, 0.0) * w_chase
		body_rot += Vector3(0.06 * wb, 0.0, swing * 0.035 + sin(_t * 1.3 + _seed) * 0.015 * idle_w) * w_chase
		wing_l_rot.z += 0.40 * swing * w_chase
		wing_r_rot.z += -0.40 * swing * w_chase
		if not has_wings:
			# 缺翅膀降级：整体左右扇动。
			body_rot.z += 0.10 * swing * w_chase

	# ---- telegraph：翅膀高举、身体略微上扬后倾、颤抖 ----
	if w_tele > 0.0001:
		var trem := sin(_t * 38.0 + _seed)
		body_pos += Vector3(0.0, 0.045 + trem * 0.005, -0.02) * w_tele
		body_rot += Vector3(-0.10, 0.0, trem * 0.025) * w_tele
		wing_l_rot.z += (-0.55 + trem * 0.05) * w_tele
		wing_r_rot.z += (0.55 - trem * 0.05) * w_tele

	# ---- strike：前扑（身体前倾、前移），翅膀从高举扫下 ----
	if w_strike > 0.0001:
		var sp := clampf(_state_time / 0.18, 0.0, 1.0)
		var se := sp * sp * (3.0 - 2.0 * sp)
		body_pos += Vector3(0.0, lerpf(0.04, 0.0, se), lerpf(0.0, 0.12, se)) * w_strike
		body_rot += Vector3(lerpf(-0.08, 0.34, se), 0.0, 0.0) * w_strike
		wing_l_rot.z += lerpf(-0.55, 0.18, se) * w_strike
		wing_r_rot.z += lerpf(0.55, -0.18, se) * w_strike

	# ---- recover：收势 ----
	if w_recover > 0.0001:
		body_pos += Vector3(0.0, 0.01, 0.02) * w_recover
		body_rot += Vector3(0.06, 0.0, 0.0) * w_recover
		wing_l_rot.z += 0.05 * w_recover
		wing_r_rot.z += -0.05 * w_recover

	# ---- stagger：身体下沉、翅膀下垂、摇晃 ----
	if w_stagger > 0.0001:
		var sw := sin(_t * 22.0 + _seed)
		body_pos += Vector3(sw * 0.015, -0.10, 0.0) * w_stagger
		body_rot += Vector3(0.15, 0.0, sw * 0.10) * w_stagger
		wing_l_rot.z += (0.32 + sw * 0.05) * w_stagger
		wing_r_rot.z += (-0.32 + sw * 0.05) * w_stagger

	# ---- sleep：收翅伏下、缓慢呼吸 ----
	if w_sleep > 0.0001:
		var br := sin(_t * 1.25 + _seed)
		body_pos += Vector3(0.0, -0.16 + br * 0.008, 0.0) * w_sleep
		body_rot += Vector3(0.12 + br * 0.015, 0.0, 0.0) * w_sleep
		wing_l_rot.z += 0.48 * w_sleep
		wing_r_rot.z += -0.48 * w_sleep

	_apply(body_n, body_rot, body_pos)
	_apply(_wing_l, wing_l_rot)
	_apply(_wing_r, wing_r_rot)


# ================================================================ waddle（伪镜匣）

func _tick_waddle(dt: float, moving: bool) -> void:
	if _state == "chase" and moving:
		_phase += dt * WADDLE_WALK_RATE * _speed_factor

	var swing := sin(_phase)
	var w_chase := float(_weights.get("chase", 0.0))
	var w_tele := float(_weights.get("telegraph", 0.0))
	var w_strike := float(_weights.get("strike", 0.0))
	var w_recover := float(_weights.get("recover", 0.0))
	var w_stagger := float(_weights.get("stagger", 0.0))
	var w_sleep := float(_weights.get("sleep", 0.0))
	var body_n: Node3D = _body_node()

	var body_pos := Vector3.ZERO
	var body_rot := Vector3.ZERO
	var leg_l_rot := Vector3.ZERO
	var leg_r_rot := Vector3.ZERO

	# ---- chase：左右脚交替踏、身体左右摇 + 上下弹跳；站立时轻微呼吸 ----
	if w_chase > 0.0001:
		var wb := _move_blend
		var idle_w := 1.0 - wb
		var breath := sin(_t * 1.55 + _seed)
		body_pos += Vector3(0.0, breath * 0.012 * idle_w + absf(swing) * 0.05 * wb, 0.0) * w_chase
		body_rot += Vector3(
			breath * 0.018 * idle_w + absf(swing) * 0.03 * wb,
			0.0,
			sin(_t * 0.9 + _seed) * 0.01 * idle_w + swing * 0.08 * wb
		) * w_chase
		leg_l_rot.x += swing * 0.40 * wb * w_chase
		leg_r_rot.x += -swing * 0.40 * wb * w_chase
		if not _valid(_leg_l) and not _valid(_leg_r):
			# 缺腿降级：身体晃动幅度稍大，仍像箱子在颠。
			body_rot.z += swing * 0.04 * wb * w_chase
			body_pos.y += absf(swing) * 0.015 * wb * w_chase

	# ---- telegraph：压低蓄力、颤抖 ----
	if w_tele > 0.0001:
		var ramp := clampf(_state_time / 0.5, 0.0, 1.0)
		var trem := sin(_t * 36.0 + _seed) * (0.4 + 0.6 * ramp)
		body_pos += Vector3(0.0, -0.075 + trem * 0.008, -0.02) * w_tele
		body_rot += Vector3(0.10 + trem * 0.012, 0.0, trem * 0.02) * w_tele
		leg_l_rot += Vector3(0.10, 0.0, -0.16) * w_tele
		leg_r_rot += Vector3(-0.10, 0.0, 0.16) * w_tele

	# ---- strike：整体前倾（张嘴感）、前冲、双腿前后蹬 ----
	if w_strike > 0.0001:
		var sp := clampf(_state_time / 0.20, 0.0, 1.0)
		var se := sp * sp * (3.0 - 2.0 * sp)
		body_pos += Vector3(0.0, lerpf(-0.06, 0.02, se), lerpf(0.0, 0.11, se)) * w_strike
		body_rot += Vector3(lerpf(0.08, 0.34, se), 0.0, 0.0) * w_strike
		leg_l_rot += Vector3(lerpf(0.0, 0.28, se), 0.0, -0.05) * w_strike
		leg_r_rot += Vector3(lerpf(0.0, -0.28, se), 0.0, 0.05) * w_strike

	# ---- recover：收势 ----
	if w_recover > 0.0001:
		body_pos += Vector3(0.0, -0.01, 0.02) * w_recover
		body_rot += Vector3(0.05, 0.0, 0.0) * w_recover

	# ---- stagger：身体歪斜下沉、腿软 ----
	if w_stagger > 0.0001:
		var sw := sin(_t * 22.0 + _seed)
		body_pos += Vector3(sw * 0.012, -0.075, 0.0) * w_stagger
		body_rot += Vector3(0.10, 0.0, sw * 0.12) * w_stagger
		leg_l_rot += Vector3(0.16, 0.0, -0.15) * w_stagger
		leg_r_rot += Vector3(-0.16, 0.0, 0.15) * w_stagger

	# ---- sleep：蹲伏、呼吸 ----
	if w_sleep > 0.0001:
		var br := sin(_t * 1.35 + _seed)
		body_pos += Vector3(0.0, -0.14 + br * 0.009, 0.0) * w_sleep
		body_rot += Vector3(0.10 + br * 0.018, 0.0, 0.0) * w_sleep
		leg_l_rot += Vector3(0.0, 0.0, -0.22) * w_sleep
		leg_r_rot += Vector3(0.0, 0.0, 0.22) * w_sleep

	_apply(body_n, body_rot, body_pos)
	_apply(_leg_l, leg_l_rot)
	_apply(_leg_r, leg_r_rot)


# ================================================================ hover（漂浮类）

func _tick_hover(dt: float, moving: bool) -> void:
	if _state == "chase" and moving:
		_phase += dt * HOVER_MOVE_RATE * _speed_factor
	else:
		_phase += dt * HOVER_IDLE_RATE * _speed_factor

	var w_chase := float(_weights.get("chase", 0.0))
	var w_tele := float(_weights.get("telegraph", 0.0))
	var w_strike := float(_weights.get("strike", 0.0))
	var w_recover := float(_weights.get("recover", 0.0))
	var w_stagger := float(_weights.get("stagger", 0.0))
	var w_sleep := float(_weights.get("sleep", 0.0))
	var root_pos := Vector3.ZERO
	var root_rot := Vector3.ZERO

	# ---- chase：上下浮动 + 左右微摆；移动时浮动加快并略微前倾 ----
	if w_chase > 0.0001:
		var bob := sin(_phase + _seed)
		var sway := sin(_phase * 0.55 + _seed * 1.7)
		var wb := _move_blend
		root_pos += Vector3(0.0, bob * 0.035, 0.0) * w_chase
		root_rot += Vector3(
			bob * 0.02 + 0.08 * wb,
			sin(_phase * 0.5 + _seed) * 0.05,
			sway * 0.035
		) * w_chase

	# ---- telegraph：收紧、快速振动 ----
	if w_tele > 0.0001:
		var ramp := clampf(_state_time / 0.5, 0.0, 1.0)
		var trem := sin(_t * 38.0 + _seed) * (0.4 + 0.6 * ramp)
		root_pos += Vector3(trem * 0.006, -0.025 + trem * 0.004, -0.015) * w_tele
		root_rot += Vector3(-0.04 + trem * 0.02, 0.0, trem * 0.025) * w_tele

	# ---- strike：前冲倾斜 ----
	if w_strike > 0.0001:
		var sp := clampf(_state_time / 0.18, 0.0, 1.0)
		var se := sp * sp * (3.0 - 2.0 * sp)
		root_pos += Vector3(0.0, 0.015 * sin(se * PI), 0.13 * se) * w_strike
		root_rot += Vector3(0.30 * se, 0.0, 0.0) * w_strike

	# ---- recover：收势 ----
	if w_recover > 0.0001:
		root_pos += Vector3(0.0, -0.005, 0.02) * w_recover
		root_rot += Vector3(0.05, 0.0, 0.0) * w_recover

	# ---- stagger：倾斜下垂、摇晃 ----
	if w_stagger > 0.0001:
		var sw := sin(_t * 20.0 + _seed)
		root_pos += Vector3(sw * 0.012, -0.065, 0.0) * w_stagger
		root_rot += Vector3(0.22, 0.0, sw * 0.12) * w_stagger

	# ---- sleep：降低并缓慢呼吸 ----
	if w_sleep > 0.0001:
		var br := sin(_t * 1.2 + _seed)
		root_pos += Vector3(0.0, -0.04 + br * 0.016, 0.0) * w_sleep
		root_rot += Vector3(0.10 + br * 0.02, 0.0, sin(_t * 0.7 + _seed) * 0.03) * w_sleep

	_apply(_model_root, root_rot, root_pos)


# ================================================================ robe（长袍法师）

func _tick_robe(dt: float, moving: bool) -> void:
	if _state == "chase" and moving:
		_phase += dt * ROBE_MOVE_RATE * _speed_factor
	else:
		_phase += dt * ROBE_IDLE_RATE * _speed_factor

	var w_chase := float(_weights.get("chase", 0.0))
	var w_tele := float(_weights.get("telegraph", 0.0))
	var w_strike := float(_weights.get("strike", 0.0))
	var w_recover := float(_weights.get("recover", 0.0))
	var w_stagger := float(_weights.get("stagger", 0.0))
	var w_sleep := float(_weights.get("sleep", 0.0))
	var root_pos := Vector3.ZERO
	var root_rot := Vector3.ZERO

	# ---- chase：滑行漂浮 + 左右轻摆（±0.04）；移动时前倾 0.08、起伏加快 ----
	if w_chase > 0.0001:
		var bob := sin(_phase + _seed)
		var sway := sin(_phase * 0.5 + _seed * 1.4)
		var wb := _move_blend
		root_pos += Vector3(0.0, bob * 0.028, 0.0) * w_chase
		root_rot += Vector3(
			0.08 * wb + bob * 0.012,
			sin(_phase * 0.32 + _seed) * 0.03,
			sway * 0.04
		) * w_chase

	# ---- telegraph：整体后仰 0.1 + 轻微上浮 + 颤抖（举手感） ----
	if w_tele > 0.0001:
		var ramp := clampf(_state_time / 0.55, 0.0, 1.0)
		var trem := sin(_t * 30.0 + _seed) * (0.3 + 0.7 * ramp)
		root_pos += Vector3(0.0, 0.045 + trem * 0.004, -0.01) * w_tele
		root_rot += Vector3(-0.10 + trem * 0.012, 0.0, trem * 0.012) * w_tele

	# ---- strike：前倾 0.25、前冲 ----
	if w_strike > 0.0001:
		var sp := clampf(_state_time / 0.20, 0.0, 1.0)
		var se := sp * sp * (3.0 - 2.0 * sp)
		root_pos += Vector3(0.0, 0.0, 0.12 * se) * w_strike
		root_rot += Vector3(0.25 * se, 0.0, 0.0) * w_strike

	# ---- recover：收势 ----
	if w_recover > 0.0001:
		root_pos += Vector3(0.0, -0.005, 0.02) * w_recover
		root_rot += Vector3(0.04, 0.0, 0.0) * w_recover

	# ---- stagger：后仰、下沉、摇晃 ----
	if w_stagger > 0.0001:
		var sw := sin(_t * 18.0 + _seed)
		root_pos += Vector3(sw * 0.010, -0.035, 0.0) * w_stagger
		root_rot += Vector3(-0.22, 0.0, sw * 0.08) * w_stagger

	# ---- sleep：轻微下沉、缓慢呼吸 ----
	if w_sleep > 0.0001:
		var br := sin(_t * 1.15 + _seed)
		root_pos += Vector3(0.0, -0.03 + br * 0.014, 0.0) * w_sleep
		root_rot += Vector3(-0.05 + br * 0.012, 0.0, 0.0) * w_sleep

	_apply(_model_root, root_rot, root_pos)


# ================================================================ 内部工具

func _reset_weights() -> void:
	_weights.clear()
	for s in STATES:
		_weights[s] = 1.0 if s == DEFAULT_STATE else 0.0


func _reset_anim_state() -> void:
	_phase = 0.0
	_t = 0.0
	_moving = false
	_state = DEFAULT_STATE
	_state_time = 0.0
	_move_blend = 0.0
	_reset_weights()


func _clear_joint_refs() -> void:
	_hips = null
	_head = null
	_leg_l = null
	_leg_r = null
	_arm_l = null
	_arm_r = null
	_body = null
	_leg_lf = null
	_leg_lb = null
	_leg_rf = null
	_leg_rb = null
	_wing_l = null
	_wing_r = null


func _resolve_style(requested: String, root: Node3D) -> String:
	var s := requested.strip_edges().to_lower()
	if STYLES.has(s):
		return s
	if root == null:
		return "hover"
	if _find(root, "LegLF") != null or _find(root, "LegLB") != null \
			or _find(root, "LegRF") != null or _find(root, "LegRB") != null:
		return "spider"
	if _find(root, "WingL") != null or _find(root, "WingR") != null:
		return "bat"
	# 先判 Hips / 人形肢体，避免人形 GLB 里同时带一个名为 Body 的网格节点时被误判成 waddle。
	if _find(root, "Hips") != null:
		return "humanoid"
	if _find(root, "Body") != null and _find(root, "LegL") != null and _find(root, "LegR") != null:
		if _find(root, "Head") != null or _find(root, "ArmL") != null or _find(root, "ArmR") != null:
			return "humanoid"
		return "waddle"
	if _find(root, "Head") != null or _find(root, "ArmL") != null or _find(root, "ArmR") != null:
		return "humanoid"
	if _find(root, "LegL") != null or _find(root, "LegR") != null:
		return "humanoid"
	return "hover"


func _bind_joints(root: Node3D) -> void:
	match _style:
		"humanoid":
			_hips = _find(root, "Hips")
			_head = _find(root, "Head")
			_leg_l = _find(root, "LegL")
			_leg_r = _find(root, "LegR")
			_arm_l = _find(root, "ArmL")
			_arm_r = _find(root, "ArmR")
		"spider":
			_body = _find(root, "Body")
			_leg_lf = _find(root, "LegLF")
			_leg_lb = _find(root, "LegLB")
			_leg_rf = _find(root, "LegRF")
			_leg_rb = _find(root, "LegRB")
		"bat":
			_body = _find(root, "Body")
			_wing_l = _find(root, "WingL")
			_wing_r = _find(root, "WingR")
		"waddle":
			_body = _find(root, "Body")
			_leg_l = _find(root, "LegL")
			_leg_r = _find(root, "LegR")
		_:
			pass
	# 所有关节都记录基准局部变换（若与 model_root 或其他引用重复，_capture_base 会跳过）。
	_capture_base(_hips)
	_capture_base(_head)
	_capture_base(_leg_l)
	_capture_base(_leg_r)
	_capture_base(_arm_l)
	_capture_base(_arm_r)
	_capture_base(_body)
	_capture_base(_leg_lf)
	_capture_base(_leg_lb)
	_capture_base(_leg_rf)
	_capture_base(_leg_rb)
	_capture_base(_wing_l)
	_capture_base(_wing_r)


func _find(root: Node3D, node_name: String) -> Node3D:
	if root == null:
		return null
	var n: Node = root.find_child(node_name, true, false)
	return n as Node3D


func _capture_base(node: Node3D) -> void:
	if node == null or not is_instance_valid(node):
		return
	if _base_rot.has(node):
		return
	_base_rot[node] = node.rotation
	_base_pos[node] = node.position
	_base_scale[node] = node.scale
	_tracked.append(node)


func _restore_tick_base() -> void:
	for node in _tracked:
		if node == null or not is_instance_valid(node):
			continue
		node.rotation = _base_rot.get(node, node.rotation)
		node.position = _base_pos.get(node, node.position)


func _apply(node: Node3D, rot_off: Vector3, pos_off: Vector3 = Vector3.ZERO) -> void:
	if not _valid(node):
		return
	var br: Vector3 = _base_rot.get(node, Vector3.ZERO)
	var bp: Vector3 = _base_pos.get(node, Vector3.ZERO)
	node.rotation = br + rot_off
	node.position = bp + pos_off


func _valid(node: Node3D) -> bool:
	return node != null and is_instance_valid(node)


func _body_node() -> Node3D:
	if _valid(_body):
		return _body
	return _model_root


func _node_rot(node: Node3D) -> Vector3:
	if _valid(node):
		return node.rotation
	return Vector3.ZERO


func _node_pos(node: Node3D) -> Vector3:
	if _valid(node):
		return node.position
	return Vector3.ZERO
