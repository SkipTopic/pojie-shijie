# 破裂的世界（The Broken World）

> 一款用 **Godot 4.7（GDScript）** 制作的 PS1 风格低模 3D 校园 × 镜中世界 RPG（移动版 · Android）。
> 白天是学生，放学后是「镜界研究所」的队长——**双面生活**，从推开那扇没锁的门开始。

![标题画面](docs/reports/v8_title_zh.png)

---

## 目录

- [游戏简介](#游戏简介)
- [制作初衷与纪念](#制作初衷与纪念)
- [当前主线流程](#当前主线流程)
- [游戏截图](#游戏截图)
- [操作说明](#操作说明)
- [运行方式](#运行方式)
- [项目结构](#项目结构)
- [地图场景（一个地图一个场景）](#地图场景一个地图一个场景)
- [技术要点](#技术要点)
- [文档](#文档)
- [技术细节](#技术细节)
- [注意事项与已知限制](#注意事项与已知限制)
- [AI 开发说明](#ai-开发说明)
- [素材与许可](#素材与许可)
- [开发说明](#开发说明)

---

## 游戏简介

- **类型**：校园日常 + 镜中世界探索 + 实时动作战斗（PS1 低模 3D、俯视 2.5D 微缩沙盘、固定/跟随机位）
- **平台**：Android（横屏 720P，16:9 居中 + 左右黑边；Godot 工程可直接导出其他平台）
- **引擎**：Godot 4.7.2-stable（纯 GDScript，无 C#/插件依赖）
- **画面**：640×360 内部渲染放大到 1280×720，低模 + 顶点色/纯色材质，PS1 风格
- **体量**：当前版本 v0.8，APK 约 38 MB，另提供 Windows 64 位版

### 故事背景

七年前，地下实验室「镜界研究所」在一次同步实验中出了事故，项目被叫停。
七年后，转学生**林昼**开学第一天放学后被留下打扫卫生，最后一个离开时在走廊尽头听见争吵，从门缝里看见一面像水一样晃动的穿衣镜——一只手伸进了镜面里……
他好奇推门而入，意外坠入**镜中世界**，随手捡起一截断裂的铁管，打退了一圈镜屑。两位学姐赶来，把他带到了大本营「镜中大厅」，见到了**博士**。
博士向他介绍了镜界研究所是什么、目的、几年前的事故与秘密研究，并邀请他加入——

> 「林昼，加入我们吧。你来当队长。」

成为队长之后，双面生活正式开始（第二章 · 正式生活，待续）。

---

## 制作初衷与纪念

**本游戏全程由 AI 模型 DeepSeek v4.1 Flash 1214 制作**（作者负责口述需求、反馈与验收；设计文档、代码、场景、对白、截图、打包与发布均由 AI 完成）。

制作这个游戏，有两个原因：

1. **纪念 2023 年 B 站 UP 主「Silence默不作声」**。
   2023 年，一位 16 岁的高中生在 B 站发布视频，宣布辍学组建工作室、用两年半时间做一款属于自己的独立游戏。他分享开发日志、自学 Unity 与编程，也因不成熟的 Demo 与言行陷入巨大争议和长达数月的网络暴力；2023 年 8 月，他宣布解散工作室、回归学业。他说过：「就算我赌输了，至少我勇敢过，坚持过，奋斗过。」——那个曾经勇敢说出「我要做游戏」的少年，值得被记住。本作里的校园日常、镜中世界与「双面生活」，也是对那段少年心气的一次致敬。
   - B 站空间：<https://space.bilibili.com/2102787368>
   - 相关视频（退学宣言）：<https://www.bilibili.com/video/BV1HA411r7sV>
   - 相关视频（16岁辍学做游戏的下场……）：<https://www.bilibili.com/video/BV11p4y1j7jG>

   | 头像 | 视频封面（《我，16岁高中生辍学，创建工作室开发游戏！这次，我要玩一次大的》） |
   |---|---|
   | ![Silence默不作声 头像](docs/reports/mobuzuoxheng/avatar.jpg) | ![视频封面](docs/reports/mobuzuoxheng/video_leave_school.jpg) |

   > 图片来自其 B 站公开主页与视频封面，仅作纪念用途，版权归原作者所有。

2. **测试 2026 年 12 月 AI 制作游戏的能力**。
   在只由作者口述需求、给反馈和验收的前提下，看当前的 AI 能把一个游戏从零做到什么程度：从立项、设计文档、3D 场景、实时动作战斗、多语言、打包发布，到真机试玩前的多轮迭代。

---

## 当前主线流程

一条连续主线（标题画面 4 个章节按钮都是这条主线上的起点）：

1. **序章 · 镜界研究所（七年前实验室）**
   地下通道（方岚 / 高远 / 钟怀远可对话 + 两名来回走动的研究员）→ 三号镜室同步实验（选项）→ 事故警报 → 黑屏「七 年 后」。
2. **第一天 · 临江二中（上学）**
   家清晨**床上醒来** → 客厅早饭（父母）→ 玄关出门 → 教室：班主任陈立介绍转学生 → 靠窗第三排坐下 → 第一节数学课 → 下课铃 → 陈立离开、同学起身走动，**夏栀 / 顾清岚 / 周航头顶金色五角星** → 走近按「对话」逐个认识（聊过星标消失、目标栏「已认识：…」、重复对话弹确认框）→ 前门离开、放学旁白。
3. **第一章 · 镜之门（放学后）**
   黄昏教室**被留下值日打扫、最后一个走** → 走廊偷听争吵（夏栀与顾清岚）→ 门缝看到镜面如水晃动、夏栀把手伸进镜面 → 两人离开、**门没锁** → 推门进社团教室 → 走近穿衣镜、伸手触碰被吸入 → **镜中世界**：镜屑围上来、随手捡起一截断裂的铁管 → **实时动作战斗教学**（移动 → 挥刀 → 震刀 → 清场）→ 两位学姐赶到、震惊 → **镜中大厅**（主城：成排电脑显示器、大屏、主控台、服务器机柜、研究员）→ 走近主控台，**博士（钟怀远）**介绍研究所并邀请当队长 → 成为队长 → **v0.8 后续**：博士让回家 → 晚自习 → 回家给浴室镜装传送装置 → 睡觉 → 凌晨 2:47 躲避父母潜入（噪音条 + 警觉条 2–5 格，第一晚教学无惩罚）→ **镜界第 1 层**（与顾清岚/夏栀 2 名队友一起战斗，宝箱 / 第 2 层楼梯暂未开放 / 返回大厅）→ 回镜中大厅（商店 / 存档终端）→ 入口镜门「今晚休息」→ 第二天清晨。
4. **第二章 · 正式生活**
   目前为待续占位（章节选择入口 + 结束画面）。大厅右屏显示「区域出击 · 外围区域 · 待开放（第二章开放）」。
5. **v0.8 系统**：简中/English 双语（设置切换，UI+对白）；右上角三图标（背包/状态/设置，设置无存档）；背包（仅镜世界可用）/状态（数值+好感）；武器（铁管/短刀/砍刀/斧/长剑/手枪）+ 自动锁定 + 2 队友；2009 日历时间系统；周日城镇地图（临江市，参考三明市三元区）；存档点存档（大厅终端/家里书桌，3 槽位，标题「继续游戏」）。

> 完整逐场流程、对白与数值见 **[`docs/design/游戏完整流程.md`](docs/design/游戏完整流程.md)**（单一事实来源）。

---

## 游戏截图

| | |
|---|---|
| ![序章 · 实验室通道](docs/reports/v7_lab_corridor.png) 序章 · 实验室通道 | ![序章 · 三号镜室](docs/reports/v7_lab_room.png) 序章 · 三号镜室 |
| ![第一天 · 家](docs/reports/v7_home.png) 第一天 · 家（床上醒来） | ![第一天 · 教室](docs/reports/v7_school.png) 第一天 · 教室（下课 · 头顶五角星） |
| ![放学后 · 黄昏值日教室](docs/reports/v7_clean.png) 放学后 · 黄昏值日教室 | ![走廊](docs/reports/v7_corridor.png) 走廊 · 社团活动室 |
| ![社团教室 · 镜门](docs/reports/v7_clubroom.png) 社团教室 · 镜门 | ![镜中世界 · 动作战斗教学](docs/reports/v7_arena.png) 镜中世界 · 动作战斗教学 |
| ![镜中大厅](docs/reports/v7_hall.png) 镜中大厅（主城） | ![历史截图](docs/reports/v5_end.png) 第一章结束画面 |

更多截图见 [`docs/reports/`](docs/reports/)。

---

## 操作说明

| 操作 | 手机 | 桌面（开发调试） |
|---|---|---|
| 选择章节 | 标题画面 4 个按钮 | 鼠标点按钮 / 数字键 1–4 / 空格 |
| 移动 | 左下角虚拟摇杆 | WASD / 方向键 |
| 和 NPC 对话（通道研究员 / 教室同学 / 家客厅） | 走近后点右下角圆形「对话」按钮 | E 键 或 点按钮 |
| 推进对白 | 点击屏幕（打字机中点击＝显示全文，再点＝下一句） | 空格 / 回车 / E |
| 选择分支 | 点选屏幕中部选项按钮 | 同左 |
| 重复对话确认 | 弹窗点「再聊一次」/「算了」 | 鼠标，或 Y/回车、N/Esc |
| 动作战斗 · 挥刀 | 右下角橙色圆形按钮「挥刀」 | J / 空格 / Z |
| 动作战斗 · 震刀 | 右下角蓝色圆形按钮「震刀」（镜屑冒「!」时按） | K / L / Shift / X |
| 返回标题 | 结束画面点「返回标题」 | 回车 / 空格 / R |

---

## 运行方式

### 下载发布版（GitHub Releases）

最新发布：[**v0.8 Release**](https://github.com/SkipTopic/pojie-shijie/releases/tag/v0.8)
- Android：`pojie_shijie_v0.8.apk`（arm64-v8a，debug 签名）
- Windows 64 位：`pojie_shijie_v0.8_windows_x64.zip`（解压运行 `pojie_shijie_v0.8.exe`）

### 直接安装 APK（Android）

最新安装包：[`build/android/pojie_shijie_v0.8.apk`](build/android/pojie_shijie_v0.8.apk)（约 38 MB，debug 签名，个人试玩用；仅 arm64-v8a；自动横屏）；Windows 64 位版：[`build/windows/pojie_shijie_v0.8_windows_x64.zip`](build/windows/pojie_shijie_v0.8_windows_x64.zip)（解压后运行 `pojie_shijie_v0.8.exe`）。
更详细的安装/验收说明见 [`README-手机版验收.md`](README-手机版验收.md)。

### 用 Godot 编辑器打开

1. 安装 **Godot 4.7.x 标准版**（GDScript，不需要 .NET 版本）。
2. 导入本目录下的 `project.godot`。
3. 按 F5 运行主场景 `scenes/boot/main.tscn`。
4. 想查看/编辑地图：在文件系统里展开 `scenes/maps/`，每个地图都是独立 `.tscn`，双击即可在 3D 编辑器里查看。

### 命令行调试（开发侧）

```bash
GODOT="/path/to/godot"   # 例如 D:/Godot/4.7.2-stable/Godot_v4.7.2-stable_win64_console.exe

# 主线全流程自动回归（自动对白 + 自动动作战斗）
"$GODOT" --path . --rendering-method gl_compatibility --rendering-driver opengl3_angle -- --flow

# 直接进入某个场景 / 某段对白 / 某个章节
"$GODOT" --path . --rendering-method gl_compatibility --rendering-driver opengl3_angle -- --stage=arena --frames=115 --shot=out.png
"$GODOT" --path . --rendering-method gl_compatibility --rendering-driver opengl3_angle -- --chapter=0
"$GODOT" --path . --rendering-method gl_compatibility --rendering-driver opengl3_angle -- --stage=corridor --say=p_corridor

# 校验（资源导入 + 脚本语法 + 冒烟 + 数据 + 包体统计）
python tools/validate.py

# 重新烘焙地图场景（修改舞台脚本的静态搭建后执行）
"$GODOT" --headless --path . --script res://tools/bake_maps.gd

# 导出 Android APK（需要 JDK 17 + Android SDK + debug keystore，见 export_presets.cfg）
"$GODOT" --headless --path . --export-debug "Android" "build/android/pojie_shijie_v0.8.apk"
```

`--stage=` 可用值：`title | lab_corridor | lab_room | lab_accident | home | school | clean | corridor | clubroom | arena | hall | end_ch1 | end_ch2`。

---

## 项目结构

```
.
├── project.godot              # Godot 工程配置（1280×720、横屏、gl_compatibility、autoload）
├── export_presets.cfg         # Android 导出预设（arm64-v8a、版本号、图标）
├── scenes/
│   ├── boot/main.tscn         # 游戏入口（UI + 流程控制器）
│   └── maps/                  # ★ 一个地图一个场景（11 个独立 .tscn）
├── scripts/
│   ├── boot/main.gd           # 主线流程控制器（章节选择、对白、场景切换、触发器、调试/自动回归）
│   ├── autoload/              # GameState（标记/目标/对话计数）、AudioManager（BGM+SFX）
│   ├── systems/               # 角色动画、相机、玩家控制、动作战斗、对白库、游走 NPC
│   ├── ui/                    # HUD、对白框、虚拟摇杆、动作战斗 HUD、确认弹窗
│   └── stages/                # 各地图的舞台脚本（烘焙加载 / 运行期绑定 / 动态对象）
├── data/
│   ├── characters.json        # 角色表
│   ├── monsters.json          # 怪物表
│   └── dialogues/             # chapter0（序章+第一天）、chapter1（镜之门）、chapter2（待续）
├── assets/
│   ├── models/characters/     # 低模角色 GLB（关节层级，程序化动画）
│   ├── models/monsters/       # 怪物 GLB（镜屑等）
│   ├── audio/bgm & sfx/       # BGM / 音效（CC0）
│   ├── fonts/                 # 像素字体（Fusion Pixel，OFL）
│   └── _licenses/             # 素材许可原文
├── docs/
│   ├── design/游戏完整流程.md  # ★ 单一流程事实来源
│   ├── design/                # 设定、需求、参考
│   ├── handoff/               # 每步迭代交接文档（step1–step12）
│   ├── meetings/              # 评审会纪要
│   └── reports/               # 截图
├── tools/                     # validate.py、bake_maps.gd、gen_models.py、gen_icon.gd
├── tests/                     # 角色查看器 / 渲染探针测试场景
├── build/android/             # 导出的 APK（pojie_shijie_v0.8.apk 已随仓库提供）
├── CREDITS.md                 # 素材/工具许可登记
├── 交接文档.md                 # 最新交接（v0.7）
└── README-手机版验收.md        # 手机验收说明
```

---

## 地图场景（一个地图一个场景）

所有地图都是 `scenes/maps/` 下独立的 `.tscn` 场景文件（可在 Godot 编辑器里直接打开查看/编辑），根节点挂对应舞台脚本；场景保存静态几何/材质/灯光/标签/碰撞数据（`spawn_point / walk_bounds / obstacles / cam_offset / cam_anchor` 等导出属性），NPC、星标、走动同学、战斗控制器等运行期对象由脚本在运行时生成。

| 场景文件 | 地图 | 脚本 |
|---|---|---|
| `scenes/maps/lab_corridor.tscn` | 序章 · 实验室通道 | `LabCorridorStage` |
| `scenes/maps/lab_room.tscn` | 序章 · 三号镜室 | `LabRoomStage` |
| `scenes/maps/home.tscn` | 第一天 · 家（两室一厅一厨一卫一阳台） | `HomeStage` |
| `scenes/maps/classroom.tscn` | 第一天 · 教室（上课/下课/认识同学） | `ClassroomStage` |
| `scenes/maps/classroom_clean.tscn` | 放学后 · 黄昏值日教室 | `ClassroomCleanStage` |
| `scenes/maps/school_corridor.tscn` | 放学后 · 教学楼走廊 | `SchoolCorridorStage` |
| `scenes/maps/clubroom.tscn` | 放学后 · 社团教室（镜门） | `ClubroomStage` |
| `scenes/maps/mirror_arena.tscn` | 镜中世界 · 动作战斗教学场 | `MirrorArenaStage` |
| `scenes/maps/mirror_hall.tscn` | 镜中大厅（主城） | `MirrorHallStage` |
| `scenes/maps/rift_outer.tscn` / `rift_deep.tscn` | （归档）旧镜界·裂隙 / 深层 | `RiftStage` |

---

## 技术要点

- **引擎与渲染**：Godot 4.7.2（Compatibility / OpenGL ES 3.0），640×360 内部分辨率放大到 720P，PS1 风格低模。
- **相机**：上帝俯视 2.5D（俯角约 61.5°），支持跟随玩家与固定区域机位（`cam_anchor`）。
- **角色动画**：无骨骼蒙皮，分件 GLB 关节（`Hips → Head / ArmL→ForeL / ArmR→ForeR / LegL / LegR`）+ 程序化动画：走路摆臂迈腿、待机呼吸与 5 种小动作、坐姿、对话注视/手势/点头、挥刀/震刀姿态。
- **实时动作战斗（`scripts/systems/action_combat.gd`）**：
  - 挥刀：冷却 0.44s，第 0.10s 结算一次**前方扇形范围判定**（半径 1.75m、±68°），伤害 20（硬直中 ×1.5）+ 击退，带扇形刀光；
  - 震刀：0.42s 弹反窗口，弹开镜屑扑击 → 敌人硬直 1.45s + 反击 24 伤害；
  - 镜屑 AI：追击 → 蓄力 0.62s（红圈 +「!」+ 膨胀）→ 扑击 → 回收；HP 40，头顶血条；
  - 4 步教学（移动 → 挥刀 → 震刀 → 清场），HP 100，战败重来当前步骤；支持 `auto` 自动游玩用于回归测试。
- **地图烘焙**：`tools/bake_maps.gd` 把舞台脚本搭出的静态节点树打包为 `scenes/maps/*.tscn`；`StageBase.baked` 为真时脚本跳过搭建、只绑定运行期引用与生成动态对象。
- **数据驱动**：角色/怪物/对白全部在 `data/*.json`，`tools/validate.py` 做语法、资源导入、冒烟、数据引用、包体统计五步校验。
- **移动端**：虚拟摇杆 + 圆形动作按钮（原始触摸兜底，支持左手摇杆 + 右手按钮同时操作）；横屏 `userLandscape`；16:9 居中黑边。

---

## 技术细节

### 1. 场景与地图：静态烘焙 + 运行期绑定

- 每个地图是 `scenes/maps/*.tscn` 一个独立场景，根节点挂 `scripts/stages/<name>_stage.gd`（继承 `StageBase`）。
- `StageBase` 的 `spawn_point / walk_bounds / obstacles / player_model / bgm / cam_offset / cam_look_offset / cam_anchor` 都是 `@export`，随 `.tscn` 保存；另有两个字段：
  - `baked`：场景为 `true` 时，舞台脚本 `_ready()` 直接 `bind_baked()` 并返回，不再用代码搭几何；
  - `bake_skip_runtime`：烘焙工具专用，`true` 时只搭静态几何/灯光/材质，跳过 `_setup_runtime()`。
- **静态**（几何、材质、灯光、Label3D、碰撞矩形、机位锚点）由脚本的搭建代码在烘焙时生成并保存进 `.tscn`；**动态**（可对话 NPC、坐姿/走动同学、头顶星标、游走研究员、战斗控制器、道具显隐、材质呼吸/闪烁动画）在运行时由 `_setup_runtime()` 生成，或在 `bind_baked()` 里按节点名重新取引用（`CamAnchor / ClubDoorPivot / DoorLight / DoorOmni / MirrorSurface / DeviceLight / WeaponProp / FloatShard_* / MainScreen / BlinkLamp_* / AlarmLamp_* / BathMirror`）。
- 烘焙流程（`tools/bake_maps.gd`）：实例化舞台脚本（`bake_skip_runtime=true`，必要时预设 `mode="morning"` / `deep=false|true`）→ 加入场景树触发 `_ready` 搭建 → 置 `baked=true` → 递归设置 `owner` → `PackedScene.pack()` → `ResourceSaver.save("res://scenes/maps/<key>.tscn")`。
- `main.gd` 用 `_load_map(key)` 从 `MAP_SCENES` 表加载对应 `.tscn` 并 `as XxxStage` 强转；`spawn_point / mode / phase` 等可在 `add_child` 之前按剧情覆盖。
- **改地图的两种方式**：① 直接在 Godot 编辑器里打开 `scenes/maps/*.tscn` 改节点；② 改舞台脚本里的搭建代码后重新运行 `tools/bake_maps.gd` 覆盖生成（注意后者会覆盖编辑器里的手工修改）。

### 2. 实时动作战斗（`scripts/systems/action_combat.gd` + `ui/action_hud.gd`）

- 玩家用 `PlayerController`（摇杆/WASD）移动；出刀/震刀期间 `locked=true` 锁定移动；攻击前自动面向 2.4m 内最近敌人。
- **挥刀**：冷却 0.44s，动作 0.34s（抬臂 → 斜劈 → 收势，由 `CharacterRig.play_attack(0, dur)` 覆盖右臂/髋部姿态）；第 0.10s 结算一次命中：以角色朝向 `(sin yaw, 0, cos yaw)` 为中线，**扇形范围半径 1.75m、半角 68°**，对范围内全部存活镜屑造成 20 伤害（`stagger` 硬直状态 ×1.5 = 30）并沿方向击退 0.42m；附带 `SurfaceTool` 生成的扇形刀光网格（直观显示范围）。
- **震刀**：冷却 0.80s，按下后 0.42s 弹反窗口（`_parry_t`），姿态为双臂前架；窗口内若有镜屑的扑击命中判定落在玩家 → 弹反成功：该镜屑进入 `stagger` 1.45s、受 24 点反击伤害、金色震屏 + toast「震刀成功！」；否则照常受伤（10 伤害、红屏、震屏、击退 0.5m）。
- **镜屑 AI 状态机**：`chase`（1.45m/s 追击，进入 1.35m 且冷却结束）→ `telegraph`（0.62s：脚下红圈收拢 + 头顶 `!` + 身体膨胀抖动 + 滴答音）→ `strike`（向前冲 0.20s，结算一次命中判定，射程 1.8m）→ `recover`（0.42s）→ `chase`（冷却 1.15s）；被震刀 → `stagger` → `chase`。HP 40，头顶血条，死亡碎成光点并播放碎裂音效。
- 玩家 HP 100；归零 → 黑屏文字「……被镜屑扑倒了。」「再来一次。」→ HP 回满、重来当前教学步骤（`restart_step()`）。
- **教学 4 步**：0 移动（累计 2m）→ 1 挥刀（1 只镜屑）→ 2 震刀（2 只，至少弹反 1 次；若都被打死还没弹反会补 1 只）→ 3 清场（追加 2 只，全部清空）→ 4 完成发射 `tutorial_finished`。
- `auto=true`（`--flow` / `--auto-combat`）：自动走位、等蓄力末段（`telegraph` 且 `t < 0.26`）再按震刀、硬直/冷却结束后挥刀——仅用于开发侧自动回归。
- 数值集中在 `action_combat.gd` 顶部常量，便于调手感。

### 3. 角色与程序化动画（`scripts/systems/character_rig.gd`）

- 角色 GLB 为**分件关节层级**（`Hips → Head / ArmL→ForeL / ArmR→ForeR / LegL / LegR`），无骨骼蒙皮；`CharacterRig` 每帧直接旋转关节：
  - 走路：双腿前后摆、双臂反相摆 + 屈肘、髋部起伏与侧摆；
  - 待机：呼吸起伏 + 5 种随机小动作（张望 / 整理袖口 / 换重心 / 抬头 / 挠头）；
  - 对话：身体与头转向说话对象（`set_look`）、说话手势、倾听点头；
  - 坐姿：`sitting=true`（降髋、屈腿、手放桌面），用于教室同学；
  - 挥刀/震刀：`play_attack(kind, dur)` 在基础姿态之后覆盖右臂/左臂/前臂/髋部旋转，结束后自动恢复。
- 朝向约定：`rotation.y = atan2(dir.x, dir.z)`，**`rotation.y = 0` 面向 +Z（南 / 镜头方向）**；面向北（屏幕上方）用 `(0, 180, 0)`；`ActionCombat._forward(yaw) = (sin yaw, 0, cos yaw)`。
- 游走群演 `WandererNpc`：在 `Rect2` 区域内随机选点慢走/停顿，避让障碍、玩家、其他游走者与 `avoid` 列表中的静止 NPC。

### 4. 相机与画面

- `CameraRig`（`Camera3D`，FOV 42）：俯角约 61.5° 的上帝俯视；`offset / look_offset` 可由场景覆盖（x 必须为 0，否则画面倾斜）；`cam_anchor` 非空时固定区域机位（整间教室 / 大厅一屏可见），否则跟随玩家。
- 1280×720 窗口、`stretch/mode=canvas_items`、`stretch/aspect="keep"`（16:9 居中 + 左右黑边）、`handheld/orientation=4`（Sensor Landscape，整型枚举）、`gl_compatibility`（OpenGL ES 3.0）、`import_etc2_astc=true`。
- 低模风格：`BoxMesh` / `PlaneMesh` / `CylinderMesh` 纯色或自发光材质；教室课桌椅 30 套用 `SurfaceTool` 顶点色合并成单个 `DesksMesh` 减少 draw call；不设天花板/悬空灯带（俯视会挡镜头）。

### 5. 对白、数据与校验

- 对白在 `data/dialogues/chapter*.json`：`{scenes:[{id,name,bg,lines:[{speaker,text,emote,think} | {choice:[{text,reply,effect:{flag}}]}]}]}`；`speaker` 必须在 `characters.json` 或 `monsters.json` 中，`narration` 为旁白。
- `DialogueDB` 启动时合并角色表 + 怪物表 + 对白场景；`DialogueUI` 负责打字机（42 cps）、点击/按键推进、选项与 `line_started` 信号（驱动注视/手势）。
- `GameState`（autoload）：`flags`、`objective`（信号驱动 HUD）、`talk_count`（重复对话档案）。
- `tools/validate.py` 五步校验：① `--headless --import` 资源导入；② 全部 `.gd` `--check-only` 语法检查；③ 主场景 headless 冒烟 60 帧；④ `data/**/*.json` 解析 + 角色模型路径 + 对白说话人引用；⑤ `assets/ + build/` 包体统计（硬上限 1GB）。

### 6. 移动端输入与打包

- 虚拟摇杆（`TouchJoystick`）用原始 `InputEventScreenTouch/Drag`，支持左手摇杆 + 右手按钮同时操作；Godot 只把第一根手指模拟为鼠标，因此「对话」「挥刀」「震刀」按钮都额外做了原始触摸兜底（`_input` 里按圆形/矩形判定）。
- Android 导出：`export_presets.cfg`（arm64-v8a only、`export_filter=all_resources`、排除 `tests/ docs/ generated-images/ tools/`、`version 0.8(8)`）；需要 JDK 17、Android SDK（build-tools 35.0.0 / android-35）与 debug keystore；导出后可用 `aapt2 dump badging` / `xmltree`、`apksigner verify`、`zipalign -c -P 16 4` 校验。

---

## 注意事项与已知限制

1. **未在真机上实测**：本项目在无 GPU、无安卓设备的云桌面 VM 上开发，靠真实窗口截图 + 主线自动回归（`--flow`）+ APK 静态校验把关；真机上的触控手感（尤其左手摇杆 + 右手「挥刀/震刀」同时操作）与性能表现请以实测为准。
2. **APK 为 debug 签名**：仅供试玩安装，不能上架；系统可能提示「未知来源」；**仅 arm64-v8a**。
3. **Godot 版本**：工程按 Godot 4.7.x（GDScript）编写，使用 4.7.2-stable 导出；更低版本可能不兼容。
4. **第二章未制作**：标题「第二章 · 正式生活」只有待续画面；镜中大厅右屏「区域出击 · 外围区域 · 待开放（第二章开放）」为占位。v0.8 已补上第一章后续（晚自习/回家装装置/凌晨潜入/镜界第 1 层/商店/存档/城镇/多语言等），详见 `交接文档.md` 与 `docs/design/游戏完整流程.md`。
5. **旧第二天/第三天已归档未接入主线**：`chapter_day2.json` / `chapter_day3.json`（旧回合制裂隙 / 倒影 Boss）、`battle_system.gd` / `battle_ui.gd` / `battle.json`、`rift_outer.tscn` / `rift_deep.tscn` 保留在仓库但不在主线流程内；旧教室选项目前只写 `flags`，不影响数值与结局。
6. **动作战斗为简化版**：近战（铁管/短刀/砍刀/斧/长剑，扇形判定）+ 手枪（锁定射击）+ 震刀弹反；敌人只有「镜屑」一种；无闪避/技能/连段；武器以扇形刀光/弹道特效表现，没有挂在手上的武器模型；角色为程序化关节动画（无骨骼蒙皮）。
7. **修改地图注意**：直接改 `scenes/maps/*.tscn` 可保留手工修改；若改舞台脚本的搭建代码，需重新运行 `tools/bake_maps.gd` 烘焙（会覆盖 `.tscn` 的旧内容）。运行期对象（NPC/星标/战斗控制器）不在场景里，属于正常设计。
8. **存档与设置**：存档只在存档点（镜中大厅存档终端 / 家里书桌）进行，共 3 个槽位，标题画面可「继续游戏」；右上角三图标提供背包/状态/设置（音量、语言、返回主菜单），设置里没有存档按钮。
9. **资源路径与忽略项**：`.godot/`（缓存）、`.workbuddy-ai/`（开发记忆）、`tools/_downloads/`（下载缓存）与旧版本 APK 未入库；仓库内 `build/android/pojie_shijie_v0.8.apk` 为随仓库提供的最新试玩包。
10. **非商业个人作品**：素材许可（CC0 / OFL / MIT）见 [`CREDITS.md`](CREDITS.md)；玩法结构参考了「白天日常 + 夜晚异世界 / 弱点追击」类型，但角色、名称、剧情与美术均为原创，与任何商业作品无关。

---

## AI 开发说明

- **本游戏从立项（2026-12-18）到 v0.8（2026-12-20）全程由 AI 模型 DeepSeek v4.1 Flash 1214 制作**：作者口述需求、给反馈与验收，AI 负责设计文档、场景/系统/战斗/UI 代码、对白与翻译数据、截图、APK / Windows 打包与发布。仓库里的 `docs/handoff/`、`docs/meetings/` 与 git 提交历史记录了完整过程。
- 开发内容概览：
  - **v0.1 – v0.4**：移动版从零搭建、上帝俯视镜头、角色关节动画、三天剧情与回合制战斗、按户型图重建的家、教室场景、章节选择与教室引导。
  - **v0.5 – v0.7**：按作者口述做「第一章 · 镜之门」与实时动作战斗（挥刀/震刀/扇形范围判定）、恢复旧序章与上学剧情、合并为一条主线、把全部地图拆成独立 `.tscn` 场景（烘焙/绑定机制）、README 与 GitHub 仓库。
  - **v0.8**：简体中文 / English 多语言、右上角三图标与设置/背包/状态面板、武器与 2 队友战斗、2009 日历时间系统、城镇地图、存档点、第一章后续流程（晚自习→回家装镜界装置→凌晨潜入）、镜界第 1 层与大厅商店/返地灵，以及 Android APK 与 Windows 版发布。

---

## 文档

- [`docs/design/游戏完整流程.md`](docs/design/游戏完整流程.md) —— 主线逐场流程、对白、战斗数值、地图场景表（**单一事实来源**）
- [`README-手机版验收.md`](README-手机版验收.md) —— 手机安装与验收说明
- [`交接文档.md`](交接文档.md) —— 最新交接（v0.8）
- [`docs/handoff/`](docs/handoff/) —— step1–step19 每步迭代交接
- [`docs/design/`](docs/design/) —— 设定与需求文档（角色与怪物设定、需求补充、户型图与教室参考等）
- [`docs/meetings/`](docs/meetings/) —— 评审会纪要
- [`CREDITS.md`](CREDITS.md) —— 素材与工具许可登记

---

## 素材与许可

- **代码 / 剧情 / 美术设定 / 低模**：本项目原创（个人非商业作品）。
- **引擎**：Godot Engine（MIT）；**建模工具**：Blender（GPL，仅作工具不随游戏分发）。
- **音频**：Kenney（CC0）、OpenGameArt（CC0）；**字体**：Fusion Pixel 12px（SIL OFL 1.1）。
- 完整来源与许可原文见 [`CREDITS.md`](CREDITS.md) 与 `assets/_licenses/`。
- 本作仅借鉴「白天日常 + 夜晚异世界 / 弱点追击」等玩法结构，角色、名称、剧情文本与美术均为原创，与任何商业作品无关。

---

## 开发说明

- 本仓库为个人练习/作品项目，当前进度 **v0.8**：一条合并主线 + 12 个独立地图场景 + 多语言（简中/English）+ 背包/状态/设置面板 + 武器/队友战斗 + 时间/潜入/第 1 层/商店/存档。
- 后续计划：补充「第二章 · 正式生活」剧情、镜中大厅区域选择与出击、更多敌人与动作；详见 [`docs/design/游戏完整流程.md`](docs/design/游戏完整流程.md)。
- 提交历史即开发历程（每步一份 `docs/handoff/` 交接文档 + 校验记录）。
