class_name StoryLocationStage
extends StageBase
## 五卷剧情地点（13 张可走 3D 地图，一个地点一个 scenes/maps/<key>.tscn）
## 由 tools/bake_story_maps.gd 烘焙；静态几何/灯光/材质在场景里，运行期不生成 NPC（由剧情引擎添加）。
## 锚点表 ANCHORS：location_id -> {anchor_name: Vector3(x, 0, z)}，剧情引擎用 anchor_pos(name) 取点。
## 仅做静态几何/陈设/灯光：全部沿用 StageBase 的 add_box/add_plane/add_label/add_omni/add_env；
## 重复密集的墙/课桌/墓碑/座椅用 SurfaceTool 顶点色合并为单个网格（同 classroom_clean 的 DesksMesh）。

const LOCATION_KEYS := [
	"car", "old_school", "old_school_basement", "hospital", "river_park", "graveyard",
	"qingshi_du", "repair_shop", "auditorium", "school_gate", "school_office",
	"street_shop", "mirror_lake",
]

## 地点锚点（地面 y=0；不存在时 anchor_pos 回退 default -> center）
const ANCHORS := {
	"car": {
		"default": Vector3(1.2, 0.0, 2.4),
		"center": Vector3(0.0, 0.0, 1.8),
		"dad": Vector3(-2.6, 0.0, 0.75),
		"door": Vector3(-0.8, 0.0, 0.75),
		"home": Vector3(4.6, 0.0, 2.8),
		"street": Vector3(-4.6, 0.0, 2.6),
		"curb": Vector3(0.6, 0.0, 0.9),
	},
	"old_school": {
		"default": Vector3(0.0, 0.0, 3.75),
		"center": Vector3(0.0, 0.0, 0.6),
		"gate": Vector3(0.0, 0.0, 3.75),
		"guard": Vector3(-1.6, 0.0, 3.6),
		"yard": Vector3(0.0, 0.0, 3.9),
		"hall": Vector3(0.0, 0.0, 2.9),
		"corridor": Vector3(0.0, 0.0, -0.6),
		"classroom": Vector3(-3.0, 0.0, 1.4),
		"clubroom": Vector3(4.4, 0.0, -2.2),
		"mirror": Vector3(5.5, 0.0, -2.4),
	},
	"old_school_basement": {
		"default": Vector3(0.4, 0.0, 3.0),
		"center": Vector3(0.0, 0.0, 0.4),
		"door": Vector3(1.6, 0.0, -2.7),
		"stairs": Vector3(-3.4, 0.0, 2.25),
		"wall": Vector3(-2.8, 0.0, 0.4),
		"corner": Vector3(4.3, 0.0, 1.0),
		"pipe": Vector3(-4.2, 0.0, -1.8),
	},
	"hospital": {
		"default": Vector3(-4.3, 0.0, 2.5),
		"center": Vector3(0.0, 0.0, 2.5),
		"corridor": Vector3(2.6, 0.0, 2.5),
		"clinic": Vector3(-3.5, 0.0, 0.4),
		"desk": Vector3(-3.5, 0.0, -0.25),
		"ward": Vector3(3.6, 0.0, -0.6),
		"bed": Vector3(2.2, 0.0, -1.45),
	},
	"river_park": {
		"default": Vector3(-2.6, 0.0, 2.4),
		"center": Vector3(0.0, 0.0, 2.2),
		"bench": Vector3(-3.2, 0.0, 1.3),
		"river": Vector3(0.6, 0.0, -0.35),
		"stall": Vector3(4.4, 0.0, 3.4),
		"plaza": Vector3(0.4, 0.0, 2.7),
		"tree": Vector3(-5.5, 0.0, 3.2),
	},
	"graveyard": {
		"default": Vector3(0.0, 0.0, 3.8),
		"center": Vector3(0.0, 0.0, 0.8),
		"grave": Vector3(0.0, 0.0, -0.25),
		"steps": Vector3(0.0, 0.0, 3.0),
		"car": Vector3(4.4, 0.0, 3.6),
	},
	"qingshi_du": {
		"default": Vector3(-5.6, 0.0, 3.2),
		"center": Vector3(-2.6, 0.0, 1.2),
		"stone_table": Vector3(-1.4, 0.0, 1.15),
		"river": Vector3(0.7, 0.0, 2.7),
		"steps": Vector3(0.4, 0.0, 3.2),
		"banyan": Vector3(-2.9, 0.0, -1.3),
		"car": Vector3(-6.0, 0.0, 3.3),
	},
	"repair_shop": {
		"default": Vector3(0.0, 0.0, 3.1),
		"center": Vector3(0.0, 0.0, 0.4),
		"shen": Vector3(0.5, 0.0, 1.4),
		"door": Vector3(0.0, 0.0, 3.4),
		"bench": Vector3(-2.9, 0.0, -2.5),
		"bike": Vector3(2.2, 0.0, 2.0),
		"radio": Vector3(-2.1, 0.0, -2.5),
	},
	"auditorium": {
		"default": Vector3(0.0, 0.0, 3.6),
		"center": Vector3(0.0, 0.0, 1.2),
		"door": Vector3(0.0, 0.0, 3.6),
		"stage": Vector3(0.0, 0.0, -1.8),
		"backstage": Vector3(6.2, 0.0, -3.2),
		"parent_seat": Vector3(-3.4, 0.0, -1.8),
		"empty_seat": Vector3(2.8, 0.0, -1.8),
	},
	"school_gate": {
		"default": Vector3(0.0, 0.0, 2.9),
		"center": Vector3(0.0, 0.0, 1.6),
		"gate": Vector3(0.0, 0.0, -0.1),
		"line": Vector3(0.0, 0.0, 1.2),
		"guard": Vector3(-4.0, 0.0, 1.3),
		"building": Vector3(0.0, 0.0, 0.4),
		"board": Vector3(3.9, 0.0, 0.4),
		"tree": Vector3(4.6, 0.0, 1.3),
	},
	"school_office": {
		"default": Vector3(-0.2, 0.0, 2.8),
		"center": Vector3(0.0, 0.0, 1.0),
		"dean": Vector3(-2.2, 0.0, -1.45),
		"door": Vector3(-0.2, 0.0, 1.9),
		"desk": Vector3(-2.2, 0.0, 0.5),
		"corridor": Vector3(-4.0, 0.0, 2.8),
		"corridor_east": Vector3(4.2, 0.0, 2.8),
		"sofa": Vector3(4.9, 0.0, -0.9),
	},
	"street_shop": {
		"default": Vector3(0.5, 0.0, 2.6),
		"center": Vector3(0.0, 0.0, 1.2),
		"wang": Vector3(-0.8, 0.0, -0.85),
		"counter": Vector3(-0.8, 0.0, 0.75),
		"door": Vector3(0.0, 0.0, 1.35),
		"flower": Vector3(2.65, 0.0, 2.15),
		"street": Vector3(4.3, 0.0, 2.9),
		"shelf": Vector3(-2.75, 0.0, -2.9),
	},
	"mirror_lake": {
		"default": Vector3(0.0, 0.0, 3.8),
		"center": Vector3(0.0, 0.0, 0.0),
		"edge": Vector3(0.0, 0.0, 4.3),
		"south": Vector3(0.0, 0.0, 3.8),
		"north": Vector3(0.0, 0.0, -3.8),
		"east": Vector3(3.8, 0.0, 0.0),
		"west": Vector3(-3.8, 0.0, 0.0),
		"reflection": Vector3(0.0, 0.0, -1.7),
		"shard": Vector3(2.8, 0.0, -1.6),
	},
}

## 地点配置：BGM / 可走范围 / 机位（cam_offset.x 必须为 0）
const LOCATION_CFG := {
	"car": {
		"bgm": "bgm_town.mp3",
		"walk_bounds": Rect2(-5.6, 0.4, 11.2, 3.2),
		"cam_offset": Vector3(0.0, 12.6, 6.0), "cam_look_offset": Vector3(0.0, 0.7, -0.5),
	},
	"old_school": {
		"bgm": "bgm_town.mp3",
		"walk_bounds": Rect2(-6.4, -4.0, 12.8, 8.2),
		"cam_offset": Vector3(0.0, 13.4, 6.5), "cam_look_offset": Vector3(0.0, 0.7, -0.5),
	},
	"old_school_basement": {
		"bgm": "bgm_rift.ogg",
		"walk_bounds": Rect2(-5.0, -3.7, 10.0, 7.4),
		"cam_offset": Vector3(0.0, 11.8, 5.6), "cam_look_offset": Vector3(0.0, 0.7, -0.4),
	},
	"hospital": {
		"bgm": "bgm_town.mp3",
		"walk_bounds": Rect2(-6.6, -3.9, 13.2, 7.5),
		"cam_offset": Vector3(0.0, 13.2, 6.2), "cam_look_offset": Vector3(0.0, 0.7, -0.5),
	},
	"river_park": {
		"bgm": "bgm_town.mp3",
		"walk_bounds": Rect2(-7.2, -0.75, 14.4, 5.35),
		"cam_offset": Vector3(0.0, 13.4, 6.5), "cam_look_offset": Vector3(0.0, 0.7, -0.5),
	},
	"graveyard": {
		"bgm": "bgm_town.mp3",
		"walk_bounds": Rect2(-6.4, -4.2, 12.8, 8.4),
		"cam_offset": Vector3(0.0, 13.8, 6.8), "cam_look_offset": Vector3(0.0, 0.7, -0.5),
	},
	"qingshi_du": {
		"bgm": "bgm_town.mp3",
		"walk_bounds": Rect2(-7.0, -4.0, 8.9, 7.8),
		"cam_offset": Vector3(0.0, 13.6, 6.6), "cam_look_offset": Vector3(0.0, 0.7, -0.5),
	},
	"repair_shop": {
		"bgm": "bgm_town.mp3",
		"walk_bounds": Rect2(-4.8, -3.4, 9.6, 7.3),
		"cam_offset": Vector3(0.0, 11.2, 5.3), "cam_look_offset": Vector3(0.0, 0.7, -0.4),
	},
	"auditorium": {
		"bgm": "bgm_town.mp3",
		"walk_bounds": Rect2(-6.3, -4.0, 12.6, 8.1),
		"cam_offset": Vector3(0.0, 13.8, 6.5), "cam_look_offset": Vector3(0.0, 0.7, -0.5),
	},
	"school_gate": {
		"bgm": "bgm_town.mp3",
		"walk_bounds": Rect2(-6.2, -0.2, 12.4, 4.0),
		"cam_offset": Vector3(0.0, 13.4, 6.4), "cam_look_offset": Vector3(0.0, 0.7, -0.5),
	},
	"school_office": {
		"bgm": "bgm_town.mp3",
		"walk_bounds": Rect2(-6.2, -3.8, 12.4, 7.4),
		"cam_offset": Vector3(0.0, 12.8, 6.0), "cam_look_offset": Vector3(0.0, 0.7, -0.5),
	},
	"street_shop": {
		"bgm": "bgm_town.mp3",
		"walk_bounds": Rect2(-5.8, -3.4, 11.6, 6.9),
		"cam_offset": Vector3(0.0, 11.8, 5.5), "cam_look_offset": Vector3(0.0, 0.7, -0.4),
	},
	"mirror_lake": {
		"bgm": "bgm_rift.ogg",
		"walk_bounds": Rect2(-6.5, -4.5, 13.0, 9.0),
		"cam_offset": Vector3(0.0, 14.2, 7.0), "cam_look_offset": Vector3(0.0, 0.7, -0.5),
	},
}

const C_CAP := Color(0.28, 0.25, 0.22)

@export var location_id: String = ""

var _t := 0.0
var _mirror_mat: StandardMaterial3D = null
var _mirror_base := 0.55
var _glow_mat: StandardMaterial3D = null
var _glow_base := 1.6
var _seam_mat: StandardMaterial3D = null
var _flicker_light: OmniLight3D = null
var _shards: Array[Node3D] = []
var _shard_base: Array[Vector3] = []


func _ready() -> void:
	if baked:
		bind_baked()
		return
	var key := location_id
	if key == "" or not ANCHORS.has(key):
		key = "car"
	location_id = key
	_apply_location_cfg(key)
	match key:
		"car": _build_car()
		"old_school": _build_old_school()
		"old_school_basement": _build_old_school_basement()
		"hospital": _build_hospital()
		"river_park": _build_river_park()
		"graveyard": _build_graveyard()
		"qingshi_du": _build_qingshi_du()
		"repair_shop": _build_repair_shop()
		"auditorium": _build_auditorium()
		"school_gate": _build_school_gate()
		"school_office": _build_school_office()
		"street_shop": _build_street_shop()
		"mirror_lake": _build_mirror_lake()
		_: _build_car()
	if not bake_skip_runtime:
		_setup_runtime()


func _apply_location_cfg(key: String) -> void:
	var cfg: Dictionary = LOCATION_CFG.get(key, {})
	player_model = "res://assets/models/characters/lin_zhou.glb"
	bgm = str(cfg.get("bgm", "bgm_town.mp3"))
	walk_bounds = cfg.get("walk_bounds", Rect2(-4.0, -4.0,8.0, 8.0))
	cam_offset = cfg.get("cam_offset", Vector3(0.0, 11.5, 5.5))
	cam_look_offset = cfg.get("cam_look_offset", Vector3(0.0, 0.7, -0.5))
	spawn_point = anchor_pos("default")


## 取当前地点锚点（y=0）；不存在时回退 default -> center -> Vector3.ZERO
func anchor_pos(id: String) -> Vector3:
	var table: Dictionary = ANCHORS.get(location_id, {})
	if table.has(id):
		return table[id]
	if table.has("default"):
		return table["default"]
	if table.has("center"):
		return table["center"]
	return Vector3.ZERO


func anchor_names() -> Array:
	var table: Dictionary = ANCHORS.get(location_id, {})
	return table.keys()


## 运行期对象：这些地图不生成 NPC / 游走者（NPC 由剧情引擎运行时添加）
func _setup_runtime() -> void:
	pass


## 烘焙场景加载后：重新绑定动态材质 / 灯光 / 悬浮碎镜
func bind_baked() -> void:
	super.bind_baked()
	_t = 0.0
	_mirror_mat = null
	_glow_mat = null
	_seam_mat = null
	_flicker_light = null
	_shards.clear()
	_shard_base.clear()
	_mirror_base = 0.55
	if get_node_or_null("StageMirror") != null:
		_mirror_base = 0.65
	elif get_node_or_null("MirrorLake") != null:
		_mirror_base = 0.35
	for nm in ["OldMirror", "StageMirror", "MirrorLake"]:
		var mi := get_node_or_null(nm) as MeshInstance3D
		if mi != null and mi.material_override is StandardMaterial3D:
			_mirror_mat = mi.material_override as StandardMaterial3D
			break
	_glow_base = 1.6
	var gm := get_node_or_null("VeinsMesh") as MeshInstance3D
	if gm == null:
		gm = get_node_or_null("LanternGlow") as MeshInstance3D
	if gm != null and gm.material_override is StandardMaterial3D:
		_glow_mat = gm.material_override as StandardMaterial3D
	var sm := get_node_or_null("DoorSeam") as MeshInstance3D
	if sm != null and sm.material_override is StandardMaterial3D:
		_seam_mat = sm.material_override as StandardMaterial3D
	_flicker_light = get_node_or_null("FlickerLight") as OmniLight3D
	for c in get_children():
		if c.name.begins_with("Shard_") and c is Node3D:
			_shards.append(c as Node3D)
			_shard_base.append((c as Node3D).position)


func _process(delta: float) -> void:
	if bake_skip_runtime:
		return
	_t += delta
	if _mirror_mat != null:
		_mirror_mat.emission_energy_multiplier = _mirror_base + 0.12 * sin(_t * 1.8)
	if _glow_mat != null:
		_glow_mat.emission_energy_multiplier = _glow_base + 0.22 * sin(_t * 2.4)
	if _seam_mat != null:
		_seam_mat.emission_energy_multiplier = 1.5 + 0.45 * sin(_t * 2.2)
	if _flicker_light != null:
		_flicker_light.light_energy = 0.85 + 0.22 * sin(_t * 12.0) * sin(_t * 2.9)
	for i in _shards.size():
		var s := _shards[i]
		if s != null and is_instance_valid(s):
			s.position.y = _shard_base[i].y + 0.14 * sin(_t * 0.9 + i * 1.3)
			s.rotation.y += delta * (0.18 + 0.04 * i)


# ---------------------------------------------------------------- 通用搭建工具

func _new_st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _obs(x0: float, z0: float, x1: float, z1: float) -> void:
	obstacles.append(Rect2(minf(x0, x1), minf(z0, z1), absf(x1 - x0), absf(z1 - z0)))


## SurfaceTool 顶点色方块（与 classroom_clean 的 DesksMesh 相同写法）
func _box_mesh(st: SurfaceTool, center: Vector3, size: Vector3, color: Color) -> void:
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


func _commit_mesh(node_name: String, st: SurfaceTool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.metallic = 0.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	add_child(mi)
	return mi


func _commit_glow(node_name: String, st: SurfaceTool, color: Color, energy: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = st.commit()
	mi.material_override = make_mat(color, energy)
	add_child(mi)
	return mi


## 沿 X 的墙（东西向）：z 为中心线，x0..x1 为范围；同时写入障碍
func _wall_x(st: SurfaceTool, z: float, x0: float, x1: float, h: float, thick: float, color: Color, cap := true, obstacle := true) -> void:
	if x1 - x0 < 0.01:
		return
	_box_mesh(st, Vector3((x0 + x1) * 0.5, h * 0.5, z), Vector3(x1 - x0, h, thick), color)
	if cap:
		_box_mesh(st, Vector3((x0 + x1) * 0.5, h + 0.03, z), Vector3(x1 - x0 + 0.06, 0.07, thick + 0.1), C_CAP)
	if obstacle:
		_obs(x0, z - thick * 0.5, x1, z + thick * 0.5)


## 沿 Z 的墙（南北向）：x 为中心线，z0..z1 为范围；同时写入障碍
func _wall_z(st: SurfaceTool, x: float, z0: float, z1: float, h: float, thick: float, color: Color, cap := true, obstacle := true) -> void:
	if z1 - z0 < 0.01:
		return
	_box_mesh(st, Vector3(x, h * 0.5, (z0 + z1) * 0.5), Vector3(thick, h, z1 - z0), color)
	if cap:
		_box_mesh(st, Vector3(x, h + 0.03, (z0 + z1) * 0.5), Vector3(thick + 0.1, 0.07, z1 - z0 + 0.06), C_CAP)
	if obstacle:
		_obs(x - thick * 0.5, z0, x + thick * 0.5, z1)


func _add_cyl(pos: Vector3, radius: float, height: float, color: Color, emission := 0.0, top_radius := -1.0, node_name := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if node_name != "":
		mi.name = node_name
	var cm := CylinderMesh.new()
	cm.top_radius = radius if top_radius < 0.0 else top_radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 8
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = make_mat(color, emission)
	mi.position = pos
	add_child(mi)
	return mi


func _add_disc(node_name: String, pos: Vector3, radius: float, height: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 24
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


func _add_sun(rot_deg: Vector3, energy: float, color: Color) -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = rot_deg
	sun.light_energy = energy
	sun.light_color = color
	sun.shadow_enabled = false
	add_child(sun)
	return sun


func _label_fixed(pos: Vector3, text: String, font_size := 36, color := Color(1, 1, 1), pixel_size := 0.008) -> Label3D:
	return add_label(pos, text, font_size, color, pixel_size, false)


# ================================================================ 1. car — 临江街边 / 林岳的车旁

func _build_car() -> void:
	add_env(Color(0.1, 0.14, 0.22), Color(1.0, 0.84, 0.7), 0.62)
	_add_sun(Vector3(-34.0, 118.0, 0.0), 0.42, Color(1.0, 0.8, 0.62))

	# 底座 / 马路 / 人行道
	add_box(Vector3(0.0, -0.11, 0.5), Vector3(14.6, 0.18, 10.6), Color(0.09, 0.09, 0.11))
	add_plane(Vector3(0.0, 0.0, -1.9), Vector2(14.2, 4.4), Color(0.15, 0.16, 0.19))
	add_plane(Vector3(0.0, 0.01, 2.05), Vector2(14.2, 3.5), Color(0.42, 0.42, 0.44))
	for lz in [0.9, 1.6, 2.3, 3.0]:
		add_plane(Vector3(0.0, 0.014, lz), Vector2(14.2, 0.025), Color(0.31, 0.31, 0.33))
	add_box(Vector3(0.0, 0.06, 0.3), Vector3(14.2, 0.12, 0.14), Color(0.56, 0.56, 0.58))
	for dx in [-4.4, -1.2, 2.0]:
		add_plane(Vector3(dx, 0.012, -2.3), Vector2(1.4, 0.1), Color(0.82, 0.78, 0.55))

	# 远处楼房轮廓
	var st := _new_st()
	_box_mesh(st, Vector3(-4.8, 2.75, -5.3), Vector3(4.2, 5.6, 2.0), Color(0.3, 0.32, 0.38))
	_box_mesh(st, Vector3(0.4, 3.55, -5.4), Vector3(4.6, 7.2, 2.0), Color(0.36, 0.34, 0.35))
	_box_mesh(st, Vector3(5.2, 2.35, -5.2), Vector3(3.8, 4.8, 2.0), Color(0.29, 0.32, 0.35))
	_box_mesh(st, Vector3(-4.8, 0.2, -4.25), Vector3(3.2, 0.4, 0.5), Color(0.2, 0.22, 0.26))
	_box_mesh(st, Vector3(0.4, 0.2, -4.3), Vector3(3.6, 0.4, 0.5), Color(0.2, 0.22, 0.26))
	_commit_mesh("BuildingsMesh", st)
	var wst := _new_st()
	_box_mesh(wst, Vector3(-4.8, 2.4, -4.28), Vector3(2.8, 0.3, 0.06), Color(1.0, 0.82, 0.5))
	_box_mesh(wst, Vector3(0.4, 3.2, -4.38), Vector3(3.0, 0.32, 0.06), Color(1.0, 0.82, 0.5))
	_box_mesh(wst, Vector3(5.2, 2.1, -4.18), Vector3(2.4, 0.28, 0.06), Color(0.82, 0.86, 0.92))
	_commit_glow("WindowBands", wst, Color(1.0, 0.84, 0.52), 0.55)

	# 林岳的车（车头朝 +X，停在路边）
	var cs := _new_st()
	_box_mesh(cs, Vector3(-1.4, 0.55, -0.8), Vector3(3.6, 0.55, 1.5), Color(0.36, 0.38, 0.42))
	_box_mesh(cs, Vector3(-1.4, 0.26, -0.8), Vector3(3.7, 0.2, 1.58), Color(0.2, 0.21, 0.24))
	_box_mesh(cs, Vector3(-1.6, 1.02, -0.8), Vector3(1.9, 0.48, 1.36), Color(0.4, 0.42, 0.46))
	_box_mesh(cs, Vector3(-0.66, 1.04, -0.8), Vector3(0.06, 0.38, 1.24), Color(0.18, 0.26, 0.36))
	_box_mesh(cs, Vector3(-2.54, 1.04, -0.8), Vector3(0.06, 0.38, 1.24), Color(0.18, 0.26, 0.36))
	_box_mesh(cs, Vector3(-1.6, 1.04, -0.13), Vector3(1.5, 0.3, 0.05), Color(0.18, 0.26, 0.36))
	_box_mesh(cs, Vector3(-1.6, 1.04, -1.47), Vector3(1.5, 0.3, 0.05), Color(0.18, 0.26, 0.36))
	for wx in [-2.3, -0.5]:
		for wz in [-0.12, -1.48]:
			_box_mesh(cs, Vector3(wx, 0.3, wz), Vector3(0.56, 0.56, 0.18), Color(0.08, 0.08, 0.09))
	_box_mesh(cs, Vector3(0.42, 0.62, -0.48), Vector3(0.06, 0.14, 0.2), Color(0.95, 0.9, 0.72))
	_box_mesh(cs, Vector3(0.42, 0.62, -1.12), Vector3(0.06, 0.14, 0.2), Color(0.95, 0.9, 0.72))
	_box_mesh(cs, Vector3(-3.22, 0.64, -0.48), Vector3(0.06, 0.14, 0.2), Color(0.75, 0.16, 0.14))
	_box_mesh(cs, Vector3(-3.22, 0.64, -1.12), Vector3(0.06, 0.14, 0.2), Color(0.75, 0.16, 0.14))
	_commit_mesh("CarMesh", cs)
	_obs(-3.25, -1.6, 0.47, 0.0)

	# 行道树 / 路灯 / 路牌 / 垃圾桶
	var ps := _new_st()
	_box_mesh(ps, Vector3(6.2, 0.9, 1.1), Vector3(0.26, 1.8, 0.26), Color(0.3, 0.24, 0.18))
	_box_mesh(ps, Vector3(6.2, 2.35, 1.1), Vector3(1.8, 1.5, 1.8), Color(0.2, 0.42, 0.26))
	_box_mesh(ps, Vector3(6.2, 2.95, 1.1), Vector3(1.2, 0.6, 1.2), Color(0.24, 0.48, 0.3))
	_box_mesh(ps, Vector3(-6.2, 1.05, 0.9), Vector3(0.14, 2.1, 0.14), Color(0.22, 0.24, 0.28))
	_box_mesh(ps, Vector3(-6.0, 2.08, 0.9), Vector3(0.5, 0.08, 0.18), Color(0.22, 0.24, 0.28))
	_box_mesh(ps, Vector3(-6.05, 0.95, 1.0), Vector3(0.1, 1.9, 0.1), Color(0.34, 0.36, 0.4))
	_box_mesh(ps, Vector3(-6.05, 1.85, 1.0), Vector3(0.8, 0.36, 0.06), Color(0.14, 0.36, 0.5))
	_box_mesh(ps, Vector3(-5.0, 0.3, 3.2), Vector3(0.42, 0.6, 0.42), Color(0.3, 0.42, 0.48))
	_commit_mesh("PropsMesh", ps)
	add_box(Vector3(-5.85, 2.02, 0.9), Vector3(0.3, 0.12, 0.26), Color(1.0, 0.86, 0.58), 1.4)
	_label_fixed(Vector3(-6.05, 1.85, 1.04), "临江街", 28, Color(0.94, 0.94, 0.88), 0.008)

	add_omni(Vector3(-5.6, 2.0, 1.2), Color(1.0, 0.84, 0.6), 0.7, 7.0)
	add_omni(Vector3(-1.4, 1.6, 1.1), Color(1.0, 0.86, 0.7), 0.55, 8.0)
	add_omni(Vector3(3.0, 2.2, 2.4), Color(0.74, 0.84, 1.0), 0.45, 8.0)


# ================================================================ 2. old_school — 临江二中旧校舍

func _build_old_school() -> void:
	add_env(Color(0.06, 0.07, 0.09), Color(0.74, 0.8, 0.88), 0.55, true, Color(0.12, 0.14, 0.18), 0.016)
	add_box(Vector3(0.0, -0.1, 0.0), Vector3(14.6, 0.18, 10.2), Color(0.08, 0.08, 0.09))
	add_plane(Vector3(0.0, 0.0, 0.0), Vector2(13.6, 9.0), Color(0.34, 0.31, 0.28))
	add_plane(Vector3(0.0, 0.006, 0.0), Vector2(4.4, 8.6), Color(0.42, 0.4, 0.36))
	add_plane(Vector3(-4.55, 0.007, 1.8), Vector2(4.3, 5.2), Color(0.38, 0.3, 0.22))
	add_plane(Vector3(4.55, 0.007, -2.35), Vector2(4.3, 4.1), Color(0.32, 0.27, 0.22))

	var c_ext := Color(0.58, 0.56, 0.52)
	var c_in := Color(0.68, 0.65, 0.58)
	var ws := _new_st()
	# 外墙
	_wall_x(ws, -4.5, -6.8, 6.8, 2.8, 0.24, c_ext)
	_wall_z(ws, -6.8, -4.5, 4.5, 2.8, 0.24, c_ext)
	_wall_z(ws, 6.8, -4.5, 4.5, 2.8, 0.24, c_ext)
	_wall_x(ws, 4.5, -6.8, -1.1, 2.8, 0.24, c_ext)
	_wall_x(ws, 4.5, 1.1, 6.8, 2.8, 0.24, c_ext)
	# 正门门框 + 推开的旧木门
	_box_mesh(ws, Vector3(-1.12, 1.15, 4.5), Vector3(0.16, 2.3, 0.34), Color(0.3, 0.22, 0.16))
	_box_mesh(ws, Vector3(1.12, 1.15, 4.5), Vector3(0.16, 2.3, 0.34), Color(0.3, 0.22, 0.16))
	_box_mesh(ws, Vector3(0.0, 2.32, 4.5), Vector3(2.4, 0.16, 0.34), Color(0.3, 0.22, 0.16))
	_box_mesh(ws, Vector3(-0.98, 1.05, 4.86), Vector3(0.88, 2.05, 0.08), Color(0.36, 0.26, 0.17))
	_box_mesh(ws, Vector3(0.98, 1.05, 4.82), Vector3(0.88, 2.05, 0.08), Color(0.36, 0.26, 0.17))
	# 走廊西侧 x=-2.35（旧教室门洞 z 0.8..2.0）
	_wall_z(ws, -2.35, -4.5, -0.9, 2.6, 0.16, c_in)
	_wall_z(ws, -2.35, -0.82, 0.8, 2.6, 0.16, c_in)
	_wall_z(ws, -2.35, 2.0, 4.5, 2.6, 0.16, c_in)
	# 旧教室北墙 z=-0.9
	_wall_x(ws, -0.9, -6.8, -2.35, 2.6, 0.16, c_in)
	# 走廊东侧 x=2.35（旧社团活动室门洞 z -2.85..-1.55）
	_wall_z(ws, 2.35, -4.5, -2.85, 2.6, 0.16, c_in)
	_wall_z(ws, 2.35, -1.55, -0.15, 2.6, 0.16, c_in)
	_wall_z(ws, 2.35, -0.15, 4.5, 2.6, 0.16, c_in)
	# 旧社团活动室南墙 z=-0.15
	_wall_x(ws, -0.15, 2.35, 6.8, 2.6, 0.16, c_in)
	# 内门框
	_box_mesh(ws, Vector3(-2.35, 1.05, 0.74), Vector3(0.28, 2.1, 0.1), Color(0.32, 0.24, 0.17))
	_box_mesh(ws, Vector3(-2.35, 1.05, 2.06), Vector3(0.28, 2.1, 0.1), Color(0.32, 0.24, 0.17))
	_box_mesh(ws, Vector3(-2.35, 2.14, 1.4), Vector3(0.28, 0.12, 1.44), Color(0.32, 0.24, 0.17))
	_box_mesh(ws, Vector3(2.35, 1.05, -2.91), Vector3(0.28, 2.1, 0.1), Color(0.32, 0.24, 0.17))
	_box_mesh(ws, Vector3(2.35, 1.05, -1.49), Vector3(0.28, 2.1, 0.1), Color(0.32, 0.24, 0.17))
	_box_mesh(ws, Vector3(2.35, 2.14, -2.2), Vector3(0.28, 0.12, 1.56), Color(0.32, 0.24, 0.17))
	# 走廊西墙的旧窗（糊着旧报纸）
	for wz in [-3.4, -1.9]:
		_box_mesh(ws, Vector3(-2.26, 1.65, wz), Vector3(0.05, 1.5, 1.2), Color(0.5, 0.52, 0.56))
		_box_mesh(ws, Vector3(-2.24, 1.65, wz), Vector3(0.04, 1.34, 1.04), Color(0.22, 0.26, 0.36))
		_box_mesh(ws, Vector3(-2.2, 1.65, wz), Vector3(0.03, 1.2, 0.7), Color(0.64, 0.6, 0.5))
	_commit_mesh("WallsMesh", ws)

	var ps := _new_st()
	# ---- 旧教室：黑板（北墙 z=-0.82）+ 蒙白布的课桌 3×3 + 讲桌 ----
	_box_mesh(ps, Vector3(-4.6, 1.55, -0.78), Vector3(3.4, 1.15, 0.07), Color(0.16, 0.3, 0.24))
	_box_mesh(ps, Vector3(-4.6, 2.17, -0.76), Vector3(3.56, 0.09, 0.12), Color(0.42, 0.3, 0.18))
	_box_mesh(ps, Vector3(-4.6, 0.94, -0.76), Vector3(3.56, 0.09, 0.16), Color(0.42, 0.3, 0.18))
	_box_mesh(ps, Vector3(-6.33, 1.55, -0.76), Vector3(0.09, 1.22, 0.12), Color(0.42, 0.3, 0.18))
	_box_mesh(ps, Vector3(-2.87, 1.55, -0.76), Vector3(0.09, 1.22, 0.12), Color(0.42, 0.3, 0.18))
	_box_mesh(ps, Vector3(-3.8, 0.98, -0.68), Vector3(0.22, 0.05, 0.07), Color(0.9, 0.9, 0.86))
	for dx in [-5.65, -4.75, -3.85]:
		for dz in [0.9, 2.0, 3.1]:
			_box_mesh(ps, Vector3(dx, 0.62, dz), Vector3(0.66, 0.06, 0.5), Color(0.82, 0.8, 0.74))
			_box_mesh(ps, Vector3(dx, 0.42, dz), Vector3(0.6, 0.34, 0.44), Color(0.72, 0.7, 0.64))
			_box_mesh(ps, Vector3(dx, 0.16, dz), Vector3(0.54, 0.32, 0.38), Color(0.3, 0.24, 0.18))
			_obs(dx - 0.33, dz - 0.25, dx + 0.33, dz + 0.25)
	_box_mesh(ps, Vector3(-4.6, 0.4, -0.1), Vector3(1.2, 0.8, 0.5), Color(0.32, 0.23, 0.15))
	_box_mesh(ps, Vector3(-4.6, 0.83, -0.1), Vector3(1.3, 0.06, 0.58), Color(0.48, 0.36, 0.24))
	_box_mesh(ps, Vector3(-4.3, 0.9, -0.12), Vector3(0.26, 0.08, 0.2), Color(0.62, 0.58, 0.46))
	_obs(-5.2, -0.35, -4.0, 0.15)
	# 教室西窗（糊着旧报纸）
	for wz in [0.5, 2.7]:
		_box_mesh(ps, Vector3(-6.64, 1.65, wz), Vector3(0.06, 1.5, 1.3), Color(0.5, 0.48, 0.42))
		_box_mesh(ps, Vector3(-6.6, 1.65, wz), Vector3(0.05, 1.32, 1.12), Color(0.18, 0.22, 0.32))
		_box_mesh(ps, Vector3(-6.57, 1.7, wz), Vector3(0.04, 0.9, 0.7), Color(0.66, 0.62, 0.52))
	# ---- 走廊：长椅 + 公告栏 ----
	_box_mesh(ps, Vector3(1.95, 0.24, -3.6), Vector3(0.42, 0.08, 1.5), Color(0.46, 0.34, 0.24))
	_box_mesh(ps, Vector3(1.95, 0.12, -4.1), Vector3(0.36, 0.24, 0.08), Color(0.3, 0.3, 0.32))
	_box_mesh(ps, Vector3(1.95, 0.12, -3.1), Vector3(0.36, 0.24, 0.08), Color(0.3, 0.3, 0.32))
	_obs(1.7, -4.4, 2.2, -2.8)
	_box_mesh(ps, Vector3(2.24, 1.45, 0.2), Vector3(0.06, 0.85, 1.4), Color(0.24, 0.34, 0.28))
	_box_mesh(ps, Vector3(2.2, 1.45, 0.2), Vector3(0.04, 0.74, 1.28), Color(0.32, 0.42, 0.34))
	for i in 4:
		_box_mesh(ps, Vector3(2.17, 1.45 + (0.14 if i % 2 == 0 else -0.1), -0.32 + i * 0.34), Vector3(0.03, 0.32, 0.26), Color(0.86, 0.83, 0.74))
	# ---- 旧社团活动室：储物柜 + 纸箱 + 穿衣镜镜座 ----
	_box_mesh(ps, Vector3(2.75, 0.8, -3.8), Vector3(0.62, 1.6, 1.3), Color(0.44, 0.34, 0.24))
	_box_mesh(ps, Vector3(2.55, 0.5, -3.8), Vector3(0.04, 0.8, 1.15), Color(0.54, 0.43, 0.31))
	_obs(2.4, -4.45, 3.1, -3.1)
	_box_mesh(ps, Vector3(3.1, 0.25, -1.1), Vector3(0.6, 0.5, 0.6), Color(0.58, 0.46, 0.32))
	_box_mesh(ps, Vector3(3.0, 0.62, -1.0), Vector3(0.42, 0.28, 0.42), Color(0.64, 0.52, 0.36))
	_obs(2.75, -1.45, 3.45, -0.75)
	_box_mesh(ps, Vector3(6.58, 1.25, -2.4), Vector3(0.14, 2.35, 1.5), Color(0.3, 0.21, 0.14))
	_box_mesh(ps, Vector3(6.38, 0.07, -2.4), Vector3(0.8, 0.14, 1.7), Color(0.24, 0.18, 0.13))
	_box_mesh(ps, Vector3(6.36, 0.05, -1.55), Vector3(0.5, 0.06, 0.26), Color(0.5, 0.62, 0.72))
	_box_mesh(ps, Vector3(6.2, 0.04, -3.1), Vector3(0.36, 0.05, 0.22), Color(0.5, 0.62, 0.72))
	_commit_mesh("PropsMesh", ps)
	_obs(6.1, -3.25, 6.7, -1.55)

	# 穿衣镜镜面（动态泛光）
	_mirror_mat = StandardMaterial3D.new()
	_mirror_mat.albedo_color = Color(0.55, 0.7, 0.88)
	_mirror_mat.roughness = 0.15
	_mirror_mat.emission_enabled = true
	_mirror_mat.emission = Color(0.5, 0.72, 0.98)
	_mirror_mat.emission_energy_multiplier = 0.55
	_mirror_base = 0.55
	var mm := MeshInstance3D.new()
	mm.name = "OldMirror"
	var mb := BoxMesh.new()
	mb.size = Vector3(0.05, 2.02, 1.16)
	mm.mesh = mb
	mm.material_override = _mirror_mat
	mm.position = Vector3(6.5, 1.27, -2.4)
	add_child(mm)
	# 地上的碎镜片（发光）
	var shs := _new_st()
	var shards := [
		[5.45, 0.03, -2.0, 0.3, 0.05, 0.2], [5.8, 0.04, -2.6, 0.24, 0.05, 0.34],
		[6.05, 0.03, -1.85, 0.2, 0.04, 0.16], [5.2, 0.03, -2.45, 0.26, 0.05, 0.18],
		[6.15, 0.04, -2.95, 0.28, 0.05, 0.22], [5.7, 0.03, -1.55, 0.18, 0.04, 0.14],
	]
	for sh in shards:
		var sx: float = sh[0]
		var sy: float = sh[1]
		var sz: float = sh[2]
		var sw: float = sh[3]
		var shh: float = sh[4]
		var sd: float = sh[5]
		_box_mesh(shs, Vector3(sx, sy, sz), Vector3(sw, shh, sd), Color(0.62, 0.8, 1.0))
	_commit_glow("ShardsMesh", shs, Color(0.58, 0.8, 1.0), 0.9)

	_label_fixed(Vector3(0.0, 2.62, 4.64), "旧校舍", 44, Color(1.0, 0.9, 0.68), 0.011)
	_label_fixed(Vector3(-4.2, 1.25, 4.64), "危房 禁止入内", 26, Color(0.9, 0.36, 0.3), 0.008)
	_label_fixed(Vector3(-4.6, 1.82, -0.73), "距离高考还有", 34, Color(0.82, 0.86, 0.8), 0.0085)
	_label_fixed(Vector3(-4.6, 1.42, -0.73), "好好学习  天天向上", 28, Color(0.72, 0.78, 0.72), 0.0072)
	_label_fixed(Vector3(-3.9, 1.1, -0.73), "值日：第三组", 22, Color(0.8, 0.76, 0.6), 0.0065)
	add_label(Vector3(-2.05, 2.2, 1.4), "旧教室", 26, Color(0.92, 0.9, 0.84), 0.008, true)
	add_label(Vector3(2.05, 2.2, -2.2), "旧社团活动室", 26, Color(0.8, 0.9, 1.0), 0.008, true)

	add_omni(Vector3(0.0, 2.4, 3.0), Color(0.82, 0.88, 1.0), 0.8, 8.0)
	add_omni(Vector3(0.0, 2.5, -1.2), Color(0.78, 0.84, 1.0), 0.6, 9.0)
	add_omni(Vector3(-4.5, 2.4, 1.8), Color(1.0, 0.84, 0.66), 0.7, 8.0)
	add_omni(Vector3(4.6, 2.2, -2.3), Color(0.62, 0.78, 1.0), 0.7, 7.0)
	add_omni(Vector3(5.8, 1.6, -2.4), Color(0.55, 0.8, 1.0), 0.8, 4.5)


# ================================================================ 3. old_school_basement — 旧校舍地下

func _build_old_school_basement() -> void:
	add_env(Color(0.015, 0.02, 0.03), Color(0.4, 0.48, 0.64), 0.48, true, Color(0.05, 0.07, 0.1), 0.022)
	add_box(Vector3(0.0, -0.12, 0.0), Vector3(11.8, 0.2, 9.2), Color(0.06, 0.06, 0.07))
	add_plane(Vector3(0.0, 0.0, 0.0), Vector2(10.6, 8.0), Color(0.27, 0.29, 0.32))
	add_plane(Vector3(0.0, 0.006, 0.0), Vector2(10.6, 0.04), Color(0.19, 0.21, 0.24))
	add_plane(Vector3(0.0, 0.006, 0.0), Vector2(0.04, 8.0), Color(0.19, 0.21, 0.24))
	add_box(Vector3(-2.9, 0.008, -2.0), Vector3(1.6, 0.012, 0.9), Color(0.16, 0.22, 0.3))
	add_box(Vector3(3.4, 0.008, 1.4), Vector3(1.1, 0.012, 0.7), Color(0.16, 0.22, 0.3))

	var cw := Color(0.34, 0.35, 0.37)
	var ws := _new_st()
	_wall_x(ws, -4.2, -5.5, 5.5, 2.7, 0.3, cw)
	_wall_z(ws, -5.5, -4.2, 4.2, 2.7, 0.3, cw)
	_wall_z(ws, 5.5, -4.2, 4.2, 2.7, 0.3, cw)
	_wall_x(ws, 4.2, -5.5, 5.5, 2.7, 0.3, cw)
	# 柱子 ×2
	for px in [-1.8, 1.8]:
		_box_mesh(ws, Vector3(px, 1.35, 0.6), Vector3(0.46, 2.7, 0.46), Color(0.3, 0.31, 0.33))
		_box_mesh(ws, Vector3(px, 0.1, 0.6), Vector3(0.58, 0.2, 0.58), Color(0.24, 0.25, 0.27))
		_obs(px - 0.29, 0.31, px + 0.29, 0.89)
	# 南侧楼梯（通向地上）+ 楼梯口暗洞
	_box_mesh(ws, Vector3(-3.4, 0.07, 3.02), Vector3(1.9, 0.14, 0.5), Color(0.38, 0.39, 0.41))
	_box_mesh(ws, Vector3(-3.4, 0.2, 3.4), Vector3(1.9, 0.14, 0.5), Color(0.35, 0.36, 0.38))
	_box_mesh(ws, Vector3(-3.4, 0.33, 3.78), Vector3(1.9, 0.14, 0.5), Color(0.32, 0.33, 0.35))
	_box_mesh(ws, Vector3(-3.4, 1.05, 4.02), Vector3(1.9, 1.8, 0.1), Color(0.05, 0.06, 0.08))
	_obs(-4.4, 2.7, -2.4, 4.2)
	# 北墙 / 西墙管道 + 阀门
	for py in [2.08, 2.34]:
		_box_mesh(ws, Vector3(0.0, py, -3.98), Vector3(10.4, 0.13, 0.13), Color(0.3, 0.34, 0.3))
	_box_mesh(ws, Vector3(-5.22, 2.2, 0.0), Vector3(0.13, 0.13, 7.6), Color(0.3, 0.34, 0.3))
	_box_mesh(ws, Vector3(-4.6, 1.25, -3.98), Vector3(0.15, 2.4, 0.15), Color(0.34, 0.3, 0.26))
	_box_mesh(ws, Vector3(-4.6, 0.55, -3.9), Vector3(0.3, 0.3, 0.08), Color(0.6, 0.2, 0.16))
	_box_mesh(ws, Vector3(4.9, 1.25, -3.98), Vector3(0.15, 2.4, 0.15), Color(0.3, 0.34, 0.3))
	# 木箱 / 油桶
	_box_mesh(ws, Vector3(3.9, 0.35, -2.9), Vector3(0.85, 0.7, 0.85), Color(0.42, 0.33, 0.22))
	_box_mesh(ws, Vector3(3.7, 0.85, -2.75), Vector3(0.55, 0.36, 0.55), Color(0.46, 0.37, 0.25))
	_box_mesh(ws, Vector3(4.2, 0.28, -1.8), Vector3(0.7, 0.56, 0.7), Color(0.4, 0.31, 0.21))
	_obs(3.4, -3.4, 4.6, -1.4)
	_box_mesh(ws, Vector3(4.4, 0.42, 2.7), Vector3(0.52, 0.84, 0.52), Color(0.3, 0.38, 0.42))
	_obs(4.1, 2.4, 4.7, 3.0)
	# 封死的铁门（北墙 x=1.6）
	_box_mesh(ws, Vector3(1.6, 1.15, -4.02), Vector3(2.1, 2.3, 0.14), Color(0.2, 0.22, 0.26))
	_box_mesh(ws, Vector3(1.6, 1.05, -3.92), Vector3(1.6, 2.0, 0.1), Color(0.3, 0.24, 0.2))
	_box_mesh(ws, Vector3(1.6, 1.25, -3.85), Vector3(0.1, 1.8, 0.06), Color(0.22, 0.19, 0.17))
	_box_mesh(ws, Vector3(1.6, 1.25, -3.85), Vector3(1.5, 0.1, 0.06), Color(0.22, 0.19, 0.17))
	for rx in [0.95, 2.25]:
		for ry in [0.35, 0.9, 1.45, 1.95]:
			_box_mesh(ws, Vector3(rx, ry, -3.86), Vector3(0.08, 0.08, 0.06), Color(0.5, 0.46, 0.4))
	_commit_mesh("StructureMesh", ws)

	# 门缝透光（动态呼吸）
	var seam := add_box(Vector3(1.6, 0.05, -3.89), Vector3(1.55, 0.08, 0.06), Color(0.72, 0.9, 1.0), 2.0)
	seam.name = "DoorSeam"
	_seam_mat = seam.material_override as StandardMaterial3D
	add_box(Vector3(2.41, 1.05, -3.88), Vector3(0.06, 1.9, 0.06), Color(0.72, 0.9, 1.0), 2.0)

	_label_fixed(Vector3(1.6, 1.35, -3.8), "封", 58, Color(0.82, 0.2, 0.16), 0.012)
	_label_fixed(Vector3(1.6, 0.62, -3.8), "禁止靠近", 24, Color(0.8, 0.74, 0.62), 0.007)
	add_label(Vector3(-3.4, 1.7, 3.85), "↑ 地上", 24, Color(0.78, 0.82, 0.86), 0.008, true)

	var flick := add_omni(Vector3(0.0, 2.3, 1.2), Color(0.92, 0.8, 0.62), 0.85, 9.0)
	flick.name = "FlickerLight"
	_flicker_light = flick
	add_omni(Vector3(1.6, 0.6, -3.2), Color(0.55, 0.8, 1.0), 1.0, 4.5)
	add_omni(Vector3(-3.4, 2.3, 0.2), Color(0.56, 0.66, 0.9), 0.45, 8.0)


# ================================================================ 4. hospital — 市医院

func _build_hospital() -> void:
	add_env(Color(0.07, 0.08, 0.1), Color(0.92, 0.95, 0.98), 0.68)
	add_box(Vector3(0.0, -0.11, -0.2), Vector3(14.8, 0.18, 9.6), Color(0.08, 0.08, 0.09))
	add_plane(Vector3(0.0, 0.0, -0.15), Vector2(13.8, 8.6), Color(0.56, 0.6, 0.62))
	add_plane(Vector3(0.0, 0.006, 2.8), Vector2(13.6, 2.3), Color(0.64, 0.68, 0.7))

	var c_out := Color(0.74, 0.78, 0.76)
	var c_in := Color(0.78, 0.82, 0.8)
	var ws := _new_st()
	_wall_x(ws, -4.5, -7.0, 7.0, 2.7, 0.24, c_out)
	_wall_z(ws, -7.0, -4.5, 4.1, 2.7, 0.24, c_out)
	_wall_z(ws, 7.0, -4.5, 4.1, 2.7, 0.24, c_out)
	_wall_x(ws, 4.1, -7.0, 7.0, 2.7, 0.24, c_out)
	# 走廊与诊室/病房的隔墙 z=1.5（门洞：心理科 x -4.9..-3.7；病房 x 3.0..4.2）
	_wall_x(ws, 1.5, -7.0, -4.9, 2.6, 0.16, c_in)
	_wall_x(ws, 1.5, -3.7, 3.0, 2.6, 0.16, c_in)
	_wall_x(ws, 1.5, 4.2, 7.0, 2.6, 0.16, c_in)
	# 心理科 / 病房之间的隔墙 x=0
	_wall_z(ws, 0.0, -4.5, 1.5, 2.6, 0.16, c_in)
	# 门框 + 半开的门
	for dc in [-4.3, 3.6]:
		_box_mesh(ws, Vector3(dc - 0.64, 1.08, 1.5), Vector3(0.12, 2.16, 0.26), Color(0.32, 0.24, 0.17))
		_box_mesh(ws, Vector3(dc + 0.64, 1.08, 1.5), Vector3(0.12, 2.16, 0.26), Color(0.32, 0.24, 0.17))
		_box_mesh(ws, Vector3(dc, 2.2, 1.5), Vector3(1.4, 0.12, 0.26), Color(0.32, 0.24, 0.17))
	_box_mesh(ws, Vector3(-4.86, 1.02, 1.08), Vector3(0.07, 2.0, 0.85), Color(0.42, 0.3, 0.2))
	_box_mesh(ws, Vector3(4.16, 1.02, 1.08), Vector3(0.07, 2.0, 0.85), Color(0.42, 0.3, 0.2))
	# 门牌底板（走廊侧）
	_box_mesh(ws, Vector3(-4.3, 2.02, 1.6), Vector3(1.15, 0.36, 0.06), Color(0.2, 0.36, 0.4))
	_box_mesh(ws, Vector3(3.6, 2.02, 1.6), Vector3(0.95, 0.36, 0.06), Color(0.24, 0.34, 0.52))
	# 走廊地砖线
	for lz in [2.2, 2.85, 3.5]:
		_box_mesh(ws, Vector3(0.0, 0.012, lz), Vector3(13.6, 0.012, 0.04), Color(0.52, 0.56, 0.58))
	# 走廊公告栏
	_box_mesh(ws, Vector3(-0.4, 1.55, 1.6), Vector3(1.6, 0.8, 0.06), Color(0.22, 0.36, 0.3))
	for i in 4:
		_box_mesh(ws, Vector3(-0.95 + i * 0.36, 1.55 + (0.12 if i % 2 == 0 else -0.1), 1.57), Vector3(0.28, 0.36, 0.04), Color(0.9, 0.88, 0.8))
	# 窗框（北墙 z=-4.38）
	for wx in [-5.4, 3.6]:
		_box_mesh(ws, Vector3(wx, 1.75, -4.35), Vector3(1.7 if wx < 0.0 else 1.9, 0.08, 0.1), Color(0.56, 0.58, 0.6))
		_box_mesh(ws, Vector3(wx, 1.75, -4.35), Vector3(0.08, 1.26, 0.1), Color(0.56, 0.58, 0.6))
		_box_mesh(ws, Vector3(wx, 1.75, -4.35), Vector3(1.9 if wx < 0.0 else 2.1, 1.1, 0.04), Color(0.66, 0.68, 0.7))
	_commit_mesh("StructureMesh", ws)

	var ps := _new_st()
	# ---- 心理科诊室 ----
	_box_mesh(ps, Vector3(-3.5, 0.39, -1.1), Vector3(2.0, 0.78, 0.8), Color(0.44, 0.34, 0.24))
	_box_mesh(ps, Vector3(-3.5, 0.81, -1.1), Vector3(2.12, 0.06, 0.92), Color(0.56, 0.44, 0.3))
	_box_mesh(ps, Vector3(-3.95, 0.86, -1.05), Vector3(0.34, 0.04, 0.26), Color(0.92, 0.92, 0.88))
	_box_mesh(ps, Vector3(-2.85, 0.92, -1.28), Vector3(0.4, 0.16, 0.07), Color(0.86, 0.88, 0.9))
	_box_mesh(ps, Vector3(-2.3, 0.86, -0.9), Vector3(0.02, 0.02, 0.16), Color(0.2, 0.22, 0.26))
	_obs(-4.55, -1.55, -2.45, -0.65)
	# 医生椅 / 陪诊椅
	_box_mesh(ps, Vector3(-3.5, 0.46, -1.95), Vector3(0.46, 0.07, 0.46), Color(0.2, 0.22, 0.26))
	_box_mesh(ps, Vector3(-3.5, 0.72, -2.18), Vector3(0.46, 0.46, 0.06), Color(0.2, 0.22, 0.26))
	_box_mesh(ps, Vector3(-3.5, 0.2, -1.95), Vector3(0.08, 0.4, 0.08), Color(0.14, 0.15, 0.18))
	_box_mesh(ps, Vector3(-4.55, 0.44, -0.2), Vector3(0.44, 0.06, 0.44), Color(0.4, 0.5, 0.56))
	_box_mesh(ps, Vector3(-4.55, 0.68, 0.02), Vector3(0.44, 0.42, 0.06), Color(0.4, 0.5, 0.56))
	_box_mesh(ps, Vector3(-4.55, 0.2, -0.2), Vector3(0.07, 0.4, 0.07), Color(0.22, 0.24, 0.28))
	_obs(-4.78, -0.45, -4.32, 0.08)
	# 文件柜
	_box_mesh(ps, Vector3(-6.35, 0.65, -2.6), Vector3(0.6, 1.3, 1.0), Color(0.6, 0.64, 0.64))
	for i in 3:
		_box_mesh(ps, Vector3(-6.03, 0.3 + i * 0.38, -2.6), Vector3(0.04, 0.3, 0.86), Color(0.7, 0.74, 0.74))
		_box_mesh(ps, Vector3(-6.0, 0.3 + i * 0.38, -2.6), Vector3(0.03, 0.05, 0.2), Color(0.36, 0.38, 0.4))
	_obs(-6.65, -3.1, -6.05, -2.1)
	# 绿植
	_box_mesh(ps, Vector3(-6.3, 0.2, 1.0), Vector3(0.34, 0.4, 0.34), Color(0.5, 0.36, 0.26))
	_box_mesh(ps, Vector3(-6.3, 0.75, 1.0), Vector3(0.56, 0.7, 0.56), Color(0.24, 0.46, 0.28))
	# ---- 病房 ----
	for bx in [2.2, 4.9]:
		_box_mesh(ps, Vector3(bx, 0.21, -3.05), Vector3(1.15, 0.42, 2.05), Color(0.32, 0.34, 0.38))
		_box_mesh(ps, Vector3(bx, 0.48, -3.05), Vector3(1.08, 0.14, 1.96), Color(0.88, 0.88, 0.84))
		_box_mesh(ps, Vector3(bx, 0.59, -3.75), Vector3(0.62, 0.1, 0.34), Color(0.94, 0.94, 0.92))
		_box_mesh(ps, Vector3(bx, 0.56, -2.55), Vector3(1.1, 0.08, 1.15), Color(0.4, 0.52, 0.66))
		_box_mesh(ps, Vector3(bx, 0.74, -4.06), Vector3(1.15, 0.52, 0.08), Color(0.3, 0.32, 0.36))
		_obs(bx - 0.62, -4.15, bx + 0.62, -1.95)
	# 输液架 + 隔帘 + 床头柜
	_box_mesh(ps, Vector3(3.55, 0.85, -3.4), Vector3(0.05, 1.7, 0.05), Color(0.72, 0.74, 0.76))
	_box_mesh(ps, Vector3(3.55, 0.04, -3.4), Vector3(0.4, 0.08, 0.4), Color(0.5, 0.52, 0.54))
	_box_mesh(ps, Vector3(3.72, 1.55, -3.4), Vector3(0.22, 0.32, 0.08), Color(0.76, 0.86, 0.9))
	_box_mesh(ps, Vector3(3.55, 1.15, -3.05), Vector3(0.05, 1.8, 2.1), Color(0.64, 0.74, 0.82))
	_obs(3.48, -4.2, 3.62, -2.0)
	_box_mesh(ps, Vector3(6.3, 0.25, -2.2), Vector3(0.5, 0.5, 0.5), Color(0.62, 0.64, 0.64))
	_obs(6.05, -2.45, 6.55, -1.95)
	# ---- 走廊：候诊椅 ×4 + 垃圾桶 ----
	for cx in [-5.8, -5.0, -4.2, -3.4]:
		_box_mesh(ps, Vector3(cx, 0.44, 3.35), Vector3(0.42, 0.06, 0.42), Color(0.4, 0.52, 0.6))
		_box_mesh(ps, Vector3(cx, 0.68, 3.58), Vector3(0.42, 0.44, 0.06), Color(0.38, 0.5, 0.58))
		_box_mesh(ps, Vector3(cx, 0.2, 3.35), Vector3(0.06, 0.4, 0.06), Color(0.3, 0.32, 0.36))
	_obs(-6.05, 3.1, -3.15, 3.62)
	_box_mesh(ps, Vector3(6.3, 0.3, 3.55), Vector3(0.36, 0.6, 0.36), Color(0.32, 0.44, 0.5))
	_commit_mesh("PropsMesh", ps)

	# 北墙窗（发光）
	var gs := _new_st()
	_box_mesh(gs, Vector3(-5.4, 1.75, -4.36), Vector3(1.56, 1.04, 0.05), Color(0.82, 0.9, 1.0))
	_box_mesh(gs, Vector3(3.6, 1.75, -4.36), Vector3(1.76, 1.04, 0.05), Color(0.82, 0.9, 1.0))
	_commit_glow("WindowsGlow", gs, Color(0.82, 0.9, 1.0), 0.55)

	_label_fixed(Vector3(-4.3, 2.02, 1.66), "心理科", 26, Color(0.95, 0.96, 0.9), 0.008)
	_label_fixed(Vector3(3.6, 2.02, 1.66), "病房", 26, Color(0.95, 0.96, 0.9), 0.008)
	add_label(Vector3(-6.25, 2.35, 3.65), "市医院 · 门诊", 28, Color(0.86, 0.94, 1.0), 0.0085, true)

	add_omni(Vector3(-3.4, 2.45, 2.6), Color(0.9, 0.95, 1.0), 0.95, 10.0)
	add_omni(Vector3(3.2, 2.45, 2.6), Color(0.9, 0.95, 1.0), 0.9, 10.0)
	add_omni(Vector3(-3.5, 2.4, -1.2), Color(1.0, 0.94, 0.84), 0.85, 8.0)
	add_omni(Vector3(3.6, 2.4, -1.8), Color(0.86, 0.93, 1.0), 0.8, 8.0)


# ================================================================ 5. river_park — 河滨公园 / 江堤

func _build_river_park() -> void:
	add_env(Color(0.035, 0.05, 0.11), Color(0.58, 0.66, 0.9), 0.58, true, Color(0.08, 0.12, 0.2), 0.012)
	add_box(Vector3(0.0, -0.5, 0.1), Vector3(18.8, 0.7, 12.4), Color(0.05, 0.06, 0.09))
	add_box(Vector3(0.0, -0.32, -3.3), Vector3(18.0, 0.06, 4.2), Color(0.1, 0.22, 0.36), 0.22)
	add_plane(Vector3(0.0, 0.0, 2.05), Vector2(18.0, 6.5), Color(0.36, 0.37, 0.38))
	add_plane(Vector3(0.0, 0.006, -0.6), Vector2(18.0, 0.8), Color(0.48, 0.48, 0.45))

	var st := _new_st()
	# 江堤石墙
	_box_mesh(st, Vector3(0.0, 0.22, -1.12), Vector3(18.0, 0.5, 0.28), Color(0.44, 0.44, 0.42))
	_box_mesh(st, Vector3(0.0, 0.5, -1.12), Vector3(18.06, 0.07, 0.38), Color(0.54, 0.54, 0.5))
	# 广场石板缝
	for lx in [-5.0, -2.5, 0.0, 2.5, 5.0]:
		_box_mesh(st, Vector3(lx, 0.012, 2.0), Vector3(0.04, 0.012, 6.4), Color(0.3, 0.31, 0.32))
	for lz in [0.6, 1.8, 3.0, 4.2]:
		_box_mesh(st, Vector3(0.0, 0.012, lz), Vector3(18.0, 0.012, 0.04), Color(0.3, 0.31, 0.32))
	# 长椅 ×2（面朝江）
	for bx in [-3.2, 2.8]:
		_box_mesh(st, Vector3(bx, 0.42, 0.55), Vector3(1.7, 0.09, 0.48), Color(0.5, 0.36, 0.24))
		_box_mesh(st, Vector3(bx, 0.68, 0.8), Vector3(1.7, 0.4, 0.07), Color(0.44, 0.32, 0.22))
		for lx in [-0.7, 0.7]:
			_box_mesh(st, Vector3(bx + lx, 0.2, 0.55), Vector3(0.09, 0.4, 0.42), Color(0.22, 0.23, 0.26))
		_obs(bx - 0.9, 0.3, bx + 0.9, 0.92)
	# 树 ×2
	for tp in [Vector3(-6.2, 0.0, 2.6), Vector3(6.0, 0.0, 3.9)]:
		_box_mesh(st, Vector3(tp.x, 0.9, tp.z), Vector3(0.3, 1.8, 0.3), Color(0.3, 0.24, 0.17))
		_box_mesh(st, Vector3(tp.x, 2.35, tp.z), Vector3(1.9, 1.7, 1.9), Color(0.18, 0.38, 0.24))
		_box_mesh(st, Vector3(tp.x, 3.0, tp.z), Vector3(1.2, 0.7, 1.2), Color(0.22, 0.44, 0.28))
		_obs(tp.x - 0.2, tp.z - 0.2, tp.x + 0.2, tp.z + 0.2)
	# 灯笼柱 ×4（灯体在 LanternGlow）
	for lx in [-5.4, -1.8, 1.8, 5.4]:
		_box_mesh(st, Vector3(lx, 1.1, 0.15), Vector3(0.11, 2.2, 0.11), Color(0.26, 0.18, 0.12))
		_box_mesh(st, Vector3(lx, 2.18, 0.15), Vector3(0.5, 0.08, 0.08), Color(0.26, 0.18, 0.12))
		_box_mesh(st, Vector3(lx + 0.18, 2.02, 0.15), Vector3(0.04, 0.24, 0.04), Color(0.24, 0.18, 0.12))
	# 夏夜祭摊位 ×2（南侧）
	for sx in [-5.2, 4.4]:
		_box_mesh(st, Vector3(sx, 0.4, 4.3), Vector3(1.5, 0.78, 0.62), Color(0.52, 0.38, 0.24))
		_box_mesh(st, Vector3(sx, 0.82, 4.3), Vector3(1.6, 0.07, 0.7), Color(0.62, 0.48, 0.32))
		for px in [-0.66, 0.66]:
			_box_mesh(st, Vector3(sx + px, 1.25, 4.52), Vector3(0.08, 1.7, 0.08), Color(0.32, 0.24, 0.16))
			_box_mesh(st, Vector3(sx + px, 1.25, 4.08), Vector3(0.08, 1.7, 0.08), Color(0.32, 0.24, 0.16))
		for i in 6:
			var c := Color(0.7, 0.18, 0.16) if i % 2 == 0 else Color(0.88, 0.82, 0.68)
			_box_mesh(st, Vector3(sx - 0.625 + i * 0.25, 2.12, 4.3), Vector3(0.25, 0.07, 0.86), c)
		_box_mesh(st, Vector3(sx - 0.3, 0.95, 4.28), Vector3(0.3, 0.14, 0.26), Color(0.86, 0.68, 0.3))
		_box_mesh(st, Vector3(sx + 0.3, 0.93, 4.28), Vector3(0.34, 0.1, 0.24), Color(0.8, 0.4, 0.34))
		_obs(sx - 0.85, 3.95, sx + 0.85, 4.65)
	_commit_mesh("StructureMesh", st)

	# 河灯 + 灯笼 + 倒影（发光）
	var gs := _new_st()
	for lx in [-5.4, -1.8, 1.8, 5.4]:
		_box_mesh(gs, Vector3(lx + 0.18, 1.82, 0.15), Vector3(0.26, 0.34, 0.26), Color(1.0, 0.4, 0.22))
	for lp in [Vector3(-3.6, -0.22, -2.5), Vector3(-1.0, -0.22, -3.3), Vector3(1.6, -0.22, -2.6), Vector3(4.0, -0.22, -3.4)]:
		_box_mesh(gs, lp, Vector3(0.26, 0.14, 0.26), Color(1.0, 0.62, 0.3))
		_box_mesh(gs, Vector3(lp.x, -0.285, lp.z + 0.15), Vector3(0.5, 0.02, 0.3), Color(1.0, 0.5, 0.22))
	var glow := _commit_glow("LanternGlow", gs, Color(1.0, 0.6, 0.3), 1.6)
	_glow_mat = glow.material_override as StandardMaterial3D
	_glow_base = 1.6

	add_label(Vector3(-6.3, 2.3, 4.35), "河滨公园", 30, Color(0.95, 0.9, 0.76), 0.009, true)
	add_label(Vector3(0.0, 1.3, -1.0), "江堤", 24, Color(0.78, 0.88, 1.0), 0.008, true)
	add_label(Vector3(4.4, 2.7, 4.25), "夏夜祭", 28, Color(1.0, 0.82, 0.5), 0.009, true)

	add_omni(Vector3(0.0, 2.2, 1.4), Color(1.0, 0.7, 0.42), 1.05, 12.0)
	add_omni(Vector3(-4.8, 2.0, 2.4), Color(1.0, 0.72, 0.46), 0.65, 8.0)
	add_omni(Vector3(4.6, 2.0, 3.2), Color(1.0, 0.72, 0.46), 0.75, 8.0)
	add_omni(Vector3(0.0, 1.0, -2.8), Color(0.4, 0.58, 0.95), 0.6, 10.0)


# ================================================================ 6. graveyard — 山坡公墓

func _build_graveyard() -> void:
	add_env(Color(0.15, 0.19, 0.23), Color(0.72, 0.78, 0.84), 0.62, true, Color(0.42, 0.47, 0.52), 0.02)
	_add_sun(Vector3(-42.0, 138.0, 0.0), 0.34, Color(0.9, 0.86, 0.8))
	add_box(Vector3(0.0, -0.14, 0.0), Vector3(15.4, 0.2, 10.8), Color(0.1, 0.11, 0.1))
	add_plane(Vector3(0.0, 0.0, 0.05), Vector2(14.4, 9.4), Color(0.28, 0.32, 0.27))
	add_plane(Vector3(0.0, 0.008, 0.6), Vector2(1.8, 7.4), Color(0.46, 0.46, 0.44))

	var st := _new_st()
	# 矮石围墙
	var cw := Color(0.5, 0.5, 0.47)
	_wall_z(st, -7.0, -4.7, 4.6, 1.0, 0.3, cw)
	_wall_z(st, 7.0, -4.7, 4.6, 1.0, 0.3, cw)
	_wall_x(st, -4.55, -7.0, 7.0, 1.2, 0.3, cw)
	_wall_x(st, 4.65, -7.0, -1.3, 0.7, 0.3, cw)
	_wall_x(st, 4.65, 1.3, 7.0, 0.7, 0.3, cw)
	# 入口石阶（向南下坡）
	_box_mesh(st, Vector3(0.0, -0.05, 4.4), Vector3(2.6, 0.12, 0.42), Color(0.56, 0.56, 0.53))
	_box_mesh(st, Vector3(0.0, -0.17, 4.8), Vector3(2.6, 0.12, 0.42), Color(0.52, 0.52, 0.5))
	_box_mesh(st, Vector3(0.0, -0.29, 5.2), Vector3(2.6, 0.12, 0.42), Color(0.48, 0.48, 0.46))
	# 中央石径阶线
	for lz in [3.4, 2.4, 1.4, 0.4, -0.6, -1.0]:
		_box_mesh(st, Vector3(0.0, 0.016, lz), Vector3(1.8, 0.014, 0.06), Color(0.34, 0.34, 0.33))
	# 爷爷的墓
	_box_mesh(st, Vector3(0.0, 0.08, -2.75), Vector3(1.7, 0.16, 0.6), Color(0.5, 0.5, 0.48))
	_box_mesh(st, Vector3(0.0, 0.72, -2.82), Vector3(1.3, 1.3, 0.24), Color(0.58, 0.58, 0.55))
	_box_mesh(st, Vector3(0.0, 1.42, -2.82), Vector3(1.46, 0.12, 0.34), Color(0.64, 0.64, 0.6))
	_box_mesh(st, Vector3(0.0, 0.17, -2.1), Vector3(1.5, 0.34, 1.15), Color(0.3, 0.34, 0.28))
	_box_mesh(st, Vector3(0.0, 0.2, -2.1), Vector3(1.2, 0.4, 0.9), Color(0.34, 0.38, 0.3))
	_obs(-0.9, -3.05, 0.9, -1.5)
	# 供品台 + 供品（香炉/香/酒瓶/供盘/纸钱）
	_box_mesh(st, Vector3(0.0, 0.2, -1.1), Vector3(1.0, 0.4, 0.42), Color(0.46, 0.46, 0.44))
	_box_mesh(st, Vector3(0.0, 0.44, -1.1), Vector3(1.12, 0.08, 0.52), Color(0.56, 0.56, 0.52))
	_obs(-0.6, -1.33, 0.6, -0.87)
	_box_mesh(st, Vector3(-0.28, 0.56, -1.2), Vector3(0.16, 0.12, 0.14), Color(0.3, 0.26, 0.22))
	for ix in [-0.32, -0.28, -0.24]:
		_box_mesh(st, Vector3(ix, 0.78, -1.2), Vector3(0.022, 0.34, 0.022), Color(0.62, 0.42, 0.26))
	_box_mesh(st, Vector3(0.22, 0.64, -1.18), Vector3(0.14, 0.3, 0.14), Color(0.36, 0.48, 0.4))
	_box_mesh(st, Vector3(0.22, 0.84, -1.18), Vector3(0.06, 0.1, 0.06), Color(0.7, 0.7, 0.66))
	_box_mesh(st, Vector3(0.02, 0.52, -1.05), Vector3(0.32, 0.05, 0.26), Color(0.86, 0.84, 0.76))
	_box_mesh(st, Vector3(-0.06, 0.58, -1.05), Vector3(0.12, 0.1, 0.12), Color(0.8, 0.36, 0.28))
	_box_mesh(st, Vector3(0.1, 0.58, -1.02), Vector3(0.12, 0.1, 0.12), Color(0.86, 0.68, 0.3))
	_box_mesh(st, Vector3(0.42, 0.53, -0.98), Vector3(0.18, 0.04, 0.22), Color(0.84, 0.78, 0.5))
	# 松树 ×4
	for tp in [Vector3(-6.1, 0.0, -3.6), Vector3(6.1, 0.0, -3.6), Vector3(6.1, 0.0, 1.8), Vector3(-6.1, 0.0, 1.6)]:
		_box_mesh(st, Vector3(tp.x, 0.8, tp.z), Vector3(0.28, 1.6, 0.28), Color(0.3, 0.24, 0.18))
		_box_mesh(st, Vector3(tp.x, 1.9, tp.z), Vector3(1.5, 1.2, 1.5), Color(0.16, 0.3, 0.22))
		_box_mesh(st, Vector3(tp.x, 2.8, tp.z), Vector3(1.0, 0.9, 1.0), Color(0.2, 0.36, 0.26))
		_obs(tp.x - 0.2, tp.z - 0.2, tp.x + 0.2, tp.z + 0.2)
	# 远山
	_box_mesh(st, Vector3(-4.6, 2.1, -7.4), Vector3(7.5, 4.2, 2.4), Color(0.2, 0.26, 0.27))
	_box_mesh(st, Vector3(0.8, 2.8, -7.8), Vector3(6.5, 5.6, 2.4), Color(0.23, 0.3, 0.31))
	_box_mesh(st, Vector3(5.8, 1.8, -7.2), Vector3(7.0, 3.6, 2.2), Color(0.19, 0.24, 0.26))
	# 山脚停着的车（林岳的）
	_box_mesh(st, Vector3(5.0, 0.55, 5.7), Vector3(3.2, 0.55, 1.4), Color(0.38, 0.4, 0.44))
	_box_mesh(st, Vector3(4.9, 0.98, 5.7), Vector3(1.7, 0.46, 1.25), Color(0.34, 0.36, 0.4))
	for wx in [3.9, 6.1]:
		for wz in [5.15, 6.25]:
			_box_mesh(st, Vector3(wx, 0.3, wz), Vector3(0.56, 0.56, 0.18), Color(0.08, 0.08, 0.09))
	_commit_mesh("StructureMesh", st)

	# 墓碑群（合并网格 + 障碍）
	var gs := _new_st()
	for gx in [-5.3, -3.7, 3.7, 5.3]:
		for gz in [-0.7, 0.9, 2.5]:
			var h := 0.62 + 0.12 * float((int(absf(gx) * 10.0) + int(absf(gz) * 10.0)) % 3)
			_box_mesh(gs, Vector3(gx, h * 0.5, gz - 0.35), Vector3(0.46, h, 0.12), Color(0.56, 0.57, 0.54))
			_box_mesh(gs, Vector3(gx, 0.08, gz + 0.1), Vector3(0.7, 0.16, 0.9), Color(0.42, 0.43, 0.41))
			_box_mesh(gs, Vector3(gx, 0.17, gz + 0.1), Vector3(0.58, 0.04, 0.76), Color(0.34, 0.35, 0.3))
			_obs(gx - 0.35, gz - 0.45, gx + 0.35, gz + 0.55)
	_commit_mesh("GravesMesh", gs)

	_label_fixed(Vector3(0.0, 0.98, -2.68), "先父\n林公之墓", 30, Color(0.88, 0.84, 0.68), 0.0075)
	add_label(Vector3(-4.8, 1.9, 4.15), "青山公墓", 28, Color(0.92, 0.9, 0.82), 0.0085, true)

	add_omni(Vector3(0.0, 1.5, -1.6), Color(1.0, 0.78, 0.5), 0.6, 5.0)
	add_omni(Vector3(0.0, 3.2, 1.6), Color(0.7, 0.8, 0.95), 0.55, 12.0)


# ================================================================ 7. qingshi_du — 青石渡老渡口

func _build_qingshi_du() -> void:
	add_env(Color(0.14, 0.17, 0.22), Color(1.0, 0.88, 0.74), 0.62, true, Color(0.42, 0.46, 0.5), 0.008)
	_add_sun(Vector3(-38.0, 128.0, 0.0), 0.52, Color(1.0, 0.84, 0.66))
	add_box(Vector3(0.0, -0.42, 0.2), Vector3(17.8, 0.6, 11.4), Color(0.06, 0.08, 0.1))
	add_plane(Vector3(-2.9, 0.0, 0.2), Vector2(10.2, 10.2), Color(0.4, 0.41, 0.38))
	var water := add_box(Vector3(5.6, -0.35, 0.2), Vector3(6.8, 0.08, 10.6), Color(0.1, 0.24, 0.34), 0.22)
	water.name = "Water"

	var st := _new_st()
	# 江堤石墙（x=2.05，台阶口 z 1.8..3.6）
	_box_mesh(st, Vector3(2.05, 0.1, -1.6), Vector3(0.34, 0.72, 6.8), Color(0.46, 0.46, 0.43))
	_box_mesh(st, Vector3(2.05, 0.48, -1.6), Vector3(0.42, 0.08, 6.86), Color(0.56, 0.56, 0.52))
	_box_mesh(st, Vector3(2.05, 0.1, 4.4), Vector3(0.34, 0.72, 1.6), Color(0.46, 0.46, 0.43))
	_box_mesh(st, Vector3(2.05, 0.48, 4.4), Vector3(0.42, 0.08, 1.66), Color(0.56, 0.56, 0.52))
	# 江堤石阶（下到江面）
	_box_mesh(st, Vector3(1.4, 0.14, 2.7), Vector3(0.5, 0.3, 1.8), Color(0.52, 0.52, 0.49))
	_box_mesh(st, Vector3(1.82, 0.02, 2.7), Vector3(0.5, 0.3, 1.8), Color(0.49, 0.49, 0.46))
	_box_mesh(st, Vector3(2.24, -0.1, 2.7), Vector3(0.5, 0.3, 1.8), Color(0.46, 0.46, 0.43))
	_box_mesh(st, Vector3(2.66, -0.22, 2.7), Vector3(0.5, 0.3, 1.8), Color(0.43, 0.43, 0.4))
	_obs(1.1, 1.75, 1.9, 3.65)
	# 围栏（西/北/南，空地边界感）
	for fz in [-3.6, -1.8, 0.0, 1.8, 3.6]:
		_box_mesh(st, Vector3(-7.25, 0.42, fz), Vector3(0.1, 0.84, 0.1), Color(0.34, 0.27, 0.19))
	_box_mesh(st, Vector3(-7.25, 0.68, 0.0), Vector3(0.06, 0.08, 8.0), Color(0.4, 0.32, 0.22))
	_box_mesh(st, Vector3(-7.25, 0.36, 0.0), Vector3(0.06, 0.08, 8.0), Color(0.4, 0.32, 0.22))
	for fx in [-6.0, -4.4, -2.8, -1.2, 0.4, 1.8]:
		_box_mesh(st, Vector3(fx, 0.42, -4.25), Vector3(0.1, 0.84, 0.1), Color(0.34, 0.27, 0.19))
	_box_mesh(st, Vector3(-2.6, 0.68, -4.25), Vector3(8.4, 0.08, 0.06), Color(0.4, 0.32, 0.22))
	_box_mesh(st, Vector3(-2.6, 0.36, -4.25), Vector3(8.4, 0.08, 0.06), Color(0.4, 0.32, 0.22))
	for fx in [-6.6, -5.2, -3.8, -2.4]:
		_box_mesh(st, Vector3(fx, 0.42, 4.05), Vector3(0.1, 0.84, 0.1), Color(0.34, 0.27, 0.19))
	_box_mesh(st, Vector3(-4.5, 0.68, 4.05), Vector3(4.8, 0.08, 0.06), Color(0.4, 0.32, 0.22))
	# 老榕树（西南）
	_box_mesh(st, Vector3(-4.8, 1.15, -2.2), Vector3(0.95, 2.3, 0.95), Color(0.34, 0.28, 0.21))
	_box_mesh(st, Vector3(-4.8, 0.3, -2.2), Vector3(1.5, 0.6, 1.5), Color(0.3, 0.25, 0.19))
	_box_mesh(st, Vector3(-4.8, 0.15, -3.05), Vector3(0.4, 0.3, 1.0), Color(0.32, 0.26, 0.2))
	_box_mesh(st, Vector3(-4.8, 0.15, -1.35), Vector3(0.4, 0.3, 1.0), Color(0.32, 0.26, 0.2))
	_box_mesh(st, Vector3(-4.8, 2.95, -2.2), Vector3(4.4, 1.5, 3.8), Color(0.16, 0.36, 0.22))
	_box_mesh(st, Vector3(-6.5, 2.45, -2.6), Vector3(2.2, 1.2, 2.4), Color(0.19, 0.4, 0.25))
	_box_mesh(st, Vector3(-3.1, 2.55, -1.5), Vector3(2.4, 1.3, 2.4), Color(0.2, 0.42, 0.26))
	_box_mesh(st, Vector3(-4.6, 2.7, -0.2), Vector3(2.6, 1.1, 2.2), Color(0.17, 0.38, 0.24))
	# 红布条 ×12
	for sp in [
		Vector3(-6.2, 2.15, -1.6), Vector3(-5.4, 2.05, -1.0), Vector3(-4.2, 2.1, -0.75),
		Vector3(-3.4, 2.2, -1.3), Vector3(-2.8, 2.3, -2.4), Vector3(-3.1, 2.15, -3.2),
		Vector3(-4.0, 2.05, -3.7), Vector3(-5.2, 2.1, -3.6), Vector3(-6.3, 2.2, -2.8),
		Vector3(-3.6, 2.05, -0.6), Vector3(-5.8, 2.0, -0.9), Vector3(-4.4, 2.0, -4.0),
	]:
		_box_mesh(st, Vector3(sp.x, sp.y - 0.28, sp.z), Vector3(0.07, 0.56, 0.05), Color(0.8, 0.15, 0.13))
	_obs(-5.7, -3.1, -3.9, -1.3)
	# 石桌上的东西（保温桶/饭团/卤蛋/绿豆汤）
	_box_mesh(st, Vector3(-1.65, 0.9, -0.25), Vector3(0.28, 0.32, 0.28), Color(0.7, 0.74, 0.78))
	_box_mesh(st, Vector3(-1.15, 0.78, -0.05), Vector3(0.34, 0.06, 0.26), Color(0.86, 0.84, 0.76))
	_box_mesh(st, Vector3(-1.25, 0.83, -0.06), Vector3(0.12, 0.07, 0.1), Color(0.92, 0.9, 0.84))
	_box_mesh(st, Vector3(-1.05, 0.84, 0.02), Vector3(0.1, 0.09, 0.1), Color(0.82, 0.66, 0.36))
	_box_mesh(st, Vector3(-1.2, 0.8, -0.5), Vector3(0.3, 0.08, 0.22), Color(0.42, 0.6, 0.36))
	# 拴船铁桩 + 缆绳
	_box_mesh(st, Vector3(1.7, 0.55, 1.7), Vector3(0.05, 0.05, 0.8), Color(0.24, 0.22, 0.2))
	# 路牌
	_box_mesh(st, Vector3(-0.4, 0.95, 3.55), Vector3(0.1, 1.9, 0.1), Color(0.36, 0.28, 0.19))
	_box_mesh(st, Vector3(-0.4, 1.75, 3.55), Vector3(1.0, 0.42, 0.08), Color(0.56, 0.44, 0.3))
	_obs(-0.5, 3.48, -0.3, 3.62)
	# 对岸山影 / 芦苇
	_box_mesh(st, Vector3(10.6, 1.0, -2.5), Vector3(3.0, 2.6, 4.5), Color(0.18, 0.24, 0.26))
	_box_mesh(st, Vector3(10.8, 1.5, 1.8), Vector3(3.0, 3.6, 3.8), Color(0.2, 0.27, 0.28))
	_box_mesh(st, Vector3(-2.0, 1.2, -6.6), Vector3(9.0, 3.0, 2.4), Color(0.2, 0.26, 0.27))
	_box_mesh(st, Vector3(4.6, 1.9, -6.8), Vector3(7.0, 4.4, 2.4), Color(0.22, 0.29, 0.3))
	for rp in [Vector3(1.75, 0.0, -3.75), Vector3(1.7, 0.0, 4.35), Vector3(-0.4, 0.0, -4.2)]:
		_box_mesh(st, Vector3(rp.x, 0.35, rp.z), Vector3(0.06, 0.7, 0.06), Color(0.36, 0.44, 0.26))
		_box_mesh(st, Vector3(rp.x + 0.1, 0.42, rp.z + 0.08), Vector3(0.06, 0.84, 0.06), Color(0.42, 0.5, 0.3))
		_box_mesh(st, Vector3(rp.x - 0.1, 0.3, rp.z - 0.06), Vector3(0.06, 0.6, 0.06), Color(0.32, 0.4, 0.24))
	# 林岳的车（停在西南角）
	_box_mesh(st, Vector3(-6.4, 0.55, 4.5), Vector3(3.0, 0.55, 1.4), Color(0.36, 0.38, 0.42))
	_box_mesh(st, Vector3(-6.5, 0.98, 4.5), Vector3(1.7, 0.45, 1.25), Color(0.4, 0.42, 0.46))
	for wx in [-7.5, -5.3]:
		for wz in [3.95, 5.05]:
			_box_mesh(st, Vector3(wx, 0.3, wz), Vector3(0.56, 0.56, 0.18), Color(0.08, 0.08, 0.09))
	_commit_mesh("StructureMesh", st)

	# 石桌 + 石凳 + 拴船铁桩（圆柱）
	_add_cyl(Vector3(-1.4, 0.68, -0.1), 0.72, 0.12, Color(0.56, 0.56, 0.53))
	_add_cyl(Vector3(-1.4, 0.31, -0.1), 0.34, 0.62, Color(0.46, 0.46, 0.43))
	_obs(-2.12, -0.82, -0.68, 0.62)
	_add_cyl(Vector3(-2.7, 0.21, -0.1), 0.27, 0.42, Color(0.5, 0.5, 0.47))
	_obs(-2.97, -0.37, -2.43, 0.17)
	_add_cyl(Vector3(-0.1, 0.21, -0.1), 0.27, 0.42, Color(0.5, 0.5, 0.47))
	_obs(-0.37, -0.37, 0.17, 0.17)
	_add_cyl(Vector3(1.35, 0.42, 1.25), 0.11, 0.84, Color(0.2, 0.21, 0.23))
	_obs(1.24, 1.14, 1.46, 1.36)

	_label_fixed(Vector3(-0.4, 1.75, 3.6), "青石渡", 32, Color(0.96, 0.88, 0.68), 0.0095)

	add_omni(Vector3(-1.4, 2.0, 0.6), Color(1.0, 0.86, 0.68), 0.55, 10.0)
	add_omni(Vector3(-4.6, 2.4, -2.0), Color(0.9, 0.86, 0.66), 0.4, 7.0)
	add_omni(Vector3(4.0, 1.4, 0.8), Color(0.48, 0.7, 0.95), 0.45, 9.0)


# ================================================================ 8. repair_shop — 城东修车铺

func _build_repair_shop() -> void:
	add_env(Color(0.07, 0.07, 0.08), Color(0.85, 0.84, 0.8), 0.58)
	_add_sun(Vector3(-35.0, 160.0, 0.0), 0.36, Color(1.0, 0.88, 0.72))
	add_box(Vector3(0.0, -0.12, 0.2), Vector3(11.6, 0.2, 10.8), Color(0.08, 0.08, 0.09))
	add_plane(Vector3(0.0, 0.0, -0.1), Vector2(10.0, 8.0), Color(0.36, 0.36, 0.35))
	add_plane(Vector3(0.0, -0.005, 4.55), Vector2(12.8, 0.7), Color(0.44, 0.44, 0.42))
	add_plane(Vector3(0.0, -0.02, 6.1), Vector2(12.8, 2.5), Color(0.14, 0.15, 0.17))

	var st := _new_st()
	var cw := Color(0.56, 0.54, 0.5)
	_wall_x(st, -4.2, -5.2, 5.2, 2.8, 0.24, cw)
	_wall_z(st, -5.2, -4.2, 4.2, 2.8, 0.24, cw)
	_wall_z(st, 5.2, -4.2, 4.2, 2.8, 0.24, cw)
	# 南墙：两侧矮剖切 + 卷帘门洞（x -2.1..2.1）
	_wall_x(st, 4.2, -5.2, -2.1, 1.1, 0.16, Color(0.62, 0.6, 0.56))
	_wall_x(st, 4.2, 2.1, 5.2, 1.1, 0.16, Color(0.62, 0.6, 0.56))
	_box_mesh(st, Vector3(0.0, 2.72, 4.2), Vector3(10.5, 0.22, 0.26), Color(0.3, 0.28, 0.26))
	_box_mesh(st, Vector3(-2.1, 1.35, 4.2), Vector3(0.18, 2.7, 0.26), Color(0.34, 0.32, 0.3))
	_box_mesh(st, Vector3(2.1, 1.35, 4.2), Vector3(0.18, 2.7, 0.26), Color(0.34, 0.32, 0.3))
	# 半拉起的卷帘门
	for sy in [1.78, 1.9, 2.02, 2.14, 2.26, 2.38]:
		_box_mesh(st, Vector3(0.0, sy, 4.12), Vector3(3.9, 0.1, 0.08), Color(0.5, 0.52, 0.55))
	_box_mesh(st, Vector3(0.0, 2.5, 4.12), Vector3(4.0, 0.14, 0.16), Color(0.34, 0.36, 0.4))
	# 招牌
	_box_mesh(st, Vector3(0.0, 3.02, 4.18), Vector3(2.8, 0.52, 0.1), Color(0.42, 0.2, 0.14))
	_box_mesh(st, Vector3(0.0, 3.02, 4.22), Vector3(2.66, 0.42, 0.06), Color(0.56, 0.28, 0.18))
	# 门外路沿 / 电线杆
	_box_mesh(st, Vector3(0.0, 0.05, 4.9), Vector3(12.8, 0.1, 0.12), Color(0.54, 0.54, 0.52))
	_box_mesh(st, Vector3(5.6, 1.5, 5.4), Vector3(0.14, 3.0, 0.14), Color(0.28, 0.28, 0.3))
	# 工作台（北墙左侧）+ 工具架
	_box_mesh(st, Vector3(-2.9, 0.41, -3.55), Vector3(3.2, 0.82, 0.65), Color(0.4, 0.3, 0.2))
	_box_mesh(st, Vector3(-2.9, 0.86, -3.55), Vector3(3.32, 0.07, 0.76), Color(0.5, 0.4, 0.28))
	_obs(-4.55, -3.95, -1.22, -3.12)
	_box_mesh(st, Vector3(-2.9, 1.85, -4.04), Vector3(3.0, 1.05, 0.06), Color(0.3, 0.26, 0.22))
	for ti in 7:
		var tx := -4.15 + ti * 0.42
		var tool_col: Color = [Color(0.6, 0.62, 0.66), Color(0.72, 0.42, 0.22), Color(0.76, 0.2, 0.16)][ti % 3]
		_box_mesh(st, Vector3(tx, 1.85 + (0.12 if ti % 2 == 0 else -0.1), -3.98), Vector3(0.1, 0.36 + 0.1 * (ti % 3), 0.05), tool_col)
	# 台面：旧收音机（发光旋钮另加）、工具盒、零件
	_box_mesh(st, Vector3(-2.1, 1.03, -3.55), Vector3(0.44, 0.28, 0.22), Color(0.34, 0.26, 0.18))
	_box_mesh(st, Vector3(-2.02, 1.03, -3.43), Vector3(0.16, 0.16, 0.03), Color(0.1, 0.1, 0.12))
	_box_mesh(st, Vector3(-2.24, 1.24, -3.5), Vector3(0.02, 0.34, 0.02), Color(0.7, 0.72, 0.74))
	_box_mesh(st, Vector3(-3.55, 1.0, -3.55), Vector3(0.5, 0.22, 0.28), Color(0.66, 0.2, 0.16))
	_box_mesh(st, Vector3(-3.55, 1.13, -3.55), Vector3(0.16, 0.04, 0.06), Color(0.8, 0.78, 0.7))
	_box_mesh(st, Vector3(-1.6, 0.94, -3.6), Vector3(0.26, 0.12, 0.3), Color(0.3, 0.34, 0.38))
	# 西墙置物架 + 零件
	_box_mesh(st, Vector3(-4.86, 0.95, 0.6), Vector3(0.44, 1.9, 1.9), Color(0.38, 0.32, 0.24))
	for sy in [0.4, 0.95, 1.5]:
		_box_mesh(st, Vector3(-4.8, sy, 0.6), Vector3(0.5, 0.05, 1.86), Color(0.5, 0.42, 0.3))
	for i in 5:
		var pc: Color = [Color(0.6, 0.38, 0.24), Color(0.3, 0.42, 0.5), Color(0.66, 0.6, 0.44)][i % 3]
		_box_mesh(st, Vector3(-4.66, 0.6 + (i % 3) * 0.55, -0.05 + i * 0.32), Vector3(0.24, 0.3, 0.26), pc)
	_obs(-5.1, -0.45, -4.55, 1.65)
	# 机油桶 ×2 + 轮胎堆
	for dy in [[4.35, -2.8], [4.55, -2.0]]:
		_box_mesh(st, Vector3(dy[0], 0.42, dy[1]), Vector3(0.52, 0.84, 0.52), Color(0.3, 0.38, 0.46))
		_box_mesh(st, Vector3(dy[0], 0.6, dy[1]), Vector3(0.56, 0.1, 0.56), Color(0.72, 0.58, 0.24))
		_box_mesh(st, Vector3(dy[0], 0.82, dy[1]), Vector3(0.4, 0.06, 0.4), Color(0.22, 0.28, 0.34))
	_obs(4.0, -3.15, 4.9, -1.65)
	for ty in [0.09, 0.28, 0.47]:
		_box_mesh(st, Vector3(4.25, ty, 0.9 + (0.06 if ty > 0.3 else 0.0)), Vector3(0.64, 0.17, 0.64), Color(0.12, 0.12, 0.14))
		_box_mesh(st, Vector3(4.25, ty, 0.9 + (0.06 if ty > 0.3 else 0.0)), Vector3(0.36, 0.18, 0.36), Color(0.3, 0.3, 0.32))
	_obs(3.9, 0.55, 4.6, 1.3)
	# 二八自行车（在修）
	_box_mesh(st, Vector3(1.35, 0.34, 1.1), Vector3(0.1, 0.64, 0.64), Color(0.14, 0.14, 0.16))
	_box_mesh(st, Vector3(1.35, 0.34, 1.1), Vector3(0.14, 0.5, 0.5), Color(0.56, 0.58, 0.6))
	_box_mesh(st, Vector3(2.85, 0.34, 1.1), Vector3(0.1, 0.64, 0.64), Color(0.14, 0.14, 0.16))
	_box_mesh(st, Vector3(2.85, 0.34, 1.1), Vector3(0.14, 0.5, 0.5), Color(0.56, 0.58, 0.6))
	_box_mesh(st, Vector3(2.1, 0.64, 1.1), Vector3(1.45, 0.07, 0.07), Color(0.18, 0.2, 0.24))
	_box_mesh(st, Vector3(1.7, 0.5, 1.1), Vector3(0.07, 0.5, 0.07), Color(0.18, 0.2, 0.24))
	_box_mesh(st, Vector3(2.55, 0.82, 1.1), Vector3(0.07, 0.56, 0.07), Color(0.18, 0.2, 0.24))
	_box_mesh(st, Vector3(2.55, 1.08, 1.1), Vector3(0.07, 0.07, 0.62), Color(0.18, 0.2, 0.24))
	_box_mesh(st, Vector3(1.62, 0.88, 1.1), Vector3(0.28, 0.08, 0.16), Color(0.26, 0.18, 0.12))
	_box_mesh(st, Vector3(1.42, 0.68, 1.1), Vector3(0.42, 0.28, 0.34), Color(0.42, 0.36, 0.28))
	_obs(1.1, 0.75, 3.0, 1.45)
	# 小板凳 + 门口滴水的水管
	_box_mesh(st, Vector3(2.3, 0.22, 1.9), Vector3(0.36, 0.44, 0.36), Color(0.34, 0.42, 0.5))
	_box_mesh(st, Vector3(2.7, 0.55, 4.04), Vector3(0.06, 0.7, 0.06), Color(0.56, 0.58, 0.6))
	_box_mesh(st, Vector3(2.7, 0.88, 3.98), Vector3(0.06, 0.06, 0.18), Color(0.56, 0.58, 0.6))
	_box_mesh(st, Vector3(2.7, 0.014, 3.82), Vector3(0.56, 0.02, 0.36), Color(0.2, 0.3, 0.38))
	_commit_mesh("StructureMesh", st)

	# 旧收音机旋钮（微光）
	add_box(Vector3(-2.0, 1.11, -3.41), Vector3(0.18, 0.04, 0.02), Color(1.0, 0.72, 0.32), 1.2)

	_label_fixed(Vector3(0.0, 3.02, 4.27), "城东修车铺", 32, Color(0.98, 0.86, 0.6), 0.009)
	_label_fixed(Vector3(-3.6, 0.82, 4.3), "补胎 打气", 22, Color(0.88, 0.84, 0.74), 0.007)

	add_omni(Vector3(0.0, 2.3, 0.6), Color(1.0, 0.82, 0.58), 1.0, 9.0)
	add_omni(Vector3(-2.9, 1.6, -2.9), Color(1.0, 0.86, 0.64), 0.7, 5.5)
	add_omni(Vector3(0.0, 2.5, 4.6), Color(0.78, 0.86, 1.0), 0.7, 9.0)


# ================================================================ 9. auditorium — 临江二中礼堂

func _build_auditorium() -> void:
	add_env(Color(0.025, 0.025, 0.045), Color(0.68, 0.72, 0.88), 0.45)
	add_box(Vector3(0.0, -0.12, -0.1), Vector3(15.0, 0.2, 10.4), Color(0.07, 0.06, 0.08))
	add_plane(Vector3(0.0, 0.0, -0.1), Vector2(14.4, 9.6), Color(0.2, 0.18, 0.2))

	var st := _new_st()
	# 外墙：北墙 3.8 高（舞台背景），东西 3.0，南侧矮剖切 1.05
	_wall_x(st, -4.8, -7.2, 7.2, 3.8, 0.28, Color(0.26, 0.22, 0.22))
	_wall_z(st, -7.2, -4.8, 4.6, 3.0, 0.24, Color(0.36, 0.32, 0.3))
	_wall_z(st, 7.2, -4.8, 4.6, 3.0, 0.24, Color(0.36, 0.32, 0.3))
	_wall_x(st, 4.6, -7.2, 7.2, 1.05, 0.18, Color(0.3, 0.26, 0.26))
	# 舞台（x -5.4..5.4, z -4.6..-2.4, 高 0.42）+ 前沿台阶
	_box_mesh(st, Vector3(0.0, 0.21, -3.5), Vector3(10.8, 0.42, 2.2), Color(0.3, 0.22, 0.16))
	_obs(-5.4, -4.6, 5.4, -2.4)
	_box_mesh(st, Vector3(0.0, 0.09, -2.25), Vector3(4.2, 0.18, 0.5), Color(0.36, 0.27, 0.19))
	# 舞台立镜底座/镜框（镜面单独 Mesh）
	_box_mesh(st, Vector3(0.0, 0.5, -3.45), Vector3(1.5, 0.12, 0.7), Color(0.26, 0.18, 0.12))
	_box_mesh(st, Vector3(0.0, 1.5, -3.5), Vector3(1.32, 2.2, 0.1), Color(0.5, 0.36, 0.18))
	# 后台暗门（东墙 x=7.08，靠近舞台）
	_box_mesh(st, Vector3(7.02, 1.15, -3.3), Vector3(0.16, 2.3, 1.3), Color(0.16, 0.12, 0.1))
	_box_mesh(st, Vector3(6.95, 1.08, -3.52), Vector3(0.08, 2.05, 0.84), Color(0.2, 0.14, 0.1))
	_commit_mesh("StructureMesh", st)
	add_plane(Vector3(0.0, 0.425, -3.5), Vector2(10.6, 2.1), Color(0.36, 0.28, 0.2))

	# 红幕布（后幕 + 侧幕 + 檐幕）
	var cs := _new_st()
	for i in 15:
		var c: Color = Color(0.56, 0.08, 0.09) if i % 2 == 0 else Color(0.42, 0.06, 0.07)
		_box_mesh(cs, Vector3(-4.96 + i * 0.71, 1.78, -4.6), Vector3(0.7, 2.65, 0.08), c)
	for side in [-1.0, 1.0]:
		for i in 5:
			var c2: Color = Color(0.56, 0.08, 0.09) if i % 2 == 0 else Color(0.42, 0.06, 0.07)
			_box_mesh(cs, Vector3(5.2 * side, 1.78, -4.4 + i * 0.42), Vector3(0.12, 2.65, 0.4), c2)
	_box_mesh(cs, Vector3(0.0, 3.2, -4.58), Vector3(10.9, 0.3, 0.2), Color(0.38, 0.06, 0.07))
	_box_mesh(cs, Vector3(0.0, 3.37, -4.56), Vector3(10.9, 0.06, 0.12), Color(0.72, 0.58, 0.26))
	_commit_mesh("CurtainsMesh", cs)

	# 台下座椅（4 排 × 8 座；前排左侧为家长席，右侧留一个空位放花）
	var ss := _new_st()
	for row_i in 4:
		var rz: float = [-0.9, 0.3, 1.5, 2.7][row_i]
		for side in 2:
			for ci in 4:
				var sx: float = -4.8 + ci * 1.0 if side == 0 else 1.8 + ci * 1.0
				if row_i == 0 and side == 1 and ci == 1:
					continue
				var sc: Color = Color(0.46, 0.12, 0.14)
				if row_i == 0 and side == 0:
					sc = Color(0.16, 0.24, 0.38)
				_box_mesh(ss, Vector3(sx, 0.46, rz), Vector3(0.56, 0.1, 0.42), sc)
				_box_mesh(ss, Vector3(sx, 0.78, rz + 0.2), Vector3(0.56, 0.55, 0.09), sc)
				_box_mesh(ss, Vector3(sx, 0.22, rz), Vector3(0.08, 0.44, 0.08), Color(0.16, 0.14, 0.14))
		_obs(-5.15, rz - 0.28, -1.43, rz + 0.34)
		_obs(1.43, rz - 0.28, 5.15, rz + 0.34)
	# 空座位上的花束 + 夏棠校牌
	_box_mesh(ss, Vector3(2.8, 0.56, -0.9), Vector3(0.3, 0.16, 0.26), Color(0.86, 0.84, 0.76))
	_box_mesh(ss, Vector3(2.72, 0.68, -0.92), Vector3(0.12, 0.12, 0.12), Color(0.86, 0.36, 0.34))
	_box_mesh(ss, Vector3(2.88, 0.68, -0.88), Vector3(0.12, 0.12, 0.12), Color(0.92, 0.82, 0.5))
	_box_mesh(ss, Vector3(2.8, 0.6, -0.76), Vector3(0.16, 0.05, 0.1), Color(0.94, 0.94, 0.92))
	_commit_mesh("SeatsMesh", ss)

	# 舞台立镜（动态泛光）
	_mirror_mat = StandardMaterial3D.new()
	_mirror_mat.albedo_color = Color(0.62, 0.78, 0.94)
	_mirror_mat.roughness = 0.15
	_mirror_mat.emission_enabled = true
	_mirror_mat.emission = Color(0.55, 0.76, 1.0)
	_mirror_mat.emission_energy_multiplier = 0.65
	_mirror_base = 0.65
	var mm := MeshInstance3D.new()
	mm.name = "StageMirror"
	var mb := BoxMesh.new()
	mb.size = Vector3(1.02, 1.86, 0.04)
	mm.mesh = mb
	mm.material_override = _mirror_mat
	mm.position = Vector3(0.0, 1.5, -3.42)
	add_child(mm)
	# 聚光灯光斑
	add_box(Vector3(0.0, 0.44, -3.0), Vector3(2.0, 0.015, 1.3), Color(1.0, 0.94, 0.8), 0.65)

	_label_fixed(Vector3(0.0, 3.6, -4.58), "临江二中礼堂", 42, Color(0.95, 0.86, 0.6), 0.011)
	add_label(Vector3(-3.4, 1.35, -0.9), "家长席", 26, Color(0.95, 0.86, 0.6), 0.008, true)
	add_label(Vector3(2.8, 1.25, -0.9), "高三（1）班", 22, Color(0.92, 0.9, 0.84), 0.007, true)
	add_label(Vector3(6.75, 2.5, -3.3), "后台", 26, Color(0.9, 0.8, 0.66), 0.008, true)

	add_omni(Vector3(0.0, 3.2, -3.2), Color(1.0, 0.9, 0.72), 1.7, 11.0)
	add_omni(Vector3(-3.6, 2.8, -2.6), Color(1.0, 0.86, 0.68), 0.9, 7.0)
	add_omni(Vector3(3.6, 2.8, -2.6), Color(1.0, 0.86, 0.68), 0.9, 7.0)
	add_omni(Vector3(0.0, 3.2, 1.6), Color(0.62, 0.68, 0.86), 0.55, 12.0)
	add_omni(Vector3(6.4, 2.2, -3.3), Color(0.95, 0.62, 0.5), 0.5, 5.0)


# ================================================================ 10. school_gate — 临江二中校门口

func _build_school_gate() -> void:
	add_env(Color(0.08, 0.1, 0.16), Color(1.0, 0.86, 0.72), 0.6)
	_add_sun(Vector3(-36.0, 122.0, 0.0), 0.48, Color(1.0, 0.82, 0.62))
	add_box(Vector3(0.0, -0.13, 0.4), Vector3(15.4, 0.2, 11.8), Color(0.07, 0.08, 0.1))
	add_plane(Vector3(0.0, 0.0, 2.0), Vector2(14.4, 5.8), Color(0.44, 0.44, 0.42))
	add_plane(Vector3(0.0, 0.005, -2.9), Vector2(14.4, 4.0), Color(0.32, 0.36, 0.3))
	add_plane(Vector3(0.0, -0.01, 5.9), Vector2(14.4, 2.4), Color(0.14, 0.15, 0.18))

	var st := _new_st()
	# 校门：门柱 ×2 + 横梁 + 校名牌 + 高考横幅
	for px in [-1.9, 1.9]:
		_box_mesh(st, Vector3(px, 1.55, -1.8), Vector3(0.52, 3.1, 0.52), Color(0.62, 0.58, 0.52))
		_box_mesh(st, Vector3(px, 3.16, -1.8), Vector3(0.7, 0.16, 0.7), Color(0.46, 0.42, 0.38))
		_box_mesh(st, Vector3(px, 0.2, -1.8), Vector3(0.66, 0.4, 0.66), Color(0.5, 0.48, 0.44))
	_box_mesh(st, Vector3(0.0, 2.98, -1.8), Vector3(4.4, 0.56, 0.22), Color(0.22, 0.24, 0.28))
	_box_mesh(st, Vector3(0.0, 2.98, -1.67), Vector3(4.0, 0.44, 0.04), Color(0.3, 0.32, 0.38))
	_box_mesh(st, Vector3(0.0, 2.5, -1.72), Vector3(5.0, 0.42, 0.06), Color(0.62, 0.1, 0.1))
	# 铁门（向内打开）
	for gx in [-1.55, 1.55]:
		_box_mesh(st, Vector3(gx, 1.1, -1.15), Vector3(0.07, 2.0, 0.95), Color(0.16, 0.18, 0.2))
		for gz in [-1.45, -1.15, -0.85]:
			_box_mesh(st, Vector3(gx, 1.1, gz), Vector3(0.11, 2.05, 0.06), Color(0.22, 0.24, 0.27))
	# 围墙（东侧整段 + 西侧门卫室以北）
	var cw := Color(0.6, 0.57, 0.52)
	_wall_x(st, -1.8, 2.15, 7.2, 2.3, 0.24, cw)
	_wall_x(st, -1.8, -7.2, -5.6, 2.3, 0.24, cw)
	# 传达室（x -5.6..-2.15, z -1.8..0.3）
	_box_mesh(st, Vector3(-5.6, 1.3, -0.75), Vector3(0.18, 2.6, 2.1), Color(0.68, 0.66, 0.6))
	_box_mesh(st, Vector3(-2.15, 1.3, -0.75), Vector3(0.18, 2.6, 2.1), Color(0.68, 0.66, 0.6))
	_box_mesh(st, Vector3(-3.875, 1.3, 0.3), Vector3(3.45, 2.6, 0.18), Color(0.68, 0.66, 0.6))
	_box_mesh(st, Vector3(-3.875, 1.3, -1.8), Vector3(3.45, 2.6, 0.18), Color(0.68, 0.66, 0.6))
	_box_mesh(st, Vector3(-3.875, 2.66, -0.75), Vector3(3.8, 0.14, 2.5), Color(0.34, 0.32, 0.34))
	_box_mesh(st, Vector3(-4.55, 1.6, 0.4), Vector3(1.35, 0.85, 0.08), Color(0.5, 0.42, 0.32))
	_box_mesh(st, Vector3(-4.55, 1.15, 0.44), Vector3(1.5, 0.07, 0.14), Color(0.74, 0.72, 0.66))
	_box_mesh(st, Vector3(-2.72, 1.05, 0.41), Vector3(0.78, 2.05, 0.08), Color(0.34, 0.25, 0.17))
	_box_mesh(st, Vector3(-2.42, 1.02, 0.46), Vector3(0.06, 0.14, 0.06), Color(0.8, 0.7, 0.42))
	_obs(-5.7, -1.9, -2.05, 0.45)
	# 高三楼轮廓
	_box_mesh(st, Vector3(0.0, 3.25, -5.3), Vector3(11.0, 6.5, 2.2), Color(0.34, 0.36, 0.42))
	_box_mesh(st, Vector3(0.0, 6.55, -5.3), Vector3(11.4, 0.2, 2.4), Color(0.26, 0.28, 0.34))
	_box_mesh(st, Vector3(-6.1, 2.5, -5.4), Vector3(3.4, 5.0, 2.0), Color(0.31, 0.33, 0.39))
	_box_mesh(st, Vector3(0.0, 0.3, -3.6), Vector3(1.4, 0.6, 1.0), Color(0.44, 0.42, 0.4))
	# 警戒线立柱 + 黄线
	for px in [-4.8, 4.8]:
		_box_mesh(st, Vector3(px, 0.42, 0.75), Vector3(0.1, 0.84, 0.1), Color(0.32, 0.32, 0.3))
		_box_mesh(st, Vector3(px, 0.86, 0.75), Vector3(0.18, 0.08, 0.18), Color(0.86, 0.72, 0.18))
	_box_mesh(st, Vector3(0.0, 0.76, 0.75), Vector3(9.6, 0.1, 0.03), Color(0.86, 0.72, 0.18))
	# 梧桐树 ×2
	for tp in [Vector3(-6.2, 0.0, 1.1), Vector3(5.4, 0.0, 0.7)]:
		_box_mesh(st, Vector3(tp.x, 0.95, tp.z), Vector3(0.36, 1.9, 0.36), Color(0.32, 0.26, 0.18))
		_box_mesh(st, Vector3(tp.x, 2.4, tp.z), Vector3(2.3, 1.7, 2.3), Color(0.22, 0.38, 0.24))
		_box_mesh(st, Vector3(tp.x - 0.9, 2.0, tp.z + 0.4), Vector3(1.4, 1.1, 1.4), Color(0.26, 0.42, 0.26))
		_box_mesh(st, Vector3(tp.x + 0.8, 2.1, tp.z - 0.5), Vector3(1.3, 1.0, 1.3), Color(0.2, 0.36, 0.23))
		_obs(tp.x - 0.25, tp.z - 0.25, tp.x + 0.25, tp.z + 0.25)
	# 考场示意图板
	_box_mesh(st, Vector3(3.9, 1.15, -0.5), Vector3(1.2, 0.8, 0.06), Color(0.86, 0.84, 0.76))
	_box_mesh(st, Vector3(3.9, 0.38, -0.5), Vector3(0.08, 0.76, 0.08), Color(0.3, 0.3, 0.32))
	_box_mesh(st, Vector3(3.9, 0.08, -0.5), Vector3(0.7, 0.06, 0.36), Color(0.3, 0.3, 0.32))
	_obs(3.3, -0.7, 4.5, -0.3)
	# 广场地砖缝 + 路沿
	for lz in [1.6, 2.6, 3.6]:
		_box_mesh(st, Vector3(0.0, 0.012, lz), Vector3(14.0, 0.012, 0.04), Color(0.34, 0.34, 0.33))
	for lx in [-3.6, 0.0, 3.6]:
		_box_mesh(st, Vector3(lx, 0.012, 2.4), Vector3(0.04, 0.012, 4.6), Color(0.34, 0.34, 0.33))
	_box_mesh(st, Vector3(0.0, 0.07, 4.65), Vector3(14.4, 0.14, 0.18), Color(0.54, 0.54, 0.52))
	_commit_mesh("StructureMesh", st)

	# 教学楼亮灯窗 + 传达室窗（发光）
	var gs := _new_st()
	for wy in [1.6, 2.9, 4.2, 5.5]:
		for wi in 7:
			_box_mesh(gs, Vector3(-4.2 + wi * 1.4, wy, -4.16), Vector3(0.85, 0.55, 0.06), Color(1.0, 0.86, 0.56))
	for wy in [1.4, 2.8, 4.2]:
		for wi in 2:
			_box_mesh(gs, Vector3(-6.9 + wi * 1.6, wy, -4.36), Vector3(0.8, 0.5, 0.06), Color(1.0, 0.86, 0.56))
	_box_mesh(gs, Vector3(-4.55, 1.6, 0.43), Vector3(1.2, 0.7, 0.05), Color(1.0, 0.86, 0.56))
	_commit_glow("BuildingWindows", gs, Color(1.0, 0.86, 0.56), 0.62)

	# 旗杆 + 红旗
	_add_cyl(Vector3(0.0, 3.0, -3.6), 0.07, 6.0, Color(0.7, 0.72, 0.76))
	add_box(Vector3(0.5, 5.6, -3.6), Vector3(0.9, 0.6, 0.05), Color(0.8, 0.14, 0.12))

	_label_fixed(Vector3(0.0, 2.98, -1.62), "临江二中", 44, Color(0.98, 0.94, 0.82), 0.011)
	_label_fixed(Vector3(0.0, 2.5, -1.66), "2009 高考 · 临江二中考点", 24, Color(1.0, 0.9, 0.66), 0.0075)
	_label_fixed(Vector3(-4.55, 2.2, 0.42), "传达室", 28, Color(0.95, 0.92, 0.82), 0.008)
	_label_fixed(Vector3(0.0, 6.12, -4.12), "高三楼", 34, Color(0.9, 0.92, 0.96), 0.01)

	add_omni(Vector3(0.0, 3.0, 1.2), Color(1.0, 0.86, 0.68), 0.5, 11.0)
	add_omni(Vector3(-4.2, 2.0, 0.9), Color(1.0, 0.84, 0.6), 0.65, 5.0)
	add_omni(Vector3(2.5, 2.6, 3.2), Color(0.72, 0.82, 1.0), 0.4, 9.0)


# ================================================================ 11. school_office — 教导处办公室 + 走廊

func _build_school_office() -> void:
	add_env(Color(0.06, 0.065, 0.08), Color(0.9, 0.94, 0.98), 0.64)
	_add_sun(Vector3(-38.0, 148.0, 0.0), 0.34, Color(1.0, 0.92, 0.78))
	add_box(Vector3(0.0, -0.11, -0.15), Vector3(15.0, 0.18, 9.8), Color(0.08, 0.08, 0.09))
	add_plane(Vector3(0.0, 0.0, -0.15), Vector2(13.8, 8.4), Color(0.54, 0.55, 0.54))
	add_plane(Vector3(0.0, 0.006, 2.8), Vector2(13.6, 2.4), Color(0.6, 0.62, 0.62))

	var st := _new_st()
	var cw := Color(0.7, 0.72, 0.68)
	_wall_x(st, -4.5, -7.0, 7.0, 2.8, 0.24, cw)
	_wall_z(st, -7.0, -4.5, 4.2, 2.8, 0.24, cw)
	_wall_z(st, 7.0, -4.5, 4.2, 2.8, 0.24, cw)
	_wall_x(st, 4.2, -7.0, 7.0, 1.1, 0.18, Color(0.72, 0.7, 0.64))
	# 走廊 / 办公室隔墙 z=1.6（门洞 x -1.1..0.7）
	_wall_x(st, 1.6, -7.0, -1.1, 2.6, 0.16, cw)
	_wall_x(st, 1.6, 0.7, 7.0, 2.6, 0.16, cw)
	# 门框 + 半开的门 + 门牌底板
	_box_mesh(st, Vector3(-1.14, 1.1, 1.6), Vector3(0.14, 2.2, 0.26), Color(0.32, 0.24, 0.17))
	_box_mesh(st, Vector3(0.74, 1.1, 1.6), Vector3(0.14, 2.2, 0.26), Color(0.32, 0.24, 0.17))
	_box_mesh(st, Vector3(-0.2, 2.26, 1.6), Vector3(2.02, 0.14, 0.26), Color(0.32, 0.24, 0.17))
	_box_mesh(st, Vector3(-1.02, 1.05, 2.04), Vector3(0.07, 2.05, 0.9), Color(0.42, 0.3, 0.2))
	_box_mesh(st, Vector3(1.6, 2.0, 1.72), Vector3(1.0, 0.36, 0.06), Color(0.16, 0.22, 0.34))
	# 走廊地砖线
	for lz in [2.2, 2.85, 3.5]:
		_box_mesh(st, Vector3(0.0, 0.012, lz), Vector3(13.6, 0.012, 0.04), Color(0.52, 0.54, 0.54))
	# 北墙窗框 + 隔墙内窗窗框（玻璃在 WindowsGlow）
	for wx in [-5.6, 3.4]:
		_box_mesh(st, Vector3(wx, 1.8, -4.36), Vector3(2.0, 0.08, 0.1), Color(0.6, 0.62, 0.64))
		_box_mesh(st, Vector3(wx, 1.8, -4.36), Vector3(2.0, 1.36, 0.05), Color(0.66, 0.68, 0.7))
		_box_mesh(st, Vector3(wx, 1.8, -4.34), Vector3(0.06, 1.24, 0.08), Color(0.6, 0.62, 0.64))
	for wx in [-4.5, 4.7]:
		_box_mesh(st, Vector3(wx, 1.75, 1.71), Vector3(1.8, 0.08, 0.08), Color(0.56, 0.5, 0.42))
		_box_mesh(st, Vector3(wx, 1.75, 1.71), Vector3(1.8, 1.1, 0.06), Color(0.5, 0.44, 0.36))
		_box_mesh(st, Vector3(wx, 1.75, 1.73), Vector3(0.06, 1.0, 0.06), Color(0.56, 0.5, 0.42))
	_commit_mesh("StructureMesh", st)

	var ps := _new_st()
	# ---- 教导主任办公桌 ----
	_box_mesh(ps, Vector3(-2.2, 0.39, -0.5), Vector3(2.1, 0.78, 0.85), Color(0.36, 0.26, 0.18))
	_box_mesh(ps, Vector3(-2.2, 0.82, -0.5), Vector3(2.22, 0.06, 0.97), Color(0.5, 0.38, 0.26))
	_box_mesh(ps, Vector3(-2.2, 0.865, -0.5), Vector3(2.0, 0.025, 0.78), Color(0.62, 0.74, 0.82))
	_box_mesh(ps, Vector3(-2.75, 0.88, -0.6), Vector3(0.3, 0.012, 0.22), Color(0.92, 0.92, 0.88))
	_box_mesh(ps, Vector3(-2.35, 0.88, -0.42), Vector3(0.3, 0.012, 0.22), Color(0.92, 0.92, 0.88))
	_box_mesh(ps, Vector3(-2.55, 0.892, -0.38), Vector3(0.18, 0.006, 0.02), Color(0.78, 0.18, 0.14))
	_box_mesh(ps, Vector3(-2.0, 0.88, -0.7), Vector3(0.02, 0.012, 0.16), Color(0.2, 0.22, 0.26))
	_box_mesh(ps, Vector3(-1.42, 1.15, -0.32), Vector3(0.2, 0.05, 0.2), Color(0.3, 0.32, 0.36))
	_obs(-3.3, -1.0, -1.1, 0.0)
	# 主任椅（桌后）
	_box_mesh(ps, Vector3(-2.2, 0.48, -1.55), Vector3(0.58, 0.09, 0.54), Color(0.2, 0.2, 0.22))
	_box_mesh(ps, Vector3(-2.2, 0.85, -1.79), Vector3(0.58, 0.64, 0.08), Color(0.2, 0.2, 0.22))
	_box_mesh(ps, Vector3(-2.2, 0.22, -1.55), Vector3(0.1, 0.44, 0.1), Color(0.14, 0.14, 0.16))
	# 来访椅
	_box_mesh(ps, Vector3(-3.55, 0.44, 0.55), Vector3(0.46, 0.07, 0.44), Color(0.42, 0.34, 0.26))
	_box_mesh(ps, Vector3(-3.55, 0.68, 0.78), Vector3(0.46, 0.44, 0.06), Color(0.42, 0.34, 0.26))
	_box_mesh(ps, Vector3(-3.55, 0.2, 0.55), Vector3(0.07, 0.4, 0.07), Color(0.32, 0.26, 0.2))
	_obs(-3.85, 0.3, -3.25, 0.85)
	# 文件柜 ×2（北墙西侧）
	for fx in [-5.95, -4.95]:
		_box_mesh(ps, Vector3(fx, 0.95, -4.05), Vector3(0.9, 1.9, 0.48), Color(0.46, 0.52, 0.5))
		for i in 4:
			_box_mesh(ps, Vector3(fx, 0.32 + i * 0.44, -3.79), Vector3(0.78, 0.36, 0.04), Color(0.52, 0.58, 0.56))
			_box_mesh(ps, Vector3(fx, 0.32 + i * 0.44, -3.76), Vector3(0.24, 0.04, 0.03), Color(0.3, 0.32, 0.34))
	_obs(-6.45, -4.35, -4.45, -3.75)
	# 西墙书架
	_box_mesh(ps, Vector3(-6.82, 0.95, -1.8), Vector3(0.34, 1.9, 1.8), Color(0.42, 0.32, 0.22))
	for sy in [0.45, 0.95, 1.45]:
		_box_mesh(ps, Vector3(-6.68, sy, -1.8), Vector3(0.06, 0.05, 1.72), Color(0.54, 0.42, 0.3))
	for i in 12:
		var bc: Color = [Color(0.6, 0.28, 0.24), Color(0.24, 0.38, 0.5), Color(0.62, 0.56, 0.36), Color(0.3, 0.46, 0.34)][i % 4]
		_box_mesh(ps, Vector3(-6.64, 0.62 + (i / 4) * 0.5, -2.45 + (i % 4) * 0.36), Vector3(0.16, 0.34, 0.26), bc)
	# 沙发 + 茶几（东侧）
	_box_mesh(ps, Vector3(6.35, 0.32, -2.2), Vector3(0.9, 0.4, 2.2), Color(0.24, 0.3, 0.4))
	_box_mesh(ps, Vector3(6.7, 0.66, -2.2), Vector3(0.22, 0.72, 2.2), Color(0.2, 0.26, 0.36))
	_box_mesh(ps, Vector3(6.35, 0.5, -3.25), Vector3(0.9, 0.55, 0.2), Color(0.2, 0.26, 0.36))
	_box_mesh(ps, Vector3(6.35, 0.5, -1.15), Vector3(0.9, 0.55, 0.2), Color(0.2, 0.26, 0.36))
	_box_mesh(ps, Vector3(6.3, 0.48, -2.2), Vector3(0.24, 0.12, 0.6), Color(0.32, 0.38, 0.48))
	_obs(5.85, -3.35, 6.9, -1.05)
	_box_mesh(ps, Vector3(4.95, 0.25, -2.2), Vector3(0.85, 0.44, 1.15), Color(0.42, 0.32, 0.22))
	_box_mesh(ps, Vector3(4.95, 0.49, -2.2), Vector3(0.95, 0.05, 1.25), Color(0.54, 0.42, 0.28))
	_box_mesh(ps, Vector3(4.95, 0.56, -2.35), Vector3(0.16, 0.1, 0.16), Color(0.9, 0.92, 0.94))
	_box_mesh(ps, Vector3(4.95, 0.54, -1.95), Vector3(0.24, 0.04, 0.18), Color(0.82, 0.8, 0.72))
	_obs(4.5, -2.82, 5.4, -1.58)
	# 绿植（西墙门旁）
	_box_mesh(ps, Vector3(-6.35, 0.2, 0.9), Vector3(0.36, 0.4, 0.36), Color(0.5, 0.36, 0.26))
	_box_mesh(ps, Vector3(-6.35, 0.78, 0.9), Vector3(0.6, 0.74, 0.6), Color(0.24, 0.46, 0.28))
	# 走廊：两把椅子（办公室门口）+ 公告栏 + 灭火器 + 垃圾桶
	for cx in [1.15, 1.75]:
		_box_mesh(ps, Vector3(cx, 0.44, 2.0), Vector3(0.44, 0.06, 0.42), Color(0.36, 0.46, 0.52))
		_box_mesh(ps, Vector3(cx, 0.68, 1.82), Vector3(0.44, 0.44, 0.06), Color(0.34, 0.44, 0.5))
		_box_mesh(ps, Vector3(cx, 0.2, 2.0), Vector3(0.06, 0.4, 0.06), Color(0.28, 0.3, 0.34))
	_obs(0.85, 1.7, 2.05, 2.32)
	_box_mesh(ps, Vector3(2.9, 1.6, 1.72), Vector3(1.4, 0.85, 0.05), Color(0.22, 0.36, 0.3))
	for i in 4:
		_box_mesh(ps, Vector3(2.45 + i * 0.3, 1.6 + (0.1 if i % 2 == 0 else -0.08), 1.69), Vector3(0.24, 0.34, 0.04), Color(0.9, 0.88, 0.8))
	_box_mesh(ps, Vector3(6.5, 0.35, 3.9), Vector3(0.26, 0.5, 0.26), Color(0.74, 0.18, 0.15))
	_box_mesh(ps, Vector3(6.5, 0.66, 3.9), Vector3(0.1, 0.12, 0.1), Color(0.2, 0.2, 0.22))
	_box_mesh(ps, Vector3(-6.4, 0.3, 3.85), Vector3(0.36, 0.6, 0.36), Color(0.32, 0.44, 0.5))
	_commit_mesh("PropsMesh", ps)

	# 保温杯（圆柱）
	_add_cyl(Vector3(-1.42, 0.98, -0.32), 0.11, 0.3, Color(0.74, 0.76, 0.8))

	# 窗外天光（北墙 + 走廊隔墙内窗）
	var gs := _new_st()
	_box_mesh(gs, Vector3(-5.6, 1.8, -4.36), Vector3(1.86, 1.22, 0.05), Color(0.86, 0.92, 1.0))
	_box_mesh(gs, Vector3(3.4, 1.8, -4.36), Vector3(1.86, 1.22, 0.05), Color(0.86, 0.92, 1.0))
	_box_mesh(gs, Vector3(-4.5, 1.75, 1.69), Vector3(1.66, 0.96, 0.05), Color(0.86, 0.92, 1.0))
	_box_mesh(gs, Vector3(4.7, 1.75, 1.69), Vector3(1.66, 0.96, 0.05), Color(0.86, 0.92, 1.0))
	_commit_glow("WindowsGlow", gs, Color(0.86, 0.92, 1.0), 0.45)

	_label_fixed(Vector3(1.6, 2.0, 1.77), "教导处", 30, Color(0.96, 0.92, 0.78), 0.0085)
	add_label(Vector3(-5.7, 2.35, 3.3), "临江二中 · 教导楼", 26, Color(0.9, 0.86, 0.72), 0.008, true)

	add_omni(Vector3(-3.2, 2.5, 2.8), Color(0.9, 0.94, 1.0), 0.85, 10.0)
	add_omni(Vector3(3.4, 2.5, 2.8), Color(0.9, 0.94, 1.0), 0.85, 10.0)
	add_omni(Vector3(-2.2, 2.5, -0.8), Color(1.0, 0.92, 0.8), 0.95, 9.0)
	add_omni(Vector3(4.6, 2.5, -2.0), Color(0.86, 0.92, 1.0), 0.7, 8.0)


# ================================================================ 12. street_shop — 街口小卖部

func _build_street_shop() -> void:
	add_env(Color(0.08, 0.09, 0.12), Color(0.95, 0.9, 0.84), 0.6)
	_add_sun(Vector3(-36.0, 150.0, 0.0), 0.45, Color(1.0, 0.88, 0.72))
	add_box(Vector3(0.0, -0.12, 0.2), Vector3(12.6, 0.2, 10.4), Color(0.08, 0.08, 0.09))
	add_plane(Vector3(0.0, 0.0, -1.6), Vector2(10.0, 5.0), Color(0.44, 0.42, 0.38))
	add_plane(Vector3(0.0, 0.006, 2.3), Vector2(14.0, 2.6), Color(0.46, 0.46, 0.44))
	add_plane(Vector3(0.0, -0.01, 4.9), Vector2(14.0, 2.6), Color(0.14, 0.15, 0.17))

	var st := _new_st()
	var cw := Color(0.62, 0.58, 0.52)
	_wall_x(st, -4.2, -5.2, 5.2, 2.8, 0.24, cw)
	_wall_z(st, -5.2, -4.2, 1.0, 2.8, 0.24, cw)
	_wall_z(st, 5.2, -4.2, 1.0, 2.8, 0.24, cw)
	# 店面前墙：两侧矮剖切 + 门柱 + 卷帘门 + 招牌
	_wall_x(st, 1.0, -5.2, -2.15, 1.05, 0.16, Color(0.7, 0.66, 0.58))
	_wall_x(st, 1.0, 2.15, 5.2, 1.05, 0.16, Color(0.7, 0.66, 0.58))
	_box_mesh(st, Vector3(-2.15, 1.4, 1.0), Vector3(0.2, 2.8, 0.24), Color(0.4, 0.32, 0.24))
	_box_mesh(st, Vector3(2.15, 1.4, 1.0), Vector3(0.2, 2.8, 0.24), Color(0.4, 0.32, 0.24))
	_box_mesh(st, Vector3(0.0, 2.52, 1.0), Vector3(4.5, 0.22, 0.24), Color(0.4, 0.32, 0.24))
	for sy in [1.72, 1.84, 1.96, 2.08, 2.2, 2.32]:
		_box_mesh(st, Vector3(0.0, sy, 0.92), Vector3(4.0, 0.1, 0.07), Color(0.52, 0.54, 0.56))
	_box_mesh(st, Vector3(0.0, 2.42, 0.94), Vector3(4.1, 0.14, 0.16), Color(0.34, 0.36, 0.4))
	_box_mesh(st, Vector3(0.0, 2.95, 1.02), Vector3(4.2, 0.56, 0.1), Color(0.62, 0.14, 0.12))
	_box_mesh(st, Vector3(0.0, 2.95, 1.08), Vector3(4.0, 0.42, 0.05), Color(0.72, 0.2, 0.14))
	# 两侧邻铺墙面 + 窗洞
	_box_mesh(st, Vector3(6.0, 1.5, 2.3), Vector3(1.4, 3.0, 3.2), Color(0.52, 0.5, 0.47))
	_box_mesh(st, Vector3(5.28, 1.7, 2.2), Vector3(0.06, 0.9, 1.1), Color(0.2, 0.26, 0.34))
	_obs(5.3, 0.7, 6.8, 3.9)
	_box_mesh(st, Vector3(-6.4, 1.4, 2.4), Vector3(1.4, 2.8, 3.0), Color(0.48, 0.47, 0.44))
	_box_mesh(st, Vector3(-5.68, 1.7, 2.4), Vector3(0.06, 0.8, 1.0), Color(0.2, 0.26, 0.34))
	_obs(-7.2, 0.8, -5.7, 3.9)
	# 路沿 / 车道线 / 地砖缝 / 电线杆
	_box_mesh(st, Vector3(0.0, 0.05, 3.6), Vector3(14.0, 0.1, 0.14), Color(0.56, 0.56, 0.54))
	for dx in [-4.6, -1.4, 1.8, 4.6]:
		_box_mesh(st, Vector3(dx, 0.002, 4.9), Vector3(1.6, 0.02, 0.1), Color(0.82, 0.78, 0.55))
	for lx in [-4.2, -2.1, 0.0, 2.1, 4.2]:
		_box_mesh(st, Vector3(lx, 0.014, 2.3), Vector3(0.04, 0.012, 2.6), Color(0.36, 0.36, 0.35))
	_box_mesh(st, Vector3(4.95, 1.5, 3.3), Vector3(0.14, 3.0, 0.14), Color(0.3, 0.3, 0.32))
	_obs(4.75, 3.15, 5.05, 3.45)
	_commit_mesh("StructureMesh", st)

	var ps := _new_st()
	# 小卖部柜台
	_box_mesh(ps, Vector3(-0.8, 0.45, -0.1), Vector3(4.0, 0.9, 0.55), Color(0.5, 0.38, 0.24))
	_box_mesh(ps, Vector3(-0.8, 0.93, -0.1), Vector3(4.12, 0.06, 0.66), Color(0.62, 0.48, 0.3))
	_box_mesh(ps, Vector3(-0.8, 0.45, 0.19), Vector3(3.8, 0.7, 0.04), Color(0.44, 0.33, 0.2))
	_obs(-2.85, -0.4, 1.25, 0.25)
	# 台面：糖罐 ×2、棒棒糖罐、钱盒、秤、报纸
	for jp in [[-1.9, -0.15, 0.2, 0.28, 0.2], [-1.6, -0.2, 0.2, 0.26, 0.2]]:
		_box_mesh(ps, Vector3(jp[0], 1.11, jp[1]), Vector3(jp[2], jp[3], jp[4]), Color(0.68, 0.78, 0.82))
		_box_mesh(ps, Vector3(jp[0], 1.28, jp[1]), Vector3(jp[2] + 0.03, 0.05, jp[4] + 0.03), Color(0.76, 0.2, 0.16))
	_box_mesh(ps, Vector3(-1.25, 1.1, -0.18), Vector3(0.2, 0.26, 0.2), Color(0.72, 0.76, 0.8))
	for li in 4:
		_box_mesh(ps, Vector3(-1.32 + li * 0.05, 1.26, -0.2 + (li % 2) * 0.08), Vector3(0.07, 0.08, 0.07), [Color(0.9, 0.4, 0.42), Color(0.92, 0.78, 0.36), Color(0.44, 0.7, 0.84), Color(0.52, 0.78, 0.46)][li])
	_box_mesh(ps, Vector3(-0.1, 1.04, -0.15), Vector3(0.34, 0.16, 0.26), Color(0.18, 0.36, 0.3))
	_box_mesh(ps, Vector3(0.55, 1.02, -0.2), Vector3(0.3, 0.12, 0.24), Color(0.6, 0.62, 0.64))
	_box_mesh(ps, Vector3(0.95, 1.01, -0.12), Vector3(0.36, 0.1, 0.28), Color(0.86, 0.84, 0.76))
	# 后排货架 ×3（北墙）+ 零食饮料
	for bx in [-4.3, -2.75, -1.2]:
		_box_mesh(ps, Vector3(bx, 1.0, -4.12), Vector3(1.5, 2.0, 0.06), Color(0.36, 0.28, 0.2))
		for sy in [0.35, 0.8, 1.25, 1.7]:
			_box_mesh(ps, Vector3(bx, sy, -3.95), Vector3(1.5, 0.05, 0.44), Color(0.5, 0.4, 0.28))
			for gi in 6:
				var gc: Color = [Color(0.78, 0.22, 0.18), Color(0.88, 0.72, 0.28), Color(0.24, 0.44, 0.68), Color(0.3, 0.58, 0.34), Color(0.86, 0.48, 0.2), Color(0.86, 0.84, 0.76)][(gi + int(sy * 10.0)) % 6]
				_box_mesh(ps, Vector3(bx - 0.6 + gi * 0.23, sy + 0.2, -3.92), Vector3(0.18, 0.3, 0.26), gc)
	_obs(-5.05, -4.25, -0.45, -3.7)
	# 冰柜（东侧）
	_box_mesh(ps, Vector3(3.6, 0.44, -2.9), Vector3(1.8, 0.88, 0.8), Color(0.82, 0.84, 0.86))
	_box_mesh(ps, Vector3(3.6, 0.9, -2.9), Vector3(1.84, 0.08, 0.84), Color(0.34, 0.52, 0.68))
	_box_mesh(ps, Vector3(3.6, 0.93, -2.9), Vector3(0.5, 0.04, 0.08), Color(0.76, 0.78, 0.8))
	_obs(2.65, -3.35, 4.55, -2.45)
	# 墙边纸箱堆
	_box_mesh(ps, Vector3(-4.6, 0.3, -0.9), Vector3(0.75, 0.6, 0.65), Color(0.62, 0.5, 0.34))
	_box_mesh(ps, Vector3(-4.5, 0.72, -1.0), Vector3(0.56, 0.42, 0.52), Color(0.68, 0.56, 0.38))
	_obs(-5.0, -1.35, -4.1, -0.55)
	# 门口泡沫箱 + 康乃馨
	_box_mesh(ps, Vector3(2.65, 0.21, 1.45), Vector3(0.95, 0.42, 0.52), Color(0.88, 0.9, 0.88))
	_box_mesh(ps, Vector3(2.65, 0.43, 1.45), Vector3(0.76, 0.06, 0.34), Color(0.24, 0.34, 0.24))
	for fi in 10:
		var fx: float = 2.27 + fi * 0.085
		var fz: float = 1.38 + (fi % 2) * 0.12
		_box_mesh(ps, Vector3(fx, 0.58, fz), Vector3(0.03, 0.24, 0.03), Color(0.26, 0.44, 0.24))
		var fc: Color = [Color(0.9, 0.42, 0.5), Color(0.82, 0.18, 0.22), Color(0.94, 0.76, 0.78)][fi % 3]
		_box_mesh(ps, Vector3(fx, 0.74, fz), Vector3(0.12, 0.11, 0.12), fc)
	_obs(2.15, 1.17, 3.15, 1.73)
	# 街边木长椅 + 汽水箱
	_box_mesh(ps, Vector3(-3.8, 0.42, 1.55), Vector3(1.4, 0.08, 0.42), Color(0.5, 0.38, 0.26))
	_box_mesh(ps, Vector3(-3.8, 0.68, 1.8), Vector3(1.4, 0.4, 0.06), Color(0.44, 0.33, 0.22))
	for lx in [-4.35, -3.25]:
		_box_mesh(ps, Vector3(lx, 0.2, 1.55), Vector3(0.08, 0.4, 0.4), Color(0.22, 0.23, 0.26))
	_obs(-4.55, 1.3, -3.05, 1.88)
	_box_mesh(ps, Vector3(-2.6, 0.18, 1.3), Vector3(0.5, 0.36, 0.4), Color(0.36, 0.52, 0.6))
	for bi in 6:
		_box_mesh(ps, Vector3(-2.78 + (bi % 3) * 0.17, 0.42, 1.2 + (bi / 3) * 0.18), Vector3(0.1, 0.14, 0.1), [Color(0.72, 0.24, 0.18), Color(0.28, 0.56, 0.36)][bi % 2])
	_obs(-2.85, 1.1, -2.35, 1.5)
	_commit_mesh("PropsMesh", ps)

	_label_fixed(Vector3(0.0, 2.95, 1.12), "街口小卖部", 38, Color(0.98, 0.86, 0.5), 0.01)
	add_label(Vector3(2.65, 1.2, 1.45), "康乃馨 3元/支", 22, Color(1.0, 0.78, 0.82), 0.007, true)

	add_omni(Vector3(-0.8, 2.4, -1.6), Color(1.0, 0.84, 0.62), 1.05, 9.0)
	add_omni(Vector3(-3.2, 2.1, -2.9), Color(1.0, 0.86, 0.66), 0.65, 6.0)
	add_omni(Vector3(0.0, 1.9, 1.6), Color(1.0, 0.84, 0.64), 0.55, 6.0)
	add_omni(Vector3(3.4, 2.6, 3.2), Color(0.78, 0.86, 1.0), 0.45, 9.0)


# ================================================================ 13. mirror_lake — 镜界第 200 层 · 镜湖

func _build_mirror_lake() -> void:
	add_env(Color(0.004, 0.006, 0.016), Color(0.4, 0.5, 0.8), 0.45, true, Color(0.02, 0.04, 0.09), 0.012)
	add_plane(Vector3(0.0, -0.08, 0.0), Vector2(60.0, 60.0), Color(0.02, 0.025, 0.045))

	# 镜面材质（黑色镜湖）
	_mirror_mat = StandardMaterial3D.new()
	_mirror_mat.albedo_color = Color(0.016, 0.022, 0.04)
	_mirror_mat.metallic = 0.92
	_mirror_mat.roughness = 0.07
	_mirror_mat.emission_enabled = true
	_mirror_mat.emission = Color(0.06, 0.1, 0.2)
	_mirror_mat.emission_energy_multiplier = 0.35
	_mirror_base = 0.35
	_add_disc("MirrorLake", Vector3(0.0, -0.06, 0.0), 8.8, 0.12, _mirror_mat)
	_add_disc("GlowRing", Vector3(0.0, -0.002, 0.0), 6.95, 0.016, make_mat(Color(0.35, 0.7, 1.0), 1.4))
	_add_disc("MirrorCenter", Vector3(0.0, 0.002, 0.0), 6.82, 0.02, _mirror_mat)

	# 发光纹路（合并为 VeinsMesh）
	var vs := _new_st()
	for seg in [
		[-4.55, 0.0, 2.7, 0.08], [-1.825, 0.0, 1.75, 0.08], [1.825, 0.0, 1.75, 0.08], [4.55, 0.0, 2.7, 0.08],
		[0.0, -3.45, 0.9, 0.08], [0.0, -1.675, 1.45, 0.08], [0.0, 1.675, 1.45, 0.08], [0.0, 3.45, 0.9, 0.08],
	]:
		var sx: float = seg[0]
		var sz: float = seg[1]
		var sl: float = seg[2]
		_box_mesh(vs, Vector3(sx, 0.022, sz), Vector3(sl, 0.01, 0.08), Color(0.42, 0.76, 1.0))
	for cx in [-3.5, 3.5]:
		_box_mesh(vs, Vector3(cx, 0.022, 2.3), Vector3(2.2, 0.01, 0.08), Color(0.42, 0.76, 1.0))
		_box_mesh(vs, Vector3(cx, 0.022, -2.3), Vector3(2.2, 0.01, 0.08), Color(0.42, 0.76, 1.0))
	for cz in [-1.4, 1.4]:
		_box_mesh(vs, Vector3(2.7, 0.022, cz), Vector3(0.08, 0.01, 1.2), Color(0.42, 0.76, 1.0))
		_box_mesh(vs, Vector3(-2.7, 0.022, cz), Vector3(0.08, 0.01, 1.2), Color(0.42, 0.76, 1.0))
	for ax in [-1.6, 1.6]:
		_box_mesh(vs, Vector3(ax, 0.022, 3.8), Vector3(1.6, 0.01, 0.08), Color(0.42, 0.76, 1.0))
		_box_mesh(vs, Vector3(ax, 0.022, -3.8), Vector3(1.6, 0.01, 0.08), Color(0.42, 0.76, 1.0))
	for dg in [-1.0, 1.0]:
		_box_mesh(vs, Vector3(4.0 * dg, 0.022, 3.0), Vector3(1.1, 0.01, 0.08), Color(0.42, 0.76, 1.0))
		_box_mesh(vs, Vector3(4.0 * dg, 0.022, -3.0), Vector3(1.1, 0.01, 0.08), Color(0.42, 0.76, 1.0))
	var veins := _commit_glow("VeinsMesh", vs, Color(0.42, 0.76, 1.0), 1.6)
	_glow_mat = veins.material_override as StandardMaterial3D
	_glow_base = 1.6

	# 中央镜纹（同心圆环 + 镜心）
	_add_disc("SigilGlow", Vector3(0.0, 0.02, 0.0), 1.55, 0.02, make_mat(Color(0.46, 0.8, 1.0), 1.8))
	_add_disc("SigilInner", Vector3(0.0, 0.03, 0.0), 1.36, 0.02, _mirror_mat)
	_add_disc("SigilCore", Vector3(0.0, 0.045, 0.0), 0.34, 0.02, make_mat(Color(0.65, 0.88, 1.0), 2.2))

	# 悬浮碎镜 ×9（_process 浮动）
	var shard_specs := [
		[Vector3(-3.2, 1.6, -1.8), Vector3(1.0, 0.06, 0.68), Vector3(24, 28, 14)],
		[Vector3(3.4, 2.1, -2.4), Vector3(0.8, 0.05, 0.5), Vector3(-18, 52, 22)],
		[Vector3(-4.6, 2.6, 1.2), Vector3(1.2, 0.07, 0.72), Vector3(32, -24, -16)],
		[Vector3(4.4, 1.4, 1.8), Vector3(0.7, 0.05, 0.46), Vector3(12, 68, 30)],
		[Vector3(-1.6, 3.0, 2.8), Vector3(0.9, 0.06, 0.56), Vector3(-28, 16, 24)],
		[Vector3(1.8, 2.6, 2.6), Vector3(1.1, 0.06, 0.62), Vector3(20, -42, -18)],
		[Vector3(-5.2, 1.3, -2.8), Vector3(0.66, 0.05, 0.44), Vector3(38, 10, 26)],
		[Vector3(5.0, 2.8, -0.6), Vector3(0.84, 0.06, 0.52), Vector3(-14, 34, -24)],
		[Vector3(0.6, 1.9, -3.8), Vector3(0.76, 0.05, 0.48), Vector3(26, 58, 12)],
	]
	for i in shard_specs.size():
		var sp: Array = shard_specs[i]
		var spos: Vector3 = sp[0]
		var ssz: Vector3 = sp[1]
		var srot: Vector3 = sp[2]
		var sm := add_box(spos, ssz, Color(0.62, 0.82, 1.0), 0.75)
		sm.name = "Shard_%d" % i
		sm.rotation_degrees = srot
		_shards.append(sm)
		_shard_base.append(spos)

	# 远处悬浮碎镜 + 尘埃 + 地平线光带
	var fs := _new_st()
	var far_specs := [
		[-11.0, 2.2, -4.0, 2.6, 0.1, 1.6], [12.0, 3.0, -2.0, 2.2, 0.1, 1.4], [-8.0, 1.2, -10.0, 3.0, 0.12, 1.8],
		[6.0, 2.6, -11.0, 2.4, 0.1, 1.5], [10.0, 1.8, 7.0, 2.8, 0.1, 1.7], [-10.0, 2.8, 8.0, 2.6, 0.1, 1.6],
		[0.0, 4.0, -13.0, 3.4, 0.12, 2.0], [-13.0, 1.5, 2.0, 2.0, 0.1, 1.3], [13.0, 1.2, 4.0, 2.2, 0.1, 1.4],
		[3.0, 1.6, 12.0, 2.6, 0.1, 1.6], [-4.0, 2.0, 13.0, 2.4, 0.1, 1.5], [9.0, 3.6, -9.0, 2.8, 0.12, 1.7],
	]
	for fd in far_specs:
		_box_mesh(fs, Vector3(fd[0], fd[1], fd[2]), Vector3(fd[3], fd[4], fd[5]), Color(0.35, 0.58, 0.9))
	_commit_glow("FarShardsMesh", fs, Color(0.35, 0.58, 0.9), 0.55)
	var ds := _new_st()
	for i in 40:
		var ang := float(i) * 2.399
		var rad := 8.5 + float(i % 7) * 1.35
		var dsz := 0.07 + float(i % 3) * 0.035
		_box_mesh(ds, Vector3(cos(ang) * rad, 1.0 + float((i * 7) % 11) * 0.5, sin(ang) * rad), Vector3(dsz, dsz, dsz), Color(0.75, 0.88, 1.0))
	_commit_glow("DustMesh", ds, Color(0.75, 0.88, 1.0), 1.2)
	add_box(Vector3(0.0, 3.0, -17.0), Vector3(46.0, 0.7, 0.3), Color(0.2, 0.38, 0.8), 0.7)

	add_label(Vector3(0.0, 2.5, -4.6), "第 200 层 · 镜湖", 34, Color(0.72, 0.88, 1.0), 0.0095, true)

	add_omni(Vector3(0.0, 2.4, 0.0), Color(0.45, 0.68, 1.0), 1.5, 16.0)
	add_omni(Vector3(-4.0, 2.6, 3.0), Color(0.5, 0.45, 1.0), 0.85, 11.0)
	add_omni(Vector3(4.0, 2.6, -3.0), Color(0.35, 0.75, 1.0), 0.85, 11.0)
