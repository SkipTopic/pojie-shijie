# 步骤 9 · 章节选择 + 教室「上课→下课→认识同学」流程 + 星标指引 + 重复对话确认（2026-12-19）

> 对应作者 15:22 反馈：
> ① 引导不好，一玩就卡住 → **开始界面加章节/关卡选择**（序章 / 第一天 / 第一章 / 第二章 任意一处开始）；
> ② 上课时间让主角在教室里走来走去自我介绍「不神经病吗」→ 改为 **老师介绍新同学 → 让林昼回座位坐下 → 上课（数学）→ 下课铃响 → 陈立离开 → 同学起身走动 → 这时再主动去找同学认识**；
> ③ 找不到目标同学 → **目标同学头顶悬浮金色五角星标记**（聊过后消失）；
> ④ 已聊过的人要记录 → 目标栏显示「已认识：…」；**重复对话先弹确认框**「已经和 XX 聊过了，确定还要继续对话吗？」→「算了」不再进入对话、「再聊一次」才继续。

## 1. 新增/修改文件

| 文件 | 改动 |
|---|---|
| `scripts/ui/confirm_dialog.gd`（新） | `ConfirmDialog`（CanvasLayer 36）：`await confirm.ask(text, yes_text, no_text) -> bool`；半透明遮罩 + 居中面板 + 「再聊一次 / 算了」按钮；键盘 Y/Enter=确定、N/Esc=取消 |
| `scripts/stages/classroom_stage.gd` | 新增 `phase`（`"class"`＝第一天上课中只放讲台上的陈立；`"normal"`＝第二/三天按 `npc_filter`）；`start_break()`（陈立离开并移出 `npcs`、一半坐姿同学隐藏、过道加入 6 名游走学生 `break_a..f`、加入三位可对话同学并加星标、游走者用 `avoid` 避开站着的同学）；`add_npc_marker / clear_npc_marker / has_npc_marker`（金色五角星：`SurfaceTool` 三角扇星形网格 + 深色描边星，pivot 倾斜 -64° 面向固定俯视相机，上下浮动 + 自转）；`_process` 驱动星标动画；`npc_filter` 模式（第二/三天/调试）也给可对话 NPC 加星标 |
| `scripts/systems/wanderer_npc.gd` | 新增 `avoid: Array`（额外避让的静止节点：站着的可对话 NPC），`_near_other` 里距离 <0.85m 则绕开/换目标 |
| `scripts/boot/main.gd` | ① 标题画面重写为**章节选择**（4 个按钮：序章 / 第一天 / 第一章 / 第二章；`_on_chapter_selected(idx)`：淡出→`GameState.reset()`→按章进入 `_enter_lab_corridor(false)` / `_enter_home_day1()` / `_day2_morning()` / `_day3_morning()`；键盘 1–4 或空格=序章）；② `_goto_school(1)` 新流程（见 §2）；③ `_bind_wanderers()`（把下课后新增的游走者注册进 `player.dynamic_blockers` 并设 `player`）；④ `_talk_to` 重复对话确认；⑤ `_after_talk` 清星标 + 目标栏显示「已认识：…」；⑥ `SCHOOL_DAY1 = [xia_zhi, gu_qinglan, zhou_hang]`；⑦ `_dialogue_for_npc` 第一天 `zhou_hang → school_zhouhang`（不再有 `chen_li`）；⑧ `_debug_enter_school` 第一天直接进入「下课后」状态；⑨ 新调试参数 `--chapter=N`、`--repeat-test`、`--confirm-shot`；`--flow` 第一天教室等待超时 30→90s |
| `data/characters.json` | 新增 `zhou_hang`（周航，高二（2）班数学课代表，模型复用 `student_c.glb`，22 角色）；夏栀 title 改为「高二（2）班」 |
| `data/dialogues/chapter0.json` | `class_intro` 改写（陈立介绍转学生→让林昼去靠窗第三排坐下，**删除让林昼上台自我介绍的选项**）；新增 `class_lesson`（第一节数学：上课）、`class_break`（下课：陈立离开、教室热闹、夏栀招呼并点名三位同学）；`school_xiazhi` / `school_guqinglan` 改写为下课后认识同学；`school_chenli` 替换为 `school_zhouhang`（数学课代表发作业本）；`school_end` 不变 |
| `export_presets.cfg` | `version/name=0.4`、`version/code=4`、`export_path=build/android/pojie_shijie_v0.4.apk` |

## 2. 第一天教室新流程（`_goto_school(1)`）

1. 黑屏过场进入教室（`phase="class"`，只有讲台上的陈立；玩家在讲台前就位）→ 标题卡「第一天 · 临江二中 / 高二（2）班 · 早读前」。
2. `class_intro`：陈立向全班介绍转学生林昼 →「你的座位在靠窗第三排，课本在桌斗里。去坐下吧。」→ 林昼心声「本来还准备了一段自我介绍。看来是用不上了。」
3. `_goto_class_seat()` 黑屏挪到 `SEAT_POINT` → 标题卡「第一节 · 数学 / 上课铃响了」→ `class_lesson`（上课对白，玩家锁定，不能在教室乱走）。
4. 黑屏：`……` → `下课铃响了。`
5. `st.start_break()` + `_bind_wanderers()`：陈立离开教室（隐藏并移出 `npcs`）；一半坐姿同学起身空出座位；过道出现 6 名走动的同学（不可对话、有碰撞、会避开玩家和站着的同学）；出现三位可对话同学并顶星标：夏栀（东过道中段）、顾清岚（东过道后段）、周航（靠窗前排）。
6. 淡入 → `class_break`：教室炸开锅、夏栀凑过来招呼、点出三位同学 → 目标「去认识一下班里的同学（0/3）」→ 解锁自由行动。
7. 与任一同学对话：星标消失、目标更新为「去认识一下班里的同学（1/3）　已认识：夏栀」。
8. 3/3 后目标「都认识过了。从教室前门离开，放学回家」→ 走到前门 `DOOR_POINT` → `school_end` → 第二天。

第二天/第三天：进入教室直接可对话（`npc_filter` 对应 `SCHOOL_DAY2/3`），同样带星标与重复对话确认，离校条件不变。

## 3. 重复对话确认

- `GameState.talk_count` 即「档案」：`talked(id)` 为真时再按「对话」→ `ConfirmDialog.ask("已经和夏栀聊过了，\n确定还要继续对话吗？")`。
- 「算了」→ 关闭弹窗、`_unlock_player()`、不进入对白、计数不变；「再聊一次」→ 正常播对白，`add_talk` 计数 +1。
- 弹窗打开时 `busy=true`（摇杆隐藏、触屏「对话」兜底与 E 键均被 `busy` 拦截）。

## 4. 调试参数（新增）

- `--chapter=N`（0=序章 1=第一天 2=第一章 3=第二章）：模拟在标题画面点击第 N 个章节按钮。
- `--stage=school --repeat-test`：重复对话自测（第一次对话 → 第二次弹框选「算了」→ 第三次弹框选「再聊一次」），输出 `REPEAT ...` 行。
- `--stage=school --confirm-shot --frames=N --shot=…`：只弹确认框用于截图。

## 5. 验证

- `python tools/validate.py` → **PASS**（24 脚本、7 JSON、22 角色、冒烟 OK）。
- `--stage=school --repeat-test` → `REPEAT first talk_count=1 marker_left=false` / `REPEAT second confirm_open=true` / `REPEAT cancel busy=false dialogue_active=false talk_count=1` / `REPEAT third confirm_open=true` / `REPEAT yes talk_count=2 dialogue_active=false confirm_open=false`。
- `--chapter=1/2/3` 分别进入第一天清晨（仰卧床上）、第二天清晨、第三天清晨，无错误输出。
- `--flow` → 见交付记录（`FLOW_OK stage=end`）。
- 截图：`docs/reports/w_title.png`（章节选择）、`w_classroom_break.png`（下课后：三颗金色五角星 + 走动的同学 + 陈立已离开）、`w_confirm.png`（重复对话确认框）、`w_ch1/2/3.png`（三个章节入口）。

## 6. 踩过的坑

1. `WandererNpc.others` 被赋值为 `StageBase.wanderers`（`Array[WandererNpc]` 强类型数组），往里 `append` 静态 NPC 的 `CharacterRig` 会报 `Attempted to push_back an object into a TypedArray` → 新增独立非类型化 `avoid` 数组。
2. `add_npc(id, name, model_id, …)` 的第三个参数是**模型 id**（`res://assets/models/characters/<model_id>.glb`），周航没有独立 GLB，要传 `student_c` 而不是 `zhou_hang`（否则 `Resource file not found`）。
3. 标题画面原来整屏点击即开始（`root.gui_input`），改为章节按钮后必须移除该连接，否则点按钮会同时触发「从序章开始」。
4. `ClassroomStage` 里后加入的游走者不在 `_setup_player` 的绑定范围 → `start_break()` 之后要 `_bind_wanderers()` 补绑 `player` 与 `dynamic_blockers`。
