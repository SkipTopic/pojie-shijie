# 第五卷（终章）3D 剧情 Flow 说明

- Flow 文件：`data/story/flow_vol5.json`（`{"volume":5,"days":[...]}`；**9 个关键日 / 19 个 step / 20 个 trigger**：16 个 required + 4 个 optional；所有关键日 2–3 个可走 trigger）
- 对白文件：`data/dialogues/chapter_vol5.json`（**18 个子场景**；本轮把 `fin_07_01` 从 choice 处拆为 `fin_07_01a`（25 行，到 choice 行结束）/ `fin_07_01b`（42 行，选 2/3 后的最终战叙事到末行 `fin_200_clear` + `mirror_core`），原台词零改动，总行数仍 762；`fin_01`–`fin_10` 其余场景未动）
- 规范：`docs/design/story_flow_schema.md`；执行器：`scripts/story/story_director.gd`
- 日期与 `data/calendar/2009_events.json` 的 `key_days` 一致：11/1=fin_01，11/2=fin_03，11/3=fin_04，11/4=fin_05，11/5=fin_06，11/6=fin_07，11/7=fin_08，11/8–11/9=fin_09
- python 自检：JSON 合法 / UTF-8 无 BOM / LF；9 个日期齐全；19 个 `step.id` 唯一；20 个 trigger id 在各自 step 内唯一；**18 / 18** 个对白场景 id 全部存在于 `chapter_vol5.json` 且全部被 flow 引用一次；所有 `map` / `spawn` / `anchor` 均在 schema §5 地图与锚点表内；所有出生点均不在任意 trigger 半径内；`cond` 四分支（fin_01 A/B/C/D）与两分支（D vs A/B/C）、fin_07 两路（flag / not_flag）覆盖验证通过；flow 未重复任何对白内 effect（只补 `fin_bad_stopped` 与 `mirror_floor` 196–200）。

## 一、每日概览

| 日期 | day id | steps | trigger 数 | 地图序列 | 对白落点 |
|---|---|---:|---:|---|---|
| 2009-11-01 | fin_01 | 3 | 2 | home(morning) → home(night，仅 D) → old_school_basement | fin_01_01/02；分支 03/04/05/06；D: fin_02_01；A/B/C: fin_03_01 |
| 2009-11-02 | fin_03 | 1 | 2（1 可选） | home(morning + 淡暖白 tint) | fin_03_02 |
| 2009-11-03 | fin_04 | 1 | 2（1 可选） | old_school(tint) | fin_04_01 |
| 2009-11-04 | fin_05 | 1 | 2（1 可选） | auditorium(tint) | fin_05_01 |
| 2009-11-05 | fin_06 | 2 | 2 | lab_corridor(tint) → lab_room(tint) | fin_06_01 |
| 2009-11-06 | fin_07 | 3 | 2（1 可选） | mirror_lake(tint) → mirror_lake(Bad) / mirror_lake(Boss) | fin_07_01a；Bad: fin_10_01；Good: fin_07_01b + battle |
| 2009-11-07 | fin_08 | 2 | 2 | lab_room(tint) → old_school | fin_08_01 |
| 2009-11-08 | fin_09 | 3 | 3 | hospital → old_school → home | fin_09_01 |
| 2009-11-09 | fin_09 | 3 | 3 | home(morning) → school_gate → classroom(class) | fin_09_02；末步 ending `auto_true` |

合计：9 天、19 step、20 trigger、10 张地图（home / old_school_basement / old_school / auditorium / lab_corridor / lab_room / mirror_lake / hospital / school_gate / classroom）；每个关键日 ≥2 个可走 trigger，每个 step 均加载 3D 地图。

## 二、逐日 step 明细

### 2009-11-01 · fin_01 摊牌（3 steps / 2 triggers）
- `fin_01_home`：home（`mode:"morning"`），spawn `bed_wake`，yaw 180，slot morning，标题 `["ui.title.ch5","TIME"]`；`scenes_before:["fin_01_01","fin_01_02"]`（共同部分）；trigger `fin_01_confession`：npc 林岳 `lin_yue` @ `living`（yaw 180，半径 1.5，`ui.story.talk`），`scene_variants` 按 A/B/C/D 选 `fin_01_03/04/05/06`：
  - A `all(lin_yue>=100, su_qing>=100)` → `fin_01_03`
  - B `all(lin_yue>=100, su_qing<100)` → `fin_01_04`
  - C `all(su_qing>=100, lin_yue<100)` → `fin_01_05`
  - D `all(lin_yue<100, su_qing<100)` → `fin_01_06`
  - 目标「走到客厅，和爸妈把话说清楚」。
- `fin_02_bad`：**仅 D**（`cond` 同分支 D）；home（`mode:"night"`），spawn `living`，slot night；`scenes_before:["fin_02_01"]`；`effect:{"flag":"fin_bad_stopped"}`；`ending:"bad_stopped"`（Bad End · 被关停的世界，序列结束）。
- `fin_03_basement`：**A/B/C**（`cond:any(lin_yue>=100, su_qing>=100)`）；old_school_basement，spawn `default`，yaw 180，slot night，标题 `["11月1日 · 夜 · 旧校舍地下","TIME"]`；`scenes_before:["fin_03_01"]`（送别）；trigger `fin_03_door_spot`：spot @ `door`（半径 1.25，「推门进入镜中世界」）→ `finish_day:true`。

### 2009-11-02 · fin_03 第 196 层「镜中的家」（1 step / 2 triggers）
- `fin_03_floor196`：home，`map_props:{"mode":"morning","tint":[1.0,0.94,0.85,0.2]（淡暖白）,"floor_label":"镜界 · 第 196 层"}`；spawn `exit`，yaw 0，slot night，标题 `["第 196 层 · 镜中的家","TIME"]`；
  - `fin_03_fake_table`（optional）：spot @ `living`（半径 1.2，「看看餐桌上的长寿面」）；
  - `fin_03_fake_mom`（required）：npc 镜中的苏晴 `mirror_su_qing`（model `su_qing`）@ `kitchen`（yaw 180，半径 1.4，`ui.story.talk`）→ `fin_03_02`；
  - 目标 `obj.story.talk`（妈妈）；`effect:{"mirror_floor":196}`；`finish_day:true`。

### 2009-11-03 · fin_04 第 197 层「学姐的旧校舍」（1 step / 2 triggers）
- `fin_04_floor197`：old_school，`map_props:{"floor_label":"镜界 · 第 197 层","tint":[0.12,0.18,0.17,0.26]}`；spawn `corridor`，yaw 180，slot night，标题 `["第 197 层 · 学姐的旧校舍","TIME"]`；
  - `fin_04_old_classroom`（optional）：spot @ `classroom`（「看看以前的教室」）；
  - `fin_04_gu_qingyan`（required）：npc 顾清晏 `gu_qingyan`（model `gu_qinglan`）@ `clubroom`（yaw 300，半径 1.5，`ui.story.talk`）→ `fin_04_01`；
  - 目标「去走廊尽头的旧社团活动室」；`effect:{"mirror_floor":197}`；`finish_day:true`。

### 2009-11-04 · fin_05 第 198 层「夏栀的舞台」（1 step / 2 triggers）
- `fin_05_floor198`：auditorium，`map_props:{"floor_label":"镜界 · 第 198 层","tint":[0.22,0.1,0.16,0.24]}`；spawn `door`，yaw 180，slot night，标题 `["第 198 层 · 夏栀的舞台","TIME"]`；
  - `fin_05_backstage`（optional）：spot @ `backstage`（「看看舞台后台」）；
  - `fin_05_stage_mirror`（required）：spot @ `stage`（半径 1.4，「走近舞台中央的穿衣镜」）→ `fin_05_01`；
  - 目标「走近舞台中央的穿衣镜」；`effect:{"mirror_floor":198}`；`finish_day:true`。

### 2009-11-05 · fin_06 第 199 层「七年前的实验室」（2 steps / 2 triggers）
- `fin_06_corridor`：lab_corridor，`map_props:{"floor_label":"镜界 · 第 199 层","tint":[0.05,0.08,0.18,0.34]}`；spawn `default`，yaw 180，slot night，标题 `["第 199 层 · 七年前的实验室","TIME"]`；trigger `fin_06_corridor_spot`：spot @ `center`（半径 1.4，「沿通道走向三号镜室」）→ 走位到三号镜室；目标「沿通道走向三号镜室」。
- `fin_06_lab`：lab_room，`floor_label` / `tint` 同上；spawn `default`，yaw 180，slot night；trigger `fin_06_xu_wen`：npc 许闻 `xu_wen` @ `mirror`（yaw 0，半径 1.5，`ui.story.talk`）→ `fin_06_01`；目标「走近坐在镜前的那个人」；`effect:{"mirror_floor":199}`；`finish_day:true`。

### 2009-11-06 · fin_07 第 200 层「倒影」（3 steps / 2 triggers）
- `fin_07_lake`（step1）：mirror_lake，`map_props:{"floor_label":"镜界 · 第 200 层","tint":[0.03,0.05,0.14,0.42]}`；spawn `default`，yaw 180，slot night，标题 `["第 200 层 · 倒影","TIME"]`；
  - `fin_07_lake_edge`（optional）：spot @ `east`（「走近镜湖边缘」）；
  - `fin_07_reflection`（required）：spot @ `center`（半径 1.5，「走向镜湖中央的倒影」）→ **`fin_07_01a`**（到 choice 行结束）；
  - 目标「走向镜湖中央的倒影」。
- `fin_07_bad`（step2）：`cond:{"flag":"fin_choose_reflection_bad"}`；mirror_lake（同 tint），spawn `center`，slot night；`scenes_before:["fin_10_01"]`；`ending:"bad_reflection"`（Bad End · 倒影，序列结束）。
- `fin_07_final`（step3）：`cond:{"not_flag":"fin_choose_reflection_bad"}`；mirror_lake（同 tint），spawn `center`，slot night；`kind:"battle"`；`scenes_before:["fin_07_01b"]`；`battle:{"boss":"reflection_linzhou","boss_anchor":"north","teammates":["gu_qinglan","xia_zhi"],"post_scenes":[],"start_delay":0.6}`；`effect:{"mirror_floor":200}`；`finish_day:true`（战后无剩余对白，`post_scenes` 为空）。

### 2009-11-07 · fin_08 闭镜（2 steps / 2 triggers）
- `fin_08_lab`：lab_room，`map_props:{"floor_label":"镜界 · 第 199 层","tint":[0.05,0.08,0.18,0.34]}`；spawn `default`，yaw 180，slot night，标题 `["11月7日 · 闭镜","TIME"]`；`scenes_before:["fin_08_01"]`（含双亲 <100% 的 7 条条件行，由对白行级 `if` 处理）；trigger `fin_08_mirror`：spot @ `mirror`（半径 1.35，「闭镜之后，离开第 199 层」）；目标「闭镜之后，离开第 199 层」。
- `fin_08_gate`：old_school，spawn `corridor`，yaw 0，slot night；trigger `fin_08_home`：spot @ `gate`（半径 1.35，「回家」）；目标「回家」；`finish_day:true`（完成「lab_room → old_school 门口」动线）。

### 2009-11-08 · fin_09 第 1 部分 后日谈（3 steps / 3 triggers）
- `fin_09_hospital`：hospital，spawn `default`，yaw 180，slot morning，标题 `["11月8日 · 后日谈","TIME"]`；trigger `fin_09_fang_lan`：npc 方岚 `fang_lan` @ `corridor`（yaw 300，半径 1.5，`ui.story.talk`）→ `fin_09_01`；目标 `obj.story.talk`（方岚）。
- `fin_09_oldschool`：old_school，spawn `corridor`，yaw 0，slot afternoon；trigger `fin_09_yard`：spot @ `yard`（半径 1.25，「去旧校舍操场边看看」）；目标同。
- `fin_09_home`：home（`mode:"evening"`），spawn `exit`，yaw 0，slot night；trigger `fin_09_dumplings`：spot @ `living`（半径 1.4，「和家人一起吃饺子」）；目标「回家，和大家一起吃饺子」；`finish_day:true`（完成 hospital → old_school → home 动线）。

### 2009-11-09 · fin_09 第 2 部分 结局（3 steps / 3 triggers）
- `fin_09_morning`：home（`mode:"morning"`），spawn `bed_wake`，yaw 180，slot morning，标题 `["11月9日 · 新的一天","TIME"]`；`scenes_before:["fin_09_02"]`（含双亲 100% 专属车上短段的条件行）；trigger `fin_09_exit`：spot @ `exit`（半径 1.25，「出门上学」）；目标「出门上学」。
- `fin_09_gate`：school_gate，spawn `default`，yaw 180，slot morning；trigger `fin_09_gate_walk`：spot @ `gate`（半径 1.3，「走进校门」）；目标「走进校门，去教室」。
- `fin_09_classroom`：classroom（`map_props:{"phase":"class"}`，`clear_npcs:false` 保留讲台上的陈立与坐姿群演），spawn `door`，yaw 180，slot morning；trigger `fin_09_seat`：spot @ `seat`（半径 1.3，「坐到靠窗第三排」）；目标「回到教室，坐到自己座位」；**`ending:"auto_true"`**（由 `main._show_story_ending("auto_true")` 按父母好感结算 True End+ / 父线 / 母线）。

## 三、对白场景 ID 覆盖（18 / 18）

| 对白场景 | Flow 落点 |
|---|---|
| `fin_01_01`、`fin_01_02` | 11/1 `fin_01_home.scenes_before` |
| `fin_01_03` | 11/1 `fin_01_confession.scene_variants`（A 双 100） |
| `fin_01_04` | 同上（B 父 100 / 母 <100） |
| `fin_01_05` | 同上（C 母 100 / 父 <100） |
| `fin_01_06` | 同上（D 双 <100） |
| `fin_02_01` | 11/1 `fin_02_bad.scenes_before`（D → `ending:"bad_stopped"`） |
| `fin_03_01` | 11/1 `fin_03_basement.scenes_before`（A/B/C） |
| `fin_03_02` | 11/2 `fin_03_fake_mom.scene` |
| `fin_04_01` | 11/3 `fin_04_gu_qingyan.scene` |
| `fin_05_01` | 11/4 `fin_05_stage_mirror.scene` |
| `fin_06_01` | 11/5 `fin_06_xu_wen.scene` |
| `fin_07_01a` | 11/6 `fin_07_reflection.scene`（含三选一 choice） |
| `fin_07_01b` | 11/6 `fin_07_final.scenes_before`（battle 步骤） |
| `fin_10_01` | 11/6 `fin_07_bad.scenes_before`（flag → `ending:"bad_reflection"`） |
| `fin_08_01` | 11/7 `fin_08_lab.scenes_before` |
| `fin_09_01` | 11/8 `fin_09_fang_lan.scene` |
| `fin_09_02` | 11/9 `fin_09_morning.scenes_before` |

无遗漏、无重复引用；`fin_07_01` 已按本轮要求拆为 `fin_07_01a` / `fin_07_01b` 替代。

## 四、cond / effect 摘要

- **fin_01 四分支（trigger scene_variants）**：A `all(aff_gte lin_yue=100, aff_gte su_qing=100)`→`fin_01_03`；B `all(aff_gte lin_yue=100, aff_lt su_qing=100)`→`fin_01_04`；C `all(aff_gte su_qing=100, aff_lt lin_yue=100)`→`fin_01_05`；D `all(aff_lt lin_yue=100, aff_lt su_qing=100)`→`fin_01_06`。四条件互斥且穷尽（99/100 四组合已逐一验证）。
- **fin_01 两分支（step cond）**：`fin_02_bad`（D：双 <100）→ 播 `fin_02_01` + `ending:"bad_stopped"`；`fin_03_basement`（A/B/C：`any(aff_gte lin_yue=100, aff_gte su_qing=100)`）→ 播 `fin_03_01` + 走到门 spot 结束本日。
- **fin_07 两路**：`fin_07_bad` cond `{"flag":"fin_choose_reflection_bad"}` → `fin_10_01` + `ending:"bad_reflection"`；`fin_07_final` cond `{"not_flag":"fin_choose_reflection_bad"}` → `fin_07_01b` + `kind:"battle"`（`boss:"reflection_linzhou"`，`teammates:["gu_qinglan","xia_zhi"]`，`boss_anchor:"north"`，`post_scenes:[]`）→ `effect:{"mirror_floor":200}`。
- **对白内条件行不在 flow 重复**：`fin_03_01`、`fin_08_01`、`fin_09_01`、`fin_09_02` 的 15 条 `<100% / 双 100%` 行级 `if` 由 `DialogueUI` + `StoryCond` 逐行判定；`fin_07_01a` 选项 0 的 `fin_choose_reflection_bad`、各层 `fin_196_clear`…`fin_200_clear`、`fin_closed`、`mirror_core`、`ending_*` 均只在 `chapter_vol5.json` 中结算。
- **flow 仅补流程性 effect**：
  - `fin_02_bad` → `{"flag":"fin_bad_stopped"}`（schema §7.7，对白里没有；在 `ending:"bad_stopped"` 前应用）
  - `fin_03_floor196` → `{"mirror_floor":196}`
  - `fin_04_floor197` → `{"mirror_floor":197}`
  - `fin_05_floor198` → `{"mirror_floor":198}`
  - `fin_06_lab` → `{"mirror_floor":199}`
  - `fin_07_final` → `{"mirror_floor":200}`
- **ending**：`fin_02_bad` → `bad_stopped`；`fin_07_bad` → `bad_reflection`；`fin_09_classroom` → `auto_true`（引擎按父母好感/心结结算 True End+ / 父线 / 母线）。

## 五、引擎与内容注意事项

1. **fin_01 四分支流程**：`fin_01_home` 先自动播共同部分 `fin_01_01 → fin_01_02`，再由 `fin_01_confession` 的 `scene_variants` 按当前 `affection.lin_yue` / `affection.su_qing` 选 A/B/C/D 分支场景；随后顺序执行 `fin_02_bad`（cond 双 <100 → 播 `fin_02_01` + `ending:"bad_stopped"`，`effect` 先置 `fin_bad_stopped`）与 `fin_03_basement`（cond 任意一位 ≥100 → 播 `fin_03_01` + 门前 spot 结束本日）。A/B/C 跳过 `fin_02_bad`；D 在 `fin_02_bad` 的 ending 处终止（不执行 `fin_03_basement`）。
2. **fin_07 → fin_10 跳转**：`fin_07_lake` 的 center spot 触发 `fin_07_01a`（choice 在最后一行，索引 0 的 effect 置 `fin_choose_reflection_bad`）；之后 `fin_07_bad`（`flag`）播 `fin_10_01` + `ending:"bad_reflection"` 并终止；`fin_07_final`（`not_flag`）播 `fin_07_01b` → `kind:"battle"` Boss 战（`reflection_linzhou` @ `north`，队友 `gu_qinglan`/`xia_zhi`）→ `post_scenes:[]` → `mirror_floor:200` → 结束本日。`fin_07_01b` 已包含 `fin_200_clear` + `mirror_core`（末行 `[41]`），flow 不再重复。
3. **自动回归注意（`--story-test=vol5` / `story.auto`）**：`DialogueUI.auto_play` 遇到选项默认 `choose_first()`，会选中 `fin_07_01a` 的索引 0「……我确实累了。」→ 走 `fin_07_bad` 的 `bad_reflection` 结局，无法自动跑到 11/7–11/9。若要用自动测试跑通全程真结局，需要测试侧在 `fin_07_01a` 的 choice 选择索引 1/2（或跳过自动选择/指定选项）；flow 与对白顺序仍按原剧本保留（选项 1 = Bad End）。
4. **多地点对白场景的落点**：本轮只按任务要求拆了 `fin_07_01`，`fin_08_01`、`fin_09_01`、`fin_09_02` 未拆（保留单场景 ID）：
   - 11/7 `fin_08_01` 整段放在 `lab_room` 的 `fin_08_lab`（`scenes_before`），之后 `fin_08_gate` 在 `old_school`（回廊 → 门口 spot「回家」）完成 `lab_room → old_school 门口` 动线；双亲 <100% 条件行在 `fin_08_01` 行级 `if` 内。
   - 11/8 `fin_09_01` 整段由 `hospital` 的方岚 NPC 触发；之后 `old_school`（操场 spot）与 `home`（客厅 spot）为无对白走位步，完成 `hospital → old_school → home` 动线。
   - 11/9 `fin_09_02` 整段放在 `home` 的 `fin_09_morning`（`scenes_before`）；之后 `school_gate`（校门 spot）与 `classroom`（座位 spot，`ending:"auto_true"`）完成 `home → school_gate → classroom` 动线。若后续希望每段对白在对应地图播放，可再按原句拆分 `fin_08_01` / `fin_09_01` / `fin_09_02` 并同步 flow。
5. **`fin_03_basement` / `fin_06_lab` / `fin_08_lab` 的标题与场景**：`title` 只在每日第一步（另 `fin_03_basement` 带「11月1日 · 夜 · 旧校舍地下」地点标题卡，因为它是 A/B/C 分支后的新地点）。`fin_09_classroom` 使用 `phase:"class"` + `clear_npcs:false` 保留讲台上的陈立。
6. **`mirror_floor` 与对白 flag**：`mirror_floor` 在 11/2–11/6 各层完成步推进到 196–200（初始 195 由 `main._prep_story_state` 在 11/1 前设置）；对白内 `fin_196_clear`…`fin_200_clear`、`fin_closed`、`fin_choose_reflection_bad`、`mirror_core`、`ending_*` 不重复写入 flow。`fin_bad_stopped` 为 schema §7.7 指定的流程 flag，对白 JSON 中没有，由 `fin_02_bad.effect` 设置。
7. **新地图依赖**：本 flow 用到 schema §5.2 新地图 `old_school_basement`、`old_school`、`auditorium`、`mirror_lake`、`hospital`、`school_gate`（其余为现有 `home`、`lab_corridor`、`lab_room`、`classroom`），需 `scenes/maps/*.tscn` 与 `StoryLocationStage` 锚点按 schema 就绪；`StoryDirector._enter_map()` 会在缺图时警告并跳过该步。
8. **`slot` 说明**：11/2–11/7 的镜界层步骤 `slot:"night"`（11/2 的 `home` 用 `map_props.mode:"morning"` + 淡暖白 `tint` 表现镜中“完美早晨”）；11/8 依次 morning / afternoon / night；11/9 全段 morning。`tint` 选值：196 淡暖白 `[1.0,0.94,0.85,0.2]`、197 灰绿 `[0.12,0.18,0.17,0.26]`、198 舞台暗红 `[0.22,0.1,0.16,0.24]`、199 冷蓝 `[0.05,0.08,0.18,0.34]`、200 深靛 `[0.03,0.05,0.14,0.42]`。
9. **文本本地化**：标题仅 11/1 用 key `ui.title.ch5`；其余标题与 objective 为普通中文文本（schema 允许 key 或文本；`obj.story.talk` 使用现有 key + `objective_args`）。若要做完整英文版，需要补 i18n key 或翻译。
