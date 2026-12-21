class_name ClassroomCleanStage
extends StageBase
## 第一章 · 教室（第一天 · 放学后打扫）
## 沿用高二（2）班教室沙盘：6×5 课桌椅（合并 DesksMesh）、黑板、讲台、西墙三窗（黄昏）、东墙前门；
## 放学后没有学生，灯光偏黄昏暖色；地上放着扫帚 / 水桶 / 垃圾袋（值日打扫）。

const SEAT_POINT := Vector3(-4.12, 0.0, 1.3)     # 主角座位旁（西侧过道）
const DOOR_POINT := Vector3(4.1, 0.0, -1.65)     # 教室前门（东墙，离开点）
const BACK_DOOR_POINT := Vector3(4.1, 0.0, 3.25) # 教室后门（东墙南段）

const COL_X := [-3.3, -2.05, -0.8, 0.45, 1.7, 2.95]
const ROW_Z := [-1.0, 0.15, 1.3, 2.45, 3.6]
const DESK_W := 0.6
const DESK_D := 0.42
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
const C_SKY := Color(0.98, 0.62, 0.38)   # 黄昏窗外


func _ready() -> void:
	if baked:
		bind_baked()   # 场景几何/灯光已保存在 scenes/maps/classroom_clean.tscn
		return
	player_model = "res://assets/models/characters/lin_zhou.glb"
	bgm = "bgm_town.mp3"
	if spawn_point == Vector3.ZERO:
		spawn_point = SEAT_POINT
	walk_bounds = Rect2(-4.55, -3.55, 9.1, 7.55)

	add_env(Color(0.05, 0.05, 0.08), Color(1.0, 0.84, 0.7), 0.5)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, 118.0, 0.0)
	sun.light_energy = 0.32
	sun.light_color = Color(1.0, 0.72, 0.5)
	add_child(sun)

	# 固定区域机位：整间教室一屏可见
	cam_offset = Vector3(0.0, 12.8, 6.1)
	cam_look_offset = Vector3(0.0, 0.7, -0.5)
	var anchor := Node3D.new()
	anchor.name = "CamAnchor"
	anchor.position = Vector3(0.0, 0.0, 0.25)
	add_child(anchor)
	cam_anchor = anchor

	# 沙盘底座 + 地板
	add_box(Vector3(0, -0.09, 0.2), Vector3(10.5, 0.16, 8.9), Color(0.12, 0.11, 0.10))
	add_plane(Vector3(0, 0, 0.2), Vector2(9.6, 8.0), C_FLOOR)
	add_plane(Vector3(0, 0.006, -2.9), Vector2(9.6, 1.8), Color(0.44, 0.35, 0.26))

	_build_walls()
	_build_board()
	_build_door_and_east()
	_build_desks()
	_build_clean_props()
	_build_lights()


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
	_wall_x(-3.8, -4.8, 4.8, 2.8, 0.24, C_WALL_EXT)
	add_box(Vector3(0, 2.84, -3.8), Vector3(9.84, 0.1, 0.34), Color(0.44, 0.38, 0.32))
	_wall_z(-4.8, -3.8, 4.2, 2.8, 0.24, C_WALL_EXT)
	add_box(Vector3(-4.8, 2.84, 0.2), Vector3(0.34, 0.1, 8.24), Color(0.44, 0.38, 0.32))
	_wall_z(4.8, -3.8, 4.2, 2.8, 0.24, C_WALL_EXT)
	add_box(Vector3(4.8, 2.84, 0.2), Vector3(0.34, 0.1, 8.24), Color(0.44, 0.38, 0.32))
	# 南墙：矮剖切墙
	_wall_x(4.2, -4.8, 4.8, 1.05, 0.12, C_WALL, true)
	add_box(Vector3(0, 0.98, 4.2), Vector3(9.6, 0.05, 0.18), C_CAP)

	# 西墙三扇大窗（黄昏）+ 窗框 + 窗帘
	for wz in [-2.0, 0.3, 2.6]:
		add_box(Vector3(-4.65, 1.68, wz), Vector3(0.06, 1.42, 1.66), C_SKY, 0.5)
		add_box(Vector3(-4.6, 1.68, wz), Vector3(0.05, 1.5, 0.07), Color(0.86, 0.88, 0.9))
		add_box(Vector3(-4.6, 1.68, wz), Vector3(0.05, 0.07, 1.74), Color(0.86, 0.88, 0.9))
		add_box(Vector3(-4.6, 1.68, wz - 0.42), Vector3(0.05, 1.42, 0.04), Color(0.86, 0.88, 0.9))
		add_box(Vector3(-4.6, 1.68, wz + 0.42), Vector3(0.05, 1.42, 0.04), Color(0.86, 0.88, 0.9))
		add_box(Vector3(-4.58, 0.95, wz), Vector3(0.14, 0.07, 1.86), Color(0.82, 0.78, 0.7))
		add_box(Vector3(-4.56, 1.7, wz - 0.95), Vector3(0.08, 1.7, 0.22), Color(0.78, 0.74, 0.64))
		add_box(Vector3(-4.56, 1.7, wz + 0.95), Vector3(0.08, 1.7, 0.22), Color(0.78, 0.74, 0.64))


# ---------------------------------------------------------------- 黑板 / 讲台

func _build_board() -> void:
	add_box(Vector3(0, 1.55, -3.66), Vector3(4.4, 1.15, 0.06), C_BOARD)
	add_box(Vector3(0, 2.15, -3.65), Vector3(4.56, 0.09, 0.1), C_WOOD)
	add_box(Vector3(0, 0.95, -3.65), Vector3(4.56, 0.09, 0.1), C_WOOD)
	add_box(Vector3(-2.24, 1.55, -3.65), Vector3(0.09, 1.24, 0.1), C_WOOD)
	add_box(Vector3(2.24, 1.55, -3.65), Vector3(0.09, 1.24, 0.1), C_WOOD)
	add_box(Vector3(0, 0.9, -3.56), Vector3(3.8, 0.05, 0.14), Color(0.4, 0.3, 0.2))
	add_box(Vector3(-1.2, 0.94, -3.56), Vector3(0.08, 0.04, 0.04), Color(0.95, 0.95, 0.92))
	add_box(Vector3(1.1, 0.95, -3.56), Vector3(0.22, 0.07, 0.08), Color(0.3, 0.32, 0.36))
	add_label(Vector3(0, 1.8, -3.61), "f(x) = ax² + bx + c", 40, Color(0.93, 0.95, 0.9), 0.0082, false)
	add_label(Vector3(-1.05, 1.34, -3.61), "二次函数 · 顶点式", 28, Color(0.86, 0.92, 0.86), 0.0075, false)
	add_label(Vector3(1.05, 1.34, -3.61), "y = a(x - h)² + k", 28, Color(0.92, 0.86, 0.6), 0.0075, false)
	add_label(Vector3(0, 2.42, -3.65), "好好学习  天天向上", 44, Color(1.0, 0.9, 0.66), 0.0095, false)
	# 挂钟（放学后：5:40）
	add_box(Vector3(3.5, 2.15, -3.65), Vector3(0.56, 0.56, 0.07), Color(0.9, 0.9, 0.88))
	add_box(Vector3(3.5, 2.15, -3.61), Vector3(0.46, 0.46, 0.04), Color(0.96, 0.96, 0.94))
	add_box(Vector3(3.5, 2.05, -3.58), Vector3(0.03, 0.2, 0.02), Color(0.12, 0.12, 0.14))
	add_box(Vector3(3.42, 2.15, -3.58), Vector3(0.18, 0.03, 0.02), Color(0.12, 0.12, 0.14))
	add_label(Vector3(3.5, 1.72, -3.6), "17:40", 26, Color(0.96, 0.94, 0.86), 0.0075, false)

	# 讲台 + 讲桌
	add_solid_box(Vector3(0, 0.08, -3.0), Vector3(2.6, 0.16, 1.2), C_WOOD)
	add_solid_box(Vector3(0, 0.55, -2.95), Vector3(1.2, 0.78, 0.5), C_WOOD_D)
	add_box(Vector3(0, 0.96, -2.95), Vector3(1.3, 0.06, 0.58), Color(0.56, 0.42, 0.28))
	add_box(Vector3(-0.28, 1.02, -2.95), Vector3(0.34, 0.06, 0.26), Color(0.3, 0.48, 0.64))
	add_box(Vector3(0.12, 1.02, -2.98), Vector3(0.2, 0.07, 0.14), Color(0.86, 0.82, 0.7))
	add_box(Vector3(0.42, 1.08, -2.9), Vector3(0.1, 0.2, 0.1), Color(0.78, 0.36, 0.3))


# ---------------------------------------------------------------- 东墙：前门 + 学习园地 + 后门 + 卫生角

## 一扇门（门板 + 门框 + 门把手，位于东墙 x=4.66 的 z 处）
func _door_visual(z: float) -> void:
	add_box(Vector3(4.66, 1.05, z), Vector3(0.12, 2.1, 1.06), C_WOOD_D)
	add_box(Vector3(4.6, 1.05, z), Vector3(0.04, 1.9, 0.86), Color(0.4, 0.28, 0.18))
	add_box(Vector3(4.56, 1.02, z + 0.37), Vector3(0.06, 0.14, 0.06), Color(0.82, 0.72, 0.42))
	add_box(Vector3(4.66, 2.24, z), Vector3(0.2, 0.16, 1.3), C_WOOD)
	add_box(Vector3(4.66, 1.05, z - 0.63), Vector3(0.2, 2.2, 0.14), C_WOOD)
	add_box(Vector3(4.66, 1.05, z + 0.63), Vector3(0.2, 2.2, 0.14), C_WOOD)


func _build_door_and_east() -> void:
	# 前门（东墙 z -2.2..-1.1）+ 门内脚垫
	_door_visual(-1.65)
	add_plane(Vector3(4.2, 0.012, -1.65), Vector2(0.7, 1.0), Color(0.34, 0.3, 0.27))
	# 学习园地（东墙中部，前门与后门之间）
	add_box(Vector3(4.66, 1.55, 0.5), Vector3(0.06, 1.1, 1.6), Color(0.22, 0.36, 0.28))
	add_box(Vector3(4.64, 1.55, 0.5), Vector3(0.04, 1.0, 1.5), Color(0.3, 0.44, 0.34))
	for i in 6:
		var pz := -0.1 + (i % 3) * 0.5
		var py: float = 1.32 + floorf(float(i) / 3.0) * 0.5
		var pc: Color = [Color(0.92, 0.9, 0.82), Color(0.86, 0.78, 0.62), Color(0.8, 0.88, 0.92)][i % 3]
		add_box(Vector3(4.61, py, pz), Vector3(0.03, 0.34, 0.36), pc)
	# 后门（东墙 z 2.7..3.8）+ 门内脚垫
	_door_visual(3.25)
	add_plane(Vector3(4.2, 0.012, 3.25), Vector2(0.7, 1.0), Color(0.34, 0.3, 0.27))
	# 卫生角（西南角）：书柜 + 扫把 + 水桶
	add_solid_box(Vector3(-4.38, 0.5, 3.78), Vector3(0.55, 1.0, 0.5), C_WOOD)
	add_box(Vector3(-4.38, 1.02, 3.78), Vector3(0.59, 0.05, 0.54), Color(0.56, 0.42, 0.28))
	add_box(Vector3(-4.3, 0.9, 3.72), Vector3(0.06, 0.7, 0.3), Color(0.3, 0.5, 0.66))
	add_box(Vector3(-4.3, 0.86, 3.86), Vector3(0.06, 0.62, 0.24), Color(0.72, 0.42, 0.36))
	add_box(Vector3(-4.12, 0.72, 3.98), Vector3(0.05, 1.2, 0.05), Color(0.62, 0.5, 0.34))
	add_box(Vector3(-4.12, 0.1, 3.96), Vector3(0.3, 0.2, 0.3), Color(0.36, 0.52, 0.56))
	add_box(Vector3(-4.12, 0.06, 3.86), Vector3(0.26, 0.12, 0.26), Color(0.5, 0.54, 0.58))


# ---------------------------------------------------------------- 课桌椅（合并网格）

func _build_desks() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ci in COL_X.size():
		for ri in ROW_Z.size():
			var x: float = COL_X[ci]
			var z: float = ROW_Z[ri]
			_mesh_box(st, Vector3(x, 0.74, z), Vector3(DESK_W, 0.04, DESK_D), C_DESK)
			_mesh_box(st, Vector3(x, 0.62, z), Vector3(0.52, 0.14, 0.34), C_DESK_BOX)
			for lx in [-0.26, 0.26]:
				for lz in [-0.17, 0.17]:
					_mesh_box(st, Vector3(x + lx, 0.36, z + lz), Vector3(0.035, 0.72, 0.035), C_METAL)
			var cz := z + CHAIR_OFFSET
			_mesh_box(st, Vector3(x, 0.44, cz), Vector3(0.38, 0.035, 0.36), C_CHAIR)
			_mesh_box(st, Vector3(x, 0.68, cz + 0.18), Vector3(0.38, 0.34, 0.035), C_CHAIR)
			for lx in [-0.15, 0.15]:
				_mesh_box(st, Vector3(x + lx, 0.58, cz + 0.18), Vector3(0.03, 0.3, 0.03), C_METAL)
				for lz in [-0.15, 0.15]:
					_mesh_box(st, Vector3(x + lx, 0.22, cz + lz), Vector3(0.03, 0.44, 0.03), C_METAL)
			if (ci + ri) % 3 == 0:
				_mesh_box(st, Vector3(x - 0.12, 0.785, z), Vector3(0.22, 0.05, 0.3), Color(0.3, 0.5, 0.66))
			elif (ci + ri) % 3 == 1:
				_mesh_box(st, Vector3(x + 0.1, 0.78, z + 0.02), Vector3(0.24, 0.04, 0.28), Color(0.72, 0.42, 0.36))
			else:
				_mesh_box(st, Vector3(x - 0.05, 0.785, z - 0.02), Vector3(0.3, 0.05, 0.24), Color(0.86, 0.84, 0.76))
			obstacles.append(Rect2(x - DESK_W * 0.5, z - DESK_D * 0.5, DESK_W, DESK_D))
	obstacles.append(Rect2(-1.3, -3.6, 2.6, 1.2))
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
	add_box(Vector3(4.3, 0.55, -0.65), Vector3(0.05, 1.1, 0.05), Color(0.62, 0.5, 0.34))
	add_box(Vector3(4.3, 0.08, -0.58), Vector3(0.34, 0.14, 0.16), Color(0.78, 0.66, 0.36))
	# 水桶 + 拖把
	add_box(Vector3(3.7, 0.2, 0.35), Vector3(0.36, 0.4, 0.36), Color(0.34, 0.52, 0.62))
	add_box(Vector3(3.7, 0.41, 0.35), Vector3(0.4, 0.04, 0.4), Color(0.5, 0.68, 0.78))
	add_box(Vector3(3.86, 0.85, 0.42), Vector3(0.045, 1.3, 0.045), Color(0.66, 0.54, 0.36))
	add_box(Vector3(3.86, 0.1, 0.42), Vector3(0.26, 0.16, 0.26), Color(0.72, 0.72, 0.7))
	# 垃圾袋（讲台边）+ 簸箕
	add_box(Vector3(-1.75, 0.22, -2.75), Vector3(0.5, 0.44, 0.46), Color(0.14, 0.15, 0.17))
	add_box(Vector3(-1.75, 0.45, -2.75), Vector3(0.56, 0.06, 0.52), Color(0.2, 0.22, 0.25))
	add_box(Vector3(-2.05, 0.06, 1.9), Vector3(0.32, 0.08, 0.36), Color(0.4, 0.56, 0.66))
	add_box(Vector3(-2.05, 0.2, 1.72), Vector3(0.32, 0.06, 0.04), Color(0.4, 0.56, 0.66))


# ---------------------------------------------------------------- 灯光（黄昏）

func _build_lights() -> void:
	for p in [Vector3(-2.6, 2.6, -1.6), Vector3(2.4, 2.6, -1.6), Vector3(-2.6, 2.6, 1.8), Vector3(2.4, 2.6, 1.8)]:
		add_omni(p, Color(1.0, 0.84, 0.66), 0.78, 9.0)
	# 西窗透进来的夕阳
	add_omni(Vector3(-4.0, 2.0, 0.3), Color(1.0, 0.62, 0.4), 0.6, 7.0)
