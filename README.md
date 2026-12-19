# 破裂的世界（The Broken World）

> 一款用 **Godot 4.7（GDScript）** 制作的 PS1 风格低模 3D 校园 × 镜中世界 RPG（移动版 · Android）。
> 白天是学生，放学后是「镜界研究所」的队长——**双面生活**，从推开那扇没锁的门开始。

![标题画面](docs/reports/v7_title.png)

---

## 目录

- [游戏简介](#游戏简介)
- [当前主线流程](#当前主线流程)
- [游戏截图](#游戏截图)
- [操作说明](#操作说明)
- [运行方式](#运行方式)
- [项目结构](#项目结构)
- [地图场景（一个地图一个场景）](#地图场景一个地图一个场景)
- [技术要点](#技术要点)
- [文档](#文档)
- [素材与许可](#素材与许可)
- [开发说明](#开发说明)

---

## 游戏简介

- **类型**：校园日常 + 镜中世界探索 + 实时动作战斗（PS1 低模 3D、俯视 2.5D 微缩沙盘、固定/跟随机位）
- **平台**：Android（横屏 720P，16:9 居中 + 左右黑边；Godot 工程可直接导出其他平台）
- **引擎**：Godot 4.7.2-stable（纯 GDScript，无 C#/插件依赖）
- **画面**：640×360 内部渲染放大到 1280×720，低模 + 顶点色/纯色材质，PS1 风格
- **体量**：当前版本 v0.7，APK 约 37 MB

### 故事背景

七年前，地下实验室「镜界研究所」在一次同步实验中出了事故，项目被叫停。
七年后，转学生**林昼**开学第一天放学后被留下打扫卫生，最后一个离开时在走廊尽头听见争吵，从门缝里看见一面像水一样晃动的穿衣镜——一只手伸进了镜面里……
他好奇推门而入，意外坠入**镜中世界**，随手捡起一截断裂的铁管，打退了一圈镜屑。两位学姐赶来，把他带到了大本营「镜中大厅」，见到了**博士**。
博士向他介绍了镜界研究所是什么、目的、几年前的事故与秘密研究，并邀请他加入——

> 「林昼，加入我们吧。你来当队长。」

成为队长之后，双面生活正式开始（第二章 · 正式生活，待续）。

---

## 当前主线流程

一条连续主线（标题画面 4 个章节按钮都是这条主线上的起点）：

1. **序章 · 镜界研究所（七年前实验室）**
   地下通道（方岚 / 高远 / 钟怀远可对话 + 两名来回走动的研究员）→ 三号镜室同步实验（选项）→ 事故警报 → 黑屏「七 年 后」。
2. **第一天 · 临江二中（上学）**
   家清晨**床上醒来** → 客厅早饭（父母）→ 玄关出门 → 教室：班主任陈立介绍转学生 → 靠窗第三排坐下 → 第一节数学课 → 下课铃 → 陈立离开、同学起身走动，**夏栀 / 顾清岚 / 周航头顶金色五角星** → 走近按「对话」逐个认识（聊过星标消失、目标栏「已认识：…」、重复对话弹确认框）→ 前门离开、放学旁白。
3. **第一章 · 镜之门（放学后）**
   黄昏教室**被留下值日打扫、最后一个走** → 走廊偷听争吵（夏栀与顾清岚）→ 门缝看到镜面如水晃动、夏栀把手伸进镜面 → 两人离开、**门没锁** → 推门进社团教室 → 走近穿衣镜、伸手触碰被吸入 → **镜中世界**：镜屑围上来、随手捡起一截断裂的铁管 → **实时动作战斗教学**（移动 → 挥刀 → 震刀 → 清场）→ 两位学姐赶到、震惊 → **镜中大厅**（主城：成排电脑显示器、大屏、主控台、服务器机柜、研究员）→ 走近主控台，**博士（钟怀远）**介绍研究所并邀请当队长 → 成为队长 →「第 一 章 · 完 / 第二章 · 正式生活 待续」。
4. **第二章 · 正式生活**
   目前为待续占位（章节选择入口 + 结束画面）。大厅右屏显示「区域出击 · 外围区域 · 待开放（第二章开放）」。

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

### 直接安装 APK（Android）

最新安装包：[`build/android/pojie_shijie_v0.7.apk`](build/android/pojie_shijie_v0.7.apk)（约 37 MB，debug 签名，个人试玩用；仅 arm64-v8a；自动横屏）。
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
"$GODOT" --headless --path . --export-debug "Android" "build/android/pojie_shijie_v0.7.apk"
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
├── build/android/             # 导出的 APK（pojie_shijie_v0.7.apk 已随仓库提供）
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

## 文档

- [`docs/design/游戏完整流程.md`](docs/design/游戏完整流程.md) —— 主线逐场流程、对白、战斗数值、地图场景表（**单一事实来源**）
- [`README-手机版验收.md`](README-手机版验收.md) —— 手机安装与验收说明
- [`交接文档.md`](交接文档.md) —— 最新交接（v0.7）
- [`docs/handoff/`](docs/handoff/) —— step1–step12 每步迭代交接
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

- 本仓库为个人练习/作品项目，当前进度 **v0.7**：一条合并主线 + 11 个独立地图场景。
- 后续计划：补充「第二章 · 正式生活」剧情、镜中大厅区域选择与出击、更多敌人与动作；详见 [`docs/design/游戏完整流程.md`](docs/design/游戏完整流程.md)。
- 提交历史即开发历程（每步一份 `docs/handoff/` 交接文档 + 校验记录）。
