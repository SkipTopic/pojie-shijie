# 第三卷（第四章 · 高考与暑假）3D 剧情 Flow 报告

- 文件：`data/story/flow_vol3.json`（`{"volume":3,"days":[...]}`，12 个关键日、36 个 step、34 个 trigger）
- 对白：`data/dialogues/chapter_vol3.json`（本阶段为适配多地图 3D 流程，将第一阶段 12 个子场景按原文顺序拆分为 36 个，台词/选项/行级 effect 未改）
- 规范：`docs/design/story_flow_schema.md`
- 校验：JSON 合法、UTF-8 无 BOM；12 个日期与 `data/calendar/2009_events.json` 的 `key_days` 一致；step id 36 个全卷唯一、trigger id 34 个全卷唯一；flow 引用的 36 个对白场景 id 全部存在于 `chapter_vol3.json` 且全部被覆盖（每个恰好一次）；所有 map key、锚点名、`map_props.mode/slot`、NPC id/model 均通过自检（锚点按 `scripts/story/story_director.gd` 与 `scripts/stages/story_location_stage.gd` 的实际锚点表核对）。

## 一、每日 steps 概览

| 日期 | day id | steps | trigger 数 | 地图序列 |
|---|---|---|---:|---|
| 2009-06-06 | c4_01 | 2 | 2 | school_gate → school_gate |
| 2009-06-07 | c4_01 | 3 | 3 | car → home → school_gate |
| 2009-06-08 | c4_01 | 2 | 2 | school_gate → home |
| 2009-06-21 | c4_02 | 4（含 2 个分支过场） | 2 | street_shop → home → home（完整/短版本） |
| 2009-07-01 | c4_03 | 4 | 4 | home → school_gate → mirror_hall → home |
| 2009-07-12 | c4_04 | 3 | 3 | mirror_hall → mirror_floor1（第 50 层）→ mirror_hall |
| 2009-07-19 | c4_05 | 3 | 3 | hospital → hospital → home |
| 2009-07-26 | c4_06 | 3 | 3 | qingshi_du → qingshi_du → home |
| 2009-08-09 | c4_07 | 4 | 4 | mirror_hall → mirror_floor1（第 50 层，淡红）→ mirror_hall → home（night） |
| 2009-08-16 | c4_08 | 2 | 2 | repair_shop → mirror_hall |
| 2009-08-26 | c4_09 | 2 | 2 | river_park → river_park |
| 2009-08-30 | c4_10 | 4 | 4 | home → mirror_hall → lab_corridor（第 100 层，淡蓝）→ home |

合计：12 个 day、36 个 step、34 个可走 trigger（29 个 NPC + 5 个 spot：`书桌`×2、`浴室镜子`、`河堤河灯`、`走廊尽头`）；每个关键日均至少有 2 个可走 trigger（6/21 为 2 个可走 trigger + 2 个纯过场分支 step）。

### 逐步明细

#### 2009-06-06 · c4_01 高考前夜（校门口傍晚）
| step id | map / spawn / slot | trigger → scene | 说明 |
|---|---|---|---|
| c4_01_gate_guard | school_gate / default / after_school | npc `guard_zhou`(门卫老周) @ `guard` → c4_01_01 | 标题卡「6月6日 · 高考前夜」；校门口开场 + 警戒线 + 门卫老周 |
| c4_01_gate_gulan | school_gate / default / after_school | npc `gu_qinglan`(顾清岚) @ `line` → c4_01_02 | 顾清岚/夏栀/周航/班长与选项 1（`finish_day`） |

#### 2009-06-07 · c4_01 高考第一天
| step id | map / spawn / slot | trigger → scene | 说明 |
|---|---|---|---|
| c4_01_car | car / default / morning | npc `lin_yue`(林岳) @ `dad` → c4_01_03 | 标题卡「6月7日 · 高考第一天」；车上 |
| c4_01_breakfast | home / bed_side / morning（`mode:"morning"`） | npc `su_qing`(苏晴) @ `kitchen` → c4_01_04 | 早饭桌 |
| c4_01_gate_morning | school_gate / default / morning | npc `gu_qinglan` @ `line` → c4_01_05 | 送考 + 校门口对话（`finish_day`） |

#### 2009-06-08 · c4_01 最后一科
| step id | map / spawn / slot | trigger → scene | 说明 |
|---|---|---|---|
| c4_01_gate_final | school_gate / default / afternoon | npc `gu_qinglan` @ `line` → c4_01_06 | 标题卡「6月8日 · 最后一科」；考完 + 选项 2 |
| c4_01_dinner | home / exit / night（`mode:"evening"`） | npc `su_qing` @ `living` → c4_01_07 | 林家饭桌（`finish_day`） |

#### 2009-06-21 · c4_02 父亲节
| step id | map / spawn / slot | trigger / 场景 | 条件 / 说明 |
|---|---|---|---|
| c4_02_shop | street_shop / default / morning | npc `wang_jie`(小卖部王姐) @ `wang` → c4_02_01 | 标题卡「6月21日 · 父亲节」；小卖部 + 百货柜台 + **礼物三选一**（选钢笔/保温杯/剃须刀，effect 与 flag `c4_dad_gift_*` 在对白选项里） |
| c4_02_home | home / exit / afternoon（`mode:"morning"`） | npc `su_qing` @ `kitchen` → c4_02_02 | 回家送礼物 + **礼物差分条件行**（按上一步 gift flag 显示）+ 午饭 |
| c4_02_heart_full | home / living / night（`mode:"evening"`） | `scenes_before:["c4_02_03"]`，`triggers:[]` | `cond:{"aff_gte":{"lin_yue":80}}`；完整心结（`finish_day`） |
| c4_02_heart_short | home / living / night（`mode:"evening"`） | `scenes_before:["c4_02_04"]`，`triggers:[]` | `cond:{"aff_lt":{"lin_yue":80}}`；短版本（`finish_day`） |

#### 2009-07-01 · c4_03 暑假开始
| step id | map / spawn / slot | trigger → scene | 说明 |
|---|---|---|---|
| c4_03_morning | home / bed_side / morning（`mode:"morning"`） | npc `su_qing` @ `kitchen` → c4_03_01 | 标题卡「7月1日 · 暑假开始」；暑假第一天早饭 |
| c4_03_gate | school_gate / default / afternoon | npc `xia_zhi`(夏栀) @ `gate` → c4_03_02 | 校门口集训集合 |
| c4_03_hall | mirror_hall / default / afternoon | npc `zhong_huaiyuan`(钟怀远) @ `doctor` → c4_03_03 | 镜中大厅暑期集训 + 第 50 层预告 |
| c4_03_dinner | home / exit / night（`mode:"night"`） | npc `su_qing` @ `living` → c4_03_04 | 林家饭桌「方医生」+ 选项 3（`finish_day`） |

#### 2009-07-12 · c4_04 沈砚初遇
| step id | map / spawn / slot | trigger → scene | 说明 |
|---|---|---|---|
| c4_04_hall | mirror_hall / default / afternoon | npc `zhong_huaiyuan` @ `doctor` → c4_04_01 | 标题卡「7月12日 · 第 50 层」；探路安排 |
| c4_04_floor50 | mirror_floor1 / spawn / afternoon（`floor_label:"镜界 · 第 50 层"`，`tint:[0.55,0.6,0.7,0.2]`） | npc `shen_yan`(沈砚，model `student_a`) @ `north` → c4_04_02 | 第 50 层灰石回廊；沈砚初遇 + 2 个选项 |
| c4_04_return | mirror_hall / default / night | npc `zhong_huaiyuan` @ `doctor` → c4_04_03 | 回大厅 / 钟怀远的「账」（`finish_day`） |

#### 2009-07-19 · c4_05 方岚 / 七年前真相第一块
| step id | map / spawn / slot | trigger → scene | 说明 |
|---|---|---|---|
| c4_05_clinic | hospital / default / morning | npc `fang_lan`(方岚) @ `clinic` → c4_05_01 | 标题卡「7月19日 · 方岚门诊」；诊室 + 选项 4 |
| c4_05_corridor | hospital / default / morning | npc `gu_qinglan` @ `corridor` → c4_05_02 | 门诊走廊 / 顾清岚 |
| c4_05_home | home / exit / night（`mode:"night"`） | npc `su_qing` @ `living` → c4_05_03 | 林家饭桌 + 夜里（`finish_day`） |

#### 2009-07-26 · c4_06 家庭旅行
| step id | map / spawn / slot | trigger → scene | 说明 |
|---|---|---|---|
| c4_06_qingshi | qingshi_du / default / morning | npc `su_qing` @ `river` → c4_06_01 | 标题卡「7月26日 · 青石渡」；老渡口 + 选项 5 |
| c4_06_lunch | qingshi_du / default / afternoon | npc `su_qing` @ `stone_table` → c4_06_02 | 江边午饭 + 江堤父子 + 全家福 |
| c4_06_desk | home / living / night（`mode:"night"`） | spot `desk_spot` @ `desk`（`书桌`）→ c4_06_03 | 书桌 / 夏栀短信（`finish_day`） |

#### 2009-08-09 · c4_07 第 50 层 · 倒影初现
| step id | map / spawn / slot | trigger → scene | 说明 |
|---|---|---|---|
| c4_07_hall | mirror_hall / default / after_school | npc `zhong_huaiyuan` @ `doctor` → c4_07_01 | 标题卡「8月9日 · 倒影初现」；大厅警告 |
| c4_07_floor50 | mirror_floor1 / spawn / night（`floor_label:"镜界 · 第 50 层"`，`tint:[0.62,0.36,0.4,0.22]` 淡红） | npc `shen_yan` @ `north` → c4_07_02 | 千镜之室 / 倒影·林昼 + 选项 6 |
| c4_07_return | mirror_hall / default / night | npc `zhong_huaiyuan` @ `doctor` → c4_07_03 | 回大厅 / 钟怀远的沉默 |
| c4_07_home | home / living / night（`mode:"night"`） | spot `bath_mirror_spot` @ `mirror`（`浴室镜子`）→ c4_07_04 | 夜里浴室镜 / 走廊人影（`finish_day`） |

#### 2009-08-16 · c4_08 沈砚结盟
| step id | map / spawn / slot | trigger → scene | 说明 |
|---|---|---|---|
| c4_08_shop | repair_shop / default / morning | npc `shen_yan` @ `shen` → c4_08_01 | 标题卡「8月16日 · 沈砚结盟」；修车铺 + 选项 7 |
| c4_08_hall | mirror_hall / default / after_school | npc `zhong_huaiyuan` @ `doctor` → c4_08_02 | 傍晚镜中大厅（`finish_day`） |

#### 2009-08-26 · c4_09 七夕 · 河滨夏夜祭
| step id | map / spawn / slot | trigger → scene | 说明 |
|---|---|---|---|
| c4_09_festival | river_park / default / after_school | npc `xia_zhi` @ `stall` → c4_09_01 | 标题卡「8月26日 · 七夕夏夜祭」；魔术/套圈/父母相遇 |
| c4_09_river | river_park / default / night | spot `river_spot` @ `river`（`河堤河灯`）→ c4_09_02 | 河灯 + 选项 8 + 烟花 + 电话（`finish_day`） |

#### 2009-08-30 · c4_10 第 100 层 · 许闻线索
| step id | map / spawn / slot | trigger → scene | 说明 |
|---|---|---|---|
| c4_10_morning | home / bed_side / morning（`mode:"morning"`） | npc `lin_yue` @ `exit` → c4_10_01 | 标题卡「8月30日 · 第 100 层」；玄关 |
| c4_10_hall | mirror_hall / default / afternoon | npc `zhong_huaiyuan` @ `doctor` → c4_10_02 | 大厅 / 第 100 层入口 |
| c4_10_floor100 | lab_corridor / south / afternoon（`floor_label:"镜界 · 第 100 层"`，`tint:[0.52,0.66,0.84,0.24]` 淡蓝） | spot `corridor_end_spot` @ `north`（`走廊尽头`）→ c4_10_03 | 第 100 层走廊 + 选项 9 |
| c4_10_night | home / living / night（`mode:"night"`） | spot `desk_spot_night` @ `desk`（`书桌`）→ c4_10_04 | 林家书桌 / 高三（`finish_day`） |

## 二、对白场景拆分与覆盖核对

为让多张地图的 step 可走，`data/dialogues/chapter_vol3.json` 按原剧本顺序拆分（只切片、不改一字；行级/选项 effect 跟随原行）。校验结果：总行数 883 不变，36 个选项不变，14 条 `if` 条件行不变，9 条行级 effect 不变；`c4_02_03` / `c4_02_04` 两个分支场景原样保留（`cond` 不变）。

| 原场景（第一阶段） | 新场景 id 与行数 | 对应 flow step |
|---|---|---|
| c4_01_01（164 行） | c4_01_01(9) / c4_01_02(75) / c4_01_03(11) / c4_01_04(3) / c4_01_05(32) / c4_01_06(17) / c4_01_07(17) | c4_01_gate_guard / c4_01_gate_gulan / c4_01_car / c4_01_breakfast / c4_01_gate_morning / c4_01_gate_final / c4_01_dinner |
| c4_02_01（40 行） | c4_02_01(10) / c4_02_02(30)；c4_02_03(52)、c4_02_04(23) 原样保留 | c4_02_shop / c4_02_home / c4_02_heart_full(cond) / c4_02_heart_short(cond) |
| c4_03_01（45 行） | c4_03_01(11) / c4_03_02(4) / c4_03_03(14) / c4_03_04(16) | c4_03_morning / c4_03_gate / c4_03_hall / c4_03_dinner |
| c4_04_01（80 行） | c4_04_01(7) / c4_04_02(54) / c4_04_03(19) | c4_04_hall / c4_04_floor50 / c4_04_return |
| c4_05_01（117 行） | c4_05_01(82) / c4_05_02(21) / c4_05_03(14) | c4_05_clinic / c4_05_corridor / c4_05_home |
| c4_06_01（56 行） | c4_06_01(22) / c4_06_02(26) / c4_06_03(8) | c4_06_qingshi / c4_06_lunch / c4_06_desk |
| c4_07_01（77 行） | c4_07_01(8) / c4_07_02(44) / c4_07_03(8) / c4_07_04(17) | c4_07_hall / c4_07_floor50 / c4_07_return / c4_07_home |
| c4_08_01（67 行） | c4_08_01(60) / c4_08_02(7) | c4_08_shop / c4_08_hall |
| c4_09_01（85 行） | c4_09_01(52) / c4_09_02(33) | c4_09_festival / c4_09_river |
| c4_10_01（77 行） | c4_10_01(5) / c4_10_02(7) / c4_10_03(53) / c4_10_04(12) | c4_10_morning / c4_10_hall / c4_10_floor100 / c4_10_night |

覆盖核对（36/36，无遗漏、无重复）：
- c4_01：`c4_01_01`→c4_01_gate_guard、`c4_01_02`→c4_01_gate_gulan、`c4_01_03`→c4_01_car、`c4_01_04`→c4_01_breakfast、`c4_01_05`→c4_01_gate_morning、`c4_01_06`→c4_01_gate_final、`c4_01_07`→c4_01_dinner
- c4_02：`c4_02_01`→c4_02_shop、`c4_02_02`→c4_02_home、`c4_02_03`→c4_02_heart_full、`c4_02_04`→c4_02_heart_short
- c4_03：`c4_03_01`→c4_03_morning、`c4_03_02`→c4_03_gate、`c4_03_03`→c4_03_hall、`c4_03_04`→c4_03_dinner
- c4_04：`c4_04_01`→c4_04_hall、`c4_04_02`→c4_04_floor50、`c4_04_03`→c4_04_return
- c4_05：`c4_05_01`→c4_05_clinic、`c4_05_02`→c4_05_corridor、`c4_05_03`→c4_05_home
- c4_06：`c4_06_01`→c4_06_qingshi、`c4_06_02`→c4_06_lunch、`c4_06_03`→c4_06_desk
- c4_07：`c4_07_01`→c4_07_hall、`c4_07_02`→c4_07_floor50、`c4_07_03`→c4_07_return、`c4_07_04`→c4_07_home
- c4_08：`c4_08_01`→c4_08_shop、`c4_08_02`→c4_08_hall
- c4_09：`c4_09_01`→c4_09_festival、`c4_09_02`→c4_09_river
- c4_10：`c4_10_01`→c4_10_morning、`c4_10_02`→c4_10_hall、`c4_10_03`→c4_10_floor100、`c4_10_04`→c4_10_night

## 三、effect / flag 处理核对

- **flow 中没有写任何 `effect`**（step/trigger 级都未写）。逐项核对 `chapter_vol3.json`：46 个效果 flag 全部由对白行或对白选项结算（如 `c4_shen_ally` 在 `c4_08_02` 末行、`c4_saw_reflection` 在 `c4_07_04` 末行、`c4_reached_100`/`c4_heard_xuwen_voice` 在 `c4_10_04` 末行、`dad_heart_unlocked` 在 `c4_02_03` 末行等），flow 不重复设置；检查结果：flow effect flag = 0、重复 = 0。
- 条件引用的 flag 全部有定义：`c4_dad_gift_pen/cup/razor`（`c4_02_01` 选项 1–3 设置，`c4_02_02` 条件行读取）；`dad_heart_unlocked`（`c4_02_03` 末行设置，`c4_06_03` 与 `c4_10_04` 条件旁白读取）。
- c4_02 分支条件：`c4_02_heart_full` 使用 `{"aff_gte":{"lin_yue":80}}`，`c4_02_heart_short` 使用 `{"aff_lt":{"lin_yue":80}}`，两者互斥且覆盖全部路径；父线数值变化（礼物 +2、完整心结锁 100、短版本 +6）均已在 `chapter_vol3.json` 的选项/行 effect 中。

## 四、需要引擎注意的点

1. **6/21 父亲节必须按顺序**：`c4_02_shop`（c4_02_01，礼物选择并设置 `c4_dad_gift_*` 与 `parent_aff lin_yue+2`）→ `c4_02_home`（c4_02_02，按 gift flag 逐行 `if` 显示礼物差分）→ 条件步 `c4_02_heart_full` / `c4_02_heart_short`（在 c4_02_home 完成后按当前 `lin_yue` 好感评估）。不能在 c4_02_02 之前评估分支，否则临界值（78→80）会判错。
2. **跨 step 保留 GameState flags**：礼物差分 flag 在 step 1 设置、step 2 读取；`dad_heart_unlocked` 在 6/21 完整心结末行设置，8/9 的 `c4_07_04` 与 8/30 的 `c4_10_04` 条件旁白读取。StoryDirector 换图/换 step 时不要重置 `GameState` flags 或已结算的对白效果。
3. **对白效果由 DialogueUI 结算**：本卷 flow 不写 effect，依赖 `DialogueUI` 的行级 `effect` / 选项 `effect` 与 `StoryCond` 的 `if` 过滤（当前 `scripts/ui/dialogue_ui.gd` 已支持），以及 `GameState.apply_effect` 对 `set_affection`/`flags`/`items`/`parent_aff_short` 的支持。
4. **分支过场步**：`c4_02_heart_full` / `c4_02_heart_short` 为纯过场（`scenes_before` + `triggers: []` + `objective: ""` + `finish_day: true`）；`objective: ""` 用于清除上一步 HUD 目标；`finish_day: true` 让未被 cond 选中的另一个分支不会被执行。
5. **地图与锚点**：
   - 新地图 key 使用 `car / school_gate / street_shop / hospital / qingshi_du / repair_shop / river_park`，均见 `scenes/maps/*.tscn` 与 `StoryLocationStage`（实际锚点以 `scripts/stages/story_location_stage.gd` 的 `ANCHORS` 为准）；本 flow 使用的锚点均已存在于实际脚本：`car`（`default`/`dad`）、`school_gate`（`default`/`guard`/`line`/`gate`）、`street_shop`（`default`/`wang`）、`hospital`（`default`/`clinic`/`corridor`）、`qingshi_du`（`default`/`river`/`stone_table`）、`repair_shop`（`default`/`shen`）、`river_park`（`default`/`stall`/`river`）。（注意 `story_location_stage.gd` 实际锚点与 schema 表有少量差异，例如 `car` 无 `curb`、`street_shop` 无 `shelf`；本 flow 未使用这些缺失锚点。）
   - 现有地图使用：`home`（`bed_side`/`exit`/`kitchen`/`living`/`desk`/`mirror`）、`mirror_hall`（`default`/`doctor`）、`mirror_floor1`（`spawn`/`north`）、`lab_corridor`（`south`/`north`）。
   - `c4_04_floor50` / `c4_07_floor50` 的 `map_props.floor_label="镜界 · 第 50 层"`，`c4_10_floor100` 的 `map_props.floor_label="镜界 · 第 100 层"`；`mirror_floor1` 有 `FloorLabel` 节点会显示层名，`lab_corridor` 若没有该节点则 `floor_label` 为无害空操作，tint 仍生效。
6. **`clear_npcs` 默认 `true`**：每步会清掉地图自动生成 NPC/游走者；尤其是 `lab_corridor`（第 100 层）默认带有七年前序章 NPC（方岚/高远/钟怀远/研究员），必须依赖默认清除，否则会在第 100 层错误出现；`mirror_hall` 同样清掉默认 NPC，只保留本 flow 的 trigger NPC。不要在未加配套 NPC 的 step 上改成 `clear_npcs:false`。
7. **出生点与触发半径**：已按实际 `story_director.gd` 默认半径（NPC 1.45 / spot 1.2）检查，无“出生即自动触发”问题；最近的是 `school_gate` default(0,2.9)→line(0,1.2)=1.7、`repair_shop` default(0,3.1)→shen(0.5,1.4)=1.77，均大于半径。`c4_01_gate_guard` 的 `guard` 锚点在 `school_gate` 实际坐标为 (-4.0,1.3)。
8. **目标与提示文案**：NPC trigger 未写 `prompt`，悬浮标签按缺省显示角色名；spot trigger 使用中文提示（`书桌`/`浴室镜子`/`河堤河灯`/`走廊尽头`）。step 的 `objective` 使用通用 i18n key（`obj.story.talk` + `objective_args.name`、`obj.story.go` + `objective_args.place`）；`title` 首日标题卡为中文文本 + `"TIME"`（与 flow_vol4 同风格，无对应 i18n key 时按原文显示）。如后续要完整英文 UI，可把标题卡与 spot 提示改成新增 i18n key。
9. **slot 与关卡色调**：`c4_02_02` 家（morning/afternoon），`c4_02_heart_*` 家（evening/night），`c4_07_home` 家（night），`c4_10_night` 家（night）均传给 `HomeStage.mode`；`c4_07_floor50` 淡红 `tint:[0.62,0.36,0.4,0.22]`，`c4_10_floor100` 淡蓝 `tint:[0.52,0.66,0.84,0.24]`，`c4_04_floor50` 淡蓝灰 `tint:[0.55,0.6,0.7,0.2]`。
10. **拆分后的对白场景 id**：`DialogueDB` 整文件加载 `chapter_vol3.json`，无需改其他数据；拆分后新增场景 id（如 `c4_01_07`、`c4_02_02`、`c4_03_04` 等）若将来做 `data/i18n/dialogue_en.json` 对白 key 生成，需按新的 36 个场景 id 重新生成（当前 vol3 尚无 `dlg.c4_*` 英文 key）。
11. **日历一致**：12 个日期均已存在于 `data/calendar/2009_events.json` 的 `key_days`（`2009-06-06/07/08 → c4_01`；`2009-06-21 → c4_02`；`2009-07-01 → c4_03`；`2009-07-12 → c4_04`；`2009-07-19 → c4_05`；`2009-07-26 → c4_06`；`2009-08-09 → c4_07`；`2009-08-16 → c4_08`；`2009-08-26 → c4_09`；`2009-08-30 → c4_10`），本阶段未改动日历文件。
