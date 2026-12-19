# 步骤 8 · 教室场景 + 第一天「家 → 教室」剧情接入（2026-12-19）

> 对应作者需求：上学后要有教室（椅子凳子全部建模）；从家出发过场后**直接进教室**（不要校门场景）；进教室后是**转来了新同学（林昼）**，老师叫他做**自我介绍**，然后接后续剧情。
> 前置步骤：step6（户型/教室参考 + 序章游走科学家）、step7（按户型图重建家 + 床上醒来）。

## 1. 新增/修改文件

| 文件 | 改动 |
|---|---|
| `scripts/stages/classroom_stage.gd`（新） | `ClassroomStage`：高二（2）班教室完整场景（9.6×8.0m 沙盘） |
| `scripts/stages/stage_base.gd` | 新增 `cam_anchor: Node3D`（非空时相机固定在锚点，不跟随玩家＝区域固定机位） |
| `scripts/boot/main.gd` | `_setup_player` 支持 `cam_anchor`；`_goto_school(d)` / `_debug_enter_school` 改用 `ClassroomStage`；第一天进入教室自动播 `class_intro` 后 `_goto_class_seat()`（黑屏从讲台回座位）；`_check_triggers` 学校分支改用 `ClassroomStage.DOOR_POINT`；`_after_talk` 目标文字改为「从教室前门离开，放学回家」 |
| `data/dialogues/chapter0.json` | **新增 `class_intro`**（教室 · 新同学：陈立介绍转学生 → 叫林昼上台自我介绍 → 2 选项 `intro_plain` / `intro_joke` → 同学反应 → 回座位）；`school_xiazhi / school_guqinglan / school_chenli / school_end` 全部改写为教室语境（夏栀改为同班同学；顾清岚到教室发通知单；陈立在讲台边；放学在教室） |
| `data/dialogues/chapter1.json` | `d2_school_morning` 改教室课间（夏栀/顾清岚）；`d2_class_chenli` 的 `bg` 改 `classroom` |
| `data/dialogues/chapter2.json` | `d3_school_xiazhi` 改「教室 · 午休」后排角落；`d3_school_guqinglan` 改「教室 · 放学后」 |
| `export_presets.cfg` | `version/name=0.3`、`version/code=3`、`export_path=build/android/pojie_shijie_v0.3.apk` |

## 2. 教室场景（`ClassroomStage`）

- 布局：室内 x∈[-4.8,4.8] z∈[-3.8,4.2]；北墙黑板 + 标语「好好学习 天天向上」+ 挂钟 8:05 + 抬高 0.16m 的讲台与讲桌（教案本/粉笔盒/保温杯）；西墙三扇大窗（含窗框/窗台/两侧窗帘）；东墙前门（带门框、把手、脚垫）+ 学习园地（6 张纸）+ 东南卫生角（书柜/扫把/水桶）；南墙为 1.05m 矮剖切墙（深色压顶）。
- 课桌椅：**6 列 × 5 排 = 30 套**（单桌 0.6×0.42m、桌面高 0.74m、桌斗、4 腿；椅子座面 0.44m、靠背、支撑与 4 腿），用 `SurfaceTool` 顶点色**合并为单个 `DesksMesh`**（`vertex_color_use_as_albedo`、`CULL_DISABLED`，一次绘制）；桌面随机放书本。桌子登记 `obstacles`（椅子不挡路），讲台区 `Rect2(-1.3,-3.6,2.6,1.2)` 阻挡。
- 群演：12 名坐姿同学 `add_decor_npc("seat_i", student_a/b/c, …, 180°, sitting=true)`（不可对话、不挡路），复用 `CharacterRig.sitting`。
- 可对话 NPC（受 `npc_filter` 控制）：陈立（讲台上 `(1.0,0.16,-2.75)`）、夏栀（东侧过道 `(3.95,0,0.95)`）、顾清岚（东侧过道 `(3.95,0,2.95)`）。
- 常量：`SEAT_POINT=(-4.12,0,1.3)`（主角座位旁西侧过道）、`FRONT_POINT=(0,0,-2.0)`（讲台前）、`DOOR_POINT=(4.1,0,-1.65)`（教室门内）。
- 机位：**固定区域镜头**——`cam_anchor` 在 `(0,0,0.25)`，`cam_offset=(0,12.8,6.1)`、`cam_look_offset=(0,0.7,-0.5)`，整间教室（四面墙 + 全部课桌椅）一屏尽收，不随玩家移动；镜头 x 偏移必须为 0（否则画面倾斜）。
- 灯光：4 盏 omni（1.0,0.94,0.84 / 0.95 / 9m）+ 西窗天光 + 弱 DirectionalLight。

## 3. 第一天流程（改后）

家（床上醒来 → 客厅早饭 → 玄关出门）→ 黑屏过场（`door_open.ogg`）→ **直接进入教室**（不再有 `SchoolStage` 校门广场）：
1. 黑屏中就位到讲台前 `FRONT_POINT`，淡入 → 标题卡「第一天 · 临江二中 / 高二（2）班 · 早读前」。
2. 自动播 `class_intro`：陈立介绍转学生 → 让林昼站上讲台自我介绍 → 选项（简单直接 / 放松一点「白昼的昼」）→ 夏栀带头回应 → 陈立让他回靠窗第三排座位。
3. `_goto_class_seat()`：黑屏把主角挪到 `SEAT_POINT`（靠窗第三排旁过道）。
4. 目标「和同学们打个招呼（0/3）」：夏栀 / 顾清岚 / 陈立（全部对话后目标改为「从教室前门离开，放学回家」）。
5. 走到 `DOOR_POINT` → `_on_school_exit()` → `_day1_end()` 播 `school_end`（教室放学）→ 第二天清晨。

第二天：`_goto_school(2)` 出生 `SEAT_POINT`，`npc_filter=[xia_zhi, chen_li]`，标题卡「高二（2）班 · 课间」；第三天：`npc_filter=[xia_zhi, gu_qinglan]`，标题卡「高二（2）班 · 午休」。三天离校条件统一为「谈完全部 NPC + 走到前门 `DOOR_POINT` 1.35m 内」。

## 4. 验证

- `python tools/validate.py` → **PASS**（23 脚本、7 JSON、角色 21、冒烟 OK、assets 8.8MB / build 36.1MB）。
- `--flow` 全流程 → **FLOW_OK stage=end elapsed=258.5s**（12 行 FLOW 日志齐全，无 SCRIPT ERROR / 超时 / missing）。
- 截图：`docs/reports/w_classroom.png`（整间教室固定机位：黑板板书/讲台陈立/6×5 课桌椅/12 坐姿同学/夏栀顾清岚/门/学习园地/卫生角）、`docs/reports/w_classroom_dialogue.png`（教室对白框）；另有 step6/7 的 `w_lab_wander_a.png`、`w_home.png`、`w_home_evening.png`、`w_home_night.png`。

## 5. 踩坑记录

1. `var pc := [Color(…), …][i % 3]` 无法推断类型 → 显式 `var pc: Color = …`；`float(i / 3)` 整数除法 → `floorf(float(i) / 3.0)`。
2. 相机跟随玩家时，主角站在靠窗西侧过道会让整间教室偏到屏幕右半、东墙/门/夏栀顾清岚全部出画 → 新增 `StageBase.cam_anchor` 做固定区域镜头。
3. 黑板上三行板书初始字号过大互相重叠 → 第一行 40/0.0082，二、三行 28/0.0075 分列左右（x=∓1.05, y=1.34）。
4. 西窗 `C_SKY` 自发光 1.0 过曝成白块 → 降为 0.45。
5. `SchoolStage` 保留在仓库中但不再被 `main.gd` 引用（`--stage=school*` 现在进入的是教室）。
