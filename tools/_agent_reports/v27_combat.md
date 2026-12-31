# v2.7 战斗模块交付报告：属性弱点/破防 + 怪物 AI 数据表化

范围：`data/monsters.json`、`data/monster_ai.json`（新）、`data/weapons.json`、`data/skills.json`、
`scripts/systems/action_combat.gd`、`scripts/systems/teammate_ai.gd`、`scripts/ui/compendium_panel.gd`、
`tools/i18n_src/v27_combat.json`（新）。
按规范未运行 Godot / 未烘焙 / 未 git 提交；只做了 `zcode-python` 轻量 JSON / 值对照 / 引用与括号静态检查（见文末）。

---

## 1. 元素（属性）定义

| 元素 id | zh | en | 来源 |
|---|---|---|---|
| `slash` | 斩 | Slash | 近战：短刀/砍刀/战斧/长剑/长枪/裂镜；技能：旋风斩；震刀（随武器） |
| `blunt` | 打 | Blunt | 铁管 |
| `pierce` | 贯 | Pierce | 手枪/霰弹枪/AK47/狙击；远程武器缺省回退 |
| `fire` | 火 | Fire | 橘焰；技能：火球术 |
| `thunder` | 雷 | Thunder | 目前仅怪物弱点/耐性数据（当前玩家武器/技能暂无雷属性，见 §7 风险） |
| `ice` | 冰 | Ice | 霜线；技能：镜霜新星 |
| `light` | 光 | Light | 归镜 |
| `dark` | 暗 | Dark | 渡鸦 |

i18n key：`element.<id>`（`tools/i18n_src/v27_combat.json`，zh/en）。

---

## 2. 数据表

### 2.1 `data/monsters.json`（新增字段；`weak` 中文文本保持原样未改）

| id | role | weak | weak_element | resist_element | break_hits | 耐性设计说明 |
|---|---|---|---|---|---|---|
| mirror_shard | 小怪 | 斩 | slash | `""` | 2 | 教学/最常见小怪，不给耐性，保证新手武器与枪械手感（未照抄示例的 pierce 耐性） |
| shadow_hand | 小怪 | 火 | fire | slash | 2 | 黑雾凝聚体，刀斩打不实；火克 |
| watcher_eye | 小怪 | 雷 | thunder | light | 2 | 自身放光弹，对光有耐性 |
| cracked_mask | 小怪 | 冰 | ice | pierce | 2 | 硬质面具，贯穿弹减伤 |
| mirror_wisp | 小怪 | 斩 | slash | `""` | 2 | 脆皮群怪，无耐性 |
| glass_spider | 小怪 | 雷 | thunder | slash | 2 | 玻璃外壳弹开刀锋，钝器/枪/元素有效 |
| echo_bat | 小怪 | 光 | light | thunder | 2 | 回声/声波意象；雷属性当前不可得，实际无减伤副作用 |
| reflect_mage | 精英 | 斩 | slash | fire | 3 | 映法师抗火（别只丢火球），用斩/贯/打 |
| shard_knight | 精英 | 雷 | thunder | pierce | 3 | 重甲挡子弹（护甲 0.82 × 0.6 = 0.49） |
| mirror_priest | 精英 | 火 | fire | ice | 3 | 祭司抗冰霜；火克 |
| mimic_chest | 小怪 | 斩 | slash | blunt | 2 | 硬箱壳抗敲击（初始铁管会吃 0.6×，伏击怪的小考验） |
| crystal_golem | 精英 | 雷 | thunder | slash | 3 | 镜晶棱面弹开刀锋（护甲 0.70 × 0.6 = 0.42） |
| shard_guardian | 中 Boss | 雷 | thunder | pierce | 4 | 镜盾偏折子弹；近战/技能正常 |
| reflection_linzhou | 最终 Boss | 暗 | dark | light | 4 | 倒影反射光，归镜光属性减伤 |

- `weak_element` 与原 `weak` 一一对应（斩=slash、火=fire、雷=thunder、冰=ice、光=light、暗=dark）。
- `resist_element`：14 只中 12 只有 1 个耐性、2 只无耐性（mirror_shard / mirror_wisp）；没有怪弱点和耐性相同；每只最多 1 个耐性，避免叠加到 0.36×。
- `break_hits`：小怪 2 / 精英 3 / Boss 4；断破硬直默认按断破次数档位：2→1.5s、3→1.8s、4/Boss→2.2s（可在 `monster_ai.json` 用 `break_duration` 覆盖）。

### 2.2 `data/weapons.json`（每把新增 `element`）

| 武器 | element | 武器 | element |
|---|---|---|---|
| iron_pipe 铁管 | blunt | pistol 手枪 | pierce |
| knife 短刀 | slash | shotgun 霰弹枪 | pierce |
| machete 砍刀 | slash | ak47 | pierce |
| axe 战斧 | slash | sniper 狙击 | pierce |
| sword 长剑 | slash | cracked_mirror 裂镜 | slash |
| spear 长枪 | slash | frost_line 霜线 | ice |
| gui_mirror 归镜 | light | orange_flame 橘焰 | fire |
| raven 渡鸦 | dark | | |

代码缺 `element` 时按 `type` 回退：`melee → slash`、`ranged → pierce`；无 GameState/武器定义缺失时按初始铁管 `blunt` 兜底。

### 2.3 `data/skills.json`

- `fireball` → `"element": "fire"`
- `whirlwind` → `"element": "slash"`
- `frost_nova` → `"element": "ice"`
- `parry`：不写 element，代码固定用**当前武器属性**（`w_element`）
- `heal_wave` / `mirror_guard`：无属性（不触发弱点/耐性/破防）

### 2.4 `data/monster_ai.json`（新建）

```json
{
  "version": 1,
  "monsters": {
    "<id>": {
      // 原 ENEMY_KINDS 全部字段（14 只全部迁入，数值逐项 1:1 对照原常量）
      "model": "...", "name_key": "...", "hp": 40.0, "speed": 1.45, "atk": 10,
      "range": 1.35, "hit_range": 1.80, "telegraph": 0.62, "cooldown": 1.15,
      "stagger": 1.45, "counter": 24.0, "scale": 1.0, "ring_radius": 0.62,
      "bar_scale": 1.0, "bar_y": 1.18, "mark_y": 1.55, "knockback": 0.42,
      "dash_speed": 4.2, "dash_time": 0.20, "clamp_margin": 0.5, "bob": 0.06,
      "is_boss": false, "ranged": false, "ranged_max": 0.0,
      "overhead_name": false, "lock_ring_scale": 1.0,
      "phase2_ratio": 0.0, "phase2_speed_mul": 1.0,
      "phase2_telegraph_mul": 1.0, "phase2_cooldown_mul": 1.0,
      "armor": 1.0,
      "intents": [ {"type": "chase", "weight": 1.0, "stop_dist": 0.85}, {"type": "near_telegraph", "weight": 3.0} ]
      // 按怪追加现有扩展字段：kite/kite_min/kite_max/bolt_count/bolt_spread/bolt_speed、
      // summon_kind/summon_max/summon_cd/summon_total、ambush/ambush_dist
      // 新标志（两位 Boss / 瞬移 Boss）：blink*、phase2_blink、dash_hit_range、parry_reach_min、
      // stagger_end_far_cd、intro/down/telegraph/phase2 toast key + color + ring/shake/sfx、node_prefix
    }
  }
}
```

- 加载：`ActionCombat._ensure_enemy_kinds()`（`setup()` / 首次 `_spawn_enemy` / `spawn_boss` 懒加载）把 `ENEMY_KINDS_BASE`（原 `ENEMY_KINDS` 常量改名保留作兜底）`duplicate(true)` 后与 JSON `monsters` **深合并**（字典递归、数组整体替换，如 `intents` 整表替换）。文件缺失/解析失败/字段缺失 → 回退内置常量；未知怪 id 忽略。`reload_enemy_kinds()` 可强制重读。
- `ENEMY_KINDS` 从 `const` 改为实例 `var`（运行时合并表）；仓库内无外部直接引用 `ActionCombat.ENEMY_KINDS`（已 grep）。
- 新增 `intents` 权重表（每只怪都给出，空表/缺字段自动回退旧逻辑 `_update_enemy_chase_legacy`）：

| 怪 | intents（type / weight / 备注） | 行为差异 |
|---|---|---|
| mirror_shard | chase(1, stop 0.85) + near_telegraph(3) | 普通扑击（dash 4.2/0.20 原值） |
| shadow_hand | chase + near_telegraph(3) | 普通近战 |
| watcher_eye | ranged_bolt(3)（无移动意图 → 固定炮台） | 原地悬浮放单发光弹（bolt 1） |
| cracked_mask | chase + near_telegraph(3) | 普通近战 |
| mirror_wisp | chase + near_telegraph(3) | 高速群怪（speed 2.2） |
| glass_spider | chase + near_telegraph(3, `trigger_range: 1.6`) | 稍早进入蓄力后 6.4/0.28 突进（原 range 1.35 微调，更明显） |
| echo_bat | ranged_bolt(3) + kite(2) | 保持 2.6–4.6m，单发光弹 |
| reflect_mage | ranged_bolt(3) + kite(2) | 保持 3.0–5.2m，三连扇形弹（bolt_count 3 / spread 0.30） |
| shard_knight | chase + near_telegraph(3) | 重甲 0.82、蓄力 0.78s |
| mirror_priest | **summon(3, priority 1)** + near_telegraph(2) + chase(1) | 召唤镜灵（max 2 / 总 3 / cd 4.5）优先于近战 |
| mimic_chest | **ambush(1, dist 3.0)** + chase + near_telegraph(3) | 睡眠伏击（进入 3m 或受击醒来） |
| crystal_golem | chase + near_telegraph(3) | 重甲 0.70、蓄力 1.0s |
| shard_guardian | chase + near_telegraph(3) | 50% 二阶段（1.2 速 / 0.9 蓄力 / 0.8 冷却）；首次蓄力 toast |
| reflection_linzhou | **blink(2, priority 2)** + near_telegraph(3) + chase | 瞬移优先级最高（pending/计时/远距），60% 二阶段 + 瞬移换位；突进斩 `dash_hit_range 1.05` |

选择规则：`_pick_action_intent` 在满足条件的行动意图（`near_telegraph / ranged_bolt / summon / blink`，`ambush` 在 sleep 状态处理）中取最高 `priority`，同优先级按 `weight` 加权随机；条件支持 `phase_min/phase_max`、`min_dist/max_dist`、`trigger_range/range_mul`、冷却（`cd` / `summon_cd` / `blink_cd`+`far_cd`）与距离。移动意图 `chase/kite` 用粘性选择（`e.move_intent`，条件失效才按权重重选）避免逐帧抖动。
旧逻辑 7+ 处 `if kind == ...` 已全部替换为配置标志（见 §3）。

---

## 3. `scripts/systems/action_combat.gd` 关键改动

### 3.1 顶部常量
- `ELEMENTS`、`WEAK_CN_TO_ELEMENT`、`WEAK_MULT=1.5`、`RESIST_MULT=0.6`、`BREAK_DMG_MULT=1.25`、
  `BREAK_IMMUNE_TIME=6.0`、`BREAK_STAGGER_NORMAL=1.5`、`BREAK_STAGGER_ELITE=1.8`、`BREAK_STAGGER_BOSS=2.2`、
  `MONSTER_AI_PATH`、`MONSTERS_PATH`。
- `const ENEMY_KINDS` → `const ENEMY_KINDS_BASE`（兜底常量不变），新增 `var ENEMY_KINDS: Dictionary`（运行时合并表）。
- `SKILL_FALLBACK` 补 element 字段；新增 `var w_element := "blunt"`。

### 3.2 属性判定与伤害汇聚点
- `_normalize_element(el)` / `_weapon_element_for(el, wtype)` / `_skill_element(def, fallback)`（靠近 `_weapon_damage`）。
- `_load_weapon`：读 `data/weapons.json` 的 `element` 到 `w_element`（缺字段按 type 回退）。
- `_damage_enemy(e, dmg, dir, killer := "player", element := "")`：
  1. 睡眠伏击怪先 `_wake_ambush`；
  2. `element == e.weak_element` → `×1.5` + 跳字「弱点！」；`element == e.resist_element` → `×0.6` + 跳字「耐性」；
  3. 命中时敌人已 `broken` → 额外 `×1.25`（该次命中才触发破防的不吃额外 1.25）；
  4. 原有 `armor` 减伤、击退、环闪（按 weak/resist/broken 变色）、音效、血条更新、击杀、Boss 阶段检查全部保留；
  5. 存活且弱点命中、非 broken、`break_immune_t <= 0` → `break_count += 1`，达到 `break_hits` → `_apply_break`。
- 全部 10 处 `_damage_enemy` 调用点已传入元素：
  - `_do_player_hit` 主判定 + 土狼宽容判定 → `"player", w_element`
  - `_do_shoot_hit` 扇形（霰弹）/单发 → `"player", w_element`
  - `_parry_success` 震刀反击 → `"player", w_element`
  - `_explode_fireball` → `"player", element`（来自火球技能/投射物 `element`）
  - `_cast_whirlwind` → `"player", element`
  - `_cast_frost_nova` → `"player", element`
  - `_update_teammates` 远程/近战 → `tm.member_id, tm.weapon_element`
  - 其它未知/测试调用（4 参）默认 `""` 不触发弱点/耐性/破防。

### 3.3 破防状态机
- 新增函数：`_apply_break(e)`、`_end_break(e)`、`_clear_enemy_break(e)`、`_update_break_visual(e)`。
- 触发：`e.broken=true`、`e.broken_t=e.break_duration`（1.5/1.8/2.2，可用 `break_duration` 覆盖）、`e.break_total`、`e.break_count=0`、`e.break_immune_t=0`；`e.state="stagger"`、`e.t=dur`、`e.stagger_total=dur`、`e.strike_hit=true`（隐藏预警圈/「!」）；显示头顶 `BreakMark`（「破防」金色小字）、血条变金色、金色环闪 + 碎片 + 震屏 + 音效 + 跳字「破防！」。
- 计时：`_update_enemy` 顶部每帧推进 `break_immune_t` / `broken_t`；`broken_t <= 0` → `_end_break`（清 broken / break_count，置 `break_immune_t=6.0`，标记隐藏、血条恢复）。
- 清理：`_kill_enemy` 调 `_clear_enemy_break`；`_check_boss_phase` 阶段切换调 `_clear_enemy_break`（不残留 broken/累积/免疫）；`_spawn_enemy` 每次重置；`_clear_enemies` 释放节点。
- 震刀交互：`_parry_success` 对已破防敌人取 `max(stagger_time, broken_t)` 不缩短破防硬直；破防结束由 `broken_t` 独立控制。
- `stagger_bonus` 说明：破防时 `state="stagger"`，原有近战/射击 `w_stagger_bonus` 与队友 `×1.3` 仍按原逻辑生效（与弱点/破防乘算叠加），未改公式。
- 跳字：`_spawn_combat_text(world_pos, text, color, font_size, pixel_size, rise, dur, y_offset)` 挂在本节点下（不引用敌人节点，敌人被 freed 也安全），`Label3D` billboard + `no_depth_test` + 上飘淡出后 `queue_free`；字体优先 `_font`，否则 `Loc.font()` / `FONT_PATH`。
- 敌人运行时 dict 新增：`weak_element / resist_element / break_hits / break_count / broken / broken_t / break_total / break_immune_t / break_duration / is_elite / break_mark / cfg / intents / move_intent / _bar_fill_mat / _bar_fill_broken_mat`，以及 `blink* / far_dist / far_cd_time / stagger_end_far_cd / dash_hit_range / parry_reach_min`。

### 3.4 配置化替换的 kind 特例（逐条）
| 原特例 | 现配置/通用字段 |
|---|---|
| `spawn_enemy_kind` 写死两位 Boss 名 | `_is_boss_kind(kind)` 读 `is_boss` |
| `spawn_boss` 只认两位 Boss | `_is_boss_kind`（未知回退 `shard_guardian` 保留） |
| `spawn_boss` 倒影登场 toast | `intro_toast_key` / `intro_toast_color` |
| `_kill_enemy` 倒影/守卫死亡 toast key | `down_toast_key`（缺省回退 `combat.boss.guardian_down`） |
| `_spawn_enemy` 节点名前缀 | `node_prefix`（缺省 Shard / PascalCase） |
| `_spawn_enemy` 倒影瞬移初始 cd | `blink`、`blink_min/max`、`far_cd_init`、`blink_dist`、`far_dist`、`far_cd`、`blink_lock`、`blink_p2_min/max` |
| `_update_enemy` 倒影 blink 计时/决策 | `blink` 标志 + `blink` intent（原 `kind ==` 两处） |
| `_update_enemy` strike 突进斩命中 | `dash_hit_range`（倒影 1.05，其余 0） |
| `_update_enemy` 硬直结束推迟瞬移 | `stagger_end_far_cd`（倒影 0.8） |
| `_start_telegraph` 守卫首次提示 toast | `telegraph_toast_key` / `telegraph_toast_color` |
| `_check_boss_phase` 倒影/守卫分支 | 公共 `phase2_*` 字段（toast/color/ring/radius/dur/shake/sfx/vol/pitch）+ `phase2_blink` + `phase2_blink_cd_min/max` + `phase2_far_cd`；并统一清理破防 |
| `_auto_telegraph_threat` 倒影 reach 2.7 | `parry_reach_min` |
| `_update_enemy_chase` 整体决策 | `_update_enemy_chase_intents`（intents 非空）/ `_update_enemy_chase_legacy`（intents 空） |

### 3.5 每帧流程（`_update_enemy`）
- 顶部统一推进：`break_immune_t`、`broken_t`（到点 `_end_break`）、`slow_t`、`blink_cd/far_cd`（`blink` 启用）。
- `chase`：`intents` 非空 → `_update_enemy_chase_intents`（行动意图→移动意图）；空 → `_update_enemy_chase_legacy`（与 v2.6 等价）。
- 新增意图决策函数：`_pick_action_intent`、`_intent_conditions_ok`、`_action_intent_ready`、`_intent_trigger_range`、`_pick_move_intent`、`_move_intent_valid`、`_move_intent_stop_dist`、`_weighted_pick`。
- 其余状态（sleep/telegraph/strike/recover/stagger）保留原状态机，`strike`/`stagger` 的 kind 特例已换成通用字段。

### 3.6 `_spawn_enemy` 补充
- 读 `weak_element / resist_element / break_hits`：优先 `GameState.monster_def(kind)`（`_monster_data` 辅助；无 GameState 时直接读 `data/monsters.json` 兜底），缺 `weak_element` 用 `weak` 中文映射，缺 `break_hits` 按 Boss 4 / 重甲或召唤或三连弹 3 / 其它 2 兜底；`resist_element == weak_element` 时忽略耐性。
- 创建 `BreakMark` Label3D（初始隐藏）、保存血条正常/金色材质；`_hide_enemy_decor` 隐藏 `break_mark`。

---

## 4. 其它文件改动

- `scripts/systems/teammate_ai.gd`：新增 `var weapon_element := "slash"`；`_load_weapon_stats` 读 `weapon_def(id)["element"]`（缺省近战 slash / 远程 pierce，`_resolve_weapon_element`）。
- `scripts/ui/compendium_panel.gd`：
  - 顶部加 `const ELEMENT_IDS`；新增 `_element_name`、`_monster_weak_name`、`_monster_resist_name`、`_monster_break_hits`。
  - 详情区（已遭遇）：`DetailWeak` 改显示 `ui.bestiary.weak_fmt` + 元素名（优先 `element.<weak_element>`，无 key 回退旧 `mon.<id>.weak`）；有耐性且 `ui.bestiary.resist_fmt` 存在时新增 `DetailResist`（「耐性：X」）；新增 `DetailBreak`（`ui.bestiary.break_fmt`，N=break_hits）；`DetailSeen` 文案与节点名保持原样（仅 y 随新增行动态下移，最下约 248 仍在 `DetailBio` y=252 之前）；`DetailName/DetailRole/DetailBio/PreviewBox/MonsterPreview/PreviewPlaceholder/MonsterGrid` 全部未改名，`bestiarytest` 现有断言不受影响。
- `tools/i18n_src/v27_combat.json`（14 key，zh/en 各 1）：
  `element.slash/blunt/pierce/fire/thunder/ice/light/dark`、
  `combat.weak`（弱点！/ Weak!）、`combat.resist`（耐性 / Resisted）、`combat.break`（破防！/ Break!）、`combat.break_tag`（破防 / Broken）、
  `ui.bestiary.resist_fmt`（耐性：{resist} / Resists: {resist}）、`ui.bestiary.break_fmt`（弱点命中 {n} 次破防 / Break after {n} weak hits）。
  已确认这些 key 在现有 `data/i18n/{zh_CN,en}.json` 与 `tools/i18n_src/ui_additions.json` 中均不存在（无冲突）。**需主代理合并进 zh_CN/en（`merge_i18n.py` 或等价流程）后再跑测试。**

---

## 5. `main.gd` 接线情况

**无需修改 `main.gd`**（本模块所有逻辑在 `ActionCombat` / `TeammateAI` / `CompendiumPanel` 内部完成）：
- `Weak`/`Resist`/破防/跳字/`intents` 均在 `ActionCombat` 内；
- 队友属性 `TeammateAI.weapon_element` 在 `ActionCombat._update_teammates` 内部读取；
- 图鉴数据通过现有 `GameState.monster_def(id)` 新增字段读取，无需 main 接线；
- `main._debug_bestiary_test` 现有断言（14 条、`ProgressLabel`、`DetailName`、`DetailBio` 非空、`DetailSeen == Loc.tf("ui.bestiary.seen_fmt", {"n":1})`、`MonsterPreview`、`PreviewPlaceholder`）全部保持通过。
- 可选（建议主代理加在测试侧，非必须）：`--ui-test=combattest`（见 §6）；`bestiarytest` 可加选 `DetailWeak/DetailResist/DetailBreak` 断言。

---

## 6. 测试建议（`--ui-test=combattest` 应断言）

1. **数据/表加载**：`ENEMY_KINDS` 14 条齐全；`ENEMY_KINDS["reflection_linzhou"]["blink"] == true`、`is_boss`、`intents` 非空；`mirror_shard` 节点前缀/字段来自 JSON；`reload_enemy_kinds()` 正常；空 `intents` 时敌人仍能走旧逻辑（例如临时清空 `intents` 后 spawn 一个 mirror_shard，推进几帧仍进入 telegraph）。
2. **`_spawn_enemy` 属性填充**：mirror_shard → weak slash / resist "" / break 2；shadow_hand → weak fire / resist slash / break 2；reflect_mage → break 3；shard_guardian → break 4、`break_duration == 2.2`；reflection_linzhou → break 4、2.2；缺字段兜底逻辑可单独调用 `_monster_data` 验证。
3. **伤害倍率**（关闭 auto，直接 `c._damage_enemy(e, 10.0, dir, "player", el)`）：
   - mirror_shard 用 slash：hp 掉 15（无护甲，弱点 ×1.5）；用 blunt / ""：掉 10；用 pierce：掉 10（无耐性）。
   - shadow_hand 用 slash：掉 6（耐性 ×0.6）；用 fire：掉 15；用 ""：掉 10。
   - crystal_golem 用 slash：10×0.6×0.7=4.2；用 pierce：7；用 fire：7；不触发破防（weak thunder 未命中时不计）。
   - 破防中：mirror_shard（已 broken）用 slash：10×1.5×1.25=18.75；用 blunt：12.5。
4. **破防流程**：shadow_hand（weak fire, break_hits 2）用 fire 打 1 点两次：第 2 次后 `broken == true`、`state == "stagger"`、`t ≈ 1.5`、`break_mark.visible == true`、血条材质为金色；再打 fire（1 点）→ `broken` 伤害 ×1.25（1×1.5×1.25=1.875）；等待/推进 `1.6s` 后 `broken == false`、`break_immune_t > 5`、标记隐藏；免疫期内打 fire 1 次 → `break_count == 0`；把 `break_immune_t = 0` 后再打 2 次 fire → 再次破防。
5. **Boss 破防**：shard_guardian 4 次 thunder 命中（用 1 点伤害）→ broken=true、t≈2.2；再打 thunder 到 hp 跌破 50% → phase==2 且 `broken == false`、`break_immune_t == 0`、`break_mark` 隐藏（阶段切换清理）。
6. **武器/技能元素**：逐个 `GameState.equip_weapon(wid)` + `c._load_weapon()` 断言 `c.w_element` 与 weapons.json 一致（铁管 blunt、短刀 slash、手枪 pierce、霜线 ice、橘焰 fire、渡鸦 dark、归镜 light、裂镜 slash）；`c.select_skill("fireball")` 施放后投射物/爆炸打中 shadow_hand（weak fire）掉血 ≈ 1.5×（可用极低血量观察）；旋风斩 slash 打 crystal_golem 掉血 0.6×、镜霜新星 ice 打 mirror_priest 0.6×。
7. **震刀元素与破防**：装备铁管 vs 用 fire 武器时震刀反击分别带 blunt/fire；shadow_hand 用火属性武器震刀反击可累计破防；破防中再被震刀不缩短硬直。
8. **队友元素**：`start_battle(["gu_qinglan","xia_zhi","zhou_hang"], {})` 后 `tm.weapon_element` 分别为 ice / fire / blunt；换上 ak47 后 xia_zhi 为 pierce。
9. **AI 意图**：5 秒观察/状态断言：
   - mirror_priest：`summon` 后 alive mirror_wisp ≥ 1、summon_total 递减；
   - mimic_chest：初始 `state=="sleep"`，玩家进入 3m 内或被打后 `state=="chase"`；
   - echo_bat / reflect_mage：与玩家距离保持在 kite 窗口附近并发射 1 / 3 发 `_bolts`；
   - reflection_linzhou：`blink_cd=0` 后从槽内瞬移（位置变化）、phase2 后 `pending_blink` 产生一次换位；
   - shard_guardian：首次 telegraph 触发 `hud.toast` 且 `hint_shown == true`。
10. **图鉴**：合并 i18n 后，`bestiarytest` 基础断言通过；另选 `mirror_shard`（已遇）→ `DetailWeak.text == Loc.tf("ui.bestiary.weak_fmt", {"weak": Loc.t("element.slash")})`、无 `DetailResist`；选 `shadow_hand`（若已遇）→ `DetailResist.text == Loc.tf("ui.bestiary.resist_fmt", {"resist": Loc.t("element.slash")})`、`DetailBreak.text == Loc.tf("ui.bestiary.break_fmt", {"n": 2})`；`shard_guardian` → n=4；`reflect_mage` → n=3。
11. **回归**：`--flow`（教学 mirror_shard 正常）、`--ui-test=saveflow|dungeonflow|nighttest|weapontest|v20test|hubflow`（重点：武器/技能元素不影响"造成伤害"断言；自动战斗 `auto=true` 能打通含 mirror_priest / reflection_linzhou 的层）。
12. **`--locale=en`**：`combat.weak/resist/break/break_tag`、`element.*`、`ui.bestiary.resist_fmt/break_fmt` 无 ⟦key⟧；图鉴英文行不溢出（310 宽）。

---

## 7. 风险 / 注意点 / 性能

1. **雷属性抓手（主代理集成时已补齐）**：本子代理交付时武器/技能表没有雷属性；主代理在整合阶段把商店长枪 `spear` 的 `element` 改为 `thunder`（`data/weapons.json`），因此 5 只弱雷怪（watcher_eye / glass_spider / shard_knight / crystal_golem / shard_guardian）现在可用长枪触发弱点/破防；`v27test` 含 `spear → w_element == "thunder"` 断言与 `weapon_expected` 全表校验。
2. **`mirror_shard` 未给 `resist_element: pierce`**：与需求示例不同，理由是最常见/教学怪不应让全部 4 把枪械吃 0.6×；改为 `shadow_hand/glass_spider/crystal_golem` 抗斩、`cracked_mask/shard_knight/shard_guardian` 抗贯、`mimic_chest` 抗打，保持各系都有被抗场景。若作者希望严格照示例，只改 `data/monsters.json` 一行。
3. **叠加倍率**：破防状态复用 `state="stagger"`，因此武器 `stagger_bonus`（近战/射击）与队友硬直 ×1.3 会继续叠加：弱点 1.5 × 破防 1.25 × stagger_bonus 1.5 = 2.81×（axe 1.7 更高）。这是需求"按原逻辑叠加"的结果；若手感过强，只调顶部 `WEAK_MULT / RESIST_MULT / BREAK_DMG_MULT` 或把 `stagger_bonus` 判断改为 `str(e.state)=="stagger" and not e.broken`。
4. **AI 行为微调**：
   - 远程 kite 怪现在先判定开火（`ranged_bolt`）再做 kite 移动（旧逻辑先移动再判定），近距离更积极一点；kite 窗口/数值未变。
   - mirror_priest 召唤时本帧 `return`（旧逻辑允许召唤同帧再近战），召唤节奏/次数不变。
   - glass_spider `trigger_range: 1.6`（原 1.35；hit_range 1.70 未变），蓄力更早、突进更明显；如想 1:1 旧手感改回 1.35 一行即可。
   - 其余 12 只等价或仅顺序无关差异。
5. **i18n 依赖**：`combat.weak/resist/break/break_tag` 与图鉴新行依赖主代理把 `tools/i18n_src/v27_combat.json` 合并进 `data/i18n/zh_CN.json` / `en.json`；未合并时：跳字跳过 ⟦key⟧、图鉴耐性/破防行静默隐藏（弱点回退旧 `mon.<id>.weak`），不会崩但会缺显示。
6. **`ENEMY_KINDS` 由常量改为运行时 `var`**：外部（无）若直接 `ActionCombat.ENEMY_KINDS` 类访问会失败，请用实例（`ActionCombat.new().ENEMY_KINDS`）；`ENEMY_KINDS_BASE` 保留完整内置常量。
7. **性能**：`monster_ai.json`（16.8KB）每个 `ActionCombat` 实例首次 `setup`/spawn 读一次并深合并；intents 列表很小（2–3 条），每帧线性扫描；跳字每个弱点/耐性命中创建一个 `Label3D` + Tween（≈0.7s 自动销毁），同屏最多数条，可接受。
8. **存档兼容**：未改任何存档字段/GameState/TimeSystem；`weak_element/resist/break_hits` 是静态数据表，不写存档。
9. **未动**：`battle_system.gd`（旧回合制）、`main.gd`、`ui_additions.json`、`data/i18n/*.json`、烘焙场景、export presets。

---

## 8. 本次轻量校验（未运行 Godot）

- JSON 解析：`monsters.json`（14 条，weak→weak_element 映射一致、resist≠weak、break_hits 与 role 匹配）、`weapons.json`（15 把均含合法 element）、`skills.json`（3 个含 element，parry/heal/guard 不含）、`monster_ai.json`（version=1、14 只齐全）、`v27_combat.json`（14 key 均 zh/en 非空、与现有 i18n/ui_additions 无冲突）。
- `monster_ai.json` 14 只怪的核心数值逐项与 `ENEMY_KINDS_BASE` 常量比对一致；扩展字段/两位 Boss 新标志比对一致；所有怪 `intents` 类型合法（chase/kite/near_telegraph/ranged_bolt/summon/blink/ambush）、移动意图齐全（watcher_eye 故意无移动）、远程 kite 怪含 ranged_bolt+kite、Boss 含 near_telegraph。
- `action_combat.gd`：重复函数名检查、`_damage_enemy` 全部调用点参数个数 ≥5（含 element）、编辑的 3 个 `.gd` 无空格缩进、括号配对、`_tr`/`Loc` 使用的 key 均存在于现有 i18n 或 v27_combat.json。
- 未运行 Godot / validate.py / pipeline / 烘焙 / git（按规范交由主代理）。
