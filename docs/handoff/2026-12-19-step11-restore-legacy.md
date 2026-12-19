# 步骤 11 · 恢复旧剧情（v0.6）：七年前实验室序章 + 上学三天，与新线「镜之门」并存

> 作者 17:52 指令：**把之前删掉的剧情捡回来——序章（黑山基地式实验室）的剧情、还有上学的剧情，不要删掉，添加回来。**
> 做法：从 git 历史（v0.4 提交 `1ee158a`）恢复被删的旧剧情脚本/数据/截图，与新线（v0.5 镜之门）并存；标题章节选择变为 **6 个入口**。

## 1. 恢复的旧内容（来自 `1ee158a`）

| 类别 | 恢复内容 | 说明 |
|---|---|---|
| 场景脚本 | `scripts/stages/lab_corridor_stage.gd`、`lab_room_stage.gd`、`home_stage.gd`、`classroom_stage.gd`、`rift_stage.gd`、`school_stage.gd` | 实验室通道（游走研究员群演）、三号镜室（事故演出）、家（两室一厅一厨一卫一阳台 + 床上醒来）、旧教室（上课/下课/星标/重复对话）、镜界·裂隙/深层；`school_stage.gd` 仅保留（未引用） |
| 战斗/UI | `scripts/systems/battle_system.gd`、`scripts/ui/battle_ui.gd`、`scripts/ui/confirm_dialog.gd`、`data/battle.json` | 旧回合制战斗（3 场遭遇：镜屑×2 / 影手+窥眼 / 倒影·林昼 280HP）+ 重复对话确认框 |
| 对白 | `data/dialogues/chapter0.json`（旧：序章 4 场 + 家 2 场 + 教室 8 场 = 14 场）、`chapter_day2.json`（旧 `chapter1.json`：第二天 10 场 `d2_*`）、`chapter_day3.json`（旧 `chapter2.json`：第三天 9 场 `d3_*`） | 新线仍是 `chapter1.json`（`p_*` 8 场）+ `chapter2.json`（`ch2_teaser`） |
| 角色 | `data/characters.json` 恢复为旧 16 角色（林昼/顾清岚/夏栀/钟怀远/林岳/苏晴/陈立/许闻/方岚/高远/研究员甲乙/周航/同学甲乙丙） | 新线用到的角色都在其中；`monsters.json` 6 怪物未动 |
| 截图 | `docs/reports/m_*.png`、`docs/reports/w_*.png`（旧剧情历史截图） | 从 `1ee158a` 恢复 |
| 流程控制器 | `scripts/boot/main.gd` = 旧 v0.4 流程（约 1600 行）+ 合并进新线 v0.5 函数（约 400 行） | 见 §2 |

> 新线脚本改名避免与旧教室冲突：v0.5 的黄昏值日教室 `classroom_stage.gd`（`ClassroomStage`）→ **`classroom_clean_stage.gd`（`ClassroomCleanStage`）**；旧教室恢复为 `classroom_stage.gd`（`ClassroomStage`，含 `phase`/`start_break()`/星标/确认框）。

## 2. 章节选择（标题画面 6 个按钮，桌面键盘 1–6）

| # | 按钮 | 流程 |
|---|---|---|
| 0 | 序章 · 镜界研究所　｜　七年前实验室 · 从最开始 | 旧主线：标题卡「序章 · 镜界研究所 / 七年前 · 实验当晚」→ `lab_broadcast` → 通道（方岚/高远/钟怀远可对话 + 研究员甲乙游走）→ 三号镜室 `lab_experiment`（选项）→ 事故 → 「七 年 后」→ 第一天 |
| 1 | 第一天 · 临江二中　｜　家 → 教室（转学第一天） | 旧主线：床上醒来 → `home_morning` → 客厅 `home_livingroom` → 出门 → 教室 `class_intro` → `class_lesson` → 下课 `class_break` → 夏栀/顾清岚/周航（头顶五角星，聊过消失，重复对话确认）→ 前门 → `school_end` → 第二天 |
| 2 | 第一章 · 镜界初探　｜　第二天 · 镜界裂隙 | 旧主线：`d2_home_morning` → 教室（夏栀 `d2_school_morning`、陈立 `d2_class_chenli`）→ `d2_home_evening` → 回房 → `d2_home_night` → 镜界·裂隙（`d2_rift_arrive` → `rift_1` 镜屑×2 → `rift_2` 影手+窥眼 → `d2_rift_after_battle2`）→ `d2_home_back` → `d2_end` → 第三天 |
| 3 | 第二章 · 倒影　｜　第三天 · 镜界深层 | 旧主线：`d3_home_morning` → 教室（`d3_school_xiazhi`、`d3_school_guqinglan`）→ 深夜 `d3_home_night` → 镜界·深层 `d3_rift_deep_arrive` → `d3_boss_pre` → `boss` 倒影·林昼 → `d3_boss_after` → `d3_home_back` → `d3_end` → 「第 一 幕 · 完」 |
| 4 | 第一章 · 镜之门　｜　放学后的镜中世界（动作战斗） | 新线（v0.5）：教室值日 `p_classroom` → 走廊偷听 `p_corridor` → 社团教室 `p_clubroom` → 镜中世界 `p_mirror_arrive` → 实时动作战斗教学 → 学姐 `p_senpai_arrive` → 镜中大厅 `p_hall_arrive` → 博士 `p_hall_doctor` + `p_hall_captain` → 「第 一 章 · 完 / 第二章 · 正式生活 待续」 |
| 5 | 第二章 · 正式生活　｜　待续 | 新线占位：结束画面「第二章 · 正式生活 / 待 续 / 后续剧情等待作者补充。」 |

- 结束画面 `_show_end_screen(mode)`：`act1`＝旧主线「第 一 幕 · 完」；`ch1`＝新线「第 一 章 · 完」；`ch2`＝第二章待续。按钮统一「返回标题」。

## 3. 技术合并要点

- `main.gd` 以旧 v0.4 控制器为底（保留 `battle`/`battle_ui`/`confirm`/`interact_btn`/旧全部流程函数），新增：`action_hud`（`ActionHUD`）、`STAGE_CLEAN/CORRIDOR/CLUBROOM/ARENA/HALL` 常量、`_corridor_listened`/`_hall_doctor_armed`/`_auto_combat` 状态、新线全部函数（`_enter_classroom_clean` → `_goto_corridor`/`_on_corridor_listen` → `_goto_clubroom`/`_on_mirror_touch` → `_goto_arena`/`_setup_combat`/`_on_arena_clear`/`_on_arena_player_died` → `_goto_hall`/`_on_hall_doctor` → `_show_chapter1_end`、`_show_chapter2_teaser`）、新线调试入口（`_debug_enter_clean/corridor/clubroom/arena/hall`）与新线自动回归 `debug_full_flow_new()`（`--flow-new`）。
- `_check_triggers()` 追加新线 5 个场景分支；`_clear_world()` 追加新线状态与 `action_hud.set_active(false)` 重置；`_setup_player` 统一旧签名 `(st, spawn, model_path)`（面向北 `(0,180,0)`）；`_show_end_screen(mode)` 三态。
- `DialogueDB.DLG_PATHS`：`chapter0.json`、`chapter_day2.json`、`chapter_day3.json`、`chapter1.json`、`chapter2.json`（场景 id 互不冲突）。
- 调试参数：`--flow`＝旧主线全流程（自动对白+自动战斗，约 4.5 分钟）；`--flow-new`＝新线全流程（约 1 分钟）；`--stage=` 旧场景（title/lab_corridor/lab_room/lab_accident/home/home_evening/home_night/school/school_day2/school_day3/rift/rift_deep/end）+ 新场景（clean/corridor/clubroom/arena/hall/end_ch1/end_ch2）；`--chapter=0..5`；`--repeat-test`、`--confirm-shot`、`--battle=rift_1|rift_2|boss`、`--auto-battle`、`--auto-combat`。
- `export_presets.cfg` → v0.6(6)、`build/android/pojie_shijie_v0.6.apk`。

## 4. 验证

- `python tools/validate.py` → **PASS**（31 脚本、8 JSON、角色 22（16 角色 + 6 怪物）、冒烟 OK、assets 8.8MB）。
- `--flow-new`（新线自动对白 + 自动战斗）→ `FLOW-NEW stage=classroom → corridor → corridor_listened → clubroom → arena → hall → FLOW_NEW_OK stage=end elapsed=58.0s`。
- `--stage=school --repeat-test`（旧教室星标/重复对话确认）→ 通过（`REPEAT first talk_count=1 marker_left=false` / 二次弹框选「算了」不进入 / 三次选「再聊一次」`talk_count=2`）。
- 旧场景截图复核：`v6_title.png`（6 按钮）、`v6_lab_corridor.png`（通道+游走研究员）、`v6_lab_room.png`、`v6_home.png`、`v6_school.png`（下课后三颗金色五角星）、`v6_rift.png`、`v6_rift_deep.png`。
- 旧主线 `--flow`（自动对白 + 自动回合制战斗）→ **FLOW_OK stage=end elapsed=254.2s**（lab_corridor → home(day1) → school(day1) → home(day2 morning) → school(day2) → home(day2 evening) → rift → rift_battle1_done → rift_battle2_done → home(day3 morning) → school(day3) → rift_deep → end），无 SCRIPT ERROR / 超时 / missing。
  - 期间发现并修复：`_on_chapter_selected()` 会 `battle.auto = false`，覆盖 `debug_full_flow()` 开头设的 `battle.auto = true`，导致旧线自动回归战斗等输入超时 → 在 `_run_encounter()` 里 `if _auto_battle or _debug_flow: battle.auto = true`，并在 `debug_full_flow()` 设 `_auto_battle = true`。
- APK v0.6：`build/android/pojie_shijie_v0.6.apk`，37,765,970 字节，`com.pojieshijie.mobile` 0.6(6)，arm64-v8a，screenOrientation=11，v2+v3 签名，zipalign 通过，SHA-256 `a3930b234ac796b839395c6394afd4091c5b02ab4c24b2fe1aae8768351340f6`；包内确认 `chapter0/chapter1/chapter_day2/chapter_day3.json`、`battle.json`、`battle_system.gdc`、`action_combat.gdc`、`home_stage.gdc`、`rift_stage.gdc`、`classroom_clean_stage.gdc` 等。

## 5. 踩坑

1. Windows 下 Git Bash 的 `/tmp` 与 Windows Python 的 `/tmp` 不是同一路径 → 跨工具传递临时文件放到项目目录内再删除。
2. 新旧教室类名冲突 → 新线值日教室改名 `ClassroomCleanStage` / `classroom_clean_stage.gd`，旧教室恢复原名 `ClassroomStage` / `classroom_stage.gd`。
3. 旧 `chapter1.json`/`chapter2.json` 与新线文件名冲突 → 旧第二天/第三天改存为 `chapter_day2.json` / `chapter_day3.json`（`id` 字段不影响加载，按场景 id 合并）。
4. 旧 `characters.json` 只有 16 个角色（v0.4 统计的 22 = 16 角色 + 6 怪物）；恢复后 `validate` 角色 22 个，符合。
