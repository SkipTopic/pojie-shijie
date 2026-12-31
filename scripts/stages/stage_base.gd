class_name StageBase
extends Node3D
## 场景基类：几何/灯光/标签/NPC 搭建工具

const FONT_PATH := "res://assets/fonts/fusion-pixel-12px-zh_hans.woff2"
const CHAR_DIR := "res://assets/models/characters/"
const SeasonOutfit := preload("res://scripts/systems/season_outfit.gd")

var npcs: Array[Dictionary] = []   # {id, name, node, pos, radius, prompt}
var wanderers: Array[WandererNpc] = []   # 背景游走 NPC（不可对话，有碰撞）
var decor_npcs: Array[CharacterRig] = []  # 纯装饰立绘/坐姿群演（不可对话、无碰撞）
# 以下配置会随 .tscn 场景一起保存（烘焙地图用）
@export var baked := false        # true = 该场景已烘焙为 scenes/maps/*.tscn（几何/灯光已保存在场景里，不再用代码搭建）
@export var spawn_point := Vector3.ZERO
@export var spawn_yaw := 180.0
@export var walk_bounds := Rect2(-2, -2, 4, 4)
@export var obstacles: Array[Rect2] = []
@export var player_model := "res://assets/models/characters/lin_zhou.glb"
@export var bgm := "bgm_town.mp3"
# 可选镜头覆盖：Vector3.ZERO 表示用 CameraRig 默认值
@export var cam_offset := Vector3.ZERO
@export var cam_look_offset := Vector3.ZERO
@export var cam_anchor: Node3D = null   # 非空时相机固定在锚点（区域固定机位），不跟随玩家
var bake_skip_runtime := false    # 烘焙工具用：只搭静态场景，不生成 NPC/游走者/战斗等运行期对象

var _font: Font = null
var _mat_cache: Dictionary = {}


func font() -> Font:
	if _font == null:
		_font = load(FONT_PATH)
	return _font


func make_mat(color: Color, emission := 0.0) -> StandardMaterial3D:
	var key := "%s_%s" % [color.to_html(), str(emission)]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	m.metallic = 0.0
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	_mat_cache[key] = m
	return m


func add_box(pos: Vector3, size: Vector3, color: Color, emission := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = make_mat(color, emission)
	mi.position = pos
	add_child(mi)
	return mi


func add_plane(pos: Vector3, size: Vector2, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = make_mat(color)
	mi.position = pos
	add_child(mi)
	return mi


func add_label(pos: Vector3, text: String, font_size := 64, color := Color(1, 1, 1), pixel_size := 0.012, billboard := true) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = font()
	l.font_size = font_size
	l.pixel_size = pixel_size
	l.modulate = color
	l.outline_size = 14
	l.outline_modulate = Color(0, 0, 0, 0.9)
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = pos
	add_child(l)
	return l


func add_omni(pos: Vector3, color: Color, energy := 1.2, light_range := 9.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	add_child(l)
	return l


func add_solid_box(pos: Vector3, size: Vector3, color: Color, emission := 0.0, obstacle := true) -> MeshInstance3D:
	var mi := add_box(pos, size, color, emission)
	if obstacle:
		obstacles.append(Rect2(pos.x - size.x * 0.5, pos.z - size.z * 0.5, size.x, size.z))
	return mi


func add_npc(id: String, display_name: String, model_id: String, pos: Vector3, yaw_deg := 0.0, radius := 2.1, prompt := "") -> Dictionary:
	if prompt == "":
		prompt = Loc.t("ui.hud.talk")
	var ps: PackedScene = load(CHAR_DIR + SeasonOutfit.resolve_model_id(model_id) + ".glb")
	var rig := CharacterRig.new()
	rig.name = "Npc_" + id
	rig.position = pos
	rig.rotation_degrees = Vector3(0, yaw_deg, 0)
	add_child(rig)
	var inst: Node3D = ps.instantiate() if ps != null else Node3D.new()
	rig.setup(inst)
	var npc := {"id": id, "name": display_name, "node": rig, "rig": rig, "pos": pos, "radius": radius, "prompt": prompt}
	npcs.append(npc)
	return npc


func add_wanderer(id: String, model_id: String, pos: Vector3, bounds: Rect2, speed := 0.85) -> WandererNpc:
	var w := WandererNpc.new()
	add_child(w)
	w.setup(id, model_id, pos, bounds, speed)
	w.obstacles = obstacles
	w.others = wanderers
	wanderers.append(w)
	return w


## 纯装饰群演（坐姿/站姿，不可对话、不参与交互）：sitting=true 时用坐姿
func add_decor_npc(id: String, model_id: String, pos: Vector3, yaw_deg := 0.0, sitting := false) -> CharacterRig:
	var ps: PackedScene = load(CHAR_DIR + SeasonOutfit.resolve_model_id(model_id) + ".glb")
	var rig := CharacterRig.new()
	rig.name = "Decor_" + id
	rig.position = pos
	rig.rotation_degrees = Vector3(0, yaw_deg, 0)
	add_child(rig)
	var inst: Node3D = ps.instantiate() if ps != null else Node3D.new()
	rig.setup(inst)
	if sitting:
		rig.sitting = true
	decor_npcs.append(rig)
	return rig


func add_env(bg: Color, ambient_color: Color, ambient_energy: float, fog := false, fog_color := Color(0.1, 0.12, 0.2), fog_density := 0.02) -> WorldEnvironment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient_color
	env.ambient_light_energy = ambient_energy
	if fog:
		env.fog_enabled = true
		env.fog_light_color = fog_color
		env.fog_density = fog_density
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	return we


## 烘焙场景（.tscn）加载后调用：恢复运行期引用（子类在 _ready 里先调 super/bind_baked 再绑定自己的动态节点）
func bind_baked() -> void:
	obstacles = obstacles.duplicate()
	if cam_anchor == null:
		cam_anchor = get_node_or_null("CamAnchor") as Node3D
