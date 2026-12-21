# 五卷剧情地点地图（13 张 · 2026-12-21）

新增 `StoryLocationStage`（`scripts/stages/story_location_stage.gd`）与烘焙工具 `tools/bake_story_maps.gd`，为五卷剧情提供 13 张可走 3D 地图（一个地点一个场景，`scenes/maps/<key>.tscn`）。未改动现有 21 张地图、`main.gd`、`stage_base.gd`、`tools/bake_maps.gd` 或任何现有脚本/数据。

## 约定

- 脚本：`class_name StoryLocationStage extends StageBase`，`@export var location_id: String = ""`。
- 锚点：`const ANCHORS`（`location_id -> {anchor_name: Vector3(x, 0, z)}`），方法 `anchor_pos(id)`（不存在时回退 `default` → `center`）、`anchor_names()`。每张地图都含 `default`、`center`，且 `spawn_point == anchor_pos("default")`。
- 每张地图均设置 `spawn_point`、`walk_bounds`（Rect2，玩家可走范围）、`bgm`、`cam_offset` / `cam_look_offset`（x 均为 0）。室内机位 11.2~13.8m，室外 13.4~14.2m。
- 烘焙模式：`_ready()` 开头 `if baked: bind_baked(); return`；`bake_skip_runtime=true` 时不建运行期对象；`_setup_runtime()` 为空（无 NPC，NPC 由剧情引擎运行时添加）；`bind_baked()` 调 `super.bind_baked()` 并按节点名重新绑定动态材质/灯光/悬浮碎镜（`OldMirror`、`StageMirror`、`MirrorLake`、`VeinsMesh`、`LanternGlow`、`DoorSeam`、`FlickerLight`、`Shard_0..8`）。
- 几何：`add_box/add_plane/add_solid_box/add_label/add_omni/add_env`；重复密集的墙、课桌、墓碑、座椅、货架、幕布等用 `SurfaceTool` 顶点色合并为单个网格（同 `classroom_clean` 的 `DesksMesh`）。PS1 低模色块；静态中文 Label3D（“临江二中”“教导处”“心理科”等）。
- 空地边界：室外地图用矮石墙/护栏/江堤/邻铺墙面/马路围合，`walk_bounds` 全部落在可见地板内；室内地图用墙体 + 门洞 + 家具障碍（`obstacles`）约束。
- `docs/reports/story_maps.md` 之外仅新建：`scripts/stages/story_location_stage.gd`（+ Godot 自动生成的 `.gd.uid`）、`tools/bake_story_maps.gd`、13 个 `scenes/maps/<key>.tscn`。

## 13 张地图总表

| key | 主题 | bgm | walk_bounds (x0, z0, w, d) | spawn=default | cam_offset / cam_look_offset | 烘焙后 Mesh/总节点 |
|---|---|---|---|---|---|---|
| `car` | 临江街边 / 林岳的车旁（小汽车、人行道、远处楼房、路灯、行道树） | bgm_town.mp3 | `(-5.6, 0.4, 11.2, 3.2)` | (1.2, 2.4) | (0, 12.6, 6.0) / (0, 0.7, -0.5) | 16 / 22 |
| `old_school` | 临江二中旧校舍（门口门厅、走廊、旧教室白布课桌+黑板残字、旧社团活动室穿衣镜+碎镜片） | bgm_town.mp3 | `(-6.4, -4.0, 12.8, 8.2)` | (0.0, 3.9) | (0, 13.4, 6.5) / (0, 0.7, -0.5) | 9 / 22 |
| `old_school_basement` | 旧校舍地下（水泥地、管道、封死铁门门缝透光、楼梯口、木箱油桶） | bgm_rift.ogg | `(-5.0, -3.7, 10.0, 7.4)` | (0.4, 3.0) | (0, 11.8, 5.6) / (0, 0.7, -0.4) | 9 / 16 |
| `hospital` | 市医院（门诊走廊候诊椅、心理科诊室、病房病床） | bgm_town.mp3 | `(-6.6, -3.9, 13.2, 7.5)` | (-4.3, 2.5) | (0, 13.2, 6.2) / (0, 0.7, -0.5) | 6 / 14 |
| `river_park` | 河滨公园 / 江堤（石板路、江水、长椅、树、灯笼/河灯、夏夜祭摊位） | bgm_town.mp3 | `(-7.2, -0.75, 14.4, 5.35)` | (-2.6, 2.4) | (0, 13.4, 6.5) / (0, 0.7, -0.5) | 6 / 14 |
| `graveyard` | 山坡公墓（石阶、墓碑群、爷爷的墓+供品台、松树、远山） | bgm_town.mp3 | `(-6.4, -4.2, 12.8, 8.4)` | (0.0, 3.8) | (0, 13.8, 6.8) / (0, 0.7, -0.5) | 5 / 11 |
| `qingshi_du` | 青石渡老渡口（江堤石阶、江面、老榕树红布条、石桌石凳、拴船铁桩、围栏） | bgm_town.mp3 | `(-7.0, -4.0, 8.9, 7.8)` | (-5.6, 3.2) | (0, 13.6, 6.6) / (0, 0.7, -0.5) | 9 / 15 |
| `repair_shop` | 城东修车铺（半拉卷帘门、工作台工具架、二八自行车、机油桶、旧收音机） | bgm_town.mp3 | `(-4.8, -3.4, 9.6, 7.3)` | (0.0, 3.1) | (0, 11.2, 5.3) / (0, 0.7, -0.4) | 6 / 13 |
| `auditorium` | 临江二中礼堂（红幕布舞台、立镜、聚光灯光斑、台下座位、家长席、空位花束、后台暗门） | bgm_town.mp3 | `(-6.3, -4.0, 12.6, 8.1)` | (0.0, 3.6) | (0, 13.8, 6.5) / (0, 0.7, -0.5) | 8 / 18 |
| `school_gate` | 临江二中校门口（校门门柱/校名牌/高考横幅、警戒线、传达室、高三楼+亮灯窗、梧桐树） | bgm_town.mp3 | `(-6.2, -0.2, 12.4, 4.0)` | (0.0, 2.9) | (0, 13.4, 6.4) / (0, 0.7, -0.5) | 8 / 17 |
| `school_office` | 教导处办公室 + 走廊（办公桌玻璃台板/保温杯、文件柜、沙发茶几、隔墙内窗、门牌） | bgm_town.mp3 | `(-6.2, -3.8, 12.4, 7.4)` | (-0.2, 2.8) | (0, 12.8, 6.0) / (0, 0.7, -0.5) | 7 / 15 |
| `street_shop` | 街口小卖部（柜台、半拉卷帘门、货架、冰柜、泡沫箱康乃馨、街边/木长椅/电线杆） | bgm_town.mp3 | `(-5.8, -3.4, 11.6, 6.9)` | (0.5, 2.6) | (0, 11.8, 5.5) / (0, 0.7, -0.4) | 6 / 14 |
| `mirror_lake` | 镜界第 200 层·镜湖（黑色镜面、发光纹路/中央镜纹、无边暗空、悬浮碎镜×9、尘埃/远碎镜） | bgm_rift.ogg | `(-6.5, -4.5, 13.0, 9.0)` | (0.0, 3.8) | (0, 14.2, 7.0) / (0, 0.7, -0.5) | 20 / 25 |

> 所有表内坐标均为 (x, z)，y 恒为 0。Mesh/总节点为烘焙后运行时统计（总节点含 Mesh、Label3D、灯光、WorldEnvironment；全部 < 40）。

## 各图锚点清单（x, z）

| key | 锚点 |
|---|---|
| `car` | `default` (1.2, 2.4)、`center` (0.0, 1.8)、`dad` (-2.6, 0.75)、`door` (-0.8, 0.75)、`home` (4.6, 2.8)、`street` (-4.6, 2.6)、`curb` (0.6, 0.9) |
| `old_school` | `default` (0.0, 3.9)、`center` (0.0, 0.6)、`gate` (0.0, 3.9)、`guard` (-1.6, 3.6)、`yard` (0.0, 4.0)、`hall` (0.0, 2.9)、`corridor` (0.0, -0.6)、`classroom` (-3.0, 1.4)、`clubroom` (4.4, -2.2)、`mirror` (5.5, -2.4) |
| `old_school_basement` | `default` (0.4, 3.0)、`center` (0.0, 0.4)、`door` (1.6, -2.7)、`stairs` (-3.4, 2.25)、`wall` (-2.8, 0.4)、`corner` (4.3, 1.0)、`pipe` (-4.2, -1.8) |
| `hospital` | `default` (-4.3, 2.5)、`center` (0.0, 2.5)、`corridor` (2.6, 2.5)、`clinic` (-3.5, 0.4)、`desk` (-3.5, -0.25)、`ward` (3.6, -0.6)、`bed` (2.2, -1.45) |
| `river_park` | `default` (-2.6, 2.4)、`center` (0.0, 2.2)、`bench` (-3.2, 1.3)、`river` (0.6, -0.35)、`stall` (4.4, 3.4)、`plaza` (0.4, 2.7)、`tree` (-5.5, 3.2) |
| `graveyard` | `default` (0.0, 3.8)、`center` (0.0, 0.8)、`grave` (0.0, -0.25)、`steps` (0.0, 3.0)、`car` (4.4, 3.6) |
| `qingshi_du` | `default` (-5.6, 3.2)、`center` (-2.6, 1.2)、`stone_table` (-1.4, 1.15)、`river` (0.7, 2.7)、`steps` (0.4, 3.2)、`banyan` (-2.9, -1.3)、`car` (-6.0, 3.3) |
| `repair_shop` | `default` (0.0, 3.1)、`center` (0.0, 0.4)、`shen` (0.5, 1.4)、`door` (0.0, 3.4)、`bench` (-2.9, -2.5)、`bike` (2.2, 2.0)、`radio` (-2.1, -2.5) |
| `auditorium` | `default` (0.0, 3.6)、`center` (0.0, 1.2)、`door` (0.0, 3.85)、`stage` (0.0, -1.8)、`backstage` (6.2, -3.2)、`parent_seat` (-3.4, -1.8)、`empty_seat` (2.8, -1.8) |
| `school_gate` | `default` (0.0, 2.9)、`center` (0.0, 1.6)、`gate` (0.0, -0.1)、`line` (0.0, 1.2)、`guard` (-4.0, 1.3)、`building` (0.0, 0.4)、`board` (3.9, 0.4)、`tree` (4.6, 1.3) |
| `school_office` | `default` (-0.2, 2.8)、`center` (0.0, 1.0)、`dean` (-2.2, -1.45)、`door` (-0.2, 1.9)、`desk` (-2.2, 0.5)、`corridor` (-4.0, 2.8)、`corridor_east` (4.2, 2.8)、`sofa` (4.9, -0.9) |
| `street_shop` | `default` (0.5, 2.6)、`center` (0.0, 1.2)、`wang` (-0.8, -0.85)、`counter` (-0.8, 0.75)、`door` (0.0, 1.35)、`flower` (2.65, 2.15)、`street` (4.3, 2.9)、`shelf` (-2.75, -2.9) |
| `mirror_lake` | `default` (0.0, 3.8)、`center` (0.0, 0.0)、`edge` (0.0, 4.3)、`south` (0.0, 3.8)、`north` (0.0, -3.8)、`east` (3.8, 0.0)、`west` (-3.8, 0.0)、`reflection` (0.0, -1.7)、`shard` (2.8, -1.6) |

> 以上 13 张地图的所有锚点均在各自 `walk_bounds` 内，且均未被 `obstacles`（按玩家半径 0.28 外扩）卡住；各图 `spawn_point` 同样验证通过。

## 与剧情引擎对接

- `scripts/story/story_director.gd` 通过 `if st.has_method("anchor_pos"): st.call("anchor_pos", anchor)` 取点，本实现完全兼容；未提供的名字会按 `default` → `center` 兜底。
- 已对照 `data/story/flow_vol3.json` / `flow_vol4.json` 实际使用的锚点补齐：`car`（`dad`、`curb`）、`school_gate`（`guard`、`line`、`gate`）、`hospital`（`clinic`、`corridor`、`desk`）、`qingshi_du`（`river`、`stone_table`）、`repair_shop`（`shen`）、`river_park`（`stall`、`river`）、`auditorium`（`backstage`、`door`、`parent_seat`、`empty_seat`）、`old_school_basement`（`door`、`stairs`、`center`）、`school_office`（`center`、`default`）、`street_shop`（`wang`）。
- 同时对齐了 `StoryDirector.NEW_MAP_FALLBACK` 里的别名：`curb`、`guard`、`yard`、`corridor`、`wall`、`tree`、`steps`、`radio`、`door`、`board`、`shelf`、`south`、`east`、`west` 等，后续卷直接引用不会落到 `default`。
- 注：`scripts/boot/main.gd` 的 `MAP_SCENES` 已由主线开发者并行加入这 13 个 key（指向 `res://scenes/maps/<key>.tscn`）；本任务未改动 `main.gd`。

## 烘焙结果

命令：

```
"D:/Godot/4.7.2-stable/Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:/Users/admin/Desktop/破裂的世界" --script res://tools/bake_story_maps.gd
```

输出（13/13 成功，pack=0 save=0）：

```
BAKED car pack=0 save=0 children=22
BAKED old_school pack=0 save=0 children=22
BAKED old_school_basement pack=0 save=0 children=16
BAKED hospital pack=0 save=0 children=14
BAKED river_park pack=0 save=0 children=14
BAKED graveyard pack=0 save=0 children=11
BAKED qingshi_du pack=0 save=0 children=15
BAKED repair_shop pack=0 save=0 children=13
BAKED auditorium pack=0 save=0 children=18
BAKED school_gate pack=0 save=0 children=17
BAKED school_office pack=0 save=0 children=15
BAKED street_shop pack=0 save=0 children=14
BAKED mirror_lake pack=0 save=0 children=25
STORY_BAKE_DONE ok=13/13
```

生成文件（`scenes/maps/`，补齐别名锚点后重烘焙）：`car.tscn` 45,413 B、`old_school.tscn` 134,348 B、`old_school_basement.tscn` 50,588 B、`hospital.tscn` 110,221 B、`river_park.tscn` 95,007 B、`graveyard.tscn` 112,750 B、`qingshi_du.tscn` 93,443 B、`repair_shop.tscn` 92,170 B、`auditorium.tscn` 167,048 B、`school_gate.tscn` 113,433 B、`school_office.tscn` 132,510 B、`street_shop.tscn` 210,155 B、`mirror_lake.tscn` 99,695 B。

场景已保存的关键属性（抽查确认）：`location_id`、`baked = true`、`spawn_point`、`walk_bounds`、`obstacles`、`cam_offset`、`cam_look_offset`；`old_school_basement` / `mirror_lake` 额外保存 `bgm = "bgm_rift.ogg"`（其余 `bgm_town.mp3` 为 `StageBase` 默认值）。

## 校验记录

1. 导入：`--headless --path . --import` 成功，`StoryLocationStage` 已注册为全局类（日志里 `action_combat.gd` 的 `_check_boss_phase()` 报错为其它正在改动的文件，与本任务无关）。
2. 脚本检查：`--headless --path . --check-only --script res://scripts/stages/story_location_stage.gd` 仅报 `stage_base.gd:108 Identifier not found: Loc`（`--script` 模式不加载 autoload 的已知误报，现有舞台脚本同理），新脚本自身无语法/编译报错；烘焙与运行时实例化均无任何脚本错误。
3. 冒烟（临时脚本已删除，补齐别名锚点后重烘焙并复跑）：13 张场景逐一 `load + instantiate + add_child + 若干帧 + queue_free`，全部 `SMOKE_OK`（`SMOKE_DONE fail=0`）：验证 `baked==true`、`location_id`、`spawn_point == anchor_pos("default")` 且在 `walk_bounds` 内且不被障碍物卡住、`center` 存在、未知锚点回退 `default`、`cam_offset.x == cam_look_offset.x == 0`、`bgm` 文件存在、全部锚点（含新增别名）都在 `walk_bounds` 内且未被按玩家半径 0.28 外扩的 `obstacles` 卡住、Mesh/总节点 < 40。
4. 动态绑定（临时脚本已删除，运行时 3 帧后）：`old_school` 绑定 `OldMirror` 材质；`old_school_basement` 绑定 `DoorSeam` + `FlickerLight`；`river_park` 绑定 `LanternGlow`；`auditorium` 绑定 `StageMirror`；`mirror_lake` 绑定镜面 + `VeinsMesh` + 9 个悬浮碎镜且 `_process` 已产生浮动/自转。`_t` 均正常递增，说明 `bake_skip_runtime` 未残留在烘焙场景中。
5. 未运行 `tools/validate.py`（按要求，主程序正在改其它文件，暂不通过）。
