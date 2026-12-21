# 第二卷 3D 剧情流程报告（`data/story/flow_vol2.json`）

- 新建：`data/story/flow_vol2.json`（`volume: 2`，7 个关键日、23 个 step、21 个 trigger）
- 微调：`data/dialogues/chapter_vol2.json`（仅按地点/战斗前后拆分场景，**原台词、选项与 effect 一字未改**；30 个子场景 / 530 行保持不变）
- 关键日与 `data/calendar/2009_events.json` 的 `key_days` 完全一致：2009-05-01 / 05-10 / 05-17 / 05-24 / 05-27 / 05-28 / 05-31。
- 本报告列出的场景 id 为最终列表（覆盖 `vol2_curation.md` 中的旧 11 场景列表）。

## 一、每日 steps 概览

### 2009-05-01 · c3_01 劳动节（3 steps / 2 triggers，均 home）
| step | map / 时段 | 对白 | trigger | 说明 |
|---|---|---|---|---|
| `c3_01_home` | home（morning/spawn living） | `scenes_before:[c3_01_01]` | `mom_balcony`（npc 苏晴 @balcony）→ `c3_01_02` | 标题卡「第三章 · 妈妈，我没事」；阳台擦窗、苏晴试探晚上出门与手上的伤 |
| `c3_01_kitchen` | home（evening/spawn exit） | — | `mom_kitchen`（npc 苏晴 @kitchen）→ `c3_01_03` | 大扫除分工选项、厨房帮忙、晚上饭桌与母亲节引线 |
| `c3_01_night` | home（night/spawn bed_side） | `scenes_before:[c3_01_04]` | —（纯过场） | 门缝纸条与内心独白（`c3_labor_day` 在原台词行生效） |

### 2009-05-10 · c3_02 母亲节（3 steps / 3 triggers，street_shop → home）
| step | map / 时段 | 对白 | trigger | 说明 |
|---|---|---|---|---|
| `c3_02_shop` | street_shop（morning/spawn default） | — | `shop_wang`（npc 王姐 @wang）→ `c3_02_01` | 标题卡「母亲节」；买两支康乃馨 |
| `c3_02_home` | home（morning/spawn exit） | `scenes_before:[c3_02_06]` | `home_mom_day`（npc 苏晴 @living）→ `c3_02_02` | 回家、与林岳对话；送花煮面与 3 选项 |
| `c3_02_night` | home（night/spawn desk） | `scenes_before:[c3_02_03]` | `home_mom_night`（npc 苏晴 @bed_side, radius 0.9）→ **`scene_variants`** | 共同前置 `c3_02_03` 播完后：`{"aff_gte":{"su_qing":80}}`→`c3_02_04`（完整心结），`{"aff_lt":{"su_qing":80}}`→`c3_02_05`（短版本）；`scene` 兜底 `c3_02_05` |

分支说明：
- 共同前置：`c3_02_01 → c3_02_06 → c3_02_02 → c3_02_03`（`c3_02_01`+`c3_02_06` 为原「一、早晨」拆成小卖部/回家两段）。
- 分支 A（`c3_02_04`）与分支 B（`c3_02_05`）在 `home_mom_night` 触发时按**当时** `su_qing` 好感二选一（`c3_02_02` 选项结算之后）。分支 A 的 `set_affection:100` + `mom_heart_unlocked` + `charm/first_aid_kit` 与分支 B 的 `parent_aff_short` + `mom_heart_pending` 均在 `chapter_vol2.json` 的选项/台词行 effect 中，flow 未重复。

### 2009-05-17 · c3_03 顾清岚危机（5 steps / 5 triggers，home → school_office → old_school → home）
| step | map / 时段 | 对白 | trigger | 说明 |
|---|---|---|---|---|
| `c3_03_home_morning` | home（morning/spawn bed_side） | `scenes_before:[c3_03_01]` | `c3_03_home_exit`（spot @exit） | 标题卡「顾清岚的“暴露”危机」；周航电话 |
| `c3_03_office` | school_office（spawn door） | `scenes_before:[c3_03_02]` | `c3_03_office_dean`（npc 教导主任 @dean）→ `c3_03_03` | 门外偷听→推门顶下→记过/通报→走廊陈立谈话（同 scene 内） |
| `c3_03_corridor` | school_office（spawn default） | — | `c3_03_corridor_gu`（npc 顾清岚 @center）→ `c3_03_04` | 三楼走廊追上顾清岚，3 选项（汇入同一段下文） |
| `c3_03_old_school` | old_school（afternoon/spawn corridor） | — | `c3_03_old_school_gu`（npc 顾清岚 @yard）→ `c3_03_05` | 旧校舍外梧桐树下交底；护身符红布边为行级 `if` |
| `c3_03_home_night` | home（night/spawn living） | `scenes_before:[c3_03_06]` | `c3_03_home_bed`（spot @bed_side） | 晚上饭桌；心结条件末尾行结算 6 个收尾 flag |

### 2009-05-24 · c3_04 夏栀独自去第 20 层 + 碎镜守卫（5 steps / 4 triggers + 1 battle）
| step | map / 时段 | 对白 | trigger / 机制 | 说明 |
|---|---|---|---|---|
| `c3_04_home_morning` | home（morning/spawn bed_side） | `scenes_before:[c3_04_01]` | `c3_04_home_exit`（spot @exit） | 标题卡「第 20 层 · 碎镜守卫」；早上电话 |
| `c3_04_hall` | mirror_hall（spawn default） | `scenes_before:[c3_04_02]` | `c3_04_hall_zhong`（npc 钟怀远 @doctor）→ `c3_04_03` | 镜中大厅集合、碎镜守卫/引雷芯说明、下第 20 层前的 2 选项 |
| `c3_04_floor20` | mirror_floor1（spawn south） | `scenes_before:[c3_04_04]` | **`kind:"battle"`**：`boss:"shard_guardian"`、`boss_anchor:"north"`、`teammates:["gu_qinglan"]`、`post_scenes:["c3_04_05","c3_04_06"]`、`start_delay:0.6` | `map_props.floor_label:"镜界 · 第 20 层"` + tint；`effect:{"mirror_floor":20}`；标题卡「第 20 层 · 守门厅」 |
| `c3_04_hall_return` | mirror_hall（afternoon/spawn center） | — | `c3_04_hall_exit`（spot @exit） | 回 mirror_hall 收尾（纯走位步，无对白）：走到出口离开 |
| `c3_04_home_night` | home（night/spawn living） | `scenes_before:[c3_04_07]` | `c3_04_home_bed`（spot @bed_side） | 晚上回家；条件行结算 `c3_20F_cleared` 等 6 个收尾 flag |

战斗拆分对应：
- `c3_04_04` = 到达守门厅、碎镜守卫出现、夏栀对话、守卫挥盾（原 29–48 行）→ `scenes_before`
- `c3_04_05` = 「让开——！」→ 裂镜/霜线/橘焰/引雷芯配合 → 「【音效】轰——！」→ **盾碎了** → **还给我——！** → **镜茧线索**（头绳/刻字镜片/钟怀远对讲机）→ 回程电梯（原 49–88 行）→ `post_scenes[0]`
- `c3_04_06` = 到了镜中大厅 → **夏栀哭** → 顾清岚/林昼/周航安慰 → **选项**（原 89–115 行）→ `post_scenes[1]`
- `c3_04_07` = 晚上九点回家与苏晴（原 116–126 行）→ `c3_04_home_night`

### 2009-05-27 · c3_05 第 1 部分（3 steps / 3 triggers，school_corridor → classroom → school_corridor）
| step | map / 时段 | 对白 | trigger | 说明 |
|---|---|---|---|---|
| `c3_05_canteen` | school_corridor（afternoon/spawn default） | `scenes_before:[c3_05_01]` | `c3_05_canteen_exit`（spot @end） | 标题卡「豆沙粽与空位」；食堂纸粽子/夏栀的豆沙粽/去高三教学楼 |
| `c3_05_classroom` | classroom（phase:"explore"/spawn back_door） | — | `c3_05_class_xiazhi`（npc 夏栀 @window）→ `c3_05_04` | 高三（1）班后门→靠窗空桌、便签、下楼前对话（含 `xiatai_bean_paste_zongzi`） |
| `c3_05_downstairs` | school_corridor（after_school/spawn default） | `scenes_before:[c3_05_05]` | `c3_05_downstairs_exit`（spot @end） | 下楼时夏栀“下次一起去”的约定 |

### 2009-05-28 · c3_05 第 2 部分（2 steps / 2 triggers，river_park → home）
| step | map / 时段 | 对白 | trigger | 说明 |
|---|---|---|---|---|
| `c3_05_park` | river_park（morning/spawn center） | — | `park_xiazhi`（npc 夏栀 @bench）→ `c3_05_02` | 标题卡「端午」；长椅豆沙粽与便签、江风 |
| `c3_05_dinner` | home（evening/spawn exit） | — | `dinner_mom`（npc 苏晴 @living）→ `c3_05_06` | 晚上林家饭桌、差点坦白、3 选项（含 `c3_almost_told_parents` / `c3_parents_waiting`） |

### 2009-05-31 · c3_05 第 3 部分（2 steps / 2 triggers，mirror_hall → home）
| step | map / 时段 | 对白 | trigger | 说明 |
|---|---|---|---|---|
| `c3_05_hall` | mirror_hall（after_school/spawn default） | — | `c3_05_hall_zhong`（npc 钟怀远 @doctor）→ `c3_05_03` | 标题卡「五月的最后一天」；已清理层数 19→20、第 50 层留到暑假 |
| `c3_05_room` | home（night/spawn desk） | `scenes_before:[c3_05_07]` | `room_bed`（spot @bed_side, radius 0.8） | 台灯下“妈，我没事 / 我会回来的”卷末独白与收尾 flag |

## 二、地图与 trigger 统计

- 使用地图：`home`（11 steps）、`street_shop`（1）、`school_office`（2）、`old_school`（1）、`mirror_hall`（3）、`mirror_floor1`（1）、`school_corridor`（2）、`classroom`（1）、`river_park`（1）。均为 schema §5 合法 key；`car/old_school_basement/hospital/graveyard/qingshi_du/repair_shop/auditorium/school_gate/mirror_lake` 本卷剧情未用到。
- Trigger 合计 **21**：13 个 `npc`（苏晴×5、王姐×1、教导主任×1、顾清岚×2、钟怀远×2、夏栀×2）+ 8 个 `spot`（出门/回家/离开/睡觉等走位点）。每日均 ≥2 处，无整日纯过场。
- 分布：5/01 2、5/10 3、5/17 5、5/24 4（另 1 battle）、5/27 3、5/28 2、5/31 2。
- 步数：7 日共 23 steps（5/01 3、5/10 3、5/17 5、5/24 5、5/27 3、5/28 2、5/31 2）。

## 三、场景 ID 覆盖核对（`chapter_vol2.json` 30/30 全部被 flow 引用）

| 日期 | 对白场景使用方式 |
|---|---|
| 5/01 | `c3_01_01`（before）、`c3_01_02`（trigger）、`c3_01_03`（trigger）、`c3_01_04`（before） |
| 5/10 | `c3_02_01`（trigger）、`c3_02_06`（before）、`c3_02_02`（trigger）、`c3_02_03`（before）、`c3_02_04`/`c3_02_05`（scene_variants 二选一） |
| 5/17 | `c3_03_01`（before）、`c3_03_02`（before）、`c3_03_03`（trigger）、`c3_03_04`（trigger）、`c3_03_05`（trigger）、`c3_03_06`（before） |
| 5/24 | `c3_04_01`（before）、`c3_04_02`（before）、`c3_04_03`（trigger）、`c3_04_04`（before）、`c3_04_05`/`c3_04_06`（battle.post_scenes）、`c3_04_07`（before） |
| 5/27 | `c3_05_01`（before）、`c3_05_04`（trigger）、`c3_05_05`（before） |
| 5/28 | `c3_05_02`（trigger）、`c3_05_06`（trigger） |
| 5/31 | `c3_05_03`（trigger）、`c3_05_07`（before） |

- 分支 cond 覆盖：`c3_02` 的 `scene_variants` 为 `aff_gte su_qing 80`（`c3_02_04`）与 `aff_lt su_qing 80`（`c3_02_05`），两条件互斥且穷尽；无其他分支场景。
- 无 flow 重复 effect：flow 中只有 `c3_04_floor20.effect = {"mirror_floor":20}`；其余好感/属性/flag/道具均由 `chapter_vol2.json` 的选项/台词行 effect 结算。

## 四、本次拆分后的最终场景 id（30 个，台词 530 行不变）

原 11 场景按地点/战斗前后拆为 30 个；以下未列出的 4 个（`c3_02_02`、`c3_02_03`、`c3_02_04`、`c3_02_05`）未改动。

| 原场景 | 拆分后 id / 行区间（原行号） | 说明 |
|---|---|---|
| `c3_01_01`（48 行） | `c3_01_01`[0–11]、**`c3_01_02`**[12–26]、**`c3_01_03`**[27–42]、**`c3_01_04`**[43–47] | 清晨客厅 / 阳台擦窗 / 厨房·饭桌（含选项）/ 夜晚纸条 |
| `c3_02_01`（14 行） | `c3_02_01`[0–6]、**`c3_02_06`**[7–13] | 街口小卖部 / 回到家 |
| `c3_03_01`（130 行） | `c3_03_01`[0–3]、**`c3_03_02`**[4–15]、**`c3_03_03`**[16–70]、**`c3_03_04`**[71–86]、**`c3_03_05`**[87–121]、**`c3_03_06`**[122–129] | 清晨电话 / 教导处门外 / 办公室+走廊陈立 / 三楼走廊追顾清岚（含选项）/ 旧校舍梧桐树下 / 晚上饭桌 |
| `c3_04_01`（127 行） | `c3_04_01`[0–4]、**`c3_04_02`**[5–18]、**`c3_04_03`**[19–28]、**`c3_04_04`**[29–48]、**`c3_04_05`**[49–88]、**`c3_04_06`**[89–115]、**`c3_04_07`**[116–126] | 清晨电话 / 镜中大厅集合 / 钟怀远+下20层选项 / 到达守门厅+守卫出现 / 破盾+镜茧线索 / 夏栀哭+选项 / 晚上回家 |
| `c3_05_01`（38 行） | `c3_05_01`[0–8]、**`c3_05_04`**[9–26]、**`c3_05_05`**[27–37] | 食堂 / 高三（1）班空桌 / 放学下楼 |
| `c3_05_02`（40 行） | `c3_05_02`[0–5]、**`c3_05_06`**[6–39] | 河滨公园 / 林家饭桌（含选项） |
| `c3_05_03`（21 行） | `c3_05_03`[0–11]、**`c3_05_07`**[12–20] | 镜中大厅 / 林昼房间卷末 |

- 新增（**加粗**）19 个场景 id：`c3_01_02`、`c3_01_03`、`c3_01_04`、`c3_02_06`、`c3_03_02`–`c3_03_06`、`c3_04_02`–`c3_04_07`、`c3_05_04`–`c3_05_07`。
- 每个新场景的 `name` 已改为对应地点/段落标题，`base` 仍为原 `c3_0X`；所有 line 对象（含 `if`、`effect`、选项块）逐项原样搬运，未增删改台词；拆分前后全量行对象多重集合比对一致（530 行、8 选项块、21 选项、15 条行级 `if`）。

## 五、自检结果（Python）

- `flow_vol2.json` `json.load` 通过、UTF-8 无 BOM；7 天日期与 `key_days` 一致；23 个 step id 全局唯一。
- 21 个 trigger id 全局唯一；所有 `scene`/`scenes_before`/`scenes_after`/`scene_variants[].scene`/`battle.post_scenes` 均存在；`chapter_vol2.json` 30/30 场景均被引用，无多余引用。
- 所有 `map` 在 schema §5 地图表内；所有 `spawn` / trigger `anchor` 在对应地图 schema 锚点列表内；按实际锚点坐标校验 `spawn` 均不在 trigger 半径内（避免进入即自动触发）；`c3_02_night` 的 `bed_side` 半径 0.9（desk→bed_side 约 1.16m）、`c3_05_room` 的 `bed_side` 半径 0.8。
- 分支路径模拟：从 `mom_heart_unlocked` 未解锁、`su_qing=75` 与 `su_qing=50` 两条初始状态跑完 7 天 flow，分别走 `c3_02_04` / `c3_02_05`；播放场景均为 29 个（30 减去未选分支），场景顺序与原文/拆分顺序完全一致；条件行按 `mom_heart_unlocked` 正确过滤；分支 A 得到 `su_qing=100` + `mom_heart_unlocked` + `charm/first_aid_kit`，分支 B 得到 `mom_heart_pending` 且不触发心结；`c3_20F_cleared`、`c3_gu_crisis_done`、`xiazhi_learned_to_ask`、`xiatai_bean_paste_zongzi`、`c3_dragon_boat_done`、`engraved_shard`、`xia_tang_hairband` 等全部落地；`mirror_floor` 在第 20 层战斗步后置 20。

## 六、引擎需注意事项

1. **场景级分支**：`c3_02_night.home_mom_night` 使用 trigger `scene_variants`，依赖 `StoryCond.check` 的 `aff_gte/aff_lt`；若以后改写为 step 级 `cond`，注意 `su_qing` 好感必须按 `c3_02_02` 选项结算后的值判断（>=80 走 `c3_02_04`，<80 走 `c3_02_05`）。
2. **第 24 日战斗**：`c3_04_floor20` 为 `kind:"battle"`，`scenes_before=[c3_04_04]` 播完自动开战；`boss="shard_guardian"`、`boss_anchor="north"`、`teammates=["gu_qinglan"]`；战后 `post_scenes=[c3_04_05,c3_04_06]`，随后才应用 `effect.mirror_floor=20` 并进入 `c3_04_hall_return`。战败按引擎逻辑重开本场，不影响 flow。
3. **post_scenes 的地点措辞**：按任务要求 `c3_04_06`（“到了镜中大厅…夏栀哭/选项”）放在 `battle.post_scenes`，因此这段对白播放时地图仍为 `mirror_floor1`；之后 `c3_04_hall_return` 才真正回到 `mirror_hall`（该步无对白，仅走到 `exit`）。若需画面与旁白地点完全一致，可把 `c3_04_06` 从 `post_scenes` 移到 `c3_04_hall_return.scenes_before`（其余不变）。
4. **条件行与 effect**：`c3_03_05`、`c3_03_06`、`c3_04_07`、`c3_05_06` 仍有行级 `if`（`mom_heart_unlocked` / `not_flag`），且 `c3_03_06` / `c3_04_07` 的收尾 flag 挂在“两种条件末行”上；这些场景分别作为对应 step 的 `scenes_before` / trigger 场景播放，请勿跳过被过滤行以外的收尾行。
5. **纯走位/纯过场步**：`c3_01_night` 无 triggers（`scenes_before=[c3_01_04]` 纯过场）；`c3_04_hall_return` 无 `scenes_before`（仅 spot trigger 走位）。均符合 schema（空 triggers → 过场；单 spot → 走位后完成）。
6. **新地图依赖**：本卷用到 `street_shop`、`school_office`、`old_school`、`river_park`（其余为现有地图）；已核对 `main.gd MAP_SCENES` 与 `scripts/stages/story_location_stage.gd` 实际存在并支持所用锚点（`wang`、`dean/door/center`、`corridor/yard`、`center/bench`）。
7. **i18n**：拆分导致 `chapter_vol2.json` 的场景 id 与行号变化；`DialogueUI` 对白 key 为 `dlg.<scene_id>.<index>`、选项 `.cN/.rN`，发布英文前需重新运行 `tools/build_i18n_dialogue.py` 生成 `data/i18n/dialogue_en.json`。flow 内 `title`/`prompt`/`objective` 采用中文字面量（与 `flow_vol4.json` 一致），如需英文可后续换 i18n key。
8. **自动回归**：`--story-test=vol2`（auto_play + auto_combat）会顺序触发所有 trigger 并自动选每个选项 1；按 `_prep_story_state("2009-05-01")`（`su_qing` 初始 75 → 大扫除/母亲节选项后封顶 80）会走分支 A `c3_02_04`；分支 B `c3_02_05` 已用 Python 模拟低好感路径验证。
9. **5/27 食堂**：schema 无食堂地图，`c3_05_canteen` 使用 `school_corridor` 承载食堂门口/前往高三教学楼的对白，`c3_05_classroom` 用 `classroom` + `phase:"explore"`（后门 `back_door` 出生、`window` 处夏栀 NPC 触发空桌段），符合任务“可用 classroom + 走廊/后门”的说明。
