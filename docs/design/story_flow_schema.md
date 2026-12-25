# 五卷主线 Flow 数据规范（StoryDirector 用）

> 适用：`data/story/flow_vol1.json` … `flow_vol5.json`（每卷一个文件，一个日期一个 day 条目）。
> 引擎：`scripts/story/story_director.gd`（读取本规范执行）。对白数据：`data/dialogues/chapter_vol1..5.json`。
> 目标：**每个关键日都是可走 3D 场景**。每个 step 加载一张 3D 地图（`scenes/maps/*.tscn`），玩家可走动；剧情通过「进入自动播放 `scenes_before`」「走到 NPC/光点触发 `triggers`」「自动触发」「战斗 `battle`」「考试 `exam`」「潜入 `stealth`」推进。

## 1. 文件结构

```json
{
  "volume": 1,
  "days": [
    {
      "date": "2009-03-02",
      "id": "c2_01",
      "steps": [ { ...step... }, ... ]
    }
  ]
}
```

- 每个卷文件包含该卷所有**关键日期**（包括同一原场景跨多天的部分：3/6 与 3/8、5/27 / 5/28 / 5/31、6/6 / 6/7 / 6/8、10/1 / 10/3、10/10 / 10/11 等都要各自一个 day 条目）。
- `TimeSystem.key_days`（`data/calendar/2009_events.json`）的日期列表必须与 flow 的 day 覆盖一致；日期格式 `YYYY-MM-DD`。
- 没有 flow 的日期由日常循环自动处理，不需要写。

## 2. Step 字段

| 字段 | 必填 | 说明 |
|---|---|---|
| `id` | 是 | 当日内唯一（建议全卷唯一，如 `c2_01_home`） |
| `cond` | 否 | 条件字典（语法见 §4）；不满足则整步跳过 |
| `map` | 是 | 地图 key（§5 地图与锚点表） |
| `map_props` | 否 | 传给地图的属性：`mode`（home：`morning`/`evening`/`night`/`late_night`）、`phase`（classroom：`explore` 只有坐姿群演 / `class` 有讲台上的陈立 / `class_sit` 3/2 早读前全员就座：陈立 + 周航坐邻近座位，夏栀由 trigger 放在相邻座位）、`floor_label`（镜界层名，如 `"镜界 · 第 20 层"`）、`tint`（`[r,g,b,a]` 屏幕色调，镜界/回忆场景可加淡蓝/淡红）、`show_dad_night`（bool） |
| `spawn` | 否 | 锚点名（字符串）或 `[x, z]`；缺省用该地图 `default` 锚点 |
| `yaw` | 否 | 玩家初始朝向（度，0=面向 +Z 南，180=面向北），缺省 180 |
| `slot` | 否 | 时段：`morning`/`afternoon`/`after_school`/`evening_study`/`night`/`late_night`（用于左上时间栏与氛围） |
| `title` | 否 | 标题卡 `["主标题 key 或文本", "副标题 key 或文本"]`；副标题写 `"TIME"` 表示用 `TimeSystem.time_text()` |
| `black_text` | 否 | 切图前黑屏文字列表（i18n key 或普通文本），如 `["black.bell"]` |
| `clear_npcs` | 否 | 默认 `true`：清除该地图自动生成的剧情 NPC 与游走者（保留坐姿/装饰群演）；`false` 保留 |
| `clear_decor` | 否 | 默认 `false`；`true` 连装饰群演（如教室坐姿同学）也清除 |
| `scenes_before` | 否 | 进入地图后**自动依次播放**的对白场景 id 数组 |
| `linger` | 否 | `scenes_before` 播完后额外停留的秒数（过场看风景用，如 `c2_01_commute` 5 秒；自动回归 `auto` 时只停 0.15 秒） |
| `lock_move` | 否 | `true`：本步锁定玩家移动与摇杆（上课就座 / 车内看风景）；对白播放期间与结束后都保持锁定 |
| `player_sitting` | 否 | `true`：主角坐在 `spawn` 指定的座位（`player.rig.sitting=true` + 坐姿，隐含 `lock_move`；`_safe_spawn` 与 `--check-spawns` 对就座步骤豁免，避免把课桌座位当障碍挪走） |
| `hide_player` | 否 | `true`：隐藏主角模型（如 `school_ride` 车内过场，由场景里的车代表主角） |
| `scenes_after` | 否 | 本步完成（trigger/battle/考试等）后**自动依次播放**的场景 id 数组 |
| `triggers` | 否 | 触发点数组（§3）；缺省/空 → 本步为过场：播完 `scenes_before` 即完成 |
| `kind` | 否 | `normal`（默认）/`battle`/`exam`/`stealth` |
| `battle` | kind=battle 时 | `{"boss":"shard_guardian"|"reflection_linzhou", "teammates":["gu_qinglan","xia_zhi"], "enemies":[{"kind":"mirror_shard","anchor":"north"}], "post_scenes":["..."], "start_delay":0.6}`；`scenes_before` 播完后自动开战，清场后播 `post_scenes`，然后完成本步。战败自动重开本场战斗（不算结局） |
| `exam` | kind=exam 时 | `{"paper":"midterm","scenes_before":[...],"scenes_after":[...]}`；打开期中卷面板；缺省读 `data/exam_midterm.json`，按平均分结算奖励后继续 |
| `stealth` | kind=stealth 时 | `{"tutorial":true,"success_scenes":[...]}`；在地图（home + `late_night`）里运行凌晨潜入玩法（StealthGame）；`tutorial:true` 仅对 3/2 之前（3/1 凌晨教学夜）生效：警觉满格只 toast 重置、不会被发现；3/2 起教程结束，警觉满格会被父母发现（`caught` → `p_stealth_caught` → 强制睡觉进下一天） |
| `dungeon_after` | 否 | `true`：本步（如 `kind:"stealth"` 摸到镜子后）播放完 `success_scenes` 后进入镜界 200 层地牢 `mirror_dungeon`（`await main._run_story_dungeon()`；层数取 `dungeon_floor`，缺省用 `GameState.mirror_floor`），玩家自动/手动清房、击败 Boss（Boss 层）、走到下一层镜梯或返回镜门后返回本步继续 `scenes_after`/`effect`/`finish_day`（3/2 `c2_01_late_night` 用此字段接第 2 层地牢） |
| `effect` | 否 | 本步完成后应用的 effect（§4） |
| `objective` | 否 | 等待 trigger 时的 HUD 目标 key/文本；可用 `objective_args` 传 `{name:...}` 等占位符 |
| `objective_args` | 否 | 如 `{"name":"妈妈"}`（显示中文，英文环境可写英文） |
| `next` | 否 | 完成后跳到指定 step id（缺省按顺序下一步） |
| `finish_day` | 否 | `true`：完成本步后本日流程结束（跳到下一个日期） |
| `ending` | 否 | 完成后显示结局画面并结束游戏。**v2.3**：`"ending1"`（结局 1 · 被合并的世界：11/1 父母好感不达标 → 报警 → 实验室关停 → 黑屏 → 2010-01-01 世界被镜界合并）/ `"ending2"`（结局 2 · 没有回来的人：两界完全断开、陆昭没有回来）/ `"ending3"`（结局 3 · 新的一天开始了：两界完全断开、陆昭被劝说回来）/ `"auto_ending"`（引擎按 flag 解析：`fin_bad_stopped` 或 `ending1_parents` → `ending1`；`fin_persuade_ok` → `ending3`；否则 `ending2`）。旧值 `"true_plus"` / `"true_dad"` / `"true_mom"` / `"bad_stopped"` / `"bad_reflection"` / `"auto_true"` 仅代码保留兼容，不再用于新流程 |

## 3. Trigger 字段

```json
{
  "id": "mom",
  "type": "npc",
  "anchor": "kitchen",
  "radius": 1.35,
  "npc": {"id": "su_qing", "model": "su_qing", "yaw": 270},
  "prompt": "ui.story.talk",
  "scene": "c2_01_02",
  "scene_variants": [{"cond": {"flag": "x"}, "scene": "c2_01_02b"}],
  "scenes_after": [],
  "effect": {},
  "hide_after": true,
  "cond": null,
  "auto": false,
  "required": true
}
```

- `type`: `"npc"`（在锚点放 NPC + 发光圈，走近触发）或 `"spot"`（只在锚点放发光圈/标记，走近触发；用于门、镜子、物品、地点）。
- `anchor` 或 `pos`：锚点名 / `[x,z]` 坐标。
- `radius`：触发半径（默认 npc 1.35 / spot 1.15）。
- `npc`：`id` 为角色 id（`data/characters.json`），`model` 可选（缺省按角色表模型）；`yaw` 朝向度（0=面向南 +Z，180=面向北）。
- `prompt`：悬浮提示 key/文本（缺省：npc 显示角色名；spot 显示 `ui.story.hotspot`）。
- `scene`：触发后播放的对白场景 id；可省略（纯走位）。
- `scene_variants`：`[{"cond": {...}, "scene": "..."}]`，按顺序取第一个满足 cond 的；都不满足则用 `scene`。
- `scenes_after`：该 trigger 场景播完后继续播的场景。
- `effect`：该 trigger 完成后应用的 effect。
- `hide_after`：默认 `true`（完成即移除圈/NPC/标记）。
- `cond`：不满足则此 trigger 不出现不计数。
- `auto`：`true` → 进入步骤播完 `scenes_before` 后自动触发（不用走）。
- `required`：默认 `true`；为 `false` 时是可选触发点（全部 required 完成即推进；可选点可顺路点）。
- 所有 required 且 cond 通过的 trigger 完成后：播 step `scenes_after` → 应用 step `effect` → 进入 next/下一步。

## 4. 条件 `cond` 与效果 `effect`

**cond**（所有地方通用）：
- `{"flag": "名字"}` 旗标为真；`{"not_flag": "名字"}` 为假
- `{"aff_gte": {"su_qing": 80}}` 好感 ≥；`{"aff_lt": {"lin_yue": 100}}` 好感 <；`{"aff_eq": {...}}`
- `{"heart_unlocked": "su_qing"}` / `{"not_heart_unlocked": "lin_yue"}`
- `{"has_item": "mirror_core"}`、`{"owns_weapon": "cracked_mirror"}`
- `{"all": [cond, ...]}`、`{"any": [cond, ...]}`、`{"not": cond}`

**effect**（`GameState.apply_effect`）：
- `"flag": "x"`、`"flags": ["a","b"]`
- `"parent_aff": {"lin_yue": 2, "su_qing": 2}`（父母日常，未解锁封顶 80）
- `"parent_aff_short": {"su_qing": 8}`（心结短版本，上限 89 / 林岳 99）
- `"set_affection": {"su_qing": 100}`、`"unlock_heart": ["su_qing"]`（置 100 + 置 `mom_heart_unlocked`）
- `"affection": {"gu_qinglan": 2, "xia_zhi": 2, "zhou_hang": 2, "shen_yan": 2}`
- `"stat": {"iq": 2, "eq": 1, "energy": -10}`
- `"items": {"charm": 1}`、`"weapons": ["cracked_mirror"]`、`"equip": "cracked_mirror"`、`"currency": 50`、`"mirror_floor": 10`

> **避免重复结算**：对白 JSON 的选项/台词行里已经写了的 effect，flow 不要再写一遍。flow 的 `effect` 只放“对白里没写但流程需要的”（如某步结束后置 flag、给道具、推进层数）。
> **分支**：复杂条件（心结、结局分支）用 **对白子场景 + `cond`** 或 **step/trigger 级 `cond` + `scene_variants`**；不要把条件写成剧情里没有的内容。
>
> **v2.3 结局相关 flag**（统一使用；对白行 `effect` 与 flow `effect` 均可置）：
> - `lu_zhao_joined`：2009-04-01 陆昭入队（`GameState.party_unlocked("lu_zhao")` 与 `party_available_ids()` 依赖它；4/1 前陆昭不进队伍、不出现在大厅）
> - `parents_support`：11/1 父母好感达标（`lin_yue >= 100 AND su_qing >= 100`）→ 父母支持；凌晨不再有躲父母潜行，改为父母给恢复道具（`high_heal`×2 + `bandage`×2，每日一次 flag `parent_gift_<date>`）
> - `fin_bad_stopped` / `ending1_parents`：11/1 父母好感不达标 → 结局 1
> - `fin_choose_reflection_bad`：11/6 第 200 层选“我确实累了” → 并入结局 1
> - `fin_persuade_ok` / `fin_persuade_fail`：11/7 说服成功（结局 3）/ 失败（结局 2）
> - `debug_auto_choice`：调试用字符串；自动游玩时 `DialogueUI.choose_first()` 优先选择 `id` 等于该值的选项（如 `--story-test=e2` 设 `"persuade_fail"`）

## 5. 地图与锚点表

### 5.1 现有地图（可直接用）
| map | 锚点（`anchor` 名） | 备注 |
|---|---|---|
| `home` | `default`/`bed_side`(2.55,-1.72)、`bed_wake`(2.5,-2.25)、`living`(-1.9,0.25)、`kitchen`(-0.8,-0.9)、`mirror`(-1.2,-3.0)、`exit`(0.95,-3.9)、`desk`(3.55,-2.3)、`center`(-1.5,0.5)、`balcony`(-3.25,4.2) | `map_props.mode`：`morning`/`evening`/`night`/`late_night`；`clear_npcs` 默认会清掉自动父母，自己放 NPC |
| `classroom` | `default`/`seat`(-2.85,-0.05)、`seat_sit`(-2.10,0.33)、`xia_zhi_seat`(-1.50,0.33)、`zhou_seat`(-1.50,1.23)、`front`(0,-2.51)、`door`(2.82,-3.3)、`back_door`(2.82,3.3)、`podium`(1.0,-3.3)、`center`(0,0.0)、`aisle_w`(-2.85,0.0)、`aisle_e`(2.85,0.5)、`window`(-2.85,0.0)（v1.9 标准教室模块：净 6.6×9.0m，门在 z=±3.3） | 建议 `map_props.phase:"explore"`（只有坐姿群演，自己放 NPC）、`"class"`（保留讲台上的陈立，`clear_npcs:false`）或 `"class_sit"`（3/2 早读前全员就座；主角用 `spawn:"seat_sit"` + `player_sitting:true`，夏栀 trigger 用 `anchor:"xia_zhi_seat"` + `npc.sitting:true`，`radius:1.4` 覆盖 0.6m 的邻座距离） |
| `classroom_clean` | 同 `classroom` | 空教室/晚自习 |
| `clubroom` | `default`(0,1.6)、`mirror`(0,-1.0)、`center`(0.3,0.3)、`desk`(2.2,0.8)、`window`(-2.6,0.0) | 社团教室 |
| `school_corridor` | `default`(0,4.0)、`center`(0,-1.5)、`listen`(0,-4.2)、`door`(0,-4.5)、`end`(0,-5.6) | 教学楼走廊 |
| `mirror_hall` | `default`(0,3.8)、`doctor`(0,-2.5)、`center`(0,0.8)、`girl_left`(-2.3,-0.4)、`girl_right`(2.3,-0.4)、`save`(3.6,2.2)、`shop`(4.2,0.9)、`exit`(0,4.2) | 镜中大厅；`clear_npcs:false` 可保留博士/学姐/研究员；西北角有「镜界阶梯」入口（`MirrorHallStage.TOWER_POS=(-5.35,0,-4.25)`，从家里镜子进入时 `_enter_hall_from_home()` 设 `_hall_tower_armed=true`，走近 → 第 1 层） |
| `school_ride` | `default`(0,0) | v1.2 上学路途过场（`SchoolRideStage`）：车在公路上行驶、树与虚线向后滚动；配 `lock_move:true` + `hide_player:true` + `linger:5.0` + `scenes_before:["c2_01_03b"]`，`title:["title.ride","TIME"]` |
| `mirror_floor1` | `default`/`spawn`(0,3.4)、`center`(0,0.0)、`south`(0,3.0)、`north`(0,-3.4)、`stairs`(0,-4.0)、`chest`(5.6,-3.4)、`return`(-6.2,3.4)、`east`(4.5,1.5)、`west`(-4.5,1.5) | 镜界任意层通用；`map_props.floor_label` 写层名；可加 `tint` |
| `lab_corridor` | `default`(0,-1.5)、`center`(0,-8.0)、`north`(0,-20.0)、`south`(0,0.0) | 通道很窄（x ±1.8），别把 NPC 放两侧 |
| `lab_room` | `default`(0,1.6)、`center`(0,0.0)、`mirror`(0,-2.2)、`west`(-3.6,-1.0)、`east`(3.6,-1.0) | 三号镜室 |
| `mirror_arena` | `default`/`spawn`(0,2.6)、`center`(0,0.0)、`west`(-3.8,1.0)、`east`(3.8,1.0)、`north`(0,-2.6) | 镜中世界战场（一般用 `mirror_floor1` 即可） |

### 5.2 新增剧情地图（`StoryLocationStage`，`scenes/maps/<key>.tscn`；锚点由 `story_location_stage.gd` 的 `ANCHORS` 提供，均含 `default` 与 `center`）
| map | 主题 | 额外锚点 |
|---|---|---|
| `car` | 临江街边 / 林岳的车旁 | `dad`、`door`、`curb` |
| `old_school` | 旧校舍（门口/走廊/旧教室/旧社团活动室+镜） | `gate`、`guard`、`corridor`、`classroom`、`clubroom`、`mirror`、`yard` |
| `old_school_basement` | 旧校舍地下（封死的门） | `door`、`wall`、`stairs` |
| `hospital` | 市医院（走廊/心理科诊室/病房） | `clinic`、`corridor`、`ward`、`desk` |
| `river_park` | 河滨公园/江堤 | `bench`、`river`、`stall`、`tree` |
| `graveyard` | 公墓 | `grave`、`car`、`steps` |
| `qingshi_du` | 青石渡老渡口 | `stone_table`、`river`、`banyan`、`steps` |
| `repair_shop` | 城东修车铺 | `shen`、`door`、`radio` |
| `auditorium` | 学校礼堂（舞台/后台/家长席/空位） | `stage`、`backstage`、`parent_seat`、`empty_seat`、`door` |
| `school_gate` | 临江二中校门口（警戒线/传达室） | `gate`、`line`、`guard`、`board` |
| `school_office` | 教导处办公室 + 走廊 | `dean`、`door`、`sofa` |
| `street_shop` | 街口小卖部 / 街边 | `wang`、`counter`、`shelf` |
| `mirror_lake` | 镜界第 200 层 · 镜湖（最终 Boss 场） | `north`、`south`、`east`、`west` |

> 地点映射建议：校门口/高考/校庆操场 → `school_gate`；礼堂/校庆演出/高一家长开放日/第198层舞台 → `auditorium`；办公室/教导处/陈立谈话 → `school_office`；小卖部/百货柜台/买花 → `street_shop`；医院门诊/病房 → `hospital`；公园/江堤/夏夜祭/端午河滨 → `river_park`；青石渡 → `qingshi_du`；修车铺 → `repair_shop`；旧校舍任何室内外 → `old_school`；旧校舍地下门 → `old_school_basement`；第 100/199 层七年前实验室 → `lab_corridor` / `lab_room` + `tint`；第 196 层镜中的家 → `home` + `tint`；第 197 层 → `old_school` + `tint`；第 200 层 → `mirror_lake`；11/8 医院 → `hospital`，旧校舍操场 → `old_school`，家 → `home`；11/9 校门口 → `school_gate`，教室 → `classroom`。（`graveyard` 地图定义保留，v2.3 清明剧情已改为新城市父子日常，不再使用。）

## 6. 示例（3 月 2 日 c2_01 的前几步）

```json
{
  "volume": 1,
  "days": [
    {
      "date": "2009-03-02",
      "id": "c2_01",
      "steps": [
        {
          "id": "c2_01_home",
          "map": "home",
          "map_props": {"mode": "morning"},
          "spawn": "mirror",
          "slot": "morning",
          "title": ["title.ch2", "TIME"],
          "scenes_before": ["c2_01_01", "c2_01_02"],
          "triggers": [
            {"id": "mom", "type": "npc", "anchor": "kitchen", "npc": {"id": "su_qing", "model": "su_qing", "yaw": 270},
             "scene": "c2_01_03"},
            {"id": "dad", "type": "npc", "anchor": "exit", "npc": {"id": "lin_yue", "model": "lin_yue", "yaw": 0},
             "scene": "c2_01_04", "required": false}
          ],
          "objective": "obj.story.talk",
          "objective_args": {"name": "妈妈"}
        },
        {
          "id": "c2_01_car",
          "map": "car",
          "spawn": "default",
          "slot": "morning",
          "triggers": [
            {"id": "car_dad", "type": "npc", "anchor": "dad", "auto": true, "npc": {"id": "lin_yue", "model": "lin_yue", "yaw": 0},
             "scene": "c2_01_05"}
          ]
        }
      ]
    }
  ]
}
```

## 7. 编写规则

1. **不要改剧情、不要新增剧情**：对白只引用 `data/dialogues/chapter_volN.json` 里已有的场景 id；如果原文某段没有被拆成合适的小场景（如第 20 层 Boss 战前/后、第 200 层选项前后），可以在自己卷的 JSON 里**按原文拆分/移动**（不得增删改台词），并同步更新报告。
2. 原文每个小节都要有落点：不能漏掉场景/选项/关键台词，顺序与原剧本一致。
3. 每个关键日至少有 1 个 step；同一场地的连续小节可以合并到一个 step（`scenes_before` 列表 + triggers）。
4. 需要玩家“走近才触发”的地方用 `triggers`（npc 或 spot）；纯过场用 `scenes_before`（没有 triggers）即可；**不要整日只有一个过场 step**——每个关键日至少安排 1–2 处真正可走的 trigger（与场景内对话/地点一致）。
5. Boss 战：`c3_04` 第 20 层 `kind:"battle"` + `battle.boss="shard_guardian"` + `teammates:["gu_qinglan"]`；`fin_07` 第 200 层 `kind:"battle"` + `battle.boss="reflection_linzhou"` + `teammates:["gu_qinglan","xia_zhi"]`。战前对话放 `scenes_before`（或前一步），战后 `battle.post_scenes`。
6. `fin_07`（v2.3）：选项 1「……我确实累了。」的选项 effect 置 `fin_choose_reflection_bad`；flow 在该步之后用 `cond` 分流：
   - `cond:{"flag":"fin_choose_reflection_bad"}` → 播 `fin_10_01` + `ending:"ending1"`（并入结局 1：倒影取代、门没关成、世界被镜界合并）；
   - `cond:{"not_flag":"fin_choose_reflection_bad"}` → Boss 战 `reflection_linzhou` → `post_scenes:["fin_07_01c"]` → 11/7。
7. `fin_01`（v2.3 两分支）：`all(aff_gte lin_yue 100, aff_gte su_qing 100)` → `fin_01_03`（父母支持，行 effect 置 `parents_support` + `items: high_heal×2, bandage×2`）→ `fin_03_basement`；否则 → `fin_01_04` + `fin_02_bad`（`black_text` 关停黑屏 → `fin_02_01` 2010-01-01 合并 → effect `fin_bad_stopped`/`ending1_parents` → `ending:"ending1"`）。11/7 `fin_08_01` 二选一：`id:"persuade_ok"`（`prefer:true`，`fin_persuade_ok`）→ `fin_08_ok`/`fin_08_02`；`id:"persuade_fail"`（`fin_persuade_fail`）→ `fin_08_fail`/`fin_08_03`。
8. `fin_09` / 11/9 最后一步：v2.3 使用 `ending: "auto_ending"`（引擎按 flag 判结局 1 / 2 / 3：`fin_bad_stopped`/`ending1_parents` → ending1；`fin_persuade_ok` → ending3；否则 ending2）；旧流程的 `auto_true` 仍兼容。
9. `4/19`：用 `kind:"exam"`；`3/6` 摸底考是普通剧情场景（没有可作答试卷数据），不要写 exam。
10. 所有对白场景 id 必须真实存在于 `chapter_volN.json`，且同一日/跨日的 `cond` 覆盖所有分支（没有遗漏的路径）。完成后用 python 自检：所有 `scene`/`scenes_before`/`scenes_after`/`scene_variants[].scene` 都在 JSON 中；每个关键日期都有 day；step id 唯一。
11. **v2.3 新增关键日 4/1（`2009-04-01`，id `c2_04a`）** 已登记在 `data/calendar/2009_events.json` 的 `key_days`；`GameState._prep_story_state()` 对 `>= 2009-04-01` 的日期会预置 `lu_zhao_joined`（仅用于调试直达/自动回归起点；正常 4/1 当天由 flow `effect` 置 flag）。
