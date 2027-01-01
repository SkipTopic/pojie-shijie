# 破裂的世界（The Broken World）

> 一款用 **Godot 4.7（纯 GDScript）** 制作的 PS1 风格低模 3D **校园日常 × 镜中世界** RPG。
> 白天是临江二中的普通学生，凌晨是「镜界研究所」的队长——在 2009 年的一整年里，过好双面生活。

![标题画面](docs/reports/v10_title_zh.png)

**当前版本：v2.9**（2026-12-31，热武器按住连发：AK-47 60 发/秒 / 手枪 8 发/秒 / 霰弹枪 1.25 发/秒 / 狙击单发 · `story-redesign` 分支）· GitHub 测试版：[`v2.9-beta`](https://github.com/SkipTopic/pojie-shijie/releases/tag/v2.9-beta) · 平台：Android（arm64-v8a，横屏 720P）+ Windows 64 位

---

## 目录

- [游戏简介](#游戏简介)
- [游戏特色](#游戏特色)
- [游戏截图](#游戏截图)
- [下载与安装](#下载与安装)
- [操作说明](#操作说明)
- [运行与开发](#运行与开发)
- [项目结构](#项目结构)
- [技术要点](#技术要点)
- [制作初衷与纪念](#制作初衷与纪念)
- [文档](#文档)
- [开源许可](#开源许可)
- [已知限制](#已知限制)

---

## 游戏简介

- **类型**：校园日常 + 镜中世界探索 + 实时动作战斗（PS1 低模 3D、上帝俯视 2.5D 微缩沙盘、固定 / 跟随机位）
- **引擎**：Godot 4.7.2-stable（纯 GDScript，无 C#、无插件依赖）
- **画面**：640×360 内部渲染放大到 1280×720，低模 + 顶点色 / 纯色材质
- **体量**：41 个独立地图场景（`scenes/maps/*.tscn`）、84 个 GDScript 文件（`scripts/`）、约 4800 条双语对白（4783 key）
- **语言**：简体中文 / English（UI 与对白全量双语，设置内即时切换）
- **版本**：v2.9（2026-12-31，热武器按住连发；`story-redesign`），APK 约 44 MB，另提供 Windows 64 位包（v1.20.2 为 GitHub 最新正式版；v2.7-beta 为 GitHub 最新测试版）

### 故事背景

七年前，地下实验室「镜界研究所」在一次同步实验中出了事故，项目被叫停。
七年后，转学生**林昼**开学第一天放学后留下来值日，最后一个离开时在社团部门走廊听见活动室里的争吵，从门缝里看见一面像水一样晃动的穿衣镜——一只手伸进了镜面里……
他推门而入，意外坠入**镜中世界**，捡起一截断裂的铁管打退镜屑，被两位学姐带到「镜中大厅」，见到了**博士**。

> 「林昼，加入我们吧。你来当队长。」

成为队长之后，白天的校园、傍晚的社团、凌晨的镜界——双面生活正式开始。

---

## 游戏特色

- **五卷主线 + 终章（51 个关键日，3/2 – 11/9）**：从第一章「镜之门」到第二章「正式生活」、第三章「妈妈，我没事」、第四章「高考与暑假」、第五章「倒计时」、终章「11 月 1 日」，全部为可走 3D 场景；父母好感、心结、11·1 四分支与 **5 个结局**。
- **全程 3D 的 2009 年日常（非关键日）**：家清晨 → 上学路途车聊（双向两车道靠右行驶、对向车流、滚动街景，约 35% 概率触发随机堵车事件）→ 上午 / 下午上课（课堂抽问）→ 放学后 1 楼 9 分区自由探索 → 晚自习 3D 教室 → 凌晨 2:47 的家；周末 / 假日 / 考试日各有 3D 流程；每天有确定性天气、轮换小事件与每日特殊选项，支持「快进」到下一个关键日。
- **镜界 200 层元气骑士式地牢**：5×5 逻辑格、每层 6–10 个房间（镜室 / 精英 / 宝箱 / 商店 / 镜泉 / 镜梯 / Boss / 裂隙 / 复制品房，另有 v2.7 楼层类型：普通 / 秘宝 / 怪潮 / 强敌 / 奇遇 / 守卫）、10 个主题分段、每 5 层一个 Boss、第 200 层「倒影·林昼」；每层固定 3 个传送点：返回镜门、镜界裂隙、下一层镜梯。
- **12 种普通怪 + 2 个 Boss**：镜屑、镜灵、镜蛛、影手、窥眼、裂面、回音蝠、映法师、镜甲骑士、镜祷者、伪镜匣、镜晶巨像；按层数池解锁、每房至少 2 种混编、随层数提升难度。
- **实时动作战斗**：近战扇形判定（铁管 / 短刀 / 砍刀 / 斧 / 长剑 / 裂镜）、手枪锁定射击、震刀弹反、2 名队友 AI；大厅「队伍编成」可从顾清岚 / 夏栀 / 周航中选 2 人上阵（选择入存档）。
- **凌晨家内潜行**：噪音条 + 警觉条 + 带视野锥的巡逻父母；摸到浴室镜后先进入镜中大厅（存档点 / 商店 / 队伍编成 / 镜界阶梯 / 传送装置）整备，再进地牢。
- **校园与城镇**：按真实中学教室模数重做的 1 楼 9 分区 + 教室 + 社团教室（12 张场景）；临江超市（社区生鲜超市重做）/ 市政广场（市政府大楼、升旗台、音乐喷泉重做）/ 河滨公园 / 教学楼走廊 3D 生活场景（城镇仅周日开放）；NPC 日期对话（24 个 NPC 档案，按 2009 年日期与日期区间取台词）。
- **序章重制**：七年前镜界研究所 3 张地图——`lab_entrance`（被黑衣人撞到）→ `lab_corridor`（玻璃观察走廊）→ `lab_room`（大镜厅同步实验事故），新增黑衣人低模。
- **怪物图鉴**：3/2 博士赠予、3/3 起自动解锁，收录全部 14 种怪物；未遭遇显示「？？？」，已遭遇记录名称 / 分类 / 弱点 / 耐性 / 破防次数 / 遭遇次数 / 描述，并在右上显示可旋转的 **3D 怪物形象**；遭遇记录随存档保存。
- **战斗属性与破防（v2.7）**：8 种元素（斩/打/贯/火/雷/冰/光/暗）——武器与技能带属性，打中弱点 ×1.5 并累计破防（普通 2 次 / 精英 3 次 / Boss 4 次 → 硬直 1.5–2.2 秒且受伤 ×1.25，之后 6 秒免疫），耐性 ×0.6；怪物 AI 全部迁入 `data/monster_ai.json`（意图权重表 + Boss 配置，改表即可调怪物）。
- **关系等级与今日契合（v2.7）**：好感 0–100 不变，派生 10 级关系（陌生→…→羁绊），升级弹金色「关系升级」卡片；每天一位「今日契合」伙伴日常好感获取 ×1.5（+1→+2），社交/队友面板显示关系进度与伙伴支线进度；战斗加成仍按旧 5 档，数值不变。
- **地牢楼层类型（v2.7）**：每层带类型——普通 / 秘宝（宝箱更肥）/ 怪潮（多 1 怪奖励更高）/ 强敌（必有精英房）/ 奇遇（商人 8 折、裂隙 ×1.5、镜泉送绷带）/ 守卫（Boss）；HUD、入口门牌、传送选层面板与进层提示都会显示；每 20 层新主题段首层有层区大标题。
- **日程总览与夜晚提示（v2.7）**：凌晨 2:47 选项前显示今晚镜界词条 + 今日剩余可爬层数 + 睡眠评级（D- 警告猝死）；大厅/地牢提示今晚剩余层数；临江年鉴详情新增今晚词条 / 今日契合 / 伙伴支线状态 / 固定事件；调试 `--schedule[=日期]` 可直接打印任意一天日程。
- **存档摘要与游玩时长（v2.7）**：存档卡两行摘要（日期 · 地点 · 等级 · 层数 / 队伍 · HP · 游玩时长），新增 `play_seconds` 入档（旧档默认 0）；地点细化到镜界大厅层数/地牢层数/家里书桌/花园小猫。
- **面板体验（v2.7）**：16 个面板统一 `BasePanel` 基类；确认框弹出时按 ESC 只取消确认框，不会误关设置/城镇/存档面板。
- **调试菜单**：主菜单 `debug` 与游戏内「设置 → 调试」共用——章节直达、跳到周六 / 周日、跳过当前日期 +1 / +2、无限金钱 / 无限血量、传送到 60 个场景（城镇 / 校园 / 家与日常 / 主线 / 剧情地图）；**v2.6 游戏内新增「跳转到指定楼层…」（1–200 层选择）与「好感度拉满…」**；在镜界地牢内额外显示「快速升一层楼 / 快速下一层楼」与当前层数。
- **课堂与考试**：5 科 170 题课堂抽问（《女神异闻录3》式老师口头点名问答：点名 → 点选或按 1–4 即交 → 对 / 错点评 → 逐句讲解，长文本自动分页、中英双语）、4/19 期中卷 40 题、期末与月考；254 天城市气息 / 今日校园 / 闲聊。
- **存档**：15 个槽位（列表可滑动）、`user://save_N.json` 明文可读 JSON（2 空格缩进、无加密；**v2.6：若 `user://` 不可写（如 Windows 低完整性目录里的 exe）自动回退 exe 同目录 `save_data/`，旧档仍可读**）；存档面板可把存档**导出**到 `Android/data/com.pojieshijie.mobile/files/export_slot_<槽位>_<时间>.json`（桌面 `user://exports/`），导入页扫描目录列表导入；高版本兼容低版本、低版本拒绝高版本。
- **季节服装（v2.6）**：主角与全部 NPC 共 27 个角色按月份换装（6–10 月夏装、其余月份冬装），54 个 Blender MCP 建模 GLB（独立审计通过）。
- **界面**：3D 漂浮镜子标题菜单、右上角三图标（背包 / 状态 / 设置）、虚拟摇杆 + 触屏动作按钮；镜中世界 / 地牢中打开面板时战斗自动暂停，关闭时同步背包回血到战斗血条。

---

## 游戏截图

| | |
|---|---|
| ![第一天 · 教室上课](docs/reports/v110_day1_class_sit.png) 第一天 · 教室上课（全员就座） | ![放学后 · 黄昏值日教室](docs/reports/v19_clean.png) 放学后 · 黄昏值日教室 |
| ![社团教室 · 镜门](docs/reports/v19_clubroom.png) 社团教室 · 镜门 | ![上学路途](docs/reports/v14_daily_ride.png) 上学路途 · 车窗外的风景 |
| ![镜中大厅](docs/reports/v17_daily_hall.png) 镜中大厅 · 整备（存档点 / 商店 / 队伍编成 / 镜界阶梯） | ![队伍编成](docs/reports/v17_daily_party.png) 队伍编成（顾清岚 / 夏栀 / 周航） |
| ![镜界地牢](docs/reports/v111_dungeon_hud.png) 镜界地牢（右上角三图标可用） | ![地牢清房](docs/reports/v16_dungeon_15_combat.png) 地牢清房 · 获得镜币 |
| ![凌晨家内潜行](docs/reports/v15_night_stealth.png) 凌晨 2:47 · 家内潜行（噪音条） | ![存档 15 槽](docs/reports/v111_save_slots.png) 存档点 · 15 个槽位可滑动 |
| ![序章 · 实验室入口](docs/reports/v115_lab_entrance_spawn.png) 序章 · 实验室入口（从下往上走） | ![市政广场](docs/reports/v113_plaza.png) 市政广场（升旗台 / 音乐喷泉 / 面摊） |
| ![临江超市](docs/reports/v114_supermarket_01.png) 临江超市（社区生鲜超市重做） | ![怪物图鉴 3D 形象](docs/reports/v1161_bestiary_3d.png) 怪物图鉴 · 3D 怪物形象 |
| ![上学路途 · 双车道与对向车流](docs/reports/v118_ride.png) 上学路途 · 双车道与对向车流 | ![上学路途 · 随机堵车](docs/reports/v118_ride_jam.png) 上学路途 · 随机堵车事件 |
| ![课堂抽问 · 口头点名问答](docs/reports/2026-12-24_quiz_oral_zh_question.png) 课堂抽问 · 老师口头点名问答 | ![地牢调试 · 楼层跳转](docs/reports/v118_debug_floor.png) 地牢调试 · 快速升 / 下一层楼 |

更多截图见 [`docs/reports/`](docs/reports/)。

---

## 下载与安装

### GitHub Releases（推荐）

**GitHub 测试版：[`v2.9-beta`](https://github.com/SkipTopic/pojie-shijie/releases/tag/v2.9-beta)**（来自 `story-redesign` 分支，Pre-release；正式版仍为 [`v1.20.2`](https://github.com/SkipTopic/pojie-shijie/releases/tag/v1.20.2)）

| 平台 | 文件 | 说明 |
|---|---|---|
| Android | `pojie_shijie_v2.9.apk`（`build/android/pojie_shijie_v2.9.apk`） | 45,984,428 字节（≈43.9 MB）；`com.pojieshijie.mobile` 2.9(42)；Android 7.0+；arm64-v8a；横屏；debug 签名（v2+v3）；SHA-256 `9c11154e…e0f` |
| Windows 64 位 | `pojie_shijie_v2.9_windows_x64.zip`（`build/windows/pojie_shijie_v2.9_windows_x64.zip`） | 51,499,772 字节（≈49.1 MB）；解压后运行单文件 `pojie_shijie_v2.9.exe`（128,806,928 字节，内嵌 pck）；SHA-256 `63c5446f…a4b` |

- v2.9-beta 的 APK 与 Windows zip 已作为 GitHub Release 附件上传（`pojie_shijie_v2.9.apk` / `pojie_shijie_v2.9_windows_x64.zip`），本地 `build/` 同名文件为同一构建。
- Android 安装时如提示「未知来源」，允许安装即可；与之前版本同一签名，可直接覆盖安装，主存档在应用内部目录、升级不丢档（v2.9 可读旧档，旧版本拒绝读 v2.9 新档）。
- 历史版本见 [Releases](https://github.com/SkipTopic/pojie-shijie/releases)（v2.9-beta / v2.7-beta / v2.6-beta / v2.3-beta / v1.20.2 正式版 / v1.19 正式版 / v1.18 正式版 / v1.16.1 正式版 / v1.11-beta / v1.8.1-beta / v1.6-beta / v1.1-beta / v0.8）。
- 手机端更详细的安装与验收说明见 [`README-手机版验收.md`](README-手机版验收.md)。

### 用 Godot 编辑器打开

1. 安装 **Godot 4.7.x 标准版**（GDScript，不需要 .NET 版本）。
2. 导入本目录下的 `project.godot`。
3. 按 F5 运行主场景 `scenes/boot/main.tscn`。
4. 查看 / 编辑地图：展开 `scenes/maps/`，每个地图都是独立 `.tscn`，双击即可在 3D 编辑器中查看。

---

## 操作说明

| 操作 | 手机 | 桌面（键盘 / 鼠标） |
|---|---|---|
| 移动 | 左下角虚拟摇杆 | WASD / 方向键 |
| 对话 / 交互 | 走近后点右下角圆形按钮 | E 键 或 点按钮 |
| 推进对白 | 点击屏幕（打字机中点击＝显示全文，再点＝下一句） | 空格 / 回车 / E |
| 选择分支 | 点选屏幕中部选项按钮 | 同左 |
| 挥刀 / 射击 | 右下角橙色按钮「挥刀」（热武器按住可连发：AK-47 约 60 发/秒、手枪约 8 发/秒、霰弹枪约 1.25 发/秒；狙击枪单发点射） | J / 空格 / Z（按住同样连发） |
| 技能按钮 1 / 2 / 3 | 右下角大攻击键左上侧弧形排列的 3 个技能按钮（在「状态 → 技能设置」里自由装配 3 个已解锁技能；震刀在按钮 1 时敌人冒「!」按弹反） | K / L / X（或 1 / 2 / 3） |
| 打开背包 / 状态 / 设置 | 右上角三个图标 | 鼠标点击 |
| 标题菜单 | 点击按钮 | 空格 / 回车开始；1–6 对应 debug 入口 |

---

## 运行与开发

```bash
GODOT="D:/Godot/4.7.2-stable/Godot_v4.7.2-stable_win64_console.exe"   # 换成你的 Godot 4.7.x 路径

# 校验（资源导入 → 全脚本语法 → 主场景冒烟 → 数据 / i18n → 包体统计）
python tools/validate.py

# 定向自测（headless）
"$GODOT" --headless --path . -- --ui-test=saveflow        # 存档 15 槽 / 导出导入 / 版本兼容
"$GODOT" --headless --path . -- --ui-test=mirroruitest    # 地牢右上角菜单 / 面板暂停 / 回血同步
"$GODOT" --headless --path . -- --ui-test=halltest        # 镜中大厅 / 传送装置 / 返回大厅
"$GODOT" --headless --path . -- --ui-test=dungeonflow     # 200 层地牢数据 + 自动通关第 15 层
"$GODOT" --headless --path . -- --ui-test=nighttest       # 凌晨潜行 → 大厅 → 地牢 → 次日
"$GODOT" --headless --path . -- --ui-test=bestiarytest    # 怪物图鉴（含 3D 怪物形象）
"$GODOT" --headless --path . -- --ui-test=prologuetest    # 序章三地图 + 黑衣人撞人过场
"$GODOT" --headless --path . -- --ui-test=maptest         # 全地图出生点审计
"$GODOT" --headless --path . -- --ui-test=debugtest       # 调试菜单（跳周末 / 跳过日期 / 作弊）
"$GODOT" --headless --path . -- --ui-test=quizoral        # 课堂口头点名问答（分页 / 选项 / 讲解）
"$GODOT" --headless --path . -- --ui-test=ridetest        # 上学路途（双车道 / 对向车 / 房子滚动 / 堵车）
"$GODOT" --headless --path . -- --ui-test=floortest       # 地牢调试菜单快速升 / 下一层楼
"$GODOT" --headless --path . -- --ui-test=skilltest       # 3 技能按钮（布局/装配/存档/技能设置面板）
"$GODOT" --headless --path . -- --story-test=2009-03-02   # 3/2 关键日全天（可加 --ride-jam 强制堵车）
"$GODOT" --headless --path . -- --flow                    # 主线自动回归（约 90–100 秒）
"$GODOT" --headless --path . -- --check-spawns            # 全量出生点审计

# 直接进入某个场景 / 调试界面
"$GODOT" --headless --path . -- --stage=day1_class        # 第一天上课中的教室
"$GODOT" --headless --path . -- --stage=dungeon_15        # 镜界地牢第 15 层
"$GODOT" --headless --path . -- --stage=daily_hall        # 3/3 日常镜中大厅
"$GODOT" --headless --path . -- --stage=lab_entrance      # 序章 · 实验室入口
"$GODOT" --headless --path . -- --stage=ride --ride-jam   # 上学路途 · 堵车画面
"$GODOT" --headless --path . -- --stage=home --panel=compendium --tab=demo:shard_guardian   # 怪物图鉴

# 导出（版本号在 export_presets.cfg；Android 需要 JDK 17 + Android SDK + debug keystore）
"$GODOT" --headless --path . --export-debug "Android" "build/android/pojie_shijie_v2.3.apk"
"$GODOT" --headless --path . --export-release "Windows Desktop" "build/windows/pojie_shijie_v2.3.exe"
```

- 改校园地图（1 楼 9 分区 / 教室 / 值日教室 / 社团教室）：改 `scripts/stages/school_zone_stage.gd` 等舞台脚本后运行 `tools/bake_school_zones.gd` 重烘 12 张场景。
- 改镜界地牢布局：改 `tools/gen_mirror_floors.py` → 重跑生成器与 `tools/check_mirror_floors.py`（地牢运行期按 `data/mirror_floors.json` 拼装，不烘焙）。
- 新增 UI 文案：补 `tools/i18n_src/ui_additions.json` → `tools/merge_i18n.py` 合并到 `data/i18n/`。

---

## 项目结构

```
.
├── project.godot              # Godot 工程配置（1280×720、横屏、gl_compatibility、autoload）
├── export_presets.cfg         # Android / Windows 导出预设
├── scenes/
│   ├── boot/main.tscn         # 游戏入口（UI + 流程控制器）
│   └── maps/                  # ★ 一个地图一个场景（41 个独立 .tscn）
├── scripts/
│   ├── boot/main.gd           # 主流程控制器（标题 / 日常 / 剧情 / 地牢 / 存档 / 调试）
│   ├── autoload/              # GameState、SaveSystem、TimeSystem、Loc、AudioManager 等
│   ├── story/                 # StoryDirector（关键日流程导演）
│   ├── systems/               # 动作战斗、角色关节动画、相机、潜行、NPC 对话、每日变化等
│   ├── stages/                # 41 个地图舞台脚本
│   └── ui/                    # 标题、面板、HUD、对白、抽问 / 考试、存档等界面
├── data/
│   ├── story/flow_vol1..5.json# 51 个关键日的可走 3D 剧情流程
│   ├── dialogues/             # chapter0/1/2 + chapter_vol1..5（约 3700 条双语对白）
│   ├── npc_dialogues/         # NPC 日期对话档案（index + 24 个 NPC 文件）
│   ├── daily/ calendar/ town/ # 254 天城市气息与闲聊、2009 日历、城镇数据
│   ├── mirror_floors.json     # 镜界 200 层地牢布局（生成数据）
│   ├── quiz_bank.json / exam_midterm.json / battle.json / items.json / weapons.json …
│   └── i18n/                  # zh_CN.json / en.json / dialogue_en.json / npc_en.json …
├── assets/                    # 低模 GLB、音频（CC0）、字体（OFL）、贴图与许可原文
├── docs/
│   ├── design/游戏完整流程.md  # ★ 单一流程事实来源
│   ├── design/                # 设定、需求、校园地图重设计、镜界 200 层地牢设计等
│   ├── handoff/               # 每步迭代交接文档
│   └── reports/               # 截图
├── tools/                     # validate.py、pipeline.py、烘焙 / 生成器 / i18n 合并脚本
├── tests/                     # 角色查看器 / 渲染探针
├── build/                     # 导出产物（gitignore，发布走 GitHub Release 附件）
├── LICENSE                    # MIT 开源许可
├── CREDITS.md                 # 素材 / 工具许可登记
├── README-手机版验收.md        # 手机端安装与验收说明
└── 交接文档.md                 # 最新开发交接
```

---

## 技术要点

- **引擎与渲染**：Godot 4.7.2（Compatibility / OpenGL ES 3.0，`gl_compatibility` + `opengl3_angle`），640×360 内部渲染放大到 720P，PS1 风格低模。
- **相机**：上帝俯视 2.5D（俯角约 61.5°），支持跟随玩家与固定区域机位（`cam_anchor`）；战斗震屏为单次冲击 + 二次衰减模型。
- **角色动画**：分件 GLB 关节层级（`Hips → Head / ArmL→ForeL / ArmR→ForeR / LegL / LegR`）+ 程序化动画：走路摆臂迈腿、待机呼吸与小动作、坐姿、对话注视 / 手势、挥刀 / 震刀姿态。
- **实时动作战斗**：挥刀前方扇形判定（半径 1.75m、±68°）、震刀 0.42s 弹反窗口、敌人多状态 AI（追击 / 蓄力 / 扑击 / 硬直 / 远程弹幕 / 召唤 / 伏击 / 重甲）、Boss 二阶段、队友 AI、按层数缩放难度。
- **地图**：一个地图一个 `.tscn` 场景；静态几何由舞台脚本烘焙（`tools/bake_*.gd`），NPC、星标、游走者、战斗控制器等运行期对象由脚本生成；镜界地牢按 200 层数据运行期拼装。
- **数据驱动**：剧情流程、对白、题库、日历、怪物、物品、地牢布局全部在 `data/*.json`。
- **校验**：`tools/validate.py` 五步校验（资源导入 → 全部脚本 `--check-only` → 主场景冒烟 → 数据 / i18n → 包体统计），`tools/pipeline.py` 作为统一制作流水线入口。
- **移动端**：虚拟摇杆 + 圆形动作按钮（原始触摸事件兜底，支持左手摇杆 + 右手按钮同时操作）；横屏 `userLandscape`；16:9 居中黑边。

---

## 制作初衷与纪念

**本游戏全程由 AI 制作**：作者负责口述需求、给反馈与验收；设计文档、代码、场景、对白与翻译、截图、打包与发布均由 AI 助手完成（2026-12-18 立项，至 2026-12-25 已迭代到 v1.20.2 正式版）。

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
   在只由作者口述需求、给反馈和验收的前提下，看当前的 AI 能把一个游戏从零做到什么程度：从立项、设计文档、3D 场景、实时动作战斗、多语言、打包发布，到多轮试玩反馈迭代。

---

## 文档

- [`docs/design/游戏完整流程.md`](docs/design/游戏完整流程.md) —— 主线逐场流程、对白、战斗数值、地图场景表（**单一事实来源**）
- [`README-手机版验收.md`](README-手机版验收.md) —— 手机端安装与验收说明
- [`交接文档.md`](交接文档.md) —— 最新开发交接（v1.11）
- [`docs/handoff/`](docs/handoff/) —— 每步迭代交接文档（v1.6 起保留，更早摘要见交接文档版本索引）
- [`docs/design/`](docs/design/) —— 设定、校园地图重设计、镜界 200 层地牢设计等
- [`CREDITS.md`](CREDITS.md) —— 素材与工具许可登记

---

## 开源许可

本项目以 **MIT License** 开源，见 [`LICENSE`](LICENSE)。

- 你可以自由使用、复制、修改、合并、发布、分发、再许可甚至**商业使用**本项目的代码、剧情、设定与原创美术 / 低模。
- 唯一的要求：**保留版权声明与许可声明，标注原作者署名「海盗船长暗金（GitHub: SkipTopic）」**。
- 第三方素材（音频 CC0、字体 SIL OFL 1.1、Godot 引擎 MIT、Blender 仅作工具等）遵循各自原有许可，详见 [`CREDITS.md`](CREDITS.md) 与 `assets/_licenses/`。
- README 中「制作初衷与纪念」引用的 B 站头像与视频封面仅作纪念展示，版权归原作者所有，不在 MIT 许可范围内。
- 本作角色、名称、剧情文本与美术均为原创，仅借鉴「白天日常 + 夜晚异世界」等玩法结构，与任何商业作品无关。

---

## 已知限制

1. **正式版**：当前发布为正式版 `v1.20.2`（不再标注 Beta）；Android APK 为 debug 签名，仅适合试玩安装，不能上架应用商店，仅 arm64-v8a、Android 7.0+。
2. **Godot 版本**：工程按 Godot 4.7.x（GDScript）编写，使用 4.7.2-stable 导出；更低版本可能不兼容。
3. **地牢无小地图 / 无存档点**：镜界地牢靠俯视镜头、门牌与目标提示寻路；存档只在镜中大厅终端 / 学校花园小猫 / 家里书桌。
4. **部分剧情镜界场面仍为手工地图**：关键日里的镜界对白与 Boss 演出使用 `mirror_floor1` / `mirror_lake` 等场景，日常与大厅爬塔走 200 层地牢。
5. **修改地图注意**：直接改 `scenes/maps/*.tscn` 可保留手工修改；若改舞台脚本的搭建代码，需重新运行对应的 `tools/bake_*.gd` 烘焙（会覆盖 `.tscn` 的旧内容）。
6. **包体统计**：`tools/validate.py` 的包体步骤统计 `assets/ + build/`（硬上限 1GB）；若本地保留了多份历史导出包可能报 FAIL，清理 `build/` 旧包即可。
