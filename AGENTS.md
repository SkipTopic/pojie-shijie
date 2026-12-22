# AGENTS.md — 《破裂的世界》协作规则

## 引擎与环境（已实测）
- 引擎：**Godot 4.7.2-stable 标准版（纯 GDScript，禁止 .NET/C#）**，路径 `D:\Godot\4.7.2-stable\`。
  - 命令行用 `Godot_v4.7.2-stable_win64_console.exe`；导出模板在 `editor_data\export_templates\4.7.2.stable\`（便携模式 `_sc_`）。
- 渲染：**`gl_compatibility` + `opengl3_angle`**（实测 53.5fps @640×360；回退 `opengl3` 36.4fps；勿用 Forward+/d3d12）。
- 显示：窗口 1280×720，内部 640×360（viewport 拉伸，nearest）；中文 Label 在 640×360 下可读。
- 机器：云桌面 VM，无 GPU、2 核 4 线程、内存空闲约 2.5GB → **一次只跑一个重程序**；日常用 `--headless`。
- 项目根：`C:\Users\admin\Desktop\破裂的世界\`（所有路径用正斜杠或 `res://`）。

## 必须执行的校验
每次改动后运行：`python tools/validate.py`（PASS 才能提交）。它依次做：import → 每个 .gd `--check-only`（扫 stderr 关键字）→ 主场景冒烟 → data JSON 校验 → 包体统计。

真实窗口画面校验（headless 不验渲染）：用 `tests/render_probe.tscn` 方式或角色查看器场景，带 `--rendering-driver opengl3_angle` 运行并截图到 `docs/reports/`。

## 目录约定
- `assets/{models,textures,audio/{bgm,sfx},fonts}`：资源。模型用 GLB，贴图 64/128px（nearest、无 mipmap）。
- `data/*.json`、`data/dialogues/*.json`：内容表（角色/技能/敌人/物品/事件/对话），id 用小写 snake_case。
- `scenes/`：boot / town / rift / battle / ui；`scripts/`：autoload / systems / render / ui / boot。
- `tools/`：脚本（含 `.gdignore`，Godot 不扫描）；`docs/`：文档与报告（`docs/class_ref` 也 ignore）。
- `generated-images/`：概念图/三视图（生图产物）。
- `build/`：导出产物（已 gitignore）。

## 命名与规范
- 文件/节点：`snake_case.gd` / `snake_case.tscn`；类名 `PascalCase`；资源 id `snake_case`。
- 角色/怪物命名以 `docs/design/角色与怪物设定.md` 为准（原创名，禁止使用 P3 角色名）。
- 三角面预算：角色 300–800；单场景 < 5 万；贴图 ≤128px（少量 256）。

## 禁止项
- 不手改 `.godot/`；不提交 `build/`、`tools/_downloads/`、`.workbuddy-ai/`；不提交 >5MB 的二进制（大素材放 `assets/` 并登记 CREDITS）。
- 不用 .NET/C#；不用 d3d12/Forward+；不引入未登记许可的素材。
- API 不确定时先查 `docs/class_ref/`（`godot --doctool` 导出）或本地文档，不靠猜。

## 提交规范
- 一步一提交；commit message 写“改了什么 + 校验结果”，例：`feat: 角色/怪物低模 GLB + 查看器场景（validate PASS）`。

## Android 导出（2026-12-19 已打通）
- 工具链：`D:/Android/jdk17`（JDK 17）、`D:/Android/sdk`（platform-tools 37.0.3 / build-tools 35.0.0 / platforms/android-35）、`C:/Users/admin/.android/debug.keystore`（alias `androiddebugkey`，口令 `android`）；Godot 编辑器设置 `export/android/{java_sdk_path,android_sdk_path,debug_keystore,debug_keystore_user}` 已配好。
- 预设：根目录 `export_presets.cfg`（Android，arm64-v8a only，排除 `tests/ docs/ generated-images/ tools/`）；`project.godot` 必须保留 `textures/vram_compression/import_etc2_astc=true`（否则 Android 导出报错）、`window/handheld/orientation=4`（整型枚举，4=Sensor Landscape；写字符串会静默回落为 0 固定横屏）、`window/stretch/aspect="keep"`（16:9 居中 + 左右黑边）。
- 导出：`"$GODOT" --headless --path "C:/Users/admin/Desktop/破裂的世界" --export-debug "Android" "C:/Users/admin/Desktop/破裂的世界/build/android/pojie_shijie_v0.3.apk"`（日志里 `adb.exe kill-server` 的报错是无设备时的无害噪声）。
- 校验：`aapt2 dump badging`（包名/架构/图标）、`aapt2 dump xmltree --file AndroidManifest.xml`（screenOrientation=11=userLandscape）、`apksigner.bat verify`（需 `JAVA_HOME=D:/Android/jdk17`）、`zipalign -c -P 16 4`。
- 自动通关回归：`"$GODOT" --path . --rendering-method gl_compatibility --rendering-driver opengl3_angle -- --flow` → 应输出 `FLOW_OK stage=end elapsed=...`。
- 触屏要点：摇杆走原始 `InputEventScreenTouch/Drag`；Godot 只把第一根手指模拟为鼠标，所以「对话」按钮在 `main._input` 里另有原始触摸兜底；`emulate_mouse_from_touch` 保持默认开启。

## 移动版 v0.2 约定（2026-12-19 13:40）
- 镜头：`CameraRig.DEFAULT_OFFSET=(0,11,5)` / `DEFAULT_LOOK_OFFSET=(0,0.7,-0.6)`（上帝俯视，俯角约 61.5°）；新场景遵守 `docs/handoff/2026-12-19-step1-godview-camera.md` 的可见性规则，不要放天花板/悬空大灯带。
- 角色：GLB 为关节层级（`Hips → Head / ArmL→ForeL / ArmR→ForeR / LegL / LegR`），由 `CharacterRig` 驱动；`add_npc` 自动创建 rig；`PlayerController.model` 即 rig；不要再把角色当单网格 join。
- 对白：`DialogueDB` 读 `data/dialogues/chapter0/1/2.json`（新章节加入 `DLG_PATHS`）+ `monsters.json` 名字；`DialogueUI.line_started` 驱动 `main._on_dialogue_line` 的注视/手势。
- 战斗：`data/battle.json` + `BattleSystem` + `BattleUI`；`main._run_encounter()` 统一入口（先 `battle.start` 再 `battle_ui.open`）。
- 回归：`--flow` 覆盖三天全流程（约 3.5 分钟）→ 期望 `FLOW_OK stage=end`；`--battle=rift_1|rift_2|boss` 可单场调试。
- 交接：每完成一步在 `docs/handoff/` 写一份 `YYYY-MM-DD-stepN-*.md` 并更新本文件进度与根目录 `交接文档.md`。

## 移动版 v0.3 约定（2026-12-19 15:05）
- 群演：`StageBase.add_wanderer(id, model_id, pos, bounds, speed)` → `WandererNpc`（在 `Rect2` 内随机慢走、避让玩家/其他游走者；不在 `npcs` 里 → 无「对话」按钮；`main._setup_player` 把每个游走者注册进 `player.dynamic_blockers` 做圆形碰撞）；`StageBase.add_decor_npc(id, model_id, pos, yaw, sitting)` → 纯装饰/坐姿群演（无碰撞、不可对话）。
- 家：`HomeStage` 按 `docs/design/2026-12-19-户型图与教室参考.md` 的平面坐标搭建（两室一厅一厨一卫一阳台）；第一天 `_build_home("morning", BED_WAKE_POS)` + `_set_player_lying(true)` → 对话 → `_stand_up_from_bed()`；各天出生点用 `BED_SIDE_POINT / LIVING_POINT / MIRROR_FRONT_POINT`；夜晚浴室镜演出用 `_goto_mirror_view()`。
- 教室：`ClassroomStage`（`STAGE_SCHOOL` 现在指教室；`SchoolStage` 已弃用）；`cam_anchor` 固定区域机位（`cam_offset=(0,12.8,6.1)`、`cam_look_offset=(0,0.7,-0.5)`、锚点 `(0,0,0.25)`）；课桌椅用 `SurfaceTool` 顶点色合并为 `DesksMesh`；坐姿同学用 `add_decor_npc(..., 180.0, true)`；`SEAT_POINT/FRONT_POINT/DOOR_POINT`。
- 第一天学校流程：`_goto_school(1)` 出生 `DOOR_POINT` → 黑屏就位 `FRONT_POINT` → 标题卡 → 自动播 `class_intro`（转学生自我介绍，选项 `intro_plain/intro_joke`）→ `_goto_class_seat()` 到 `SEAT_POINT` → 与夏栀/顾清岚/陈立对话 → 走到 `ClassroomStage.DOOR_POINT` 离校。离校判定统一用 `ClassroomStage.DOOR_POINT`（不再用 `stage_obj.door_pos`）。
- 镜头注意：`cam_offset / cam_look_offset` 的 x 必须为 0（否则画面倾斜）；需要整间房入画且玩家会走到边缘时，用 `StageBase.cam_anchor`。

## 移动版 v0.4 约定（2026-12-19 15:40）
- **测试分工（作者 15:34 明确）**：全流程/真机等所有测试由作者自己进行；开发侧只保证关键部分测试不出问题（`validate.py` PASS + 针对性自测，如 `--stage=school --repeat-test`、`--chapter=N`、截图复核）。`--flow` 仍保留，但不再作为交付前置必跑项。
- 标题画面＝**章节选择**：`_on_chapter_selected(idx)`（0=序章 1=第一天 2=第一章 3=第二章）；`show_title()` 后不要整屏点击开始；`_on_start_pressed()` 等价于选序章；键盘 1–4/空格可用。
- 教室第一天流程：`ClassroomStage.phase="class"`（只放讲台上的陈立，`add_npc("chen_li", …, 180.0)`）→ `class_intro` → `_goto_class_seat()` → 「第一节 · 数学」→ `class_lesson` → 黑屏「…… / 下课铃响了。」→ `st.start_break()` + `_bind_wanderers()` → `class_break` → 目标「去认识一下班里的同学（0/3）」。`start_break()` 在 `_setup_player` 之后调用时必须补 `_bind_wanderers()`。
- 星标：`ClassroomStage.add_npc_marker(npc) / clear_npc_marker(id) / has_npc_marker(id)`（金色五角星，固定俯视相机朝向，`_process` 浮动自转）；`_after_talk` 里清星标；`npc_filter` 模式的第二/三天也自动加星标。
- 重复对话：`_talk_to` 先判 `GameState.talked(id)` → `await confirm.ask("已经和%s聊过了，\n确定还要继续对话吗？")`，否则 `_unlock_player()` 返回；`confirm`（`ConfirmDialog`，CanvasLayer 36）在 `_build_ui` 创建。
- 第一天可对话同学：夏栀 `xia_zhi` / 顾清岚 `gu_qinglan` / 周航 `zhou_hang`（`SCHOOL_DAY1`）；周航无独立 GLB，`add_npc("zhou_hang", "周航", "student_c", …)`，对白 `school_zhouhang`。
- 目标栏文案：第一天「去认识一下班里的同学（n/3）　已认识：…」；第二/三天「和同学们打个招呼（n/N）」；全部完成后「都认识过了。从教室前门离开，放学回家」。

## 流程文档（单一事实来源，必须始终维护）
- **`docs/design/游戏完整流程.md`**：游戏实际可玩到的全部流程/对白场景/选项/战斗/结局清单。**每次改动流程、对白、触发、章节入口后必须同步更新本文件**。
- 2026-12-19 16:25 流程与剧情评审：`docs/meetings/2026-12-19-流程与剧情评审会纪要.md`（专家检索仍不可用，内部多角色评审）；列出 P0 问题 D1–D4（序章与作者要求不符、第一天夜里进镜界缺失、自我介绍被删、双面生活数值/多结局未实现）与 P1/P2 文本矛盾；**待作者拍板 1–7 项前不改现有剧情代码**。

## 移动版 v0.5 约定（2026-12-19 17:55 · 剧情全量重置）
- **作者 17:30 指令：整个游戏全部重新返回、严格按口述修改、没有说的剧情不要制作。** 旧序章/旧三天剧情/回合制战斗/旧场景脚本与数据已删除（`lab_*/home/rift/school_stage.gd`、`battle_system.gd`、`battle_ui.gd`、`confirm_dialog.gd`、`chapter0.json`、`prologue.json`、`battle.json`、旧截图）。不要恢复它们。
- 当前流程（`scripts/boot/main.gd`）：标题章节选择（0=第一章 · 镜之门 / 1=第二章 · 正式生活待续）→ `ClassroomStage`（黄昏值日打扫，走到 `DOOR_POINT`）→ `SchoolCorridorStage`（走到 `z<LISTEN_Z` 触发 `p_corridor`，`open_club_door()`，`z<ENTER_Z` 进社团教室）→ `ClubroomStage`（走近 `MIRROR_POS` 触发 `p_clubroom` 被吸入）→ `MirrorArenaStage`（`p_mirror_arrive` → 捡铁管 → `ActionCombat.start_tutorial()`）→ 教学完成 `_on_arena_clear()`（`show_senpais()` → `p_senpai_arrive`）→ `MirrorHallStage`（`p_hall_arrive`，走到 `DOCTOR_POS` 附近触发 `p_hall_doctor` + `p_hall_captain`）→ 结束画面。
- **实时动作战斗** `ActionCombat`（`scripts/systems/action_combat.gd`）+ `ActionHUD`（`scripts/ui/action_hud.gd`）：挥刀（前方扇形 1.75m / ±68° 判定，伤害 20，硬直 ×1.5）、震刀（0.42s 弹反窗口 → 硬直 1.45s + 反击 24）、镜屑 AI（追击 → 蓄力 0.62s 红圈+「!」→ 扑击）、HP 100、战败重来当前步骤、4 步教学（移动→挥刀→震刀→清场）、`auto` 自动游玩。数值在文件顶部常量。`CharacterRig.play_attack(kind, dur)` 提供挥刀/震刀姿态。
- 约定：`ActionCombat` 通过 `get_node_or_null("/root/AudioManager")` 取音频（不要直接写 `AudioManager`，否则 `--check-only` 级联报错）；角色朝向 `rotation.y=0` 面向 +Z（南），面向北用 `(0,180,0)`；`_forward(yaw)=(sin yaw,0,cos yaw)`。
- 第二章未制作：只有章节选择入口/待续画面 + 大厅右屏「区域出击 · 外围区域 · 待开放（第二章开放）」。**等作者补充第二章剧情后再做，不要自行编造。**

## 当前进度（2026-12-19 17:55）
- 移动版 v0.5 已交付（剧情全量重置）：第一章「镜之门」（教室值日 → 走廊偷听 → 社团教室镜门 → 镜中世界实时动作战斗教学 → 学姐赶到 → 镜中大厅 → 博士邀请当队长 → 第二章待续）；APK 在 `build/android/pojie_shijie_v0.5.apk`（35.9MB，v0.5(5)），验收说明 `README-手机版验收.md`，流程 `docs/design/游戏完整流程.md`，交接 `交接文档.md` + `docs/handoff/2026-12-19-step10-story-reset.md`。
- 验证：validate PASS（22 脚本 / 4 JSON）；`--flow`（自动对白+自动战斗）FLOW_OK 52.9s；8 张 v5 截图复核；APK 校验通过。
- 下一步：等作者真机验收 v0.5 与补充第二章「正式生活」剧情/区域出击设定。

## 移动版 v0.6 约定（2026-12-19 18:10 · 恢复旧剧情，新旧两线并存）
- **作者 17:52：把之前删掉的剧情捡回来（序章实验室剧情 + 上学剧情），不要删掉，添加回来。** 旧主线已从 `1ee158a` 恢复并与新线并存，**不要再删除任何一条线**。
- 旧主线（v0.4 剧情）：`lab_corridor_stage/lab_room_stage/home_stage/classroom_stage(ClassroomStage)/rift_stage` + `battle_system.gd/battle_ui.gd/confirm_dialog.gd/battle.json` + 对白 `chapter0.json`（序章+第一天）、`chapter_day2.json`（旧第二天）、`chapter_day3.json`（旧第三天）+ `characters.json` 16 角色（含许闻/方岚/高远/林岳/苏晴/周航/同学甲乙丙）。
- 新线（v0.5）：值日教室改名 **`ClassroomCleanStage`（`classroom_clean_stage.gd`）** 避免与旧 `ClassroomStage` 冲突；对白 `chapter1.json`（`p_*`）+ `chapter2.json`（`ch2_teaser`）。
- 标题章节选择 **6 个入口**：0 序章（七年前实验室）/ 1 第一天（家→教室）/ 2 第一章·镜界初探（第二天）/ 3 第二章·倒影（第三天）/ 4 第一章·镜之门（新线）/ 5 第二章·正式生活（待续）。`_show_end_screen(mode)`：`act1` 旧「第一幕·完」/ `ch1` 新「第一章·完」/ `ch2` 第二章待续。
- 调试：`--flow`＝旧主线全自动回归（约 254s）；`--flow-new`＝新线全自动回归（约 58s）；`--stage=` 旧（title/lab_corridor/lab_room/lab_accident/home/home_evening/home_night/school/school_day2/school_day3/rift/rift_deep/end）+ 新（clean/corridor/clubroom/arena/hall/end_ch1/end_ch2）；`--chapter=0..5`。
- 坑：`_on_chapter_selected` 会 `battle.auto=false` → `_run_encounter` 里用 `if _auto_battle or _debug_flow: battle.auto=true`；`DialogueDB.DLG_PATHS` 需加载 5 个对白文件。

## 当前进度（2026-12-19 18:10）
- 移动版 v0.6 已交付：旧主线（序章七年前实验室 + 上学三天 + 回合制战斗 + 第一幕完）恢复，与新线（第一章 · 镜之门 实时动作战斗 + 镜中大厅/博士/队长 + 第二章待续）并存；APK `build/android/pojie_shijie_v0.6.apk`（37,765,970 字节，v0.6(6)，SHA-256 a3930b23…40f6），验收 `README-手机版验收.md`，流程 `docs/design/游戏完整流程.md`，交接 `交接文档.md` + `docs/handoff/2026-12-19-step11-restore-legacy.md`。
- 验证：validate PASS（31 脚本 / 8 JSON / 角色 22）；`--flow-new` FLOW_NEW_OK 58.0s；`--flow`（旧主线）FLOW_OK 254.2s；`--stage=school --repeat-test` 通过；v6 截图复核；APK 校验通过。
- 下一步：等作者真机验收 v0.6；等作者补充新线第二章「正式生活」剧情与区域出击设定。

## 移动版 v0.7 约定（2026-12-19 19:40 · 合并单主线 + 一个地图一个场景）
- **作者 19:28：不要两条线互不打扰，要合并；一个地图一个场景（Godot 编辑器里要能看到每个地图的场景，不能所有场景挤在一个场景里）。**
- **主线已合并为一条**（`main.gd` 章节选择 4 个入口＝同一条主线的起点）：序章·镜界研究所（七年前实验室）→ 第一天·临江二中（家清晨醒来→客厅→教室：陈立介绍转学生/数学课/下课/认识夏栀·顾清岚·周航→放学）→ 放学后被留下值日打扫、最后一个走（`ClassroomCleanStage`）→ 走廊偷听 → 社团教室镜门 → 镜中世界（捡铁管→实时动作战斗教学）→ 两位学姐赶到 → 镜中大厅 → 博士介绍并邀请当队长 → 第二章·正式生活（待续）。`_day1_end()` 播完 `school_end` 直接 `_enter_classroom_clean()`。
- **地图场景文件化**：`scenes/maps/*.tscn`（11 个：lab_corridor / lab_room / home / classroom / classroom_clean / school_corridor / clubroom / mirror_arena / mirror_hall / rift_outer / rift_deep）；`scenes/boot/main.tscn` 只做入口。`main._load_map(key)` 加载地图场景并用 `as XxxStage` 强转。**新增/修改地图必须保持「一个地图一个 .tscn」**：舞台脚本 `_ready` 开头 `if baked: bind_baked(); return`；静态几何在 `baked=false` 时由代码搭出，再跑 `tools/bake_maps.gd` 烘焙（`bake_skip_runtime=true` 跳过 `_setup_runtime()`）；运行期对象（NPC/星标/游走者/战斗控制器）放 `_setup_runtime()`，动态材质/节点在 `bind_baked()` 里按节点名重新绑定。
- 归档未接入主线（保留文件、不要删除）：旧第二天/第三天 `chapter_day2.json`/`chapter_day3.json`、`battle_system.gd`/`battle_ui.gd`/`battle.json`、`rift_outer/rift_deep.tscn`、`school_stage.gd`；`DialogueDB.DLG_PATHS` 只加载 chapter0/chapter1/chapter2。
- 调试：`--flow`＝主线全自动回归（自动对白+自动动作战斗，约 152s）；`--stage=title|lab_corridor|lab_room|lab_accident|home|school|clean|corridor|clubroom|arena|hall|end_ch1|end_ch2`；`--chapter=0..3`；`--repeat-test`、`--confirm-shot`、`--auto-combat`。
- 重新烘焙地图：`"$GODOT" --headless --path . --script res://tools/bake_maps.gd`。

## 当前进度（2026-12-19 19:40）
- 移动版 v0.7 已交付：单主线（序章实验室→上学第一天→放学后镜之门/动作战斗→镜中大厅→博士→队长→第二章待续）+ 11 个独立地图场景 `scenes/maps/*.tscn`；APK `build/android/pojie_shijie_v0.7.apk`（38,878,401 字节，0.7(7)，SHA-256 9da67d3f…9f10），验收 `README-手机版验收.md`，流程 `docs/design/游戏完整流程.md`，交接 `交接文档.md` + `docs/handoff/2026-12-19-step12-merge-single-line-and-map-scenes.md`。
- 验证：validate PASS（31 脚本 / 8 JSON / 角色 22）；`--flow` FLOW_OK 151.9s；v7 截图复核；APK 校验通过。
- 下一步：作者在 Godot 编辑器检查 `scenes/maps/*.tscn` + 真机试玩 v0.7；等作者补充第二章「正式生活」剧情与区域出击设定。


## 移动版 v0.8 约定（2026-12-20 · 系统扩展）
- 作者 12-20 口述需求（规划稿 `docs/design/2026-12-20-系统规划.md`）：多语言（简中/English，UI+对白全部双语）；右上角三图标（设置/背包/状态）；设置无存档（只在存档点存）；背包仅镜世界可用；状态含数值与好感；武器（铁管/短刀/砍刀/斧/长剑/手枪）+ 自动锁定 + 2 队友；第一章后新流程（博士让回家→晚自习→回家装镜界装置→睡觉→凌晨潜入：噪音条+警觉条随机 2–5 格、第一晚无惩罚、之后强制睡觉）；镜中大厅商店/镜币/返地灵；镜界 200 层先做第 1 层；2009 全年日历（3/1 特殊开学日；周一至周六上课、周日自由活动）；城镇地图（参考三明市三元区）。
- 作者确认项：UI+对白全部双语；3/1 特殊开学日；警觉条随机 2–5 格；按规划连续开发；其余按规划稿默认值。
- 新 autoload：`Loc`（i18n）、`Settings`、`TimeSystem`、`SaveSystem`（顺序：GameState, AudioManager, Loc, Settings, TimeSystem, SaveSystem）。
- 翻译：`data/i18n/{zh_CN,en}.json`（UI key）+ `dialogue_en.json`（对白 key `dlg.<scene>.<index>[.c0/.r0]`，`tools/build_i18n_dialogue.py` 生成）；新增文案必须中英同步，`validate.py` 的 `[i18n]` 会检查。
- 字体：`Loc.font()` 按语言返回 `fusion-pixel-12px-{zh_hans,latin}.woff2`；UI 一律用 `Loc.font()`，不要硬编码 FONT_PATH。
- 面板：`TopMenu` + `SettingsPanel/BackpackPanel/StatusPanel/SavePanel/ShopPanel/TownMapPanel`（layer 38；`ConfirmDialog` layer 42 在面板之上）；面板打开时 `_lock_player()` 并隐藏图标。
- 战斗：`ActionCombat.start_battle(ids)` / `start_tutorial()`；武器读 `data/weapons.json`；队友 `TeammateAI`；HUD 左侧队伍血条、顶部目标血条；战斗中隐藏左上目标栏与时间栏。
- 存档：只在存档点（镜中大厅 `SAVE_POS` 终端、家里 `DESK_POS` 书桌）；`SaveSystem` 3 槽位；标题「继续游戏」。
- 新地图：`scenes/maps/mirror_floor1.tscn`（`MirrorFloor1Stage`，已加入 `tools/bake_maps.gd`）；`home.tscn` 新增 `mode="late_night"`（夜色用 `NightTint` 叠加层）；`mirror_hall.tscn` 运行期生成存档终端。
- 调试：`--locale=`、`--panel=`、`--tab=`、`--weapon=`、`--battle-test`、`--save-test`、`--stage=floor1|town|home_night|stealth|shop|save`；`--flow` 已扩展到第二天清晨（FLOW_OK stage=home）。
- 已知限制：3D 烘焙场景静态标签仍中文；周日城镇为 2D 地图面板；镜界仅第 1 层；潜入父母为纯数值；读档回第 1 层会重置该层敌人。

## 移动版 v0.9 约定（2026-12-21 · 系统改版 + 学校 1 楼分区；未 push GitHub）

- 作者 12-21 口述 + `人手工画的示意素材/`（18 张手绘图，目录内加 `.gdignore` 不进包体）：**先改系统与地图，剧本先不动**（剧本资料在 `C:/Users/admin/Desktop/剧情问题/` 只读副本）；**先不要推到 GitHub**，本地提交、作者验收。
- **主菜单** `TitleMenu`（`scripts/ui/title_menu.gd`，layer 33）：3D 漂浮镜子背景（独立 `SubViewport` + `own_world_3d`）+ 标题 + 左侧「开始新游戏 / 读取 / 离开」+ 左上 debug（展开 4 个章节入口）+ 右上设置；`开始新游戏` = 序章；`读取` = `SavePanel.open("load")`；`离开` = `get_tree().quit()`。`SettingsPanel.open(from_title)` 在主菜单打开时隐藏「返回主菜单」。
- **状态面板体系**：右上角三图标（背包/状态/设置）不变；状态图标 → `StatusHubPanel`（七块悬浮按钮：背包/状态/武器/社交/队友状态/技能/???，像鱼缸里的鱼一样无规律游走：随机换向 + 平滑转向 + 边界反弹 + 互斥绕开 + 避开返回键）；`tile_requested(id)` → main `_on_hub_tile_requested` 隐藏状态面板并打开子面板（`_hub_sub` 记录来源，子面板 `closed` → `_on_sub_panel_closed` 回到状态面板；从右上角背包图标直接开背包则回到游戏）。
- **子面板**（layer 38）：`BackpackPanel`（左清单 + 右图标/介绍/使用）、`StatusPanel` 个人状态栏（`CharPreview` 3D 立绘 + 五项评级：成绩/勇气/手工/自我/睡眠 → `GameState.grades`，默认 C+/D+/C+/C+/B，入存档）、`WeaponPanel`、`SocialPanel`（左侧滚动头像列，框有大有小）、`TeammatePanel`（两页：7 个不规则竖条选择 → 详情）、`SkillsPanel`（挥刀/震刀 + 空槽 + 右侧分类）。人物卡数据 `GameState.char_profile(id)`（`SOCIAL_IDS` 7 人、`CHAR_BASE` 展示数值、`char.<id>.bio` 双语）。
- **`CharPreview`**（`scripts/ui/char_preview.gd`）：`SubViewportContainer` + 独立透明 `SubViewport`；`mode = full|bust|face` 自动算相机距离；`once=true` → `UPDATE_ONCE`（缩略图省性能），大立绘 `once=false` + `idle` 摇摆。
- **UI 工具**：`UiKit.make_wrap_label()` 用于所有多行文本（先开 autowrap 再设文本与宽度，否则英文不换行会溢出）；`UiKit.item_icon_texture("bandage|orb|shard|coffee|blade|pistol")` 像素图标。
- **城镇地图**（`TownMapPanel`）：全屏手绘风地图（弧形公路 + 家/超市/广场/学校/公园）+ 左上信息卡 + 右上返回；`data/town/linjiang.json` 地点 = home/market/plaza/school/park。
- **教室前后双门**：`ClassroomStage.DOOR_POINT`（前门，z=-1.65）与 `ClassroomStage.BACK_DOOR_POINT`（后门，z=3.25）；`classroom.tscn` / `classroom_clean.tscn` 已重新烘焙。
- **学校 1 楼探索**（`STAGE_SCHOOL_ZONE`）：`scripts/stages/school_zone_stage.gd`（`SchoolZoneStage`，`@export var zone`）+ 9 个 `scenes/maps/school_1f_{southmost,south,mid,office,north,east_upper,east_lower,clubs,garden}.tscn`（一个分区一个场景）。`bind_baked()` 用 `_data_only=true` 重跑分区构建函数只重建 `exits/doors/spawn_points` 数据；只改数据（出生点/出口/门）不需要重新烘焙，改几何/标签/灯光才要烘焙（`tools/bake_maps.gd` 已含 9 项，共 21 个场景）。**注意：重烘焙会覆盖作者未提交的场景改动，烘焙后对未改动的场景 `git checkout --` 还原，并保留 `school_corridor.tscn` 的作者改动（`ClubDoorPivot visible=false`、地面 y=-0.031422615）。**
- **学校探索规则**：主角教室 = 教室 109（最南部，前后门可进）；可进社团 = 魔术部（主角，`clubroom.tscn` 探索模式不触发镜门吸入）；其它教室/社团/办公室/总部/厕所/楼梯走近即在 HUD 提示（`ui.school.locked_* / stairs`）。入口：第一天放学条件达成后从教室后门出去、或值日时从教室后门出去（`_school_story_exit = "day1"|"clean"` 保证回探索教室后前门仍可继续主线）；探索教室 `ClassroomStage.phase="explore"` 无剧情 NPC、出生在门内 1.1m 处（前/后门阈值 0.85，避免出生即触发）；`_zone_guard` 防止切换分区后立刻再次触发出口；「离开学校」确认后回主菜单。
- 手绘歧义处：`1楼北部` 走廊底部按手绘是「离开学校」地垫，另在底部左侧加「↓ 1楼中部」出口保证互通；`中间花园` 手绘未画，自拟为连接最南部 ↔ 中部的小庭院。
- 调试：`--title-debug`、`--title-panel=settings|load`、`--panel=hub|settings|backpack|status|weapons|social|teammates|skills`（`--tab=` 对 social/teammates 指定人物，teammates `list` 看选择页）、`--stage=zone_<zone> [--tab=center|class109_back|shot_108|shot_magic|shot_locked_club|…]`、`--stage=class_explore|club_explore`、`--ui-test=hubflow|zoneflow`。
- 本轮未做：剧本/对白（等作者）、APK/Windows 重新导出、push GitHub。

## 移动版 v1.0 约定（2026-12-21 · 五卷主线全量接入；未 push GitHub）

- 作者 12-21 指示：**把游戏制作完毕（至少 80%）**；剧情来源 `C:/Users/admin/Desktop/剧情问题/03-AI意见-写这里/`（五卷完整剧情文案 + 题库 + 城市呼吸/校历，作者已确认"全都可以用"）。作者拍板：**关键日全部做成可走 3D 场景**、**课堂抽问/期中卷与 254 天城市气息+闲聊全部接入**、**5/24 碎镜守卫与 11/6 倒影·林昼做真实动作战斗**。
- **五卷主线**（3/2–11/9，51 个关键日）：
  - 关键日流程数据 `data/story/flow_vol1..5.json`（字段规范 `docs/design/story_flow_schema.md`），由 `StoryDirector`（`scripts/story/story_director.gd`）执行：每 step 加载一张 `.tscn` 地图，支持 `scenes_before/scenes_after`、`triggers`（`npc`/`spot`，走近触发或 `auto`）、`scene_variants`+`cond`、`effect`、`kind:"battle"`（`ActionCombat` + `battle.boss` / `teammates` / `post_scenes`）、`kind:"exam"`（`ExamPanel` + `data/exam_midterm.json`）、`kind:"stealth"`（`StealthGame`）、`title`、`ending`、`finish_day`、`next`。
  - 对白 `data/dialogues/chapter_vol1..5.json`（35/30/36/22/18 个子场景，3239 行；`DialogueDB.DLG_PATHS` 加载 `chapter0/1/2` + `chapter_vol1..5`）。对白支持行级 `if`（`StoryCond`：flag/not_flag/aff_gte/aff_lt/aff_eq/heart_unlocked/has_item/all/any/not）、行级 `effect`、选项 `prefer`（自动游玩优先选项，终章第 200 层选「你闭嘴……」避免误入 Bad End）。
  - **`GameState.apply_effect(eff)`** 统一效果：`flag/flags/affection/parent_aff/parent_aff_short/set_affection/unlock_heart/stat/items/weapon(s)/equip/currency/mirror_floor/counter`；父母好感 `add_parent_affection(id, delta, cap=80)`（未解锁心结封顶 80；`parent_aff_short` 苏晴 89/林岳 99）、`heart_unlocked(id)`（`mom_heart_unlocked`/`dad_heart_unlocked`）、`unlock_heart(id)`（好感 100 + 锁定）；`mirror_floor` 入存档。
  - **日常循环** `DailyLoopUI`（`scripts/ui/daily_loop_ui.gd`，layer 34）：非关键日由 `_enter_day(date)` 打开；清晨车聊/课堂（可选 `QuizPanel` 抽问）/放学后/晚自习/晚饭/夜晚活动/凌晨镜界（自动清层）/快进到下一个关键日/夜晚书桌存档/假日打开城镇地图；展示 254 天城市气息 + 校园 + 闲聊。
  - **结局**：`_show_story_ending(mode)` → `_show_end_screen`；`true_plus` / `true_dad` / `true_mom` / `bad_stopped`（11/1 双 <100，`fin_02`）/ `bad_reflection`（11/6 选「我确实累了」，`fin_10`）；`auto_true` 按父母好感判定。终章 flow 关键 flag：`fin_bad_stopped`（D 分支后 `fin_02`）、`fin_choose_reflection_bad`（fin_07 选 1）。
  - **新地图（13 张，`StoryLocationStage`）**：`car/old_school/old_school_basement/hospital/river_park/graveyard/qingshi_du/repair_shop/auditorium/school_gate/school_office/street_shop/mirror_lake` → `scenes/maps/<key>.tscn`，`tools/bake_story_maps.gd` 烘焙（不动现有 21 张）；锚点表在 `story_location_stage.gd` 的 `ANCHORS`，`anchor_pos(name)` 回退 default→center。
  - **Boss**：`ActionCombat.spawn_boss("shard_guardian"|"reflection_linzhou", pos)`（HP 260/320、二阶段、瞬移、弹反硬直 1.6s/1.5s 反击 30、更粗血条/名字）；`spawn_enemy_kind(pos, "mirror_shard"|"shadow_hand"|"watcher_eye"|"cracked_mask")`；`restart_battle()/restart_boss()`；`auto=true` 会自动震刀。详见 `docs/reports/action_combat_boss.md`。
  - **题库/考试**：`data/quiz_bank.json`（170 题）、`data/exam_midterm.json`（40 题）、`data/i18n/quiz_en.json`（1300 key）；`QuizPanel`（`open_question(q, subject, teacher)`；`answered(qid,chosen,correct)`、`closed`、`auto`）；`ExamPanel`（`open_paper(paper)`；`finished(result)`、`closed`、`auto`、`auto_wrong_ratio`）。main：`_on_daily_quiz_requested/_on_quiz_answered/_on_quiz_closed` 结算 IQ/`skill_<科>`/`teacher_<科>`/连对 3 次；期中奖励按平均分（`_apply_exam_rewards`）。
  - **城市/校历**：`data/daily/city_2009.json`（254 天 orig/city）、`data/daily/chatter_2009.json`（254 天 1087 条）、`data/calendar/2009_events.json`（节假日/调休/暑假/考试/节日/节气/key_days）；`TimeSystem` 新增 `day_kind()/is_holiday()/is_summer()/exam_kind()/key_day_id()/event_name()/days_between()/add_days()/set_date()`；`Loc` 额外加载 `quiz_<loc>.json`、`daily_<loc>.json`、`chatter_<loc>.json`（仅非 zh_CN）。
  - **i18n**：`zh_CN.json`/`en.json`（679 key，合并脚本 `tools/merge_i18n.py` + `tools/i18n_src/ui_additions.json`）；`dialogue_en.json`（3654 key，`tools/merge_dialogue_i18n.py` 合并 `tools/i18n_src/dialogue_en_*.json`）；`flow_en.json`（163 条流程中文文本→英文，StoryDirector 在非 zh_CN 时映射）；`data/i18n/{quiz_en,daily_en,chatter_en}.json`。`validate.py` 的 `[i18n]` 检查 UI key 与全部 `chapter*.json`（除归档 day2/3）；选项无 `reply` 时不要求 `.r` key。
  - **调试/回归**：`--story-test=vol1|vol2|vol3|vol4|vol5|all|bad|dad_only|mom_only|<日期>`（自动剧情+自动战斗+自动考试+日常自动安排；输出 `STORY_TEST OK ending=… elapsed=…`）；`--day=YYYY-MM-DD`；`--ending=<mode>`；`--story-auto`；`--ui-test=dailyflow`（3/3 日常 + 抽问 + 进 3/4）；`--flow` 已更新为第 1 层结束后进入 3/2（`FLOW_OK stage=story`）。`tools/check_story_data.py` 检查对白/flow 引用、锚点、speaker、effect。
  - **新增/更新数据**：`characters.json` 43 角色（沈砚/夏棠/沈遥/顾清晏/高小满/镜中父母与夏栀/舞台夏栀/老周/王姐/教导主任/科任老师等）；`weapons.json` 新增 `cracked_mirror/frost_line/orange_flame/raven`；`items.json` 新增 `charm/first_aid_kit/old_watch/old_school_blueprint/spare_car_key/carnation/xia_tang_hairband/engraved_shard/mirror_core`；`affection.json` 新增 `zhou_hang/shen_yan`。
  - **验证（本轮）**：`validate.py` PASS；`--story-test=vol1` 77.3s、`vol2` 78.6s、`vol3` 93.6s、`vol4` 85.3s、`vol5` 63.0s（true_plus）、`bad` 8.5s、`dad_only` 62.6s、`mom_only` 62.4s、`all` 363.1s（true_plus）；`--flow` 80.3s；`--ui-test=titleflow/hubflow/zoneflow/dailyflow` OK；截图 `docs/reports/v10_*.png`。
  - 未做：APK/Windows 重新导出（v1.0 APK 见 `build/android/pojie_shijie_v1.0.apk`）、push GitHub（作者要求先不要推）。

## 制作流水线（2026-12-21 新增 · 所有改动必须走）

- 单一入口 **`tools/pipeline.py`**（调研/规范/简化路线见 `docs/design/制作流水线.md`）：
  - L0 `zcode-python tools/pipeline.py fast`（秒级）：仓库卫生 + JSON/i18n + `check_story_data.py`；
  - L1 `... check`（提交前**必跑**）：L0 + `validate.py` 全量（导入/语法/冒烟/数据/i18n/包体）；
  - L2 `... ui titleflow|hubflow|zoneflow|dailyflow` / `story vol1..vol5|bad|dad_only|mom_only|all|日期` / `flow`（按改动范围定向自测）；
  - L3 `... full`（作者全量回归，约 15–17 分钟）；L4 `... apk`（APK 校验）；`... status`（刷新看板 `docs/reports/pipeline_status.md`，不要手改）。
- 一条改动生命周期：改源 → 重新合并/烘焙 → `pipeline.py check` PASS → 按改动类型跑 L2 → 视觉改动截图复核 → 更新 `docs/design/游戏完整流程.md` / 交接文档 → 本地 commit（不 push）。
- 全流程/真机测试仍由作者负责（L3）；开发侧只保证 L1 + 定向 L2。
- `可能对你有帮助的资料/`、`tools/_downloads/`、`build/`、密钥不得入库（`.gitignore` 已覆盖大参考视频）。

## 移动版 v1.1 约定（2026-12-21 晚 · 真机反馈修复 + NPC 日期对话 + 城镇生活 3D 场景）

- **第一章流程（不再自由探索学校）**：值日教室 `classroom_clean` 前/后门 → `_goto_club_corridor()`（`school_1f_clubs`，`_zone_story=true` 剧情模式）→ 自动旁白 `p_club_corridor` → 走近魔术部门口（`SchoolZoneStage.MAGIC_DOOR_POINT=(-0.65,0,5.4)`，1.45m）→ `_on_club_corridor_listen()`（`p_corridor` + `open_club_door()`：`MagicDoorPivot` 旋转 + `MagicDoorGlow`）→ 再走近（1.05m）→ `_goto_clubroom()`。第一天教室前/后门都 `_on_school_exit()`。`STAGE_SCHOOL_ZONE` 仅在 `_zone_story` 为假时（`--stage=zone_*` / `--ui-test=zoneflow` 调试）才走分区出口；`_update_near_npc` 在 `_zone_story` 下不显示门交互。
- **学校 1 楼建模标准（`scripts/stages/school_zone_stage.gd`，`tools/bake_school_zones.gd` 只烘焙 9 张 `school_1f_*.tscn`）**：墙高 `WALL_H=2.8` / 厚 `WALL_T=0.16`；门板 `DOOR_H=2.1` / 门框 `FRAME_H=2.2` / 门宽 `DOOR_W=1.0`；走廊净宽 3.0m；东西向走廊南墙（镜头同侧）用 `_wxc()` 剖切 1.05m + 压顶；机位 `CAM_OFFSET=(0,12.8,6.1)` / `CAM_LOOK_OFFSET=(0,0.7,-0.5)`（61.4°）。**只渲染走廊地面 + 墙 + 门 + 门牌 + 出口地垫箭头 + 灯光**，不渲染教室/厕所/办公室/社团内部与家具。门全部贴装在走廊侧墙面（`_door(kind,pos,axis,{"face":±1,"label":...,"locked":...})`），墙保持实心。`_door_magic()` 用于魔术部（可推开）。9 分区：southmost / south / mid / office / north / east_upper / east_lower / clubs / garden。**不要再用 `tools/bake_maps.gd` 重烘焙这 9 张**（会覆盖并连带重烘其它已提交场景）。
- **出生点安全**：`StoryDirector.ANCHORS.home`：`bed_wake/bed_side/default=[2.55,-1.72]`、`exit=[0.95,-3.3]`、`desk=[3.7,-1.1]`；`HomeStage.DESK_POS=(3.7,0,-1.1)`；`HomeStage.BED_WAKE_POS=(2.5,0.64,-2.25)` 只用于第一天躺床演出（不在 ANCHORS 里）。`StoryDirector._safe_spawn()` 在进入地图时对落进障碍/边界外的出生点做环形搜索兜底。改动 flow 出生点后跑 `--check-spawns`（期望 `SPAWN_AUDIT OK total=… blocked=0`）。
- **NPC 日期对话（作者口述）**：所有 NPC 对话内容放在 `data/npc_dialogues/`（`index.json` + 每个 NPC 一个 `<id>.json`：`entries[{id,from,to,lines[{speaker,text,key}]}]` + `default`）。运行期 `NpcDialogueDB.resolve(id, TimeSystem.date_str())` 取 `from<=今天<=to` 的第一条，否则 `default`；`main._dialogue_for_npc` 对 `NpcDialogueDB.has_npc(id)` 返回 `@npc:<id>`，`_talk_to` 走日期台词（不弹重复确认框；每天第一次搭话情商 +1）。英译在 `data/i18n/npc_en.json`（`Loc` 非 zh_CN 额外加载）。NPC 名字 key `char.<npc_id>.name` 在 `tools/i18n_src/ui_additions.json`。重新生成：`python tools/build_npc_dialogues.py`（内容 = 作者 254 天 city/chatter 具体日期台词 + 脚本内 AUTHORED 季节/默认/旁听台词）。
- **城镇生活 3D 场景（`TownLifeStage`，`scripts/stages/town_life_stage.gd`，`tools/bake_town_scenes.gd`）**：`town_supermarket / town_plaza / town_park / school_walk` → `scenes/maps/{town_supermarket,town_plaza,town_park,school_walk}.tscn`；`LOC_CFG` 配 spawn / walk_bounds / cam / exit_rect / action_kind(位置/半径) / npcs（id/model/pos/yaw）；运行期 `_setup_runtime()` 生成 `add_npc`。城镇 NPC 低模 `assets/models/characters/town_*.glb`（`python tools/gen_town_npc_glb.py`，纯 Python GLB，节点层级 Hips→Head/ArmL→ForeL/ArmR→ForeR/LegL/LegR）。
- **日常循环时间安排（参考 P3/P4：早→午→放学后→夜晚）**：`DailyLoopUI` 的 `after_school` 时段新增 choice：`{"id":"school_walk",...,"explore":"school_walk"}`（仅上学日）与 `{"id":"town",...,"town":true}`（全日期）。`_select_choice` 遇到 `town`/`explore` 不立即结算，发 `town_requested` / `explore_requested(place)`；main：`_on_daily_town_requested` → 临江地图（`TownMapPanel`，market/plaza/park `kind:"explore"` → `enter_location_requested(id)`）→ `_on_town_enter_location` → `_enter_town_life(loc)`；`_leave_town_life()` 出口 → 回临江地图（`school_walk` 直接回面板）；「回家」→ `_on_town_return_home` 日常分支确认 → 父母各+1/精力-5 → `daily_loop.resolve_external("town","ui.daily.after.reply_town")`。3D 场景内：时段设为 `after_school`（`TimeSystem.set_slot`），活动 `_do_town_action`（`buy_coffee` 20 镜币→咖啡+1；`walk` 情商+2；flag `town_<loc>_<date>` 每天一次），提示用 `_toast_line()`（对白框旁白，key `"__raw"` 原样显示）。返回日程面板前 `TimeSystem.set_slot("morning")`。
- **新调试**：`--check-spawns`、`--ui-test=townflow`、`--ui-test=npctest`、`--stage=club_corridor|town_supermarket|town_plaza|town_park|school_walk`。
- **注意**：`_on_town_closed()` 会把 `_town_from_daily=false`，所以 `_on_town_enter_location` 里要在 `town_map.close()` 之后再设 `_town_from_daily=true`；进入 3D 场景前要 `busy=false`（`_open_town_map` 会 `_lock_player`）。
- **发布（v1.1 测试版）**：Android `build/android/pojie_shijie_v1.1.apk`（v1.1(11)，42,156,458 字节，SHA-256 `7e99d19e…c334`）；Windows `build/windows/pojie_shijie_v1.1_windows_x64.zip`（48,469,859 字节，内含 `pojie_shijie_v1.1.exe` 124,385,944 字节；导出 `--headless --export-release "Windows Desktop" build/windows/pojie_shijie_v1.1.exe`）；GitHub Pre-release `v1.1-beta` https://github.com/SkipTopic/pojie-shijie/releases/tag/v1.1-beta （tag 指向 `e39358d`，附件 APK + Windows zip）；`origin/v1.0-preview`=`e39358d`，`origin/main` 仍 `db908c3`（v0.8）。

## 移动版 v1.2 约定（2026-12-22 上午 · 上学路途 + 教室就座 + 噪音随机/教程截止 + 家镜→大厅→爬塔）

- **上学路途场景**：`scenes/maps/school_ride.tscn` + `SchoolRideStage`（`scripts/stages/school_ride_stage.gd`，运行期搭建：公路/低模轿车/两侧行道树/黄色虚线/远处楼房；树、虚线、车轮向左滚动循环；固定机位 `cam_offset=(0,8.8,8.8)` / `cam_look_offset=(0,0.85,-0.1)`）。flow `c2_01_commute` 在 `c2_01_car` 之后：`title:["title.ride","TIME"]` + `scenes_before:["c2_01_03b"]`（旁白「我看着窗外的风景。」）+ `linger:5.0` + `lock_move:true` + `hide_player:true`。`StoryDirector` 新 step 字段：`linger`（过场停留，auto 时 0.15s）、`lock_move`（本步锁定玩家/摇杆，对白前后都保持）、`player_sitting`（主角坐 `spawn` 座位：`player.rig.sitting=true`，隐含 `lock_move`；`_safe_spawn` 与 `--check-spawns` 对就座步骤豁免）、`hide_player`。
- **教室全员就座（`ClassroomStage.phase="class_sit"`）**：11 个坐姿群演（跳过 col=1,row=2 留给夏栀）+ 陈立讲台 + 周航坐 `(col=1,row=3)=(-2.05,2.83)`；夏栀由剧情 trigger 坐 `xia_zhi_seat=(-2.05,1.68)`（`npc.sitting:true`，`radius:1.4`，与主角座位 `seat_sit=(-3.3,1.68)` 距离 1.25m）。主角 `c2_01_classroom`：`phase:"class_sit"`、`spawn:"seat_sit"`、`player_sitting:true`、`lock_move:true`，全程坐在自己靠窗第 3 排座位。
- **凌晨潜入噪音（`StealthGame`）**：`noise = ambient + _move_noise`。`ambient` 每 0.7–1.4s 换目标（6–74%，相邻目标差 ≥20%，lerp 8/s），**静止时总噪音封顶 78%**（`IDLE_NOISE_MAX`），不会自己触发 80%；`_move_noise` 走路按 `NOISE_PER_METER=12.0` 累加、停下按 `NOISE_DECAY=26.0/s` 衰减；触发一格警觉后两者清零、底噪回 6–20%。数值自检：`--ui-test=stealthtest`（期望 `STEALTH_TEST OK`）。
- **教程截止**：3/1 凌晨（第一次进镜界）教学夜 `tutorial=true`（满格只 toast 重置，不被发现）；**3/2 凌晨起教程结束**：`flow_vol1.json` 的 `c2_01_late_night.stealth.tutorial=false`，且 `StoryDirector._run_stealth` 用 `day_date < "2009-03-02"` 兜底；`main._enter_home_late_night` 用 `TimeSystem.date_str() < "2009-03-02"` + `stealth_tutorial_done`。3/2 起警觉满格 → `caught` → `p_stealth_caught` → 强制睡觉进下一天。
- **家镜→大厅实验室→爬塔**：`main._on_stealth_success` → `_enter_hall_from_home()`（镜中大厅 `mirror_hall`，非战斗，标题卡「镜中大厅/镜界研究所」，`_hall_tower_armed=true`，`_hall_exit_armed=false`，目标 `obj.hall.tower`）；`MirrorHallStage.TOWER_POS=(-5.35,0,-4.25)`（西北角「镜界阶梯」台阶+镜门+名牌+导引灯带，左屏收窄让位），`TOWER_DIST=1.35`；`_check_triggers` 的 `STAGE_HALL` 走近 → `_on_hall_tower_enter()` → `_enter_mirror_floor1(true)`。第 1 层返回大厅用 `_enter_hall_quiet(true)`（清 `_hall_tower_armed`）。重烘大厅：`godot --headless --path . --script res://tools/bake_v12_maps.gd`（只烘 `mirror_hall.tscn`）。
- **验证（v1.2）**：`validate.py` PASS（64 脚本 / 53 JSON / UI 713×2 / 对白 3658×1）；`--check-spawns` `total=134 blocked=0`；`--ui-test=stealthtest` OK；`--story-test=2009-03-02` 21.2s / `vol1` 77.0s OK；`--flow` FLOW_OK 179.0s（含 `hall_lobby → floor1`）；截图 `docs/reports/v12_{ride,class_sit,hall_gate}.png`。
- **发布（v1.2）**：Android `build/android/pojie_shijie_v1.2.apk`（v1.2(12)，42,177,342 字节，SHA-256 `8a725f6a16896daaed7b2ce3fc464f93b502abb22fe65f394242abb7f9ac0853`，arm64-v8a，v2+v3 签名，zipalign 通过）；未导出 Windows v1.2、未 push；`export_presets.cfg` 已升级 v1.2(12)。

## 移动版 v1.3 约定（2026-12-22 上午 · 日常循环校园时段重做：上下午课堂抽问 + 放学后 1 楼校园探索 + 晚自习 3D 教室闲聊 + 城镇仅周日）

- **只改非关键日（3/2 关键日剧情不动）**。上学日 6 时段（`DailyLoopUI._build_slots`）：`morning → class → afternoon_class → after_school → evening_study → late`；上学日不再有 `night_mom` / `night_activity` 面板。考试日：`morning → class(exam) → after_school → evening_study → late`。周末/假日/暑假保持 `morning → after_school → night_mom → night_activity → late`。
- **课堂抽问上下午各一次**：`class` 的 `quiz_slot="am"`（flag `daily_quiz_<date>` / `daily_quiz_ok_<date>`）；`afternoon_class` 的 `quiz_slot="pm"`（flag `daily_quiz_pm_<date>` / `daily_quiz_pm_ok_<date>`）；题目索引 `date_index*2 + (pm?1:0)`。`DailyLoopUI.current_quiz_slot()` / `quiz_subject_for_current()`；`main._on_daily_quiz_requested` 按 `_daily_quiz_slot` 取题与写 flag；`_continue` / `jump_to_slot` 会 `_refresh_quiz_state()`。
- **城镇地图仅周日**：`DailyLoopUI._is_sunday(ds)`（`TimeSystem._weekday_of(ds)==7`）才在周末/假日自由活动加 `town` 选项；上学日放学后只有 `campus`。`ui.daily.after.walk_school` / `school_walk` 保留但不再是上学日入口。
- **放学后校园自由探索（1 楼 9 分区）**：`explore:"campus"` → `main._on_daily_explore_requested("campus")`：`_daily_campus_active=true`、`_school_explore=false`、`_club_explore=false`、`TimeSystem.set_slot("after_school")`、`_goto_school_zone("southmost","class109_front")`；目标 `obj.school.campus`（`_goto_school_zone`/`_enter_classroom_explore`/`_enter_clubroom_explore` 按 `_daily_campus_active` 选目标 key）。可进 109 教室（`phase="explore"`，前后门回 southmost）与魔术部（`_club_explore`，南门回 clubs）。出口 `leave` → `_on_leave_school()`：`_daily_campus_active` 为真时确认 `ui.school.confirm_leave_evening` → `_leave_campus_to_evening_study()`（标记 `daily_slot_<date>_after_school="campus"`、`daily_loop.jump_to_slot("evening_study")`、直接 `_enter_evening_study_3d()`）；取消时 `_zone_guard=0.8` + 退回分区 `spawn_point`。
- **晚自习 3D 教室**：`ClassroomStage.phase="evening_study"`：无陈立；12 坐姿群演跳过 `col=1,row=0/1/2`；顾清岚 `(-2.05,-0.62)`、周航 `(-2.05,0.53)`（`student_c`）、夏栀 `(-2.05,1.68)` 坐第 1 列三排（`sitting=true` + 星标，半径 2.35，站西侧过道 `x=-4.12` 可搭话）。`main._enter_evening_study_3d()`：`STAGE_SCHOOL`、`_evening_study_active=true`、`_school_explore=false`、`_club_explore=false`、`_school_exit_armed=false`、`TimeSystem.set_slot("evening_study")`、出生 `ClassroomStage.SEAT_POINT`、目标 `obj.school.evening`（n/3）。`_dialogue_for_npc` 在 `_evening_study_active` 下返回 `evening_xia/evening_gu/evening_zhou`（`chapter2.json` 各 3 行 + `dialogue_en.json`）；`_after_talk` 首次（`evening_talk_<date>_<id>`）好感 +1、清星标、更新目标。`_check_triggers` STAGE_SCHOOL 在 `_evening_study_active` 下检测前门/后门（<0.95）→ `_on_evening_study_leave()`：确认 `ui.school.confirm_home_evening` → `mark_slot_done("evening_study","leave")`、`jump_to_slot("late")`、`TimeSystem.set_slot("late_night")`、回 `STAGE_DAILY` 显示凌晨面板（跳过晚饭/夜晚活动）；取消退回门内 `(3.15,-1.65)` / `(3.15,3.25)`。
- **状态复位**：`_enter_day` 重置 `_daily_campus_active=false` / `_evening_study_active=false` / `_daily_quiz_slot="am"`。`_clear_world` 不重置 `_daily_campus_active`（校园探索跨分区要保留）。
- **新调试**：`--stage=campus`（3/3 放学后 1 楼最南部）、`--stage=evening_study`（晚自习教室）；`--ui-test=dailyflow`（新 6 时段全流程 + 上下午抽问 + 校园→晚自习→好感+1→离开教室→凌晨→3/4）；`--ui-test=townflow`（周日城镇；周二无 town）。
- **验证（v1.3）**：`validate.py` PASS（64 脚本 / 53 JSON / UI 720×2 / 对白 3667×1）；`--ui-test=dailyflow|townflow` OK；`--story-test=2009-03-02` 21.1s OK；`--check-spawns` `total=134 blocked=0`；截图 `docs/reports/v13_{campus,evening_study,daily_slots}.png`。
- **发布（v1.3）**：Android `build/android/pojie_shijie_v1.3.apk`（v1.3(13)，42,185,534 字节，SHA-256 `db9f619942d8b071b8af1e0a94ec9e30c92d6bd835897f7548cdab79f38e623f`，arm64-v8a，v2+v3 签名，zipalign 通过）；未导出 Windows v1.3、未 push；`export_presets.cfg` 已升级 v1.3(13)。

## 移动版 v1.4 约定（2026-12-22 下午 · 非关键日全 3D 日常流程 + 存档系统修复）

- **作者反馈**：① 3 月 3 日（3/2 关键日后的第一个非关键日）起全是纯文字；② 存档系统有问题。**v1.4 起非关键日不再打开 `DailyLoopUI` 全屏文字面板**，全部走 `_daily3d_*` 3D 流程（`DailyLoopUI` 仅保留为 `slots_for_date()` / `day_intro_lines()` / `_auto_day()` 的数据/文案源；旧面板代码与旧 `_debug_daily_flow_test/_debug_town_flow_test` 保留但正常流程不调用）。
- **上学日 3D 日常**：`_enter_day` 非关键日 → `_daily3d_begin(date)`：① 家清晨（`HomeStage mode=morning`，`BED_SIDE_POINT`，目标 `obj.daily.home_morning`，走到 `HomeStage.EXIT_POS` 1m 内）→ ② 上学路途（`school_ride` 3D，`title.ride`，`day_intro_lines` 三行旁白 + `ui.daily.dad.*` 车聊 3 选项，`daily_slot_<date>_morning`）→ ③ 上午上课（`classroom phase="class_sit"`，主角坐 `(-3.3,0,1.68)` + `rig.sitting=true`，`TimeSystem.slot="morning"`，标题 `ui.daily.class`，自动 `QuizPanel` `daily_quiz_<date>` + 听讲/趴一会儿 `daily_slot_<date>_class`）→ ④ 下午上课（`TimeSystem.slot="afternoon"`，标题 `ui.daily.afternoon`，`daily_quiz_pm_<date>` + `daily_slot_<date>_afternoon_class`）→ ⑤ 放学后 1 楼 9 分区（`_daily3d_goto_after_school()` → `_daily_campus_active=true` → `_goto_school_zone("southmost","class109_front")`；`daily_slot_<date>_after_school="campus"`）→ ⑥ 晚自习 3D（`_enter_evening_study_3d()`，`_daily3d_phase="evening_study"`；离开前/后门确认 → `daily_slot_<date>_evening_study="leave"` → `_daily3d_enter_night_home()`）→ ⑦ 凌晨 2:47 家（`HomeStage mode="night"` + `_night_tint` 蓝色夜色，客厅 `LIVING_POINT`，目标 `obj.daily.night_home`；书桌 `DESK_POS` → `save_home` 存档；床 `BED_SIDE_POINT` → `daily_bed` 休息（精力+10，`late="rest"`）；浴室镜 `MIRROR_FRONT_POINT` → `daily_mirror` 潜入镜界（层数+1 上限 195、镜币+12~24、精力-8、`daily_mirror_<date>`，`late="go"`）→ `_daily3d_finish_day()` 下一天）。
- **考试日 3D**（6/29、6/30 期末；9/27 调休月考等非关键日：`TimeSystem.exam_kind(date)!=""`）：家清晨 → 路途车聊 → `_daily3d_enter_classroom("exam")`（3D 教室 + 旁白 `ui.daily.exam_fmt` + 「开始考试」选项 → IQ+2/精力-10 + 「考试结束了。」，`daily_slot_<date>_class="exam"`）→ 校园 → 晚自习 → 凌晨家。
- **周末/假日 3D**：`_daily3d_enter_weekend_home(date, morning/afternoon/evening/night)`：清晨家（客厅 `LIVING_TRIGGER_RECT` 触发选项，`_daily3d_home_armed` 初始 true）→ 自由活动家（标题 `ui.daily.free_time`；自习/陪家人/伙伴；**仅周日**额外 `town` → 临江地图 → 超市/广场/公园 3D → 出口回图 → 回家确认（父母各+1、精力-5、`daily_slot_<date>_after_school="town"`，`_daily3d_pending_line` 在晚饭场景补播 `ui.daily.after.reply_town`）；地图按返回 → 回自由活动 3D 家重新选择）→ 晚饭家（`mode=evening` 自动选项 `night_mom`）→ 夜晚活动家（`mode=night` 自动选项 `night_activity`）→ 同一夜晚家进入凌晨阶段（`_daily3d_phase="night_home"`，书桌/床/镜）。
- **选项弹窗/多语言**：`_daily3d_play_slot_choice(slot_id, prompt_lines)` 从 `DailyLoopUI.slots_for_date(date)` 取选项，构造 `DialogueUI.play_lines` 内联选项（`text`+`key`、`reply`+`reply_key`、`effect` 合并 `daily3d_pick_<date>_<slot>` 记录所选 id）；`DialogueDB.choice_text()` 支持 `ch.key`，`DialogueUI._on_choice_pressed()` 支持 `ch.reply_key`。新增 i18n：`ui.daily.free_time`、`obj.daily.{home_morning,class_quiz,exam,night_home,weekend_morning,weekend_free}`、`save.confirm_overwrite`、`ui.menu.skip_day`、`ui.title.footer`（v1.4）；UI 729×2。
- **快进**：`TopMenu` 新增「快进 / Skip」按钮（`set_mode("daily")`；`main._update_top_menu` 在 `_daily3d_active` 时切 `daily`）→ `_on_daily_skip_pressed()`：确认 `ui.daily.skip_confirm` → 循环 `daily_loop._auto_day(ds)` 到下一个关键日 → 黑屏摘要 → `_enter_day(target)`。
- **存档修复**：存档字段新增 `home_flow`（living/exit/install/sleep/night_menu）、`hall_state`（doctor/tower/exit）、`daily3d_active/daily3d_phase`、`date_text` 始终写；`_do_load_slot` 先 `busy=true`、`_free_title_screen()`、重置日常状态、按 `story_mode`（关键日重开当天 / 日常 3D 按 `daily3d_phase` 走 `_resume_daily3d`）/`home_flow`/`hall_state` 恢复并淡入；`_enter_hall_quiet(from_floor, hall_state)` 恢复对应 armed 与目标；`show_title()`/`_on_chapter_selected()` 调 `TimeSystem.reset()`；标题键盘分支检查 `_active_panel!="" or busy or title_menu==null`；`GameState.from_dict` 把 JSON float 整数值还原 int 并恢复 `in_mirror_world`；`TimeSystem.from_dict` 校验 slot；`SaveSystem.write_slot` 写 `.tmp` 再替换 + `saved_unix` 参与 `latest_slot`、`delete_slot` 返回 bool；`slot_summary` 日期回退 `story_date`；`_on_save_requested` 覆盖已有槽位弹 `save.confirm_overwrite`、`SavePanel.escape_blocked` 在确认框期间屏蔽 ESC；`--ui-test=saveflow` 覆盖第一天家/大厅/3-1 夜晚家存读档；自测会先备份/还原真实槽位（daily3dflow 槽 3 / saveflow 槽 2 / `_debug_save_test_run` 槽 1）。
- **新调试**：`--stage=daily_class|daily_ride|daily_night`；`--day=2009-03-03` 直接进 3D 日常；`--ui-test=dailyflow|daily3dflow`（3/3 全 3D 流程 + 书桌存档/回标题读取 + 3/4 + 6/29 考试日 + 快进 7/1）、`townflow|town3dflow`（3/15 周日 3D + 临江 + 回家 + 3/10 无 town）、`saveflow`；`--story-test` 非关键日仍自动跳过（`_auto_finish_daily_day`）。
- **验证（v1.4）**：`pipeline.py check` PASS（validate：64 脚本 / 53 JSON / UI 729×2 / 对白 3667×1）；`--ui-test=titleflow|hubflow|zoneflow|dailyflow|townflow|saveflow` OK；`--locale=en --ui-test=daily3dflow` OK；`--story-test=vol1` 75.4s `STORY_TEST OK stop_date=2009-05-01`；`--flow` 88.2s `FLOW_OK stage=story`；截图 `docs/reports/v14_daily_{home,ride,class,night}.png`；`tools/check_story_data.py` 补 `school_ride` 与 classroom `seat_sit/xia_zhi_seat/zhou_seat`。
- **发布（v1.4）**：Android `build/android/pojie_shijie_v1.4.apk`（v1.4(14)，42,218,302 字节，SHA-256 `4af2d024d836fc3407520ddd438bd67b21a92ad7b6bbd0e6312900427ad1a35d`，arm64-v8a，screenOrientation=11，v2+v3 签名，zipalign 通过）；未导出 Windows v1.4、未 push；`export_presets.cfg` 已升级 v1.4(14)。


## 移动版 v1.5 约定（2026-12-22 下午 · 凌晨选项/家内潜行 + 学校游走 NPC/门牌上移 + 魔术社团出门 + 每日变化）

- **凌晨 2:47 选项（非关键日 3D 日常）**：`_daily3d_enter_night_home` / 周末 `_daily3d_weekend_night_choice` 进入 `night_home` 后调用 `_daily3d_night_choice()`：旁白 + 两个选项 `go`「去打怪（潜入镜界）」/ `rest`「老老实实睡觉」；选择写入 `daily_slot_<date>_late`。选 `rest` → 精力+10 + 回复旁白 → 下一天；选 `go` → `_daily3d_start_night_stealth()`（`StealthGame.start(player, stealth_hud, false)` + `_spawn_night_patrols()`）。
- **家内潜行**（`scripts/systems/stealth_patrol.gd` 新 `StealthPatrol`）：2 个巡逻父母（林岳/苏晴 GLB，路线分别在客厅南侧环线 / 餐桌—走廊环线），带地面视野扇形（2.1m / 46° 半角），盯住 0.45s 或贴近 0.8m → `stealth.add_alert(1)` + toast `ui.daily.night.spotted`（冷却 2s）；警觉 2–5 格随机（`StealthGame.start`）。摸到 `HomeStage.MIRROR_FRONT_POINT`（<0.95m）→ `_daily3d_on_mirror_reached()`（层数+1 上限 195、镜币+12~24、精力-8、`daily_mirror_<date>` → 下一天）；警觉满格 → `_on_stealth_caught` 日常分支（`p_stealth_caught` → 强制睡觉 → 下一天）。`night_home` 中 `_near_action_key()` 返回空（不再直接点床/镜）；`obj.daily.night_home` 文案改为「今晚去镜界打怪，还是老老实实睡觉？」。**调试**：`--stage=daily_stealth`（直接进 3/3 潜行，巡逻 `detect_grace=30` 方便截图）；`--ui-test=nighttest`（选项→go→巡逻发现+1→摸镜→3/4；再测被抓→3/5）。
- **学校 1 楼游走 NPC**（`SchoolZoneStage.ROAMERS` + `_setup_runtime()`，`WandererNpc.talkable/talk_npc`）：每区 1–2 个，`add_wanderer` 注册进 `player.dynamic_blockers`（有碰撞），每帧同步 `npcs` 里的 `pos`；玩家靠近 2m 停下并面向玩家可对话；**office 区为两位老师（周老师/何老师）**，其余为学生（陈昊/周凯/吴磊/许知微/苏小雅/刘强/沈北/阿哲/何乐）。站在学校分区门前时门优先于游走 NPC（`_update_near_npc` 的 `door_now`）。`data/npc_dialogues/` 新增 11 个 NPC（共 24 个），新字段 `pools`（`NpcDialogueDB.resolve` 按 `hash(id+"|"+date)` 每日轮换）；`tools/build_npc_dialogues.py` 生成 `pools` + `npc_en.json`。`--ui-test=schooltest` 自检。
- **门牌上移**：`SchoolZoneStage.LABEL_Y=3.12`（原 2.48 卡墙），9 张 `scenes/maps/school_1f_*.tscn` 用 `tools/bake_school_zones.gd` 重新烘焙（只烘 9 张；不要用 `bake_maps.gd`）。
- **魔术社团教室**：出门 bug 根因 `walk_bounds` 最大 z=2.12 而判定 `z>2.12`；现 `ClubroomStage.WALK_BOUNDS=Rect2(-3.25,-2.2,6.5,4.7)`（`bind_baked()` 强制覆盖），`EXIT_Z=2.05`、`EXIT_HALF_X=0.95`。探索模式（`_club_explore`）南门 → `_goto_school_zone("clubs","from_magic")`；靠近镜子 → 一次性旁白 `ui.school.mirror_toast` + HUD 提示 `ui.school.mirror_hint`（不吸入）。第一章剧情模式（`_club_story`）碰镜仍吸入；未碰镜可南门回社团部门走廊（`_on_clubroom_story_exit()`，门已开）。
- **每日变化**（`scripts/systems/daily_variation.gd` + `scripts/ui/weather_overlay.gd`，仅非关键日 3D）：按日期哈希确定性生成天气（晴/多云/小雨/微风；叠加层挂在 CanvasLayer 5，室外场景画雨丝/飘叶；标题卡副标题 `时间 · 天气`）；家清晨/路途/上午/下午/校园/晚自习/周末各 4–6 个轮换事件（每天效果只结算一次 `daily_var_<phase>_<date>`）；上学日清晨车聊 + 周末自由活动各追加 1 个每日特殊选项（`DailyVariation.school_morning_extra/weekend_extra` 接入 `DailyLoopUI._build_slots`）；晚自习夏栀/顾清岚/周航按日期轮换 4 组闲聊（`_talk_to` 用 `DailyVariation.evening_lines`，旧 `evening_xia/gu/zhou` 保留）。
- **i18n**：`ui.var.*` / `weather.*` / `ui.daily.night.*` / `obj.daily.night_home` / `ui.school.mirror_*` / `char.npc_school_*.name` / `char.npc_teacher_*.name` 全部加入 `tools/i18n_src/ui_additions.json` 并 `merge_i18n.py`（zh/en 各 833 key）。
- **验证（v1.5）**：`pipeline.py check` PASS（validate：64 脚本 / 64 JSON / UI 833×2 / 对白 3667×1）；`--ui-test=nighttest|schooltest|daily3dflow|town3dflow|zoneflow|titleflow|hubflow|saveflow|npctest|stealthtest` OK；`--check-spawns` `total=134 blocked=0`；`--flow` 79.0s `FLOW_OK stage=story`；截图 `docs/reports/v15_{school_doors,school_office,night_choice,night_stealth}.png`。
- **发布（v1.5）**：Android `build/android/pojie_shijie_v1.5.apk`（42,273,105 字节，v1.5(15)，SHA-256 `75a314adf53055c61348cb6d207223d63e1d7d929394212cbc31660d39578a8a`，arm64-v8a，screenOrientation=11，v2+v3 签名，zipalign 通过）；`export_presets.cfg` 已升级 v1.5(15)；未导出 Windows、未 push。

## 移动版 v1.6 约定（2026-12-22 · 镜界 200 层地牢 + 新怪物 + 3/3 凌晨真正打怪）

- **作者反馈**：① 完善镜界 200 层迷宫，参考元气骑士地牢布局，每层至少两个出口 + 通往下一层入口，地图与怪物多样化；② 3/3 凌晨进镜界直接跳到第二天，没有打怪/刷怪过程。**已实现**：新增 `scenes/maps/mirror_dungeon.tscn` + `MirrorDungeonStage`（`scripts/stages/mirror_dungeon_stage.gd`）+ `data/mirror_floors.json`（200 层确定性布局，`tools/gen_mirror_floors.py`、`tools/check_mirror_floors.py`）。
- **地牢设计（元气骑士式）**：5×5 逻辑格、入口固定 `(2,2)`、每层 6–9 房（树 + 0–2 环路）、10 个主题分段（每 20 层）、40 个 Boss 层（每 5 层 `shard_guardian`，第 200 层 `reflection_linzhou`）；每层必有 **返回镜门（入口，出口 1）+ 镜界裂隙（裂隙密室，出口 2：拿宝物离开/直通下一层）+ 下一层镜梯（出口房）**；房间类型 `entrance/combat/elite/treasure/shop/rest/exit/boss/rift`；战斗房 2–5 只怪且至少 2 种混编。数据文档 `docs/design/2026-12-22-镜界200层地牢设计.md`。
- **3D 拼装**：`ROOM_HALF_W=6.5 / ROOM_HALF_H=4.5 / SPACING_X=20 / SPACING_Z=15 / WALL_T=0.4 / WALL_H=1.35 / CORRIDOR_HALF=1.4`；房间四壁留 2.8m 门洞 + 走廊连相邻房；墙顶深色压顶 + 细霓虹灯带；相机 `cam_offset=(0,13.8,6.9)`、`cam_look_offset=(0,0.55,-0.45)`；10 套主题配色 `_style_for()`；传送门/宝箱/商店/镜泉/裂隙/Boss 点均为 3D 节点 + Label3D 门牌；`_process` 浮空碎镜动画。**不要烘焙**这场景（运行期按层生成）。
- **战斗与逐房流程（`main.gd` `_dungeon_*`）**：`_enter_mirror_dungeon(floor_no, context)`（context `daily|hall|story|debug|test`）→ `ActionCombat.set_difficulty`（HP 1+0.024×(n−1) 上限 3.2×、atk 1+0.011×(n−1) 上限 2.2×、speed 1+0.002×(n−1) 上限 1.3×）+ 顾清岚/夏栀队友；进入战斗/精英/Boss 房 → `_dungeon_start_room_combat` 按 `monsters` 刷怪（Boss 房 `spawn_boss`），`player.bounds = combat.bounds = room_combat_rect`（清怪前锁在房内）；`battle_cleared` → `_on_dungeon_room_cleared` 发镜币（8+n/2+depth×2；精英+20；Boss+60）、恢复全身位/队友、Boss 解锁镜梯灯光；战败 `_on_dungeon_player_died` 回满重开当前房；宝箱房自动开（镜币+绷带×1）；商店 30 镜币买绷带；镜泉回满 HP；裂隙三选（拿宝物离开/直通下一层/先不碰）；返回镜门 confirm；下一层镜梯（Boss 层未清守卫 toast 封印）；`ActionHUD.set_prompt` 持续显示目标（`dungeon.obj.*` / `obj.daily.night_dungeon_fmt`）。
- **3/3 凌晨接入**：`_daily3d_on_mirror_reached()` 不再直接 `_daily3d_finish_day()`；摸镜后黑屏 `stealth.success` + `ui.daily.night.mirror_found_fmt` → `await _enter_mirror_dungeon(min(200, mirror_floor+1), "daily")`；清房/事件/找出口（下一层镜梯/返回镜门/裂隙）后才 `_finish_dungeon_daily` 黑屏「天快亮了……」→ `_daily3d_finish_day()` → 次日清晨；3/2 关键日 `flow_vol1.json` 的 `c2_01_late_night` 加 `"dungeon_after": true`（`StoryDirector._run_step` 在 stealth 后 `await main._run_story_dungeon()` 进第 2 层地牢再 `finish_day`）。
- **大厅镜界阶梯**：`_on_hall_tower_enter` 改为 `_enter_mirror_dungeon(clampi(GameState.mirror_floor,1,200), "hall")`（可连续爬塔，返回镜门 `_enter_hall_quiet(true)` 回大厅）；返地灵 `_on_return_hub_requested` 在副本内走退出/结算逻辑。
- **新怪物（`scripts/systems/action_combat.gd` + `tools/gen_monster_ext_glb.py`）**：新增 8 种纯 Python 低模 GLB（`assets/models/monsters/{mirror_wisp,glass_spider,echo_bat,reflect_mage,shard_knight,mirror_priest,mimic_chest,crystal_golem}.glb`）与配置：镜灵（快速群怪）、镜蛛（远突进）、回音蝠（远程 kite）、映法师（三连扇形弹 kite）、镜甲骑士（armor 0.82）、镜祷者（召唤镜灵 max2/总3）、伪镜匣（ambush 睡眠，近身/受击醒）、镜晶巨像（armor 0.70 重甲，overhead_name）；通用字段 `armor/kite/kite_min/kite_max/bolt_count/bolt_spread/bolt_speed/summon_kind/summon_max/summon_cd/summon_total/ambush/ambush_dist`；公开接口 `set_difficulty / set_bounds / heal_player / snap_teammates_near / get_alive_count`；旧 4 怪 + 2 Boss 行为与默认 1.0 倍率不变。层数池：1–10 基础池；11–25 +回音蝠/伪镜匣；26–50 +映法师/镜甲骑士；51+ +镜祷者/镜晶巨像。
- **i18n**：新增 78 key（10 主题 `dungeon.theme.*`、8 怪物 `mon.*.name`、地牢 UI/目标/提示/选项 `dungeon.*`、`obj.daily.night_dungeon_fmt`、`ui.daily.night.mirror_found_fmt`），zh/en 各 911 key（`tools/i18n_src/ui_additions.json` + `merge_i18n.py`）。**新增文案必须中英同步**。
- **调试/测试**：`--stage=dungeon`（默认第 3 层）/`--stage=dungeon_<N>`（如 `dungeon_15` Boss 层）；`--ui-test=dungeonflow`（校验 200 层数据 + 自动打通第 15 层 Boss 层，输出 `UI_TEST dungeonflow OK`）；`--ui-test=nighttest`（3/3 潜行→地牢→3/4）；`--story-test=2009-03-02`（3/2 全天含地牢）；`--flow`（大厅→地牢第 1 层，~91s）；自动回归标志 `_dungeon_auto_enabled()`（`_auto_combat/_auto_story/_debug_flow/dialogue.auto_play`）→ `_dungeon_auto_step` 逐房清怪→镜梯；`_finish_dungeon_*` 在 `combat.stop()` 前等 0.36s（避免击杀 tween 回调捕获已释放节点）；`ActionHUD` 提示条移到 (400,86,840×50) 避免压到左侧队伍血条。
- **发布（v1.6）**：Android `build/android/pojie_shijie_v1.6.apk`（42,443,293 字节 / 约 40.5MB，v1.6(16)，SHA-256 `fcd201e2d461c9d070f6e024b3b0bd0ed9fbf85ba9f45a0939f870cbfeddf40f`，arm64-v8a，screenOrientation=11，v2+v3 签名，zipalign 通过）；Windows `build/windows/pojie_shijie_v1.6_windows_x64.zip`（48,730,798 字节，SHA-256 `7ee0e3c9…c6ad`，内含 `pojie_shijie_v1.6.exe` 124,966,760 字节，冒烟退出码 0）；`export_presets.cfg` 已升级 v1.6(16)。**已 push GitHub 并发布测试版**：`origin/v1.0-preview` 已推送到发布提交；GitHub Pre-release **`v1.6-beta`** https://github.com/SkipTopic/pojie-shijie/releases/tag/v1.6-beta （附件 APK + Windows zip；`origin/main` 仍 `db908c3` 不动）；记录见 `docs/handoff/2026-12-22-step36-v1.6-release-beta.md`。
- **验证（v1.6）**：`pipeline.py check` PASS（validate：68 脚本 / 65 JSON / UI 911×2 / 对白 3667×1）；`tools/check_mirror_floors.py` ALL OK（200 层/10 主题/40 Boss 层/12 种怪）；`--ui-test=dungeonflow` OK（zh 与 `--locale=en`）；`--ui-test=nighttest` OK；`--story-test=2009-03-02` 57.6s OK；`--flow` 91.3s `FLOW_OK stage=story`；`--check-spawns` `total=134 blocked=0`；截图 `docs/reports/v16_dungeon_3.png`、`v16_dungeon_15_combat.png`。

## 当前进度（2026-12-22 · v1.6）
- 移动版 v1.6 已交付：镜界 200 层元气骑士式地牢（`mirror_dungeon` + `data/mirror_floors.json`，每层 6–9 房/10 主题/40 Boss 层/3 传送点）、12 种普通怪 + 2 Boss（8 个新低模 GLB + 新行为）、3/3 起凌晨摸镜真正进地牢打怪清房找出口后才到第二天、3/2 关键日凌晨也接第 2 层地牢、大厅镜界阶梯可连续爬塔；APK `build/android/pojie_shijie_v1.6.apk` 已导出校验；文档 `docs/design/2026-12-22-镜界200层地牢设计.md`、`docs/design/游戏完整流程.md`、`交接文档.md`、`docs/handoff/2026-12-22-step35-v1.6-mirror-dungeon.md`。
- 下一步：作者真机验收 v1.6（重点：3/3 凌晨选去打怪→潜行摸镜→地牢清房/打怪/开箱→镜梯/返回→3/4；大厅镜界阶梯连续爬塔；第 5/10/15… 层 Boss；新怪物表现；第 200 层倒影 Boss 可用 `--stage=dungeon_200` 调试）；等作者新反馈。v1.6 已 push 到 `origin/v1.0-preview` 并发布 Pre-release `v1.6-beta`（2026-12-22 下午，作者指令）。

## 移动版 v1.7 约定（2026-12-22 · 日常凌晨先镜中大厅 + 队伍编成 + 明文可读存档）

- **作者反馈**：① 3/3 及以后凌晨 2 点进入镜界直接进迷宫，要求像《女神异闻录 3》先进入大厅（可**选择队友**、有**保存点**、还有各种东西），再从大厅进入迷宫，必须全部修复；② 检查存档功能并**明文保存**（不要任何加密；JSON 要像 Unity `JsonUtility.ToJson(obj, true)` 一样方便观看）。
- **日常凌晨流程（v1.7）**：`_daily3d_on_mirror_reached()` 摸镜后 → `_enter_daily_hall(nf, false)`（先镜中大厅，`_hall_daily_active=true`、`_daily3d_phase="night_hall"`、`_hall_daily_floor = nf = min(200, maxi(1,mirror_floor)+1)`；不提前改 `mirror_floor`）→ 大厅整备（存档点 `SAVE_POS` / 商店 `SHOP_POS` / 队伍编成 `PARTY_POS` / 西北角镜界阶梯 `TOWER_POS` / 南侧入口镜门 `EXIT_POS`；出生 `(0,0,3.2)` 防一进大厅触发离开）→ 走到镜界阶梯 `_on_hall_tower_enter()` → `_enter_mirror_dungeon(_hall_daily_floor, "daily")` → 地牢内走下一层镜梯可继续爬塔；走返回镜门/裂隙拿奖励/返地灵 → `_leave_dungeon_to_hall()` 回**日常大厅**（`_hall_daily_floor = mirror_floor`，可继续存档/整备/再进塔）；只有走到大厅南侧入口镜门 `_on_hall_exit_confirm()` 确认 `ui.daily.night.hall_exit_confirm` → `_daily3d_finish_day()` 才结束今晚进入第二天。自动回归模式走完镜梯后自动回大厅。大厅/地牢阶段右上角不显示「快进」。
- **队伍编成**：`GameState.PARTY_CANDIDATES=["gu_qinglan","xia_zhi","zhou_hang"]`、`PARTY_DEFAULT=["gu_qinglan","xia_zhi"]`、`party_ids` 入存档；方法 `party_ids_effective()` / `set_party(ids)`（最多 2 人）。`PartyPanel`（`scripts/ui/party_panel.gd`，layer 38）由大厅队伍编成终端打开（`_near_action_key="party_hall"` → `_open_party_panel()`）。镜界战斗统一 `start_battle(_party_ids())`（`_setup_dungeon_combat` / `_dungeon_start_room_combat` / `_setup_floor1_combat`）；`ActionCombat.spawn_party()` 用 `GameState.char_model_path(id)` 映射模型（周航→`student_c.glb`）。剧情 flow 里的 `teammates` 字段保持不变。
- **MirrorHallStage 运行期终端**：`_setup_runtime()` 调 `_build_save_terminal()` / `_build_shop_terminal()` / `_build_party_terminal()`（内部 `_build_terminal(node_name,pos,label_key,glow)`，节点名 `SaveTerminal/ShopTerminal/PartyTerminal`）；**不改烘焙场景**（`mirror_hall.tscn` 无需重烘）。
- **明文可读存档**：`SaveSystem` 存 `user://save_N.json`，`PRETTY_INDENT="  "`，`write_slot` 写 `JSON.stringify(d, "  ") + "\n"`（UTF-8 明文、缩进、换行；无任何加密/二进制）。存档新增字段：`GameState.party_ids`、`hall_daily_active`、`hall_daily_floor`；日常大厅存档写 `daily3d_phase="night_hall"`，读档 `_resume_daily3d` 的 `night_hall` → `_enter_daily_hall` 回大厅；`_save_place_key()` 在 `STAGE_HALL` 返回 `save.place.hall`。修复旧存档 bug：读档到 3/1 夜晚家 `home_flow="sleep"` 时出生在 `HomeStage.LIVING_POINT`（原 `BED_SIDE_POINT` 会立刻再触发睡觉）。
- **i18n**：新增 11 key：`ui.party.{title,prompt,hint,on,off,max_msg,min_msg,current_fmt}`、`obj.hall.daily_tower_fmt`、`ui.daily.night.mirror_hall_fmt`、`ui.daily.night.hall_exit_confirm`；更新 `dungeon.portal.return_confirm_daily`；UI key 922×2。
- **调试**：`--stage=daily_hall` / `--stage=daily_party`；`--ui-test=saveflow`（新增日常大厅段：存档/队伍终端、明文缩进断言、队伍入档、读档回大厅）；`--ui-test=nighttest`（摸镜→先大厅→选队友夏栀+周航→镜界阶梯→自动地牢→回大厅→入口镜门→3/4 + 被抓→3/5）。
- **验证（v1.7）**：`pipeline.py check` 脚本/数据/i18n 通过（64 脚本 / 65 JSON / UI 922×2 / 对白 3667×1）；size FAIL 仅因 build/ 历史 1071.6MB 超过 1GB（未删 build/）；`--ui-test=saveflow` zh_CN/en OK；`--ui-test=nighttest` OK；`--ui-test=daily3dflow` OK；截图 `docs/reports/v17_daily_hall.png`、`docs/reports/v17_daily_party.png`；`--locale=en` 测试后已把 `settings.cfg` locale 复位 `zh_CN`。未导出 APK/Windows、未 push。

## 当前进度（2026-12-22 · v1.7）
- 移动版 v1.7：日常凌晨摸镜后先进入镜中大厅（存档点/商店/队伍编成/镜界阶梯/入口镜门），再从镜界阶梯进地牢；返回大厅可继续整备/存读档；存档为明文 2 空格缩进 UTF-8 JSON；修复读档「等待睡觉」立刻触发睡觉。交接 `docs/handoff/2026-12-22-step37-v1.7-daily-hall-save-plaintext.md`；流程 `docs/design/游戏完整流程.md`。
- **Android APK v1.7 已导出校验**：`build/android/pojie_shijie_v1.7.apk`（v1.7(17)，42,455,744 字节 / 约 40.5MB，SHA-256 `1bf2420872e4fa6725c658f4880ba9783f37cb021b8bca4fe67b98e94397efbc`，arm64-v8a，screenOrientation=11，v2+v3 debug 签名，zipalign 通过）；`export_presets.cfg` 已升级 v1.7(17) 且 Android `export_path` 指向 `build/android/pojie_shijie_v1.7.apk`；验收说明 `README-手机版验收.md` 已更新。**未 push、未发 GitHub Release、未导出 Windows**（等作者验收/指令）。
- **v1.7.1（已按作者要求删除）**：曾尝试把 Android 存档改到外部 `Android/data` 目录；作者改为要求直接做导出/导入存档，v1.8 已回退到 `user://` 并删除 v1.7.1 APK 与相关版本号（`export_presets.cfg` 直接升到 v1.8(19)）。

## 移动版 v1.8 约定（2026-12-22 · 删除 v1.7.1 + 存档导出/导入与版本兼容 + 大厅取消修复 + 花园小猫存档点）

- **作者反馈**：① 删除 v1.7.1（不要改 Android/data 存档路径），直接做**导出存档 / 导入存档**，用于防 bug/物品丢失；存档与游戏带对应版本号，**高版本兼容低版本、低版本不兼容高版本**；② 日常大厅「结束今晚的探索，从入口镜门回到现实睡觉」确认框的**取消按钮按不下去**；③ 学校**中间花园**加一个存档点：是一只**小猫**，和小猫交互时小猫先「喵」，然后弹出存档菜单。
- **存档版本（`SaveSystem`）**：`VERSION=2`（v1.7 及以前为 1）、`MIN_READABLE_VERSION=1`、`EXPORT_FORMAT="pojie_save_export"`、`EXPORT_FORMAT_VERSION=1`、`game_version()` 读 `ProjectSettings application/config/version`（`project.godot` 设 `config/version="1.8"`）。`write_slot` 写 `version=2`、`game_version=1.8`、明文 2 空格缩进 JSON（`user://save_N.json`）。`check_save_data(d)` 检查 `version` 与 `game_version`：旧版（version=1、无 game_version）兼容可读；`version > VERSION` → `save.err_newer_version`，`game_version` 高于当前（`version_compare` 支持 1.10 这类）→ `save.err_newer_game`，结构缺 `game`/`time` → `save.err_corrupt`。`read_slot` 返回原始字典；`slot_summary` 增加 `compatible/error/error_args/save_version/game_version`；`latest_slot` 跳过不兼容存档；`main._on_load_requested` / `_do_load_slot` 先校验兼容再加载。
- **导出/导入（`SavePanel` + `SaveSystem`）**：每张槽位卡新增「导出」按钮（空槽禁用）→ `main._on_export_slot_requested(slot)`：`SaveSystem.build_export_text(slot)` 生成含 `format/export_format_version/save_version/game_version/exported_by/exported_at/data` 的明文 JSON，`DisplayServer.clipboard_set(text)` 复制到剪贴板并提示 `save.export_ok_fmt`；底部「导入」按钮打开导入页（`TextEdit` + 「从剪贴板粘贴」+ 三个「导入到槽位 N」+ 返回），`main._on_import_save_requested(slot,text)` → `SaveSystem.import_text_to_slot`（`parse_export_text` 同时支持导出包装与直接粘贴原始 save_N.json；不合法/损坏/版本过高拒绝并提示；成功后写当前版本并回到槽位列表提示 `save.import_ok_fmt`）。存档面板可从存档点（大厅终端 / 家里书桌 / 花园小猫）和标题「读取」打开，所以标题界面也能导入/导出。i18n 新增 18 key（`save.export/import/import_title/import_hint/import_paste/import_to_fmt/import_ok_fmt/export_ok_fmt/err_*`、`save.cat_label/cat_prompt`、`ui.school.cat_meow`），UI key 940×2。
- **大厅离开确认取消修复**：新增 `main._hall_exit_need_leave`；`_on_hall_exit_confirm()` 选取消（`no`）时置 true 并解锁，`_check_triggers` STAGE_HALL 在 `_hall_exit_need_leave` 为真且玩家距 `MirrorHallStage.EXIT_POS` ≤2.0m 时不重弹，走远 >2.0m 清除后才允许再次触发（解决了取消后仍在镜门触发圈内、下一帧立刻重弹看起来像取消按不下去）。`_clear_world` 复位该标记。
- **中间花园小猫存档点**：`SchoolZoneStage.CAT_SAVE_POS=(2.1,0,2.5)` / `CAT_SAVE_DIST=1.55`；`_setup_runtime()` 对 `zone=="garden"` 调 `_build_cat_save_point()`（运行期生成 `CatSavePoint`：小橘猫 + 垫子 + `CatLabel`「小猫 · 存档点」+ `MeowBubble`「喵～」隐藏；追加小障碍矩形；`no_depth_test=true` 防遮挡；不烘焙场景）；`show_cat_meow(bool)` 显示/隐藏气泡并做缩放 tween。`main._near_action_key()` 在 `STAGE_SCHOOL_ZONE` 且 `zone=="garden"` 距猫 <`CAT_SAVE_DIST` 返回 `save_cat`；`_update_near_npc` 提示 `save.cat_prompt`；`_on_interact_pressed` → `_on_cat_save_interact()`：锁定玩家 → 显示喵气泡 0.55s → 收起 → `_open_save_panel(true)`（`_open_save_panel` 改为可传 `already_locked`）。
- **调试/测试**：`--stage=save_import` 打开导入页截图；`--stage=zone_garden --tab=center` 看花园小猫；`--ui-test=saveflow` 增补导出/导入纯逻辑与版本拒绝/旧版兼容/实际导入/面板接线；`--ui-test=nighttest` 增补镜门取消→不重弹→走远回来→确认离开；`--ui-test=schooltest` 增补花园 `CatSavePoint`/靠近 `save_cat`/喵气泡/存档面板。
- **验证（v1.8）**：`validate.py` 脚本/数据/i18n 通过（69 脚本 / 65 JSON / UI 940×2 / 对白 3667×1；size 因 build/ 历史 1112.4MB 超限 FAIL，未删旧 build 包）；`--ui-test=saveflow|nighttest|schooltest` OK；截图 `docs/reports/v18_garden_cat.png`、`v18_save_export.png`、`v18_save_import.png`；Android APK `build/android/pojie_shijie_v1.8.apk`（v1.8(19)，42,472,128 字节，SHA-256 `97b3bc7e84d3e25ee70c1d0ef9dc979da5428076d1e579c7064dea7652bf257e`，aapt2/apksigner/zipalign 通过）；v1.7.1 APK 已删除；未 push、未导出 Windows。

## 当前进度（2026-12-22 · v1.8）
- 移动版 v1.8：删除 v1.7.1（存档回到 `user://`）；存档面板新增「导出」（复制带版本号明文 JSON 到剪贴板）与「导入」（剪贴板/粘贴文本 → 槽位 1/2/3，校验版本与结构；高版本兼容低版本、低版本拒绝高版本，`version=2`/`game_version=1.8`）；修复镜中大厅入口镜门离开确认框取消后立即重弹；学校中间花园新增小猫存档点（交互先「喵～」再弹存档菜单）。APK `build/android/pojie_shijie_v1.8.apk` 已打包校验；交接 `docs/handoff/2026-12-22-step39-v1.8-export-import-cat-save.md`；流程 `docs/design/游戏完整流程.md`；待作者真机验收。
