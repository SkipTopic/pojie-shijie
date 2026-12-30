# SYS 交付报告（v2.4 系统实现）

> 范围：`scripts/systems/weekly_quests.gd`（填桩）、`scripts/systems/date_events.gd`（填桩）、`scripts/systems/daily_variation.gd`（仅追加时代梗）、`scripts/autoload/save_system.gd`（仅追加结局通关记录）、`scripts/ui/quest_panel.gd`（新）、`data/quests/weekly.json`（新）、`tools/i18n_src/agent_add_sys.json`（新）。
> 未运行 Godot / pipeline / validate / 烘焙 / git（按规范 §0）；只跑了 `zcode-python tools/check_story_data.py` + 临时 Python 自检脚本。

## 完成清单（对照 §1 第 9/13/14 项、§3.5/3.6、§6）

| 落点文件 | 状态 | 内容 |
|---|---|---|
| `data/quests/weekly.json` | 新建 | `{"version": 1, "pool": [...]}` 共 7 条任务（见下）。每条含 `id/type/kind(可选)/count/reward/title{zh,en}/desc{zh,en}`；`reward` 按 schema 用 `coins` + `items` |
| `scripts/systems/weekly_quests.gd` | 填桩（签名未改） | `roll_for_week` / `progress` / `notify` / `can_claim` / `claim` + 辅助 `week_no` / `quest_title` / `quest_desc` / `reward_text` / `_reward_to_effect` |
| `scripts/systems/date_events.gd` | 填桩（签名未改） | `pending` / `friend_scene` + 辅助 `friend_scene_for_place` / `once_flag` / `mark_played` / `is_played` |
| `scripts/systems/daily_variation.gd` | 仅追加 | `ERA_MEME_POOL`（6 条，紧随 `EVENING_CHAT_COUNT`）+ `era_meme_event(date_str)`（`weekend_extra` 后）；既有池一行未动 |
| `scripts/autoload/save_system.gd` | 仅追加 | 常量 `ENDING_RECORD_PATH` + `read_ending_record()` / `write_ending_record(data)` / `record_ending(mode)` / `has_any_ending()`；其它函数未动 |
| `scripts/ui/quest_panel.gd` | 新建 | `class_name QuestPanel extends CanvasLayer`；`layer=38`、`signal closed`、`is_open()/open()/close()/refresh()`；标题 + 任务名/描述 + 进度文本/进度条 + 奖励 + 「领取奖励」/「已领取」/「进行中」/ 无任务提示 + 返回；ESC 可关 |
| `tools/i18n_src/agent_add_sys.json` | 新建 | 35 个 key（zh/en 各 35），格式 `{key: {zh, en}}`，见下 |

### weekly.json 任务池（7 条）

| id | type | kind | count | reward | 中文名 |
|---|---|---|---|---|---|
| `wq_hunt_shard` | hunt | mirror_shard | 6 | coins 60 | 清理镜屑 |
| `wq_parry` | parry | — | 5 | coins 50 + bandage ×1 | 震刀练习 |
| `wq_chest` | chest | — | 3 | coins 40 | 地牢寻宝 |
| `wq_evening` | evening | — | 3 | coins 45 | 晚自习出勤 |
| `wq_sleep` | sleep | — | 3 | coins 45 | 好好睡一觉 |
| `wq_talk` | talk | — | 3 | coins 40 | 关心伙伴 |
| `wq_hunt_wisp` | hunt | mirror_wisp | 8 | coins 70 | 镜灵狩猎 |

### weekly_quests.gd 实现要点

- **周号**：`week_no(date_str)` = `int(floor(TimeSystem.days_between("2009-03-02", ds) / 7.0)) + 1`（2009-03-02~03-08 = 第 1 周；2009-03-01 周日 = 第 0 周；2009-11-09 = 第 37 周）。
- **确定性抽取**：`idx = _h("YYYY|wq|<week_no>") % pool.size()`（FNV-1a，同 `DailyVariation._h`；不用时间随机）。同周任意一天结果相同。
- **持久化（全在 `GameState.flags`，随存档）**：
  - 进度：`wq_<week>_<quest_id>` = int（如 `wq_2_wq_evening`）
  - 领取：`wq_<week>_claimed` = true
  - talk 去重：`wq_<week>_talk_<char_id>` = true
  - **未用** `apply_effect.counter`。
- **`notify(kind, arg="")`**：仅当当前周任务 `type == kind` 时计数；已领取或已达 `need` 后忽略；`hunt` 要求 `arg == quest.kind`（任务未写 kind 时任意 arg 可）；`talk` 要求 `arg`（角色 id），同周同 id 只计一次；`parry/chest/evening/sleep` 每次调用 +1（调用方保证每天/每场一次）；`done` 上限 `need`。
- **`claim()`**：`can_claim()` 才结算；`_reward_to_effect` 把 `coins/currency → currency`、`items → items`（另兼容透传 `xp/stat/affection/flags/...`），走 `GameState.apply_effect`；随后置 `wq_<week>_claimed`；返回 `{"ok": true, "reward": {...}}`（失败 `{"ok": false, "reward": {}}`）。
- **`progress()`**：返回 `{"done": int, "need": int, "quest": Dictionary, "claimed": bool, "week": int}`（规范要求的三个键在，额外 `claimed/week` 供面板使用）。
- **辅助**：`quest_title(q)`/`quest_desc(q)` 优先 i18n `quest.<id>.title/.desc`（`Loc.has_key` 判定），缺失回退 weekly.json 的 `title/desc`；`reward_text(reward)` 产出「镜币 ×60、绷带 ×1」（`ui.common.list_sep` 连接，item 名字走 `item.<id>.name`）。
- 抽到的周任务示例（模拟结果）：3/2 周=`wq_talk`、3/9=`wq_evening`、3/16=`wq_parry`、3/23=`wq_hunt_wisp`、3/30=`wq_sleep`、4/6=`wq_chest`、4/13=`wq_hunt_shard`；2009-03-01 所在第 0 周=`wq_hunt_shard`。全部 7 条都会轮换到。

### date_events.gd 实现要点

- **数据读取**：每次调用直接读 `res://data/daily/date_events.json` / `res://data/daily/friend_events.json`（不在循环里）；文件不存在 / 空 / JSON 坏 / 结构不符一律安静返回 `[]` / `{}`（ST-A 文件未就绪也能跑）。
- **`pending(date_str, phase)`**：按 `date == date_str` 且 `phase == phase` 过滤（空 date 用 `TimeSystem.date_str()`；空 phase 返回 `[]`）；`cond` 用 `StoryCond.check`（缺省 null=成立）；`once` 用 `GameState.get_flag("ev_" + id)` 去重；**只读不置位**（由主代理播放后置位；提供了 `mark_played(id)` 等价于 `GameState.set_flag("ev_<id>", true)`）。返回数组（JSON 顺序）元素：`{"id": str, "scene": str, "effect": Dictionary, "family_night": bool}`。`once` 字段缺省按 `true`（固定日期事件默认只播一次）。跳过缺 id/date/phase/scene 的条目。
- **`friend_scene(char_id, date_str, aff)`**：读 `chars[char_id]` 链数组，按顺序：
  - 已完成的节点（`once_flag` 已置）跳过；
  - 遇到第一个未完成节点：`min_aff <= aff`、`from <= date <= to`（缺省不限）、`cond`（可选）全部满足才返回，否则返回 `{}`（**严格链式解锁**：前一节点 `once_flag` 未置，后面的节点一律不判，按 §3.2）；
  - 返回 `{"scene": str, "effect": Dictionary, "once_flag": str, "id": str, "place": str(节点有 place 时)}`；`once_flag` 缺省用 `fe_<id>_done`；`aff < 0` 时自动读 `GameState.aff_value(char_id)`。
- **辅助 `friend_scene_for_place(char_id, date_str, aff, place)`**：同一逻辑，但节点 `place` 与参数不一致时返回 `{}`（链保持锁定，等对应场景再触发）；节点未写 `place` 时视为匹配。**主代理建议用这个做晚自习/校园/凌晨短信的区分**（详见接线请求 D）。

### daily_variation.gd 追加内容

- `const ERA_MEME_POOL`（6 条）：`daoxiang`（周杰伦《稻香》）、`ring_road`（三环路下月通车）、`mobile_3g`（手机换 3G）、`nokia`（诺基亚直板机回短信）、`expo`（上海世博园区建设冲刺）、`olympic_anniv`（回顾去年奥运会）；格式 `{"id", "key": "ui.var.era.<id>"}`。
- `static func era_meme_event(date_str: String) -> Dictionary`：`event_dict(_pick_pool(ERA_MEME_POOL, date_str, "era_meme"), date_str)` → 返回 `{id, key, text}`（同一天结果固定，无副作用/无 effect）。
- 既有池（HOME/RIDE/CLASS_AM/CLASS_PM/CAMPUS/EVENING/WEEKEND/EXTRAS）与既有函数一行未改 → 既有日期的抽取结果不变。

### save_system.gd 追加内容

- 常量区新增：`const ENDING_RECORD_PATH := "user://ending_record.json"`（独立于 15 个存档槽位，不进槽位存档）。
- `read_ending_record() -> Dictionary`：文件不存在/损坏返回 `{"endings": [], "count": 0}`；正常时返回原字典并补齐 `endings`（Array）/`count`（int）。
- `write_ending_record(data: Dictionary) -> bool`：照 `write_slot` 的 `.tmp` + `DirAccess.rename_absolute` 原子写；明文 UTF-8、2 空格缩进、末尾换行；自动补 `count` 与 `updated_at`。
- `record_ending(mode: String) -> void`：读旧 → `endings` 去重追加 `mode` → `count += 1` → 记 `last_ending/last_at` → 写回；空 mode 忽略；失败静默。
- `has_any_ending() -> bool`（新增辅助）：`count > 0` 或 `endings` 非空 → 二周目解锁判定可直接用。
- 文件里其它函数一行未动。

### agent_add_sys.json（35 key）

- 周任务面板/委托板（14）：`quest.title`、`quest.prompt`、`quest.progress_label`、`quest.progress_fmt`（`{done}/{need}`）、`quest.claim`、`quest.claimed`、`quest.in_progress`、`quest.reward_fmt`（`奖励：{reward}`）、`quest.claim_ok_fmt`、`quest.none`、`quest.reward.coins_fmt`、`quest.reward.item_fmt`、`ui.board.title`、`ui.board.prompt`
- 任务名/描述（7×2=14）：`quest.wq_hunt_shard.title/.desc`、`quest.wq_parry...`、`quest.wq_chest...`、`quest.wq_evening...`、`quest.wq_sleep...`、`quest.wq_talk...`、`quest.wq_hunt_wisp...`
- 时代梗（6）：`ui.var.era.daoxiang`、`.ring_road`、`.mobile_3g`、`.nokia`、`.expo`、`.olympic_anniv`
- 二周目（1）：`ui.title.ngplus_confirm`（「以「陆昭的批注」模式开始新游戏？（二周目：部分场景将追加陆昭的视角旁白）」）

## 数据/接线请求（主代理执行）

### A. i18n 合并（必须）
把 `tools/i18n_src/agent_add_sys.json` 的 35 个 key 并入 `tools/i18n_src/ui_additions.json`，再跑 `python tools/merge_i18n.py`（zh_CN / en 各 +35）。占位符已对齐：`quest.progress_fmt({done},{need})`、`quest.reward_fmt({reward})`、`quest.claim_ok_fmt({reward})`、`quest.reward.coins_fmt({n})`、`quest.reward.item_fmt({name},{n})`。

### B. QuestPanel 注册（main.gd）
- 读代码时 main.gd:223 已声明 `var quest_panel: CanvasLayer = null`，3704-3720 已有 `_open_board_panel()` / `_on_board_panel_closed()`，3639 已有 `BOARD_POS/BOARD_DIST → "board_hall"`，4593/4776 已有交互与提示（`ui.board.prompt`）；**只差 `_build_ui` 里实例化并连接 closed**：
  ```gdscript
  quest_panel = QuestPanel.new()
  quest_panel.name = "QuestPanel"
  add_child(quest_panel)
  quest_panel.closed.connect(_on_board_panel_closed)
  ```
- 建议在 `_clear_world()` / `_do_load_slot()` / `show_title()` 加保险：`if quest_panel != null and is_instance_valid(quest_panel) and quest_panel.is_open(): quest_panel.close()`（避免切场景残留）。
- 可选调试：`--stage=quest_board`（打开 QuestPanel 截图）、`--ui-test=questtest`（见 §测试建议）。

### C. WeeklyQuests.notify 调用点（读代码时已观察到的接线 + 缺口）
**已接（无需重复加）**：
- `scripts/systems/action_combat.gd:1943` `WeeklyQuests.notify("hunt", str(e.kind))`（`e.kind` = `mirror_shard`/`mirror_wisp`/…，与 weekly.json 的 `kind` 对齐）
- `scripts/systems/action_combat.gd:2629` `WeeklyQuests.notify("parry")`
- `scripts/stages/mirror_dungeon_stage.gd:784` `WeeklyQuests.notify("chest")`（DUN 已接，main 勿重复）
- `scripts/boot/main.gd:4306` `WeeklyQuests.notify("evening")`（`_enter_evening_study_3d`）
- `scripts/boot/main.gd:4649` / `4660` `WeeklyQuests.notify("talk", id)`（晚自习搭话）
- `scripts/boot/main.gd:5542` `WeeklyQuests.notify("sleep")`（`_daily3d_night_rest`，含周末夜晚经 `_daily3d_night_choice` 的休息路径）

**缺口/建议**：
1. `evening` 无按天去重：`_enter_evening_study_3d` 若同日被重入（读档/调试）会多计；建议包一层每日 flag：
   ```gdscript
   var efk := "wq_counted_evening_" + _daily3d_date
   if not bool(GameState.get_flag(efk, false)):
       GameState.set_flag(efk, true)
       WeeklyQuests.notify("evening")
   ```
   （`sleep` 的 `_daily3d_night_rest` 只在 2:47 选择后走一次，一般不会重复。）
2. `_daily3d_night_substitute()`（伙伴代打，按 stay 结算）建议补 `WeeklyQuests.notify("sleep")` 一次（可选；代打夜算不算「老实睡觉」由主代理定）。
3. 校园游走 NPC / 城镇伙伴 / 沈砚搭话若要计入 `wq_talk`，在对应 `_talk_to` 路径补 `WeeklyQuests.notify("talk", id)`（同周同 id 自动去重；不计自机）。
4. 领取入口已在 QuestPanel 内（`claim()` 直接结算并置 claimed）；main 无需做奖励发放。

### D. DateEvents 接线（读代码时已观察到大部分已接）
**已接 phases（main.gd）**：`2497 hall`、`4305 evening_study`、`5184/5822 morning_home`、`5223 ride`、`5334 class_am/class_pm`、`5399 after_school`、`5431 night_home`、`5825 home_evening`；`_daily3d_play_date_event`（5566-5575）会 apply `effect` 并 `GameState.set_flag("ev_" + id, true)`（正确；`pending()` 本身只读）。`_daily3d_family_event`（5579-5586）按 `family_night=true` 取第一条并播 `_pre`，与返回结构一致。

**缺口/建议**：
1. `hall_exit` phase 尚未接：在 `_on_hall_exit_confirm()` 确认离开前可调 `pending(_daily3d_date, "hall_exit")` 播提示性场景（同样 apply effect + 置 `ev_<id>`；不阻断离开）。
2. **friend_events 的 `place` 区分**：main.gd:4638 晚自习调用 `DateEvents.friend_scene(id, ds, aff)` 未检查 `place`。当前 ST-A 规划夏栀/周航/顾清岚全是 `evening_study` 所以安全；一旦 `friend_events.json` 出现 `campus` / `night_home` 节点，建议改成：
   - 晚自习：`DateEvents.friend_scene_for_place(id, ds, aff, "evening_study")`
   - 校园游走 NPC 搭话：`DateEvents.friend_scene_for_place(id, ds, aff, "campus")`（对返回的非空结果播 scene → apply effect → 置 `once_flag`）
   - 沈砚短信（`place == "night_home"`）：在 `_daily3d_night_choice()` 弹选项前（main.gd:5482 家庭夜 `_pre` 附近）加：
     ```gdscript
     var sfev := DateEvents.friend_scene_for_place("shen_yan", _daily3d_date, int(GameState.aff_value("shen_yan")), "night_home")
     if not sfev.is_empty():
         await _play_dialogue(str(sfev.get("scene", "")))
         var seff: Dictionary = sfev.get("effect", {}) if sfev.get("effect") is Dictionary else {}
         if not seff.is_empty():
             GameState.apply_effect(seff)
         var sflag := str(sfev.get("once_flag", ""))
         if sflag != "":
             GameState.set_flag(sflag, true)
     ```
   - （`friend_scene` 返回原字典始终带 `place` 字段若节点有写；也可保留 `friend_scene` 自行 `if str(fev.get("place","")) != "evening_study": 跳过`。）
3. **严格链规则**（按 §3.2）：前一节点 `once_flag` 未置 → 后续节点不判。若某角色首节日期窗口过期仍未触发，整条链保持锁定；这是按规范实现的语义，若主代理想要「窗口过期跳过」请告知再改。
4. `once` 缺省 `true`、`effect` 缺省 `{}`；`mark_played(id)` / `is_played(id)` 可用可不用（main 现有的 `set_flag("ev_"+id, true)` 等价）。

### E. 结局通关记录 & 二周目（main.gd）
1. **记录结局**：在 `_show_story_ending(mode)`（main.gd:6105）解析出 `resolved` 后（约 6113 行 `GameState.set_flag("ending_" + resolved, true)` 旁）加：
   ```gdscript
   SaveSystem.record_ending(resolved)
   ```
   真实结局（ending1/ending2/ending3、true_*、bad_* 等）每次通关：`endings` 去重、`count`+1，写在 `user://ending_record.json`（明文 2 空格缩进）。`--ending=` 调试若不希望计入，可加 `if not _debug_ending:`。
2. **标题 NG+ 确认**：`title_menu.new_game_requested` → main `_on_start_pressed()`（main.gd:1107）。建议在 `GameState.reset()`/新游戏初始化**之后**（避免 reset 清掉）：
   ```gdscript
   var ng := false
   if SaveSystem.has_any_ending() and confirm != null:
       ng = await confirm.ask(Loc.t("ui.title.ngplus_confirm"), Loc.t("ui.confirm.yes"), Loc.t("ui.confirm.cancel"))
   GameState.set_flag("ngplus", ng)   # 或 ng 为假时 flags.erase("ngplus")
   ```
   之后按原流程进序章；ST-A/ST-B 的批注行用 `if flag ngplus` 判定，`ngplus` 会随 `flags` 入存档。`_on_chapter_selected()` 的调试章节入口是否也设 `ngplus` 由主代理决定（建议默认 false）。
3. `SaveSystem.read_ending_record()` 可读 `endings`/`count`/`last_ending`；`SaveSystem.has_any_ending()` 为布尔快捷方式。

### F. 时代梗（daily_variation.gd `era_meme_event`）接入建议
当前 main 未引用 `era_meme_event`。建议在 `_daily3d_enter_ride()`（main.gd:5222-5225 之间，`_daily3d_play_var_line("ride", …)` / `_daily3d_play_date_events("ride")` 之后）插入，约 1/3 的上学日播一条（同一天结果稳定，不改既有 `ride_event` 抽取）：
```gdscript
# v2.4 时代彩蛋：约 1/3 的清晨在收音机里塞一条 2009 年时代梗
if DailyVariation.pick(_daily3d_date, "era_meme_gate", 3) == 0:
    var era := DailyVariation.era_meme_event(_daily3d_date)
    var era_txt := str(era.get("text", ""))
    if era_txt != "" and _daily3d_active:
        _lock_player()
        dialogue.play_lines([{"speaker": "narration", "text": era_txt, "key": "__raw"}], "__var_era")
        if dialogue.active:
            await dialogue.finished
        _clear_dialogue_focus()
        if _daily3d_active and not dialogue.active:
            _unlock_player()
```
（`event_dict` 已用 `Loc.t("ui.var.era.<id>")` 填好 `text`；也可直接用 `era["key"]` 作 key。想每天都播就去掉 gate 判断。`era_meme_event` 无 effect、无副作用。）

### G. 可选自测建议（主代理做）
- `--ui-test=questtest` 可断言：`WeeklyQuests.roll_for_week("2009-03-02") == roll_for_week("2009-03-08")` 且 `!= roll_for_week("2009-03-09")`；设 `TimeSystem.set_date("2009-03-02")` → 本周为 `wq_talk`（3 位不同伙伴）→ `notify("talk","xia_zhi")`×2 只 +1 → 再加 gu_qinglan/zhou_hang → `can_claim()` true → `claim()` ok 且 `currency` +40 → 再 `claim()` 返回 `ok:false`；`progress().claimed == true`；`GameState.to_dict()["flags"]["wq_1_wq_talk"] == 3`（入存档）。
- `DateEvents.pending("2009-04-16", "hall")`（若 ST-A 文件已就位）；`DateEvents.friend_scene("xia_zhi", "2009-03-20", 25)`。
- `SaveSystem.record_ending("ending3")` → `read_ending_record()` 含 `"ending3"`、count ≥1（测完清理临时记录文件）。

## 索引平移记录
- **无**。未修改任何 `chapter*.json` / `dialogue_en*.json` / `flow_*.json`；新增 UI 文案全部在 `tools/i18n_src/agent_add_sys.json`（35 key，中英同步；未合并进 `ui_additions.json`，等主代理合并）。

## 自检结果
- 临时脚本 `C:\Users\admin\Temp\sys_check.py`：
  ```
  JSON OK: data/quests/weekly.json
  JSON OK: tools/i18n_src/agent_add_sys.json
  pool size: 7
  ALL OK
  ```
  （校验：id 唯一；每条 type/count/reward 齐全；每条 `quest.<id>.title/.desc` i18n 存在且 zh/en 非空；35 key zh/en 均非空；必需 key 全在；与 `ui_additions.json` 无 key 冲突；`bandage` 在 items.json；`mirror_shard`/`mirror_wisp` 在 monsters.json）
- 临时脚本 `C:\Users\admin\Temp\sys_i18n_check.py`：`keys: 35` / `I18N CHECK OK`（zh/en 占位符集合一致；6 条 `ui.var.era.*` 与 daily_variation.gd 一致）
- 临时脚本 `C:\Users\admin\Temp\sys_gd_check.py`：`GD CHECK OK`（5 个 .gd 缩进全部 tab、无混用空格、无尾随空白、文件末尾换行）
- 周号/抽取模拟（`C:\Users\admin\Temp\sys_week_check2.py`）：
  ```
  2009-03-01 (0, wq_hunt_shard)   2009-03-02 (1, wq_talk)   2009-03-09 (2, wq_evening)
  2009-03-16 (3, wq_parry)        2009-03-23 (4, wq_hunt_wisp)  2009-03-30 (5, wq_sleep)
  2009-04-06 (6, wq_chest)        2009-04-13 (7, wq_hunt_shard)  2009-11-09 (37, wq_hunt_shard)
  ```
- `zcode-python tools/check_story_data.py`：
  ```
  chapter_vol1..5 scenes/lines/choices 输出正常
  flows: days=52 dates=52 new_scenes_ref=161
  errors=0 warnings=0
  ```
- 只读核对了主代理现阶段的接线（main.gd 2497/3639/3704-3720/4305-4306/4574-4660/5184/5223/5334/5399/5431/5537-5596/5822-5825/6105；action_combat.gd 1943/2629；mirror_dungeon_stage.gd 784），返回结构/参数与现有调用一致。
- **未运行 Godot / validate.py / pipeline.py / 烘焙 / git**（规范 §0）；GDScript 语法未经 Godot 编译，仅按既有脚本写法逐行自查（ternary `:=`、match 分支内 var、lambda 修改成员、typed Dictionary 赋值均与仓库既有代码同款）。

## 未完成/放弃项及原因
无未完成项。自定决策（按规范 §0.8 记录，供主代理知晓）：
1. `weekly_quests.gd`：`progress()` 在 `{done, need, quest}` 外多返回 `claimed`、`week`；新增 `week_no/quest_title/quest_desc/reward_text` 辅助（未改桩签名）。
2. `weekly.json`：每条在 `desc` 外多一个 `title{zh,en}`（均仅作 i18n 缺失回退；面板优先 `quest.<id>.title/.desc`）。
3. `notify`：`evening`/`sleep` 不做按日去重（按规范「加一」，由 main 保证每天一次）；`hunt` 严格匹配任务 `kind`；`talk` 同周同 id 去重；已领取/已达标后不再计数。
4. `date_events.gd`：`pending` 只读不置位（与 main 现有 `ev_<id>` 置位方式一致）；`once` 缺省 `true`；`friend` 链严格顺序解锁（§3.2）；新增 `friend_scene_for_place` 辅助（不改签名）。
5. `save_system.gd`：`ending_record.json` 独立于 15 个存档槽位；新增 `has_any_ending()` 辅助；`read_ending_record` 保留原文件额外字段；`record_ending` 失败静默。
6. 时代梗池 6 条（比规范 §1 提到的「上学路途收音机 3 条」多 3 条，按任务书 6 条清单），全部 2009 年可考（《稻香》2008-10、3G 2009 发牌、上海世博 2010-05-01、北京奥运 2008-08）；文本在 `agent_add_sys.json` 中英双语；`era_meme_event` 的 gate（1/3 天）由 main 侧决定。
