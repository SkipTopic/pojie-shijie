class_name ClassroomCleanStage
extends StageBase
## 第一章 · 教室（第一天 · 放学后打扫）
## v1.9 校园重设计：与 ClassroomStage 相同的标准教室模块（净 6.6m×9.0m，墙厚 0.20m）：
## 北墙黑板 + 5.2×1.5×0.20 讲台、西墙连续带形大窗 6.84m×1.92m（窗台 0.83，黄昏）、东墙前/后门 + 门间 2 扇 2.0m×1.6m 走廊窗；
## 放学后没有学生，灯光偏黄昏暖色；地上放着扫帚 / 水桶 / 垃圾袋（值日打扫）。

const ROOM_HALF_X := 3.3
const ROOM_HALF_Z := 4.5
const WALL_T := 0.2
const WALL_CX := 3.4
const WALL_CZ := 4.6
const DOOR_Z := [-3.3, 3.3]
const CORR_WINDOW_Z := [-1.4, 1.4]
const CORR_WIN_W := 2.0
const CORR_WIN_H := 1.6
const BAND_Z0 := -3.42
const BAND_Z1 := 3.42
const BAND_SILL := 0.83
const BAND_H := 1.92

const SEAT_POINT := Vector3(-2.85, 0.0, -0.05)    # 主角座位旁（西侧过道）
const DOOR_POINT := Vector3(2.82, 0.0, -3.3)      # 教室前门（东墙，离开点）
const BACK_DOOR_POINT := Vector3(2.82, 0.0, 3.3)  # 教室后门（东墙南段）

const COL_X := [-2.10, -1.50, -0.30, 0.30, 1.50, 2.10]
const ROW_Z := [-1.85, -0.95, -0.05, 0.85, 1.75, 2.65]
const DESK_W := 0.60
const DESK_D := 0.40
const CHAIR_OFFSET := 0.38

const C_FLOOR := Color(0.5, 0.41, 0.31)
const C_WALL := Color(0.86, 0.82, 0.72)
const C_WALL_EXT := Color(0.76, 0.7, 0.6)
const C_CAP := Color(0.38, 0.32, 0.26)
const C_WOOD := Color(0.52, 0.38, 0.24)
const C_WOOD_D := Color(0.32, 0.23, 0.15)
const C_DESK := Color(0.74, 0.6, 0.42)
const C_DESK_BOX := Color(0.6, 0.47, 0.32)
const C_METAL := Color(0.32, 0.34, 0.38)
const C_CHAIR := Color(0.56, 0.44, 0.3)
const C_BOARD := Color(0.16, 0.32, 0.24)
const C_SKY := Color(0.98, 0.62, 0.38)       # 黄昏窗外
const C_WIN_IN := Color(0.94, 0.74, 0.58)    # 走廊窗（黄昏借光）


func _ready() -> void:
	if baked:
		bind_baked()   # 场景几何/灯光已保存在 scenes/maps/classroom_clean.tscn
		return
	player_model = "res://assets/models/characters/lin_zhou.glb"
	bgm = "bgm_town.mp3"
	if spawn_point == Vector3.ZERO:
		spawn_point = SEAT_POINT
	walk_bounds = Rect2(-3.28, -4.48, 6.56, 8.96)

	add_env(Color(0.05, 0.05, 0.08), Color(1.0, 0.84, 0.7), 0.5)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, 118.0, 0.0)
	sun.light_energy = 0.32
	sun.light_color = Color(1.0, 0.72, 0.5)
	add_child(sun)

	# 固定区域机位：整间教室一屏可见
	cam_offset = Vector3(0.0, 14.4, 7.0)
	cam_look_offset = Vector3(0.0, 0.7, -0.5)
	var anchor := Node3D.new()
	anchor.name = "CamAnchor"
	anchor.position = Vector3(0.0, 0.0, 0.0)
	add_child(anchor)
	cam_anchor = anchor

	# 沙盘底座 + 地板（铺到墙中心线）
	add_box(Vector3(0, -0.09, 0), Vector3(7.7, 0.16, 10.1), Color(0.12, 0.11, 0.10))
	add_plane(Vector3(0, 0, 0), Vector2(6.8, 9.2), C_FLOOR)
	add_plane(Vector3(0, 0.006, -3.72), Vector2(6.8, 1.5), Color(0.44, 0.35, 0.26))

	_build_walls()
	_build_board()
	_build_door_and_east()
	_build_desks()
	_build_clean_props()
	_build_lights()


# ---------------------------------------------------------------- 通用构件（窗 / 门）

func _window_z(x_wall: float, z: float, inward: float, width: float, height: float, sill: float, glass_col: Color, emission: float) -> void:
	var ymid := sill + height * 0.5
	var gx := x_wall + inward * (WALL_T * 0.5 + 0.005)
	var fx := x_wall + inward * (WALL_T * 0.5 + 0.03)
	var frame_col := Color(0.86, 0.88, 0.9)
	add_box(Vector3(gx, ymid, z), Vector3(0.05, height, width), glass_col, emission)
	add_box(Vector3(fx, ymid, z - width * 0.5 - 0.04), Vector3(0.06, height + 0.14, 0.08), frame_col)
	add_box(Vector3(fx, ymid, z + width * 0.5 + 0.04), Vector3(0.06, height + 0.14, 0.08), frame_col)
	add_box(Vector3(fx, sill + height + 0.04, z), Vector3(0.06, 0.08, width + 0.12), frame_col)
	add_box(Vector3(fx, sill - 0.04, z), Vector3(0.06, 0.08, width + 0.12), frame_col)
	add_box(Vector3(gx + inward * 0.02, ymid, z), Vector3(0.04, height, 0.05), frame_col)
	add_box(Vector3(gx + inward * 0.02, sill + height * 0.62, z), Vector3(0.04, 0.05, width), frame_col)
	add_box(Vector3(fx, sill - 0.09, z), Vector3(0.16, 0.07, width + 0.22), Color(0.82, 0.78, 0.7))


func _window_band_z(x_wall: float, z0: float, z1: float, inward: float, height: float, sill: float, glass_col: Color, emission: float) -> void:
	var zmid := (z0 + z1) * 0.5
	var width := z1 - z0
	var ymid := sill + height * 0.5
	var gx := x_wall + inward * (WALL_T * 0.5 + 0.005)
	var fx := x_wall + inward * (WALL_T * 0.5 + 0.03)
	var frame_col := Color(0.86, 0.88, 0.9)
	add_box(Vector3(gx, ymid, zmid), Vector3(0.05, height, width), glass_col, emission)
	add_box(Vector3(fx, ymid, z0 - 0.04), Vector3(0.06, height + 0.14, 0.08), frame_col)
	add_box(Vector3(fx, ymid, z1 + 0.04), Vector3(0.06, height + 0.14, 0.08), frame_col)
	add_box(Vector3(fx, sill + height + 0.04, zmid), Vector3(0.06, 0.08, width + 0.14), frame_col)
	add_box(Vector3(fx, sill - 0.04, zmid), Vector3(0.06, 0.08, width + 0.14), frame_col)
	for i in 4:
		var mz := z0 + (z1 - z0) * float(i + 1) / 5.0
		add_box(Vector3(gx + inward * 0.02, ymid, mz), Vector3(0.05, height, 0.05), frame_col)
	add_box(Vector3(gx + inward * 0.02, sill + 1.2, zmid), Vector3(0.05, 0.05, width), frame_col)
	add_box(Vector3(fx, sill - 0.09, zmid), Vector3(0.16, 0.07, width + 0.22), Color(0.82, 0.78, 0.7))


# ---------------------------------------------------------------- 墙体

func _wall_x(z: float, x0: float, x1: float, h: float, thick: float, color: Color, cap := false) -> void:
	if x1 - x0 < 0.01:
		return
	add_solid_box(Vector3((x0 + x1) * 0.5, h * 0.5, z), Vector3(x1 - x0, h, thick), color)
	if cap:
		add_box(Vector3((x0 + x1) * 0.5, h + 0.02, z), Vector3(x1 - x0, 0.05, thick + 0.06), C_CAP)


func _wall_z(x: float, z0: float, z1: float, h: float, thick: float, color: Color, cap := false) -> void:
	if z1 - z0 < 0.01:
		return
	add_solid_box(Vector3(x, h * 0.5, (z0 + z1) * 0.5), Vector3(thick, h, z1 - z0), color)
	if cap:
		add_box(Vector3(x, h + 0.02, (z0 + z1) * 0.5), Vector3(thick + 0.06, 0.05, z1 - z0), C_CAP)


func _build_walls() -> void:
	_wall_x(-WALL_CZ, -WALL_CX, WALL_CX, 2.8, WALL_T, C_WALL_EXT)
	add_box(Vector3(0, 2.84, -WALL_CZ), Vector3(6.94, 0.1, WALL_T + 0.12), Color(0.44, 0.38, 0.32))
	_wall_z(-WALL_CX, -WALL_CZ, WALL_CZ, 2.8, WALL_T, C_WALL_EXT)
	add_box(Vector3(-WALL_CX, 2.84, 0), Vector3(WALL_T + 0.12, 0.1, 9.34), Color(0.44, 0.38, 0.32))
	_wall_z(WALL_CX, -WALL_CZ, WALL_CZ, 2.8, WALL_T, C_WALL_EXT)
	add_box(Vector3(WALL_CX, 2.84, 0), Vector3(WALL_T + 0.12, 0.1, 9.34), Color(0.44, 0.38, 0.32))
	# 南墙：矮剖切墙
	_wall_x(WALL_CZ, -WALL_CX, WALL_CX, 1.05, 0.12, C_WALL, true)

	# 西墙连续带形大窗（黄昏）+ 窗帘
	_window_band_z(-WALL_CX, BAND_Z0, BAND_Z1, 1.0, BAND_H, BAND_SILL, C_SKY, 0.5)
	add_box(Vector3(-WALL_CX + 0.18, 1.72, BAND_Z0 - 0.12), Vector3(0.08, 1.84, 0.22), Color(0.78, 0.74, 0.64))
	add_box(Vector3(-WALL_CX + 0.18, 1.72, BAND_Z1 + 0.12), Vector3(0.08, 1.84, 0.22), Color(0.78, 0.74, 0.64))


# ---------------------------------------------------------------- 黑板 / 讲台

func _build_board() -> void:
	add_box(Vector3(0, 1.8, -4.46), Vector3(4.4, 1.15, 0.06), C_BOARD)
	add_box(Vector3(0, 2.40, -4.45), Vector3(4.56, 0.09, 0.1), C_WOOD)
	add_box(Vector3(0, 1.20, -4.45), Vector3(4.56, 0.09, 0.1), C_WOOD)
	add_box(Vector3(-2.24, 1.8, -4.45), Vector3(0.09, 1.24, 0.1), C_WOOD)
	add_box(Vector3(2.24, 1.8, -4.45), Vector3(0.09, 1.24, 0.1), C_WOOD)
	add_box(Vector3(0, 1.15, -4.36), Vector3(3.8, 0.05, 0.14), Color(0.4, 0.3, 0.2))
	add_box(Vector3(-1.2, 1.19, -4.36), Vector3(0.08, 0.04, 0.04), Color(0.95, 0.95, 0.92))
	add_box(Vector3(1.1, 1.2, -4.36), Vector3(0.22, 0.07, 0.08), Color(0.3, 0.32, 0.36))
	add_label(Vector3(0, 2.05, -4.39), "f(x) = ax² + bx + c", 40, Color(0.93, 0.95, 0.9), 0.0082, false)
	add_label(Vector3(-1.05, 1.59, -4.39), "二次函数 · 顶点式", 28, Color(0.86, 0.92, 0.86), 0.0075, false)
	add_label(Vector3(1.05, 1.59, -4.39), "y = a(x - h)² + k", 28, Color(0.92, 0.86, 0.6), 0.0075, false)
	add_label(Vector3(0, 2.60, -4.39), "好好学习  天天向上", 44, Color(1.0, 0.9, 0.66), 0.0095, false)
	# 挂钟（放学后：5:40）
	add_box(Vector3(2.95, 2.15, -4.44), Vector3(0.56, 0.56, 0.07), Color(0.9, 0.9, 0.88))
	add_box(Vector3(2.95, 2.15, -4.40), Vector3(0.46, 0.46, 0.04), Color(0.96, 0.96, 0.94))
	add_box(Vector3(2.95, 2.05, -4.37), Vector3(0.03, 0.2, 0.02), Color(0.12, 0.12, 0.14))
	add_box(Vector3(2.87, 2.15, -4.37), Vector3(0.18, 0.03, 0.02), Color(0.12, 0.12, 0.14))
	add_label(Vector3(2.95, 1.72, -4.39), "17:40", 26, Color(0.96, 0.94, 0.86), 0.0075, false)

	# 讲台（5.2m×1.5m×0.20m；西移 0.25m 给东侧前门留出 0.95m 出入通道）+ 讲桌
	add_solid_box(Vector3(-0.25, 0.10, -3.72), Vector3(5.2, 0.20, 1.5), C_WOOD)
	add_solid_box(Vector3(0, 0.59, -3.52), Vector3(1.2, 0.78, 0.5), C_WOOD_D)
	add_box(Vector3(0, 1.0, -3.52), Vector3(1.3, 0.06, 0.58), Color(0.56, 0.42, 0.28))
	add_box(Vector3(-0.28, 1.06, -3.52), Vector3(0.34, 0.06, 0.26), Color(0.3, 0.48, 0.64))
	add_box(Vector3(0.12, 1.06, -3.55), Vector3(0.2, 0.07, 0.14), Color(0.86, 0.82, 0.7))
	add_box(Vector3(0.42, 1.12, -3.48), Vector3(0.1, 0.2, 0.1), Color(0.78, 0.36, 0.3))


# ---------------------------------------------------------------- 东墙：前门 + 走廊窗 + 后门 + 卫生角

func _door_visual(z: float) -> void:
	var inner := 3.3
	var px := inner - 0.05
	var fx := inner - 0.07
	add_box(Vector3(fx, 1.1, z - 0.545), Vector3(0.12, 2.2, 0.09), C_WOOD)
	add_box(Vector3(fx, 1.1, z + 0.545), Vector3(0.12, 2.2, 0.09), C_WOOD)
	add_box(Vector3(fx, 2.15, z), Vector3(0.12, 0.1, 1.18), C_WOOD)
	add_box(Vector3(fx, 2.45, z), Vector3(0.05, 0.5, 0.96), C_WIN_IN, 0.35)
	add_box(Vector3(fx, 2.72, z), Vector3(0.12, 0.07, 1.18), C_WOOD)
	add_box(Vector3(fx, 2.45, z - 0.24), Vector3(0.08, 0.5, 0.04), C_WOOD)
	add_box(Vector3(fx, 2.45, z + 0.24), Vector3(0.08, 0.5, 0.04), C_WOOD)
	add_box(Vector3(px, 1.05, z), Vector3(0.07, 2.1, 0.96), C_WOOD_D)
	add_box(Vector3(px - 0.04, 1.05, z), Vector3(0.025, 1.9, 0.82), Color(0.4, 0.28, 0.18))
	add_box(Vector3(px - 0.055, 1.62, z + 0.20), Vector3(0.025, 0.62, 0.26), C_SKY, 0.4)
	add_box(Vector3(px - 0.045, 1.62, z + 0.20), Vector3(0.015, 0.70, 0.34), C_WOOD)
	add_box(Vector3(px - 0.07, 1.02, z - 0.32), Vector3(0.05, 0.14, 0.06), Color(0.82, 0.72, 0.42))


func _build_door_and_east() -> void:
	_door_visual(DOOR_Z[0])
	add_plane(Vector3(2.80, 0.012, DOOR_Z[0]), Vector2(0.7, 1.0), Color(0.34, 0.3, 0.27))
	for cz in CORR_WINDOW_Z:
		_window_z(WALL_CX, cz, -1.0, CORR_WIN_W, CORR_WIN_H, 0.9, C_WIN_IN, 0.35)
	_door_visual(DOOR_Z[1])
	add_plane(Vector3(2.80, 0.012, DOOR_Z[1]), Vector2(0.7, 1.0), Color(0.34, 0.3, 0.27))
	# 卫生角（西南角）：书柜 + 扫把 + 水桶
	add_solid_box(Vector3(-3.0, 0.5, 4.15), Vector3(0.5, 1.0, 0.45), C_WOOD)
	add_box(Vector3(-3.0, 1.02, 4.15), Vector3(0.54, 0.05, 0.49), Color(0.56, 0.42, 0.28))
	add_box(Vector3(-3.06, 0.9, 4.08), Vector3(0.06, 0.7, 0.3), Color(0.3, 0.5, 0.66))
	add_box(Vector3(-3.06, 0.86, 4.20), Vector3(0.06, 0.62, 0.24), Color(0.72, 0.42, 0.36))
	add_box(Vector3(-2.90, 0.72, 4.30), Vector3(0.05, 1.2, 0.05), Color(0.62, 0.5, 0.34))
	add_box(Vector3(-2.90, 0.1, 4.28), Vector3(0.28, 0.2, 0.28), Color(0.36, 0.52, 0.56))
	add_box(Vector3(-2.90, 0.06, 4.18), Vector3(0.24, 0.12, 0.24), Color(0.5, 0.54, 0.58))


# ---------------------------------------------------------------- 课桌椅（合并网格）

func _build_desks() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ci in COL_X.size():
		for ri in ROW_Z.size():
			var x: float = COL_X[ci]
			var z: float = ROW_Z[ri]
			_mesh_box(st, Vector3(x, 0.74, z), Vector3(DESK_W, 0.04, DESK_D), C_DESK)
			_mesh_box(st, Vector3(x, 0.62, z), Vector3(0.48, 0.14, 0.32), C_DESK_BOX)
			for lx in [-0.24, 0.24]:
				for lz in [-0.16, 0.16]:
					_mesh_box(st, Vector3(x + lx, 0.36, z + lz), Vector3(0.035, 0.72, 0.035), C_METAL)
			var cz := z + CHAIR_OFFSET
			_mesh_box(st, Vector3(x, 0.44, cz), Vector3(0.42, 0.035, 0.36), C_CHAIR)
			_mesh_box(st, Vector3(x, 0.68, cz + 0.18), Vector3(0.42, 0.34, 0.035), C_CHAIR)
			for lx in [-0.16, 0.16]:
				_mesh_box(st, Vector3(x + lx, 0.58, cz + 0.18), Vector3(0.03, 0.3, 0.03), C_METAL)
				for lz in [-0.15, 0.15]:
					_mesh_box(st, Vector3(x + lx, 0.22, cz + lz), Vector3(0.03, 0.44, 0.03), C_METAL)
			if (ci + ri) % 3 == 0:
				_mesh_box(st, Vector3(x - 0.10, 0.785, z), Vector3(0.24, 0.05, 0.3), Color(0.3, 0.5, 0.66))
			elif (ci + ri) % 3 == 1:
				_mesh_box(st, Vector3(x + 0.08, 0.78, z + 0.02), Vector3(0.26, 0.04, 0.28), Color(0.72, 0.42, 0.36))
				_mesh_box(st, Vector3(x + 0.08, 0.82, z + 0.02), Vector3(0.22, 0.04, 0.24), Color(0.9, 0.88, 0.8))
			else:
				_mesh_box(st, Vector3(x - 0.04, 0.785, z - 0.02), Vector3(0.32, 0.05, 0.24), Color(0.86, 0.84, 0.76))
			obstacles.append(Rect2(x - DESK_W * 0.5, z - DESK_D * 0.5, DESK_W, DESK_D))
	obstacles.append(Rect2(-2.85, -4.47, 5.2, 1.5))
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.name = "DesksMesh"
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


# ---------------------------------------------------------------- 打扫道具（值日）

func _build_clean_props() -> void:
	# 扫帚（斜靠在前门旁）
	add_box(Vector3(3.08, 0.55, -2.75), Vector3(0.05, 1.1, 0.05), Color(0.62, 0.5, 0.34))
	add_box(Vector3(3.0, 0.08, -2.68), Vector3(0.34, 0.14, 0.16), Color(0.78, 0.66, 0.36))
	# 水桶 + 拖把（东侧过道）
	add_box(Vector3(2.88, 0.2, 1.35), Vector3(0.36, 0.4, 0.36), Color(0.34, 0.52, 0.62))
	add_box(Vector3(2.88, 0.41, 1.35), Vector3(0.4, 0.04, 0.4), Color(0.5, 0.68, 0.78))
	add_box(Vector3(3.05, 0.85, 1.42), Vector3(0.045, 1.3, 0.045), Color(0.66, 0.54, 0.36))
	add_box(Vector3(3.05, 0.1, 1.42), Vector3(0.26, 0.16, 0.26), Color(0.72, 0.72, 0.7))
	# 垃圾袋（讲台边）+ 簸箕
	add_box(Vector3(-1.95, 0.22, -2.70), Vector3(0.5, 0.44, 0.46), Color(0.14, 0.15, 0.17))
	add_box(Vector3(-1.95, 0.45, -2.70), Vector3(0.56, 0.06, 0.52), Color(0.2, 0.22, 0.25))
	add_box(Vector3(-2.85, 0.06, 1.35), Vector3(0.32, 0.08, 0.36), Color(0.4, 0.56, 0.66))
	add_box(Vector3(-2.85, 0.2, 1.17), Vector3(0.32, 0.06, 0.04), Color(0.4, 0.56, 0.66))


# ---------------------------------------------------------------- 灯光（黄昏）

func _build_lights() -> void:
	for p in [Vector3(-1.8, 2.65, -2.0), Vector3(1.8, 2.65, -2.0), Vector3(-1.8, 2.65, 1.6), Vector3(1.8, 2.65, 1.6)]:
		add_omni(p, Color(1.0, 0.84, 0.66), 0.78, 9.0)
	# 西窗透进来的夕阳
	add_omni(Vector3(-2.8, 2.0, 0.0), Color(1.0, 0.62, 0.4), 0.6, 7.0)
