class_name ActionCombat
extends Node3D
## 实时动作战斗教学（第一章 · 镜中世界入口）
##  - 玩家：摇杆/WASD 移动；「挥刀」前方扇形范围判定（半径 1.75m、±68°）；「震刀」短窗口弹反
##  - 敌人：镜屑（追击 → 蓄力预警（红圈 + 「!」+ 变红膨胀）→ 扑击；被震刀弹开后硬直并受到反击伤害）
##  - 教学步骤：0 移动 → 1 挥刀（1 只）→ 2 震刀（2 只，至少成功弹反 1 次）→ 3 清场（追加 2 只）→ 完成
##  - auto=true 时自动游玩（用于开发侧 --flow / --auto-combat 关键流程自测）

signal tutorial_finished
signal player_died
signal battle_cleared

const MON_DIR := "res://assets/models/monsters/"
const FONT_PATH := "res://assets/fonts/fusion-pixel-12px-zh_hans.woff2"

const PLAYER_MAX_HP := 100
const ATTACK_RANGE := 1.75
const ATTACK_HALF_ANGLE := 1.187   # 约 68°
const ATTACK_DAMAGE := 20.0
const ATTACK_STAGGER_BONUS := 1.5
const ATTACK_DUR := 0.34
const ATTACK_HIT_T0 := 0.10
const ATTACK_HIT_T1 := 0.22
const ATTACK_CD := 0.44
const PARRY_WINDOW := 0.42
const PARRY_CD := 0.80
const PARRY_COUNTER := 24.0
const PARRY_STAGGER := 1.45

const ENEMY_HP := 40.0
const ENEMY_SPEED := 1.45
const ENEMY_ATK := 10
const ENEMY_RANGE := 1.35
const ENEMY_TELEGRAPH := 0.62
const ENEMY_COOLDOWN := 1.15

var player: PlayerController = null
var hud: ActionHUD = null
var joystick: TouchJoystick = null
var cam: CameraRig = null
var bounds := Rect2(-5.2, -4.0, 10.4, 8.2)
var active := false
var auto := false

var _font: Font = null
var _player_hp := PLAYER_MAX_HP
var _attack_t := -1.0
var _attack_cd := 0.0
var _attack_hit_done := false
var _parry_t := -1.0
var _parry_cd := 0.0
var _move_dist := 0.0
var _step := 0
var _parried_once := false
var _enemies: Array = []
var _t := 0.0
var _auto_t := 0.0
var _enemy_uid := 0

# 武器 / 战斗模式 / 队友 / 锁定
var mode := "tutorial"        # tutorial（教学） / battle（镜界探索战斗）
var weapon_id := "iron_pipe"
var w_type := "melee"
var w_atk := 20.0
var w_range := 1.75
var w_half_angle := 1.187
var w_cd := 0.44
var w_dur := 0.34
var w_hit_t0 := 0.10
var w_stagger_bonus := 1.5
var w_proj_speed := 16.0
var _teammates: Array = []
var _lock_target: Dictionary = {}
var _lock_ring: MeshInstance3D = null
var _shoot_target: Dictionary = {}
var _battle_done := false


func setup(p_player: PlayerController, p_hud: ActionHUD, p_joystick: TouchJoystick, p_cam: CameraRig, p_bounds: Rect2) -> void:
	player = p_player
	hud = p_hud
	joystick = p_joystick
	cam = p_cam
	bounds = p_bounds
	_font = load(FONT_PATH)
	_load_weapon()
	if _lock_ring == null:
		_lock_ring = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.72
		cm.bottom_radius = 0.72
		cm.height = 0.03
		_lock_ring.mesh = cm
		var lm := StandardMaterial3D.new()
		lm.albedo_color = Color(1.0, 0.85, 0.35, 0.5)
		lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lm.emission_enabled = true
		lm.emission = Color(1.0, 0.8, 0.3)
		lm.emission_energy_multiplier = 1.3
		_lock_ring.material_override = lm
		_lock_ring.visible = false
		add_child(_lock_ring)
	if hud != null:
		if not hud.attack_pressed.is_connected(try_attack):
			hud.attack_pressed.connect(try_attack)
		if not hud.parry_pressed.is_connected(try_parry):
			hud.parry_pressed.connect(try_parry)


## 读取当前装备的武器（GameState.equipped_weapon -> data/weapons.json）
func _load_weapon() -> void:
	weapon_id = "iron_pipe"
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		weapon_id = str(gs.equipped_weapon)
		var d: Dictionary = gs.weapon_def(weapon_id)
		if not d.is_empty():
			w_type = str(d.get("type", "melee"))
			w_atk = float(d.get("atk", 20))
			w_range = float(d.get("range", 1.75))
			w_half_angle = float(d.get("half_angle", 1.187))
			w_cd = float(d.get("cooldown", 0.44))
			w_dur = float(d.get("dur", 0.34))
			w_hit_t0 = float(d.get("hit_t0", 0.10))
			w_stagger_bonus = float(d.get("stagger_bonus", 1.5))
			w_proj_speed = float(d.get("projectile_speed", 16.0))
	if hud != null:
		hud.set_attack_label(_tr("combat.shoot") if w_type == "ranged" else _tr("combat.attack"))


func _weapon_damage() -> float:
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		return float(gs.attack_damage(weapon_id))
	return w_atk


func start_tutorial() -> void:
	mode = "tutorial"
	active = true
	_load_weapon()
	_player_hp = PLAYER_MAX_HP
	_step = 0
	_parried_once = false
	_move_dist = 0.0
	_attack_t = -1.0
	_attack_cd = 0.0
	_parry_t = -1.0
	_parry_cd = 0.0
	_clear_enemies()
	_clear_teammates()
	if hud != null:
		hud.set_active(true)
		_update_party_hud()
		hud.set_enemy_count(0)
	_enter_step(0)


## 镜界探索战斗：开始（可带队友 id 列表），失败由 player_died 通知外部
func start_battle(teammate_ids: Array = []) -> void:
	mode = "battle"
	active = true
	_battle_done = false
	_load_weapon()
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		_player_hp = maxi(1, int(gs.stat("hp")))
	else:
		_player_hp = PLAYER_MAX_HP
	_attack_t = -1.0
	_attack_cd = 0.0
	_parry_t = -1.0
	_parry_cd = 0.0
	_clear_enemies()
	_clear_teammates()
	if hud != null:
		hud.set_active(true)
		hud.set_prompt("")
		hud.set_enemy_count(0)
	if not teammate_ids.is_empty() and player != null:
		spawn_party(teammate_ids)
	_update_party_hud()


## 生成队友（最多 2 名）：顾清岚 / 夏栀
func spawn_party(ids: Array) -> void:
	for i in ids.size():
		if _teammates.size() >= 2:
			break
		var id := str(ids[i])
		if id == "":
			continue
		var tm := TeammateAI.new()
		add_child(tm)
		var off := Vector3(-1.25 + 2.5 * float(i), 0.0, 1.1)
		tm.setup(id, id, player.position + off)
		_teammates.append(tm)
	_update_party_hud()


func spawn_enemy_at(pos: Vector3) -> void:
	_spawn_enemy(pos)


func stop() -> void:
	active = false
	if joystick != null:
		joystick.value = Vector2.ZERO
	if player != null:
		player.locked = true
	if hud != null:
		hud.set_active(false)
		hud.clear_target()
	_clear_enemies()


func _clear_teammates() -> void:
	for tm in _teammates:
		if tm != null and is_instance_valid(tm):
			tm.queue_free()
	_teammates.clear()
	_lock_target = {}


func _update_party_hud() -> void:
	if hud == null:
		return
	var rows: Array = []
	rows.append({"id": "lin_zhou", "name": _tr("char.lin_zhou.name"), "hp": _player_hp, "max_hp": PLAYER_MAX_HP})
	for tm_v in _teammates:
		var tm: TeammateAI = tm_v as TeammateAI
		if tm != null:
			rows.append({"id": tm.member_id, "name": _tr("char." + tm.member_id + ".name"), "hp": tm.hp if tm.alive else 0, "max_hp": tm.max_hp})
	hud.set_party(rows)


func _tr(key: String, args: Dictionary = {}) -> String:
	var loc := get_node_or_null("/root/Loc")
	if loc != null:
		return str(loc.t(key, args))
	return key


func _enter_step(n: int) -> void:
	_step = n
	match n:
		0:
			_prompt(_tr("combat.tutorial.move"))
		1:
			_spawn_enemy(_front_point(2.5, 0.0))
			_prompt(_tr("combat.tutorial.attack"))
		2:
			_spawn_enemy(_front_point(2.6, -1.3))
			_spawn_enemy(_front_point(2.6, 1.3))
			_prompt(_tr("combat.tutorial.parry"))
		3:
			_spawn_enemy(_front_point(3.0, -1.8))
			_spawn_enemy(_front_point(3.0, 1.8))
			_prompt(_tr("combat.tutorial.clear"))
		4:
			_finish()


func _prompt(text: String) -> void:
	if hud != null:
		hud.set_prompt(text)


func _finish() -> void:
	if not active:
		return
	active = false
	if joystick != null:
		joystick.value = Vector2.ZERO
	if hud != null:
		hud.set_prompt("")
		hud.toast(_tr("combat.tutorial.clear_done"), Color(0.7, 0.95, 1.0))
	if player != null:
		player.locked = true
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.stats["hp"] = _player_hp
		gs.stats_changed.emit()
	tutorial_finished.emit()


## 音频（通过 /root 取 autoload，避免 --check-only 独立检查时找不到 autoload 标识符）
func _sfx(file_name: String, volume_db := -6.0, pitch := 1.0) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.play_sfx(file_name, volume_db, pitch)


# ---------------------------------------------------------------- 输入（键盘）

func _input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_J, KEY_SPACE, KEY_Z]:
			try_attack()
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_K, KEY_L, KEY_SHIFT, KEY_X]:
			try_parry()
			get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- 玩家动作

func _face_yaw() -> float:
	if player == null or player.model == null:
		return 0.0
	return player.model.rotation.y


func _forward(yaw: float) -> Vector3:
	return Vector3(sin(yaw), 0.0, cos(yaw))


func _nearest_enemy(max_dist := 99.0) -> Dictionary:
	if player == null:
		return {}
	return _nearest_enemy_to(player.position, max_dist)


func _nearest_enemy_to(from: Vector3, max_dist := 99.0) -> Dictionary:
	var best := {}
	var bd := max_dist
	for e in _enemies:
		if not e.alive:
			continue
		var node: Node3D = e.node
		if node == null or not is_instance_valid(node):
			continue
		var d: float = from.distance_to(node.position)
		if d < bd:
			bd = d
			best = e
	return best


## 敌人索敌：离 from 最近的队伍成员（玩家或存活队友）
func _nearest_party_target(from: Vector3) -> Dictionary:
	var best := {"pos": player.position if player != null else from, "kind": "player", "tm": null}
	var bd := from.distance_to(player.position) if player != null else 999.0
	for tm_v in _teammates:
		var tm: TeammateAI = tm_v as TeammateAI
		if tm == null or not tm.alive:
			continue
		var d: float = from.distance_to(tm.position)
		if d < bd:
			bd = d
			best = {"pos": tm.position, "kind": "teammate", "tm": tm}
	return best


func _face_nearest_enemy(max_dist := 2.6) -> void:
	var e := _nearest_enemy(max_dist)
	if e.is_empty() or player == null or player.model == null:
		return
	var node: Node3D = e.node
	var to := node.position - player.position
	to.y = 0.0
	if to.length() > 0.05:
		player.model.rotation.y = atan2(to.x, to.z)


func try_attack() -> void:
	if not active or player == null or _attack_t >= 0.0 or _attack_cd > 0.0 or _parry_t > 0.0:
		return
	if w_type == "ranged":
		_try_shoot()
		return
	_face_nearest_enemy(maxf(w_range + 0.6, 2.4))
	var yaw := _face_yaw()
	player.locked = true
	if player.rig != null:
		player.rig.play_attack(0, w_dur)
	_attack_t = 0.0
	_attack_hit_done = false
	_attack_cd = w_cd
	_shoot_target = {}
	_sfx("knife_slice_1.ogg", -7.0, randf_range(0.95, 1.12))
	_spawn_slash_arc(player.position, yaw)


## 远程武器（手枪）：锁定射程内最近敌人并射击（命中时结算一次伤害）
func _try_shoot() -> void:
	_face_nearest_enemy(maxf(w_range, 6.0))
	var yaw := _face_yaw()
	player.locked = true
	if player.rig != null:
		player.rig.play_attack(0, w_dur)
	_attack_t = 0.0
	_attack_hit_done = false
	_attack_cd = w_cd
	_shoot_target = _nearest_enemy(maxf(w_range, 6.0))
	_sfx("knife_draw.ogg", -9.0, 1.5)
	_spawn_muzzle_flash(player.position, yaw)


func _do_shoot_hit() -> void:
	var e := _shoot_target
	if e.is_empty() or not bool(e.get("alive", false)):
		return
	var node: Node3D = e.node
	if node == null or not is_instance_valid(node):
		return
	var to := node.position - player.position
	to.y = 0.0
	if to.length() > w_range + 0.5:
		return
	_spawn_tracer(player.position + Vector3(0.0, 0.95, 0.0), node.position + Vector3(0.0, 0.5, 0.0))
	var dmg := _weapon_damage()
	if e.state == "stagger":
		dmg *= w_stagger_bonus
	_damage_enemy(e, dmg, to.normalized())


func try_parry() -> void:
	if not active or player == null or _parry_cd > 0.0 or _attack_t >= 0.0:
		return
	_face_nearest_enemy(2.8)
	_parry_t = PARRY_WINDOW
	_parry_cd = PARRY_CD
	if player.rig != null:
		player.rig.play_attack(1, 0.30)
	_sfx("ui_tick.ogg", -9.0, 1.5)
	_spawn_ring_flash(player.position, Color(0.55, 0.88, 1.0, 0.5), 0.9, 0.28)


func _do_player_hit() -> void:
	var yaw := _face_yaw()
	var fwd := _forward(yaw)
	var hits := 0
	for e in _enemies:
		if not e.alive:
			continue
		var node: Node3D = e.node
		var to := node.position - player.position
		to.y = 0.0
		var d := to.length()
		if d > w_range + 0.25 or d < 0.01:
			continue
		var ang := acos(clampf(fwd.dot(to / d), -1.0, 1.0))
		if ang > w_half_angle:
			continue
		var dmg := _weapon_damage()
		if e.state == "stagger":
			dmg *= w_stagger_bonus
		_damage_enemy(e, dmg, to / d)
		hits += 1
	if hits > 0 and cam != null:
		cam.add_shake(0.07, 7.0)


func _damage_enemy(e: Dictionary, dmg: float, dir: Vector3) -> void:
	var node: Node3D = e.node
	e.hp = float(e.hp) - dmg
	# 击退（不推出边界）
	var np := node.position + dir * 0.42
	np.x = clampf(np.x, bounds.position.x + 0.5, bounds.position.x + bounds.size.x - 0.5)
	np.z = clampf(np.z, bounds.position.y + 0.5, bounds.position.y + bounds.size.y - 0.5)
	node.position = np
	_spawn_ring_flash(node.position, Color(0.95, 0.97, 1.0, 0.6), 0.55, 0.2)
	_sfx("hit_glass.ogg", -6.0, randf_range(0.95, 1.1))
	_update_enemy_hpbar(e)
	if float(e.hp) <= 0.0:
		_kill_enemy(e)


func _kill_enemy(e: Dictionary) -> void:
	if not e.alive:
		return
	e.alive = false
	e.state = "dead"
	var node: Node3D = e.node
	_spawn_shard_burst(node.position)
	_sfx("glass_break.ogg", -8.0, randf_range(0.95, 1.15))
	_hide_enemy_decor(e)
	var tw := create_tween()
	tw.tween_property(node, "scale", Vector3(0.01, 0.01, 0.01), 0.22)
	tw.tween_callback(func() -> void:
		if is_instance_valid(node):
			node.queue_free())
	if hud != null:
		hud.set_enemy_count(_alive_count())
	if mode == "battle":
		var gs := get_node_or_null("/root/GameState")
		if gs != null:
			gs.add_currency(5 + (randi() % 6))
			if randf() < 0.35:
				gs.add_item("shard_fragment", 1)
		if _alive_count() == 0 and not _battle_done:
			_battle_done = true
			battle_cleared.emit()
	_check_step_progress()


func _damage_player(dmg: int, dir: Vector3) -> void:
	var gs := get_node_or_null("/root/GameState")
	var taken := dmg
	if gs != null:
		taken = int(gs.damage_player(dmg))
	_player_hp = maxi(0, _player_hp - taken)
	if hud != null:
		hud.flash_hurt()
	_update_party_hud()
	if cam != null:
		cam.add_shake(0.16, 9.0)
	_sfx("hit_heavy.ogg", -8.0, 1.1)
	if player != null:
		var np := player.position + dir * 0.5
		np.x = clampf(np.x, bounds.position.x + 0.4, bounds.position.x + bounds.size.x - 0.4)
		np.z = clampf(np.z, bounds.position.y + 0.4, bounds.position.y + bounds.size.y - 0.4)
		player.position = np
	if _player_hp <= 0:
		active = false
		if joystick != null:
			joystick.value = Vector2.ZERO
		if player != null:
			player.locked = true
		player_died.emit()


## 战败后重来当前教学步骤（HP 回满、重新生成该步敌人）
func restart_step() -> void:
	if player == null:
		return
	_player_hp = PLAYER_MAX_HP
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.stats["hp"] = PLAYER_MAX_HP
		gs.stats_changed.emit()
	_attack_t = -1.0
	_attack_cd = 0.0
	_parry_t = -1.0
	_parry_cd = 0.0
	_clear_enemies()
	if hud != null:
		_update_party_hud()
		hud.set_enemy_count(0)
	active = true
	if player != null:
		player.locked = false
	_enter_step(_step)


func _alive_count() -> int:
	var n := 0
	for e in _enemies:
		if e.alive:
			n += 1
	return n


func _check_step_progress() -> void:
	if not active or mode != "tutorial":
		return
	match _step:
		1:
			if _alive_count() == 0:
				_enter_step(2)
		2:
			if _parried_once:
				_enter_step(3)
			elif _alive_count() == 0:
				# 还没练过震刀：再放一只
				_spawn_enemy(_front_point(2.4, 0.0))
				_prompt(_tr("combat.tutorial.parry_hint"))
		3:
			if _alive_count() == 0:
				_enter_step(4)


# ---------------------------------------------------------------- 敌人

func _front_point(dist: float, side: float) -> Vector3:
	var yaw := _face_yaw()
	var fwd := _forward(yaw)
	var right := Vector3(fwd.z, 0.0, -fwd.x)
	var p := player.position + fwd * dist + right * side
	p.y = 0.0
	p.x = clampf(p.x, bounds.position.x + 0.7, bounds.position.x + bounds.size.x - 0.7)
	p.z = clampf(p.z, bounds.position.y + 0.7, bounds.position.y + bounds.size.y - 0.7)
	return p


func _spawn_enemy(pos: Vector3) -> void:
	_enemy_uid += 1
	var root := Node3D.new()
	root.name = "Shard_%d" % _enemy_uid
	root.position = pos
	add_child(root)
	var ps: PackedScene = load(MON_DIR + "mirror_shard.glb")
	var inst: Node3D = ps.instantiate() if ps != null else Node3D.new()
	root.add_child(inst)

	# 预警红圈（地面）
	var ring := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.62
	cm.bottom_radius = 0.62
	cm.height = 0.02
	ring.mesh = cm
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(1.0, 0.22, 0.16, 0.55)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.emission_enabled = true
	rm.emission = Color(1.0, 0.2, 0.12)
	rm.emission_energy_multiplier = 1.4
	ring.material_override = rm
	ring.position = Vector3(0.0, 0.03, 0.0)
	ring.visible = false
	root.add_child(ring)

	# 「!」标记
	var mark := Label3D.new()
	mark.text = "!"
	mark.font = _font
	mark.font_size = 96
	mark.pixel_size = 0.0075
	mark.modulate = Color(1.0, 0.3, 0.22)
	mark.outline_size = 16
	mark.outline_modulate = Color(0, 0, 0, 0.9)
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.position = Vector3(0.0, 1.55, 0.0)
	mark.visible = false
	root.add_child(mark)

	# 血条（底条 + 红条）
	var bar := Node3D.new()
	bar.position = Vector3(0.0, 1.18, 0.0)
	root.add_child(bar)
	var bar_bg := MeshInstance3D.new()
	var bbm := BoxMesh.new()
	bbm.size = Vector3(0.72, 0.075, 0.03)
	bar_bg.mesh = bbm
	bar_bg.material_override = _flat_mat(Color(0.05, 0.06, 0.09, 0.9))
	bar.add_child(bar_bg)
	var bar_fill := MeshInstance3D.new()
	var bfm := BoxMesh.new()
	bfm.size = Vector3(0.68, 0.048, 0.035)
	bar_fill.mesh = bfm
	bar_fill.material_override = _flat_mat(Color(1.0, 0.32, 0.26, 1.0))
	bar.add_child(bar_fill)

	var e := {
		"node": root,
		"hp": ENEMY_HP,
		"max_hp": ENEMY_HP,
		"state": "chase",
		"t": 0.0,
		"cd": randf_range(0.35, 0.9),
		"dir": Vector3(0, 0, 1),
		"alive": true,
		"base_scale": Vector3.ONE,
		"seed": randf() * 6.0,
		"ring": ring,
		"mark": mark,
		"bar": bar,
		"bar_fill": bar_fill,
	}
	_enemies.append(e)
	_update_enemy_hpbar(e)
	if hud != null:
		hud.set_enemy_count(_alive_count())


func _flat_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _update_enemy_hpbar(e: Dictionary) -> void:
	var fill: MeshInstance3D = e.bar_fill
	var ratio := clampf(float(e.hp) / float(e.max_hp), 0.0, 1.0)
	fill.scale.x = maxf(ratio, 0.001)
	fill.position.x = -0.34 * (1.0 - ratio)


func _hide_enemy_decor(e: Dictionary) -> void:
	if e.ring != null:
		e.ring.visible = false
	if e.mark != null:
		e.mark.visible = false
	if e.bar != null:
		e.bar.visible = false


func _clear_enemies() -> void:
	for e in _enemies:
		if e.node != null and is_instance_valid(e.node):
			e.node.queue_free()
	_enemies.clear()


func _update_enemy(e: Dictionary, delta: float) -> void:
	if not e.alive:
		return
	var node: Node3D = e.node
	if node == null or not is_instance_valid(node):
		return
	var base_scale: Vector3 = e.base_scale
	match str(e.state):
		"chase":
			e.cd = maxf(0.0, float(e.cd) - delta)
			var tp := _nearest_party_target(node.position)
			var to: Vector3 = tp.pos - node.position
			to.y = 0.0
			var d := to.length()
			if d < ENEMY_RANGE and float(e.cd) <= 0.0:
				e.state = "telegraph"
				e.t = ENEMY_TELEGRAPH
				e.dir = to / d if d > 0.01 else _forward(0.0)
				e.ring.visible = true
				e.mark.visible = true
				_sfx("ui_tick.ogg", -11.0, 1.5)
			else:
				if d > 0.85:
					var step := ENEMY_SPEED * delta
					node.position += to / maxf(d, 0.001) * step
					_clamp_enemy(node)
					node.rotation.y = lerp_angle(node.rotation.y, atan2(to.x, to.z), clampf(delta * 8.0, 0.0, 1.0))
					node.position.y = absf(sin(_t * 9.0 + float(e.seed))) * 0.06
				node.scale = node.scale.lerp(base_scale, clampf(delta * 10.0, 0.0, 1.0))
		"telegraph":
			e.t = float(e.t) - delta
			var p := 1.0 - clampf(float(e.t) / ENEMY_TELEGRAPH, 0.0, 1.0)
			var s := 1.0 + 0.26 * p + 0.05 * sin(_t * 42.0 + float(e.seed))
			node.scale = base_scale * s
			if e.ring != null:
				e.ring.scale = Vector3(1.0 - 0.35 * p, 1.0, 1.0 - 0.35 * p)
			if float(e.t) <= 0.0:
				e.state = "strike"
				e.t = 0.20
				e.ring.visible = false
				e.mark.visible = false
				_sfx("knife_slice_1.ogg", -13.0, 0.75)
				_enemy_strike_check(e)
		"strike":
			e.t = float(e.t) - delta
			node.position += e.dir * 4.2 * delta
			_clamp_enemy(node)
			if float(e.t) <= 0.0:
				e.state = "recover"
				e.t = 0.42
		"recover":
			e.t = float(e.t) - delta
			node.scale = node.scale.lerp(base_scale, clampf(delta * 8.0, 0.0, 1.0))
			if float(e.t) <= 0.0:
				e.state = "chase"
				e.cd = ENEMY_COOLDOWN
		"stagger":
			e.t = float(e.t) - delta
			var k := clampf(float(e.t) / PARRY_STAGGER, 0.0, 1.0)
			node.rotation.z = sin(_t * 36.0) * 0.2 * k
			node.scale = base_scale * (1.0 + 0.08 * k)
			if float(e.t) <= 0.0:
				node.rotation.z = 0.0
				node.scale = base_scale
				e.state = "chase"
				e.cd = 0.7


func _clamp_enemy(node: Node3D) -> void:
	node.position.x = clampf(node.position.x, bounds.position.x + 0.5, bounds.position.x + bounds.size.x - 0.5)
	node.position.z = clampf(node.position.z, bounds.position.y + 0.5, bounds.position.y + bounds.size.y - 0.5)


func _enemy_strike_check(e: Dictionary) -> void:
	var node: Node3D = e.node
	var tp := _nearest_party_target(node.position)
	var to: Vector3 = tp.pos - node.position
	to.y = 0.0
	var d := to.length()
	if d > ENEMY_RANGE + 0.45:
		return
	if str(tp.kind) == "player":
		# 玩家处于震刀窗口 → 弹反成功
		if _parry_t > 0.0:
			_parry_success(e)
			return
		_damage_player(ENEMY_ATK, e.dir)
	else:
		var tm: TeammateAI = tp.tm as TeammateAI
		if tm != null and tm.alive:
			tm.take_damage(ENEMY_ATK)
			_spawn_ring_flash(tm.position, Color(1.0, 0.42, 0.36, 0.65), 0.6, 0.2)
			_sfx("hit_heavy.ogg", -12.0, 1.15)
			_update_party_hud()


func _parry_success(e: Dictionary) -> void:
	_parry_t = -1.0
	var node: Node3D = e.node
	e.state = "stagger"
	e.t = PARRY_STAGGER
	e.ring.visible = false
	e.mark.visible = false
	_spawn_ring_flash(player.position, Color(1.0, 0.88, 0.4, 0.7), 1.5, 0.32)
	_spawn_ring_flash(node.position, Color(1.0, 0.9, 0.5, 0.7), 0.9, 0.28)
	if cam != null:
		cam.add_shake(0.2, 11.0)
	_sfx("hit_metal.ogg", -4.0, 1.05)
	if hud != null:
		hud.toast(_tr("combat.toast.parry"), Color(1.0, 0.9, 0.45))
	_parried_once = true
	_damage_enemy(e, PARRY_COUNTER, e.dir)
	# 若这一下把敌人打死了，_damage_enemy → _check_step_progress 会推进；否则手动检查一次
	_check_step_progress()


# ---------------------------------------------------------------- 锁定 / 队友 / 每帧

func _update_lock() -> void:
	if player == null:
		_set_lock_target({})
		return
	var rng := maxf(6.0, w_range)
	var e := _nearest_enemy(rng)
	_set_lock_target(e)


func _set_lock_target(e: Dictionary) -> void:
	_lock_target = e
	if _lock_ring != null:
		if e.is_empty():
			_lock_ring.visible = false
		else:
			var node: Node3D = e.node
			if node != null and is_instance_valid(node):
				_lock_ring.visible = true
				_lock_ring.position = Vector3(node.position.x, 0.045, node.position.z)
	if hud != null:
		if e.is_empty():
			hud.clear_target()
		else:
			hud.set_target(_tr("mon.mirror_shard.name"), int(ceil(float(e.hp))), int(e.max_hp))


func _update_teammates(delta: float) -> void:
	if player == null:
		return
	for i in _teammates.size():
		var tm: TeammateAI = _teammates[i] as TeammateAI
		if tm == null or not tm.alive:
			continue
		tm.attack_cd = maxf(0.0, tm.attack_cd - delta)
		var tgt := _nearest_enemy_to(tm.position, 9.0)
		if not tgt.is_empty():
			var tn: Node3D = tgt.node
			if tn == null or not is_instance_valid(tn):
				continue
			var to := tn.position - tm.position
			to.y = 0.0
			var d := to.length()
			if d > tm.attack_range:
				tm.position += to / maxf(d, 0.001) * tm.move_speed * delta
				tm.position.x = clampf(tm.position.x, bounds.position.x + 0.5, bounds.position.x + bounds.size.x - 0.5)
				tm.position.z = clampf(tm.position.z, bounds.position.y + 0.5, bounds.position.y + bounds.size.y - 0.5)
				tm.face_yaw(atan2(to.x, to.z), delta)
				tm.set_moving(true)
			else:
				tm.set_moving(false)
				tm.face_yaw(atan2(to.x, to.z), delta, 12.0)
				if tm.attack_cd <= 0.0:
					tm.attack_cd = tm.attack_interval
					if tm.rig != null:
						tm.rig.play_attack(0, 0.30)
					var gs := get_node_or_null("/root/GameState")
					var rank := 1
					if gs != null:
						rank = int(gs.aff_rank(tm.member_id))
					var dmg := 10.0 + float(rank) * 2.0
					if str(tgt.state) == "stagger":
						dmg *= 1.3
					_damage_enemy(tgt, dmg, to / maxf(d, 0.001))
		else:
			var goal := player.position + Vector3(-1.25 + 2.5 * float(i), 0.0, 1.05)
			var to2 := goal - tm.position
			to2.y = 0.0
			var d2 := to2.length()
			if d2 > 0.4:
				tm.position += to2 / d2 * minf(tm.move_speed * delta, d2)
				tm.face_yaw(atan2(to2.x, to2.z), delta)
				tm.set_moving(true)
			else:
				tm.set_moving(false)


func _process(delta: float) -> void:
	_t += delta
	if not active:
		return
	if player == null or player.rig == null:
		return
	_attack_cd = maxf(0.0, _attack_cd - delta)
	_parry_cd = maxf(0.0, _parry_cd - delta)
	if _parry_t > 0.0:
		_parry_t -= delta
		if _parry_t <= 0.0:
			_parry_t = -1.0
	if _attack_t >= 0.0:
		_attack_t += delta
		if not _attack_hit_done and _attack_t >= w_hit_t0:
			_attack_hit_done = true
			if w_type == "ranged":
				_do_shoot_hit()
			else:
				_do_player_hit()
		if _attack_t >= w_dur:
			_attack_t = -1.0
			if player != null:
				player.locked = false
	if auto:
		_auto_step(delta)
	# 移动距离统计（教学步骤 0）
	if mode == "tutorial" and _step == 0 and player != null:
		var last_pos: Vector3 = player.get_meta("_last_pos", player.position)
		_move_dist += last_pos.distance_to(player.position)
		player.set_meta("_last_pos", player.position)
		if _move_dist > 2.0:
			_enter_step(1)
	_update_lock()
	_update_teammates(delta)
	for e in _enemies:
		_update_enemy(e, delta)


func _auto_step(_delta: float) -> void:
	_auto_t += _delta
	if joystick == null or player == null:
		return
	if mode == "tutorial" and _step == 0:
		joystick.value = Vector2(sin(_auto_t * 2.8), cos(_auto_t * 1.9) * 0.6)
		return
	var e := _nearest_enemy()
	if e.is_empty():
		joystick.value = Vector2.ZERO
		return
	var node: Node3D = e.node
	var to := node.position - player.position
	to.y = 0.0
	var d := to.length()
	var keep_dist := 4.0 if w_type == "ranged" else 1.45
	if d > keep_dist:
		joystick.value = Vector2(to.x, to.z).normalized()
		return
	joystick.value = Vector2.ZERO
	if mode == "tutorial" and _step == 2 and not _parried_once:
		if str(e.state) == "telegraph" and float(e.t) < 0.26 and d <= ENEMY_RANGE + 0.4:
			try_parry()
	else:
		if str(e.state) == "stagger" or _attack_cd <= 0.0:
			try_attack()


# ---------------------------------------------------------------- 特效

func _spawn_slash_arc(pos: Vector3, yaw: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 10
	var r0 := 0.45
	var r1 := w_range
	for i in segs:
		var a0 := -w_half_angle + 2.0 * w_half_angle * float(i) / float(segs)
		var a1 := -w_half_angle + 2.0 * w_half_angle * float(i + 1) / float(segs)
		var d0 := Vector3(sin(a0), 0.0, cos(a0))
		var d1 := Vector3(sin(a1), 0.0, cos(a1))
		var p00 := d0 * r0
		var p01 := d0 * r1
		var p10 := d1 * r0
		var p11 := d1 * r1
		for v in [p00, p01, p11, p00, p11, p10]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.92, 1.0, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = Color(0.6, 0.9, 1.0)
	mat.emission_energy_multiplier = 1.4
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.position = Vector3(pos.x, 0.07, pos.z)
	mi.rotation.y = yaw
	add_child(mi)
	mi.scale = Vector3(0.75, 1.0, 0.75)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(1.05, 1.0, 1.05), 0.2)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(mi):
			mi.queue_free())


func _spawn_muzzle_flash(pos: Vector3, yaw: float) -> void:
	var fwd := _forward(yaw)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.14, 0.14, 0.5)
	mi.mesh = bm
	var mat := _flat_mat(Color(1.0, 0.86, 0.45, 0.9))
	mi.material_override = mat
	mi.position = Vector3(pos.x + fwd.x * 0.55, 0.95, pos.z + fwd.z * 0.55)
	mi.rotation.y = yaw
	add_child(mi)
	var tw := create_tween()
	tw.tween_property(mi, "scale", Vector3(0.1, 0.1, 0.1), 0.1)
	tw.tween_callback(func() -> void:
		if is_instance_valid(mi):
			mi.queue_free())


func _spawn_tracer(from: Vector3, to: Vector3) -> void:
	var d := to - from
	var length := d.length()
	if length < 0.05:
		return
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.06, 0.06, length)
	mi.mesh = bm
	var mat := _flat_mat(Color(1.0, 0.9, 0.55, 0.85))
	mi.material_override = mat
	mi.position = (from + to) * 0.5
	mi.look_at_from_position((from + to) * 0.5, to, Vector3.UP)
	add_child(mi)
	var tw := create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.14)
	tw.tween_callback(func() -> void:
		if is_instance_valid(mi):
			mi.queue_free())


func _spawn_ring_flash(pos: Vector3, color: Color, radius: float, dur: float) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 0.03
	mi.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = Color(color.r, color.g, color.b)
	mat.emission_energy_multiplier = 1.2
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.position = Vector3(pos.x, 0.09, pos.z)
	mi.scale = Vector3(0.5, 1.0, 0.5)
	add_child(mi)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(1.25, 1.0, 1.25), dur)
	tw.tween_property(mat, "albedo_color:a", 0.0, dur)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(mi):
			mi.queue_free())


func _spawn_shard_burst(pos: Vector3) -> void:
	var burst := Node3D.new()
	burst.position = Vector3(pos.x, 0.5, pos.z)
	add_child(burst)
	var mat := _flat_mat(Color(0.72, 0.88, 1.0, 0.95))
	for i in 6:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.12, 0.12, 0.05)
		mi.mesh = bm
		mi.material_override = mat
		var ang := TAU * float(i) / 6.0
		mi.position = Vector3(cos(ang), 0.2 + 0.1 * float(i % 2), sin(ang)) * 0.15
		mi.rotation = Vector3(ang, ang * 1.7, 0.4)
		burst.add_child(mi)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(burst, "scale", Vector3(2.6, 2.2, 2.6), 0.34)
	tw.tween_property(burst, "position:y", 1.2, 0.34)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(burst):
			burst.queue_free())
