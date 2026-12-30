# DUN 交付报告

代号线：DUN（地牢）｜规范：`docs/design/2026-12-30-v2.4-评审全量实施规范.md` §0/§2/§3.3/§3.4/§3.6/§7/§8
范围：评审菜单 #7（镜子主题进地牢：回音之夜 + 复制品房，DUN 只做实现）与 #10（地牢夜晚词条）。

## 完成清单（对照 §1/§4 逐条）

只写了所有权清单内文件，未删除/重写任何既有内容：

1. **`scripts/systems/night_modifier.gd`**（填桩，签名与桩一字不差）
   - `roll_for_date(date_str) -> String`：对 `date_str + "|night_mod"` 做 FNV 风格哈希（抄 `daily_variation.gd` 的 `_h` 写法，纯确定性、不碰时间随机），`% 100` → normal <55 / surge <70 / quiet <85 / echo；空日期返回 normal。
   - `display_key(mod)` → `nightmod.normal|surge|quiet|echo`；`enemy_mult` surge 1.25 其余 1.0；`coin_mult` surge 2.0 / echo 1.1 / 其余 1.0；`combat_delta` quiet −1 / 其余 0。
   - 追加了不破坏桩的辅助：常量 `MOD_NORMAL/SURGE/QUIET/ECHO/MODS`、`normalize(mod)`、`desc_key(mod)`（`nightmod.desc.*`，可选文案）。
   - 2009 全年 365 天分布（Python 复算）：normal 201 / surge 57 / quiet 61 / echo 46（≈55/15/15/15）；同日期永远同结果。样例：`2009-03-03 normal`、`2009-03-02 quiet`、`2009-03-06 surge`、`2009-03-14` 与 `2009-03-24` echo、`2009-10-20 echo`。
2. **`tools/gen_mirror_floors.py`**
   - `ROOM_TYPES` 加 `"replica"`；新增常量 `REPLICA_MIN_FLOOR = 30`、`REPLICA_CHANCE = 0.12`；新增函数 `add_replica_leaf(rng, cells, adj, dist)`。
   - 做法：**额外叶子房**（不改 `plan_room_types`/`assign_roles`/`build_monsters` 的类型名额逻辑）——`assign_roles` 成功之后，对 30 层起的非 Boss 层掷 `rng.random() < 0.12`，成立则在现有树边上挂一间新叶子房（只挂深度 `< 最深` 的节点 → 新叶子深度 ≤ 原最深，exit 仍是最深；只加 1 节点 + 1 边 → 环路数不变），`roles.append("replica")`。骨架/数量/精英节拍（`elite_seq`）流水线不变。
   - `make_room`：replica 的 `type:"replica"`，`monsters:[]`、`elite:false`、`chest:false`、`portal:""`、**`event:""`（故意不写 "replica"）**——main 的 `_dungeon_manual_interactions` 把非空 `event` 当 shop/rest 处理，所以 replica 只用 `type` 区分（已写注释）。
   - `basic_floor_ok` 放行并加约束：replica 每层 ≤1、只允许非 Boss 层且 `floor >= 30`。
   - 顶部 docstring 已同步（6–9 基础房间；有 replica 时总房间数 7–10）。
3. **`tools/check_mirror_floors.py`**（同步枚举/逐房/全局校验）
   - `ROOM_TYPES`/`ROOM_TYPE_ORDER` 加 `replica`；`ROOM_KEYS` 不变（未加新字段）。
   - 逐房校验：replica 必须 `portal==""`、`event==""`、`elite=false`、`chest=false`、`monsters==[]`；每层 ≤1 间、Boss 层不得有、`floor >= 30`；无 replica 楼层房间数 ≤9、有 replica 楼层 ≥7、总体 6..10。
   - 全局统计：`replica_floors` / `replica_eligible`（≥30 非 Boss 层）/ `replica_boss`；比例约束 6%–20%（目标约 12%）；`print_report` 增加 `replica rooms: …` 一行。
4. **`data/mirror_floors.json`**（regen 产物）
   - `zcode-python tools/gen_mirror_floors.py` 重新生成：200 层 / 1593 房 / 272.6KB（上限 600KB）；两次运行 SHA-256 一致（`7536955df1c70eb1…`，确定性）。
   - 15 间 replica（全部 ≥30 非 Boss，占 ≥30 非 Boss 层 15/136 = 11.0%）：floor **31, 38, 39, 41, 42, 72, 81, 84, 152, 156, 164, 167, 173, 178, 183**（每层 1 间，均为叶子房；其中 84/152/178 总房数 10）。
   - 因 rng 多消耗一次（`rng.random()`）与叶子房追加，**30 层起的非 Boss 层怪物抽取整体重排**（规则明确预期内）；elite 节拍比例保持 30.0%；`floor 15`（main `--ui-test=dungeonflow` 目标层）<30，布局/怪物与旧数据完全一致。
5. **`scripts/stages/mirror_dungeon_stage.gd`**（784 → 1207 行）
   - `var night_mod := "normal"`（普通 var，主代理 `_ready` 前或后赋值都生效：`_process` 里 `_applied_night_mod != night_mod` 时自动 `_apply_night_mod()`；`_build_world()` 末尾也会 apply 一次）。
   - **quiet**：`monster_spawns(rid, count)` 里 `NightModifier.combat_delta(night_mod)`，静默时 `spawn_count = maxi(1, count + delta)` 并只返回 `spawn_count` 个坐标（main 现在按返回坐标个数刷怪，自然 -1、最少 1；对 combat/elite 都生效）。
   - **echo**（`night_mod=="echo"` 且 `floor_num >= 100`）：`_spawn_echo_whispers()` 读 `res://data/daily/echo_lines.json`（读不到/为空/类型异常全部安静 return），按 `floor_num >= min_floor` 过滤，哈希确定性选 2–3 条（`_score_order` 按 `floor_num|echo_line|i` 哈希排序）与 2–3 个位置（房间内 + 走廊中点），生成 `Label3D`（`Loc.font()`、font_size 28、pixel_size 0.0085、outline 14、billboard、初始 alpha 0、`label · text` 前缀）；`_process` 用 `0.55 * sin(PI * frac)` 淡入淡出，周期 6.0–9.9s（按层/序号哈希），最高 alpha 0.55。英文：`Loc.locale == "en"` 且存在 `label_en/text_en` 时用英文，否则回退中文。`night_mod` 改离 echo 时 `_clear_echo_whispers()`。
   - **replica 房渲染**：`_build_room` 的 `match rtype` 新增 `"replica"` 分支 → `_add_replica_room_decor()`（6 块课桌 add_box：3 列 × 2 排、中间留过道；4–6 个深灰近乎剪影的「同学」= 竖块身体 + 头部方块，按 rid 哈希确定座位、不重复；全部普通 `add_box` 无碰撞、不动 `obstacles`、不挡自动寻路）+ 淡色地面环 + 房名牌 `Loc.t("dungeon.room.replica")`；`_build_lights` 把 replica 加入补光类型列表。
   - **replica 进房低语**：`_process` → `_update_replica_trigger()`（通过 `/root/Main` 的 `player` 坐标，`rect.grow(0.25).has_point(xz)` 判定；拿不到 player 就安静跳过）→ `_trigger_replica_room(rid)`：置 `room["replica_shown"] = true`（每层每次进房只一次，不需要 flag），读 `res://data/daily/replica_lines.json`（缺失/为空安静跳过），哈希确定性选 2–3 句（英文用 `lines_en` 同下标，回退中文），生成 `Label3D`（`no_depth_test = true`、billboard、初始隐藏）→ `_update_replica_whispers(delta)` 逐条播：淡入 0.45s → 停留 2.5s → 淡出 0.8s，一条接一条；播完 `queue_free`。全程不锁玩家、不弹对白、不改 `bounds`。
   - **replica 不进战斗**：`_build_world` 建房时把 replica 记入 `_replica_rooms`，房间字典默认 `replica_shown=false`；`uncleared_combat_rooms()` 仍只收 `combat/elite/boss`（已加注释）；replica 的 `portal/event/chest/monsters` 全空 → main 的手动交互/自动事件/自动目标天然忽略它；`room_at`/`monster_spawns` 对 replica 行为正确（main 不会对非战斗房调 `monster_spawns`；误调 `count=0` 也返回空）。
   - **开箱周任务**：`open_chest(rid)` 在 `chest_opened=true` 之后、成功 return true 之前调用 `WeeklyQuests.notify("chest")`（只在首次真正开箱时 +1）。
6. **`tools/i18n_src/agent_add_dun.json`**（新建，合法 UTF-8 无 BOM JSON，11 个 key，`{key:{zh,en}}`）
   - `nightmod.normal/surge/quiet/echo`（平常之夜 / 镜潮之夜 / 安静之夜 / 回音之夜）
   - `nightmod.desc.normal/surge/quiet/echo`（可选说明文案）
   - `nightmod.suffix_fmt`（今晚：{mod} / Tonight: {mod}）
   - `nightmod.toast_fmt`（今夜是{mod}。/ Tonight: {mod}.）
   - `dungeon.room.replica`（复制品教室 / Replica Classroom）

## 数据/接线请求（需要主代理做的）

1. **`night_mod` 传入时机（main.gd `_enter_mirror_dungeon`）**
   建议在 `st.floor_num = _dungeon_floor` 之后、`add_child(st)` 之前加一行（`_ready` 里会立即按它搭 echo）：
   ```gdscript
   st.night_mod = _dungeon_night_mod   # 例如 NightModifier.roll_for_date(TimeSystem.date_str())
   ```
   - 在 `add_child` 之后赋值也能生效（stage 的 `_process` 下一帧检测 `_applied_night_mod != night_mod` 自动补）。
   - 建议 main 存一个 `var _dungeon_night_mod := "normal"`，在每个夜晚首次进地牢（或 `_enter_mirror_dungeon` 时按日期）roll 一次，整晚（多层）保持同一词条；换日期时重 roll。日常/大厅/剧情/调试入口都适用；不接线则默认 `normal` 无副作用。
   - 调试方便：可加 `--night-mod=surge|quiet|echo` 覆盖；测试日期：echo=`2009-03-14` 或 `2009-03-24`（需要 `floor >= 100` 才出低语，如 `--stage=dungeon_100`）、quiet=`2009-03-02`/`2009-03-18`、surge=`2009-03-06`/`2009-03-16`、normal=`2009-03-03`。
2. **敌人乘数（`_dungeon_apply_difficulty`）**
   在 `combat.set_difficulty(hp_mul, atk_mul, spd_mul)` 之前乘 `var em := NightModifier.enemy_mult(_dungeon_night_mod)`（surge 1.25 / 其余 1.0）：建议 `hp_mul *= em` 且 `atk_mul *= em`（或只乘 `atk_mul`；speed 不动）。这样 `combat` 的三条路径（`_setup_dungeon_combat` / `_dungeon_start_room_combat`）共用即可。
3. **镜币乘数（`_on_dungeon_room_cleared`）**
   在 `var reward := 40 + _dungeon_floor * 4 + ...` 及 elite/boss 加成算完之后、`GameState.add_currency(reward)` 之前：
   ```gdscript
   reward = int(round(float(reward) * NightModifier.coin_mult(_dungeon_night_mod)))
   ```
   （surge ×2.0、echo ×1.1、其余 ×1.0；toast 的 `coins_fmt` 自动显示乘后数值。）可选：`_dungeon_open_chest` / `_dungeon_rift_choice` 的镜币也乘 `coin_mult`（规范只要求清房镜币；不乘也不影响验收）。
4. **词条文案（HUD / 标题 / toast）**
   - 名称：`var mod_name := Loc.t(NightModifier.display_key(_dungeon_night_mod))`（`nightmod.surge` 等）。
   - 后缀：`Loc.tf("nightmod.suffix_fmt", {"mod": mod_name})` → 「今晚：镜潮之夜」；可拼进 `hud.title_card` 副标题或 `action_hud.set_prompt` 目标后缀。
   - 进地牢 toast：`Loc.tf("nightmod.toast_fmt", {"mod": mod_name})`；说明文案可用 `Loc.t(NightModifier.desc_key(mod))`（`nightmod.desc.*`，可选）。
   - `night_mod == "normal"` 时可不显示后缀（保持画面干净）。
5. **`dungeon.room.replica` 相关 main 侧提示**
   - 现有 `_dungeon_on_room_entered` 的 `var tkey := "dungeon.room." + rtype` 已经会自动 toast `Loc.t("dungeon.room.replica")`（首次进房 visited 时）；只要 i18n 合并进去即生效，**不需要**为 replica 写专门分支。
   - 请保持：replica 不进 `uncleared_combat_rooms`（stage 已保证）、不进 `_dungeon_auto_target`（已保证）、不进 `_dungeon_manual_interactions` 的 chest/event/portal 判定（数据的 `event/portal/chest/monsters` 都是空/false，现有逻辑已安全；**不要**把 replica 加入任何事件/战斗列表）。
   - 自动模式如果不想在穿房时出现低语（实际 auto 目标只在 combat/elite/boss/exit，叶子 replica 不会被寻路经过），可忽略；如需保险可在 `_dungeon_auto_events` 对 `rtype == "replica"` 置 `room["replica_shown"] = true`（可选，非必须）。
6. **周任务开箱计数**：`MirrorDungeonStage.open_chest(rid)` 内部已调用一次 `WeeklyQuests.notify("chest")`；**`_dungeon_open_chest` 里不要再重复 notify("chest")**（否则一键双计）。
7. **i18n 合并**：把 `tools/i18n_src/agent_add_dun.json` 合入 `ui_additions.json` 后跑 `merge_i18n.py`（zh/en 各 +11 key；`dungeon.room.replica` 给 toast，`nightmod.*` 给 HUD/标题）。
8. **数据变更提示**：`data/mirror_floors.json` 已重生成——房间数上限从 9 变 10（3 层有 10 房）；若有 main 侧自测/文档断言「每层 6–9 房」请放宽到 6–10（`_debug_dungeon_flow_test` 只查 `rooms.size() < 5`，不受影响；floor 15 数据未变）。可截图验证点：repo 房 `--stage=dungeon_31`（replica = r6 叶子房，7 房）；echo 低语 `--stage=dungeon_100` + 强制 `night_mod=echo`（或日期 2009-03-14）。

## 索引平移记录

- 无。未改动任何 `data/dialogues/*.json`、未增删对白行/选项，不涉及英文索引平移。
- 新文案仅在 `tools/i18n_src/agent_add_dun.json`（11 个 UI key，中英同步）。

## 自检结果

- `zcode-python tools/gen_mirror_floors.py`：
  `floors=200 rooms=1593 themes=10 size=272.6KB`；二次运行输出字节一致（SHA-256 `7536955df1c70eb1…`，确定性 OK）。
- `zcode-python tools/check_mirror_floors.py`（摘要）：
  ```
  rooms/floor: min=6 max=10 avg=7.96  hist=6:18 7:41 8:74 9:64 10:3
  room types: entrance=200 combat=545 elite=58 treasure=200 shop=66 rest=69 exit=200 boss=40 rift=200 replica=15
  boss floors: 40  (shard_guardian=39, reflection_linzhou=1)
  portals: return/next/rift complete=200/200  exit_dist>=2 & deepest=200/200 (min=2 max=8)  rift_dist>=2=200/200 (min=2 max=7)
  graph: connected=200/200  extra_loops=0:100 1:73 2:27  links orthogonal+symmetric=checked
  special floors: 135/200 (67.5%)  shop=66  rest=69
  elite: non-boss=48/160 (30.0%)  boss=10  total=58
  replica rooms: 15/136 floors>=30 non-boss (11.0%)  boss=0
  monster distinct kinds/floor: min=3 max=11 avg=6.95  floor1-2=[4, 5]  floor>=3 min=3
  monster kinds used: 12/12
  ALL OK: 200 floors, 10 themes, 40 boss floors — 全部校验通过
  ```
- `zcode-python tools/check_story_data.py`：`errors=0 warnings=0`（对白/flow 无引用错误）。
- JSON 校验：`agent_add_dun.json`（11 key，每项 `{zh,en}` 非空）与 `data/mirror_floors.json` 均为 UTF-8 无 BOM、`json.loads` 通过。
- 防御自检（脑内推演 + 代码路径）：`echo_lines.json` / `replica_lines.json` 不存在/解析失败/空数组时 `_read_json_dict` 返回 `{}` → `_spawn_echo_whispers` / `_replica_lines` 早退，不建节点、不报错；`/root/Main` 或 `player` 不存在时 `_player_node()` 返回 null → replica 触发直接跳过。
- 静态检查（Python 脚本）：两个 .gd 全部 tab 缩进、`()`/`[]`/`{}` 配平 0 余、无 CR。
- 遵守 §0：未运行 Godot / pipeline / validate / 烘焙 / git；只运行了 `gen_mirror_floors.py`、`check_mirror_floors.py`、`check_story_data.py` 与临时 Python 检查脚本（临时脚本放在 `C:\Users\admin\Temp\`）。

## 未完成/放弃项及原因

- **未实际运行 Godot 编译/截图**（规范禁止子代理运行 Godot）：GDScript 语法/类型只能人工审阅 + 静态配平；`--check-only`/`--ui-test=dungeonflow`/截图由主代理整合后执行。
- **replica 未加独立布尔字段**（如 `"replica": true`）：改用 `"type": "replica"` + `"event": ""`（`ROOM_KEYS` 保持不变；若写 `event: "replica"` 会被 main 现有 `_dungeon_manual_interactions` 的 else 分支当镜泉处理，故故意留空）。如主代理后续需要 `room.get("replica")` 可再议（需同步 check schema 与全部 200 层数据）。
- **replica 装饰**用 `add_box` 拼课桌/剪影（未用 `student_*.glb`），按规范「哪个简单用哪个」取简单方案；俯视 61.4° 下为深灰近剪影，若主代理截图觉得可读性不足可再调颜色/亮度（常量在 `_add_replica_room_decor` 内）。
- **echo/replica 英译**沿用 ST-B 数据里已有字段（`echo_lines.json` 的 `label_en/text_en`、`replica_lines.json` 的 `lines_en`）；若英文字段缺失自动回退中文，不会报错。
- `night_mod` 的 `surge` 只是把乘数留给 main 应用（规范分工），本侧只保证 `enemy_mult/coin_mult` 数值正确；`quiet` 减怪、`echo` 低语、replica 渲染已在 stage 侧完成。
