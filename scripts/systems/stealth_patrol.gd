class_name StealthPatrol
extends Node3D
## 凌晨潜入的巡逻父母（怪物）：沿固定路线来回走，带视野扇形；被看见/靠太近 → 警觉条 +1
## 数值：视野 2.1m / 半角 46° / 盯住 0.45s 触发一次（冷却 2.0s）；距离 < 0.8m 立即触发

const SeasonOutfit := preload("res://scripts/systems/season_outfit.gd")

signal spotted

var rig: CharacterRig = null
var waypoints: Array = []
var speed := 0.85
var view_dist := 2.1
var half_angle := deg_to_rad(46.0)
var player: Node3D = null
var stealth: StealthGame = null
var active := true
var detect_grace := 1.2
var _wp := 0
var _wait := 0.0
var _seen := 0.0
var _cooldown := 0.0
var _cone_mat: StandardMaterial3D = null
var _cone: MeshInstance3D = null
var _t := 0.0


func setup(id: String, model_id: String, start_pos: Vector3, p_waypoints: Array, p_player: Node3D, p_stealth: StealthGame, yaw_deg := 0.0, p_speed := 0.85) -> void:
	name = "NightPatrol_" + id
	position = start_pos
	waypoints = p_waypoints.duplicate()
	speed = p_speed
	player = p_player
	stealth = p_stealth
	rotation.y = deg_to_rad(yaw_deg)
	rig = CharacterRig.new()
	rig.name = "Rig"
	add_child(rig)
	var ps: PackedScene = load("res://assets/models/characters/" + SeasonOutfit.resolve_model_id(model_id) + ".glb")
	var inst: Node3D = ps.instantiate() if ps != null else Node3D.new()
	rig.setup(inst)
	rig.move_speed = 0.55
	_build_cone()


func _build_cone() -> void:
	var mesh := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 10
	var r0 := 0.25
	var r1 := view_dist
	for i in segs:
		var a0 := -half_angle + (2.0 * half_angle) * float(i) / float(segs)
		var a1 := -half_angle + (2.0 * half_angle) * float(i + 1) / float(segs)
		var p0 := Vector3(sin(a0) * r0, 0.0, cos(a0) * r0)
		var p1 := Vector3(sin(a1) * r0, 0.0, cos(a1) * r0)
		var q0 := Vector3(sin(a0) * r1, 0.0, cos(a0) * r1)
		var q1 := Vector3(sin(a1) * r1, 0.0, cos(a1) * r1)
		st.add_vertex(p0)
		st.add_vertex(q0)
		st.add_vertex(q1)
		st.add_vertex(p0)
		st.add_vertex(q1)
		st.add_vertex(p1)
	mesh = st.commit()
	_cone_mat = StandardMaterial3D.new()
	_cone_mat.albedo_color = Color(1.0, 0.82, 0.35, 0.20)
	_cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cone = MeshInstance3D.new()
	_cone.name = "VisionCone"
	_cone.mesh = mesh
	_cone.material_override = _cone_mat
	_cone.position = Vector3(0.0, 0.035, 0.0)
	add_child(_cone)


func stop() -> void:
	active = false
	if rig != null:
		rig.moving = false
	if _cone_mat != null:
		_cone_mat.albedo_color = Color(1.0, 0.82, 0.35, 0.08)


func _process(delta: float) -> void:
	if not active or rig == null:
		return
	_t += delta
	if _cooldown > 0.0:
		_cooldown -= delta
	if detect_grace > 0.0:
		detect_grace -= delta
	# 沿路点巡逻
	if _wait > 0.0:
		_wait -= delta
		rig.moving = false
	else:
		var target := Vector3(position.x, 0.0, position.z)
		if not waypoints.is_empty():
			target = waypoints[_wp % waypoints.size()]
		var d := target - position
		d.y = 0.0
		var dist := d.length()
		if dist < 0.14:
			_wp += 1
			_wait = 1.0
			rig.moving = false
		else:
			var dir := d / dist
			var step := minf(speed * delta, dist)
			position += dir * step
			var yaw := atan2(dir.x, dir.z)
			rotation.y = lerp_angle(rotation.y, yaw, clampf(delta * 4.0, 0.0, 1.0))
			rig.moving = true
			rig.move_speed = 0.55
	# 视野检测
	var seeing := false
	if player != null and is_instance_valid(player) and stealth != null and stealth.active and detect_grace <= 0.0:
		var to := Vector3(player.position.x - position.x, 0.0, player.position.z - position.z)
		var pd := to.length()
		if pd > 0.05:
			var fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
			var ang := acos(clampf(fwd.dot(to / pd), -1.0, 1.0))
			if pd < 0.8 or (pd < view_dist and ang <= half_angle):
				seeing = true
		if seeing:
			_seen += delta
		else:
			_seen = maxf(0.0, _seen - delta * 2.0)
		if _cooldown <= 0.0 and (_seen >= 0.45 or (pd < 0.8 and _seen >= 0.12)):
			_seen = 0.0
			_cooldown = 2.0
			stealth.add_alert(1)
			spotted.emit()
	if _cone_mat != null:
		var a := 0.20 + 0.06 * sin(_t * 3.0)
		if seeing:
			_cone_mat.albedo_color = Color(1.0, 0.38, 0.26, 0.34)
		else:
			_cone_mat.albedo_color = Color(1.0, 0.82, 0.35, a)
