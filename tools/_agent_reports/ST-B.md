# ST-B 交付报告

> 角色：ST-B（剧情·下半卷 + 终章内容）
> 依据：`docs/design/2026-12-30-v2.4-评审全量实施规范.md` §4.6（除 5/24 第一条）、§4.7、§4.8、§4.9、§4.10（ST-B 8 条）+ 内容数据（回音/复制品）+ 照片道具 flow + i18n；并已执行主代理中途补充的三条精确化指令（c4_03_street 改 npc 触发器 / c4_03b_01 带 base / echo・replica 双语字段）。

## 完成清单

### 改动文件（全部在 ST-B 所有权清单内）
- `data/story/flow_vol3.json`（7/1 新增 `c4_03_street` step；`c4_06_lunch` effect 加 `photo_family`；`c4_09_river` effect 加 `photo_tanabata`）→ 36 → 37 steps
- `data/story/flow_vol4.json`（`c5_05_auditorium` effect 加 `photo_festival`）
- `data/dialogues/chapter_vol3.json`（39 → 40 场景；982 → 1009 行）
- `data/dialogues/chapter_vol4.json`（24 场景；662 → 675 行）
- `data/dialogues/chapter_vol5.json`（25 场景；1004 → 1017 行；choices 2 → 3）
- `data/daily/echo_lines.json`（新，16 条）、`data/daily/replica_lines.json`（新，10 条）
- `tools/i18n_src/dialogue_en_zz_v24b.json`（新，906 key）
- `tools/i18n_src/flow_en_vol3.json`（追加 2 条；`flow_en_vol4/5.json` 无需新增）
- `tools/i18n_src/agent_add_stb.json`（新，`{}`——无 UI key）
- （未改任何其他文件；未运行 Godot / validate / pipeline / 烘焙 / git）

### §4.6 中段冲突线
1. **7/1 陈昊失踪（flow_vol3 + chapter_vol3）**
   - `flow_vol3.json` 在 `c4_03_gate` 与 `c4_03_hall` 之间新增 step `c4_03_street`：`map=street_shop`、`spawn=default`、`yaw=180`、`slot=after_school`、`title=["7月1日 · 街上","TIME"]`；npc 触发器 `shop_wang_missing`（`anchor=wang`、`radius=1.35`、`npc={id:wang_jie, model:su_qing, yaw:0}`、`prompt=ui.story.talk`、`scene=c4_03b_01`、`required:true`、**trigger 级 effect** `{"flags":["c4_chenhao_missing"]}`，参照 `c2_04a_hall` 的字段位置）；`objective: obj.story.talk` + `objective_args {"name":"小卖部王姐"}`。（3/8 `c2_02_flower_shop` 实为 spot 触发器；王姐 npc 触发完整结构实际与 `flow_vol2.json` 的 `c3_02_shop`、同文件 `c4_02_shop` 一致。）
   - 新场景 `c4_03b_01`（名「7月1日 · 校门口小卖部（寻人启事）」，`"base": "c4_03"`，插在 `c4_03_02` 与 `c4_03_03` 之间）13 行：寻人启事「寻人：陈昊，16 岁，临江二中高一。7 月前最后出现在旧校舍附近。」→ 林昼「陈昊？」→ 夏栀认得同校的他 → 王姐焦虑（天天来买绿豆冰棍、三块钱一支、不许还价；他爸妈昨天来贴的纸）→ 林昼「旧校舍……」/ think「又是这三个字。」→ 顾清岚脸色发白「……什么时候的事。」→ 王姐「六月底就没人见过了」。
2. **7/12 微光之门（chapter_vol3 c4_04_02）** 54 → 59 行：
   - 开头插 2 行（索引 1–2）：回廊左墙一道门形状的微光（粉笔描门/水汽洇边），夏栀伸手去碰，指尖没挨到就缩回墙里不见了。
   - 末段插 3 行（索引 44–46，沈砚离开前）：narration「他忽然停住，回头看了一眼回廊深处的墙面。」+ 沈砚「这条路……上周还不是这样。」「……有人在开门。」（后接原「他转身就走……」）。
3. **8/16 陈昊归来（chapter_vol3 c4_08_01）** 60 → 64 行：周航「还有一个人。暑假前丢的，高一（3）班，陈昊。」「我把他的失踪点也画上去了。离夏棠的失踪点，不到两百米。」→ 夏栀「王姐昨天还捎话来着！说陈昊回来了——有人看见他蹲在旧校舍围墙外头，问他什么，他都不记得了。」→ narration「林昼和顾清岚对视了一眼。谁也没有说话。」（该行 effect `{"flag":"c4_chenhao_back"}`）。位置：周航「前后差了一个多星期。这不是巧合。」之后、沈砚「……所以呢。」之前（索引 11–14）。
4. **10/20 高远问答（chapter_vol4 c5_07_01）** 64 → 66 行：插在高远「……我不知道。我真的不知道。」之后（索引 36–37）：林昼「陈昊呢？也是你卷进去的？」→ 高远「……那个孩子是自己撞上来的。我把他还回去了。记忆……我抹不干净。」。
5. **11/8 医院一笔（chapter_vol5 fin_09_01）** 索引 8：narration「走廊尽头，护士站前，一对父母正在办手续——家里也是高一的学生，留院观察。」（插在高远情况之后、探视夏棠之前）。

### §4.7 陆昭插行
- `chapter_vol3.json` `c4_07_02`（+1，索引 33）：倒影「你才是被门选中的人。他算什么？」→ 原「陆昭的肩膀僵了一下……」之后插入 narration「陆昭握刀的手，几不可察地抖了一下。」。
- `chapter_vol4.json` `c5_03_01`（+1，索引 21）：许闻「……你爸妈，还好吗？」之后、原「陆昭的肩膀晃了一下……」之前，插 narration「通讯器旁，陆昭的呼吸停了半拍。」。

### §4.8 学籍 / 世博 / 11/1 预告 / 黑衣人
- **6/6 顾清岚学籍**：`chapter_vol3.json` `c4_01_01`（9 → 10 行，索引 9 末行）：「我休学了一年，学籍压到了明年。今年的考场里……本来该有我的座位的。」
- **10/1 世博倒计时**：`chapter_vol4.json` `c5_04_01`（10 → 13 行，索引 4–6，林岳「……走得真齐。」/林昼「嗯。」之后）：narration「阅兵重播完，画面切到上海。一片工地上，塔吊排成了林。主播的声音很平稳：“上海世博会园区建设进入冲刺，距开幕还有 212 天。”」→ 林岳「明年夏天，带你妈去看世博。」→ 苏晴「（厨房里）先把你那个项目忙完再说。」（数字 212 已核：2009-10-01 → 2010-05-01）。
- **10/31 11/1 预告**：`chapter_vol4.json` `c5_09_01`（28 → 32 行，索引 24–26，在妈妈「什么叫尽量？必须回来。」之后、原林昼「……好。必须回来。」之前）：苏晴「……还有。过完明天，有什么话——攒了多久都行，当面跟妈说。妈听着。」/ 林岳「（放下筷子）跟你妈说。也跟爸说。」/ 林昼 think「明天。……就是明天了。」。
- **11/8 黑衣人交代**：`chapter_vol5.json` `fin_09_01` 末尾 5 行（索引 51–55，原末行「林昼走出医院……」之后）：narration（走出两步回头、病房楼玻璃门外黑西装身影站了很久才走、隔玻璃看不清脸）→ 林昼 think「那个人……好像在哪儿见过。」→ 钟怀远「（低声）零二年那晚，撞了许闻的那个黑西装。项目上面派来的观察员。……这七年，他每个月都来门口看一眼。」→ 方岚「门关了。他看完这一次，应该不会再来了。」→ 林昼 think「……原来从一开始，盯着这扇门的，不止我们。」（开放式收束）。

### §4.9 终章手术（chapter_vol5）
- `fin_01_03`（58 → 59 行，索引 57）：「（低声）博士，对不起。……那条规矩，我今天要破了。」（林昼；插在「林昼把卡片仔细折好……」与「然后他背起书包，推开了家门。」之间）。
- `fin_08_01`（79 → 85 行）：
  - 药名：3 处 `tabbbe` → `米那西平`（索引 12、13、14；全文已无 `tabbbe`）；英文对应 `minaxipine`。
  - 保留到「他必须说服他。」；**第一段选择**（索引 52）：`stage1_soft`「陆昭。跟我们回去。大家都在。」reply「陆昭终于抬眼：“回去？……你不懂。”」`prefer:true`；`stage1_hard`「你到底想要什么？你说啊！」reply「陆昭的刀抖了一下：“……说了。你们也给不了。”」；**汇合**（索引 53–55）：narration「门缝又开了一寸。」/ 周航「还剩一分钟！」/ 陆昭「该说的我都说了。……让开。」；**NG+ 批注**（索引 56）；桥接 narration「林昼没有让开。」（索引 57）；**第二段选择**（索引 58，原 id/text/reply/effect/prefer 一字未动：`persuade_ok` / `persuade_fail`）；其后所有 `if fin_persuade_ok / fin_persuade_fail` 条件行原样保留（未改一字）。

### §4.10 陆昭批注 8 条（`speaker=narration` + 前缀【陆昭的批注】+ `"if":{"flag":"ngplus"}`）
- `chapter_vol3.json`：`c4_05_01`（索引 93 末行）「方老师没提药。她答应过他们。……我们都是。」；`c4_07_02`（索引 53 末行）「它说“被门选中的人”的时候，我差一点就答应了。」；`c4_10_03`（索引 67 末行）「许闻叔叔的声音。我在墙边站了整整一夜。」
- `chapter_vol4.json`：`c5_06_01`（索引 77 末行）「“里面的人，我来。”——说这句话的时候，我已经决定了另一件事。」；`c5_08_04`（索引 15 末行）「我的父母坐在第三排。他们也为别人家的孩子鼓掌。」；`c5_08c_01`（索引 39 末行）「那间工作室，我在里面待了很久。出来的时候，镜子里没有我。」；`c5_09_01`（索引 31 末行）「他们多摆了一副碗筷。……我知道，那不是给我的。」
- `chapter_vol5.json`：`fin_08_01`（索引 56，在陆昭「……让开。」之后、第二段选择之前）「如果你能看到这里——选那句话。求你了。选那句。」

### 内容数据（§3.3 / §3.4，按主代理补充指令的双语字段）
- `data/daily/echo_lines.json`：16 条 `{min_floor, label, text, text_en}`，min_floor 1–170 覆盖全程：许闻日记改写 6（11/2 门没有关 / 今天也没有关 / 11/10 听见有人在叫 / 12 月我还在 / 别让他们下来 / 回去外面有光）；夏棠 2（「栀栀，别来。」「校庆……别给我留座位。」）；顾清晏 2（「清岚，桂花开了吗。」「清岚……别替我活了。替我看看外面。」）；高小满 1（「爸爸，别开门了。」）；沈遥 1（「哥，车修好了吗。」）；温以宁 / 陆承实验室旧声 2（「小昭，把手伸出来。不疼的。」「记录。适格者零号，观察继续。」——**全文件无“药”字**）；模糊环境声 2（「（沙沙的电流声）……还没有结束。」「（很远）……有人进来吗。」）。
- `data/daily/replica_lines.json`：10 条 `{text, text_en}`，均为日常校园台词的错位版（早上好/作业交了吗/翻到第三十二页/值日生留下/家长会坐好……），无直接恐吓语。

### 照片道具 flow effect（道具已由主代理预置，此处只引用）
- `flow_vol3.json` `c4_06_lunch`（7/26，`c4_06_02` 江边全家福）→ `{"items":{"photo_family":1}}`
- `flow_vol3.json` `c4_09_river`（8/26，`c4_09_02` 河堤河灯烟花）→ `{"items":{"photo_tanabata":1}}`
- `flow_vol4.json` `c5_05_auditorium`（10/10 校庆演出/后台）→ `{"items":{"photo_festival":1}}`
- 以上三个 step 原本均无 `effect` 键，未覆盖任何既有键。

## 数据/接线请求

1. **【P0】i18n 合并顺序**：`tools/merge_dialogue_i18n.py` 现在 `sorted(glob('dialogue_en_*.json'))`，字典序会把 `dialogue_en_zz_v24b.json`（以及 ST-A 的 `zz_v24a.json`）排在 `dialogue_en_zz_vol3/4/5.json` **之前**，旧文件会覆盖已平移的 key（实测：v24b 906 key 中 **271 个**与旧 zz 值不同，会被覆盖成错位英文）。请二选一：
   - 改 `merge_dialogue_i18n.py`：把 `dialogue_en_zz_v24*.json` 排到最后再合并（如 `files = [f for f in sorted(...) if "zz_v24" not in name] + [f for f in sorted(...) if "zz_v24" in name]`）；或
   - 把两个文件改名成排在 `zz_vol5` 之后（如 `dialogue_en_zzz_v24a/b.json`）。
   已用模拟脚本验证「v24b 最后合并」时 vol3/4/5 全部 key 通过（全库只剩 ST-A 尚未交付的 18 个 chapter1/vol1/vol2 key 缺失，非 ST-B 范围）。
2. 合并命令：`python tools/merge_dialogue_i18n.py` → `python tools/merge_flow_en.py`（`flow_en_vol3.json` 已追加 `"7月1日 · 街上": "July 1 · Out on the Street"`、`"小卖部王姐": "Auntie Wang at the School Shop"`；`flow_en_vol4/5.json` 无新增可见中文文本，未改）。`agent_add_stb.json` 为 `{}`（无 UI key，可不并入或并入空操作）。
3. **新 flags（仅叙事记录，无代码依赖）**：`c4_chenhao_missing`（7/1 `c4_03_street` trigger effect）、`c4_chenhao_back`（8/16 `c4_08_01` 末行 effect）。无需 main.gd 接线，如需可用于收藏/回顾。
4. **c4_03_street 实机验证**：新 step 走 `shop_wang_missing` npc 触发器（王姐 `anchor=wang`，1.35m，`scene=c4_03b_01`，trigger 级 effect）。请主代理跑 `--check-spawns`（预期 total 134 → 135、blocked=0）与 `--story-test=vol3`（或 `--day=2009-07-01`）确认；本机禁止运行 Godot，未实跑。
5. **回音 / 复制品数据**：`echo_lines.json` / `replica_lines.json` 供 DUN 的 `night_modifier` 与地牢渲染读取；按补充指令 echo 条目只有 `text_en`（`label` 无英文，若头顶标签也要英文本地化请 DUN 自行映射或找主代理补）；replica 条目为 `{text, text_en}` 对象（不是纯字符串数组）。两文件目前无任何脚本引用，需 DUN 接上。
6. **`fin_08_01` 自动回归兼容**：第一段选择 `stage1_soft` 带 `prefer:true`（`stage1_hard` 无）；第二段保留原 `persuade_ok`（prefer:true）/`persuade_fail`。`--story-test=e2` 用 `debug_auto_choice="persuade_fail"`：第一段取不到 id 时落到 prefer（`stage1_soft`），第二段命中 `persuade_fail` → 结局 2 不受影响；`e3/vol5/all` 自动走 `stage1_soft` → `persuade_ok` → 结局 3。未设新 flag/effect。
7. **文档**：`docs/design/游戏完整流程.md` §7–§9（7/1 街上 step、7/12 微光、8/16 陈昊归来、10/20 问答、11/8 两笔、fin_08_01 两段式/米那西平、10/1 世博、10/31 预告、陆昭批注 8 条、回音/复制品数据、照片道具）需主代理同步；本子代理未改文档。
8. 需运行 `tools/check_story_data.py` / `pipeline.py check` 等由主代理执行（已静态通过）。

## 索引平移记录

- 全部改动既有场景 + 1 个新场景的英文写入 `tools/i18n_src/dialogue_en_zz_v24b.json`（906 key = 17 个改动场景全量 key + `c4_03b_01` 13 行 + 新增选项/回复 key）。
- 事务方式：先 `C:\Users\admin\Temp\stb_dump.py` 导出改前全场景行与英译快照；`C:\Users\admin\Temp\stb_i18n_build.py` 以 `(speaker, 归一化 text)` / `(choice id+text)` 顺序对齐旧行→新索引，拷贝旧英文（`tabbbe→minaxipine` 3 处），新增行用内置新译；`C:\Users\admin\Temp\stb_i18n_verify.py` 校验 906/906 必填 key 全覆盖、0 missing / 0 extra；`C:\Users\admin\Temp\stb_merge_sim.py` 模拟全库合并（v24b 放最后）；`C:\Users\admin\Temp\stb_final_audit.py` 结构审计；`C:\Users\admin\Temp\stb_check_words.py` 禁用词检查。
- 逐场景平移（旧行 → 新行；新行索引）：
  - `c4_01_01` 9→10（新 9）
  - `c4_03b_01` 0→13（全新）
  - `c4_04_02` 54→59（新 1、2；44、45、46）
  - `c4_05_01` 93→94（新 93）
  - `c4_07_02` 52→54（新 33、53）
  - `c4_08_01` 60→64（新 11–14）
  - `c4_10_03` 67→68（新 67）
  - `c5_03_01` 63→64（新 21）
  - `c5_04_01` 10→13（新 4、5、6）
  - `c5_06_01` 77→78（新 77）
  - `c5_07_01` 64→66（新 36、37）
  - `c5_08_04` 15→16（新 15）
  - `c5_08c_01` 39→40（新 39）
  - `c5_09_01` 28→32（新 24、25、26、31）
  - `fin_01_03` 58→59（新 57）
  - `fin_08_01` 79→85（改 12–14；新选择 52；新行 53–57；原选择 52→58，其 `.c0/.c1/.r0` 已随新索引写入 `.058.c0/.058.c1/.058.r0`）
  - `fin_09_01` 50→56（新 8；51–55）
- 其余未改动场景仍由旧 `dialogue_en_zz_vol3/4/5.json` 覆盖，无需重复写入。

## 自检结果

- `zcode-python tools/check_story_data.py`（项目根）：`chapter_vol3.json scenes=40 lines=1009 choices=12`、`chapter_vol4.json scenes=24 lines=675 choices=2`、`chapter_vol5.json scenes=25 lines=1017 choices=3`、`flows: days=52 dates=52 new_scenes_ref=161`、**`errors=0 warnings=0`**（与 ST-A 并行改动并存下）。
- 所有改动/新 JSON 均通过 Python `json.load`（UTF-8）；新场景 id `c4_03b_01` 全局仅一处；全部 speaker ∈ `data/characters.json` + narration；`c4_03b_01` 带 `"base": "c4_03"`、13 行；flow step 字段（map/spawn/slot/title/objective/trigger）过 check_story_data。
- `fin_08_01`：85 行；choices 位于索引 52（`stage1_soft`/`stage1_hard`，仅 soft `prefer`）与 58（`persuade_ok`/`persuade_fail`，原 id/reply/effect/prefer 不动）；无 `tabbbe`；`米那西平` 3 处；所有 if 条件行原样保留。
- NG+ 批注：8 条全部 `speaker=narration`、`if={"flag":"ngplus"}`、前缀【陆昭的批注】，位置核对通过（7 条场景末行 + `fin_08_01` 索引 56）。
- `echo_lines.json` 16 条、`replica_lines.json` 10 条：schema 符合补充指令（echo 含 `min_floor/label/text/text_en`；replica 含 `text/text_en`）；`药` 字全文 0 次；min_floor 均在 1–200。
- `photo_family/photo_tanabata/photo_festival` 已在 `data/items.json`（211/218/225 行）预置，flow effect 引用现在无未登记项。
- 未运行（禁令）：Godot、validate.py、pipeline.py、烘焙、git。

## 未完成 / 放弃项及原因

- 无放弃项。
- 未能实机验证的部分（禁跑 Godot）：`c4_03_street` 王姐触发器走近触发与 `--story-test=vol3` / `--check-spawns`；已交主代理 L1/L2 验证（见接线请求 4）。
- 小说明：`echo_lines.json` 的 `label` 未配英文（按主代理补充指令字段只列 `min_floor/label/text/text_en`）；若英文界面头顶小标签需要英文，请 DUN/主代理补 `label_en` 或映射。`replica_lines.json` 为对象数组（非纯字符串），DUN 接入时按 `{text, text_en}` 读取。
