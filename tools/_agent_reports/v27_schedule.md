# v2.7 日程总表 / 年鉴增强 / 快进一致性 — 子代理报告

> 模块：`v2.7 迷宫日程节奏：日程总表 + 年鉴增强 + 快进一致性`
> 约束：未运行 Godot、未烘焙、未 git commit/push；只改了独占可改文件（另建 `tools/_agent_reports/v27_schedule.md`）。

## 0. 改动文件

| 文件 | 类型 | 说明 |
|---|---|---|
| `scripts/systems/schedule_plan.gd` | 新建 | `class_name SchedulePlan`：`day_plan` / `night_brief` / `format_plan` / `yearbook_lines` / `day_tag_text` / `clear_cache` |
| `scripts/ui/collection_panel.gd` | 修改 | 临江年鉴右侧详情：合并标签（节日/节气/假期/暑假/考试/关键日标题/关键日）+ 新增 `YearDetailSchedule` 日程附加行；点选增量刷新继续可用 |
| `scripts/ui/daily_loop_ui.gd` | 修改 | `_auto_day` 记录 `nightmod_*` flag、上学日三人好感走 `add_affection_daily`；`_do_skip` 摘要可追加 `schedule.skip.note` |
| `tools/i18n_src/v27_schedule.json` | 新建 | 53 个新 key（zh/en 成对）；`SchedulePlan.BUILTIN` 内置同文案中英回退（合并前也可显示） |
| `tools/_agent_reports/v27_schedule.md` | 新建 | 本报告 |

未改动：`ui_additions.json`、`data/i18n/*.json`、`main.gd`、`game_state.gd`、`date_events.gd`、剧本/flow/dialogue JSON。

---

## 1. SchedulePlan API 与返回 schema

文件：`scripts/systems/schedule_plan.gd`（`class_name SchedulePlan`, `extends RefCounted`）。全部静态函数、只读、无副作用、不改存档、不依赖 `main`；通过 `Engine.get_main_loop().root.get_node_or_null("TimeSystem"/"GameState"/"Loc")` 访问 autoload（避免 `--check-only` 标识符问题）。直接使用的 `class_name` 仅 `NightModifier` / `DailyVariation` / `StoryCond`。

### 1.1 `static func day_plan(date_str: String) -> Dictionary`

缺省/空串：使用 `TimeSystem.date_str()`（无 TimeSystem 时 `2009-03-01`）。返回键：

| key | 类型 | 说明 |
|---|---|---|
| `date` | String | `YYYY-MM-DD` |
| `weekday` | int | 1..7（1=周一，7=周日） |
| `day_kind` | String | `school` / `weekend` / `holiday` / `summer` |
| `exam_kind` | String | `""` / `midterm` / `final` / `monthly` |
| `is_holiday` | bool | 是否法定假日 |
| `event_name` | String | `TimeSystem.event_name` 原文（节日/节气/假期名；空串表示无） |
| `key_day_id` | String | `TimeSystem.key_day_id`（如 `c3_04`；缺失时回退 flow day id）；无则 `""` |
| `is_key_day` | bool | `key_day_id != ""` |
| `title` | String | 关键日标题（当前 Loc 语言；无则 `""`） |
| `title_zh` / `title_en` | String | 关键日标题中/英（来自 `flow_vol*.json` 首个 `steps[].title[0]`；`title.xxx` 这类 key 走 i18n；中文原文用 `flow_en.json` 映射） |
| `title_key` | String | flow 原始标题文本/ key |
| `is_festival` / `is_solar_term` | bool | 是否在 `festivals` / `solar_terms` |
| `weather_id` | String | `sunny/cloudy/rain/windy`（`DailyVariation.weather_id`） |
| `weather_key` | String | `weather.<id>` |
| `weather_name` | String | 当前 Loc 语言天气名（`_tr`） |
| `night_mod` | String | `normal/surge/quiet/echo`（如果已有 `nightmod_val_<date>` flag 用它，否则 `NightModifier.roll_for_date`；确定性一致） |
| `night_mod_key` | String | `NightModifier.display_key`（如 `nightmod.surge`） |
| `night_mod_desc_key` | String | `NightModifier.desc_key`（如 `nightmod.desc.surge`） |
| `focus_id` | String | 今日契合角色 id（见 1.4） |
| `fixed_events` | Array[Dictionary] | `[{id, phase, scene, played: bool, family_night: bool, cond_ok: bool}]`；任意日期可查，匹配 `data/daily/date_events.json` 的 `date`；`played` 读 `GameState.get_flag("ev_<id>")`；`cond_ok` 用 `StoryCond.check` |
| `friend_windows` | Array[Dictionary] | `[{char_id, done, total, next_id, state, need_aff, cur_aff, from, to, place, cond_ok, expired}]`（见 1.5） |
| `slots_summary` | Array[Dictionary] | 可选概要：`[{id, title_key[, exam]}]`，静态规则对应 `DailyLoopUI._build_slots`（`slots_for_date` 非 static，未实例化调用） |

### 1.2 `static func night_brief(date_str: String) -> Dictionary`

只读；**不调用** `GameState.climb_today()`（它会在跨天时顺手清零 `mirror_climb_count`），而是直接读 `mirror_climb_date` / `mirror_climb_count` 字段；不属于该日期的计数按 0 算。`climb_limit` 从 GameState 脚本常量 `CLIMB_LIMIT` 读取（缺省 20）。

返回：`{date, night_mod, night_mod_key, night_mod_desc_key, sleep_grade, sleep_exhausted, climb_used, climb_limit, remaining}`。
- `sleep_grade`：`GameState.sleep_grade()`（否则 `grades.sleep`），如 `B`。
- `sleep_exhausted`：`GameState.is_sleep_exhausted()`（`D-`）。
- `climb_used`：`mirror_climb_date == date_str ? clamp(mirror_climb_count, 0, limit) : 0`。
- `remaining = max(0, limit - used)`。

### 1.3 `static func format_plan(plan: Dictionary, loc: String = "zh_CN") -> String`

给 `--schedule[=YYYY-MM-DD]` 调试打印的多行文本；`loc` 支持 `zh_CN` / `en`（不依赖当前 Loc）。输出示例（2009-05-24 周日，zh_CN）：

```
日程总表 2009-05-24 周日
类型：周末
标签：第 20 层 · 碎镜守卫 · 关键日
关键日：c3_04 · 第 20 层 · 碎镜守卫
天气：晴
今晚镜界：平常之夜 —— 一切如常
今日契合：周航（好感获取 +50%）
今日爬塔：0/20 层（剩余 20）· 睡眠评级 B
固定事件：无
伙伴支线：
  - 夏栀：日期已过（2009-03-15 ~ 2009-04-30，需好感 25，当前 30）
  - 周航：日期已过（2009-03-10 ~ 2009-04-30，需好感 20，当前 20）
  - 顾清岚：还差好感（2009-04-15 ~ 2009-06-01，需好感 30，当前 20）
  - 沈砚：日期未到（2009-09-25 ~ 2009-10-20，需好感 6，当前 0）
行程：上午 · 放学后 · 夜间 · 夜间 · 凌晨
```

（`策略：title` 行、`schedule.log.*` 文案均由 `v27_schedule.json` + 内置回退提供；固定事件行含 `已触发/待触发/条件未满足（家庭事件夜）`。）

### 1.4 `focus_id` 取法

1. 若 `GameState.has_method("affection_focus_for_date")` → `call(ds)`（支持返回 String / Dictionary `{id|focus_id|focus}` / Array）；
2. 否则（或返回空/非法）：读 `data/affection.json` 的 `weekday_focus`（支持 `{"1": "gu_qinglan"}`、`{1: ...}`、或 7 元素数组）；按星期取配置目标；
3. 合法性：不能是父母（`lin_yue` / `su_qing`）、必须在 `targets` 非父母列表中；`lu_zhao` 未解锁时不可用（`GameState.party_unlocked("lu_zhao")` 或 flag `lu_zhao_joined`）；
4. 配置目标不可用时，按 GameState 同款回退顺序：从 `targets` 非父母列表里找配置目标的下一个可用目标（无配置时从第一个可用开始）；无数据再回退 `["gu_qinglan","xia_zhi","zhou_hang"]`；仍无则 `""`。

### 1.5 `friend_windows` 状态机（严格链）

数据：`data/daily/friend_events.json`。每个角色链按数组顺序：
- `once_flag` 缺省 → `fe_<id>_done`；
- 已置位节点计入 `done` 并继续；遇到**第一个未完成节点**即停止（后面的节点不评估，避免越过链）；
- 所有节点完成 → `state="done"`, `next_id=""`；
- 首未完成节点：
  - `cond` 不成立 / 节点数据畸形 → `state="locked_prev"`；
  - 日期不在 `[from, to]` → `state="waiting_date"`，并带 `expired = (to != "" and ds > to)`；
  - 当前好感 `< min_aff` → `state="waiting_aff"`；
  - 否则 → `state="ready"`；
- 字段 `done/total/next_id/need_aff/cur_aff/from/to/place/cond_ok/expired` 全部给出；缺数据/坏 JSON 静默返回空或跳过坏链。

### 1.6 `static func yearbook_lines(date_str: String) -> Array`

当前 Loc 语言（缺省 `zh_CN`）的字符串行数组，供 CollectionPanel 详情追加。顺序：
1. 今晚镜界词条（永远有）：`今晚镜界：镜潮之夜 —— 敌人更强、镜币更多` / `Tonight's mirror: Mirror Surge Night — stronger foes, more coins`
2. 今日契合（有 `focus_id` 时）：`今日契合：夏栀（好感获取 +50%）` / `Today's focus: Xia Zhi (+50% affinity gain)`
3. 伙伴支线摘要（有不空窗口时，只显示状态**不剧透内容**，优先级）：
   - 有 `ready` → `可推进：夏栀、周航的伙伴支线` / `Side story ready: Xia Zhi, Zhou Hang`
   - 否则有 `waiting_aff` → `还差好感：顾清岚（20/30）` / `Needs more affinity: Gu Qinglan (20/30)`
   - 否则全部 `done` → `伙伴支线：已全部完成` / `Side stories: all complete`
   - 否则有未过期 `waiting_date` → `伙伴支线：周航（2009-03-10 起）` / `Side story: Zhou Hang (from 2009-03-10)`
   - 否则有 `expired` → `伙伴支线：夏栀 已错过` / `Side story: Xia Zhi — window passed`
4. 固定事件（该日期在 `date_events` 有匹配时一行）：
   - 全部已触发：`今日固定事件：已触发（1/1）`
   - 有待触发：`今日固定事件：待触发（1 件）` / `今日固定事件：待触发（1 件 · 家庭事件夜）`
   - 既有已触发又有待触发：`今日固定事件：已触发 1/2 · 待触发 1 件`
   - 条件都不满足：`今日固定事件：条件未满足`

中文/英文内置回退均在 `SchedulePlan.BUILTIN`；`key 缺失` 不会出现 `⟦ ⟧`（新 key 有内置；`char.*.name`/`event.*` 有兜底）。

### 1.7 `static func day_tag_text(date_str: String, loc: String = "") -> String`（新增辅助，给年鉴标签用）

合并标签（` · ` 连接，关键日标题优先放最前，避免单行省略时把标题截掉）：
- 普通日：无 tag → `""`；节气 `惊蛰 · 节气`；节日 `妇女节 · 节日`；假日 `劳动节 · 假期`；暑假 `暑假`；
- 考试日：`期中考试`（若同日关键日标题重复则去重 + `关键日`）；例 4/19：`期中考试 · 关键日`
- 关键日：标题在前，例 5/24：`第 20 层 · 碎镜守卫 · 关键日`；4/4：`清明 · 节气 · 假期 · 关键日`；8/26：`8月26日 · 七夕夏夜祭 · 七夕 · 节日 · 暑假 · 关键日`（英文长标签在 UI 单行省略，标题优先显示）
- 事件名走 `event.<原文>` i18n，缺失回退原文；中文标题若含事件名则不重复事件。

### 1.8 `static func clear_cache() -> void`

清空进程内只读 JSON / i18n / flow / 日历缓存（热更新或测试用，正常流程无需调用）。

---

## 2. yearbook_lines 文案示例（zh / en）

（按当前默认存档数据无 flag 预演；实际游戏中 `played` / 好感 / 伙伴支线 flag 会改变状态行。）

| 日期 | zh_CN | en |
|---|---|---|
| 2009-03-02 | 今晚镜界：安静之夜 —— 每个镜室少一只怪物<br>今日契合：顾清岚（好感获取 +50%）<br>伙伴支线：周航（2009-03-10 起） | Tonight's mirror: Quiet Night — one fewer monster per room<br>Today's focus: Gu Qinglan (+50% affinity gain)<br>Side story: Zhou Hang (from 2009-03-10) |
| 2009-03-15 | 今晚镜界：平常之夜 —— 一切如常<br>今日契合：周航（好感获取 +50%）<br>可推进：夏栀、周航的伙伴支线 | Tonight's mirror: Ordinary Night — calm as usual<br>Today's focus: Zhou Hang (+50% affinity gain)<br>Side story ready: Xia Zhi, Zhou Hang |
| 2009-04-11 | 今晚镜界：回音之夜 —— 深处低语、镜币略增<br>今日契合：顾清岚（好感获取 +50%）<br>可推进：夏栀、周航的伙伴支线<br>今日固定事件：待触发（1 件） | Tonight's mirror: Echo Night — whispers below, slightly more coins<br>Today's focus: Gu Qinglan (+50% affinity gain)<br>Side story ready: Xia Zhi, Zhou Hang<br>Fixed event today: pending (1) |
| 2009-06-13 | 今晚镜界：镜潮之夜 —— 敌人更强、镜币更多<br>今日契合：顾清岚（好感获取 +50%）<br>伙伴支线：沈砚（2009-07-20 起）<br>今日固定事件：待触发（1 件 · 家庭事件夜） | Tonight's mirror: Mirror Surge Night — stronger foes, more coins<br>Today's focus: Gu Qinglan (+50% affinity gain)<br>Side story: Shen Yan (from 2009-07-20)<br>Fixed event today: pending (1 · family night) |
| 2009-05-24 | 标签：第 20 层 · 碎镜守卫 · 关键日<br>今晚镜界：平常之夜 —— 一切如常<br>今日契合：周航（好感获取 +50%）<br>还差好感：顾清岚（20/30） | Tag: Floor 20 · Shard Guardian · Key day<br>Tonight's mirror: Ordinary Night — calm as usual<br>Today's focus: Zhou Hang (+50% affinity gain)<br>Needs more affinity: Gu Qinglan (20/30) |

---

## 3. CollectionPanel 临江年鉴改动（`scripts/ui/collection_panel.gd`）

保持原节点名不变：`YearbookListPanel` / `YearScroll` / `YearList` / `YearRow_<date>` / `YearbookDetailPanel` / `YearDetailDate` / `YearDetailTag` / `YearDetailCity` / `YearDetailSchool`；新增 `YearDetailSchedule`。254 行列表、滚动恢复、`_year_rows` 缓存、点选增量刷新 `_refresh_year_detail()`（v2.5）全部保留并扩展。

### 3.1 布局（1280×720，CONTENT_Y=162，CONTENT_H=534）

| 区域 | v2.5 | v2.7 |
|---|---|---|
| 左列表面板 | x=36, w=700 | x=36, **w=640** |
| `YearScroll` | (14,14) 672×506 | (14,14) **612×506** |
| 列表行 | 640×54 | **580×54** |
| 右详情面板 | x=752, w=492 | **x=692, w=552**（右边距 36） |
| 日期 `YearDetailDate` | (24,18) fs30 w444 | (24,14) fs30 w504 |
| 标签 `YearDetailTag` | (24,60) fs20 w444 | (24,56) **fs18 w504** + `clip_text`/省略；关键日/考试用亮金 `Color(1.0,0.8,0.36)` |
| 分隔线 | y=94 w444 | y=90 w504 |
| 城市气息标签/正文 | (24,106)/(24,134) fs21 w444 h132 | (24,98)/(24,124) **fs21 w504 h108** |
| 校园一句标签/正文 | (24,282)/(24,310) fs21 w444 h132 | (24,236)/(24,262) **fs21 w504 h108** |
| 日程附加行 `YearDetailSchedule` | 无 | **(24,376) fs16 w504 h142**，`line_spacing=1`，颜色 `(0.8,0.9,1.0)` |
| 底部装饰提示 `collect.yearbook_hint` | (24,464) h54 | **移除**（给日程行腾位置；该节点无 name，非功能节点） |

- 文本宽度 504 时英文最长 city/orig 按估算最多 4 行（原 444 宽度有两例 5 行），h108 容纳 4 行 21px（约 104px）；日程行按样例 EN 最多 5 行（约 105px），h142 有余量。
- 空日期状态：`collect.yearbook_empty` 居中标签 width 改为 504。

### 3.2 刷新逻辑

- `_build_yearbook()` 初始设置：`_year_tag_text(ds2)`、`_year_tag_color(ds2)`、`_schedule_text(ds2)`。
- `_refresh_year_detail()` 增量刷新（点选行不重建 254 行）同步更新 `YearDetailTag`（文本+颜色）、`YearDetailCity`、`YearDetailSchool`、`YearDetailSchedule`。
- `_rebuild()` / `_build_yearbook()` 会把 `_year_schedule_label = null` 重置；locale 切换时仍走整体 `_rebuild()`，标签与日程行随 `Loc` 自动变语言。
- 新增私有辅助：`_year_tag_text(ds)`、`_year_tag_color(ds)`、`_schedule_text(ds)`（委托 `SchedulePlan`）。

---

## 4. DailyLoopUI 快进一致性与好感 effect 分析

### 4.1 `_auto_day(ds)`（`scripts/ui/daily_loop_ui.gd:492-511`）

保留原奖励：父母各 +2（`add_parent_affection` 封顶规则不变）、`iq+1`、镜币 +12、`mirror_floor+1`（上限 195）、考试日 `iq+1`、`daily_auto_<ds>=true`。新增/改动：

```gdscript
# v2.7 快进一致性：按日期确定性记下当晚镜界词条（与 main._enter_mirror_dungeon 同 flag 格式/取值）
GameState.set_flag("nightmod_" + ds, true)
GameState.set_flag("nightmod_val_" + ds, NightModifier.roll_for_date(ds))
...
if kind == "school":
	# v2.7 今日契合：用日常好感入口（带 1.5 倍向上取整；旧版 GameState 回退原 add_affection）
	for cid in ["gu_qinglan", "xia_zhi", "zhou_hang"]:
		if GameState.has_method("add_affection_daily"):
			GameState.add_affection_daily(cid, 1, ds)
		else:
			GameState.add_affection(cid, 1)
```

`main._on_daily_skip_pressed()`（`main.gd:6173+`）循环调用 `daily_loop._auto_day(ds)` 时自动生效；无需改 `main.gd`。

### 4.2 `_do_skip` 摘要（`daily_loop_ui.gd:484-486`）

旧面板快进摘要末尾追加：若 `Loc.has_key("schedule.skip.note")` → `"\n" + Loc.t("schedule.skip.note")`（`自动安排的日子也按当天日程与镜界词条记档。` / `Auto-planned days follow each day's schedule and night modifier too.`）。合并 i18n 前 key 缺失会自动跳过，不影响旧测试。`main._on_daily_skip_pressed` 的黑屏摘要（`main.gd:6206-6214`）未改；建议主代理如需一致，在 `txt +=` 处追加同一 key。

### 4.3 DailyLoopUI 选项中涉及日常好感的位置（分析，未改它们）

`_build_slots(ds)` 里的 `effect` 最终由 `GameState.apply_effect` 结算（旧面板 `_select_choice` 直接 `apply_effect`；3D 日常由 `main._daily3d_play_slot_choice` 构造对话选项 → `DialogueUI._on_choice_pressed` → `GameState.apply_effect`）。

| 行号（当前） | 时段/选项 | effect | 类别 |
|---|---|---|---|
| 211 | 上学日 `morning.talk_school` | `parent_aff.lin_yue +2` | 父母（不受今日契合影响） |
| 213 | 上学日 `morning.ask_work` | `parent_aff.lin_yue +1` | 父母 |
| 260 | 考试日 `morning.talk_school` | `parent_aff.lin_yue +2` | 父母 |
| 292 | 周末/假日 `morning.help` | `parent_aff.su_qing +2, lin_yue +1` | 父母 |
| 301 | 周末/假日 `after_school.home` | `parent_aff.su_qing +1, lin_yue +1` | 父母 |
| 303 | 周末/假日 `after_school.social` | **`affection.gu_qinglan/xia_zhi/zhou_hang +1`** | 非父母（唯一日常 `affection` 选项） |
| 316/318/320 | 周末 `night_mom.talk/help/quiet` | `parent_aff.su_qing +2/+2/+1` | 父母 |
| 331 | 周末 `night_activity.family` | `parent_aff.lin_yue +1, su_qing +1` | 父母 |
| 旧面板 `_select_choice` 383/389 | 直接 `GameState.apply_effect(eff)`（explore 分支也先结算 effect 再发信号）；`town` 选项无 effect | — | — |
| 3D 日常 `main.gd:5303-5307` | `_daily3d_play_slot_choice` 已（v2.7）把选项里的 `affection` 字典改名为 `affection_daily` 再交给对话结算 | 今日契合 ×1.5（向上取整，+1→+2） | **3D 日常已覆盖** |
| 晚自习 `main.gd:4894-4895` | `_after_talk` 已（v2.7）走 `add_affection_daily(id,1,date)` | 今日契合 ×1.5 | **已覆盖** |
| `DailyVariation` 池 | `home/weekend` 少数事件带 `parent_aff`；`MORNING_EXTRAS/WEEKEND_EXTRAS` 部分 `parent_aff`；其余 stat；由 `main._daily3d_play_var_line` / 选项 effect 结算 | 父母/属性 | 无需改 |

结论：非父母日常好感仅 `after_school.social`（周末）与晚自习闲聊（`main._after_talk`）；3D 流程已有转换/新入口。旧面板 `_select_choice` 的 `activity` 不转换但正常流程不再打开旧面板，风险低。**提醒**：`main._debug_daily3d_flow_test` 的 2009-03-03（周二，契合=夏栀）晚自习断言 `aff_value("xia_zhi") == aff0 + 1`（`main.gd:8124`）现在会因 ×1.5 向上取整变成 +2，需主代理更新旧测试期望（或确认已同步）。

---

## 5. main.gd 需接线点与建议代码

> 以下均为建议（本模块未改 `main.gd`）；行号以当前工作区为准。

### 5.1 `--schedule[=YYYY-MM-DD]` 调试打印（**当前工作区 main.gd 已接线，无需重复加**）

核对当前 `main.gd`：变量 `_debug_schedule` / `_debug_schedule_set`（165-166 行）、参数解析（320-325 行 `--schedule` / `--schedule=`）、`_ready()` 分支（345-352 行调 `SchedulePlan.day_plan(sched_ds)` + `SchedulePlan.format_plan(sched_plan, Loc.locale)` 后 `get_tree().quit()`）已存在，API 与本实现一致。

唯一注意点：`--schedule` 不带日期时当前取 `TimeSystem.date_str()`；在 `_ready()` 这一步（`TimeSystem.begin()` 之前）`TimeSystem.index` 默认是 0 → 返回 `2009-01-01`（不是 3/1）。建议主代理改为：
```gdscript
if sched_ds == "":
	sched_ds = _debug_day if _debug_day != "" else (TimeSystem.date_str() if TimeSystem.active else TimeSystem.START_DATE)
```
（或直接约定 `--schedule` 需显式日期。）

### 5.2 凌晨 2:47 二选一文案用 `night_brief`

`main._daily3d_night_choice()`（约 5647-5675 行）在 `lines` 组装处：
```gdscript
var nb := SchedulePlan.night_brief(TimeSystem.date_str())
var mod := str(nb.get("night_mod", "normal"))
var hint := Loc.tf("schedule.night.brief_fmt", {
	"mod": Loc.t(NightModifier.display_key(mod)),
	"remaining": int(nb.get("remaining", 0)),
	"limit": int(nb.get("climb_limit", GameState.CLIMB_LIMIT)),
})
var lines: Array = [
	{"speaker": "narration", "text": Loc.t("ui.daily.night.choice_prompt"), "key": "ui.daily.night.choice_prompt"},
	{"speaker": "narration", "text": hint, "key": "__raw"},
	{"choice": choices},
]
```
也可把 `schedule.night.choice_hint_fmt`（`"{mod} · 今日爬塔剩余 {remaining}/{limit} 层"`）放进 `choice_go` 文案或 HUD 提示。`night_brief` 只读，不会提前把当天爬塔计数归零。

### 5.3 标题副标题（每天开场 / 天气 / 晚间词条）

`main._daily3d_title_sub()`（约 5193-5198 行）当前是 `TimeSystem.time_text() + " · " + DailyVariation.weather_name(date)`。建议：
```gdscript
func _daily3d_title_sub() -> String:
	var base := TimeSystem.time_text()
	if not _daily3d_active or _daily3d_date == "":
		return base
	var p := SchedulePlan.day_plan(_daily3d_date)
	var sub := str(p.get("weather_name", ""))
	if _daily3d_phase == "night_home" or _daily3d_phase == "night_hall" or _daily3d_phase == "night_dungeon":
		var nb := SchedulePlan.night_brief(_daily3d_date)
		sub = Loc.tf("schedule.night.brief_fmt", {
			"mod": Loc.t(NightModifier.display_key(str(nb.get("night_mod", "normal")))),
			"remaining": int(nb.get("remaining", 0)),
			"limit": int(nb.get("climb_limit", GameState.CLIMB_LIMIT)),
		})
	return base + " · " + sub
```
白天也可把今日契合追加在标题副标题（`SchedulePlan.day_plan(date).focus_id` + `schedule.yearbook.focus_fmt`），但注意标题卡宽度与英文长度。

### 5.4 大厅目标 / HUD 剩余层数

- 大厅（`_enter_daily_hall` / `_update_hall_objective` / `ActionHUD` 提示）或地牢 `_dungeon_update_objective(st)` 可追加：
```gdscript
var nb := SchedulePlan.night_brief(TimeSystem.date_str())
var climb_txt := Loc.tf("schedule.hud.climb_left_fmt", {
	"remaining": int(nb.get("remaining", 0)),
	"limit": int(nb.get("climb_limit", GameState.CLIMB_LIMIT)),
})
# 例：action_hud.set_prompt(Loc.tf("obj.hall.daily_tower_fmt", {...}) + "　" + climb_txt)
# 或 action_hud.toast(climb_txt, Color(0.85, 0.92, 1.0)) 在进入地牢时
```
- 地牢层标题（`_enter_mirror_dungeon` 里 `hud.title_card`：
  - 现有 `dungeon.title_fmt`（第 {n} 层）、`dungeon.subtitle_fmt`（{theme} · 第 {n} 层）可继续使用；
  - 若新层区标题要带今晚词条/剩余层数，直接用上方 `climb_txt` / `Loc.t("schedule.night.brief_fmt", ...)` 作为副标题第二段；若要独立 key，建议主代理补 `schedule.dungeon.sub_fmt`（zh：`{theme} · 第 {n} 层 · {climb}` / en：`{theme} · Floor {n} · {climb}`），并把 `{climb}` 填 `climb_txt` 或 `Loc.t(display_key)`。
- 已在本片 `v27_schedule.json` 提供的可直接用 key：`schedule.hud.climb_left_fmt`、`schedule.night.choice_hint_fmt`、`schedule.night.brief_fmt`。

### 5.5 其他建议接线

- `--stage=collection` / `--panel=collection --tab=yearbook` 截图验证年鉴详情（现有 `--panel=collection` 已支持）。
- `main._on_daily_skip_pressed` 黑屏摘要（约 6208-6214）可追加 `Loc.t("schedule.skip.note")` 与 `DailyLoopUI._do_skip` 对齐（可选）。
- 将来若把 `--schedule` 加入 `tools/pipeline.py` 的 debug 命令，可纯文本比对回归。

---

## 6. i18n

- 新文件：`tools/i18n_src/v27_schedule.json`（53 key，`{"key":{"zh":"…","en":"…"}}`，无与现有 `ui_additions.json`/`zh_CN.json` 冲突的 key）。
- 合并方式（主代理执行）：把 `v27_schedule.json` 合并进 `tools/i18n_src/ui_additions.json` 后跑 `python tools/merge_i18n.py`，或直接按 `merge_i18n.py` 逻辑把本片写入 `data/i18n/zh_CN.json` + `data/i18n/en.json`。
- 在合并前，`SchedulePlan._tr` 已用 `SchedulePlan.BUILTIN`（与片文件逐字一致）兜底，中英文均可显示；`DailyLoopUI._do_skip` 的附加说明在合并后才出现（`Loc.has_key` 判断，缺失自动跳过）。
- key 分组：`schedule.log.*`（13）、`schedule.kind.*`（4）、`schedule.badge.*`（4）、`schedule.night.*_desc`（4）+ `schedule.night.{brief,choice_hint}_fmt`（2）、`schedule.yearbook.*`（12）、`schedule.friend.*`（8）、`schedule.fixed.*`（5）、`schedule.hud.climb_left_fmt`、`schedule.skip.note`。
- 英文自然短句，无占位符不匹配（已脚本核对 zh/en 占位符集合一致）。

---

## 7. 测试建议（主代理跑 Godot 侧）

1. **轻量 Python（已做）**：
   - `zcode-python -c "import json;json.load(open('tools/i18n_src/v27_schedule.json',encoding='utf-8'))"`（JSON 合法）；
   - 脚本核对 `BUILTIN` 与片文件 53 key 完全一致、zh/en 占位符一致；GDScript 文件无行首空格缩进、括号平衡。
2. **调度打印**（接线后）：
   - `--schedule` / `--schedule=2009-03-02` / `2009-04-04` / `2009-04-11` / `2009-04-19` / `2009-05-24` / `2009-06-13` / `2009-07-01` / `2009-11-09`；
   - 加 `--locale=en` 重复，检查无 `⟦`、英文行数/占位符；
   - 用 `--schedule=2009-04-19` 验证 `day_kind=weekend`（周日）但 `exam_kind=midterm`、标签 `期中考试 · 关键日`。
3. **年鉴 UI**：
   - `--panel=collection --tab=yearbook` 截图 zh/en；
   - 重点检查：2009-05-17 / 2009-03-04（最长英文 city/orig，4 行内）；2009-04-11 / 2009-06-13（英文 5 行日程）；2009-08-26（最长标签省略后关键日标题仍可见）；点选不同日期确认增量刷新（不重建 254 行）且标签/日程行同步变化。
   - 可选自动断言：`CollectionPanel._year_schedule_label.text` 对今天包含 `今晚镜界：`；`select_date("2009-04-04")` 后 tag 包含 `清明`/`Qingming`。
4. **快进**：
   - `--ui-test=daily3dflow`（6/29 → 7/1 跳过 6/30）：断言 `GameState.get_flag("nightmod_2009-06-30") == true`、`nightmod_val_2009-06-30 == NightModifier.roll_for_date("2009-06-30")`；以及 2009-06-30（周二，契合夏栀）三人好感增长中 `xia_zhi` +2、`gu_qinglan` +1、`zhou_hang` +1（按 `add_affection_daily` 向上取整）；
   - 注意旧断言 `main.gd:8124`（3/3 晚自习 `xia_zhi == aff0+1`）与其他子代理的 `_talk_to` 改动可能冲突，需同步。
5. **只读/无副作用**：
   - 在固定 `TimeSystem.date_str()` 下先记录 `GameState.mirror_climb_date/mirror_climb_count`，调用 `SchedulePlan.night_brief()` 再比对字段未变；
   - 调 `SchedulePlan.clear_cache()` 后重复 `day_plan` 结果一致。
6. **validate / pipeline**：合并 i18n 后 `zcode-python tools/pipeline.py check`；重点看 `--check-only` 对 `schedule_plan.gd` 的输出（本文件未直接使用 autoload 标识符）。

---

## 8. 风险与已知限制

1. **未运行 Godot**：GDScript 语法/运行时只能靠人工核对 + 主代理 validate；已检查缩进（全 Tab）、括号平衡、静态类型写法、API 名称与现有 `GameState`（`affection_focus_for_date` / `add_affection_daily` 已存在于当前工作区）与 `TimeSystem` / `NightModifier` / `DailyVariation` / `StoryCond` 一致。
2. **年鉴布局**：为了展示日程行，右侧详情 492→552、左侧列表 700→640、city/school 高度 132→108、移除了无 name 的装饰提示 `collect.yearbook_hint`。按估算英文最长 4 行 city/orig、5 行 schedule 可容纳；若实际像素字体行高更大导致 4 行溢出，可微调 `h108`/`h142` 或把 `YearDetailSchedule` 字体降到 15。请务必截 2009-05-17（英文长 city）与 2009-06-13（英文 5 行）复核。
3. **标签长度**：英文合并标签最长可到 84 字符，`YearDetailTag` 使用 `clip_text + ellipsis` 单行显示；已把关键日标题排最前，尾部 badge 可能被省略，但不会溢出/盖住分隔线。
4. **`slots_summary` 为静态近似**：`DailyLoopUI.slots_for_date` 是非 static 实例方法，未通过 main 实例调用；按 `day_kind + exam` 规则返回，与 `_build_slots` 的时段 id 一致（4/19 周日+期中按 `weekend` 分支，与旧面板实际行为一致）。动态每日特殊选项（`DailyVariation` 追加项）不包含在 `slots_summary` 内。
5. **`day_kind` / 关键日**：4/19 等周日考试/关键日以 `TimeSystem.day_kind` 为准（`weekend`），但 `exam_kind`、`is_key_day`、标题照常给出；年鉴标签/日程行已按字段独立显示。
6. **缓存**：`_json_cache` / `_i18n_cache` / `_flow_titles` 是进程级静态缓存；运行期不会改数据文件，无影响；若测试热改 JSON 需先 `SchedulePlan.clear_cache()`。
7. **伙伴支线展示**：年鉴只显示一行优先级摘要（可推进 > 还差好感 > 全部完成 > 日期未到 > 已错过），不剧透场景/内容；`format_plan` 里列出全部窗口（含 `place`、`from ~ to`、`need/cur`）。
8. **`night_brief` 的爬塔计数**：依赖 `mirror_climb_date` / `mirror_climb_count` 字段；若读旧存档字段缺失或日期不匹配按 0 算（与 `climb_today()` 语义一致，但不产生清零副作用）。`climb_limit` 优先读 GameState 脚本常量 `CLIMB_LIMIT`。
9. **未导出/未提交**：按要求未运行 Godot、未烘焙、未 commit/push；新脚本 `schedule_plan.gd` 的 `.uid` 将由主代理 import 时生成。
