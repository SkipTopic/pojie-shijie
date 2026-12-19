class_name BattleSystem
extends Node
## 回合制战斗（P3 简化版，移动端友好）：
##  - 玩家指令：攻击 / 裂镜·斩 / 镜旋 / 防御 / 创可贴
##  - 弱点命中 → 伤害 ×1.6 并获得一次追击（1 More）
##  - 同伴自动行动（优先打自己能克制的敌人）；敌人随机攻击我方
##  - 信号：log_line / updated / finished(result: "win" | "lose")

signal log_line(text: String)
signal updated
signal finished(result: String)

const WEAK_MULT := 1.6
const GUARD_MULT := 0.5

var data: Dictionary = {}
var enc: Dictionary = {}
var party: Array = []
var enemies: Array = []
var items: Dictionary = {"patch": 0}
var target_idx := 0
var busy := false
var over := false
var turn_no := 1
var auto := false   # 自动战斗（--flow 回归 / 调试用）


func _process(_delta: float) -> void:
	if not auto or busy or over or party.is_empty():
		return
	if not bool(party[0].alive):
		return
	var act := "attack"
	if can_use("skill_slash"):
		act = "skill_slash"
	elif can_use("item_patch") and float(party[0].hp) / float(maxi(1, int(party[0].max_hp))) < 0.4:
		act = "item_patch"
	elif can_use("skill_spin") and enemies.size() > 1:
		act = "skill_spin"
	player_action(act)


func start(p_enc: Dictionary, p_data: Dictionary, nodes: Dictionary) -> void:
	data = p_data
	enc = p_enc
	party.clear()
	enemies.clear()
	items.clear()
	busy = false
	over = false
	turn_no = 1
	target_idx = 0

	var pd: Dictionary = data.get("player", {})
	party.append({
		"id": str(pd.get("id", "lin_zhou")), "name": str(pd.get("name", "林昼")),
		"hp": int(pd.get("hp", 80)), "max_hp": int(pd.get("hp", 80)),
		"sp": int(pd.get("sp", 30)), "max_sp": int(pd.get("sp", 30)),
		"atk": int(pd.get("atk", 14)), "element": "斩", "is_player": true,
		"alive": true, "guarding": false, "node": nodes.get("player"),
	})
	var allies_data: Dictionary = data.get("allies", {})
	var ally_nodes: Dictionary = nodes.get("allies", {})
	for aid in enc.get("allies", []):
		var ad: Dictionary = allies_data.get(aid, {})
		if ad.is_empty():
			continue
		var sk: Dictionary = ad.get("skill", {})
		party.append({
			"id": str(aid), "name": str(ad.get("name", str(aid))),
			"hp": int(ad.get("hp", 60)), "max_hp": int(ad.get("hp", 60)),
			"sp": 0, "max_sp": 0,
			"atk": int(ad.get("atk", 10)), "element": str(ad.get("element", "斩")),
			"skill_name": str(sk.get("name", "攻击")), "skill_power": float(sk.get("power", 1.5)),
			"skill_element": str(sk.get("element", ad.get("element", "斩"))),
			"is_player": false, "alive": true, "guarding": false,
			"node": ally_nodes.get(aid),
		})
	var itd: Dictionary = data.get("items", {})
	for k in itd.keys():
		items[str(k)] = int(itd[k].get("count", 0))

	var enemy_nodes: Array = nodes.get("enemies", [])
	var idx := 0
	for ed in enc.get("enemies", []):
		enemies.append({
			"id": str(ed.get("id", "mirror_shard")), "name": str(ed.get("name", "敌人")),
			"hp": int(ed.get("hp", 20)), "max_hp": int(ed.get("hp", 20)),
			"atk": int(ed.get("atk", 6)), "weak": str(ed.get("weak", "")),
			"alive": true, "node": enemy_nodes[idx] if idx < enemy_nodes.size() else null,
		})
		idx += 1


# ---------------------------------------------------------------- 查询（UI 用）

func player() -> Dictionary:
	return party[0]


func skills() -> Array:
	return data.get("skills", [])


func skill_def(action: String) -> Dictionary:
	for s in skills():
		if str(s.get("id", "")) == action:
			return s
	return {}


func can_use(action: String) -> bool:
	var p: Dictionary = party[0]
	if not p.alive:
		return false
	match action:
		"attack", "guard":
			return true
		"skill_slash", "skill_spin":
			return int(p.sp) >= int(skill_def(action).get("cost", 0))
		"item_patch":
			return int(items.get("patch", 0)) > 0 and int(p.hp) < int(p.max_hp)
	return false


func set_target(i: int) -> void:
	if i >= 0 and i < enemies.size() and enemies[i].alive:
		target_idx = i
		updated.emit()


func target_enemy() -> Dictionary:
	if target_idx >= 0 and target_idx < enemies.size() and enemies[target_idx].alive:
		return enemies[target_idx]
	for e in enemies:
		if e.alive:
			return e
	return {}


func _ensure_target() -> void:
	if target_idx < 0 or target_idx >= enemies.size() or not enemies[target_idx].alive:
		for i in enemies.size():
			if enemies[i].alive:
				target_idx = i
				break


func _target_index_of(e: Dictionary) -> int:
	for i in enemies.size():
		if enemies[i] == e:
			return i
	return 0


# ---------------------------------------------------------------- 玩家行动

func player_action(action: String) -> void:
	if busy or over or not can_use(action):
		return
	busy = true
	var p: Dictionary = party[0]
	var sd := skill_def(action)
	var extra := false

	if action == "guard":
		p.guarding = true
		log_line.emit("%s 摆出防御姿态。" % p.name)
		updated.emit()
		await _wait(0.5)
	elif action == "item_patch":
		items["patch"] = int(items.get("patch", 0)) - 1
		var heal := int(data.get("items", {}).get("patch", {}).get("heal", 35))
		var before: int = int(p.hp)
		p.hp = mini(int(p.max_hp), before + heal)
		log_line.emit("%s 贴上创可贴，恢复 %d HP。" % [p.name, int(p.hp) - before])
		updated.emit()
		await _wait(0.5)
	elif action == "skill_spin":
		p.sp = int(p.sp) - int(sd.get("cost", 10))
		log_line.emit("%s 使出「%s」！" % [p.name, str(sd.get("name", "镜旋"))])
		await _lunge(p, Vector3(0.0, 0.0, -1.2))
		for e in enemies:
			if e.alive and not over:
				var w: bool = await _deal(p, e, float(sd.get("power", 1.15)), str(sd.get("element", "斩")))
				extra = extra or w
		_ensure_target()
	else:
		var e2 := target_enemy()
		if e2.is_empty():
			busy = false
			return
		if action == "attack":
			log_line.emit("%s 挥刀攻击！" % p.name)
		else:
			p.sp = int(p.sp) - int(sd.get("cost", 0))
			log_line.emit("%s 使出「%s」！" % [p.name, str(sd.get("name", ""))])
		await _lunge(p, _node_pos(e2.get("node"), Vector3(0.0, 0.0, -1.2)))
		var weak: bool = await _deal(p, e2, float(sd.get("power", 1.0)), str(sd.get("element", "斩")))
		extra = weak
		_ensure_target()

	if await _check_end():
		return
	if extra:
		log_line.emit("弱点命中 —— 追击机会！")
		updated.emit()
		await _wait(0.35)
		busy = false
		return

	# 同伴自动行动
	for a in party:
		if not a.is_player and a.alive and not over:
			await _ally_act(a)
	if await _check_end():
		return
	# 敌方行动
	for e in enemies:
		if e.alive and not over:
			await _enemy_act(e)
	if await _check_end():
		return

	for q in party:
		q.guarding = false
	turn_no += 1
	busy = false
	log_line.emit("—— 第 %d 回合 · 你的行动 ——" % turn_no)
	updated.emit()


func _ally_act(a: Dictionary) -> void:
	var target: Dictionary = {}
	for e in enemies:
		if e.alive and str(e.get("weak", "")) == str(a.get("skill_element", "")):
			target = e
			break
	if target.is_empty():
		target = target_enemy()
	if target.is_empty():
		return
	log_line.emit("%s 挥出「%s」！" % [a.name, str(a.get("skill_name", "攻击"))])
	updated.emit()
	await _lunge(a, _node_pos(target.get("node"), Vector3(0.0, 0.0, -1.2)))
	await _deal(a, target, float(a.get("skill_power", 1.5)), str(a.get("skill_element", "斩")))
	_ensure_target()


func _enemy_act(e: Dictionary) -> void:
	var alive_party: Array = []
	for p in party:
		if p.alive:
			alive_party.append(p)
	if alive_party.is_empty():
		return
	var target: Dictionary = alive_party[randi() % alive_party.size()]
	if randf() < 0.55:
		target = party[0]  # 稍微更倾向攻击玩家
	log_line.emit("%s 发起攻击！" % e.name)
	updated.emit()
	await _lunge(e, _node_pos(target.get("node"), Vector3.ZERO))
	var dmg := int(round(float(e.atk) * randf_range(0.85, 1.15) * (GUARD_MULT if target.guarding else 1.0)))
	dmg = maxi(1, dmg)
	target.hp = maxi(0, int(target.hp) - dmg)
	log_line.emit("%s 受到 %d 点伤害%s" % [target.name, dmg, "（防御减半）" if target.guarding else ""])
	_anim_hit(target.get("node"), false)
	updated.emit()
	await _wait(0.45)
	if int(target.hp) <= 0 and target.alive:
		target.alive = false
		if target.is_player:
			_anim_hit(target.get("node"), true)
		else:
			_anim_die(target.get("node"))
		log_line.emit("%s 倒下了！" % target.name)
		updated.emit()
		await _wait(0.3)


func _deal(attacker: Dictionary, enemy: Dictionary, power: float, element: String) -> bool:
	var weak := str(enemy.get("weak", "")) != "" and str(enemy.get("weak", "")) == element
	var mult := WEAK_MULT if weak else 1.0
	var dmg := maxi(1, int(round(float(attacker.atk) * power * mult * randf_range(0.9, 1.1))))
	enemy.hp = maxi(0, int(enemy.hp) - dmg)
	log_line.emit("%s 对 %s 造成 %d 点伤害%s" % [attacker.name, enemy.name, dmg, "（弱点！）" if weak else ""])
	_anim_hit(enemy.get("node"), weak)
	updated.emit()
	await _wait(0.42)
	if int(enemy.hp) <= 0 and enemy.alive:
		enemy.alive = false
		_anim_die(enemy.get("node"))
		log_line.emit("%s 被击碎了！" % enemy.name)
		updated.emit()
		await _wait(0.35)
	return weak


func _check_end() -> bool:
	if over:
		return true
	if not party[0].alive:
		over = true
		log_line.emit("……视野被黑暗吞没。")
		updated.emit()
		await _wait(0.7)
		finished.emit("lose")
		return true
	for e in enemies:
		if e.alive:
			return false
	over = true
	log_line.emit("战斗胜利！")
	updated.emit()
	await _wait(0.8)
	finished.emit("win")
	return true


# ---------------------------------------------------------------- 演出小工具

func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _node_pos(node: Variant, fallback: Vector3) -> Vector3:
	if node != null and is_instance_valid(node) and node is Node3D:
		return (node as Node3D).position
	return fallback


func _lunge(actor: Dictionary, target_pos: Vector3) -> void:
	var node: Variant = actor.get("node")
	if node == null or not is_instance_valid(node) or not (node is Node3D):
		await _wait(0.2)
		return
	var n: Node3D = node
	var base := n.position
	var dir := target_pos - base
	dir.y = 0.0
	if dir.length() < 0.05:
		await _wait(0.2)
		return
	var to := base + dir.normalized() * minf(0.7, dir.length() * 0.35)
	var tw := create_tween()
	tw.tween_property(n, "position", to, 0.12)
	tw.tween_property(n, "position", base, 0.16)
	await _wait(0.26)


func _anim_hit(node: Variant, strong: bool) -> void:
	if node == null or not is_instance_valid(node) or not (node is Node3D):
		return
	var n: Node3D = node
	var base := n.scale
	var k := 0.76 if strong else 0.9
	var tw := create_tween()
	tw.tween_property(n, "scale", base * k, 0.07)
	tw.tween_property(n, "scale", base, 0.12)


func _anim_die(node: Variant) -> void:
	if node == null or not is_instance_valid(node) or not (node is Node3D):
		return
	var n: Node3D = node
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(n, "scale", Vector3(0.05, 0.05, 0.05), 0.28)
	tw.tween_property(n, "position:y", n.position.y - 0.4, 0.28)
