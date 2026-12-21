# 第二卷对白数据校对报告（第三章 · 妈妈，我没事）

- 校对文件：`data/dialogues/chapter_vol2.json`（唯一改动的项目数据文件）
- 原剧本：`C:/Users/admin/Desktop/剧情问题/03-AI意见-写这里/完整剧情文案/02-第二卷-第三章-妈妈我没事-5月.md`
- 结果：`json.load` 通过，UTF-8 无 BOM，结构保持 `{"id":"chapter_vol2","title":"第三章 · 妈妈，我没事","volume":2,"scenes":[...]}`。
- 规模：**11 个子场景 / 530 行**（522 行对白+旁白、8 个选项块共 21 个选项）、15 条行级 `if`、2 个带 `cond` 的场景。

## 子场景 ID 与播放顺序

| 顺序 | 子场景 ID | 名称 | cond | 说明 |
|---|---|---|---|---|
| 1 | `c3_01_01` | 5月1日 周五 · 劳动节 · 家（客厅 / 阳台 / 饭桌） | — | 5/1 劳动节，整场 |
| 2 | `c3_02_01` | 一、早晨 · 康乃馨 | — | 5/10 共同前置 ① |
| 3 | `c3_02_02` | 二、白天 · “花那钱干什么” | — | 共同前置 ②（含母亲节表现 3 选项） |
| 4 | `c3_02_03` | 三、晚上 · 门被敲了两下 | — | 共同前置 ③（末尾“你是不是有什么事？”） |
| 5A | `c3_02_04` | 分支 A｜苏晴好感 ≥ 80：完整心结【推荐主线】 | `{"aff_gte":{"su_qing":80}}` | 与 5B **二选一** |
| 5B | `c3_02_05` | 分支 B｜苏晴好感 < 80：短版本【心结未解】 | `{"aff_lt":{"su_qing":80}}` | 与 5A **二选一** |
| 6 | `c3_03_01` | 5月17日 周日 · 顾清岚的“暴露”危机 · 教导主任办公室 / 教学楼走廊 / 旧校舍外 | — | 走廊 3 选项汇入同一段下文 |
| 7 | `c3_04_01` | 5月24日 周日 · 夏栀独自去第 20 层 / 碎镜守卫 · 镜中大厅 / 第 20 层“守门厅” | — | 下第 20 层前 2 选项、哭完后 2 选项均汇入同一段下文 |
| 8 | `c3_05_01` | 5月27日 周三 · 放学前 · 豆沙粽与空位 | — | 原 c3_05 拆分 ①（食堂→高三（1）班空桌→下楼） |
| 9 | `c3_05_02` | 5月28日 周四 · 端午 · 河滨公园 / 林家饭桌 | — | 原 c3_05 拆分 ②（公园→晚饭差点坦白→末尾 3 选项） |
| 10 | `c3_05_03` | 5月31日 周日 · 卷末 · 镜中大厅 / 林昼的房间 | — | 原 c3_05 拆分 ③（5/31 镜中大厅卷末 + 房间独白） |

播放规则：
- `c3_02`：`01 → 02 → 03` **先后播放（共同前置）**，随后按当时 `su_qing` 好感在 `c3_02_04`（≥80）与 `c3_02_05`（<80）中**二选一**。分支 A 的 3 个选项均继续播完分支 A 正文；分支 B 选项 2/3 只差开头回应（写在 `reply`），之后按选项 1 展开同一段对话（原文说明）。
- `c3_03_01` / `c3_04_01`：选项只是即时回应与数值差异，无独立下文；均汇入紧接的共同对话。
- `c3_05`：原为一个整场，现拆为 `c3_05_01 → c3_05_02 → c3_05_03` 顺序播放；5/31 卷末在 `c3_05_03`。

## 行数 / 选项数明细

| 子场景 | 行数 | 选项块 / 选项数 | 行级 if |
|---|---|---|---|
| c3_01_01 | 48 | 1 / 2 | 0 |
| c3_02_01 | 14 | 0 / 0 | 0 |
| c3_02_02 | 25 | 1 / 3 | 0 |
| c3_02_03 | 11 | 0 / 0 | 0 |
| c3_02_04 | 53 | 1 / 3 | 0（场景 cond） |
| c3_02_05 | 23 | 1 / 3 | 0（场景 cond） |
| c3_03_01 | 130 | 1 / 3 | 3 |
| c3_04_01 | 127 | 2 / 4 | 7 |
| c3_05_01 | 38 | 0 / 0 | 0 |
| c3_05_02 | 40 | 1 / 3 | 5 |
| c3_05_03 | 21 | 0 / 0 | 0 |
| **合计** | **530**（522 对白/旁白 + 8 选项块） | **8 / 21** | **15** |

## effect 摘要

- `c3_01_01`：选项1 `parent_aff:{su_qing:+5}` + `flag:c3_helps_housework`；选项2 `parent_aff:{su_qing:+2,lin_yue:+3}`；末行 `flag:c3_labor_day`。
- `c3_02_02`：选项 `parent_aff:{su_qing:+10/+5/+4}`（封顶 80）；`flags:["c3_mothers_day_flower","c3_mothers_day_noodles"]` / `flag:c3_mothers_day_flower` / `flag:c3_mothers_day_chores`。
- `c3_02_04`（分支 A）：3 个选项均 `set_affection:{su_qing:100}` + `flag:mom_heart_unlocked`（选项1另 `stat:{eq:+3}`，选项2另 `linzhou_bad_liar`，选项3另 `stat:{eq:+2}`）；护身符台词行 `items:{"charm":1,"first_aid_kit":1}` + `flag:mom_gives_charm`；“锅里有汤”行 `flag:mom_keeps_soup`；末行 `flags:["mom_heart_unlocked","mom_keeps_soup","mom_gives_charm"]`。
- `c3_02_05`（分支 B）：3 个选项均 `parent_aff_short:{su_qing:+8/+6/+5}`（上限 89）；末行 `flag:mom_heart_pending`。
- `c3_03_01`：3 个选项均 `affection:{gu_qinglan:+15/+10/+12}` + `flag:gu_qinglan_trusted`（选项3另 `stat:{eq:+1}`）；教导主任宣判处 `flags:["linzhou_demerit","gu_president_kept"]`；陈立“来找我”行 `flag:chenli_soft_spot`；顾清晏身世行 `flag:gu_qingyan_truth_known`；两条条件末行均带 6 个收尾 flag：`linzhou_demerit / gu_president_kept / chenli_soft_spot / gu_qinglan_trusted / gu_qingyan_truth_known / c3_gu_crisis_done`。
- `c3_04_01`：下第20层前选项1 `affection:{zhou_hang:+5}` + `flag:c3_trust_zhouhang_plan`，选项2 `affection:{gu_qinglan:+3,zhou_hang:+2}`；哭完后选项1 `affection:{xia_zhi:+10}` + `flag:xiazhi_learned_to_ask`，选项2 `affection:{xia_zhi:+8}` + `flag:xiazhi_learned_to_ask`；刻字镜片行 `items:{"engraved_shard":1}`；头绳缠手腕行 `items:{"xia_tang_hairband":1}`；两条条件末行均带 6 个收尾 flag：`c3_20F_cleared / xiazhi_rescued / xiazhi_learned_to_ask / xiatai_alive_confirmed / xiatai_clue_deeper / team_never_alone_again`。
- `c3_05_01`：空桌摆粽子行 `flag:xiatai_bean_paste_zongzi`。
- `c3_05_02`：选项1 `parent_aff:{lin_yue:+5,su_qing:+3}` + `flags:["c3_almost_told_parents","c3_parents_waiting"]`；选项2 `parent_aff:{lin_yue:+2,su_qing:+2}` + `flag:c3_almost_told_parents`；选项3 `parent_aff:{lin_yue:+3}` + `flag:c3_parents_waiting`。
- `c3_05_03`：末行 `flags:["c3_dragon_boat_done","xiatai_bean_paste_zongzi"]`。

## 处理的问题

1. **c3_02 重编号**：自动解析把 5 个 `####` 小节编成 `c3_02_02..06`（缺 01）；现按任务要求重编为共同 `c3_02_01..03`、分支 `c3_02_04/05`，顺序语义不变。`name` 全部改用原小节/原场景标题。
2. **重写条件行**（原为夹在旁白里的“如果……如果没有……”文字，现改为行级 `if`，并按原文删除条件叙述词）：
   - `c3_03_01`：护身符红布边 1 行；结尾 if/else 拆为“苏晴看了他一眼。”（共同）+ 2 条条件行。
   - `c3_04_01`：结尾 if/else 拆为共同 1 行 + `mom_heart_unlocked` 2 行 + `not_flag` 5 行。
   - `c3_05_02`：`mom_heart_unlocked` 4 行（苏晴按口袋/带着没有？/带着。/嗯。带着就好。）与 `not_flag` 1 行（粽子扣好放锅里）。
3. **补全自动解析漏掉的 flag / effect**：c3_01 `c3_helps_housework`；c3_02_02 三个选项的 `c3_mothers_day_*`；分支 A 选项2 `linzhou_bad_liar`；分支 B 改用 `parent_aff_short`（不再用 `parent_aff`）；c3_03 三个选项 `gu_qinglan_trusted`；c3_04 两处选项 `c3_trust_zhouhang_plan`、`xiazhi_learned_to_ask`；c3_05 三个选项的 `c3_almost_told_parents`、`c3_parents_waiting`；各场“状态”flag 落到收尾行。
4. **选项 reply 恢复句末标点**（自动解析把 `【效果】` 前的 `。` 一并剥掉），选项文字与回应均与原文逐条核对（21 个选项全部一致）。
5. **舞台提示与便条**：保留/补齐前缀 `（电话）`、`（门内）`×4、`（隔着门）`×1、`（对讲机）`×2；c3_01 三条短信（块引用）保留为夏栀/林昼对白；纸条、便签、“画面”文字保留为旁白；`【音效】轰——！` 保留为旁白。
6. **道具 id 决策**：`c3_04` 的头绳与刻字镜片使用 `data/items.json` 现有 id `xia_tang_hairband`、`engraved_shard`（未使用任务里举例的 `charm_xia_tang`，避免新 id）；`charm`、`first_aid_kit` 已在 `items.json` 中存在。`carnation` 未入库：原文写康乃馨“留在窗台”，且 `c3_02_02` 选项3“没来得及买花”与 `c3_02_01` 已买花存在原稿矛盾，如后续需要可在 `c3_02_01` 买花行加 `items:{"carnation":1}`。
7. **未编码项**：`c3_05_02` 选项2 的“苏晴警觉 +1”没有对应的 stat/effect 键（`GameState` 无 alert 字段），未写入 effect，建议后续如做警觉机制再补。
8. **删净制作元数据**：本场作用/地点/出场/转场/状态/分支结算/补锁说明/写手备注/卷首速览/变量说明均未进入对白（仅用于提取 flag 与 items）。

## 引擎需注意事项

- 当前 `DialogueUI` 已支持行级 `if`（`StoryCond.check`）与行/选项 `effect`（`GameState.apply_effect`）；但 `play_scene()` **不会**自行判断场景级 `cond`。剧情导演需要按 `StoryCond.check(scene.cond)` 在 `c3_02_04` / `c3_02_05` 中二选一（判定时机在 `c3_02_02` 选项结算后、进入分支前）。
- 行级 `effect` 只在台词被显示时结算（`DialogueUI._show_line`，被 `if` 跳过的行不结算）。因此 `c3_03_01`、`c3_04_01` 的收尾 flag 同时挂在**两条条件末行**上（无论心结是否解锁都会置位）；不要假设数组最后一行总会被播放。`c3_05_02` 最后一项是选项块，`c3_05_03` 末行负责 `c3_dragon_boat_done` 等收尾 flag。
- `c3_02_04`（分支 A）与 `c3_02_05`（分支 B）的 `cond` 使用 `aff_gte/aff_lt`，直接比较当前 `GameState.affection["su_qing"]`；`parent_aff` 封顶 80、`parent_aff_short` 对苏晴上限 89 已与 `GameState.add_parent_affection` 对齐。
- 场景 ID/行号相对自动导入有变化（c3_02 重编号、条件行拆分、c3_05 拆分）：i18n 对白 key 为 `dlg.<scene_id>.<index>`（选项 `.cN` / 回应 `.rN`），发布英文前需重跑 `tools/build_i18n_dialogue.py` 生成 `data/i18n/dialogue_en.json`。
- vol2 数据没有 `bg` / `emote` 字段（与 vol1~5 自动导入格式一致）。`c3_03_01`、`c3_04_01` 单场景内含多个地点段落（如办公室→走廊→旧校舍外；镜中大厅→第20层→镜中大厅→家），若需要逐地点换背景/立绘，导演可按旁白锚点拆段或后续再拆子场景。
- 原始稿存在两处结构性重复，已按原文保留、未自行改写：`c3_03_01` 选项1文字与选项前林昼台词重复（且回复“谢谢”与前面顾清岚“谢谢”重复）；`c3_02_04` 选项2/3 之后正文仍从选项1的“就是最近有点累”开始。
- 自测：已用 `StoryCond`/`GameState.apply_effect` 等价逻辑模拟两条心结路径（`mom_heart_unlocked` true/false）全流程，确认分支选择、条件行、道具与收尾 flag 均按预期落地。
