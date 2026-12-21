# 第三卷（第四章 · 高考与暑假）对白数据校对报告

> **注（第二阶段 3D Flow）**：为适配 `data/story/flow_vol3.json` 的多地图可走流程，`chapter_vol3.json` 已按原顺序把下表 12 个子场景拆分为 36 个（只切片，未改一字，台词/选项/effect 总数不变）。当前场景 ID 与拆分映射见文末「第二阶段拆分说明」及 `docs/reports/vol3_flow.md`；下表保留第一阶段校对时的原始粒度。

- 文件：`data/dialogues/chapter_vol3.json`
- 原剧本：`C:/Users/admin/Desktop/剧情问题/03-AI意见-写这里/完整剧情文案/03-第三卷-第四章-高考与暑假-6-8月.md`
- 结构：`{"id":"chapter_vol3","title":"第四章 · 高考与暑假","volume":3,"scenes":[...]}`
- 规模：第一阶段 12 个子场景；第二阶段拆分为 36 个子场景（883 行、12 个选项块 / 36 个选项、14 条条件行 `if`、9 条行级 `effect`，内容不变）。
- 校验：`json.load` 成功；UTF-8 无 BOM；所有 speaker 均在允许列表中；原文对白/旁白/选项逐条核对无缺漏，未发现制作元数据残留。

## 子场景列表（第一阶段粒度）

| 子场景 ID | name（原小节标题） | cond | 行数 | 选项块/选项 | 行级 effect / 条件行 |
|---|---|---|---|---:|---|
| c4_01_01 | 6月6日 周六 傍晚 — 6月8日 周一 下午 · 高考 | — | 164 | 2 / 6 | — |
| c4_02_01 | 6月21日 周日 · 父亲节 | — | 40 | 1 / 3 | 12 条礼物差分条件行（`if` flag：`c4_dad_gift_pen` 5 条 / `c4_dad_gift_cup` 3 条 / `c4_dad_gift_razor` 4 条） |
| c4_02_03 | 完整心结 · 旧图纸与旧手表（林岳好感 ≥ 80） | `{"aff_gte":{"lin_yue":80}}` | 52 | 0 | 末行 `[051]`：`set_affection lin_yue=100` + `flags:["dad_heart_unlocked","c4_dad_heart_done"]` + `items:{"old_watch":1,"old_school_blueprint":1,"spare_car_key":1}` |
| c4_02_04 | 短版本 · 还没说出口的话（林岳好感 < 80） | `{"aff_lt":{"lin_yue":80}}` | 23 | 0 | 末行 `[022]`：`parent_aff_short:{"lin_yue":6}`（无信物、不触发 `dad_heart_unlocked`） |
| c4_03_01 | 7月1日 周三 · 暑假开始 · 第 50 层 | — | 45 | 1 / 3 | — |
| c4_04_01 | 7月12日 周日 · 沈砚初遇 | — | 80 | 2 / 6 | — |
| c4_05_01 | 7月19日 周日 · 方岚 / 七年前真相第一块 | — | 117 | 1 / 3 | 末行 `[116]`：`flag c4_knows_seven_years_ago` |
| c4_06_01 | 7月26日 周日 · 家庭旅行 | — | 56 | 1 / 3 | 条件旁白 `[049]`（`if flag dad_heart_unlocked`）；末行 `[055]`：`flag c4_decided_to_tell` |
| c4_07_01 | 8月9日 周日 · 第 50 层 · 倒影初现 | — | 77 | 1 / 3 | 末行 `[076]`：`flag c4_saw_reflection` |
| c4_08_01 | 8月16日 周日 · 沈砚结盟 | — | 67 | 1 / 3 | 末行 `[066]`：`flag c4_shen_ally` |
| c4_09_01 | 8月26日 周三 · 七夕 · 河滨夏夜祭 | — | 85 | 1 / 3 | `[059]`：`flag c4_tanabata_wish_together`（写下河灯愿）；末行 `[084]`：`flag c4_tanabata_magic` |
| c4_10_01 | 8月30日 周日 · 第 100 层 · 许闻线索 | — | 77 | 1 / 3 | 条件旁白 `[069]`（`if flag dad_heart_unlocked`）；末行 `[076]`：`flags:["c4_reached_100","c4_heard_xuwen_voice"]` |

> 行号为 0-based（与 JSON `lines` 数组下标一致）；`c4_06_01` / `c4_10_01` 因把条件说明拆成独立条件旁白，各比自动解析版多 1 行。

## effect 摘要

### 选项 effect（36 个选项逐条核对）
- 好感数值与原文一致：`affection` 覆盖 `gu_qinglan` / `xia_zhi` / `zhou_hang` / `shen_yan`；`parent_aff` 覆盖 `lin_yue` / `su_qing`（封顶 80）。
- 属性数值与原文一致：`stat` 覆盖 `iq` / `eq` / `energy`（含负值，如 沈砚初遇 精力 -10 / -5、第 50 层 精力 -10 / -15、第 100 层 精力 -10）。
- 35 个选项带 flag（`c4_01_01` 第 2 题选项 2 只有 `affection` + `stat`，原文无 flag）：
  - c4_01：`c4_exam_walked` / `c4_exam_water` / `c4_exam_left_early`；`c4_exam_next_year_promise` / `c4_exam_watched`
  - c4_02：`c4_dad_gift_pen` / `c4_dad_gift_cup` / `c4_dad_gift_razor`（分别配 `parent_aff lin_yue+2`，剃须刀另 `su_qing+1`）
  - c4_03：`c4_summer_plan` / `c4_summer_dishes` / `c4_summer_early_sleep`
  - c4_04：`c4_shenyan_saved_direct` / `c4_shenyan_team_rescue` / `c4_shenyan_called_out`；`c4_promised_shen_yao` / `c4_checked_missing_list` / `c4_asked_umbrella`
  - c4_05：`c4_truth_all` / `c4_truth_people` / `c4_truth_trust`
  - c4_06：`c4_trip_asked` / `c4_trip_pretended` / `c4_trip_pressed`
  - c4_07：`c4_reflection_ignored` / `c4_reflection_stared`（+`c4_reflection_doubt`） / `c4_reflection_answered`（+`c4_reflection_doubt`）
  - c4_08：`c4_shen_approached_map` / `c4_shen_approached_xi` / `c4_shen_approached_zhou`
  - c4_09：`c4_tanabata_comforted` / `c4_tanabata_silent` / `c4_tanabata_next_year`
  - c4_10：`c4_called_back` / `c4_stayed_silent` / `c4_pulled_back`
- 特殊 effect：
  - 完整心结（c4_02_03 末行）：`set_affection:{"lin_yue":100}` + `flags:["dad_heart_unlocked","c4_dad_heart_done"]` + `items:{"old_watch":1,"old_school_blueprint":1,"spare_car_key":1}`
  - 短版本（c4_02_04 末行）：`parent_aff_short:{"lin_yue":6}`（上限 99）
  - 自动状态 flag：`c4_knows_seven_years_ago`、`c4_decided_to_tell`、`c4_saw_reflection`、`c4_shen_ally`、`c4_tanabata_magic`、`c4_reached_100` + `c4_heard_xuwen_voice`（放在对应场最后一行，多 flag 用 `flags`）；`c4_tanabata_wish_together` 放在写下河灯愿的 `[059]` 行
  - `c4_reflection_doubt`：原文“动摇 +1”无独立 effect 键，已作为附加 flag 写入 c4_07 选项 2 / 3 的 `flags`（与主 flag 并列）。

## 处理的问题

1. **补齐自动解析漏掉的选项 flag**：自动 JSON 的选项只解析了数值 effect，丢失全部 `flag`；已逐条补回（见上）。
2. **补齐行级自动 flag / 信物**：自动 JSON 没有任何行级 `effect`；已按原文“状态 / flag”把自动 flag 与完整心结信物写入合适行（各场最后一行；河灯愿 flag 放在写下愿望的行）。
3. **c4_02 【礼物差分】整段缺失**：原文 3 条列表式差分被解析器当列表项丢弃；已补为 c4_02_01 中 12 条带 `if` 的条件行（位于礼物选择之后、“中午，火锅”之前），三种礼物互斥显示。
4. **c4_02_04 末尾制作说明泄漏**：`本分支不触发 dad_heart_unlocked……` 被误收为旁白；已删除，并改为最后一行 `parent_aff_short:{"lin_yue":6}`。
5. **条件括号旁白拆分**：c4_06 / c4_10 中“（若已触发 `dad_heart_unlocked`：……）”原为括号说明；已拆成前置普通旁白 + 带 `if:{"flag":"dad_heart_unlocked"}` 的条件旁白行。
6. **选项 reply 修复**：自动解析去掉的句末标点与引号已恢复；选项文字与原文 36 条逐条比对一致。
7. **舞台提示前缀**：补回 `（小声）`、`（门外）`、`（从厨房里喊）`、`（声音像隔着一层水）`、`（慢半拍地学他）`、`（声音，很远）`；原有 `（电话）` / `（短信）` / `（低语）` / `（声音）` 保留。
8. **场景 name**：由自动生成的 `c4_01` 等改为原小节标题（见上表）；子场景 ID 与分支 `cond` 保持原命名。
9. **元数据清理**：日期/地点/出场/本场作用/本场转场/状态变化/flag/写作约定均未进入对白；已扫描确认无 `**`、反引号、`本场`、`若已触发`、`上限` 等残留。
10. **未编码项**：c4_06 选项 1 / 3 原文的“父母警觉 +1”在给定 effect 键表中没有对应键（`stat` 仅 `iq/eq/energy`），未写入；如后续引擎需要父母警觉值，可在对应选项追加 `flags` 或扩展字段。

## 引擎需注意事项

1. **场景顺序与心结分支**
   - 先播放 `c4_02_01`（礼物选择在第 9 行、0-based）；选项结算（`parent_aff lin_yue+2`、礼物 flag）后，再评估 `c4_02_03` / `c4_02_04` 的 `cond`。
   - 两个分支互斥且完备：`{"aff_gte":{"lin_yue":80}}` → 完整心结；`{"aff_lt":{"lin_yue":80}}` → 短版本。**不能在 `c4_02_01` 之前决定分支**，否则会吞掉礼物 +2 导致临界值（如 78 → 80）判错。
2. **礼物差分的播放方式**
   - `c4_02_01` 第 21–32 行（0-based）是 12 条条件行，每行都带 `"if": {"flag": "c4_dad_gift_pen|c4_dad_gift_cup|c4_dad_gift_razor"}`。
   - 引擎必须逐行判断 `if`：只显示当前已置位礼物 flag 对应的行（钢笔 5 行 / 保温杯 3 行 / 剃须刀 4 行），其余跳过。若忽略 `if` 会把三种差分全部连续播出来。
   - 选择选项在 `c4_02_01` 第 9 行（0-based），早于差分行，正常顺序播即可让 flag 生效。
3. **完整心结 / 短版本结算**
   - `c4_02_03` 最后一行 effect 同时包含 `set_affection`、`flags`、`items`：林岳好感直接锁定 100，解锁 `dad_heart_unlocked` 并置 `c4_dad_heart_done`，发放 `old_watch` / `old_school_blueprint` / `spare_car_key` 各 1。
   - `c4_02_04` 最后一行只有 `parent_aff_short:{"lin_yue":6}`：上限 99、不加锁、不发信物、不置 `dad_heart_unlocked`。
   - `c4_06_01`（行 49）、`c4_10_01`（行 69）各有一条 `if:{"flag":"dad_heart_unlocked"}` 的旁白（旧手表/旧图纸），需在条件成立时才显示。
4. **条件与 effect 的通用支持**
   - 场景级 `cond`：本卷使用 `aff_gte`、`aff_lt`；行级 `if`：本卷使用 `flag`。按约定引擎还应支持 `not_flag`、`all`、`any`。
   - effect 键：`flag`（字符串）、`flags`（数组）、`affection`、`parent_aff`（封顶 80）、`parent_aff_short`（封顶 99）、`set_affection`、`stat`（`iq`/`eq`/`energy`）、`items`。
   - `flags` 数组出现在行级 effect（c4_10）与选项 effect（c4_07 选项 2/3）；解析时不要假设 effect 只有单个 `flag`。
   - 行级 `effect` 不只是选项才有：引擎需在推进到带 `effect` 的台词/旁白行时结算（或在场景结束时统一结算）。
5. **台词前缀与特殊显示**
   - 文本中保留的舞台提示前缀：`（电话）`、`（短信）`、`（门外）`、`（小声）`、`（从厨房里喊）`、`（声音，很远）`、`（声音）`、`（声音像隔着一层水）`、`（慢半拍地学他）`、`（低语）`。可直接随文本显示；如做语音/演出可据此选择声道或做滤镜。
   - `???` 说话人为许闻（仅闻其声、不见其人），本卷名条应保持“？？？”；`reflection_linzhou` 为倒影·林昼。
6. **speaker id 与角色表**
   - 所有 speaker 均在任务允许列表内；第一阶段校对时 `shen_yan`、`fang_lan`、`reflection_linzhou`、`wang_jie`、`npc_girl`、`npc_sales`、`npc_child`、`chess_uncle`、`guard_zhou` 等尚未收录于 `data/characters.json`，现已随主线扩充（含 `shen_yan`/`fang_lan`/`wang_jie`/`npc_sales`/`npc_child`/`chess_uncle`/`guard_zhou` 等），UI/校验可按角色表正常解析；`reflection_linzhou` 在 `monsters.json` 中，`???` 由对白系统按未知说话人处理。
   - `c4_09` 的“小女孩”与 `c4_01` 的“女生”共用 `npc_child` / `npc_girl`。
7. **存档/行号**
   - 由于补入了 12 条礼物差分行并拆分了 2 条条件旁白，相对旧自动版行号已变化（总行数 870 → 883）；若已有按旧行号索引的测试或存档进度，请按新结构或场景内游标处理。
   - `c4_01_01` 选项 3 的 `c4_exam_left_early` 原文备注“次日清晨自动触发‘还是来了’”没有独立台词行（下一段直接是 6 月 7 日）；引擎如需差异化，仅能依据该 flag 做额外演出。
8. **`c4_10` 多 flag 行**
   - `c4_10_01` 最后一行用 `"flags":["c4_reached_100","c4_heard_xuwen_voice"]` 而不是单个 `"flag"`；注意不要只读 `effect.flag` 而漏掉 `flags`。`c4_09_01` 的 `c4_tanabata_wish_together` 位于 `[059]` 行、`c4_tanabata_magic` 位于末行 `[084]`。

---

## 第二阶段拆分说明（3D Flow 适配）

- 触发原因：第二阶段要求 `data/story/flow_vol3.json` 每个 step 加载一张 3D 地图（校门口 / 车 / 家 / 医院 / 青石渡 / 修车铺 / 河滨公园 / 镜界等），原 12 个子场景跨多个地点，无法在一次触发中切换地图。
- 处理方式：按原剧本顺序对场景 `lines` 数组切片，**不增删改任何台词/旁白/选项/条件行/行级 effect**（校验：拆分前后 `lines` 多重集合与各原场景内顺序完全一致；883 行、36 选项、14 条 `if`、9 条行级 `effect` 均不变；`c4_02_03`、`c4_02_04` 原样保留）。
- 拆分结果（原 ID → 新 ID 及行数）：
  - `c4_01_01`（164）→ `c4_01_01`(9) / `c4_01_02`(75) / `c4_01_03`(11) / `c4_01_04`(3) / `c4_01_05`(32) / `c4_01_06`(17) / `c4_01_07`(17)
  - `c4_02_01`（40）→ `c4_02_01`(10) / `c4_02_02`(30)；`c4_02_03`(52)、`c4_02_04`(23) 不变
  - `c4_03_01`（45）→ `c4_03_01`(11) / `c4_03_02`(4) / `c4_03_03`(14) / `c4_03_04`(16)
  - `c4_04_01`（80）→ `c4_04_01`(7) / `c4_04_02`(54) / `c4_04_03`(19)
  - `c4_05_01`（117）→ `c4_05_01`(82) / `c4_05_02`(21) / `c4_05_03`(14)
  - `c4_06_01`（56）→ `c4_06_01`(22) / `c4_06_02`(26) / `c4_06_03`(8)
  - `c4_07_01`（77）→ `c4_07_01`(8) / `c4_07_02`(44) / `c4_07_03`(8) / `c4_07_04`(17)
  - `c4_08_01`（67）→ `c4_08_01`(60) / `c4_08_02`(7)
  - `c4_09_01`（85）→ `c4_09_01`(52) / `c4_09_02`(33)
  - `c4_10_01`（77）→ `c4_10_01`(5) / `c4_10_02`(7) / `c4_10_03`(53) / `c4_10_04`(12)
- `name` 更新为拆分后的日期/地点小节名；`base` 保留原场景 id；`cond` 仅分支场景（`c4_02_03`/`c4_02_04`）保留。
- 各场行级 effect 随原行一起进入对应新场景（如 `c4_02_03` 末行、`c4_02_04` 末行、`c4_05_01` 末行、`c4_06_03` 末行、`c4_07_02` 选项与 `c4_07_04` 末行、`c4_08_02` 末行、`c4_09_02` 河灯愿行与末行、`c4_10_03` 选项与 `c4_10_04` 末行）；礼物差分 12 条条件行位于 `c4_02_02` 第 11–22 行（0-based）；`c4_06_03` 第 1 行与 `c4_10_04` 第 4 行为 `dad_heart_unlocked` 条件旁白。
- 详细 flow 映射与引擎注意点见 `docs/reports/vol3_flow.md`。
