# 步骤 12 · 合并为一条主线 + 一个地图一个场景（v0.7）

> 作者 19:28 反馈：① 不要两条线互不打扰，要**合并**；② 用 Godot 编辑器打开项目看不到任何场景——"不是应该一个地图一个场景吗？把所有的场景全部合并在一起是什么意思？"
> 本次交付：**v0.7**——两条线合并成一条主线；所有地图拆成独立的 `.tscn` 场景文件（`scenes/maps/*.tscn`，Godot 编辑器可直接打开查看/编辑）；`scenes/boot/main.tscn` 只做入口（UI + 流程控制器），运行时加载对应地图场景。

## 1. 合并后的主线（一条线，4 个章节起点）

**序章 · 镜界研究所（七年前实验室事故，操作许闻）** → 通道（方岚/高远/钟怀远 + 游走研究员）→ 三号镜室实验（选项）→ 事故 →「七 年 后」→
**第一天 · 临江二中（林昼）** → 家清晨床上醒来 → 客厅早饭 → 出门 → 教室：陈立介绍转学生 → 回座位 → 第一节数学 → 下课（陈立离开、同学走动、夏栀/顾清岚/周航头顶五角星）→ 认识三位同学（重复对话确认框）→ 前门放学 →
**第一章 · 镜之门（放学后）** → 黄昏教室值日打扫、最后一个走 → 走廊偷听（夏栀/顾清岚争吵、镜面手伸进去、门没锁）→ 社团教室镜门 → 镜中世界（捡铁管 → 实时动作战斗教学：挥刀/震刀/扇形范围判定）→ 两位学姐赶到 → 镜中大厅（主城）→ 博士介绍并邀请当队长 →「第 一 章 · 完 / 第二章 · 正式生活 待续」。

- 标题章节选择 4 个按钮：序章 / 第一天（家→教室）/ 第一章·镜之门（放学后）/ 第二章·正式生活（待续）——都是同一条主线上的起点（选后面的会从该处一路走到结尾）。
- `main.gd` 重写（约 1500 行，去掉旧 day2/day3 流程、回合制战斗 UI、旧结局）：`_on_school_exit()` → `_day1_end()` 播完 `school_end` 后直接 `_enter_classroom_clean()`（原来切第二天，现在合并进镜之门）。
- 归档未接入主线（保留在仓库、不删除）：旧第二天/第三天对白 `chapter_day2.json`/`chapter_day3.json`、`battle_system.gd`/`battle_ui.gd`/`battle.json`、`rift_outer.tscn`/`rift_deep.tscn`、`school_stage.gd`。`DialogueDB.DLG_PATHS` 只加载 `chapter0.json`、`chapter1.json`、`chapter2.json`。

## 2. 一个地图一个场景（`scenes/maps/*.tscn`）

- 之前所有地图都是舞台脚本在 `_ready()` 里用代码一块块 `add_box` 搭出来的，项目里只有 `scenes/boot/main.tscn` 一个场景 → 在 Godot 编辑器里看不到任何地图。
- 现在：
  - `StageBase` 的配置字段改为 `@export`（`spawn_point / walk_bounds / obstacles / player_model / bgm / cam_offset / cam_look_offset / cam_anchor`），并新增 `@export var baked` 与 `bake_skip_runtime`。
  - 每个舞台脚本 `_ready()` 开头：`if baked: bind_baked(); return`（加载烘焙场景时不再用代码搭几何，只绑定运行期引用）；`baked=false` 时保留原来的代码搭建逻辑。NPC、游走者、坐姿同学、星标、战斗控制器等运行期对象统一放在 `_setup_runtime()`（烘焙时 `bake_skip_runtime=true` 跳过，运行时由 `bind_baked()` 调用生成）。
  - 动态节点命名以便重新绑定：`CamAnchor`、`ClubDoorPivot`、`DoorLight`、`DoorOmni`、`MirrorSurface`、`DeviceLight`、`WeaponProp`、`FloatShard_*`、`MainScreen`、`BlinkLamp_*`、`AlarmLamp_*`、`BathMirror`。
  - 工具 `tools/bake_maps.gd`（`godot --headless --path . --script res://tools/bake_maps.gd`）实例化各舞台脚本（`bake_skip_runtime=true`），把搭好的静态节点树递归设 owner 后 `PackedScene.pack` 保存为 `scenes/maps/<name>.tscn`。已生成 11 个场景：`classroom_clean`、`school_corridor`、`clubroom`、`mirror_arena`、`mirror_hall`、`classroom`、`home`（清晨版）、`lab_corridor`、`lab_room`、`rift_outer`、`rift_deep`。
  - `main.gd` 新增 `_load_map(key)`：`load("res://scenes/maps/<key>.tscn").instantiate()`，替换原来的 `XxxStage.new()`；场景里保存的 `spawn_point / walk_bounds / obstacles / cam_*` 直接生效，`main` 只按需覆盖 `mode`（家）、`phase/spawn_point`（旧教室）、`spawn_point`（家各出生点）。

## 3. 验证

- `python tools/validate.py` → **PASS**（31 脚本、8 JSON、角色 22（16 角色+6 怪物）、冒烟 OK、assets 8.8MB）。
- `--flow`（合并主线全自动：自动对白 + 自动动作战斗）→ **FLOW_OK stage=end elapsed=151.9s**：`lab_corridor → home(day1) → school(day1) → clean → corridor → corridor_listened → clubroom → arena → hall → end`，无 SCRIPT ERROR / 超时 / missing。
- `--stage=` 各烘焙场景截图复核：`v7_title.png`（4 按钮章节选择）、`v7_lab_corridor.png`、`v7_lab_room.png`、`v7_home.png`（床上仰卧+父母 NPC）、`v7_school.png`（旧教室下课后：三颗星标+坐姿/走动同学）、`v7_clean.png`、`v7_corridor.png`、`v7_clubroom.png`、`v7_arena.png`（动作战斗 HUD+镜屑）、`v7_hall.png`（大厅/博士/学姐/研究员/大屏）。
- APK v0.7：`build/android/pojie_shijie_v0.7.apk`，38,878,401 字节，`com.pojieshijie.mobile` 0.7(7)，arm64-v8a，`screenOrientation=11`，v2+v3 签名，zipalign 通过，SHA-256 `9da67d3fd25981bd744d6552dad3df81d1aab222e6b07a834bc69e906dbb9f10`；包内确认 `assets/scenes/maps/*.tscn.remap` 共 11 个地图场景。

## 4. 踩坑

1. 烘焙场景里的 `spawn_point` 等导出属性会随场景保存；`main` 在 `add_child` 前覆盖 `st.spawn_point` / `st.mode` / `st.phase` 时，`bind_baked()` 不能再用常量覆盖它们（`_setup_runtime()` 按当前 `mode/phase` 生成 NPC）。
2. 运行期对象（NPC/坐骑/星标/战斗控制器/游走者）不能烘焙进场景（否则会重复生成或引用失效）→ 统一放 `_setup_runtime()`，烘焙时用 `bake_skip_runtime` 跳过。
3. 材质引用（镜面呼吸、主屏脉动、警示灯闪烁）在烘焙后需从命名节点的 `material_override` 取回（`bind_baked` 中按名字查找）。
4. `main.gd` 改为 `_load_map("...") as XxxStage` 强转，避免在 `StageBase` 类型上直接访问子类属性。
