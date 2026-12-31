# v2.7 存档摘要模块报告（SaveSystem.slot_summary 扩展 + SavePanel 卡片重做）

> 范围：`scripts/autoload/save_system.gd`、`scripts/ui/save_panel.gd`、`tools/i18n_src/v27_save.json`（新建）、本报告（新建）。
> 未改 `main.gd` / `data/i18n/*.json` / `tools/i18n_src/ui_additions.json`；未运行 Godot / 未烘焙 / 未 commit。
> 自测：Python 解析 fragment JSON、key 引用与旧 zh/en 对照、占位符一致性、括号平衡、行缩进检查（全部通过；见第 7 节）。

---

## 1. `SaveSystem.slot_summary(slot)` 新 schema（只增字段，旧字段全保留）

文件：`scripts/autoload/save_system.gd`

- `slot_summary(slot)` 仍先 `read_slot(slot)`；空槽仍返回 `{"empty": true}`（原样）。
- 新增内部 `_summary_from_data(d: Dictionary) -> Dictionary`，供 `slot_summary` 与 `list_export_files` 共用（纯读，不修改 `d`）。
- **保留的旧字段（名称/类型/语义不变）**：
  `empty, saved_at, date, place, hp, compatible, error, error_args, save_version, game_version`
- **v2.7 追加字段**：

| 字段 | 类型 | 默认（旧档缺省） | 来源 / 规则 |
|---|---|---|---|
| `level` | int | `1` | `game.level`，`maxi(1, ...)` |
| `max_hp` | int | `100` | `game.stats.max_hp`（≤0 时回退 100）——让高等级/护甲上限 >100 时显示真实 HP 上限；普通存档仍是 `HP 当前/100` |
| `mirror_floor` | int | `0` | `game.mirror_floor`，`maxi(0, ...)`（缺省 0，不臆造 1） |
| `currency` | int | `0` | `game.currency`，`maxi(0, ...)` |
| `party_ids` | Array[String] | `[]` | `game.party_ids`：字符串化、去空、去重、保序；非 Array → `[]` |
| `play_seconds` | float | `0.0` | 顶层 `d.play_seconds`，`maxf(0.0, ...)`；NaN/Inf/非法 → 0 |
| `stage` | String | `""` | 顶层 `d.stage` |
| `daily3d_phase` | String | `""` | 顶层 `d.daily3d_phase` |
| `story_mode` | bool | `false` | 顶层 `d.story_mode` |
| `hall_state` | String | `""` | 顶层 `d.hall_state` |
| `hall_daily_active` | bool | `false` | 顶层 `d.hall_daily_active` |
| `place_args` | Dictionary | `{"floor": 0, "hall_floor": 0}` | `{"floor": mirror_floor, "hall_floor": maxi(0, int(d.hall_daily_floor))}`，供地点文案占位符 |

- 数字规范化：新增静态 `_num_int(v, def)` / `_num_float(v, def)`；JSON 读回的 float（如 `5.0`）、数字字符串都还原为 int/float；NaN/Inf/非法回退默认值。`hp`、`save_version` 也改走 `_num_int`（数值语义不变）。
- 新增静态工具 `SaveSystem.format_playtime(seconds: Variant) -> String`：
  - `< 1h` → `mm:ss`（如 `00:00`、`12:34`、`59:59`）
  - `>= 1h` → `h:mm:ss`（如 `1:00:00`、`1:02:03`）
  - 负数 / NaN / Inf / 非数字 → `00:00`
- **未改动的路径**：`write_slot`（仍只注入 `version/game_version/saved_at/saved_unix`）、`read_slot`（仍返回原始 dict）、`check_save_data`（仍 `VERSION=2` / `MIN_READABLE_VERSION=1`）、`parse_export_text` / `build_export_text` / `export_slot_to_file` / `import_text_to_slot` / `import_file_to_slot` / `latest_slot` / `delete_slot` / 结局记录逻辑。
- **`list_export_files`**：仅追加字段（原有 `name/path/mtime/ok/error/error_args/date/slot/game_version/save_version` 不变），新项 `level/mirror_floor/place/place_args/hp/max_hp/party_ids/play_seconds`；旧导出文件/旧档缺字段给上表默认值，仍 `ok=true`。

### 导出/导入里的 `play_seconds`

新档 `_on_save_requested` 在存档顶层写入 `"play_seconds": float(_play_seconds)` 后，`build_export_text` 包装 `data` 原样携带，导入写回后 `slot_summary` 自动读到。旧档/旧导出没有该字段时恒为 `0.0`，不报错；不需要改 `EXPORT_FORMAT_VERSION` 或 `VERSION`（新增字段是向后兼容的追加）。

---

## 2. `SavePanel` 卡片摘要（`scripts/ui/save_panel.gd`）

结构保持 `class_name SavePanel extends CanvasLayer`（未改继承 BasePanel）；信号、`open/close/is_open/escape_blocked/set_message/finish_import/set_import_message` 全部不变。

### 2.1 布局（1280×720 坐标）

- 面板从 `(230, 70) 820×580` 调为 **`(230, 58) 820×604`**（中英两行摘要 + 导入页多一行 meta 留空间）。
- 列表页：
  - 标题 `(40,20)` 38；右侧页签 `(600,30)` 24。
  - `SlotScroll`：**`(40, 88) 740×396`**（可完整显示 3 张 124 高卡片；15 张共 2028px，可滚轮/触摸拖动/滚动条）。
  - `SlotList` VBox：`CARD_W=716`，`separation=12`，子节点仍是 **`SlotCard_1..15`**。
  - 消息 `(40, 490)` 17 号两行内；底部「导入」`(436,536) 170×48`、「关闭」`(620,536) 160×48`（距底 20px）。
- 卡片 `716×124`（`CARD_H=124`，原 112；在要求 116–128 内）：
  - 左上槽位名 `(18, 9)` 24 号，宽 170（`存档 N` / `Slot N`）。
  - 右上保存时间 `(190, 16)` 13 号，宽 292，右对齐，色 `(0.55,0.64,0.82)`；格式 `save.card.saved_at_fmt`（`保存于 {time}` / `Saved {time}`）。空槽不显示。
  - **第一行摘要** `(18, 46)` 17 号，宽 **464**，高 26，色 `C_TEXT`，`clip_text=true` + `OVERRUN_TRIM_ELLIPSIS` 兜底（中英都不会压到按钮）。
  - **第二行摘要** `(18, 76)` 16 号，宽 464，高 24，色 `(0.82,0.89,1.0)`，同样 clip+ellipsis 兜底。
  - 按钮：`导出 (492, 36) 96×52`（19 号，空槽禁用）；`存档/读档 (598, 36) 104×52`（21 号；读档模式下空槽或不兼容禁用；存档模式始终可点，覆盖确认逻辑不变）。距右边缘 14px；文字区右边缘 482 与导出按钮间隔 10px。
  - 不兼容卡：错误换行标签 `(18, 44)` 16 号、宽 464、高 68（约 3 行），右上仍显示保存时间；空槽：`空/Empty` `(18, 54)` 21 号。
- 导入页（同 820×604 面板）：
  - 标题/提示/导出目录/文件滚动列表位置不变（`ImportScroll (40,134) 740×126`、`ImportList`、每项按钮 716×42）。
  - 选中文件信息：第一行 `(40,262)` 16 号沿用旧 key `save.import_file_info_fmt`；第二行 **`save.import_file_meta_fmt`** `(40,286)` 15 号显示 `地点 · Lv.N · HP 当前/上限 · 游玩时长`（数据来自导出文件新字段；旧文件缺字段回退 `Lv.1`、`HP x/100`、`00:00`，地点沿用 `place_key` 解析）。错误信息改为换行 15 号、宽 740、高 42（2–3 行）。
  - `ImportSlotGrid` 目标槽位区下移到 `(40,314) 740×148`（仍 5×3 = 15 个按钮 `ImportSlotBtn_1..15`，136×38）；消息 `(40,468)`；「刷新」`(40,524)`、「返回」`(620,524)`。
  - 导入/导出/刷新/返回/ESC 行为、信号 `import_requested(slot, path)` 均未变。

### 2.2 摘要文案规则

- 卡片两行由 `_summary_lines(sum) -> {"line1","line2"}` 生成：
  - **line1** = `{date} · {place} · Lv.{level}`，当 `mirror_floor > 0` 且 `{place}` 文本里还没有本地化楼层（`第 N 层` / `Floor N`）时拼成 `{date} · {place} · Lv.{level} · 第 N 层`（key `save.card.line1_floor_fmt`）。
  - **line2** = `{party} · HP {hp}/{max_hp} · {playtime}`：
    - `party` = `队伍：{names}` / `Party: {names}`；`names` = ` / ` 连接 `Loc.char_name(id)`（`char.<id>.name`，缺省回退 id）；`party_ids` 为空时显示 `队伍：无` / `Party: None`。
    - `playtime` = `游玩 {mm:ss|h:mm:ss}` / `Played {mm:ss|h:mm:ss}`。
- 地点解析 `_place_text(sum)`：`place` 是 i18n key；用 `place_args` 调 `Loc.t(place, place_args)`；空/未知 key 回退 `save.place.unknown`（`未知地点` / `Unknown Place`）。`place` 已带楼层（如 `save.place.dungeon_fmt` 解析成 `镜界 · 第 12 层`）时 line1 不重复追加。
- `saved_at` 保留且始终显示在卡片右上（旧版在底部）；空槽不显示。
- 旧 key `save.info_fmt` 未删除、未使用（保留在 `data/i18n/*.json` 供兼容）。

---

## 3. 新 i18n key（`tools/i18n_src/v27_save.json`，17 个；zh/en 成对）

> 未改 `ui_additions.json` 与 `data/i18n/*.json`；**请主代理把该 fragment 合并进 `data/i18n/zh_CN.json` 与 `en.json`**（合并后 UI key 数 1396 → 1413）。其他 v2.7 子代理的 fragment 可一并合并。

### 卡片（11）
| key | zh | en |
|---|---|---|
| `save.card.line1_fmt` | `{date} · {place} · {level}` | `{date} · {place} · {level}` |
| `save.card.line1_floor_fmt` | `{date} · {place} · {level} · {floor}` | 同 zh |
| `save.card.place_floor_fmt` | `{place} · {floor}` | 同 zh |
| `save.card.level_fmt` | `Lv.{n}` | `Lv.{n}` |
| `save.card.floor_fmt` | `第 {n} 层` | `Floor {n}` |
| `save.card.line2_fmt` | `{party} · HP {hp}/{max_hp} · {playtime}` | 同 zh |
| `save.card.party_fmt` | `队伍：{names}` | `Party: {names}` |
| `save.card.party_empty` | `无` | `None` |
| `save.card.party_sep` | ` / ` | ` / ` |
| `save.card.playtime_fmt` | `游玩 {time}` | `Played {time}` |
| `save.card.saved_at_fmt` | `保存于 {time}` | `Saved {time}` |

### 地点（5）
| key | zh | en | 用途 / 参数 |
|---|---|---|---|
| `save.place.dungeon_fmt` | `镜界 · 第 {floor} 层` | `Mirror World · Floor {floor}` | 地牢/第 1 层存档；`{floor}` = `place_args.floor`（= `game.mirror_floor`） |
| `save.place.hall_daily_fmt` | `镜界大厅 · 第 {hall_floor} 层` | `Mirror Hall · Floor {hall_floor}` | 日常凌晨镜中大厅终端；`{hall_floor}` = `place_args.hall_floor`（= 顶层 `hall_daily_floor`） |
| `save.place.home_desk` | `林昼家的书桌` | `Lin Zhou's Desk` | 家书桌存档点（`HomeStage.DESK_POS`） |
| `save.place.garden` | `学校花园 · 小猫身旁` | `Garden · Cat` | 1 楼花园小猫存档点（`zone=="garden"`） |
| `save.place.unknown` | `未知地点` | `Unknown Place` | 缺失/未知 `place_key` 兜底 |

### 导入页（1）
| key | zh | en |
|---|---|---|
| `save.import_file_meta_fmt` | `{place} · {level} · HP {hp}/{max_hp} · {playtime}` | 同 zh |

### 旧 key 兼容
- 未改：`save.place.hall / save.place.home / save.place.day / save.place.floor1 / save.info_fmt / save.import_file_info_fmt / save.*` 全部保留。
- 示例渲染：
  - 第一天家书桌（Lv.3 / 第 1 层 / 顾清岚+夏栀 / HP 100/100 / 12:34）：
    - zh：`2009-03-01 · 林昼家的书桌 · Lv.3 · 第 1 层` / `队伍：顾清岚 / 夏栀 · HP 100/100 · 游玩 12:34`
    - en：`2009-03-01 · Lin Zhou's Desk · Lv.3 · Floor 1` / `Party: Gu Qinglan / Xia Zhi · HP 100/100 · Played 12:34`
  - 日常镜中大厅（镜界大厅第 12 层 / Lv.5 / 夏栀+周航 / HP 82/160 / 1:02:03）：
    - zh：`2009-03-03 · 镜界大厅 · 第 12 层 · Lv.5`（去重，不重复第 12 层） / `队伍：夏栀 / 周航 · HP 82/160 · 游玩 1:02:03`
    - en：`2009-03-03 · Mirror Hall · Floor 12 · Lv.5` / `Party: Xia Zhi / Zhou Hang · HP 82/160 · Played 1:02:03`
  - 地牢（place = `save.place.dungeon_fmt`）：`2009-03-05 · 镜界 · 第 12 层 · Lv.5` / `2009-03-05 · Mirror World · Floor 12 · Lv.5`
  - 旧档（无 level/party/play_seconds/max_hp）：`2009-03-01 · 林昼的家 · Lv.1` / `队伍：无 · HP 80/100 · 游玩 00:00`（若 `mirror_floor` 缺失为 0 则不显示楼层）。

---

## 4. `main.gd` 精确接线建议（主代理改；本模块不碰 main.gd）

### ① `play_seconds`（当前工作区 main.gd 已预接好，以下为核对 + 可选加固）

已存在且与本模块兼容的接线点：
- 变量：`scripts/boot/main.gd:114` `var _play_seconds := 0.0`（初值 0，旧档读为 0）。
- 累计：`_count_play_time()`（约 6724 行）与 `_process(_delta)`（约 6734–6737 行）：
  - 排除 `--ui-test` / `--story-test` / `--flow` / `--check-spawns` / `--shot-path`；排除 `STAGE_TITLE` / `STAGE_END` / `current_stage == ""`；排除 `_active_panel != ""`（设置/背包/状态/存档/商店等面板打开时不算）。
- 新游戏归零：`_start_chapter(idx)` 第 726 行 `_play_seconds = 0.0`（`_on_chapter_selected` / 标题开始新游戏 / 调试跳章节均走这里；回到标题不清零也安全，因为下一次新游戏会归零，读档会覆盖恢复）。
- 存档 payload 顶层：`_on_save_requested(slot)` 第 3984 行 `"play_seconds": float(_play_seconds)`（已在 `data` 字典内，`write_slot` 原样保存并进入导出文件）。
- 读档恢复：`_do_load_slot(slot)` 第 4040 行 `_play_seconds = maxf(0.0, float(d.get("play_seconds", 0.0)))`（旧档缺字段 → 0.0；JSON float 直接可用）。

可选加固（非必须，若希望「test/debug 模式完全不计」）：
- `_count_play_time()` 追加排除 `_debug_stage != "" or _debug_day != "" or _debug_chapter >= 0 or _debug_ending != "" or _auto_story or _auto_combat`；以及若把对话/过场视为暂停可再加 `or busy`（当前仅排除面板，对话仍计时）。
- 注意 `show_title()` 不必重置（下次 `_start_chapter`/`_do_load_slot` 会覆盖）；但若希望标题界面重新开始前不残留，可在 `show_title()` 里 `_play_seconds = 0.0`（不影响读档，因为读档随后恢复）。

### ② `_save_place_key()` 推荐返回值（当前 main.gd 3918–3927 行仍是旧 4 个 key）

当前：
```gdscript
func _save_place_key() -> String:
	if current_stage == STAGE_HALL:
		return "save.place.hall"
	if _daily3d_active or current_stage == STAGE_DAILY or current_stage == STAGE_STORY:
		return "save.place.day"
	if current_stage == STAGE_HOME:
		return "save.place.home"
	if current_stage == STAGE_FLOOR1 or current_stage == STAGE_DUNGEON:
		return "save.place.floor1"
	return "save.place.hall"
```
推荐（顺序重要：先具体场景，再 `_daily3d_active` 兜底）：
```gdscript
func _save_place_key() -> String:
	if current_stage == STAGE_HALL:
		if _hall_daily_active and _daily3d_active:
			return "save.place.hall_daily_fmt"   # → 镜界大厅 · 第 {hall_floor} 层
		return "save.place.hall"                 # → 镜中大厅
	if current_stage == STAGE_SCHOOL_ZONE:
		var zst := stage_obj as SchoolZoneStage
		if zst != null and zst.zone == "garden":
			return "save.place.garden"           # → 学校花园 · 小猫身旁
		return "save.place.day"                  # 其它分区（正常无存档点）兜底
	if current_stage == STAGE_HOME:
		return "save.place.home_desk"            # → 林昼家的书桌（唯一家存档点 HomeStage.DESK_POS）
	if current_stage == STAGE_DUNGEON or current_stage == STAGE_FLOOR1:
		# floor 参数用 game.mirror_floor（place_args.floor）；未到达过（<=0）时回退旧文案
		if GameState.mirror_floor > 0:
			return "save.place.dungeon_fmt"      # → 镜界 · 第 {floor} 层
		return "save.place.floor1"
	if _daily3d_active or current_stage == STAGE_DAILY or current_stage == STAGE_STORY:
		return "save.place.day"                  # → 临江 · 普通的一天
	return "save.place.hall"
```
- **SavePanel 如何用 `place_args`**：`slot_summary` 总是返回 `place_args = {"floor": game.mirror_floor, "hall_floor": 顶层 hall_daily_floor}`（旧档缺省 0）。SavePanel `_place_text()` 直接 `Loc.t(place_key, place_args)`：
  - `save.place.dungeon_fmt` 占位符 `{floor}` → `镜界 · 第 12 层`；卡片 line1 检测到已含 `第 12 层` → 不再追加，输出 `date · 镜界 · 第 12 层 · Lv.N`。
  - `save.place.hall_daily_fmt` 占位符 `{hall_floor}` → `镜界大厅 · 第 3 层`；正常流程 `_hall_daily_floor == GameState.mirror_floor`，同样去重。
  - `save.place.home_desk` / `save.place.garden` / `save.place.hall` / `save.place.day` 无占位符；若 `mirror_floor > 0`，line1 会在 `Lv.N` 后补 `· 第 N 层`（如 `林昼家的书桌 · Lv.3 · 第 5 层`）。
  - 保存 payload 不需要额外写 `place_args`（main 现有字段 `game` / `hall_daily_floor` 已足够）；若将来想传自定义地点参数，可再加顶层 `place_args` 字段并在 `_summary_from_data` 合并（目前未做）。
- 行为不变：`_save_place_key` 只影响摘要文案，不影响读档路由（读档仍按 `stage/home_flow/hall_state/...`）。

### ③ `--ui-test=saveflow` 建议增补断言（`_debug_save_flow_test`，9053 行起；现有断言语义全部保留）

1. **第一天家存档后（约 9074 行 `sum2`）**：
   - `sum2` 含全部新字段且类型正确：`int(sum2.get("level",0)) >= 1`、`sum2.get("mirror_floor") is float or int`（建议 `>= 0`）、`sum2.get("currency") is int`、`sum2.get("party_ids") is Array`、`sum2.has("play_seconds")`、`str(sum2.get("place_args", {}).get("floor","")) != ""`。
   - 若 main 已按推荐改 `_save_place_key`：`str(sum2.get("place","")) == "save.place.home_desk"`。
   - 卡片摘要（需 fragment 已合并）：`var lines := save_panel._summary_lines(sum2)`；`str(lines.get("line1",""))` 含 `"Lv."` 与 `date`；`str(lines.get("line2",""))` 含 `"HP "` 与 `"00:"`（游玩 0 秒）。
2. **日常镜中大厅存档（D 段约 9225–9235 行）**：
   - `sum2.get("hall_daily_active") == true`、`sum2.get("story_mode") == true`、`str(sum2.get("daily3d_phase","")) == "night_hall"`；
   - `(sum2.get("party_ids", []) as Array)` 同时含 `"xia_zhi"`、`"zhou_hang"`（保序去重）；
   - 若 main 按推荐改 `_save_place_key`：`place == "save.place.hall_daily_fmt"`、`int(sum2["place_args"]["hall_floor"]) == 3`；`_summary_lines(sum2).line1` 中 `"第 3 层"` 只出现 1 次（去重）。
3. **游玩时长（建议在 D 段存档前临时注入）**：
   - `var old_play := _play_seconds; _play_seconds = 3723.5` → `_on_save_requested(2)` → `absf(float(SaveSystem.slot_summary(2).get("play_seconds", -1.0)) - 3723.5) < 0.01`；原始 JSON 含 `"play_seconds": 3723.5`；`SaveSystem.format_playtime(3723.5) == "1:02:03"`；若 fragment 已合并，`_summary_lines(sum2).line2` 含 `"1:02:03"`；恢复 `_play_seconds = old_play`（测试模式 `_count_play_time()` 返回 false，不会自己累加）。
   - 纯函数断言：`format_playtime(0)=="00:00"`、`format_playtime(754)=="12:34"`、`format_playtime(3599)=="59:59"`、`format_playtime(3600)=="1:00:00"`、`format_playtime(-5)=="00:00"`。
4. **旧档兼容（建议用槽位 15 临时写入再恢复）**：
   - 复制当前 `dd2` → 删除 `play_seconds`、`game.level`、`game.party_ids`、`game.mirror_floor`、`game.currency`、`game.stats.max_hp`（也可设 `"version": 1` 并删 `game_version` 模拟 v1.7 档）→ `write_slot(15, old_d)`；
   - `var os := SaveSystem.slot_summary(15)`：`compatible == true`、`int(os.level) == 1`、`int(os.mirror_floor) == 0`、`int(os.currency) == 0`、`os.party_ids == []`、`float(os.play_seconds) == 0.0`、`int(os.max_hp) == 100`、`os.place_args.has("floor")`；
   - `SaveSystem.read_slot(15)` 不含被注入的默认字段（仍原样）；`check_save_data(old_d).ok == true`；`build_export_text(15)`/`parse_export_text` 仍通过；
   - 若 fragment 已合并：`_summary_lines(os)` 的 line1/line2 不崩溃且不含 `⟦`；`save_panel.open("save")` 后 `SlotCard_15` 存在且子节点正常。
5. **导出/导入列表新字段**：`list_export_files()` 的 `new_exports[0]` 含 `level/mirror_floor/place/place_args/hp/max_hp/party_ids/play_seconds`；旧格式导出（无这些字段）仍 `ok=true` 且默认 `level==1`、`mirror_floor==0`、`play_seconds==0.0`。
6. **布局烟测（轻量）**：`SlotCard_1` 的 `size.y == SavePanel.CARD_H`（124）；`SlotScroll` 的 `vs.max_value > vs.page + 1`（已有）；`save_panel._summary_lines` 在英文 locale 下不返回空串（可先 `Loc.set_locale("en")` 再断言，然后恢复 `zh_CN` 并写回 `settings.cfg` 的注意事项同现有测试）。

### ④ 旧档兼容验证点

- `slot_summary` 对旧档（无 `play_seconds` / `party_ids` / `level` / `max_hp` / `mirror_floor`）返回默认值（见第 1 节表），不抛错、不改磁盘原始 JSON。
- 旧 `place_key` 四个值 `save.place.hall/home/day/floor1` 仍可解析；`save.place.floor1` 文本不变（`镜界 · 第 1 层` / `Mirror World · Floor 1`）。
- `VERSION` 仍 2、`MIN_READABLE_VERSION` 仍 1；`version=1` 无 `game_version` 仍通过 `check_save_data`；更高 `version`/`game_version` 仍拒绝（`save.err_newer_version` / `save.err_newer_game`）——导出/导入版本校验未动。
- `read_slot` 返回原始字典（不会多出默认字段）；`write_slot` 只写原来的四个元字段；旧档读→存档（新写）时会自然补上 `play_seconds`（由 main payload 提供）。
- 不兼容卡（error 非空）仍显示错误文案与保存时间，且读档按钮禁用；空槽仍显示「空/Empty」，导出/读档禁用。
- 旧导入导出文件（`export_slot_*.json`，无 `play_seconds` 等）在导入页仍可选中、`ok=true`、导入成功；meta 行回退显示 `Lv.1 · HP x/100 · 游玩 00:00`。

---

## 5. 改动的文件

1. `scripts/autoload/save_system.gd`
   - `slot_summary` 改为调用 `_summary_from_data`；新增追加字段 + `format_playtime` + `_num_int/_num_float/_norm_party_ids`。
   - `list_export_files` 追加 8 个摘要字段（原有字段不变）。
2. `scripts/ui/save_panel.gd`
   - 卡片高度 124、面板 820×604、两行摘要 + 右上 saved_at、按钮坐标/字号重排；新增 `_summary_lines/_place_text/_place_display/_party_text/_playtime_text/_saved_at_text/_clip_label/_import_meta_text`。
   - 导入页新增 meta 行、错误换行与目标槽位区下移；保留 `ImportSlotGrid` 15 按钮与所有旧节点名。
3. `tools/i18n_src/v27_save.json`（新建，17 key，zh/en 成对）。
4. `tools/_agent_reports/v27_save.md`（本文件）。

## 6. 合并与后续

- **必须**：主代理把 `tools/i18n_src/v27_save.json` 合并进 `data/i18n/zh_CN.json` 与 `en.json`（可扩展 `tools/merge_i18n.py` 读取 `v27_*.json`，或一次性 Python 合并；合并后 `validate.py [i18n]` 应保持 PASS，zh/en 各 1413 key）。合并前卡片会显示 `⟦save.card.*⟧` 占位 key，但不会崩溃。
- 主代理按第 4 节改 `main.gd` 的 `_save_place_key()`（`play_seconds` 当前已接好，核对即可）。
- 本模块按指示**没有**运行 Godot / validate / saveflow；主代理合并 i18n 后请跑 `pipeline.py check` + `--ui-test=saveflow` + `--ui-test=nighttest` + `--ui-test=schooltest` 并截图复核卡片中文/英文布局。

## 7. 本地轻量自测（Python 静态检查，未运行 Godot）

- `tools/i18n_src/v27_save.json` 可解析：17 个 key，全部有非空 `zh`/`en`，与现有 `data/i18n/zh_CN.json` / `en.json` 无冲突；合并后 zh/en 占位符集合一致。
- `save_panel.gd` 中所有 `save.*` 字面量 key 在「旧 zh/en + fragment」并集里均存在（0 缺失）；`SaveSystem.*` 调用在 `save_system.gd` 中均存在（`SLOTS` 为常量）。
- 两文件括号 `() [] {}` 数量平衡；全部行使用 Tab 缩进（无空格缩进行，符合仓库规范）。
- `format_playtime` 对应规则样例：0→`00:00`、5→`00:05`、59→`00:59`、60→`01:00`、125.9→`02:05`、3599→`59:59`、3600→`1:00:00`、3723→`1:02:03`、负数/NaN/Inf→`00:00`。
