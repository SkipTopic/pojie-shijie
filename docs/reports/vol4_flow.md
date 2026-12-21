# 第四卷 3D 剧情流程（flow_vol4.json）说明

- 新建文件：`data/story/flow_vol4.json`（`volume: 4`）
- 对白来源：`data/dialogues/chapter_vol4.json`（本次未修改该文件，未拆分/增删任何场景或台词）
- 规范依据：`docs/design/story_flow_schema.md`；执行器：`scripts/story/story_director.gd`
- 规模：**13 个关键日 / 24 个 step / 30 个 trigger**；22 个对白子场景全部且仅被引用一次
- 日期与 `data/calendar/2009_events.json` 的 `key_days` 完全一致（含 10/1 与 10/3 共用 `c5_04`、10/10 与 10/11 共用 `c5_05`）
- 所有关键日均有 **≥2 个可走 trigger**（spot 或 npc），没有纯过场独自成日；每个 step 均加载 3D 地图
- 每个关键日的最后一步设 `"finish_day": true`（与 flow_vol3 约定一致，本日流程结束）
- 未写任何 `step.effect` / `trigger.effect`：本卷所有剧情旗帜、道具、好感、属性 effect 已写在 `chapter_vol4.json` 的台词行/选项里（见 `docs/reports/vol4_curation.md`），避免重复结算

## 逐日概览

| 日期 | id | steps（地图） | trigger 数 | 对白落点 |
|---|---|---|---|---:|---|
| 2009-09-01 | c5_01 | `c5_01_home`(home/morning) → `c5_01_car`(car) → `c5_01_classroom`(classroom/class) → `c5_01_hall`(mirror_hall) | 4 | c5_01_01 / c5_01_02 / c5_01_03 / c5_01_04 |
| 2009-09-10 | c5_02 | `c5_02_classroom`(classroom/class) → `c5_02_office`(school_office) | 2 | c5_02_01 / c5_02_02 |
| 2009-09-20 | c5_03 | `c5_03_hall`(mirror_hall) → `c5_03_corridor`(lab_corridor) → `c5_03_lab`(lab_room) | 3 | c5_03_01 |
| 2009-10-01 | c5_04 | `c5_04_day`(home/morning) → `c5_04_evening`(home/evening) | 2 | c5_04_01 / c5_04_02 |
| 2009-10-03 | c5_04 | `c5_04_midautumn`(home/evening) | 2 | c5_04_03 |
| 2009-10-10 | c5_05 | `c5_05_gate`(school_gate) → `c5_05_auditorium`(auditorium) | 2 | c5_05_01 / c5_05_02 |
| 2009-10-11 | c5_05 | `c5_05_day2`(auditorium) | 2 | c5_05_03 |
| 2009-10-15 | c5_06 | `c5_06_hall`(mirror_hall) | 2 | c5_06_01 |
| 2009-10-20 | c5_07 | `c5_07_basement`(old_school_basement) | 2 | c5_07_01 |
| 2009-10-25 | c5_08 | `c5_08_auditorium`(auditorium) → `c5_08_gate`(school_gate) → `c5_08_home`(home/evening) | 3 | c5_08_01 / c5_08_02 / c5_08_03 |
| 2009-10-27 | c5_08b | `c5_08b_floor150`(mirror_floor1) | 2 | c5_08b_01 |
| 2009-10-30 | c5_08c | `c5_08c_floor195`(mirror_floor1) | 2 | c5_08c_01 |
| 2009-10-31 | c5_09 | `c5_09_dinner`(home/night) → `c5_09_bedroom`(home/night) | 2 | c5_09_01 / c5_09_02 |

### 各 step 细节

#### 2009-09-01 c5_01 高三开学（4 triggers）
- `c5_01_home`：home（`mode:morning`），spawn `bed_wake`，slot morning，标题 `["第五章 · 倒计时","TIME"]`；`scenes_before:["c5_01_01"]`；spot `home_exit`（`exit`）→ 出门去坐车。
- `c5_01_car`：car，spawn `curb`；npc `car_dad`（`dad`，林岳 `lin_yue`，yaw 0）→ `c5_01_02`；目标 `obj.story.talk`（爸爸）。
- `c5_01_classroom`：classroom（`phase:class`，`clear_npcs:false` 保留讲台上的陈立），spawn `seat`；`scenes_before:["c5_01_03"]`；spot `class_door`（`door`）→ 前往镜中大厅。
- `c5_01_hall`：mirror_hall（`clear_npcs:false` 保留大厅自动 NPC），spawn `center`；`scenes_before:["c5_01_04"]`；spot `hall_exit`（`exit`）→ 离开大厅结束本日。

#### 2009-09-10 c5_02 教师节（2 triggers）
- `c5_02_classroom`：classroom（`phase:class`，`clear_npcs:false`），spawn `seat`，slot morning，标题 `["教师节","TIME"]`；`scenes_before:["c5_02_01"]`；spot `class_to_office`（`door`）→ 去办公室。
- `c5_02_office`：school_office，spawn `default`，slot after_school；npc `chen_office`（`center`，陈立 `chen_li`，yaw 90，半径 1.35）→ `c5_02_02`。

#### 2009-09-20 c5_03 第 100 层 · 许闻的留声（3 triggers）
- `c5_03_hall`：mirror_hall（`clear_npcs:false`），spawn `default`，slot afternoon，标题 `["第 100 层 · 许闻的留声","TIME"]`；spot `hall_floor100`（`center`）→ 进入第 100 层。
- `c5_03_corridor`：lab_corridor，`floor_label:"镜界 · 第 100 层"`，`tint:[0.05,0.08,0.18,0.32]`，spawn `default`；spot `corridor_lab`（`center`）→ 走近实验室。
- `c5_03_lab`：lab_room，`floor_label:"镜界 · 第 100 层"`，`tint` 同上，spawn `default`；spot `lab_enter`（`center`）→ `c5_03_01`。

#### 2009-10-01 c5_04 国庆（2 triggers）
- `c5_04_day`：home（`mode:morning`），spawn `bed_side`，slot morning，标题 `["国庆","TIME"]`；npc `living_dad`（`living`，林岳，yaw 90，半径 1.4）→ `c5_04_01`。
- `c5_04_evening`：home（`mode:evening`），spawn `living`，slot night（TimeSystem 无 evening 时段，见引擎注意）；`scenes_before:["c5_04_02"]`（含 3 选项与 in-dialogue effect）；spot `evening_rest`（`bed_side`）→ 回房间休息结束本日。

#### 2009-10-03 c5_04 中秋（2 triggers）
- `c5_04_midautumn`：home（`mode:evening`），spawn `living`，slot night，标题 `["中秋","TIME"]`；npc `midautumn_mom`（`kitchen`，苏晴 `su_qing`，yaw 315，半径 1.25）→ `c5_04_03`；spot `midautumn_rest`（`bed_side`，半径 1.1）→ 回房间休息。

#### 2009-10-10 c5_05 校庆·穿镜魔术 第 1 部分（2 triggers）
- `c5_05_gate`：school_gate，spawn `default`，slot morning，标题 `["校庆 · 穿镜魔术","TIME"]`；spot `gate_to_hall`（`gate`）→ 从校庆游园会去礼堂。
- `c5_05_auditorium`：auditorium，spawn `door`，slot morning；`scenes_before:["c5_05_01"]`（整段校庆演出，含后台观演）；spot `auditorium_backstage`（`backstage`）→ `c5_05_02`（后台/操场父母/11 月 1 日倒计时）。

#### 2009-10-11 c5_05 校庆第二天（2 triggers）
- `c5_05_day2`：auditorium，spawn `default`，slot morning，标题 `["校庆第二天","TIME"]`；npc `day2_xiazhi`（`empty_seat`，夏栀 `xia_zhi`，yaw 45，半径 1.35）→ `c5_05_03`；spot `day2_leave`（`door`）→ 离开礼堂。

#### 2009-10-15 c5_06 钟怀远坦白（2 triggers）
- `c5_06_hall`：mirror_hall（默认清除自动 NPC，避免与触发 NPC 重复），spawn `center`，slot after_school，标题 `["钟怀远坦白","TIME"]`；npc `hall_zhong`（`doctor`，钟怀远 `zhong_huaiyuan`，yaw 0）→ `c5_06_01`；spot `hall_leave`（`exit`）→ 离开大厅。

#### 2009-10-20 c5_07 高远（2 triggers）
- `c5_07_basement`：old_school_basement，spawn `center`，slot after_school，标题 `["高远","TIME"]`；spot `basement_door`（`door`）→ `c5_07_01`（含 10/21–22 的追述旁白）；spot `basement_stairs`（`stairs`）→ 离开地下。

#### 2009-10-25 c5_08 成人礼（3 triggers）
- `c5_08_auditorium`：auditorium，spawn `default`，slot morning，标题 `["成人礼","TIME"]`；`scenes_before:["c5_08_01"]`；npc `auditorium_parents`（`parent_seat`，苏晴，yaw 0，半径 1.4）→ `c5_08_02`（家长信、信物、补锁 100%、3 选项均在该场景内按行级 `if`/effect 执行）。
- `c5_08_gate`：school_gate，spawn `default`，slot afternoon；npc `gate_friends`（`gate`，夏栀，yaw 0，半径 1.4）→ `c5_08_03`（伙伴祝福）。
- `c5_08_home`：home（`mode:evening`），spawn `exit`，slot night；spot `home_rest`（`bed_side`）→ 回家休息（无对白，完成「礼堂→校门口→家」动线）。

#### 2009-10-27 c5_08b 第 150 层「回声廊」（2 triggers）
- `c5_08b_floor150`：mirror_floor1，`floor_label:"镜界 · 第 150 层"`，`tint:[0.05,0.08,0.18,0.32]`，spawn `south`，slot night，标题 `["第 150 层 · 回声廊","TIME"]`；spot `floor150_echo`（`center`）→ `c5_08b_01`；spot `floor150_go`（`north`）→ 继续深入。

#### 2009-10-30 c5_08c 第 195 层「最后一扇门」（2 triggers）
- `c5_08c_floor195`：mirror_floor1，`floor_label:"镜界 · 第 195 层"`，`tint:[0.09,0.06,0.14,0.34]`，spawn `south`，slot night，标题 `["第 195 层 · 最后一扇门","TIME"]`；spot `floor195_door`（`center`）→ `c5_08c_01`；spot `floor195_go`（`north`）→ 离开第 195 层。

#### 2009-10-31 c5_09 最后的晚饭（2 triggers）
- `c5_09_dinner`：home（`mode:night`），spawn `living`，slot night，标题 `["最后的晚饭","TIME"]`；`scenes_before:["c5_09_01"]`（含 3 选项与 effect）；spot `dinner_desk`（`desk`）→ 回房间。
- `c5_09_bedroom`：home（`mode:night`），spawn `desk`，slot night；`scenes_before:["c5_09_02"]`（手机消息+浴室镜独白）；spot `bedroom_bed`（`bed_side`，半径 0.9）→ 走到床边睡觉，结束本日。

## 覆盖核对（python 自检）

自检脚本检查结果（全部通过）：

1. `json.load` 成功，UTF-8 无 BOM，`volume == 4`，`days` 13 条。
2. 日期集合与顺序＝ `2009-09-01, 09-10, 09-20, 10-01, 10-03, 10-10, 10-11, 10-15, 10-20, 10-25, 10-27, 10-30, 10-31`，逐日 `day.id` 与 `2009_events.json` 的 `key_days` 一致。
3. 24 个 `step.id` 全卷唯一；30 个 trigger 的 `id` 在各自 step 内唯一。
4. 所有 `scene` / `scenes_before` / `scenes_after` 均存在于 `chapter_vol4.json`；**22 / 22** 个对白场景全部被引用，且每个场景只引用 1 次，无遗漏/重复。
5. 所有 `map` 均在 schema 允许地图表内；所有 `spawn` 与 `anchor` 均在 `StoryDirector.ANCHORS` / `NEW_MAP_FALLBACK`（schema §5）对应地图锚点表中。
6. 所有 `slot` 在 `morning/afternoon/after_school/evening_study/night/late_night` 内；`map_props` 仅使用 `mode/phase/floor_label/tint`。
7. 每个 step 的出生点均不落在其任意 trigger 半径内（避免进入地图即自动触发）；其中 `c5_09_bedroom` 因 `desk` 与 `bed_side` 距离 1.16，将 `bedroom_bed` 半径调为 0.9；`c5_04_midautumn` 的 `midautumn_mom` 半径调为 1.25。
8. 每个关键日 trigger 数 2–4 个；24 个 step 每个都有至少 1 个可走 trigger。flow 中无 `effect`（避免与对白 JSON 重复结算），无 step/trigger 级 `cond`（本卷无按日期分流的分支）。
9. 标题 `title` 仅放在每日第一步（副标题 `"TIME"` 由 `TimeSystem.time_text()` 显示日期/星期/时段）。

## 引擎与内容注意事项

1. **新地图依赖**：本 flow 用到 schema §5.2 新地图 `car`、`school_office`、`school_gate`、`auditorium`、`old_school_basement`（其余为现有 `home`/`classroom`/`mirror_hall`/`mirror_floor1`/`lab_corridor`/`lab_room`）。这些 `.tscn`/`StoryLocationStage` 需按 schema 就绪；若缺失，`StoryDirector._enter_map()` 会警告并跳过该 step。
2. **`slot` 无 `evening`**：TimeSystem 的合法 slot 只有 morning/afternoon/after_school/evening_study/night/late_night。10/1、10/3、10/25、10/31 的“晚上”场景使用 `home` 的 `map_props.mode:"evening"` 做灯光/氛围，`slot` 用 `"night"`；10/31 两段按需求都设为 `home` + `mode:"night"`。
3. **多 required trigger 无顺序保证**：`StoryDirector._run_triggers()` 同时检查所有 trigger，玩家可任意顺序触发；同一 step 内多个 required trigger 的场景（10/3 妈妈/床、10/11 夏栀/门、10/15 钟博士/出口、10/20 门/楼梯、10/27/10/30 中央/北侧）不强制先后。`auto` 模式（自动回归）按数组顺序依次触发，数组顺序即预期顺序。若后续需要严格“先对话再离开”，可把出口 spot 拆成独立 step；目前出口 spot 在对话前触发也只是提前消失，不会跳过剧情。
4. **`c5_08_02` 条件行**：成人礼全部条件分支（未解锁递信物、已解锁把护身符/旧表带正、未解锁且 ≥80 补锁 100、100% / <100% 台词）都在对白 JSON 的行级 `if`/effect 中，本 flow 不重复条件或 effect；`DialogueUI` 按行顺序求值并即时结算该行 effect，直接播放即可。
5. **不重复结算**：本卷场景旗标（`c5_senior_start`、`c5_teacher_day`、`c5_xuwen_voice`、`c5_national_day`、`c5_school_festival`、`c5_zhong_confession`、`c5_gaoyuan_met`、`c5_coming_of_age`、`c5_150_clear`、`c5_195_clear`、`c5_birthday_wish`、`c5_last_supper`）、选项旗标（`c5_birthday_hint`、`c5_promise_return`、`c5_last_supper_vague`）和全部好感/属性/道具 effect 已在 `chapter_vol4.json`；flow 未添加任何 `effect`。
6. **未拆分对白 JSON 的落点说明**：10/10 的 `c5_05_01` 原文横跨操场游园会、礼堂演出与演出后反应，本次未改 `chapter_vol4.json`，把整段放在 auditorium 的 `c5_05_auditorium`（`scenes_before:["c5_05_01"]`）；`school_gate` 作为校庆入场步行 step，`c5_05_02` 后台段落仍在 auditorium 的 `backstage` 触发。若以后希望校门口只播游园会开场，可在对白 JSON 中按原句拆分 `c5_05_01` 并同步本 flow。
7. **10/25 第三段 `c5_08_home`** 没有对白（原剧本成人礼后直接转 10/31），仅保留 `home` 场景 + 回房间 spot 完成“礼堂→校门口→家”动线与一天收尾。
8. **`clear_npcs`**：`classroom` 的 9/1、9/10 使用 `phase:"class"` + `clear_npcs:false` 保留讲台上的陈立；9/1、9/20 的 `mirror_hall` 用 `clear_npcs:false` 保留自动大厅 NPC；10/15 的 `mirror_hall` 用默认 `clear_npcs:true`，由 trigger 生成唯一的钟怀远，避免与自动博士重叠。
9. **文本本地化**：标题与部分目标使用普通中文字符串（schema 允许 key 或文本；`obj.story.talk` 目标使用现有 key + `objective_args`）。若后续要做完整英文版，需要为这些标题/目标补 i18n key 或翻译。
10. **自动回归（`--story-test` / `story.auto`）**：`auto` 下所有 trigger 会自动依次触发（包括 spot），`scenes_before` 先播；本 flow 每个 step 都有 trigger，理论上可全自动跑通（需要新地图与 `main` 的 story 入口就绪）。
