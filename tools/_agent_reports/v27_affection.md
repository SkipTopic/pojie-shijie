# v2.7 好感 rank 与事件模块报告（子代理）

> 范围：`data/affection.json`、`scripts/autoload/game_state.gd`、`scripts/systems/story_cond.gd`、
> `scripts/systems/date_events.gd`、`scripts/ui/affection_toast.gd`、`scripts/ui/social_panel.gd`、
> `scripts/ui/teammate_panel.gd`、`tools/check_story_data.py`、`tools/i18n_src/v27_affection.json`（新建）、本报告。
> 未改 `main.gd` / `daily_loop_ui.gd` / `dialogue_ui.gd` / 任何 dialogue·flow JSON / `data/i18n/*.json` / `ui_additions.json`；
> 按指示未运行 Godot、未烘焙、未 git commit/push。只做了 Python 静态/JSON/数据校验与边界核对（见第 8 节）。

---

## 1. 改动摘要

| 文件 | 改动 |
|---|---|
| `data/affection.json` | 新增 `rank_thresholds`（10 档 `[0,10,20,30,40,50,60,70,80,100]`）、`rank_names_key`（`aff.rank.1..10`）、`weekday_focus`（周一至周日 → gu_qinglan / xia_zhi / zhou_hang / shen_yan / xia_zhi / gu_qinglan / zhou_hang）。`targets` 与 `rank_bonus` 数值原样保留。 |
| `scripts/autoload/game_state.gd` | 关系等级改 10 档派生（不改原始好感）；战斗加成按旧 5 档映射（20/40/60/80 边界数值与旧版完全一致）；新增 `affection_rank_up` 信号；新增 `aff_rank_name_key` / `aff_rank_progress` / `aff_rank_max` / `aff_rank_for_value` / `aff_tier` 等；新增今日契合（`affection_focus_for_date` / `affection_boost_mul` / `add_affection_daily`）；`apply_effect` 新增可选 `affection_daily` 效果键。 |
| `scripts/systems/story_cond.gd` | 新增条件 `aff_rank_gte` / `aff_rank_lt` / `aff_rank_eq`（字典 `{角色id: 等级}`，1..10）。 |
| `scripts/systems/date_events.gd` | 伙伴支线节点支持可选 `min_rank`（与 `min_aff` 同时给时都要满足）；新增只读 `friend_events_progress(char_id) -> {done,total,next_id}`；严格链与旧行为不变。 |
| `scripts/ui/affection_toast.gd` | 新增 `push_rank_up(id, new_rank)`：独立金色卡片节点 `RankPanel` / `RankTitle` / `RankLabel`（旧 `ToastRoot` / `ToastPanel` / `ToastLabel` 与所有旧公开方法签名不变）；与普通好感提示共用队列，上限 6，自动淡入淡出。 |
| `scripts/ui/social_panel.gd` | 好感区重排：关系名 + 关系等级 n/10 · 称号、进度条（到下一门槛）、还差多少/已满级、伙伴支线进度（有链才显示 已触发 d/t，不剧透）；保留头像列、大立绘、`HeartHint` 等既有节点/内容。 |
| `scripts/ui/teammate_panel.gd` | 详情页新增一行关系等级/好感进度（`AffLine`），两页逻辑与其余内容不变。 |
| `tools/check_story_data.py` | `COND_KEYS` 加 3 个 `aff_rank_*`；`EFFECT_KEYS` 补 `xp`、`sleep_grade`（另加 `affection_daily`）；新增 `affection.json` / `friend_events.json` / `date_events.json` 校验并输出统计；通过时打印 `ALL OK`。 |
| `tools/i18n_src/v27_affection.json` | 新建 23 个 key（10 个称号 + 升级提示 + 社交/队友/进度/满级/今日契合），zh/en 齐全。 |

---

## 2. 数据结构 / schema

### 2.1 `data/affection.json` 新增字段

```json
"rank_thresholds": [0, 10, 20, 30, 40, 50, 60, 70, 80, 100],
"rank_names_key": ["aff.rank.1", "...", "aff.rank.10"],
"weekday_focus": {
  "1": "gu_qinglan", "2": "xia_zhi", "3": "zhou_hang", "4": "shen_yan",
  "5": "xia_zhi", "6": "gu_qinglan", "7": "zhou_hang"
}
```

- 10 档对应：1 陌生(0–9) / 2 初识(10–19) / 3 眼熟(20–29) / 4 同路(30–39) / 5 朋友(40–49) / 6 好友(50–59) / 7 信赖(60–69) / 8 重要的人(70–79) / 9 挚友(80–99) / 10 羁绊(100)。
- `weekday_focus` 键 1..7（周一..周日）；父母（`lin_yue` / `su_qing` 或 `relation` 为 father/mother）不参与；`lu_zhao` 未解锁（`party_unlocked("lu_zhao")` 为假）时从非父母目标列表顺序回退到下一个可用目标（示例映射未放 lu_zhao，代码仍支持）。

### 2.2 `data/daily/friend_events.json` 节点可选字段

- 原字段：`id`、`scene`、`min_aff`、`from`、`to`、`place`、`once_flag`、`effect`、`cond`。
- 新增可选 `min_rank`（int 1..10）：与 `min_aff` 并存时两个都要满足；缺省/0 不检查。
- `friend_events_progress` 不写任何状态；`once_flag` 缺省仍按 `fe_<id>_done`。

---

## 3. GameState 新 API / 信号（全部在 `scripts/autoload/game_state.gd`）

```gdscript
signal affection_rank_up(id: String, new_rank: int, old_rank: int)  # v2.7

# 派生关系等级（1..10）
func aff_rank_for_value(value: int) -> int          # 任意好感值 → 等级
func aff_rank(id: String) -> int                    # 现返回值 1..10（旧为 1..5）
func aff_rank_max() -> int                          # 当前阈值档数（默认 10）
func aff_rank_name_key(id: String) -> String        # 如 "aff.rank.5"（找不到回退 aff.rank.N）
func aff_rank_progress(id: String) -> Dictionary    # {rank, value, cur_threshold, next_threshold, pct, is_max}
#   pct ∈ [0,1]：rank 内到下一门槛的比例；is_max 时 pct=1.0、next_threshold=cur_threshold

# 旧 5 档战斗加成映射（兼容）
func aff_tier_for_rank(rank: int) -> int            # 10 档 → 0..rank_bonus.size()-1
func aff_tier(id: String) -> int                    # 角色当前加成档位
# aff_bonus(id) 已改为使用 aff_tier；char_profile 的旧 lv 加成也改用 aff_tier，显示数值不变

# 今日契合（好感倍率）
func affection_focus_for_date(date_str: String = "") -> String   # 目标 id；无/不可用 → ""
func affection_boost_mul(id: String, date_str: String = "") -> float  # 命中 1.5，否则 1.0（父母恒 1.0）
func add_affection_daily(id: String, delta: int, date_str: String = "") -> int
#   非父母目标：delta>0 时按 int(ceil(delta * mul)) 增加，走 add_affection（触发 increased / rank_up）
#   返回实际好感变化值；delta<=0 安全（非父母 delta<0 正常走 add_affection 扣减且不加成；父母走 add_parent_affection 安全封顶）；
#   父母误入时委托 add_parent_affection（保持 80 封顶/心结 100 规则，不放大）
```

### 3.1 等级 / 战斗加成边界核对（已用 Python 穷举 0..100 校验通过）

| 好感 | 旧 rank | 旧 tier (`rank-1`) | 新 rank | 新 tier | 加分 atk/def |
|---|---|---|---|---|---|
| 0–9 | 1 | 0 | 1 | 0 | 0 / 0 |
| 10–19 | 1 | 0 | 2 | 0 | 5 / 0 |
| 20–39 | 2 | 1 | 3–4 | 1 | 5 / 0 |
| 40–59 | 3 | 2 | 5–6 | 2 | 10 / 0 |
| 60–79 | 4 | 3 | 7–8 | 3 | 10 / 5 |
| 80–100 | 5 | 4 | 9–10 | 4 | 15 / 10 |

- 特别核对 20/40/60/80 门槛：新 rank 在 20→3 (tier1)、40→5 (tier2)、60→7 (tier3)、80→9 (tier4)，与旧版 `rank_bonus` 完全一致；10/30/50/70 与前一档同 tier。
- 映射公式：`tier = int((rank - 1) * bonus_n / rank_count)`，对默认 10 档/5 档等价于 `(rank-1)/2`（1–2→0、3–4→1、5–6→2、7–8→3、9–10→4）。若配置缺失/非法阈值回退 `DEFAULT_RANK_THRESHOLDS`。
- `char_profile` 的旧 `lv += aff_rank(id) - 1` 改为 `lv += aff_tier(id)`，父母等展示等级与旧版一致（0..4）。

### 3.2 `affection_rank_up` 触发规则

- 由统一私有 `_notify_affection_increase(id, old_value, new_value)` 发出：所有改原始好感的路径（`add_affection` / `add_parent_affection` / `set_affection` / `unlock_heart`，以及 `apply_effect` 通过它们走的路径）都会经过；`from_dict` 读档直接赋值、不经过 notify → 不触发。
- `suppress_affection_notify == true` 时普通提示与升级信号都不发（测试/批量准备安全）。
- `new_value > old_value` 且 `new_rank > old_rank` 时发一次 `affection_rank_up(id,new_rank,old_rank)`；先发 `affection_increased` 再发 `affection_rank_up`（旧提示文案/语义不变）。
- 一次跨多档（如 `unlock_heart` 从 40→100）只发一次升级信号（old→new 一次）。

### 3.3 今日契合 / `add_affection_daily`

- 日期为空时通过 `get_node_or_null("/root/TimeSystem").date_str()` 取当前日期（`--check-only` 安全写法）；任意 2009 日期由内置 Sakamoto 公式算星期（1=周一..7=周日），已与 `data/calendar/2009.json` 365 天逐一核对 0 差异（2009-03-01=周日=7）。
- `affection_boost_mul`：只认当前 focus 目标，父母恒 1.0。
- `add_affection_daily`：+1 在契合日变 +2（`ceil(1*1.5)=2`），+2 变 +3；好感本身仍 0..100 封顶；返回值是实际变化（到 100 封顶时可能是 0）。
- `GameState.apply_effect` 新增可选键 `"affection_daily": {"id": delta}`，内部逐个调用 `add_affection_daily`。主代理可把日常选项的 `affection` 改成这个键即可自动吃倍率（见第 6 节）。

---

## 4. StoryCond / DateEvents

### 4.1 StoryCond（`scripts/systems/story_cond.gd`）

```json
{"aff_rank_gte": {"xia_zhi": 5}}
{"aff_rank_lt": {"gu_qinglan": 8}}
{"aff_rank_eq": {"lin_yue": 9}}
```

- 与 `aff_gte` 同风格：值必须是字典；GameState 不可用/不满足 → 条件为假；`all` / `any` / `not` 内可嵌套使用。
- 关系等级用 `GameState.aff_rank(id)`（10 档派生，不要求原好感固定值）。

### 4.2 DateEvents（`scripts/systems/date_events.gd`）

```gdscript
static func friend_events_progress(char_id: String) -> Dictionary
# 返回 {"done": int, "total": int, "next_id": String}；无此角色/无链 → {done:0,total:0,next_id:""}
```

- `friend_scene` / `friend_scene_for_place` 在原有 `min_aff` 后追加 `min_rank` 检查（`GameState.aff_rank_for_value(cur_aff)`；`cur_aff` 仍可为显式传入或 `<0` 自动读 `aff_value`）。
- `friend_events_progress` 只读 flag，不调用 `mark_played`，不改变链解锁顺序；`done` 为已置位节点数，`next_id` 为数组中第一个未完成节点 id。
- 仅 `friend_events.json` 数据文件缺失/损坏时保持安静降级（返回空/零）。

---

## 5. UI 改动细节

### 5.1 AffectionToast（`scripts/ui/affection_toast.gd`）

- 新公开方法：`func push_rank_up(id: String, new_rank: int) -> void`；旧 `push(id, delta, value)` / `clear_all()` / `close()` / `is_showing()` / `pending_count()` 签名不变。
- 队列统一：元素带 `kind`（`"affection"` / `"rank_up"`），上限 `MAX_QUEUE=6`，超出丢最旧；普通显示 2.4s，升级卡 3.0s，淡入淡出 0.15s。
- 节点：
  - 旧有：`ToastRoot` / `ToastPanel` / `ToastLabel`（完全保留，v26test 按名查找不受影响）。
  - 新增：`RankPanel`（金色边框卡片，位置 `(812,86)` 尺寸 `432×88`，`RankAccent` 左侧金条）/ `RankTitle`（`ui.affection.rank_up_title`）/ `RankLabel`（`ui.affection.rank_up_fmt`，参数 `name` / `rank` / `n`）。
- 显示切换：普通条目显示 `ToastPanel` 隐藏 `RankPanel`；升级条目相反；`clear_all()` 清队列、隐藏两者；`locale_changed` 时刷新当前条目文字与字体。
- 主代理接上 `affection_rank_up` 后：升级时先弹普通 `ToastPanel`，紧接着队列自动弹 `RankPanel`；`suppress_affection_notify` 下两者都不入队。

### 5.2 SocialPanel（`scripts/ui/social_panel.gd`）

- 右侧 `bio_box` 内部布局（仅 `prof.aff >= 0` 的角色启用新版；`lin_zhou` / `chen_li` 保持原布局不变）：
  - 简介 `make_wrap_label`：`(26,14)`，字号 20，宽 508，高 166（英文最长 `lin_zhou` 283 字符约 6 行）。
  - `RankLine`（`ui.social.rank_line_fmt`）：`(26,182)`，字号 20，宽 508，高 28；文案示例「母亲 · 关系等级 6/10 · 好友」/「Mother · Bond Rank 6/10 · Close Friend」。
  - `RankBarBg`（Panel，`(26,211)`，`508×14`）+ 子节点 `RankBarFill`（ColorRect，宽按 `pct` 0..502，满级金色/普通粉色）。
  - `RankProgressText`（`ui.social.rank_next_fmt` 或 `ui.social.rank_max_fmt`）：`(26,230)`，字号 17，宽 508，高 24。
  - `FriendProgress`（仅该角色在 `friend_events.json` 有链才创建）：`(26,256)`，字号 17，宽 508，高 24，`ui.social.friend_progress_fmt` / `friend_progress_done_fmt`，只显示 `已触发 done/total`，不显示场景 id/标题。
  - `HeartHint`（仅父母，保留节点名）：`(26,280)`，字号 17，宽 508，高 64，文案 key 不变。
- 原有节点名/头像列 `AvatarScroll`/`AvatarList`/`Avatar_<id>`/`BigPreview`/`HeartHint` 均保留；所有位置/尺寸显式给出，不依赖容器。

### 5.3 TeammatePanel（`scripts/ui/teammate_panel.gd`）

- 详情页（`_page=1`）简介区：
  - 简介保留 `(26,52)` 字号 26 宽 884 高 160。
  - 称号/标题 y 从 236 微调到 224。
  - 新增 `AffLine`：`(26,258)`，字号 19，宽 884，高 28；文案 `ui.affection.rank_summary_fmt` = 「队友 · 关系等级 6/10 · 好友 · 好感 55/100 · 还差 5」/「Teammate · Bond Rank 6/10 · Close Friend · Affection 55/100 · 5 to next」；满级进度词用 `ui.affection.rank_max_short`。
- 选择页（`_page=0`）、`Strip_<id>`、`select_char`、`close`、两页返回逻辑全部未动；`aff < 0` 的角色（林昼/陈立）不显示该行。

---

## 6. 主代理集成清单（需要改的文件不在本子代理独占范围）

### 6.1 合并 i18n（必须）

`tools/i18n_src/v27_affection.json` 需要并入 `tools/i18n_src/ui_additions.json` 后跑 `tools/merge_i18n.py`（把 zh/en 写入 `data/i18n/`）：

```bat
zcode-python -c "import json; p='tools/i18n_src/ui_additions.json'; a=json.load(open(p,encoding='utf-8')); b=json.load(open('tools/i18n_src/v27_affection.json',encoding='utf-8')); a.update(b); json.dump(a,open(p,'w',encoding='utf-8'),ensure_ascii=False,indent=2)"
zcode-python tools/merge_i18n.py
```

（若同时有其它 v27 子代理的 i18n 片段，一并 update 进去；本次 23 个 key 与 `v27_dungeon_kind.json`/`v27_save.json` 无冲突。合并后 `validate.py` 的 `[i18n]` 会覆盖新 key。）

### 6.2 `main.gd`：连接 `affection_rank_up`

位置：`_build_ui()` 现有 `GameState.affection_increased.connect(...)` 后（当前约 399–403 行）：

```gdscript
	affection_toast = AffectionToast.new()
	affection_toast.name = "AffectionToast"
	add_child(affection_toast)
	if not GameState.affection_increased.is_connected(_on_affection_increased):
		GameState.affection_increased.connect(_on_affection_increased)
	# v2.7：关系等级升级提示（金色卡片）
	if not GameState.affection_rank_up.is_connected(_on_affection_rank_up):
		GameState.affection_rank_up.connect(_on_affection_rank_up)
```

新增处理函数（可放在 `_on_affection_increased` 当前约 1398–1403 行旁边）：

```gdscript
## v2.7：关系等级上升（GameState.affection_rank_up 触发）→ 金色关系升级卡片
func _on_affection_rank_up(id: String, new_rank: int, _old_rank: int) -> void:
	if _story_test != "" or _debug_flow or GameState.suppress_affection_notify:
		return
	if affection_toast != null:
		affection_toast.push_rank_up(id, new_rank)
```

- `_clear_world()` 当前已调用 `affection_toast.clear_all()`，会自动同时清普通提示与升级卡队列，无需再改。
- 保持 `_on_affection_increased` 不动（普通提示语义与 v26test 不变）。

### 6.3 日常改用 `add_affection_daily`（吃今日契合倍率）

已排查全仓 `add_affection` 与日常选项 effect，建议替换点（不要改任何 dialogue/flow JSON、不要改父母 `parent_aff`、不要改剧情固定效果）：

1. `scripts/boot/main.gd` 约 4869 行（晚自习搭话每天第一次好感 +1）：
   ```gdscript
   # 旧：GameState.add_affection(id, 1)
   GameState.add_affection_daily(id, 1, TimeSystem.date_str())
   ```
2. `scripts/ui/daily_loop_ui.gd` 约 303 行（周末 `after_school` 的 `social` 选项 effect）：
   ```gdscript
   # 旧："effect": {"affection": {"gu_qinglan": 1, "xia_zhi": 1, "zhou_hang": 1}}
   "effect": {"affection_daily": {"gu_qinglan": 1, "xia_zhi": 1, "zhou_hang": 1}}
   ```
   - 该 effect 在旧面板 `_select_choice` 走 `GameState.apply_effect`；在 3D 日常 `_daily3d_play_slot_choice` 经 `DialogueUI` 选项目标也走 `GameState.apply_effect`。本次已在 `GameState.apply_effect` 加好 `affection_daily` 分支，改这一个键即可两条路径都生效（且不需要改 `dialogue_ui.gd`）。
   - 若不想用新效果键：也可在 main 侧拦截日常选择结算，手动对非父母目标逐个调用 `add_affection_daily`；但推荐用 `affection_daily`，改动最小。
3. `scripts/ui/daily_loop_ui.gd` 约 499–501 行（`_auto_day` 快进/自动日常）：
   ```gdscript
   # 旧：GameState.add_affection("gu_qinglan", 1) 等三行
   GameState.add_affection_daily("gu_qinglan", 1, ds)
   GameState.add_affection_daily("xia_zhi", 1, ds)
   GameState.add_affection_daily("zhou_hang", 1, ds)
   ```
   （`_auto_day(ds)` 已有 `ds` 参数；父母两行 `add_parent_affection` 保持不动。）
4. 其它发现但**不建议改**的点：
   - `main.gd` 约 4994–5020 行：`suppress_affection_notify = true` 的测试/准备批量设置（保持 `add_affection`）。
   - `main.gd` 约 5858 行：家庭事件夜出门惩罚 `set_affection`（剧情扣减，保持）。
   - `main.gd` 约 4162/4175、`DailyVariation`、`date_events`、`friend_events`：父母/剧情效果（按需求不走 `add_affection_daily`）。
   - 当前 `main.gd` 5615/5631（凌晨 rest/go 选项）effect 只有 `stat`，无好感；以后若日常时段选项加好感，请用 `affection_daily`。
   - `main.gd` 5223（DailyVariation 每日变化 effect）目前无好感；以后若加日常好感，请用 `affection_daily`。

### 6.4 今日契合展示（可选但建议）

可用 key（已写入 `v27_affection.json`）：
- `ui.affection.focus_fmt`：`今日契合：{name}（好感获取 ×1.5）` / `Today's Bond Boost: {name} (affection gain x1.5)`（长文案，适合弹窗/提示）
- `ui.affection.focus_bonus_fmt`：`今日契合 · {name} ×1.5` / `Today's Boost · {name} x1.5`（中等，适合 HUD/标题副标题）
- `ui.affection.focus_badge`：`今日契合` / `Today's Boost`（短标签）

建议调用（`main.gd` 任意日常早段/标题副标题，例如 `_daily3d_title_sub()` 或清晨接续处）：

```gdscript
var focus_id := GameState.affection_focus_for_date(TimeSystem.date_str())
if focus_id != "":
	var focus_txt := Loc.tf("ui.affection.focus_bonus_fmt", {"name": Loc.char_name(focus_id)})
	# 可拼进标题副标题 / 目标栏 / toast；例如 _daily3d_title_sub() 的返回值后追加 " · " + focus_txt
```

- 今日契合也可以通过 `GameState.affection_boost_mul(id, TimeSystem.date_str())` 为 1.5 判断；日期为空会自动用 `TimeSystem.date_str()`，不需要每次传日期。
- 当前 `SocialPanel` 未额外塞今日契合徽章（避免右栏拥挤），如需在社交面板头像/名字旁展示，可用 `ui.affection.focus_badge` 加小标签，不改现有布局即可。

### 6.5 测试建议

现有测试预期保持通过（未运行 Godot，由主代理执行）：
- `--ui-test=v26test`：v26test 中 `su_qing` 60→65 不跨档，`ToastLabel` 文本/`is_showing`/`clear_all` 均与旧一致；`shen_yan` 0→20 会多发出一次 `affection_rank_up`，测试随后 `clear_all()` 已清队列。
- `--ui-test=hubflow` / 面板截图：打开社交面板检查 `RankLine` / `RankBarBg` / `RankBarFill` / `RankProgressText` / `FriendProgress`（gu/xia/zhou 有链显示，父母无链不显示）及 `HeartHint`；打开队友面板检查 `AffLine`；中英文都看一次（重点：英文 `Someone Special` / `Bond Rank 10/10` 不溢出）。
- `--flow` / `--story-test=vol1..5` / `--check-spawns`：好感数值/阈值/结局判定未变；`char_profile` lv 与 `aff_bonus` 经映射保持一致。
- 建议新增 v27 好感测试（可叫 `--ui-test=affrank`）覆盖：
  1. `aff_rank` 0/9/10/19/20/39/40/59/60/79/80/99/100 → 1/1/2/2/3/3/4/4/5/5/6/6/7/7/8/8/9/9/10/10（按实际点位）。
  2. `aff_rank_progress` 在 0/5/10/50/80/100 的 `rank/cur/next/pct/is_max`；`aff_rank_name_key` 返回 `aff.rank.N`。
  3. `aff_bonus` 在 0/10/20/30/40/50/60/70/80/100 与旧版 `clampi(1+aff/20,1,5)` 的 `rank_bonus` 逐一相等。
  4. `affection_rank_up`：`add_affection`、`add_parent_affection`、`set_affection`、`unlock_heart` 跨档发信号且 `old/new` 正确；`suppress_affection_notify=true` 不发；`from_dict` 读档不发；只降不升不发；`affection_increased` 参数不变。
  5. `push_rank_up("gu_qinglan", 6)`：`RankLabel.text` 含称号，`RankPanel` 显示、`ToastLabel` 隐藏；与 `push` 排队依次切换；`clear_all` 后 `is_showing()==false` 且队列清空。
  6. `affection_focus_for_date("2009-03-02")`=gu_qinglan、`"2009-03-03"`=xia_zhi、`"2009-03-04"`=zhou_hang、`"2009-03-05"`=shen_yan、`"2009-03-01"`=zhou_hang；`add_affection_daily` 命中日 +1→+2、非命中 +1→+1；父母调用不放大且遵守 80 封顶；`delta=0` 无变化、`delta<0` 不加成。
  7. `StoryCond` 的 `aff_rank_gte/lt/eq`；`DateEvents.friend_scene_for_place` 的 `min_rank`（改一份内存/临时数据验证，或加一条最小 rank 节点）；`friend_events_progress` 在 0/1/2/3 节点完成时 `done/total/next_id` 正确且不写 flag。
  8. UI 节点存在性 + 中英文文本切换。
- 不建议在测试里依赖 `affection_focus_for_date` 改配置后的 lu_zhao 回退；若要验证回退，需临时改写 `GameState._affection_cfg["weekday_focus"]["1"]="lu_zhao"`（并清 `_rank_names_cache` 无关；thresholds 缓存不涉及），确认未解锁时回退到 gu_qinglan、`GameState.set_flag("lu_zhao_joined", true)`（或 `set_flag`）后返回 lu_zhao。注意测试后恢复配置引用/重载。

---

## 7. i18n key 清单（`tools/i18n_src/v27_affection.json`，共 23 个）

| key | zh | en |
|---|---|---|
| `aff.rank.1..10` | 陌生 / 初识 / 眼熟 / 同路 / 朋友 / 好友 / 信赖 / 重要的人 / 挚友 / 羁绊 | Stranger / Acquaintance / Familiar Face / Ally / Friend / Close Friend / Trusted / Someone Special / Best Friend / Bond |
| `ui.affection.rank_up_title` | 关系升级 | Bond Rank Up |
| `ui.affection.rank_up_fmt` | {name}的关系提升到「{rank}」 | {name}'s bond rose to "{rank}" |
| `ui.social.rank_line_fmt` | {rel} · 关系等级 {lv}/{max} · {rank} | {rel} · Bond Rank {lv}/{max} · {rank} |
| `ui.social.rank_next_fmt` | {val}/100 · 距离下一等级还差 {n} | {val}/100 · {n} to next rank |
| `ui.social.rank_max_fmt` | {val}/100 · 已达最高关系等级 | {val}/100 · Highest rank reached |
| `ui.social.friend_progress_fmt` | 伙伴支线：已触发 {done}/{total} | Bond Story: {done}/{total} seen |
| `ui.social.friend_progress_done_fmt` | 伙伴支线：已触发 {done}/{total}（已完成） | Bond Story: {done}/{total} (Complete) |
| `ui.affection.rank_summary_fmt` | {rel} · 关系等级 {lv}/{max} · {rank} · 好感 {val}/100 · {progress} | {rel} · Bond Rank {lv}/{max} · {rank} · Affection {val}/100 · {progress} |
| `ui.affection.rank_need_fmt` | 还差 {n} | {n} to next |
| `ui.affection.rank_max_short` | 已满级 | MAX |
| `ui.affection.focus_badge` | 今日契合 | Today's Boost |
| `ui.affection.focus_fmt` | 今日契合：{name}（好感获取 ×1.5） | Today's Bond Boost: {name} (affection gain x1.5) |
| `ui.affection.focus_bonus_fmt` | 今日契合 · {name} ×1.5 | Today's Boost · {name} x1.5 |

- 占位符 zh/en 已逐一核对一致；与现有 `data/i18n/{zh_CN,en}.json` 无 key 冲突。
- 旧 `ui.social.aff_fmt` 未删除（仍保留在 i18n 表里），新 UI 改用上述新 key。

---

## 8. 自测结果（未运行 Godot）

| 检查 | 结果 |
|---|---|
| JSON 解析（`affection.json` / `v27_affection.json` / `friend_events.json` / `date_events.json`） | 通过 |
| `zcode-python tools/check_story_data.py` | `affection: targets=7 thresholds=10 weekday_focus=7` / `friend_events: chars=4 nodes=11` / `date_events: events=8` / `errors=0 warnings=0` / `ALL OK` |
| `check_story_data.py` Python 语法 `ast.parse` | 通过 |
| 等级/加成边界穷举（0..100 全部值与旧 5 档比较） | 100% 一致 |
| 星期算法对照 `data/calendar/2009.json` 365 天 | 0 差异（2009-03-01=周日=7，2009-11-09=周一=1） |
| v27 i18n 23 key 完整性 / 占位符一致 / 无冲突 | 通过 |
| 6 个改动 `.gd` 文件缩进检查（无空格缩进行） | 通过（仅静态检查，未编译 GDScript） |
| `validate.py` / Godot `--check-only` / 截图 | 未运行（按子代理指令禁止运行 Godot；由主代理执行） |

---

## 9. 风险 / 未决点 / 兼容说明

1. **i18n 未自动合并**：按独占范围未改 `ui_additions.json` / `data/i18n/*.json`；主代理务必执行第 6.1 步，否则运行时新文案会显示 `⟦key⟧`。
2. **`aff_rank` 语义变化**：旧代码若直接假设 `aff_rank` 返回 1..5 会变；已全仓搜索，只有 `char_profile`、`aff_bonus` 和本次改的两个 UI 使用过 `aff_rank`。`char_profile` lv / `aff_bonus` 已改用 `aff_tier` 保持旧值；外部新代码请用 `aff_rank`（展示）或 `aff_tier`（战斗档位）。
3. **`affection_rank_up` 需要主代理接线**：未接前不会显示 `RankPanel`（但信号本身已正常发出，可供测试/其他系统使用）。`suppress_affection_notify` 同时压制普通与升级提示。
4. **`affection_daily` 是新效果键**：已加入 `GameState.apply_effect` 与 `check_story_data.py` 的 `EFFECT_KEYS`；若主代理不想用新键，可改为直接调用 `add_affection_daily`，但日常选项 effect 需在 `DailyLoopUI` / `main` 的特殊分支处理；推荐直接用新键。
5. **SocialPanel 英文简介**：为给好感区腾高度，`prof.aff >= 0` 的角色简介字号由 24 → 20、高度 166（英文最长 `lin_zhou` 283 字符估算约 6 行可容纳）；这是静态估算，未用引擎渲染验证，建议主代理截图复核中英文所有角色（尤其 `lin_zhou`、`lu_zhao` 与父母 `HeartHint`）。
6. **今日契合表未配置 `lu_zhao`**：按需求示例 7 天均非父母 4 人轮换；`lu_zhao` 未解锁回退逻辑已在 `affection_focus_for_date` 实现，但当前配置下不会触发。若以后把 `lu_zhao` 放入 `weekday_focus`，已验证校验器允许且运行时未解锁会按非父母顺序回退到下一个可用目标。
7. **`add_affection_daily` 父母调用**：设计上日常只给非父母；若误传父母 id，安全委托 `add_parent_affection`（保持 80 封顶/心结 100，不放大）；不抛错、不返回负值。
8. **未改存档结构**：关系等级是派生值，不需要入存档；`from_dict` 不触发升级信号，旧档兼容。`friend_events_progress` 纯读 flag，不改变 `DateEvents` 的严格链和 `once_flag` 写入责任。
9. **`checked_data` 允许 `xp` / `sleep_grade`**：此前 `EFFECT_KEYS` 漏掉这两个键，本次已补；现有对白/flow 数据校验仍 ALL OK。
10. **未改任何剧情/对白/flow JSON**：v2.3 剧本锁定（11/1 父母好感 100/100 判定与结局）保持不变；现有 `affection.json` 初始值与 `rank_bonus` 数值保持不变。
