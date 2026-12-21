class_name SchoolZoneStage
extends StageBase
## 临江二中 1 楼分区场景（一个分区 = 一个 .tscn，共 8 个分区 + 中间花园）
## 按作者手绘平面图 1:1 还原：走廊 / 教室（每间前后两扇门）/ 男女厕所 / 教师办公室 / 楼梯 / 社团部门 / 出口箭头
## 运行期数据（exit 出口、door 门、spawn 出生点）由 main 读取处理；几何/灯光/标签烘焙进场景
## 坐标约定：x 向东（屏幕右）、z 向南（屏幕下）；1 单位 = 1 米

@export var zone := "southmost"   # southmost / south / mid / office / north / east_upper / east_lower / clubs / garden

const WALL_H := 1.05
const WALL_T := 0.16

const C_CORRIDOR := Color(0.56, 0.59, 0.64)
const C_ROOM_FLOOR := Color(0.52, 0.45, 0.36)
const C_OFFICE_FLOOR := Color(0.48, 0.44, 0.38)
const C_CLUB_FLOOR := Color(0.47, 0.43, 0.38)
const C_TOILET_FLOOR := Color(0.5, 0.56, 0.6)
const C_WALL := Color(0.86, 0.82, 0.73)
const C_WALL_OUT := Color(0.74, 0.7, 0.62)
const C_CAP := Color(0.36, 0.31, 0.26)
const C_BASE := Color(0.12, 0.11, 0.11)
const C_DOOR := Color(0.44, 0.3, 0.19)
const C_FRAME := Color(0.3, 0.21, 0.14)
const C_DESK := Color(0.72, 0.58, 0.4)
const C_DESK_BOX := Color(0.6, 0.47, 0.32)
const C_CHAIR := Color(0.54, 0.42, 0.3)
const C_METAL := Color(0.32, 0.34, 0.38)
const C_ARROW := Color(0.98, 0.82, 0.36)
const C_MAT := Color(0.2, 0.34, 0.4)
const C_TREE := Color(0.2, 0.42, 0.28)
const C_TRUNK := Color(0.42, 0.3, 0.2)
const C_GRASS := Color(0.24, 0.38, 0.25)
const C_PATH := Color(0.56, 0.55, 0.52)

var exits: Array = []          # [{id, to, spawn, rect: Rect2(x, z, w, d)}]
var doors: Array = []          # [{kind, pos: Vector3, axis, locked, no, side, name, prompt_key, radius}]
var spawn_points: Dictionary = {}   # id -> {pos: Vector3, yaw: float}
var _data_only := false
var _furn: SurfaceTool = null


func _ready() -> void:
	if baked:
		bind_baked()
		return
	player_model = "res://assets/models/characters/lin_zhou.glb"
	bgm = "bgm_town.mp3"
	cam_offset = Vector3(0.0, 13.6, 6.8)
	cam_look_offset = Vector3(0.0, 0.7, -1.0)
	add_env(Color(0.06, 0.07, 0.1), Color(1.0, 0.95, 0.86), 0.62)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, 62.0, 0.0)
	sun.light_energy = 0.4
	sun.light_color = Color(1.0, 0.95, 0.84)
	add_child(sun)
	_furn = SurfaceTool.new()
	_furn.begin(Mesh.PRIMITIVE_TRIANGLES)
	_build_zone()
	_commit_furn()


## 烘焙场景加载后：只重建运行期数据（出口/门/出生点），不再生成几何
func bind_baked() -> void:
	super.bind_baked()
	_data_only = true
	exits.clear()
	doors.clear()
	spawn_points.clear()
	_build_zone()
	_data_only = false


func _build_zone() -> void:
	match zone:
		"southmost":
			_build_southmost()
		"south":
			_build_south()
		"mid":
			_build_mid()
		"office":
			_build_office()
		"north":
			_build_north()
		"east_upper":
			_build_east_upper()
		"east_lower":
			_build_east_lower()
		"clubs":
			_build_clubs()
		_:
			_build_garden()


## 出生点：返回 {pos: Vector3, yaw: float}（找不到时回落到场景默认出生点）
func spawn_pos(id: String) -> Dictionary:
	if spawn_points.has(id):
		return spawn_points[id]
	if spawn_points.has("default"):
		return spawn_points["default"]
	return {"pos": spawn_point, "yaw": spawn_yaw}


func zone_title() -> String:
	match zone:
		"southmost":
			return "1楼最南部"
		"south":
			return "1楼南部"
		"mid":
			return "1楼中部"
		"office":
			return "1楼教室办公室区域"
		"north":
			return "1楼北部"
		"east_upper":
			return "1楼东部上"
		"east_lower":
			return "1楼东下"
		"clubs":
			return "学校社团部门"
		_:
			return "中间花园"


# ================================================================ 通用搭建工具（_data_only 时只登记数据）

func _box(pos: Vector3, size: Vector3, color: Color, emission := 0.0) -> void:
	if _data_only:
		return
	add_box(pos, size, color, emission)


func _plane(pos: Vector3, size: Vector2, color: Color) -> void:
	if _data_only:
		return
	add_plane(pos, size, color)


func _solid(pos: Vector3, size: Vector3, color: Color) -> void:
	if _data_only:
		return
	add_solid_box(pos, size, color)


func _label(pos: Vector3, text: String, fsize := 44, color := Color(0.96, 0.97, 1.0), pixel := 0.011) -> void:
	if _data_only:
		return
	add_label(pos, text, fsize, color, pixel, true)


func _light(pos: Vector3, color := Color(1.0, 0.94, 0.84), energy := 0.85, light_range := 11.0) -> void:
	if _data_only:
		return
	add_omni(pos, color, energy, light_range)


## 矮剖切墙：沿 x 方向（东西走向，位于 z 处，跨 x0..x1）
func _wx(z: float, x0: float, x1: float, color := C_WALL) -> void:
	if _data_only or x1 - x0 < 0.05:
		return
	add_solid_box(Vector3((x0 + x1) * 0.5, WALL_H * 0.5, z), Vector3(x1 - x0, WALL_H, WALL_T), color)
	add_box(Vector3((x0 + x1) * 0.5, WALL_H + 0.03, z), Vector3(x1 - x0, 0.06, WALL_T + 0.08), C_CAP)


## 矮剖切墙：沿 z 方向（南北走向，位于 x 处，跨 z0..z1）
func _wz(x: float, z0: float, z1: float, color := C_WALL) -> void:
	if _data_only or z1 - z0 < 0.05:
		return
	add_solid_box(Vector3(x, WALL_H * 0.5, (z0 + z1) * 0.5), Vector3(WALL_T, WALL_H, z1 - z0), color)
	add_box(Vector3(x, WALL_H + 0.03, (z0 + z1) * 0.5), Vector3(WALL_T + 0.08, 0.06, z1 - z0), C_CAP)


func _floor(rect: Rect2, color: Color) -> void:
	if _data_only:
		return
	var c := rect.position + rect.size * 0.5
	add_plane(Vector3(c.x, 0.0, c.y), rect.size, color)


func _slab(rect: Rect2) -> void:
	if _data_only:
		return
	var c := rect.position + rect.size * 0.5
	# 底座顶面略低于地板（-0.01），避免与地板共面产生闪烁条纹
	add_box(Vector3(c.x, -0.085, c.y), Vector3(rect.size.x + 0.6, 0.15, rect.size.y + 0.6), C_BASE)


## 走廊地砖分缝线（along_z=true 时画竖线）
func _tiles(rect: Rect2, step: float, along_z: bool) -> void:
	if _data_only:
		return
	var col := Color(0.42, 0.45, 0.5)
	if along_z:
		var x := rect.position.x + step
		while x < rect.position.x + rect.size.x - 0.15:
			add_plane(Vector3(x, 0.004, rect.position.y + rect.size.y * 0.5), Vector2(0.04, rect.size.y), col)
			x += step
	else:
		var z := rect.position.y + step
		while z < rect.position.y + rect.size.y - 0.15:
			add_plane(Vector3(rect.position.x + rect.size.x * 0.5, 0.004, z), Vector2(rect.size.x, 0.04), col)
			z += step


func _furn_box(center: Vector3, size: Vector3, color: Color) -> void:
	if _data_only or _furn == null:
		return
	_mesh_box(_furn, center, size, color)


func _commit_furn() -> void:
	if _data_only or _furn == null:
		return
	var mesh := _furn.commit()
	var mi := MeshInstance3D.new()
	mi.name = "FurnitureMesh"
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.metallic = 0.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	add_child(mi)


func _mesh_box(st: SurfaceTool, center: Vector3, size: Vector3, color: Color) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var c := center
	var v := [
		Vector3(c.x - hx, c.y - hy, c.z - hz), Vector3(c.x + hx, c.y - hy, c.z - hz),
		Vector3(c.x + hx, c.y - hy, c.z + hz), Vector3(c.x - hx, c.y - hy, c.z + hz),
		Vector3(c.x - hx, c.y + hy, c.z - hz), Vector3(c.x + hx, c.y + hy, c.z - hz),
		Vector3(c.x + hx, c.y + hy, c.z + hz), Vector3(c.x - hx, c.y + hy, c.z + hz),
	]
	var faces := [
		[[0, 1, 2, 3], Vector3(0, -1, 0)],
		[[4, 7, 6, 5], Vector3(0, 1, 0)],
		[[0, 4, 5, 1], Vector3(0, 0, -1)],
		[[3, 2, 6, 7], Vector3(0, 0, 1)],
		[[0, 3, 7, 4], Vector3(-1, 0, 0)],
		[[1, 5, 6, 2], Vector3(1, 0, 0)],
	]
	for f in faces:
		var idx: Array = f[0]
		var n: Vector3 = f[1]
		st.set_normal(n)
		st.set_color(color)
		st.add_vertex(v[idx[0]])
		st.add_vertex(v[idx[1]])
		st.add_vertex(v[idx[2]])
		st.add_vertex(v[idx[0]])
		st.add_vertex(v[idx[2]])
		st.add_vertex(v[idx[3]])


# ---------------------------------------------------------------- 数据 + 视觉：门 / 出口 / 出生点

## 门（登记到 doors，并画出门框、门板、锁/可进标记）
## axis: "z" = 门所在墙沿 z 方向（如教室东墙）；"x" = 墙沿 x 方向（如厕所南墙）
func _door(kind: String, pos: Vector3, axis: String, opts := {}) -> void:
	var d := {"kind": kind, "pos": pos, "axis": axis, "locked": true}
	for k in opts.keys():
		d[k] = opts[k]
	doors.append(d)
	if bool(d.get("no_visual", false)):
		return
	_door_visual(pos, axis, bool(d.locked), str(kind) == "class" and not bool(d.locked))


func _door_visual(pos: Vector3, axis: String, locked: bool, own := false) -> void:
	if _data_only:
		return
	var w := 1.0
	if axis == "z":
		# 墙沿 z：门洞沿 z 展开，厚度沿 x
		_box(Vector3(pos.x, 1.3, pos.z - w * 0.5 - 0.09), Vector3(0.24, 2.6, 0.16), C_FRAME)
		_box(Vector3(pos.x, 1.3, pos.z + w * 0.5 + 0.09), Vector3(0.24, 2.6, 0.16), C_FRAME)
		_box(Vector3(pos.x, 2.52, pos.z), Vector3(0.26, 0.16, w + 0.34), C_FRAME)
		_box(Vector3(pos.x, 1.02, pos.z), Vector3(0.1, 1.9, w - 0.06), C_DOOR)
		_box(Vector3(pos.x + 0.07, 1.0, pos.z + 0.3), Vector3(0.06, 0.13, 0.06), Color(0.86, 0.76, 0.46))
		_box(Vector3(pos.x - 0.07, 1.0, pos.z + 0.3), Vector3(0.06, 0.13, 0.06), Color(0.86, 0.76, 0.46))
		_door_mark(Vector3(pos.x + 0.08, 1.55, pos.z), Vector3(0.08, 0.24, 0.24), locked, own)
	else:
		# 墙沿 x：门洞沿 x 展开，厚度沿 z
		_box(Vector3(pos.x - w * 0.5 - 0.09, 1.3, pos.z), Vector3(0.16, 2.6, 0.24), C_FRAME)
		_box(Vector3(pos.x + w * 0.5 + 0.09, 1.3, pos.z), Vector3(0.16, 2.6, 0.24), C_FRAME)
		_box(Vector3(pos.x, 2.52, pos.z), Vector3(w + 0.34, 0.16, 0.26), C_FRAME)
		_box(Vector3(pos.x, 1.02, pos.z), Vector3(w - 0.06, 1.9, 0.1), C_DOOR)
		_box(Vector3(pos.x + 0.3, 1.0, pos.z + 0.07), Vector3(0.06, 0.13, 0.06), Color(0.86, 0.76, 0.46))
		_box(Vector3(pos.x + 0.3, 1.0, pos.z - 0.07), Vector3(0.06, 0.13, 0.06), Color(0.86, 0.76, 0.46))
		_door_mark(Vector3(pos.x, 1.55, pos.z + 0.08), Vector3(0.24, 0.24, 0.08), locked, own)


## 门上的小牌：上锁 = 暗红；主角自己的教室 = 暖黄发光
func _door_mark(pos: Vector3, size: Vector3, locked: bool, own: bool) -> void:
	if own:
		_box(pos, size, Color(1.0, 0.86, 0.5), 0.9)
	elif locked:
		_box(pos, size, Color(0.74, 0.3, 0.26), 0.15)


## 出口：登记到 exits，并画地垫 + 地面箭头 + 文字标签
func _exit(id: String, to: String, spawn: String, rect: Rect2, text: String, dir: String, label_pos: Variant = null, label_fsize := 44) -> void:
	exits.append({"id": id, "to": to, "spawn": spawn, "rect": rect})
	if _data_only:
		return
	var c := rect.position + rect.size * 0.5
	var mat_size := Vector2(minf(rect.size.x, 2.0), minf(rect.size.y, 1.3))
	add_plane(Vector3(c.x, 0.012, c.y), mat_size, C_MAT)
	_arrow(Vector3(c.x, 0.04, c.y), dir)
	var lp := Vector3(c.x, 1.2, c.y)
	if label_pos != null:
		lp = label_pos
	add_label(lp, text, label_fsize, Color(1.0, 0.9, 0.62), 0.011, true)


func _arrow(pos: Vector3, dir: String) -> void:
	var dirv := Vector3(0, 0, 1)
	match dir:
		"up":
			dirv = Vector3(0, 0, -1)
		"down":
			dirv = Vector3(0, 0, 1)
		"left":
			dirv = Vector3(-1, 0, 0)
		"right":
			dirv = Vector3(1, 0, 0)
	var base := Node3D.new()
	base.name = "ExitArrow"
	base.position = pos
	base.rotation.y = atan2(dirv.x, dirv.z)
	add_child(base)
	var mat := make_mat(C_ARROW, 0.85)
	var parts := [
		[Vector3(0.0, 0.0, -0.08), Vector3(0.18, 0.035, 0.78), 0.0],
		[Vector3(-0.15, 0.0, 0.18), Vector3(0.18, 0.035, 0.44), deg_to_rad(-135.0)],
		[Vector3(0.15, 0.0, 0.18), Vector3(0.18, 0.035, 0.44), deg_to_rad(135.0)],
	]
	for p in parts:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = p[1]
		mi.mesh = bm
		mi.material_override = mat
		mi.position = p[0]
		mi.rotation.y = p[2]
		base.add_child(mi)


func _spawn(id: String, x: float, z: float, yaw: float) -> void:
	spawn_points[id] = {"pos": Vector3(x, 0.0, z), "yaw": yaw}


# ---------------------------------------------------------------- 家具

## 教室课桌：cols 列 × rows 排（合并进 FurnitureMesh）
func _desks(rect: Rect2, cols: int, rows: int) -> void:
	if _data_only:
		return
	var pad_x := 1.15
	var pad_z := 1.0
	var w := rect.size.x - pad_x * 2.0
	var d := rect.size.y - pad_z * 2.0
	for ci in cols:
		for ri in rows:
			var x := rect.position.x + pad_x + (w / float(maxi(1, cols - 1))) * float(ci)
			var z := rect.position.y + pad_z + (d / float(maxi(1, rows - 1))) * float(ri)
			if cols <= 1:
				x = rect.position.x + rect.size.x * 0.5
			if rows <= 1:
				z = rect.position.y + rect.size.y * 0.5
			_furn_box(Vector3(x, 0.72, z), Vector3(0.72, 0.05, 0.46), C_DESK)
			_furn_box(Vector3(x, 0.6, z), Vector3(0.56, 0.16, 0.36), C_DESK_BOX)
			_furn_box(Vector3(x, 0.36, z), Vector3(0.08, 0.68, 0.08), C_METAL)
			_furn_box(Vector3(x, 0.42, z + 0.38), Vector3(0.4, 0.04, 0.36), C_CHAIR)
			_furn_box(Vector3(x, 0.66, z + 0.56), Vector3(0.4, 0.32, 0.04), C_CHAIR)
			_furn_box(Vector3(x, 0.22, z + 0.38), Vector3(0.06, 0.44, 0.06), C_METAL)


## 厕所隔间 + 洗手台
func _toilet_fixtures(rect: Rect2, side: int) -> void:
	if _data_only:
		return
	var x0 := rect.position.x
	var z0 := rect.position.y
	var w := rect.size.x
	var d := rect.size.y
	# 靠北墙三间隔间（隔板）
	for i in 4:
		var px := x0 + 0.35 + (w - 0.7) * float(i) / 3.0
		_furn_box(Vector3(px, 0.55, z0 + 0.75), Vector3(0.08, 1.0, 1.3), Color(0.72, 0.74, 0.78))
		if i < 3:
			var cx := px + (w - 0.7) / 6.0
			_furn_box(Vector3(cx, 0.3, z0 + 1.05), Vector3(0.42, 0.5, 0.6), Color(0.9, 0.92, 0.95))
	# 洗手台（靠南墙）
	_furn_box(Vector3(x0 + w * 0.5, 0.55, z0 + d - 0.35), Vector3(w - 1.0, 0.12, 0.42), Color(0.82, 0.84, 0.88))
	for i in 2:
		_furn_box(Vector3(x0 + w * 0.5 - 0.45 + i * 0.9, 0.63, z0 + d - 0.35), Vector3(0.4, 0.06, 0.3), Color(0.6, 0.7, 0.78))
	if side == 0:
		pass


## 教师办公室：办公桌 + 椅 + 文件柜
func _office_furn(rect: Rect2) -> void:
	if _data_only:
		return
	var cx := rect.position.x + rect.size.x * 0.5
	var cz := rect.position.y + rect.size.y * 0.5
	_furn_box(Vector3(cx, 0.72, cz), Vector3(1.6, 0.06, 0.75), C_DESK)
	_furn_box(Vector3(cx, 0.58, cz), Vector3(1.4, 0.2, 0.6), C_DESK_BOX)
	_furn_box(Vector3(cx, 0.42, cz - 0.62), Vector3(0.44, 0.05, 0.42), C_CHAIR)
	_furn_box(Vector3(cx, 0.68, cz - 0.82), Vector3(0.44, 0.36, 0.05), C_CHAIR)
	_furn_box(Vector3(cx - 2.1, 0.75, rect.position.y + 0.6), Vector3(0.8, 1.5, 0.5), Color(0.5, 0.42, 0.32))
	_furn_box(Vector3(cx + 0.3, 0.82, cz + 0.05), Vector3(0.3, 0.05, 0.22), Color(0.86, 0.84, 0.78))


## 社团部门内部陈设（按部门名区分）
func _club_furn(which: String, rect: Rect2) -> void:
	if _data_only:
		return
	var cx := rect.position.x + rect.size.x * 0.5
	var cz := rect.position.y + rect.size.y * 0.5
	match which:
		"hq":
			_furn_box(Vector3(cx, 0.74, cz), Vector3(5.0, 0.08, 1.0), Color(0.42, 0.3, 0.2))
			for i in 3:
				_furn_box(Vector3(cx - 1.6 + i * 1.6, 0.42, cz - 0.85), Vector3(0.5, 0.84, 0.5), Color(0.56, 0.34, 0.3))
				_furn_box(Vector3(cx - 1.6 + i * 1.6, 0.42, cz + 0.85), Vector3(0.5, 0.84, 0.5), Color(0.56, 0.34, 0.3))
			_furn_box(Vector3(cx, 0.95, cz), Vector3(0.4, 0.36, 0.3), Color(0.86, 0.78, 0.56))
		"camp":
			_furn_box(Vector3(cx - 1.4, 0.5, cz), Vector3(1.6, 0.9, 1.4), Color(0.36, 0.5, 0.34))
			_furn_box(Vector3(cx + 1.2, 0.45, cz), Vector3(1.2, 0.8, 1.2), Color(0.72, 0.56, 0.34))
			_furn_box(Vector3(cx + 1.2, 0.9, cz), Vector3(0.9, 0.1, 0.9), Color(0.82, 0.66, 0.42))
		"science":
			for i in 2:
				_furn_box(Vector3(cx - 1.6 + i * 3.2, 0.74, cz), Vector3(2.2, 0.08, 0.9), Color(0.82, 0.86, 0.9))
				_furn_box(Vector3(cx - 1.6 + i * 3.2, 0.38, cz), Vector3(1.9, 0.66, 0.6), Color(0.5, 0.54, 0.6))
				_furn_box(Vector3(cx - 1.6 + i * 3.2 - 0.5, 0.92, cz), Vector3(0.22, 0.28, 0.22), Color(0.5, 0.8, 0.86))
				_furn_box(Vector3(cx - 1.6 + i * 3.2 + 0.4, 0.9, cz), Vector3(0.18, 0.24, 0.18), Color(0.86, 0.62, 0.42))
		"computer":
			for i in 2:
				for j in 2:
					var px := cx - 1.7 + i * 3.4
					var pz := cz - 1.2 + j * 2.4
					_furn_box(Vector3(px, 0.72, pz), Vector3(1.8, 0.06, 0.7), C_DESK)
					_furn_box(Vector3(px, 0.58, pz), Vector3(1.6, 0.2, 0.55), C_DESK_BOX)
					_furn_box(Vector3(px, 1.02, pz), Vector3(0.5, 0.38, 0.08), Color(0.16, 0.2, 0.26))
					_furn_box(Vector3(px, 0.86, pz), Vector3(0.44, 0.2, 0.06), Color(0.3, 0.52, 0.7))
		"magic":
			_furn_box(Vector3(cx - 1.5, 0.72, cz - 0.8), Vector3(1.8, 0.06, 0.8), Color(0.5, 0.36, 0.24))
			_furn_box(Vector3(cx + 1.5, 0.72, cz + 0.6), Vector3(1.8, 0.06, 0.8), Color(0.5, 0.36, 0.24))
			_furn_box(Vector3(cx - 1.5, 0.9, cz - 0.8), Vector3(0.3, 0.3, 0.3), Color(0.2, 0.18, 0.24))
			_furn_box(Vector3(cx + 1.5, 0.86, cz + 0.6), Vector3(0.4, 0.22, 0.3), Color(0.72, 0.3, 0.3))
			_furn_box(Vector3(cx + 0.2, 0.62, cz - 1.2), Vector3(0.9, 1.24, 0.3), Color(0.34, 0.26, 0.2))
			_furn_box(Vector3(cx + 0.2, 0.8, cz - 1.03), Vector3(0.66, 0.86, 0.04), Color(0.66, 0.8, 0.95))
		"study":
			for i in 2:
				_furn_box(Vector3(cx, 0.72, cz - 1.6 + i * 2.6), Vector3(4.4, 0.06, 0.8), C_DESK)
				_furn_box(Vector3(cx, 0.58, cz - 1.6 + i * 2.6), Vector3(4.0, 0.2, 0.6), C_DESK_BOX)
				for j in 3:
					_furn_box(Vector3(cx - 1.5 + j * 1.5, 0.42, cz - 2.05 + i * 2.6), Vector3(0.42, 0.05, 0.4), C_CHAIR)
					_furn_box(Vector3(cx - 1.5 + j * 1.5, 0.68, cz - 2.25 + i * 2.6), Vector3(0.42, 0.34, 0.05), C_CHAIR)
		"space":
			_furn_box(Vector3(cx, 0.72, cz), Vector3(2.2, 0.08, 1.1), Color(0.3, 0.34, 0.46))
			_furn_box(Vector3(cx, 0.38, cz), Vector3(1.8, 0.64, 0.8), Color(0.24, 0.28, 0.4))
			_furn_box(Vector3(cx - 0.4, 1.0, cz), Vector3(0.24, 0.5, 0.24), Color(0.82, 0.86, 0.92))
			_furn_box(Vector3(cx + 0.5, 0.94, cz), Vector3(0.3, 0.34, 0.3), Color(0.86, 0.7, 0.36))
			_furn_box(Vector3(cx + 2.3, 0.9, cz - 0.9), Vector3(0.5, 1.0, 0.5), Color(0.4, 0.44, 0.56))
		"perform":
			_furn_box(Vector3(cx, 0.3, cz - 0.6), Vector3(5.0, 0.6, 2.6), Color(0.56, 0.36, 0.32))
			_furn_box(Vector3(cx, 0.62, cz - 1.86), Vector3(5.4, 1.2, 0.12), Color(0.72, 0.26, 0.3))
			_furn_box(Vector3(cx - 1.6, 0.8, cz - 0.6), Vector3(0.36, 0.36, 0.36), Color(0.86, 0.76, 0.46))
			_furn_box(Vector3(cx + 1.4, 0.86, cz - 0.6), Vector3(0.3, 0.5, 0.3), Color(0.86, 0.76, 0.46))
		_:
			_furn_box(Vector3(cx, 0.72, cz), Vector3(1.8, 0.06, 0.8), C_DESK)


## 楼梯：从南向北逐级升高（steps 级），带扶手
func _stairs(rect: Rect2, steps := 6, rise := 0.17, going := 0.36) -> void:
	if _data_only:
		return
	var x0 := rect.position.x
	var w := rect.size.x
	var z_south := rect.position.y + rect.size.y - 0.2
	for i in steps:
		var z := z_south - float(i) * going - going * 0.5
		var h := rise * float(i + 1)
		_furn_box(Vector3(x0 + w * 0.5, h * 0.5, z), Vector3(w - 0.5, h, going + 0.02), Color(0.64, 0.62, 0.6) if i % 2 == 0 else Color(0.58, 0.56, 0.54))
		_furn_box(Vector3(x0 + w * 0.5, h + 0.005, z - going * 0.5 + 0.03), Vector3(w - 0.5, 0.02, 0.05), Color(0.34, 0.32, 0.3))
	# 扶手（西侧）
	_furn_box(Vector3(x0 + 0.35, 1.05, z_south - float(steps) * going * 0.5), Vector3(0.08, 0.08, float(steps) * going + 0.3), Color(0.34, 0.3, 0.26))
	_furn_box(Vector3(x0 + 0.35, 0.55, z_south - 0.1), Vector3(0.08, 1.0, 0.08), Color(0.34, 0.3, 0.26))
	_furn_box(Vector3(x0 + 0.35, 1.05, z_south - float(steps) * going + 0.1), Vector3(0.08, 1.0, 0.08), Color(0.34, 0.3, 0.26))


func _tree(x: float, z: float, scale := 1.0) -> void:
	if _data_only:
		return
	_box(Vector3(x, 0.5 * scale, z), Vector3(0.34, 1.0 * scale, 0.34), C_TRUNK)
	_box(Vector3(x, 1.45 * scale, z), Vector3(1.3 * scale, 1.0 * scale, 1.3 * scale), C_TREE)
	_box(Vector3(x, 2.05 * scale, z), Vector3(0.86 * scale, 0.5 * scale, 0.86 * scale), Color(0.26, 0.5, 0.32))
	_box(Vector3(x - 0.5 * scale, 1.3 * scale, z + 0.25 * scale), Vector3(0.7 * scale, 0.6 * scale, 0.7 * scale), Color(0.22, 0.46, 0.3))


# ================================================================ 分区 1：1楼最南部（教室108 / 109 + 男女厕所 + 中间花园通道）

func _build_southmost() -> void:
	spawn_point = Vector3(0.3, 0.0, -12.3)
	spawn_yaw = 0.0
	walk_bounds = Rect2(-10.2, -13.6, 23.4, 17.5)
	_slab(Rect2(-10.2, -13.6, 23.4, 17.5))
	_floor(Rect2(-9.6, -13.6, 8.4, 7.0), C_ROOM_FLOOR)       # 教室108
	_floor(Rect2(-9.6, -6.6, 8.4, 7.5), C_ROOM_FLOOR)        # 教室109（主角）
	_floor(Rect2(-1.2, -13.6, 3.0, 14.5), C_CORRIDOR)        # 竖走廊
	_floor(Rect2(-10.2, 0.9, 23.4, 3.0), C_CORRIDOR)         # 横走廊
	_floor(Rect2(1.8, -2.2, 2.4, 3.1), C_CORRIDOR)           # 中间花园通道
	_floor(Rect2(4.2, -2.6, 2.6, 3.5), C_TOILET_FLOOR)       # 男厕所
	_floor(Rect2(7.4, -2.6, 2.6, 3.5), C_TOILET_FLOOR)       # 女厕所
	_tiles(Rect2(-1.2, -13.6, 3.0, 14.5), 2.0, true)
	_tiles(Rect2(-10.2, 0.9, 23.4, 3.0), 2.2, false)

	_wz(-9.6, -13.6, 0.9, C_WALL_OUT)                        # 108/109 西墙
	_wx(-13.6, -9.6, -1.2)                                   # 108 北墙
	_wx(-6.6, -9.6, -1.2)                                    # 108 / 109 隔墙
	_wx(0.9, -9.6, -1.2)                                     # 109 南墙
	_wz(-1.2, -13.6, 0.9)                                    # 108/109 东墙（走廊西墙，4 扇门）
	_wz(1.8, -13.6, -2.2)                                    # 竖走廊东墙（北段）
	_wx(-2.2, 1.8, 4.2)                                      # 花园通道北墙
	_wz(4.2, -2.6, 0.9)                                      # 男厕所西墙
	_wx(-2.6, 4.2, 6.8)                                      # 男厕所北墙
	_wz(6.8, -2.6, 0.9)                                      # 男女厕所隔墙
	_wx(-2.6, 7.4, 10.0)                                     # 女厕所北墙
	_wz(10.0, -2.6, 0.9)                                     # 女厕所东墙
	_wx(0.9, 6.8, 7.4)                                       # 两厕所之间的小段墙
	_wx(0.9, 10.0, 13.2)                                     # 横走廊北墙（东段）
	_wx(0.9, -10.2, -9.6)                                    # 横走廊北墙（西端小段）
	_wx(3.9, -10.2, 13.2, C_WALL_OUT)                        # 横走廊南墙

	_label(Vector3(-5.4, 1.3, -10.1), "教室108", 46)
	_label(Vector3(-5.4, 1.3, -2.85), "教室109", 46, Color(1.0, 0.92, 0.66))
	_label(Vector3(5.5, 1.3, -0.85), "男厕所", 32)
	_label(Vector3(8.7, 1.3, -0.85), "女厕所", 32)
	_label(Vector3(3.0, 1.25, -1.2), "中间花园", 30, Color(0.82, 0.95, 0.8))
	_desks(Rect2(-9.6, -13.6, 8.4, 7.0), 4, 3)
	_desks(Rect2(-9.6, -6.6, 8.4, 7.5), 4, 3)
	_toilet_fixtures(Rect2(4.2, -2.6, 2.6, 3.5), 1)
	_toilet_fixtures(Rect2(7.4, -2.6, 2.6, 3.5), -1)

	# 门：108 前后门（不可进）；109 前后门（主角教室，可进）
	_door("class", Vector3(-1.2, 0.0, -12.4), "z", {"locked": true, "no": "108", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(-1.2, 0.0, -7.8), "z", {"locked": true, "no": "108", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(-1.2, 0.0, -5.6), "z", {"locked": false, "no": "109", "side": "front", "name": "高二（2）班"})
	_door("class", Vector3(-1.2, 0.0, -0.4), "z", {"locked": false, "no": "109", "side": "back", "name": "高二（2）班"})
	_door("toilet", Vector3(5.5, 0.0, 0.9), "x", {"locked": true, "prompt_key": "ui.school.locked_toilet"})
	_door("toilet", Vector3(8.7, 0.0, 0.9), "x", {"locked": true, "prompt_key": "ui.school.locked_toilet"})

	_exit("to_south", "south", "from_southmost", Rect2(-1.2, -13.6, 3.0, 1.1), "↑ 1楼南部", "up")
	_exit("to_office", "office", "from_southmost", Rect2(-10.2, 1.2, 1.1, 2.4), "← 教师办公室区域", "left")
	_exit("to_east_lower", "east_lower", "from_southmost", Rect2(12.1, 1.2, 1.1, 2.4), "1楼东部 →", "right")
	_exit("to_garden", "garden", "from_southmost", Rect2(1.9, -2.2, 2.2, 1.0), "↑ 中间花园", "up")

	_spawn("from_southmost", 0.3, -12.2, 0.0)
	_spawn("from_office", -9.1, 2.4, 90.0)
	_spawn("from_east_lower", 12.0, 2.4, -90.0)
	_spawn("from_garden", 3.0, -0.4, 0.0)
	_spawn("class109_front", -0.35, -5.6, -90.0)
	_spawn("class109_back", -0.35, -0.4, -90.0)
	_spawn("shot_108", -0.35, -7.8, -90.0)   # 调试截图：站在教室 108 门口（不可进）
	_spawn("center", -0.35, -0.4, -90.0)     # 调试截图：区域中部视角

	for p in [Vector3(-5.4, 2.6, -10.0), Vector3(-5.4, 2.6, -3.0), Vector3(0.3, 2.6, -9.5), Vector3(0.3, 2.6, -4.0), Vector3(0.3, 2.6, 2.4), Vector3(-5.2, 2.6, 2.4), Vector3(6.0, 2.6, 2.4), Vector3(11.0, 2.6, 2.4), Vector3(3.0, 2.6, -1.2)]:
		_light(p)


# ================================================================ 分区 2：1楼南部（教室106 / 105）

func _build_south() -> void:
	spawn_point = Vector3(1.5, 0.0, -7.6)
	spawn_yaw = 0.0
	walk_bounds = Rect2(-8.4, -9.0, 11.4, 14.8)
	_slab(Rect2(-8.4, -9.0, 11.4, 14.8))
	_floor(Rect2(-8.4, -9.0, 8.4, 7.4), C_ROOM_FLOOR)       # 106
	_floor(Rect2(-8.4, -1.6, 8.4, 7.4), C_ROOM_FLOOR)       # 105
	_floor(Rect2(0.0, -9.0, 3.0, 14.8), C_CORRIDOR)
	_tiles(Rect2(0.0, -9.0, 3.0, 14.8), 2.0, false)

	_wz(-8.4, -9.0, 5.8, C_WALL_OUT)
	_wx(-9.0, -8.4, 0.0)
	_wx(-1.6, -8.4, 0.0)
	_wx(5.8, -8.4, 0.0, C_WALL_OUT)
	_wz(0.0, -9.0, 5.8)
	_wz(3.0, -9.0, 5.8, C_WALL_OUT)

	_label(Vector3(-4.2, 1.3, -5.3), "教室106", 46)
	_label(Vector3(-4.2, 1.3, 2.1), "教室105", 46)
	_desks(Rect2(-8.4, -9.0, 8.4, 7.4), 4, 3)
	_desks(Rect2(-8.4, -1.6, 8.4, 7.4), 4, 3)

	_door("class", Vector3(0.0, 0.0, -7.8), "z", {"locked": true, "no": "106", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(0.0, 0.0, -2.6), "z", {"locked": true, "no": "106", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(0.0, 0.0, -0.6), "z", {"locked": true, "no": "105", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(0.0, 0.0, 4.6), "z", {"locked": true, "no": "105", "prompt_key": "ui.school.locked_class"})

	_exit("to_mid", "mid", "from_south", Rect2(0.0, -9.0, 3.0, 1.1), "↑ 1楼中部", "up")
	_exit("to_southmost", "southmost", "from_south", Rect2(0.0, 4.7, 3.0, 1.1), "↓ 1楼最南部", "down")

	_spawn("from_mid", 1.5, -7.6, 0.0)
	_spawn("from_southmost", 1.5, 4.3, 180.0)

	for p in [Vector3(-4.2, 2.6, -5.0), Vector3(-4.2, 2.6, 2.2), Vector3(1.5, 2.6, -5.5), Vector3(1.5, 2.6, 0.5)]:
		_light(p)


# ================================================================ 分区 3：1楼中部（教室103 / 104 + 男女厕所 + 中间花园门）

func _build_mid() -> void:
	spawn_point = Vector3(1.5, 0.0, -8.4)
	spawn_yaw = 0.0
	walk_bounds = Rect2(-8.4, -9.6, 20.4, 15.6)
	_slab(Rect2(-8.4, -9.6, 20.4, 15.6))
	_floor(Rect2(-8.4, -9.0, 8.4, 7.4), C_ROOM_FLOOR)       # 103
	_floor(Rect2(-8.4, -1.6, 8.4, 7.4), C_ROOM_FLOOR)       # 104
	_floor(Rect2(0.0, -9.6, 3.0, 15.6), C_CORRIDOR)         # 竖走廊
	_floor(Rect2(3.0, -2.4, 9.0, 3.0), C_CORRIDOR)          # 横走廊（往东）
	_floor(Rect2(3.6, -5.4, 2.6, 3.0), C_TOILET_FLOOR)      # 男厕所
	_floor(Rect2(6.8, -5.4, 2.6, 3.0), C_TOILET_FLOOR)      # 女厕所
	_tiles(Rect2(0.0, -9.6, 3.0, 15.6), 2.0, false)
	_tiles(Rect2(3.0, -2.4, 9.0, 3.0), 2.2, true)

	_wz(-8.4, -9.0, 5.8, C_WALL_OUT)
	_wx(-9.0, -8.4, 0.0)
	_wx(-1.6, -8.4, 0.0)
	_wx(5.8, -8.4, 0.0, C_WALL_OUT)
	_wz(0.0, -9.0, 5.8)
	_wz(3.0, -9.6, -2.4)
	_wz(3.0, 0.6, 6.0, C_WALL_OUT)
	_wx(-2.4, 3.0, 12.0)
	_wx(0.6, 3.0, 12.0, C_WALL_OUT)
	_wz(3.6, -5.4, -2.4)
	_wx(-5.4, 3.6, 6.2)
	_wz(6.2, -5.4, -2.4)
	_wz(6.8, -5.4, -2.4)
	_wx(-5.4, 6.8, 9.4)
	_wz(9.4, -5.4, -2.4)

	_label(Vector3(-4.2, 1.3, -5.3), "教室103", 46)
	_label(Vector3(-4.2, 1.3, 2.1), "教室104", 46)
	_label(Vector3(4.9, 1.3, -3.9), "男厕所", 28)
	_label(Vector3(8.1, 1.3, -3.9), "女厕所", 28)
	_desks(Rect2(-8.4, -9.0, 8.4, 7.4), 4, 3)
	_desks(Rect2(-8.4, -1.6, 8.4, 7.4), 4, 3)
	_toilet_fixtures(Rect2(3.6, -5.4, 2.6, 3.0), 1)
	_toilet_fixtures(Rect2(6.8, -5.4, 2.6, 3.0), -1)

	_door("class", Vector3(0.0, 0.0, -7.8), "z", {"locked": true, "no": "103", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(0.0, 0.0, -2.6), "z", {"locked": true, "no": "103", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(0.0, 0.0, -0.6), "z", {"locked": true, "no": "104", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(0.0, 0.0, 4.6), "z", {"locked": true, "no": "104", "prompt_key": "ui.school.locked_class"})
	_door("toilet", Vector3(4.9, 0.0, -2.4), "x", {"locked": true, "prompt_key": "ui.school.locked_toilet"})
	_door("toilet", Vector3(8.1, 0.0, -2.4), "x", {"locked": true, "prompt_key": "ui.school.locked_toilet"})
	# 通往中间花园的门（东墙，装饰门；踩到门口地垫即切换）
	_door_visual(Vector3(3.0, 0.0, 2.8), "z", false, false)

	_exit("to_north", "north", "from_mid", Rect2(0.0, -9.6, 3.0, 1.1), "↑ 1楼北部", "up")
	_exit("to_south", "south", "from_mid", Rect2(0.0, 4.9, 3.0, 1.1), "↓ 1楼南部", "down")
	_exit("to_east_upper", "east_upper", "from_mid", Rect2(11.0, -2.4, 1.0, 3.0), "1楼东部 →", "right")
	_exit("to_garden", "garden", "from_mid", Rect2(2.1, 1.9, 0.9, 1.8), "中间花园 →", "right")

	_spawn("from_north", 1.5, -8.5, 0.0)
	_spawn("from_south", 1.5, 4.6, 180.0)
	_spawn("from_east_upper", 10.8, -0.9, -90.0)
	_spawn("from_garden", 1.6, 2.8, -90.0)
	_spawn("center", 1.5, 1.0, 180.0)

	for p in [Vector3(-4.2, 2.6, -5.0), Vector3(-4.2, 2.6, 2.2), Vector3(1.5, 2.6, -6.5), Vector3(1.5, 2.6, 0.5), Vector3(1.5, 2.6, 4.6), Vector3(7.5, 2.6, -0.9)]:
		_light(p)


# ================================================================ 分区 4：1楼教室办公室区域（老师1–7）

func _build_office() -> void:
	spawn_point = Vector3(11.4, 0.0, 0.0)
	spawn_yaw = -90.0
	walk_bounds = Rect2(-12.0, -8.0, 24.6, 16.0)
	_slab(Rect2(-12.0, -8.0, 24.6, 16.0))
	_floor(Rect2(-12.0, -1.5, 24.6, 3.0), C_CORRIDOR)
	var rooms := [
		[Rect2(-12.0, -8.0, 5.6, 6.5), "老师1", -9.2, true],
		[Rect2(-6.4, -8.0, 5.4, 6.5), "老师2", -3.7, true],
		[Rect2(-1.0, -8.0, 5.0, 6.5), "老师5", 1.5, true],
		[Rect2(4.0, -8.0, 5.6, 6.5), "老师6", 6.8, true],
		[Rect2(-12.0, 1.5, 5.6, 6.5), "老师3", -9.2, false],
		[Rect2(-6.4, 1.5, 5.4, 6.5), "老师4", -3.7, false],
		[Rect2(-1.0, 1.5, 10.6, 6.5), "老师7", 4.3, false],
	]
	for r in rooms:
		var rect: Rect2 = r[0]
		_floor(rect, C_OFFICE_FLOOR)
		_office_furn(rect)
		_label(Vector3(rect.position.x + rect.size.x * 0.5, 1.25, rect.position.y + rect.size.y * 0.5), str(r[1]), 36)
		_door("office", Vector3(float(r[2]), 0.0, -1.5 if bool(r[3]) else 1.5), "x", {"locked": true, "no": str(r[1]), "prompt_key": "ui.school.locked_office"})
	_tiles(Rect2(-12.0, -1.5, 24.6, 3.0), 2.2, true)

	_wx(-8.0, -12.0, 9.6, C_WALL_OUT)
	_wz(-12.0, -8.0, 8.0, C_WALL_OUT)
	_wz(-6.4, -8.0, -1.5)
	_wz(-1.0, -8.0, -1.5)
	_wz(4.0, -8.0, -1.5)
	_wz(9.6, -8.0, -1.5, C_WALL_OUT)
	_wx(-1.5, -12.0, 12.6)
	_wx(1.5, -12.0, 12.6)
	_wz(-6.4, 1.5, 8.0)
	_wz(-1.0, 1.5, 8.0)
	_wz(9.6, 1.5, 8.0, C_WALL_OUT)
	_wx(8.0, -12.0, 9.6, C_WALL_OUT)

	_exit("to_southmost", "southmost", "from_office", Rect2(11.6, -1.5, 1.0, 3.0), "1楼最南部 →", "right")
	_spawn("from_southmost", 11.3, 0.0, -90.0)
	_spawn("center", -2.0, 0.0, 90.0)

	for p in [Vector3(-9.0, 2.6, 0.0), Vector3(-3.0, 2.6, 0.0), Vector3(3.0, 2.6, 0.0), Vector3(9.5, 2.6, 0.0), Vector3(-6.0, 2.6, -4.8), Vector3(2.0, 2.6, -4.8), Vector3(2.0, 2.6, 4.8)]:
		_light(p)


# ================================================================ 分区 5：1楼北部（教室102 / 101 + 楼梯 + 离开）

func _build_north() -> void:
	spawn_point = Vector3(1.55, 0.0, 3.8)
	spawn_yaw = 180.0
	walk_bounds = Rect2(-8.4, -9.0, 11.4, 14.6)
	_slab(Rect2(-8.4, -9.0, 11.4, 14.6))
	_floor(Rect2(-8.4, -9.0, 8.4, 6.6), C_ROOM_FLOOR)       # 102
	_floor(Rect2(-8.4, -2.4, 8.4, 5.8), C_ROOM_FLOOR)       # 101
	_floor(Rect2(-8.4, 3.4, 8.4, 2.2), Color(0.5, 0.48, 0.46))  # 楼梯间
	_floor(Rect2(0.0, -9.0, 3.0, 14.6), C_CORRIDOR)
	_tiles(Rect2(0.0, -9.0, 3.0, 14.6), 2.0, false)

	_wz(-8.4, -9.0, 5.6, C_WALL_OUT)
	_wx(-9.0, -8.4, 0.0)
	_wx(-2.4, -8.4, 0.0)
	_wx(3.4, -8.4, 0.0)
	_wx(5.6, -8.4, 0.0, C_WALL_OUT)
	_wz(0.0, -9.0, 3.8)
	_wz(0.0, 5.2, 5.6)
	_wz(3.0, -9.0, 5.6, C_WALL_OUT)

	_label(Vector3(-4.2, 1.3, -5.7), "教室102", 46)
	_label(Vector3(-4.2, 1.3, 0.5), "教室101", 46)
	_label(Vector3(-4.2, 1.15, 4.6), "楼梯", 34, Color(0.9, 0.92, 1.0))
	_desks(Rect2(-8.4, -9.0, 8.4, 6.6), 4, 3)
	_desks(Rect2(-8.4, -2.4, 8.4, 5.8), 4, 3)
	_stairs(Rect2(-8.4, 3.4, 8.4, 2.2), 6, 0.17, 0.36)

	_door("class", Vector3(0.0, 0.0, -7.8), "z", {"locked": true, "no": "102", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(0.0, 0.0, -3.4), "z", {"locked": true, "no": "102", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(0.0, 0.0, -1.4), "z", {"locked": true, "no": "101", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(0.0, 0.0, 2.4), "z", {"locked": true, "no": "101", "prompt_key": "ui.school.locked_class"})
	# 楼梯（走进去提示：二楼尚未开放）
	_door("stairs", Vector3(-2.2, 0.0, 4.5), "z", {"locked": true, "prompt_key": "ui.school.stairs", "radius": 2.6, "no_visual": true})

	_exit("to_mid", "mid", "from_north", Rect2(0.0, 4.3, 0.95, 1.2), "↓ 1楼中部", "down", Vector3(-0.15, 1.2, 3.95), 36)
	_exit("leave", "leave", "", Rect2(1.15, 4.4, 1.85, 1.2), "离开学校", "down", Vector3(2.3, 1.2, 4.95), 40)

	_spawn("from_mid", 1.55, 3.8, 180.0)

	for p in [Vector3(-4.2, 2.6, -5.0), Vector3(-4.2, 2.6, 1.0), Vector3(1.5, 2.6, -5.0), Vector3(1.5, 2.6, 1.0), Vector3(-2.2, 2.6, 4.4)]:
		_light(p)


# ================================================================ 分区 6：1楼东部上（教室110 / 111 + 离开学校 + 社团部门）

func _build_east_upper() -> void:
	spawn_point = Vector3(2.5, 0.0, -9.6)
	spawn_yaw = 0.0
	walk_bounds = Rect2(-8.0, -11.0, 12.0, 19.4)
	_slab(Rect2(-8.0, -11.0, 12.0, 19.4))
	_floor(Rect2(-8.0, -9.0, 12.0, 3.0), C_CORRIDOR)        # 横走廊
	_floor(Rect2(1.0, -11.0, 3.0, 19.4), C_CORRIDOR)        # 竖走廊
	_floor(Rect2(-4.6, -5.6, 5.6, 7.0), C_ROOM_FLOOR)       # 110
	_floor(Rect2(-4.6, 1.4, 5.6, 7.0), C_ROOM_FLOOR)        # 111
	_tiles(Rect2(1.0, -11.0, 3.0, 19.4), 2.0, false)
	_tiles(Rect2(-8.0, -9.0, 12.0, 3.0), 2.2, true)

	_wx(-9.0, -8.0, 1.0)
	_wx(-6.0, -8.0, 1.0)
	_wz(1.0, -11.0, -9.0)
	_wz(1.0, -6.0, 8.4)
	_wz(4.0, -11.0, 8.4, C_WALL_OUT)
	_wx(-5.6, -4.6, 1.0)
	_wz(-4.6, -5.6, 8.4, C_WALL_OUT)
	_wx(1.4, -4.6, 1.0)
	_wx(8.4, -4.6, 1.0, C_WALL_OUT)

	_label(Vector3(-1.8, 1.3, -2.1), "教室110", 46)
	_label(Vector3(-1.8, 1.3, 4.9), "教室111", 46)
	_desks(Rect2(-4.6, -5.6, 5.6, 7.0), 3, 3)
	_desks(Rect2(-4.6, 1.4, 5.6, 7.0), 3, 3)

	_door("class", Vector3(1.0, 0.0, -4.4), "z", {"locked": true, "no": "110", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(1.0, 0.0, 0.4), "z", {"locked": true, "no": "110", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(1.0, 0.0, 2.4), "z", {"locked": true, "no": "111", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(1.0, 0.0, 7.2), "z", {"locked": true, "no": "111", "prompt_key": "ui.school.locked_class"})

	_exit("to_clubs", "clubs", "from_east_upper", Rect2(1.0, -11.0, 3.0, 1.1), "↑ 学校社团部门", "up")
	_exit("to_mid", "mid", "from_east_upper", Rect2(-8.0, -9.0, 1.0, 3.0), "← 学校中部地区", "left")
	_exit("leave", "leave", "", Rect2(3.0, -8.4, 1.0, 1.9), "离开学校 →", "right")
	_exit("to_east_lower", "east_lower", "from_east_upper", Rect2(1.0, 7.3, 3.0, 1.1), "↓ 1楼东部下", "down")

	_spawn("from_clubs", 2.5, -9.6, 0.0)
	_spawn("from_mid", -6.6, -7.5, 90.0)
	_spawn("from_east_lower", 2.5, 7.0, 180.0)
	_spawn("center", 2.5, -6.8, 180.0)

	for p in [Vector3(-3.5, 2.6, -7.5), Vector3(2.5, 2.6, -7.6), Vector3(2.5, 2.6, -2.5), Vector3(2.5, 2.6, 2.5), Vector3(2.5, 2.6, 6.0), Vector3(-1.8, 2.6, 4.5)]:
		_light(p)


# ================================================================ 分区 7：1楼东下（教室115 / 116 + 楼梯 + 离开学校）

func _build_east_lower() -> void:
	spawn_point = Vector3(2.5, 0.0, -8.6)
	spawn_yaw = 0.0
	walk_bounds = Rect2(-10.0, -10.0, 20.0, 17.0)
	_slab(Rect2(-10.0, -10.0, 20.0, 17.0))
	_floor(Rect2(-4.4, -9.6, 5.4, 7.0), C_ROOM_FLOOR)       # 115
	_floor(Rect2(-4.4, -2.6, 5.4, 3.2), C_ROOM_FLOOR)       # 116
	_floor(Rect2(-4.4, 0.6, 5.4, 3.4), Color(0.5, 0.48, 0.46))  # 楼梯间
	_floor(Rect2(1.0, -10.0, 3.0, 14.0), C_CORRIDOR)        # 竖走廊
	_floor(Rect2(-10.0, 4.0, 20.0, 3.0), C_CORRIDOR)        # 横走廊
	_tiles(Rect2(1.0, -10.0, 3.0, 14.0), 2.0, false)
	_tiles(Rect2(-10.0, 4.0, 20.0, 3.0), 2.2, true)

	_wx(-9.6, -4.4, 1.0)
	_wz(-4.4, -9.6, 4.0, C_WALL_OUT)
	_wx(-2.6, -4.4, 1.0)
	_wx(0.6, -4.4, 1.0)
	_wx(4.0, -10.0, -4.4, C_WALL_OUT)
	_wx(4.0, -4.4, 1.0)
	_wx(4.0, 4.0, 10.0, C_WALL_OUT)
	_wx(7.0, -10.0, 10.0, C_WALL_OUT)
	_wz(1.0, -9.6, 0.6)
	_wz(4.0, -10.0, 4.0, C_WALL_OUT)

	_label(Vector3(-1.7, 1.3, -6.1), "教室115", 46)
	_label(Vector3(-1.7, 1.3, -1.0), "教室116", 46)
	_label(Vector3(-1.7, 1.15, 2.4), "楼梯", 34, Color(0.9, 0.92, 1.0))
	_desks(Rect2(-4.4, -9.6, 5.4, 7.0), 3, 3)
	_desks(Rect2(-4.4, -2.6, 5.4, 3.2), 3, 2)
	_stairs(Rect2(-4.4, 0.6, 5.4, 3.4), 6, 0.17, 0.38)

	_door("class", Vector3(1.0, 0.0, -8.4), "z", {"locked": true, "no": "115", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(1.0, 0.0, -3.6), "z", {"locked": true, "no": "115", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(1.0, 0.0, -1.6), "z", {"locked": true, "no": "116", "prompt_key": "ui.school.locked_class"})
	_door("class", Vector3(1.0, 0.0, -0.4), "z", {"locked": true, "no": "116", "prompt_key": "ui.school.locked_class"})
	_door("stairs", Vector3(-1.7, 0.0, 2.3), "x", {"locked": true, "prompt_key": "ui.school.stairs", "radius": 2.6, "no_visual": true})

	_exit("to_east_upper", "east_upper", "from_east_lower", Rect2(1.0, -10.0, 3.0, 1.1), "↑ 1楼东部上", "up")
	_exit("to_southmost", "southmost", "from_east_lower", Rect2(-10.0, 4.0, 1.0, 3.0), "← 1楼最南部", "left")
	_exit("leave", "leave", "", Rect2(9.0, 4.0, 1.0, 3.0), "离开学校 →", "right")

	_spawn("from_east_upper", 2.5, -8.6, 0.0)
	_spawn("from_southmost", -8.6, 5.5, 90.0)
	_spawn("center", 2.5, 1.0, 180.0)

	for p in [Vector3(-1.7, 2.6, -6.0), Vector3(-1.7, 2.6, -0.6), Vector3(-1.7, 2.6, 2.5), Vector3(2.5, 2.6, -5.0), Vector3(2.5, 2.6, 1.0), Vector3(-6.5, 2.6, 5.5), Vector3(6.5, 2.6, 5.5)]:
		_light(p)


# ================================================================ 分区 8：学校社团部门（社团总部 + 7 个部门）

func _build_clubs() -> void:
	spawn_point = Vector3(0.0, 0.0, 8.8)
	spawn_yaw = 180.0
	walk_bounds = Rect2(-8.5, -14.5, 17.0, 25.0)
	_slab(Rect2(-8.5, -14.5, 17.0, 25.0))
	_floor(Rect2(-1.5, -10.5, 3.0, 21.0), C_CORRIDOR)
	_floor(Rect2(-6.0, -14.5, 12.0, 4.0), Color(0.46, 0.38, 0.32))  # 社团总部
	_floor(Rect2(-8.5, -10.5, 7.0, 2.3), C_CLUB_FLOOR)       # 野营部门
	_floor(Rect2(-8.5, -8.2, 7.0, 4.6), C_CLUB_FLOOR)        # 科学部门
	_floor(Rect2(-8.5, -3.6, 7.0, 6.0), C_CLUB_FLOOR)        # 计算机部门
	_floor(Rect2(-8.5, 2.4, 7.0, 6.0), Color(0.44, 0.38, 0.42))  # 魔术部（主角）
	_floor(Rect2(1.5, -10.5, 7.0, 6.9), C_CLUB_FLOOR)        # 学习部
	_floor(Rect2(1.5, -3.6, 7.0, 6.0), C_CLUB_FLOOR)         # 宇宙部门
	_floor(Rect2(1.5, 2.4, 7.0, 6.0), C_CLUB_FLOOR)          # 表演部门
	_tiles(Rect2(-1.5, -10.5, 3.0, 21.0), 2.0, false)

	_wz(-1.5, -10.5, 10.5)
	_wz(1.5, -10.5, 10.5)
	_wx(-14.5, -6.0, 6.0, C_WALL_OUT)
	_wz(-6.0, -14.5, -10.5, C_WALL_OUT)
	_wz(6.0, -14.5, -10.5, C_WALL_OUT)
	_wx(-10.5, -6.0, -0.5)
	_wx(-10.5, 0.5, 6.0)
	_wz(-8.5, -10.5, 8.4, C_WALL_OUT)
	_wx(-10.5, -8.5, -1.5)
	_wx(-8.2, -8.5, -1.5)
	_wx(-3.6, -8.5, -1.5)
	_wx(2.4, -8.5, -1.5)
	_wx(8.4, -8.5, -1.5, C_WALL_OUT)
	_wz(8.5, -10.5, 8.4, C_WALL_OUT)
	_wx(-10.5, 1.5, 8.5)
	_wx(-3.6, 1.5, 8.5)
	_wx(2.4, 1.5, 8.5)
	_wx(8.4, 1.5, 8.5, C_WALL_OUT)

	_label(Vector3(0.0, 1.35, -12.5), "社团总部", 44, Color(1.0, 0.92, 0.68))
	_label(Vector3(-5.0, 1.25, -9.35), "野营部门", 30)
	_label(Vector3(-5.0, 1.3, -5.9), "科学部门", 34)
	_label(Vector3(-5.0, 1.3, -0.6), "计算机部门", 34)
	_label(Vector3(-5.0, 1.3, 5.4), "魔术部（主角）", 32, Color(1.0, 0.92, 0.66))
	_label(Vector3(5.0, 1.3, -7.05), "学习部", 34)
	_label(Vector3(5.0, 1.3, -0.6), "宇宙部门", 34)
	_label(Vector3(5.0, 1.3, 5.4), "表演部门", 34)
	_club_furn("hq", Rect2(-6.0, -14.5, 12.0, 4.0))
	_club_furn("camp", Rect2(-8.5, -10.5, 7.0, 2.3))
	_club_furn("science", Rect2(-8.5, -8.2, 7.0, 4.6))
	_club_furn("computer", Rect2(-8.5, -3.6, 7.0, 6.0))
	_club_furn("magic", Rect2(-8.5, 2.4, 7.0, 6.0))
	_club_furn("study", Rect2(1.5, -10.5, 7.0, 6.9))
	_club_furn("space", Rect2(1.5, -3.6, 7.0, 6.0))
	_club_furn("perform", Rect2(1.5, 2.4, 7.0, 6.0))

	# 门：左列（野营 / 科学 / 计算机 / 魔术部）；右列（学习部 / 宇宙 / 表演）；顶部（社团总部）
	_door("club", Vector3(-1.5, 0.0, -9.35), "z", {"locked": true, "prompt_key": "ui.school.locked_club"})
	_door("club", Vector3(-1.5, 0.0, -5.9), "z", {"locked": true, "prompt_key": "ui.school.locked_club"})
	_door("club", Vector3(-1.5, 0.0, -0.6), "z", {"locked": true, "prompt_key": "ui.school.locked_club"})
	_door("club", Vector3(-1.5, 0.0, 5.4), "z", {"locked": false, "no": "magic", "name": "魔术部"})
	_door("club", Vector3(1.5, 0.0, -7.05), "z", {"locked": true, "prompt_key": "ui.school.locked_club"})
	_door("club", Vector3(1.5, 0.0, -0.6), "z", {"locked": true, "prompt_key": "ui.school.locked_club"})
	_door("club", Vector3(1.5, 0.0, 5.4), "z", {"locked": true, "prompt_key": "ui.school.locked_club"})
	_door("hq", Vector3(0.0, 0.0, -10.5), "x", {"locked": true, "prompt_key": "ui.school.locked_hq"})

	_exit("to_east_upper", "east_upper", "from_clubs", Rect2(-1.5, 9.4, 3.0, 1.1), "↓ 1楼东部上", "down")

	_spawn("from_east_upper", 0.0, 8.8, 180.0)
	_spawn("from_magic", -0.6, 5.4, 90.0)
	_spawn("shot_locked_club", 0.65, -7.05, 90.0)   # 调试截图：站在学习部门口（不可进）
	_spawn("shot_magic", -0.65, 5.4, -90.0)         # 调试截图：站在魔术部门口（可进）
	_spawn("center", 0.0, 1.0, 180.0)

	for p in [Vector3(0.0, 2.6, -12.4), Vector3(0.0, 2.6, -6.5), Vector3(0.0, 2.6, 0.0), Vector3(0.0, 2.6, 6.0), Vector3(-5.0, 2.6, -5.0), Vector3(-5.0, 2.6, 4.5), Vector3(5.0, 2.6, -5.0), Vector3(5.0, 2.6, 4.5)]:
		_light(p)


# ================================================================ 分区 9：中间花园（连接 1楼最南部 ↔ 1楼中部，自拟）

func _build_garden() -> void:
	spawn_point = Vector3(0.0, 0.0, 3.2)
	spawn_yaw = 180.0
	walk_bounds = Rect2(-4.6, -4.2, 9.2, 8.4)
	_slab(Rect2(-5.0, -4.5, 10.0, 9.0))
	_floor(Rect2(-5.0, -4.5, 10.0, 9.0), C_GRASS)
	# 石板小路（十字）+ 中心花坛
	_floor(Rect2(-1.1, -4.5, 2.2, 9.0), C_PATH)
	_floor(Rect2(-5.0, -0.9, 10.0, 1.8), C_PATH)
	_solid(Vector3(0.0, 0.18, 0.0), Vector3(2.4, 0.36, 2.4), Color(0.44, 0.52, 0.38))
	_box(Vector3(0.0, 0.4, 0.0), Vector3(2.0, 0.1, 2.0), Color(0.32, 0.28, 0.22))
	for i in 6:
		var ang := TAU * float(i) / 6.0
		_box(Vector3(cos(ang) * 0.62, 0.5, sin(ang) * 0.62), Vector3(0.26, 0.18, 0.26), [Color(0.86, 0.42, 0.42), Color(0.9, 0.8, 0.42), Color(0.86, 0.6, 0.8)][i % 3])
	# 绿篱围边（南北各留 2.2m 出口）
	_solid(Vector3(-3.1, 0.35, -4.5), Vector3(3.8, 0.7, 0.3), Color(0.18, 0.36, 0.22))
	_solid(Vector3(3.1, 0.35, -4.5), Vector3(3.8, 0.7, 0.3), Color(0.18, 0.36, 0.22))
	_solid(Vector3(-3.1, 0.35, 4.5), Vector3(3.8, 0.7, 0.3), Color(0.18, 0.36, 0.22))
	_solid(Vector3(3.1, 0.35, 4.5), Vector3(3.8, 0.7, 0.3), Color(0.18, 0.36, 0.22))
	_solid(Vector3(-5.0, 0.35, 0.0), Vector3(0.3, 0.7, 8.4), Color(0.18, 0.36, 0.22))
	_solid(Vector3(5.0, 0.35, 0.0), Vector3(0.3, 0.7, 8.4), Color(0.18, 0.36, 0.22))
	# 树 + 长椅
	_tree(-3.3, -2.9)
	_tree(3.3, -2.9)
	_tree(-3.3, 2.9)
	_tree(3.3, 2.9)
	_solid(Vector3(-3.0, 0.24, 0.0), Vector3(1.6, 0.12, 0.5), Color(0.52, 0.4, 0.28))
	_box(Vector3(-3.7, 0.5, 0.0), Vector3(0.1, 0.5, 0.5), Color(0.42, 0.32, 0.22))
	_solid(Vector3(3.0, 0.24, 0.0), Vector3(1.6, 0.12, 0.5), Color(0.52, 0.4, 0.28))
	_box(Vector3(3.7, 0.5, 0.0), Vector3(0.1, 0.5, 0.5), Color(0.42, 0.32, 0.22))

	_label(Vector3(0.0, 1.5, -1.8), "中间花园", 40, Color(0.86, 0.96, 0.82))

	_exit("to_mid", "mid", "from_garden", Rect2(-1.1, -4.5, 2.2, 0.9), "↑ 1楼中部", "up")
	_exit("to_southmost", "southmost", "from_garden", Rect2(-1.1, 3.6, 2.2, 0.9), "↓ 1楼最南部", "down")

	_spawn("from_southmost", 0.0, 3.2, 180.0)
	_spawn("from_mid", 0.0, -3.2, 0.0)

	for p in [Vector3(0.0, 2.8, 0.0), Vector3(-3.0, 2.8, -2.6), Vector3(3.0, 2.8, 2.6)]:
		_light(p, Color(1.0, 0.96, 0.86), 0.8, 9.0)
