# ST-A 交付报告

> 角色：ST-A（剧情·上半：第一章誓言 / 家庭事件夜+伙伴代打 / 伙伴支线 / 父母暗流 / 陆昭面包屑 / 5-24 异常之门 / 4 条 NG+ 批注 / 数据表 / 英文）
> 依据：`docs/design/2026-12-30-v2.4-评审全量实施规范.md` §4.1、§4.2、§4.3、§4.4、§4.5、§4.6（5/24 第一条）、§4.10（ST-A 4 条）、§3.1、§3.2、§6；并已执行主代理中途两条更新（**不写 `ui.daily.night.substitute_fmt`**；英文覆盖文件改名 **`dialogue_en_zzz_v24a.json`**，三个 z 排最后）。

## 完成清单

### 改动文件（全部在 ST-A 所有权清单内）
- `data/dialogues/chapter1.json`（`p_hall_doctor` 17 → 24 行；`p_hall_captain` 5 → 8 行）
- `data/dialogues/chapter_vol1.json`（`c2_04a_02` 22 → 23 行；`c2_08_02b` 13 → 14 行；全局 694 行）
- `data/dialogues/chapter_vol2.json`（`c3_04_06` 28 → 33 行；`c3_04_08` 42 → 43 行；全局 571 行）
- `data/dialogues/chapter_friends.json`（**新建**，27 场景 / 389 行 / 2 组选项）
- `data/daily/date_events.json`（**新建**，8 条）
- `data/daily/friend_events.json`（**新建**，4 角色 11 节点）
- `tools/i18n_src/dialogue_en_zzz_v24a.json`（**新建**，546 key，正好覆盖全部必填 key）
- `tools/i18n_src/agent_add_sta.json`（**新建**，`{}`——按主代理更新，无 UI key；`sub_gu/sub_xia` 由主代理提供）
- （未改任何其他文件；未运行 Godot / validate / pipeline / 烘焙 / git）

### §4.1 第一章入队誓言（chapter1.json）
- **`p_hall_doctor`**（17→24 行）：在「镜界里面的行动由你带队……你说了算。」之后、原「林昼看了看满墙跳动的屏幕……」之前插入 7 行（新索引 12–18）：
  - 钟怀远 3 句立规矩（12「在你点头之前，有一条规矩，比队长不队长重要得多。」；13「进了这扇门的人，不能把门外的人牵进来。这件事不能告诉任何人。你的同学、你的老师——你的父母，都不行。」；14「上一个把家人牵进来的人，付出的代价，所里到现在还没还完。」）
  - 14 后接 narration（15 大厅安静、夏栀看博士又看林昼）+ 夏栀小声补一句（16「……博士不是吓你。这条规矩……是真的。别问是谁。」）
  - 林昼想到爸妈的脸（17 narration 家里厨房温着的汤、楼下喇叭；18 think「……这些，都不能让他们知道。」）
  - 既有行「……好。我加入。」改为「……好。我加入。这条规矩，我记住了。谁也不说。」（新索引 20，**唯一改写的既有行**）。
- **`p_hall_captain`**（5→8 行）：在「双面生活，从这一刻开始。」前插 2 行——钟怀远「记住你今天说的话。」（新 4）、林昼 think「瞒着爸妈……这是我自己选的。」（新 5）；原末行 → 新 6；末尾 NG+ 批注 → 新 7。

### §4.2 家庭事件夜 + 伙伴代打（chapter_friends.json + date_events.json）
- **6/13 妈妈带病煮面**（`family_night: true`，phase `night_home`）：
  - `fr_family_1_pre`（12 行）：凌晨客厅灯亮、抽油烟机、苏晴下夜班额头发烫、咳嗽，含原句「妈没事。就是有点着凉。面马上好。今天早点睡，啊？」；无效果。
  - `fr_family_1_stay`（15 行）：分面、陪吃、收碗、温水放床头；末行 effect `{"parent_aff":{"su_qing":6},"flag":"fr_fam1_stayed"}`。
  - `fr_family_1_go`（12 行）：厨房火已关、面结油皮、妈妈歪在沙发睡着、披外套、think「对不起」；末行 effect `{"parent_aff_short":{"su_qing":-2},"flag":"fr_fam1_went"}`。
  - `fr_family_1_morning`（14 行，含 `if not_flag fr_fam1_went` / `if flag fr_fam1_went` 分支）：未走 → 妈妈贴退热贴煮面；走了 → 妈妈已上班、字条「妈先去上班了。面热一热再吃，别空着肚子。——妈」、热面一个人吃完。
- **9/18 爸爸楼下等四十分钟**（`family_night: true`，phase `night_home`）：
  - `fr_family_2_pre`（11 行）：苏晴转述「你爸说顺路，在楼下等了你四十分钟。你回来的时候，他已经上去了。」、阳台红光/新烟头、think「……等了四十分钟。他一句都没提。」
  - `fr_family_2_stay`（13 行）：阳台父子，林岳掖校服领子、「风大。」「……学校里，同学好相处吗。」；末行 effect `{"parent_aff":{"lin_yue":5},"flag":"fr_fam2_stayed"}`。
  - `fr_family_2_go`（8 行）：反锁浴室、打火机一声、饭扣着凉透、烟灰缸两个烟头；末行 narration「阳台的门，今晚没开过。」+ effect `{"parent_aff_short":{"lin_yue":-2},"flag":"fr_fam2_went"}`。
  - `fr_family_2_morning`（13 行，按 `fr_fam2_went` 分支）：未走 → 爸爸车在楼下、副驾温着的豆浆「你妈让带的」；走了 → 车里没开收音机、校门口「昨天晚上，阳台的门我没关严。」「……以后早点回来。」。
- **伙伴代打**（两组家庭夜共用同一对场景，文本不点具体日期，含「当晚 → 次日清晨走廊」时间跳，可当晚播也可次日播）：
  - `fr_sub_gu`（11 行）：顾清岚「少废话。回去睡。」→ 次日走廊「昨晚那些层。两只镜屑，一只裂面。」「……你的位置，我替你站了。」；末行 effect `{"affection":{"gu_qinglan":2}}`，末尾 think「她袖口那点灰，今天早上没拍掉。」
  - `fr_sub_xia`（13 行）：夏栀「队长安心睡！今晚交给我！」「明早给你带包子！肉馅的！」→ 次日「包子在这！还热着呢！」「昨晚那边……挺安静的。」「就是你不在，有点吵。」；末行 effect `{"affection":{"xia_zhi":2}}`。

### §4.3 伙伴支线链（chapter_friends.json + friend_events.json，好感门槛/窗口按 §4.3）
- **夏栀 · 魔术链**（evening_study，min_aff 25/45/65，3/15–4/30、5/10–7/12、9/10–10/10；+3/+3/+4）：
  - `fr_xiazhi_1`（14 行）橡皮消失术练砸（轻喜剧，「二次出现」，一个礼拜的橡皮）；
  - `fr_xiazhi_2`（16 行）安全版穿镜魔术笔记本，「我第一个给你留座！」；
  - `fr_xiazhi_3`（15 行）校庆节目单/紧张、林昼「二十遍里，你练的不只是好的那几遍……照练过的来就行。」；末行 effect `flag fe_xz_done`；entry effect 同时带 `flags:["fe_xz_done"]`。
- **周航 · 家里逼学理链**（evening_study，min_aff 20/40/60，3/10–4/30、5/15–7/1、9/15–10/31；+2/+2(+2 差分)/+4）：
  - `fr_zhouhang_1`（16 行）两份作业 +「无用账」（周三红烧肉 42%、雨天楼梯快十秒）。
  - `fr_zhouhang_2`（14 行，**含 1 组二选一**，索引 9）：c0「帮他想想怎么跟家里谈。」（+2 好感，flag `fe_zh_2_talk`）/ c1「先瞒着，等生米煮成熟饭。」（无额外好感，flag `fe_zh_2_hide`）；两支各接 1 行条件行。
  - `fr_zhouhang_3`（17 行）「我爸把夏令营的钱补给我了。原话是——'别给我丢人'。」；末行 effect `flag fe_zh_done`。
- **顾清岚 · 学生会链**（evening_study，min_aff 30/50/70，4/15–6/1、6/20–8/30、9/20–10/25；+3/+2(+2 差分)/+4）：
  - `fr_guqinglan_1`（16 行）旧档案《校舍安全检查报告》签字栏第二个名字：顾清晏；「我不是为了履历。」「我在找她走过的地方。」
  - `fr_guqinglan_2`（18 行，**含 1 组二选一**，索引 14）「再给我一个学期。」「这是我离她最近的地方。」；c0「留。跟老师谈条件，成绩不掉，事情分一半出去。」（+2 好感，flag `fe_gu_2_fight`）/ c1「退。把学生会交出去，找人还有我们。」（无额外好感，flag `fe_gu_2_cede`）。
  - `fr_guqinglan_3`（19 行）旧徽章别回袖口；「等这一切结束，我把它还给她本人。」「到时候，让她自己别。」；末行 effect `flag fe_gu_done`（未重复 11/3 第 197 层摘徽章台词）。
- **沈砚 · 短信链**（night_home，min_aff 20/40，7/20–8/16、9/25–10/20；+3/+3）：
  - `fr_shenyan_1`（14 行）修好的旧自行车照片（二六架子、碎花布座套）、「妹妹的车。修好了，等她回来骑。」；
  - `fr_shenyan_2`（14 行）卷帘门两张告示、涨租/改造、「铺子没了可以再找。」「人找回来，才算铺子。」；entry effect 带 `flags:["fe_sy_done"]`（该场景末行未重复置 flag）。

### §4.4 父母暗流（chapter_friends.json + date_events.json）
- `fr_parent_quarrel`（17 行，4/11，phase `night_home`）：原句全用（「调回省院的机会，你想都没想就替我拒了？」「你一年三百天在工地……」「……我这不是为了这个家。」「哪个家？房子是新的，人还是聚不齐。」）；被察觉戛然而止；2 行 narration 收尾（次日粥、两人眼下都挂着青）；**无任何数值效果**。
- `fr_parent_patient`（16 行，6/20，phase **`morning_home`**，见下「偏离」）：老病人每天把床转向窗（香樟像老家门口那棵）、「妈干这行二十年。最怕的不是抢救。」「是家属站在走廊里，说那句'早知道'。」；date_events entry effect `{"parent_aff":{"su_qing":3}}`。
- `fr_parent_dad`（19 行，9/5，phase **`night_home`**，见下「偏离」）：阳台、北冰洋汽水、十一评优 vs 回老家看爷爷奶奶（爷爷八十二）；「爸这辈子就会画图纸。别的……我笨。」；entry effect `{"parent_aff":{"lin_yue":3}}`。

### §4.5 陆昭面包屑（chapter_friends.json + date_events.json）
- `fr_luzhao_pocket`（14 行，4/16，phase `hall`，cond `lu_zhao_joined`）：出口角落小瓶子倒出白色小圆片、一粒一粒数；听见脚步一把攥回；「……干嘛呢。」「数糖。」「要吃吗。」；冷场两拍各自走开；**全文无「药」字**。entry effect `{"flag":"ev_luzhao_pocket"}`。
- `fr_luzhao_absent`（14 行，5/13，phase `evening_study`）：夏栀「陆昭今天没来大厅……研究员说他请假了。」「说起来……他好像经常请假？」；顾清岚「他从不缺训练。」「缺的只有——」「算了。」；entry effect `{"flag":"ev_luzhao_absent"}`。
- `fr_luzhao_handle`（14 行，6/11，phase `evening_study`）：周航「楼主叫'北岭孤鸦'……从两年前就开始更了。」「可全是对着空气写的。」「你说，要是真有人这么懂就好了。」；夏栀「说不定人家只是游戏玩多了～」；林昼 think「大概是谁闲的吧。」；entry effect `{"flag":"ev_luzhao_handle"}`。

### §4.6 第一条 5/24 异常之门（chapter_vol2.json `c3_04_06`，28→33 行）
- 插在末尾选项（索引 27）之后，新索引 28–32（5 行 = 3 个说话轮次 + 2 行 narration）：
  - 28 narration 研究员甲攥终端快步过来、压低声
  - 29 `researcher_a`「博士。另外……第 20 层守卫身后，多了一扇门。开启记录里没有它。不是我们开的。」
  - 30 顾清岚「……不是我们开的门。」
  - 31 narration 钟怀远盯着记录沉默一拍
  - 32 钟怀远「先记录。别声张。」

### §4.10 陆昭批注 4 条（`speaker=narration`、`if:{"flag":"ngplus"}`、前缀【陆昭的批注】、全部在场景末尾）
- `chapter_vol1.json` `c2_04a_02` 新索引 22：「那天我口袋里装着药瓶。他朝我伸手的时候，我数到第三粒。」（**含「药」字，按规范 §4.10 原文**）
- `chapter_vol1.json` `c2_08_02b` 新索引 13：「我在门外站了很久。她说的每个字都是真的。」
- `chapter_vol2.json` `c3_04_08` 新索引 42：「第一次自己把它说出口。说完了，手心全是汗。」
- `chapter1.json` `p_hall_captain` 新索引 7：「他答应得太快了。要是知道代价……还会答应吗。会吧。他就是这种人。」

### 数据文件（§3.1 / §3.2）
- `data/daily/date_events.json`：8 条（4/11 `night_home`；4/16 `hall`；5/13 `evening_study`；6/11 `evening_study`；6/13 `night_home`+`family_night`；6/20 `morning_home`；9/5 `night_home`；9/18 `night_home`+`family_night`）。两条家庭夜条目额外带 `stay_scene/go_scene/morning_scene/sub_scenes` 字段（主代理可直接用；SYS 可忽略）。`once:true` 全部为真。
- `data/daily/friend_events.json`：`xia_zhi` 3 节点 / `zhou_hang` 3 / `gu_qinglan` 3 / `shen_yan` 2；`place` 与门槛/日期窗口严格按 §4.3；节点 `effect` 含 `affection`（+2~+4），链末节点另含 `flags:["fe_xz_done"/"fe_zh_done"/"fe_gu_done"/"fe_sy_done"]`。
- 约定：**friend_events 的好感只在 entry effect 里**（场景末行不重复加，只在链末置 `fe_*_done` flag）；**家庭夜 stay/go 的数值只在 `fr_family_N_stay/_go` 末行 effect 里**（date_events 的 `family_night` 条目 `effect` 为 `{}`，避免重复结算）；**fr_parent_patient / fr_parent_dad 的 +3 只在 date_events entry effect 里**（场景不重复加）。

## 数据/接线请求（主代理）

1. **【P0】DialogueDB 加载**：`scripts/systems/dialogue_db.gd` 的 `DLG_PATHS` 追加 `"res://data/dialogues/chapter_friends.json"`，否则 `dialogue.play_scene("fr_...")` 会 scene not found。
2. **【P0】i18n 合并脚本**：`tools/merge_dialogue_i18n.py` 的 `FILES` 追加 `"chapter_friends.json"`——否则该文件 394 个 key 会被当 extra 丢弃，英文版 chapter_friends 全部回退中文。合并顺序无需再改：`dialogue_en_zzz_v24a.json`（三 z）字典序排在 `dialogue_en_zz_vol1/2/...` 之后（`_` < `z`），已核实会最后覆盖；同目录 `dialogue_en_zzz_v24b.json`（ST-B）与本文件 key 无交集。`tools/validate.py` 若按 `chapter*.json` 枚举对白做 i18n 校验，请确认已把 `chapter_friends.json` 纳入（其全部行都有英文）。
3. **DateEvents 九类 phase 钩子（用到的 4 个）**：
   - `night_home`：**2:47 选项弹窗之前**播（4/11 `fr_parent_quarrel`、9/5 `fr_parent_dad`、6/13 `fr_family_1_pre`、9/18 `fr_family_2_pre`；周末夜晚同钩）。
   - `hall`：进入日常镜中大厅时播（4/16 `fr_luzhao_pocket`，需先判 cond `lu_zhao_joined`）。
   - `evening_study`：进入晚自习 3D 教室时播（5/13 `fr_luzhao_absent`、6/11 `fr_luzhao_handle`）。
   - `morning_home`：进入清晨家（`_daily3d_enter_home_morning`）时播（6/20 `fr_parent_patient`）。
   - `date_events` 里 6/20、9/5 两条的 phase 与任务原始清单不同（原写 `home_evening`）：**6/20、9/5 都是周六 = 校历上课日（`TimeSystem.day_kind=="school"`），日常流程没有周末 `home_evening`**，若挂 `home_evening` 永远不触发；已分别改挂 `morning_home`（6/20 早饭桌）与 `night_home`（9/5 晚间回家阳台），剧情时间点与文本一致。若主代理宁可改 6/20/9/5 的校历或另开钩子，改 date_events 两行 phase 即可（场景文本食/夜各一版都读得通的地方仅 6/20 需保留「早饭桌」）。
   - 播放顺序/去重：同 date+phase 多条按数组序；`once` 用 `ev_<id>`（或主代理统一策略）去重；`ev_luzhao_*` 三个 flag 已放在各自 entry 的 `effect` 里（`GameState.apply_effect` 会置位）。
4. **家庭事件夜接线（§4.2，主代理）**：
   - 检测：`DateEvents.pending(date, "night_home")` 返回含 `family_night: true` 的条目（`ev_20090613_family_fever` / `ev_20090918_family_wait`）。先播 `scene`（`fr_family_N_pre`），再弹 2:47 三选项：
     - `rest`（老老实实睡觉）→ 播 `fr_family_N_stay`（末行自动 `parent_aff +6(su_qing)/+5(lin_yue)` 并置 `fr_fam1_stayed`/`fr_fam2_stayed`）→ 下一天；次日清晨（`morning_home` 进入时或 `_daily3d_begin` 之后）播 `fr_family_N_morning`。
     - `go`（去打怪）→ 进现有潜行流程前播 `fr_family_N_go`（末行置 `fr_fam1_went`/`fr_fam2_went`）→ 潜行/地牢等不变；次日清晨播 `fr_family_N_morning`。
     - `sub`（代打：`ui.daily.night.sub_gu` / `ui.daily.night.sub_xia`，人选=候选 `[gu_qinglan, xia_zhi]` 里好感 ≥55 的最高者，默认顾清岚）→ 播 `fr_sub_gu` 或 `fr_sub_xia`（末行自身 `affection +2`），**补家庭夜按 stay 结算**：`parent_aff {su_qing:6}`（6/13）或 `{lin_yue:5}`（9/18）+ 置 `fr_fam1_stayed`/`fr_fam2_stayed`；跳过潜行直接睡觉；次日清晨播 `fr_family_N_morning`。
   - `fr_family_N_morning` 用 `if/not_flag fr_fam1_went`（或 `fr_fam2_went`）分支：stay 与 sub 都走「未走」支（妈妈贴退热贴煮面 / 爸爸车里豆浆），go 走「已走」支（妈妈留字条 / 爸爸校门口「阳台的门我没关严」）。**不要重置或手写这四个 flag**；若主代理不走场景 effect（自己结算），请务必手动置 `fr_famN_stayed` / `fr_famN_went`，否则次日清晨会走错支。
   - **负向 -2**：`fr_family_1_go` / `fr_family_2_go` 末行写了 `parent_aff_short` -2，但当前 `GameState.add_parent_affection()` 对 `delta<=0` 直接 return（日常只增不减），**实际为 no-op**。要落实「-2 且不低于 40」需主代理在家庭夜 go 结算处手动扣（或保持 no-op）。
   - 读档：主代理存档若落在 night_home，注意 family night 的三个选项不要重复弹（用 `once`/flag）；本子代理不碰存档逻辑。
5. **FriendEvents 接线（§4.3，主代理）**：
   - 晚自习 `_talk_to` 的 `evening_talk` 分支：在 `DailyVariation.evening_lines` 之前调用 `DateEvents.friend_scene(id, TimeSystem.date_str(), GameState.aff_value(id))`（仅 `xia_zhi/gu_qinglan/zhou_hang`）；非空 → `dialogue.play_scene(res.scene)`（或 `_play_dialogue`）→ `await dialogue.finished` → `GameState.apply_effect(res.effect)`（**注意 effect 里含 `flags`**）→ `GameState.set_flag(res.once_flag, true)` → 再走原有 +1 与 `_after_talk`。
   - **沈砚（place `night_home`）**：沈砚不在日常 3D 场景内；在凌晨家 `night_home` 阶段（2:47 弹窗之前、DateEvents night_home 播放之后）调用 `DateEvents.friend_scene("shen_yan", date, GameState.aff_value("shen_yan"))`，非空则播 `fr_shenyan_1/2` 并结算 effect + once_flag。若当天同时有 family_night（6/13、9/18）不冲突（沈砚窗口 7/20–8/16、9/25–10/20 与家庭夜无交集）。
   - 链解锁：数组顺序即链序；建议 `for node in arr: if flag(once_flag)==false: if aff>=min_aff and from<=date<=to: return node; break`（遇到首个未完成节点即停，未满足则整链停——保证顺序解锁）。
6. **NG+**：4 条批注行全部 `if:{"flag":"ngplus"}`，主代理置 `ngplus` flag 即可；无其他接线。`c2_04a_02` 批注含「药瓶」（规范原文，属二周目回顾，非主线禁词例外）。
7. **新 flag 清单（仅叙事/分支用）**：`fr_fam1_stayed` / `fr_fam1_went` / `fr_fam2_stayed` / `fr_fam2_went`（家庭夜分支，见 4）；`fr_family_1/2_morning` 读 `fr_fam*_went`；`fe_xz_done` / `fe_zh_done` / `fe_gu_done` / `fe_sy_done`（链完成）；`fe_zh_2_talk` / `fe_zh_2_hide`、`fe_gu_2_fight` / `fe_gu_2_cede`（选项分支，仅记录）；`ev_luzhao_pocket` / `ev_luzhao_absent` / `ev_luzhao_handle`（date_events effect 自动置）。无需其他代码读取。
8. **文档**：`docs/design/游戏完整流程.md` 需补：§4 第一章 `p_hall_doctor`（入队誓言 3 句规矩 + 改写接受行）/ `p_hall_captain`（2 新行 + NG+ 批注）；§6 5/24 `c3_04_06` 末尾「多了一扇不是我们开的门」；§10 日常循环新增「固定日期事件（`data/daily/date_events.json`）」与「伙伴支线（`data/daily/friend_events.json`）」小节，列出 8 条日期事件、4 条链、家庭事件夜/代打机制与 `chapter_friends.json`（27 场景 389 行）。本子代理未改文档。
9. **未实机验证（禁跑 Godot）**：所有场景播放、日期注入、家庭夜 3 选项、friend 触发、NG+ 行条件过滤均交主代理 `pipeline.py check` + `--story-test`/`--ui-test`（`daily3dflow`/`nighttest` 建议扩展覆盖 6/13 与 5/13 等日期）。

## 索引平移记录

- 英文覆盖文件：**`tools/i18n_src/dialogue_en_zzz_v24a.json`**（546 key = 6 个改动既有场景全量 key + `chapter_friends.json` 全量 394 key）。三个 z 前缀（主代理更新指令）确保 `merge_dialogue_i18n.py` 的 `sorted()` 把它排在 `dialogue_en_zz_vol1/2/...` 之后最后覆盖——旧文件里 `p_hall_doctor`、`p_hall_captain`、`c2_04a_02`、`c2_08_02b`、`c3_04_06`、`c3_04_08` 的旧索引英文会被正确覆盖，不会串词。
- 逐场景平移（旧行数/旧 key → 新行数/新 key；改动位置）：
  - `p_hall_doctor` 17→24 行（17→24 key）：新 12–18 为插入的 7 行（钟 3 句规矩 + 叙述 + 夏栀 + 叙述 + 林昼 think）；原 12–16 → 新 19–23；原 13（「……好。我加入。」）→ 新 20 并改写文本；其余 0–11 原样保留。全部 24 key 已写英文（19–23 沿用旧译并顺移）。
  - `p_hall_captain` 5→8 行（5→8 key）：新 4、5 插入；原 4 → 新 6；新 7 = NG+ 批注。
  - `c2_04a_02` 22→23 行（22→23 key）：新 22 = NG+ 批注；0–21 原样（英文 0–21 旧译顺移，新 22 新译）。
  - `c2_08_02b` 13→14 行（13→14 key）：新 13 = NG+ 批注；0–12 原样（旧 002「嗯。」原译「Okay.」顺手修正为「Mm.」）。
  - `c3_04_06` 28→33 行（31→36 key）：新 28–32 = 异常之门 5 行（挂在原末尾 choice 索引 27 之后；choice 的 `.c0/.r0/.c1/.r1` 仍在 `dlg.c3_04_06.027.*`）；0–27 原样。
  - `c3_04_08` 42→43 行（45→46 key）：新 42 = NG+ 批注；0–41 原样（含原 013 选项 4 key）。
- `chapter_friends.json` 394 key：27 场景全部行按 `dlg.fr_<...>.<idx>`；两组选项 `dlg.fr_zhouhang_2.009.c0/.r0/.c1/.r1`、`dlg.fr_guqinglan_2.014.c0/.r0/.c1/.r1`。校验脚本（`C:\Users\admin\Temp\sta\check_i18n.py`）对比当前 JSON 必填 key：**required=546 provided=546 missing=0 extra=0**。
- 工具链：`C:\Users\admin\Temp\sta\dump_keys.py`（导出必填 key+中文）、`check_i18n.py`（覆盖校验）、`selfcheck_sta.py`（speaker/effect/cond/禁词/行数）、`check_events.py`（date/friend events 日期星期/场景引用）。

## 自检结果

- `zcode-python tools/check_story_data.py`（项目根，改动后）：`chapter_vol1.json scenes=42 lines=694 choices=6`、`chapter_vol2.json scenes=31 lines=571 choices=9`、`chapter_vol3.json scenes=40 lines=1009 choices=12`、`chapter_vol4.json scenes=24 lines=675 choices=2`、`chapter_vol5.json scenes=25 lines=1017 choices=3`、`flows: days=52 dates=52 new_scenes_ref=161`、**`errors=0 warnings=0`**（**无 photo_*/plush_bear 报错**，主代理已预置）。
- 所有改动/新建 JSON 通过 Python `json.load`（UTF-8）：`chapter1.json`、`chapter_vol1.json`、`chapter_vol2.json`、`chapter_friends.json`（27 场景）、`date_events.json`（8 条）、`friend_events.json`（4 角色 11 节点）、`dialogue_en_zzz_v24a.json`（546 key）、`agent_add_sta.json`（`{}`）。
- 自写校验 `selfcheck_sta.py`：chapter_friends 27 场景 / 389 行 / 2 组选项，**errors=0**；所有 speaker ∈ `data/characters.json` + narration（用到：lin_zhou/gu_qinglan/xia_zhi/zhou_hang/lu_zhao/shen_yan/su_qing/lin_yue/zhong_huaiyuan/researcher_a/narration）；所有 effect key ∈ EFFECT_KEYS；所有 cond key ∈ COND_KEYS。
- 场景 id 冲突：全局（chapter1/2 + vol1–5 + chapter_friends）无重复；`fr_*` 前缀此前不存在（grep 确认）。
- 禁词扫描（chapter_friends + chapter1 + vol1 + vol2）：「药」只出现 2 处——`chapter_vol1.json` `c2_04a_02.022` NG+ 批注「药瓶」（规范 §4.10 指定原文）与 `chapter_vol2.json` 既有行「换了一次药」（非 ST-A 新增）；「癫痫/微信/微博/智能手机/iPhone/二维码/淘宝/快递/外卖」0 次；无 2009 后事物（短信、按键手机、QQ 级网络帖子、北冰洋汽水、退热贴、香樟均为 2009 语境）。
- `date_events.json`：8 条日期-星期核对（4/11 六、4/16 四、5/13 三、6/11 四、6/13 六、6/20 六、9/5 六、9/18 五），全部非关键日（对照 `flow_vol1..5` 日期表）；phase ∈ 规范枚举；全部 scene 及 `stay/go/morning/sub` 变体 id 存在；`family_night` 两条的 `_pre/_stay/_go/_morning` 命名符合规范约定。
- `friend_events.json`：11 节点 `place`/`min_aff`/日期窗口逐项对照 §4.3；`once_flag` 唯一；链末 `fe_*_done` 齐全；全部 scene id 存在；好感 +2~+4。
- 未运行（禁令）：Godot、validate.py、pipeline.py、烘焙、git。

## 未完成 / 放弃项及偏离说明

- **无放弃项**；以下为已作出的就近决定，请主代理知悉：
  1. **6/20 与 9/5 的 phase**：任务原列 `home_evening`，但两日均周六（校历上课日，无 `home_evening`），已改 `morning_home`（6/20 早饭桌）/ `night_home`（9/5 晚间阳台）；见接线请求 3。
  2. **`fr_sub_gu` 的「第 {n} 层」**：对白行没有变量插值（`{n}` 会原样显示），且同一场景服务 6/13、9/18 两个不同进度，写成「昨晚那些层。两只镜屑，一只裂面。」；若要显示真实层数，需主代理在播放前做文本替换（或改 dummy）。
  3. **家庭夜 go 的 -2**：`GameState.add_parent_affection` 对 `delta<=0` 直接 return，`parent_aff_short` -2 目前是 no-op（场景照规范写了 effect）；是否实际扣分由主代理在结算处决定（需另写扣分且下限 40）。
  4. **沈砚链门槛可达性（风险提示）**：连续游玩（不走 `_prep_story_state` 章节直达）时，沈砚好感只来自 `c4_04_02`（最多 +2/+2）与 `c4_08_01`（最多 +2），到 8/16 最多约 6，**达不到 `fe_sy_1` 的 min_aff 20**；9/25 起也仅约 6–9，达不到 `fe_sy_2` 的 40（只有章节直达 `_prep_story_state` 在 ≥6/6 给 +5、≥9/1 给 +20 时才够）。按任务要求门槛仍按 §4.3 写（20/40）；建议主代理二选一：把 `friend_events.json` 里 shen_yan 的 `min_aff` 下调为 0/5（或 5/10），或在连续游玩流程中给沈砚补好感来源（如 7/12、8/16、9/20 等关键日选项/日常周末「和伙伴待着」）。夏栀/周航/顾清岚三链门槛在「晚自习每日搭话 +1」+ 关键日选项下可达。
  5. **顾清岚链②窗口 6/20–8/30**：7/1 起暑假日常没有晚自习（`evening_study`），实际可触发日只有 6/20–6/30（6/21 是关键日）约 6–7 天；按 §4.3 保留原窗口。若主代理希望暑假也能触发，可在暑假 `night_home` 或周末「和伙伴待着」里加 `evening_study` 等价入口，或把 `place` 改为其他枚举。
  6. **`fe_xz_done` 置位时机**：链 3 场景（校庆前）末行与 friend_events entry effect 同时置 `fe_xz_done`（幂等），作为链完成标记；演出本身在 c5_05（10/10）不重复、未动 vol4。
  7. **`agent_add_sta.json` 为 `{}`**：按主代理更新不再写 `ui.daily.night.substitute_fmt`（改用主代理已提供的 `ui.daily.night.sub_gu` / `ui.daily.night.sub_xia`）；本子代理无其他新增 UI key。
  8. **英文文件改名**：按主代理更新由 `dialogue_en_zz_v24a.json` 改名为 `dialogue_en_zzz_v24a.json`（内容未变，仅改名后修订 2 处译文：`fr_sub_xia` 拆句、`fr_guqinglan_3.008` 呼应「再给我一个学期」）。
  9. **`c2_04a_02` NG+ 批注含「药瓶」**：规范 §4.10 原文指定，属二周目回顾信息增量，非主线「药」字露面。
  10. **未实机验证**：如接线请求 9，全部播放/触发/读档由主代理 L1/L2 验证。
