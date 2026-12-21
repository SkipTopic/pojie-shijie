# 第一卷 3D 剧情流程（flow_vol1.json）说明

- 新建文件：`data/story/flow_vol1.json`（`volume: 1`）
- 对白来源：`data/dialogues/chapter_vol1.json`（为流程按原台词边界做了拆分，见下；所有台词/选项/effect 原样保留，总行数仍为 549）
- 规范依据：`docs/design/story_flow_schema.md`；执行器：`scripts/story/story_director.gd`
- 规模：**10 个关键日 / 31 个 step / 31 个 trigger**（23 个 npc + 8 个 spot）；**35 个对白子场景全部且仅被引用一次**；使用 11 张地图（`home`、`car`、`classroom`、`classroom_clean`、`clubroom`、`mirror_hall`、`mirror_floor1`、`street_shop`、`old_school`、`graveyard`、`school_office`）
- 日期与 `data/calendar/2009_events.json` 的 `key_days` 完全一致（3/2、3/6、3/8、3/22、3/29、4/4、4/12、4/19、4/26、4/30）
- 所有关键日均 **≥2 处可走 trigger**，且每个 step 都加载 3D 地图；`kind` 使用：normal 28、battle 1、stealth 1、exam 1
- flow 中只有两处流程性 effect：`c2_01_floor2` 的 `{"mirror_floor": 2}` 与 `c2_09_floor10_encounter` 的 `{"mirror_floor": 10}`；其余剧情 flag/好感/属性/裂镜武器均在 `chapter_vol1.json` 的台词行或选项里，flow 不重复写

## 逐日概览

| 日期 | id | steps（地图 / spawn / slot） | trigger 数 | 对白落点 |
|---|---|---|---:|---|
| 2009-03-02 | c2_01 | `c2_01_home`(home/morning/bed_wake) → `c2_01_car`(car/curb) → `c2_01_classroom`(classroom/phase=class/seat) → `c2_01_clubroom`(clubroom/default) → `c2_01_hall`(mirror_hall/default) → `c2_01_floor2`(mirror_floor1/battle/south) → `c2_01_evening`(classroom_clean/seat) → `c2_01_home_night`(home/night/exit) → `c2_01_late_night`(home/late_night/stealth/bed_side) | 7 | c2_01_02 / 03 / 04 / 05 / 05b / 06 + battle + 06b / 07 / 07b / 08 / 08b |
| 2009-03-06 | c2_02 | `c2_02_exam_classroom`(classroom/phase=explore/seat) → `c2_02_after_school_car`(car/curb) | 2 | c2_02_02 / 02b |
| 2009-03-08 | c2_02 | `c2_02_scores`(classroom/phase=explore/seat) → `c2_02_flower_shop`(street_shop/default) → `c2_02_home_dinner`(home/evening/exit) | 3 | c2_02_03 / 03b / 04 |
| 2009-03-22 | c2_03 | `c2_03_home_meeting`(home/evening/exit) | 2 | c2_03_01 |
| 2009-03-29 | c2_04 | `c2_04_gate`(old_school/center) → `c2_04_guard`(old_school/center) → `c2_04_corridor`(old_school/gate) → `c2_04_clubroom`(old_school/corridor) | 5 | c2_04_01 / 01b / 01c / 01d / 01e |
| 2009-04-04 | c2_05 | `c2_05_graveyard`(graveyard/steps) → `c2_05_car`(car/curb) → `c2_05_home`(home/night/exit) | 3 | c2_05_01 / 02 / 03 |
| 2009-04-12 | c2_06 | `c2_06_oldschool`(old_school/center) → `c2_06_mirror`(mirror_floor1/south) | 2 | c2_06_01 / 02 |
| 2009-04-19 | c2_07 | `c2_07_exam`(classroom/exam/seat) → `c2_07_home`(home/evening/exit) | 2 | c2_07_01 + exam + 01b / 02 |
| 2009-04-26 | c2_08 | `c2_08_classroom`(classroom/phase=explore/seat) → `c2_08_office`(school_office/default) → `c2_08_corridor`(old_school/gate) | 3 | c2_08_01 / 01b / 02 |
| 2009-04-30 | c2_09 | `c2_09_floor10_arrive`(mirror_floor1/south) → `c2_09_floor10_encounter`(mirror_floor1/south) | 2 | c2_09_01 / 01b |

## 各 step 细节

### 2009-03-02 c2_01 新队长第一天（7 triggers）
- `c2_01_home`：home（`mode:morning`），spawn `bed_wake`，slot morning，标题 `["第二章 · 正式生活","TIME"]`；`scenes_before:["c2_01_02"]`（闹钟/苏晴门外/林岳门口）；spot `home_exit`（`exit`，r=1.2，prompt“从玄关出门，去坐车”）。
- `c2_01_car`：car，spawn `curb`，slot morning；npc `car_dad`（`dad`，林岳 `lin_yue`，yaw 0）→ `c2_01_03`（车上三选项）。
- `c2_01_classroom`：classroom（`phase:"class"`，`clear_npcs:false` 保留讲台上的陈立），spawn `seat`，slot morning；npc `class_xiazhi`（`aisle_e`，夏栀 `xia_zhi`，yaw 270，r=1.35）→ `c2_01_04`（早读前教室；陈立已站在讲台）。
- `c2_01_clubroom`：clubroom，spawn `default`，slot after_school；`scenes_before:["c2_01_05"]`（社团教室：夏栀/顾清岚/按镜钥）；spot `club_mirror`（`mirror`，r=1.2，prompt“走进那面穿衣镜”，无 scene）→ 步行进入镜面。
- `c2_01_hall`：mirror_hall，spawn `default`，slot after_school（默认 `clear_npcs:true` 清掉大厅自动 NPC）；npc `hall_zhong`（`doctor`，钟怀远 `zhong_huaiyuan`，yaw 0）→ `c2_01_05b`（镜中大厅：第 2 层、1/8 流速、最后一枚备用镜钥）。
- `c2_01_floor2`：mirror_floor1，`map_props:{floor_label:"镜界 · 第 2 层", tint:[0.05,0.08,0.18,0.32]}`，spawn `south`，slot after_school；`kind:"battle"`：`scenes_before:["c2_01_06"]`（登台/站位/“来了！”直到“下次把眼睛睁开。”；0–18 行）→ 战斗（3 只 `mirror_shard` 分别在 `north`/`east`/`west`，`teammates:["gu_qinglan","xia_zhi"]`）→ `battle.post_scenes:["c2_01_06b"]`（最后一只镜屑碎成光点、糖、宝箱、队友；19–27 行）；step `effect:{"mirror_floor":2}`。
- `c2_01_evening`：classroom_clean，spawn `seat`，slot evening_study；npc `evening_chen`（`podium`，陈立 `chen_li`，yaw 0）→ `c2_01_07`（晚自习发呆 4 行）。
- `c2_01_home_night`：home（`mode:"night"`），spawn `exit`，slot night；npc `night_mom`（`living`，苏晴 `su_qing`，yaw 90）→ `c2_01_07b`（校门口爸爸接、回家喝汤、饭桌三选项、内心独白）。
- `c2_01_late_night`：home（`mode:"late_night"`），spawn `bed_side`，slot late_night；`kind:"stealth"`：`scenes_before:["c2_01_08"]`（凌晨 2:47 / 父母睡熟 / 走到浴室门口 / 第 2 层还没清完）→ 潜入（`stealth:{tutorial:true, success_scenes:["c2_01_08b"]}`）→ 摸到镜子后播 `c2_01_08b`（按进镜面 / 再回床上 / 白天是学生晚上是队长 / “居然有点带感”；`c2_day2_done` + 精力 -10 在对话末行）；`finish_day:true`。

### 2009-03-06 c2_02 第 1 部分 · 摸底考（2 triggers）
- `c2_02_exam_classroom`：classroom（`phase:"explore"`，只保留坐姿群演），spawn `seat`，slot afternoon，标题 `["摸底考","TIME"]`；npc `exam_chen`（`podium`，陈立 `chen_li`）→ `c2_02_02`（发卷/两选项/收卷周航/放学后校门口前的对话）。
- `c2_02_after_school_car`：car，spawn `curb`，slot afternoon；npc `car_dad_exam`（`dad`，林岳 `lin_yue`）→ `c2_02_02b`（校门口上车、车里问成绩与晚饭）；`finish_day:true`。

### 2009-03-08 c2_02 第 2 部分 · 成绩 + 妇女节（3 triggers）
- `c2_02_scores`：classroom（`phase:"explore"`），spawn `seat`，slot morning，标题 `["摸底考成绩 · 妇女节","TIME"]`；npc `scores_chen`（`podium`，陈立 `chen_li`）→ `c2_02_03`（成绩/陈立叮嘱/夏栀提妇女节）。
- `c2_02_flower_shop`：street_shop，spawn `default`，slot afternoon；spot `shop_carnation`（`counter`，r=1.2，prompt“买一支康乃馨”）→ `c2_02_03b`（买康乃馨旁白 + 林昼内心）。
- `c2_02_home_dinner`：home（`mode:"evening"`），spawn `exit`，slot night；npc `home_mom_womensday`（`living`，苏晴 `su_qing`，yaw 90）→ `c2_02_04`（妇女节晚饭 + 三选项；`c2_mock_result` 在对话选项前一行）；`finish_day:true`。

### 2009-03-22 c2_03 第一次家长会（2 triggers）
- `c2_03_home_meeting`：home（`mode:"evening"`），spawn `exit`，slot afternoon，标题 `["第一次家长会","TIME"]`；npc `meeting_mom`（`living`，苏晴 `su_qing`，yaw 90）→ `c2_03_01`（含 `if c2_mock_sleep` 的家长会回放 6 行、三选项、`c2_parent_meeting_done` 末行）；spot `meeting_room`（`bed_side`，r=1.1，prompt“回房间”，无 scene）；`finish_day:true`。

### 2009-03-29 c2_04 旧校舍第一次探索（5 triggers）
- `c2_04_gate`：old_school，spawn `center`，slot morning，标题 `["旧校舍 · 第一次探索","TIME"]`；`scenes_before:["c2_04_01"]`（电话/赶到门口）；npc `gate_xiazhi`（`gate`，夏栀 `xia_zhi`，yaw 180，r=1.35）→ `c2_04_01b`（顾清岚“别靠近这里”→林昼“总得有人去看”）。
- `c2_04_guard`：old_school，spawn `center`，slot morning；npc `gate_guard`（`guard`，门卫老周 `guard_zhou`/model `researcher_a`，yaw 0，r=1.35）→ `c2_04_01c`（老周拦人→顾清岚交涉→“别跑远。别乱碰镜子。”）；spot `old_school_gate`（`gate`，r=1.2，prompt“推开旧校舍的门”，无 scene）。
- `c2_04_corridor`：old_school，spawn `gate`，slot morning；npc `corridor_gu`（`corridor`，顾清岚 `gu_qinglan`，yaw 0）→ `c2_04_01d`（推门进走廊→周航跟来→旧教室→活动室门开）。
- `c2_04_clubroom`：old_school，spawn `corridor`，slot afternoon；npc `clubroom_zhou`（`clubroom`，周航 `zhou_hang`/model `student_c`，yaw 0）→ `c2_04_01e`（旧社团活动室：镜/影手/周航看到镜界/“我算过了。你们需要一个会算数的人。”/`c2_oldschool_first_done` 末行）；`finish_day:true`。

### 2009-04-04 c2_05 清明（3 triggers）
- `c2_05_graveyard`：graveyard，spawn `steps`，slot morning，标题 `["清明","TIME"]`；npc `grave_dad`（`grave`，林岳 `lin_yue`，yaw 0）→ `c2_05_01`（早起出门/公墓/爷爷的墓/父亲过去）。
- `c2_05_car`：car，spawn `curb`，slot morning；npc `car_dad_qingming`（`dad`，林岳 `lin_yue`）→ `c2_05_02`（校门口停车/旧图纸红圈/“你小时候，差点没从那栋楼里出来”/`parent_aff lin_yue +5` 末行）。
- `c2_05_home`：home（`mode:"night"`），spawn `exit`，slot night；npc `home_mom_qingming`（`kitchen`，苏晴 `su_qing`，yaw 315，r=1.35）→ `c2_05_03`（煮面/问七年前/“因为怕我疼”；`c2_qingming_done` 末行）；`finish_day:true`。

### 2009-04-12 c2_06 周航入队 + 裂镜觉醒（2 triggers）
- `c2_06_oldschool`：old_school，spawn `center`，slot morning，标题 `["周航入队 · 裂镜觉醒","TIME"]`；npc `oldschool_zhou`（`gate`，周航 `zhou_hang`/model `student_c`，yaw 180）→ `c2_06_01`（旧校舍门口集合/暗柜通道/第二面镜门）。
- `c2_06_mirror`：mirror_floor1，`map_props:{floor_label:"镜界 · 旧校舍镜像", tint:[0.08,0.07,0.16,0.34]}`，spawn `south`，slot afternoon；spot `mirror_enter`（`center`，r=1.2，prompt“走进旧校舍的镜像”）→ `c2_06_02`（镜界旧校舍镜像：影手/铁管断裂/裂镜觉醒武器 effect/周航入队/`c2_zhouhang_joined` 末行）；`finish_day:true`。

### 2009-04-19 c2_07 期中考试（2 triggers）
- `c2_07_exam`：classroom（`phase:"explore"`），spawn `seat`，slot morning，标题 `["期中考试","TIME"]`；`kind:"exam"`：`scenes_before:["c2_07_01"]`（考前夏栀/周航/顾清岚 + 考试铃；0–8 行）→ 开期中卷（`exam:{paper:"midterm"}`，读 `data/exam_midterm.json`，成绩结算）→ `scenes_after:["c2_07_01b"]`（考完对答案/“普通也挺好的”；9–15 行）。
- `c2_07_home`：home（`mode:"evening"`），spawn `exit`，slot night；npc `home_mom_noodles`（`living`，苏晴 `su_qing`，yaw 90）→ `c2_07_02`（吃面/“别太累”；`c2_midterm_done` + `iq +2` 末行）；spot `home_room`（`bed_side`，r=1.1，prompt“回房间”，无 scene）；`finish_day:true`。

### 2009-04-26 c2_08 家长会 / 顾清岚的休学秘密（3 triggers）
- `c2_08_classroom`：classroom（`phase:"explore"`），spawn `seat`，slot morning，标题 `["家长会 · 顾清岚的休学秘密","TIME"]`；npc `class_gu`（`back_door`，顾清岚 `gu_qinglan`，yaw 270）→ `c2_08_01`（同学议论休学/林昼看见后门的顾清岚/教导主任叫她/林昼跟到办公室门口）。
- `c2_08_office`：school_office，spawn `default`，slot morning；npc `office_dean`（`dean`，教导主任 `dean`/model `chen_li`，yaw 90）→ `c2_08_01b`（办公室对质/林昼揽责/写检查/副会长暂留）。
- `c2_08_corridor`：old_school，spawn `gate`，slot afternoon；npc `corridor_gu_secret`（`corridor`，顾清岚 `gu_qinglan`，yaw 0）→ `c2_08_02`（走廊：谢谢/顾清晏/旧徽章/“我梦到过那栋楼”/“别一个人来”；`c2_gu_secret_done` + `affection.gu_qinglan +1` 末行）；`finish_day:true`。

### 2009-04-30 c2_09 第 10 层（2 triggers）
- `c2_09_floor10_arrive`：mirror_floor1，`map_props:{floor_label:"镜界 · 第 10 层", tint:[0.06,0.07,0.16,0.34]}`，spawn `south`，slot after_school，标题 `["第 10 层","TIME"]`；npc `floor10_zhou`（`center`，周航 `zhou_hang`/model `student_c`，yaw 180）→ `c2_09_01`（入口/已知敌人/石柱与祭坛/窥眼浮现/“散开！”；0–13 行）。
- `c2_09_floor10_encounter`：mirror_floor1，同 `floor_label`/`tint`，spawn `south`，slot after_school；spot `floor10_watcher`（`north`，r=1.2，prompt“迎战窥眼”）→ `c2_09_01b`（窥眼战/夏棠发带线索/第 20 层预告/“队长”自觉；`c2_floor10_clear` 末行）；step `effect:{"mirror_floor":10}`；`finish_day:true`。

> 说明：c2_09 采用“过场 + spot 触发”而非 `kind:"battle"`（schema 与任务均允许），以完整保留原文中窥眼射光弹、霜线/橘焰/裂镜配合的战斗叙述，不额外拆分战斗前后文本。

## 对白 JSON 的流程适配拆分（chapter_vol1.json）

原 22 个对白小节仍全部保留原 ID；为了对应 3D 地图切换 / 战斗前后 / 考试前后，按原台词边界新增 13 个带后缀子场景（合计 **35 个子场景 / 549 行**；逐行内容与拆分前完全一致，`json.load` 与 `check_story_data.py` 均通过）：

| 原场景 | 拆分后子场景 ID（name；行区间 0-based） | 拆分原因 |
|---|---|---|
| c2_01_05 | `c2_01_05` 放学后 · 社团教室 [0:9]；`c2_01_05b` 镜中大厅 [9:27] | 社团教室 → 镜中大厅切图 |
| c2_01_06 | `c2_01_06` 第 2 层 [0:19]；`c2_01_06b` 第 2 层 · 战后 [19:28] | battle 战前/战后 |
| c2_01_07 | `c2_01_07` 晚自习 [0:4]；`c2_01_07b` 晚上 · 家 [4:16] | 教室晚自习 → 回家晚饭切图 |
| c2_01_08 | `c2_01_08` 凌晨 2:47 [0:4]；`c2_01_08b` 凌晨 2:47 · 镜界归来 [4:8] | 潜入前独白 / 摸镜成功后台词 |
| c2_02_02 | `c2_02_02` 3/6 周五 · 摸底考 [0:12]；`c2_02_02b` 放学后 · 校门口 [12:19] | 教室考试 → 校门口林岳的车 |
| c2_02_03 | `c2_02_03` 3/8 周日 · 成绩 + 妇女节 [0:12]；`c2_02_03b` 校门口 · 花店 [12:14] | 教室 → street_shop 买花 |
| c2_04_01 | `c2_04_01` 旧校舍门口 [0:7]；`c2_04_01b` 旧校舍门口 · 顾清岚的阻拦 [7:13]；`c2_04_01c` 旧校舍门口 · 门卫老周 [13:23]；`c2_04_01d` 旧校舍走廊 · 周航跟来 [23:45]；`c2_04_01e` 旧社团活动室 · 镜与影手 [45:78] | 老校舍多 NPC / 多地点探索（夏栀、老周、顾清岚、周航各自触发） |
| c2_07_01 | `c2_07_01` 4月19日 周日 · 期中考试（简场） [0:9]；`c2_07_01b` 考完 · 教室 [9:16] | exam 的 scenes_before / scenes_after |
| c2_08_01 | `c2_08_01` 4月26日 周日 · 家长会 / 顾清岚的休学秘密 [0:8]；`c2_08_01b` 教导主任办公室 [8:22] | 教室/走廊 → school_office |
| c2_09_01 | `c2_09_01` 4月30日 周四 · 第 10 层 [0:14]；`c2_09_01b` 第 10 层 · 窥眼 [14:48] | 第 10 层入口 → 窥眼遭遇（两处可走触发） |

- 拆分前 22 个场景的 `id`、选项块、行级 `if`（c2_03_01 的 6 条 `c2_mock_sleep`）与行级 `effect`（`c2_day2_done`、`c2_mock_result`、`c2_parent_meeting_done`、`c2_oldschool_first_done`、`c2_qingming_done`、`c2_zhouhang_joined`、`c2_midterm_done`、`c2_gu_secret_done`、`c2_floor10_clear`、`cracked_mirror` 等）全部原样保留，未新增/删除任何台词；`docs/reports/vol1_curation.md` 已同步注明拆分。
- 拆分前后逐行比对（按 base 展平）完全一致：549 → 549 行；选项块 5、选项 14 不变。

## 覆盖核对（python 自检）

1. `json.load` 成功，UTF-8 无 BOM，`volume == 1`，`days` 10 条；日期顺序与 `2009_events.json` 的 `key_days` 一致（2009-03-02 … 2009-04-30）。
2. 31 个 `step.id` 全卷唯一；31 个 trigger 的 `id` 在各自 step 内唯一；每个 step 均设置合法 `map`，`spawn` 与 trigger/anchor 均在 `StoryDirector.ANCHORS` / `NEW_MAP_FALLBACK`（schema §5）列表内。
3. 所有 `scene` / `scenes_before` / `scenes_after` / `battle.post_scenes` / `stealth.success_scenes` 均存在于 `chapter_vol1.json`；**35 / 35** 个子场景全部被引用且每个只引用 1 次，无遗漏/重复。
4. 每个 step 的 `spawn` 到本 step 任意 trigger 的距离均大于该 trigger `radius`（无“进图即触发”）；多 required trigger 的 step（3/22、3/29 guard、4/19 home）中 spot 触发器无 scene，顺序不影响对白完整性。
5. 每个关键日 trigger 数：7 / 2 / 3 / 2 / 5 / 3 / 2 / 2 / 3 / 2（均 ≥2）；`kind`：normal 28、battle 1、stealth 1、exam 1。
6. `tools/check_story_data.py` 全项目结果：`chapter_vol1.json scenes=35 lines=549 choices=5`；`flows: days=51 dates=51 new_scenes_ref=140`；**errors=0 warnings=0**。
7. 未在 flow 写任何 `trigger.effect`；无重复对白 JSON 已含的 flag/好感/武器 effect；只有 `mirror_floor: 2`（3/2 第 2 层）与 `mirror_floor: 10`（4/30 第 10 层）两处流程层数。

## 引擎与主程序注意事项

1. **新地图依赖**：本 flow 使用 schema §5.2 新地图 `car`、`old_school`、`graveyard`、`street_shop`、`school_office`（其余为现有 `home`/`classroom`/`classroom_clean`/`clubroom`/`mirror_hall`/`mirror_floor1`）。截至本报告写入时 `scripts/boot/main.gd` 的 `MAP_SCENES` 已登记这些 key，但 `scenes/maps/` 尚未出现对应 `.tscn`（`StoryLocationStage`）；需由主程序/场景任务按 schema §5.2 补齐，否则 `StoryDirector._enter_map()` 会警告并跳过该 step。
2. **`kind:"exam"` 的实际执行**：`StoryDirector._run_step()` 读取的是 **step 级** `scenes_before` / `scenes_after`（不使用 `exam.scenes_before/after`），随后 `_run_exam()` 打开 `exam_panel`（固定读 `data/exam_midterm.json`，`exam.paper` 当前未参与加载），结束后结算 `_apply_exam_rewards()`（置 `c2_midterm_exam_done` 并按平均分加 IQ/父母好感）。本 flow 已把考前/考后放在 step 级；`c2_07_02` 对话末行另有原剧本的 `c2_midterm_done` + IQ +2，二者会叠加，如需只保留一套请在主程序/对话 JSON 二选一。
3. **`kind:"battle"` 的实际执行**：`_run_battle_step()` 忽略 `enemies[].kind`，用 `spawn_enemy_at()` 生成 `mirror_shard`（本 flow 正好全是镜屑）；`scenes_before` 在开战前播放，`battle.post_scenes` 在清场后播放；本 step 不经过 `_run_triggers()`，因此没有 triggers 属正常。`start_delay` 当前未使用；`combat.auto` 在 `--story-test` 下自动战斗。
4. **`kind:"stealth"` 的实际执行**：`_run_stealth()` 固定 `tutorial=true`（`stealth.tutorial` 字段仅供规范存档），以 home 的 `mirror` 锚点（-1.2,-3.0）作为终点，成功后在 `stealth.success_scenes` 播放 `c2_01_08b`；`scenes_before`（`c2_01_08`）在进入 map 后、潜入开始前播放。自动模式 0.4s 后直接把玩家传送到镜前。
5. **`clear_npcs` 与自动 NPC**：所有 step 默认 `clear_npcs:true`，由 trigger 生成剧情 NPC（避免与 home 自动父母、mirror_hall 自动钟怀远/顾清岚/夏栀重复）。`c2_01_classroom` 例外：`phase:"class"` + `clear_npcs:false` 保留自动生成的讲台陈立，只额外用 trigger 生成夏栀；`c2_01_hall` 默认清除大厅自动 NPC 后由 `hall_zhong` 生成钟怀远。
6. **多 required trigger 的顺序**：`StoryDirector._run_triggers()` 同时检测所有 trigger，玩家可任意顺序触发；本 flow 中同 step 多 required 的 spot（`meeting_room`、`old_school_gate`、`home_room`）都没有 `scene`，只作走位/推进，先触发也不会跳过或重复对白。若后续希望强制顺序，可把 spot 拆成独立 step。
7. **spot 触发器的提示与走位点**：所有 8 个 spot trigger 都设置了中文 `prompt`（`home_exit`、`club_mirror`、`shop_carnation`、`meeting_room`、`old_school_gate`、`mirror_enter`、`home_room`、`floor10_watcher`）；其中 `home_exit`、`club_mirror`、`meeting_room`、`old_school_gate`、`home_room` 无 `scene`，是纯走位/推进触发器（自动模式下也会按数组顺序自动触发并消失），其余 3 个分别播放 `c2_02_03b`、`c2_06_02`、`c2_09_01b`。
8. **标题/目标本地化**：`title` 与部分 `objective` 使用普通中文字符串（schema 允许 key 或文本）；`objective` 中 `obj.story.talk`（带 `objective_args.name`）、`obj.clubroom`、`stealth.objective` 使用现有 i18n key。若后续需要完整英文 UI，请为这些标题/目标补 key 或翻译。
9. **c2_08 走廊地图**：原剧本 `c2_08_02` 是“办公室外的走廊/夕阳”，schema 没有独立走廊地图；本 flow 按任务提示（“走廊/old_school 梧桐树下”）把该 step 放在 `old_school` 的 `corridor` 锚点（spawn `gate`）。如主程序更希望用 `school_office` 的走廊，可只改该 step 的 `map`/`spawn`/`anchor`，不影响对白 id。
10. **c2_05 墓园开场**：`c2_05_01` 前 4 行是“早上六点、在家门口/车上”的过渡台词，随后才到公墓；为保持任务要求的 graveyard 地图未再拆分，整段由 `grave_dad` 在墓园触发。若想更贴地，可再拆 0–3 行为 home/graveyard 过渡（需同步 flow）。
11. **c2_04 拆分后地图复用**：3/29 的 4 个 step 都加载 `old_school`（不同 spawn/trigger 锚点），通过 4 个 NPC（夏栀、门卫老周、顾清岚、周航）逐步推进；`old_school` 需具备 `center`/`gate`/`guard`/`corridor`/`clubroom` 锚点与合理通行空间。
12. **自动回归**：`--story-test=vol1`（`story.auto=true`）下 trigger 全部按数组顺序自动触发、battle 自动战斗、stealth 自动到镜前、exam 自动作答；前提是新地图、`StoryLocationStage`、`exam_midterm.json` 就绪。本次仅用 python 校验（未运行 Godot）。
