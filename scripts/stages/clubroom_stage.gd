class_name ClubroomStage
extends StageBase
## 第一章 · 社团活动室（镜门所在）
## 小房间 7.2×5.8m：中央一面一人高的旧穿衣镜（镜面泛光、左下角贴着金属装置「镜钥」）；
## 课桌椅推到墙边、储物柜、窗帘、纸箱；主角走近镜子 → 触碰 → 被吸入镜中世界。

const MIRROR_POS := Vector3(0.0, 0.0, -1.55)   # 镜子正前方地面位置
const TOUCH_DIST := 1.55
const EXIT_Z := 2.05          # 南侧门口（离开社团教室触发线）
const EXIT_HALF_X := 0.95
const WALK_BOUNDS := Rect2(-3.25, -2.2, 6.5, 4.7)   # z 最大 2.5m：留出走到南门离开的空间

var _mirror_mat: StandardMaterial3D = null
var _device_light: MeshInstance3D = null
var _t := 0.0


func _ready() -> void:
	if baked:
		bind_baked()
		return
	player_model = "res://assets/models/characters/lin_zhou.glb"
	bgm = "bgm_town.mp3"
	spawn_point = Vector3(0.0, 0.0, 1.5)
	walk_bounds = WALK_BOUNDS

	add_env(Color(0.035, 0.04, 0.075), Color(0.72, 0.76, 0.9), 0.5)

	# 固定机位：整间社团教室一屏可见
	cam_offset = Vector3(0.0, 11.4, 5.5)
	cam_look_offset = Vector3(0.0, 0.75, -0.4)
	var anchor := Node3D.new()
	anchor.name = "CamAnchor"
	anchor.position = Vector3(0.0, 0.0, -0.35)
	add_child(anchor)
	cam_anchor = anchor

	# 地板 + 底座
	add_box(Vector3(0, -0.09, -0.3), Vector3(8.2, 0.16, 6.8), Color(0.1, 0.09, 0.09))
	add_plane(Vector3(0, 0, -0.3), Vector2(7.2, 5.8), Color(0.4, 0.3, 0.22))
	# 地板木纹条
	for i in 8:
		add_plane(Vector3(-3.15 + i * 0.9, 0.004, -0.3), Vector2(0.03, 5.8), Color(0.32, 0.24, 0.17))

	_build_walls()
	_build_mirror()
	_build_furniture()
	_build_lights()


func _build_walls() -> void:
	# 北墙 z=-3.2（高 2.8，带一扇窗）
	add_solid_box(Vector3(0, 1.4, -3.2), Vector3(7.44, 2.8, 0.24), Color(0.66, 0.62, 0.54))
	add_box(Vector3(0, 2.84, -3.2), Vector3(7.5, 0.1, 0.34), Color(0.34, 0.3, 0.26))
	add_box(Vector3(-2.2, 1.75, -3.06), Vector3(1.5, 1.2, 0.06), Color(0.14, 0.2, 0.4), 0.4)
	add_box(Vector3(-2.2, 1.75, -3.02), Vector3(0.06, 1.3, 0.05), Color(0.74, 0.72, 0.66))
	add_box(Vector3(-2.2, 1.75, -3.02), Vector3(1.6, 0.06, 0.05), Color(0.74, 0.72, 0.66))
	add_box(Vector3(-2.2, 2.38, -3.0), Vector3(1.76, 0.08, 0.12), Color(0.4, 0.34, 0.28))
	add_box(Vector3(-2.2, 1.1, -3.0), Vector3(1.76, 0.08, 0.14), Color(0.4, 0.34, 0.28))
	# 东/西墙：全高 2.8m（与普通教室一致；作者手改版曾把两侧墙加高，此处统一为标准墙高）
	add_solid_box(Vector3(-3.62, 1.4, -0.3), Vector3(0.24, 2.8, 5.84), Color(0.72, 0.68, 0.6))
	add_box(Vector3(-3.62, 2.84, -0.3), Vector3(0.34, 0.06, 5.9), Color(0.3, 0.28, 0.24))
	add_solid_box(Vector3(3.62, 1.4, -0.3), Vector3(0.24, 2.8, 5.84), Color(0.72, 0.68, 0.6))
	add_box(Vector3(3.62, 2.84, -0.3), Vector3(0.34, 0.06, 5.9), Color(0.3, 0.28, 0.24))
	# 南墙（镜头同侧矮剖切 1.05m + 压顶；南门出口判定由 EXIT_Z 负责）
	add_solid_box(Vector3(0, 0.525, 2.62), Vector3(7.44, 1.05, 0.16), Color(0.72, 0.68, 0.6))
	add_box(Vector3(0, 1.08, 2.62), Vector3(7.5, 0.06, 0.24), Color(0.3, 0.28, 0.24))
	# 南门口地垫（提示出口位置）
	add_plane(Vector3(0, 0.012, 2.2), Vector2(1.4, 0.8), Color(0.3, 0.26, 0.24))


func _build_mirror() -> void:
	# 镜子底座 + 镜框（1.3 宽 × 2.25 高）
	add_box(Vector3(0, 0.06, -1.95), Vector3(1.6, 0.12, 0.7), Color(0.24, 0.18, 0.13))
	add_box(Vector3(0, 1.22, -2.0), Vector3(1.36, 2.26, 0.1), Color(0.3, 0.21, 0.14))
	add_box(Vector3(0, 1.22, -2.06), Vector3(1.5, 2.4, 0.08), Color(0.24, 0.17, 0.11))
	# 镜面（泛光）
	_mirror_mat = StandardMaterial3D.new()
	_mirror_mat.albedo_color = Color(0.62, 0.78, 0.95)
	_mirror_mat.emission_enabled = true
	_mirror_mat.emission = Color(0.5, 0.72, 0.98)
	_mirror_mat.emission_energy_multiplier = 0.7
	_mirror_mat.roughness = 0.15
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.12, 2.02, 0.04)
	mi.name = "MirrorSurface"
	mi.mesh = bm
	mi.material_override = _mirror_mat
	mi.position = Vector3(0, 1.22, -1.93)
	add_child(mi)
	# 镜面水波纹（几道横纹）
	for i in 4:
		add_box(Vector3(0, 0.62 + i * 0.4, -1.9), Vector3(0.92, 0.025, 0.01), Color(0.78, 0.9, 1.0), 1.2)
	# 镜钥装置（镜面左下角）+ 指示灯
	add_box(Vector3(-0.42, 0.4, -1.88), Vector3(0.18, 0.22, 0.07), Color(0.3, 0.33, 0.38))
	add_box(Vector3(-0.42, 0.44, -1.84), Vector3(0.06, 0.06, 0.03), Color(0.4, 0.9, 0.6))
	_device_light = add_box(Vector3(-0.42, 0.35, -1.84), Vector3(0.1, 0.04, 0.02), Color(0.4, 1.0, 0.7), 2.0)
	_device_light.name = "DeviceLight"
	add_label(Vector3(0.0, 2.56, -1.98), "镜界 · 镜门", 28, Color(0.72, 0.88, 1.0), 0.008, true)


func _build_furniture() -> void:
	# 课桌（推到西侧墙边，台面顶 0.72m；作者手改版把桌子加高到 ~0.72m，此处按标准桌高落实）
	add_solid_box(Vector3(-2.55, 0.69, -0.9), Vector3(0.7, 0.06, 1.5), Color(0.62, 0.48, 0.32))
	add_box(Vector3(-2.55, 0.52, -0.9), Vector3(0.6, 0.28, 1.36), Color(0.42, 0.32, 0.22))
	for lz in [-1.55, -0.25]:
		add_box(Vector3(-2.85, 0.35, lz), Vector3(0.05, 0.7, 0.05), Color(0.3, 0.32, 0.36))
		add_box(Vector3(-2.25, 0.35, lz), Vector3(0.05, 0.7, 0.05), Color(0.3, 0.32, 0.36))
	# 椅子（座面 0.44m / 靠背 0.72m）
	add_box(Vector3(-2.9, 0.44, 0.35), Vector3(0.4, 0.04, 0.4), Color(0.56, 0.44, 0.3))
	add_box(Vector3(-3.1, 0.72, 0.35), Vector3(0.04, 0.4, 0.4), Color(0.56, 0.44, 0.3))
	for lx in [-0.16, 0.16]:
		for lz in [-0.16, 0.16]:
			add_box(Vector3(-2.9 + lx, 0.17, 0.35 + lz), Vector3(0.035, 0.34, 0.035), Color(0.3, 0.32, 0.36))
	# 东侧储物柜 + 纸箱 + 海报
	add_solid_box(Vector3(3.15, 0.8, -1.6), Vector3(0.6, 1.6, 1.6), Color(0.46, 0.36, 0.26))
	for i in 3:
		add_box(Vector3(2.84, 0.45 + i * 0.45, -1.6), Vector3(0.03, 0.36, 1.4), Color(0.56, 0.45, 0.33))
	add_box(Vector3(2.95, 0.25, 0.1), Vector3(0.55, 0.5, 0.55), Color(0.62, 0.5, 0.34))
	add_box(Vector3(2.8, 0.62, 0.2), Vector3(0.4, 0.3, 0.4), Color(0.68, 0.56, 0.38))
	add_box(Vector3(1.6, 1.6, -3.06), Vector3(1.1, 0.8, 0.04), Color(0.78, 0.72, 0.58))
	add_box(Vector3(1.6, 1.7, -3.03), Vector3(0.7, 0.3, 0.02), Color(0.72, 0.34, 0.3))
	add_box(Vector3(1.6, 1.4, -3.03), Vector3(0.84, 0.14, 0.02), Color(0.3, 0.42, 0.56))
	# 窗帘（北窗两侧）
	add_box(Vector3(-2.95, 1.8, -3.02), Vector3(0.18, 1.7, 0.1), Color(0.5, 0.44, 0.4))
	add_box(Vector3(-1.45, 1.8, -3.02), Vector3(0.18, 1.7, 0.1), Color(0.5, 0.44, 0.4))
	# 垃圾桶
	add_box(Vector3(-3.1, 0.24, 1.9), Vector3(0.36, 0.48, 0.36), Color(0.3, 0.36, 0.42))


func _build_lights() -> void:
	add_omni(Vector3(0.0, 2.6, 0.6), Color(1.0, 0.9, 0.78), 0.62, 8.0)
	add_omni(Vector3(0.0, 1.6, -1.5), Color(0.55, 0.78, 1.0), 0.95, 5.5)
	add_omni(Vector3(-2.2, 1.8, -2.6), Color(0.45, 0.6, 1.0), 0.4, 4.5)


func _process(delta: float) -> void:
	_t += delta
	if _mirror_mat != null:
		_mirror_mat.emission_energy_multiplier = 0.7 + 0.12 * sin(_t * 2.4)
	if _device_light != null:
		_device_light.visible = sin(_t * 6.0) > -0.3


## 烘焙场景加载后：重新绑定镜面材质与镜钥指示灯（并修正南门可走范围）
func bind_baked() -> void:
	super.bind_baked()
	walk_bounds = WALK_BOUNDS
	var ms := get_node_or_null("MirrorSurface") as MeshInstance3D
	if ms != null:
		_mirror_mat = ms.material_override as StandardMaterial3D
	_device_light = get_node_or_null("DeviceLight") as MeshInstance3D
