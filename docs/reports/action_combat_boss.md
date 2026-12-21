# ActionCombat Boss / 精英扩展报告

> 时间：2026-12-21 ｜ 范围：只修改 `scripts/systems/action_combat.gd`，新增本报告；未改 `action_hud.gd`、`teammate_ai.gd`、`data/`、`scenes/` 等其它文件。
> 背景：为五卷主线提供第 20 层中 Boss **碎镜守卫**（`shard_guardian`）与第 200 层最终 Boss **倒影·林昼**（`reflection_linzhou`），并补上第 10 层可用的精英小怪生成接口。

## 1. 改动概览

- `ActionCombat` 顶部新增 Boss / 精英数值常量与 `ENEMY_KINDS` 配置表（模型、名字 key、HP、速度、攻击、预警时间、硬直、弹反反击伤害、体型、血条、击退、阶段阈值等）。
- 敌人字典扩展为通用结构：`kind`、`name_key`、`is_boss`、各数值字段、`phase` / `phase2_done`、`blink_*` 等；原有镜屑路径的数值与手感保持不变（HP 40 / 速度 1.45 / 预警 0.62s / 攻击 10 / 硬直 1.45s / 反击 24）。
- 新增 `spawn_boss` / `spawn_enemy_kind` / `restart_battle` / `restart_boss`；重写 `_update_enemy` 为按配置驱动，加入 Boss 二阶段、反射瞬移、窥眼光弹；改进 `_auto_step` 使自动游玩会看预警震刀并兼容 Boss。
- 所有现有调用保持兼容：`setup()`, `start_tutorial()`, `start_battle(teammate_ids)`, `spawn_enemy_at(pos)`, `stop()`, `restart_step()`, `spawn_party(ids)`, 信号 `tutorial_finished/player_died/battle_cleared`, 变量 `auto/active`、`mode/weapon_id` 等均保留。

## 2. 新增 / 变更公共 API

| API | 说明 |
|---|---|
| `spawn_boss(kind: String, pos: Vector3 = Vector3.ZERO) -> void` | `kind` = `"shard_guardian"` / `"reflection_linzhou"`。先 `start_battle(...)` 再调用；Boss 加入 `_enemies`。非法 `kind` 会 `push_warning` 并回退为 `shard_guardian`。`reflection_linzhou` 生成时 `hud.toast(combat.boss.reflection_start)`；Guardian 出生不提示。位置会被限制在 `bounds` 内（含 Boss 体型边距）。 |
| `spawn_enemy_kind(pos: Vector3, kind: String) -> void` | 生成 `mirror_shard` / `shadow_hand` / `watcher_eye` / `cracked_mask`；若传入 Boss 名自动转 `spawn_boss`；未知种类告警并回退镜屑。 |
| `spawn_enemy_at(pos: Vector3) -> void` | 保持不变，只生成镜屑（内部转 `_spawn_enemy(pos, "mirror_shard")`）。 |
| `restart_battle() -> void` | 通用战败/重开清理：`_player_hp = 100` 且 `GameState.stats["hp"]` 回满 `max_hp`、清空敌人/队友/光弹、重置挥刀/震刀计时与 `_battle_done/_parried_once`、`mode="battle"`、`active=true`、解锁玩家、HUD 目标/计数归零。**调用方随后重新 `start_battle(teammates)` + `spawn_boss(kind,pos)` + `spawn_enemy_*`**（因 `start_battle` 会再次读取 `GameState` 血量与清理）。 |
| `restart_boss(kind: String, pos: Vector3 = Vector3.ZERO) -> void` | 便捷封装：`restart_battle()` → `start_battle([])`（不带队友）→ `spawn_boss(kind, pos)`。需要队友时用 `restart_battle()` + 自行 `start_battle(teammates)` + `spawn_boss`。 |
| `stop()`（行为增强） | 仍停用 HUD / 锁定玩家；新增清理队友与光弹；`_battle_done = true`，保证停止后（以及下一次 `start_battle/restart_battle` 之前）不会再发 `battle_cleared`。 |
| `restart_step()` | 仍只用于教学，行为不变。 |

### 一次性 / 信号保证

- `battle_cleared`：仅当 `mode == "battle"` 且 `_alive_count() == 0` 且 `not _battle_done` 时发送一次，发送前先置 `_battle_done = true`；`start_battle()` / `restart_battle()` 重置为 `false`；`_damage_player()` 玩家死亡时也置 `true`（避免同帧或后续伤害误发清场）；`stop()` 置 `true`。
- Boss 击杀顺序：先 toast（`combat.boss.guardian_down` / `combat.boss.reflection_down`）→ 奖励（沿用现有镜币/镜屑碎片）→ 若场上全清则 `battle_cleared.emit()`。若 Boss 先死、小怪仍在，等最后一只小怪死亡时才发 `battle_cleared`。
- 战败：`player_died` 只发一次（`active` 置 false 后不再重复触发）。

## 3. 敌人配置表（`ENEMY_KINDS`，数值均在 `action_combat.gd` 顶部常量）

### 3.1 小怪 / 精英

| kind | 模型 | HP | 速度 | 攻击 | 攻击距离 | 预警 | 冷却 | 备注 |
|---|---|---|---|---|---|---|---|---|
| `mirror_shard` | `mirror_shard.glb` | 40 | 1.45 | 10 | 1.35（命中判定 1.80） | 0.62s | 1.15s | 与旧版完全一致；硬直 1.45s、反击 24 |
| `shadow_hand` | `shadow_hand.glb` | 56 | 1.15 | 12 | 1.45（命中判定 1.90） | 0.72s | 1.20s | 近战小怪，短突进 2.8 m/s×0.2s |
| `watcher_eye` | `watcher_eye.glb` | 80 | 0（不移动） | 12 | 7.5（远程） | 0.80s | 1.80s | 原地悬浮；蓄力后发射直线光弹（6.5 m/s，寿命 2.6s，半径 0.58m）。玩家处于震刀窗口可弹开光弹（无伤 + 提示）；命中玩家/队友走正常伤害；`hit_range` 1.60 仅作占位 |
| `cracked_mask` | `cracked_mask.glb` | 60 | 1.30 | 11 | 1.45（命中判定 1.90） | 0.68s | 1.15s | 近战小怪，参数与镜屑接近略强（顺带支持，供后续层数使用） |

- 普通敌人 `name_key`：`mon.<kind>.name`（`mon.mirror_shard.name` 等），`is_boss = false`，血条/体型/击退保持旧值（击退 0.42，锁定圈 1.0）。
- 光弹是 `ActionCombat` 子节点（`EnemyBolt`），由 `_bolts` 管理；`_clear_enemies()`、`stop()`、`restart_battle()`、清场时都会清理，不会残留到下一场战斗。

### 3.2 碎镜守卫（`shard_guardian`，中 Boss · 5/24 第 20 层）

| 项目 | 数值 / 行为 |
|---|---|
| 模型 / 体型 | `shard_guardian.glb`（原高约 1.88m），`scale = 1.12` → 约 **2.11m** 高；碰撞/边界边距 0.85 |
| HP / 移速 | **260** / **0.9 m/s** |
| 攻击 | 预警 **0.85s**（红圈半径 0.98 + 头顶「!」+ 膨胀）→ 横扫；攻击距离 **1.85**（`ENEMY_RANGE + 0.5`），命中判定 2.30；伤害 **16**；出招小突进 2.4 m/s×0.18s；冷却 1.15s |
| 震刀弹反 | 进入 `stagger` **1.6s**；反击伤害 **30**；硬直期间玩家/队友命中仍按现有倍率（玩家 ×1.5、队友 ×1.3） |
| 其他受击 | 击退 **0.21**（普通敌人 0.42 的一半）；仍走 `_damage_enemy` → `_update_enemy_hpbar` |
| 二阶段 | 生命 ≤ **50%**（130）时触发一次：toast `combat.boss.guardian_shield_break` + 光环/震屏/音效；移速 ×1.2 → **1.08**、预警 ×0.9 → **0.765s**、冷却 ×0.8 → **0.92s** |
| 额外提示 | 第一次起手预警时 toast 一次 `combat.boss.guardian_wave`（“举起了镜盾——用【震刀】弹开它的横扫！”），仅一次 |
| 击杀 | toast `combat.boss.guardian_down`；双份镜片爆裂 + 大光圈 + 震屏；正常触发 `battle_cleared`（全场清空时） |

### 3.3 倒影·林昼（`reflection_linzhou`，最终 Boss · 11/6 第 200 层）

| 项目 | 数值 / 行为 |
|---|---|
| 模型 / 体型 | `reflection_linzhou.glb`（原高约 1.75m），`scale = 1.05` → 约 **1.84m** 高；边界边距 0.68 |
| HP / 移速 | **320** / **1.6 m/s** |
| 攻击 | 预警 **0.70s**（红圈半径 0.82 + 「!」）→ 突进斩击：突进速度 **8.5 m/s** × **0.34s** ≈ 2.89m；触发距离 1.90；预警结束瞬间先做一次命中判定（半径 2.40）；若未命中，突进途中对最近队伍目标再做接近判定（半径 **1.05**），避免冲过目标却不结算；伤害 **14**；冷却 1.0s |
| 震刀弹反 | 进入 `stagger` **1.5s**；反击伤害 **30**；突进途中命中玩家时同样可被震刀弹反（在震刀窗口内） |
| 其他受击 | 击退 **0.21**；仍走 `_damage_enemy` → `_update_enemy_hpbar` |
| 瞬移 / 换位 | 带起落特效（起落红圈 + 镜片爆裂 + 音效），落点为距目标 **2.15m** 的 12 个候选方向中第一个合法点（始终夹在 `bounds` 内，含 0.68 边距）。触发条件：① 生成后首次计时 **6–8s**，之后每 **6–8s** 一次（二阶段 4.8–6.4s）；② 玩家离得太远（>3.6m，生成后 0.9s / 每次瞬移后 2.4s 冷却）；③ 二阶段转场后在回到 `chase` 状态时额外换位一次。瞬移后短暂 `cd ≥ 0.38s` 不乱动；不会在 `stagger` 中瞬移 |
| 二阶段 | 生命 ≤ **60%**（192）时触发一次：toast `combat.boss.reflection_phase2` + 红色光圈/震屏/低音；移速 ×1.25 → **2.0**、预警 ×0.82 → 约 **0.574s**、冷却 ×0.8 → 0.8s；并标记 `pending_blink` 换位一次 |
| 出生 / 击杀提示 | `spawn_boss("reflection_linzhou")` 时 toast `combat.boss.reflection_start`；击杀 toast `combat.boss.reflection_down`，随后正常触发 `battle_cleared`（全场清空时） |

## 4. 通用机制变化

- **名字 / HUD 目标**：每个敌人有 `name_key` 与 `is_boss`；`_set_lock_target` 用 `_tr(name_key)` 调现有 `hud.set_target(name, ceil(hp), max_hp)`。Boss 的 key 为 `combat.boss.guardian` / `combat.boss.reflection`，普通怪为 `mon.<kind>.name`。存在 Boss 且在锁定范围内时优先锁定 Boss（`_nearest_boss`），没有 Boss 时回退最近敌人。未改 `action_hud.gd`；已有 i18n 键 `combat.boss.hp_fmt` 与 `ui.hud.boss` 暂未被 HUD 使用。
- **头顶血条 / 名字 / 体型**：Boss 的 `bar` 整体缩放 **1.6×**（Guardian y=2.36、Reflection y=2.08），血条颜色更红；Boss 额外生成 `BossName`（Label3D，billboard，位于血条上方），击杀/转场时随装饰隐藏，锁定或被击杀时刷新文本。普通怪不生成头顶名字。
- **锁定圈**：Boss 锁定圈缩放 Guardian **1.55×**、Reflection **1.32×**（普通敌人 1.0×），高度仍为地面 0.045。
- **击退**：Boss `knockback = 0.21`（普通 0.42 的一半）；击退与移动都按各自 `clamp_margin` 限制在 `bounds` 内。
- **震刀 / 硬直**：`_parry_success` 改为读取敌人自身的 `stagger_time`、`parry_counter` 和 `stagger_total`（镜屑保持 1.45s / 24；Guardian 1.6s / 30；Reflection 1.5s / 30）。反击击杀 Boss 时，`_damage_enemy` 内先触发 Boss 击杀 toast，覆盖“震刀成功”提示，符合击杀反馈优先级。
- **阶段**：`_check_boss_phase` 在 `_damage_enemy` 结算伤害后、且未死亡时调用；玩家/队友/震刀反击造成的伤害都能触发二阶段。
- **玩家死亡保护**：`_damage_player` 仅在 `active` 时触发一次 `player_died`，并把 `_battle_done = true`。
- **自动清理**：`_clear_enemies()` 现在同时清理 `_lock_target`、`_shoot_target` 与光弹；`_clear_bolts()` 负责释放光弹节点。

## 5. 自动游玩（`auto = true`）

- 自动震刀启用范围：`mode == "battle"` 全部战斗，以及教学步骤 2（尚未成功弹反时）；教学步骤 1/3 仍只靠近攻击，保持旧教学行为。
- 每帧扫描所有存活敌人的 `telegraph` 状态（`_auto_telegraph_threat`）：只处理“最近队伍目标是玩家”且玩家在命中可达范围内的非远程敌人；Reflection 额外放宽到 2.7m 以覆盖突进斩。
- 在预警剩余 ≤ **0.18s** 时按 `try_parry()`；当预警剩余 ≤ `0.18 + w_dur + 0.03` 时不再起手挥刀，避免挥刀动作（`_attack_t >= 0`）挡住震刀；空隙足够时仍会攻击/射击。震刀晚按使 0.42s 弹反窗口覆盖到预警结束之后，因此 Boss 突进途中也能弹反。
- 支持近战武器与手枪（远程 `keep_dist = 4.0`，敌人贴近蓄力时同样停下等待震刀）；支持 Boss 二阶段、瞬移（每帧重新取最近敌人与最近目标）、混合小怪（优先响应即将命中玩家的预警）。
- 光弹不尝试震刀，自动角色会硬吃或先击杀窥眼。

### 自动化验证结果（headless 临时脚本，验证后已删除）

临时脚本位于 `tests/_tmp_zcode_boss_selftest.*` / `tests/_tmp_zcode_boss_check.*`（不在 `scenes/`，验证后已删除，未留在仓库）。

| 用例 | 结果 |
|---|---|
| 碎镜守卫 单挑 auto（近战） | `cleared=1 died=0 phase2=true parried=true sim_t=5.6 hp=100`；toast 含 guardian_wave / parry / guardian_shield_break / guardian_down |
| 倒影·林昼 单挑 auto（近战） | `cleared=1 died=0 phase2=true parried=true blinks=1 sim_t=5.5 hp=100`（二阶段换位 1 次） |
| 碎镜守卫 + 顾清岚/夏栀 auto | `cleared=1 died=0 phase2=true parried=true sim_t=4.2 hp=100` |
| 倒影·林昼 + 顾清岚/夏栀 auto | `cleared=1 died=0 phase2=true parried=true blinks=1 sim_t=5.1 hp=100` |
| 手枪 auto（Guardian / Reflection） | 分别 `sim_t=6.0 / 6.1`，`hp=100`，`cleared=1`，均触发二阶段与弹反 |
| 镜屑×5 + 2 队友 auto（第 1 层风格） | `cleared=1 died=0 parried=true sim_t=5.1 hp=100` |
| 教学全流程 auto | `tutorial_finished=1 died=0 sim_t=4.7 hp=100`；toast 含「震刀成功！」「镜屑全部击退！」 |
| 精英混合（shadow_hand / watcher_eye / cracked_mask / mirror_shard）auto | `cleared=1 died=0 max_bolts=1 sim_t=6.3 hp=64`（窥眼确实发射了光弹） |
| 震刀核验（Guardian） | 260 → 230（反击 30），`state=stagger`，`t=1.60`；击杀后 `cleared=1`，toast 为 guardian_down |
| 受击核验 | Guardian 横扫命中玩家掉 16（100→84）；Reflection 突进斩命中掉 14（100→86）且位置从 z=0.5 突进到 z=3.52（边界内） |
| 瞬移核验 | 玩家在角落 (4.6, 3.6)、Boss 在 (-4.6, -3.4)：0.9s 后瞬移到距玩家 2.15m 处，坐标在 bounds 内；定时路径在 t=7.2s 触发（6–8s 计时），落点距玩家 2.15m、在 bounds 内 |
| `stop()` / 重开 | `stop` 后 `_enemies=0`、`active=false`、`cleared=0`；重开后先杀 2 小怪 `cleared=0`、再杀 Boss `cleared=1`；再次 `stop()` 仍为 1；无重复 `battle_cleared` |
| `restart_battle()` / `restart_boss()` | 致命伤害后 `died=1 active=false`；`restart_battle()` 后 `_player_hp=100`、`GameState.hp=max_hp`、敌人/队友清空；`restart_boss("shard_guardian")` 后 auto 正常击杀，`cleared=1`、`died=1` |
| 未知 Boss 名 | `push_warning` 并回退 `shard_guardian`，auto 正常清场 |

## 6. 校验命令与输出

```bash
"D:/Godot/4.7.2-stable/Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:/Users/admin/Desktop/破裂的世界" --check-only --script res://scripts/systems/action_combat.gd
```

输出仅包含 `--check-only` 独立模式下的 autoload 级联误报（与 `tools/validate.py` 的过滤规则一致）：

```
SCRIPT ERROR: Compile Error: Identifier not found: Loc
   at: GDScript::reload (res://scripts/ui/action_hud.gd:53)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
   at: GDScript::reload (res://scripts/systems/action_combat.gd:0)
ERROR: Failed to load script "res://scripts/systems/action_combat.gd" with error "Compilation failed".
```

- 根因是 `action_hud.gd:53` 直接引用 autoload `Loc`；`action_combat.gd` 自身没有直接引用 autoload 标识符（全部通过 `get_node_or_null("/root/...")`）。
- 在真实项目 headless 运行（加载 autoload）中，`action_combat.gd` 编译无错误无警告，上表自测全部通过。
- 按要求未运行完整 `tools/validate.py`，也未跑完整 `--flow`（其它文件正在并行改动）；已用临时 harness 覆盖教学与第 1 层风格小怪 auto 回归。

## 7. 注意事项 / 给调用方

1. **调用顺序**：`combat.setup(...)` → `combat.auto = ...` → `combat.start_battle(teammates)` → `combat.spawn_boss(kind, pos)`（+ 可选 `spawn_enemy_kind / spawn_enemy_at`）。`spawn_boss` 本身不调用 `start_battle`，也不改 `mode/active`。
2. **失败重来**：新代码可用 `restart_battle()` + 重新 `start_battle`/`spawn_boss`，或 `restart_boss(kind, pos)`；现有 `StoryDirector._run_battle_step` 的 `stop()` → 循环 `start_battle` → `spawn_boss` 路径保持兼容（`start_battle` 会重置 `_battle_done`）。旧 `main.gd` 的 `restart_step()` 仍只服务教学。
3. **Boss 击杀 toast 与清场时机**：`battle_cleared` 是同步立即发出的；若调用方在回调里立刻 `stop()` 并隐藏 HUD，`guardian_down / reflection_down` toast 可能来不及显示。当前 `StoryDirector` 胜利后会很快 `stop()`；若希望玩家看到击杀 toast，建议调用方在收到 `battle_cleared` 后保留 action HUD 约 0.8–1.0s（或改播黑屏/战后对话前留出短暂停顿）——这属于调用方表现层，本次未改其它文件。
4. **HUD 文案限制**：未改 `action_hud.gd`，因此左侧计数仍显示 `combat.enemy_left`（“剩余镜屑：{n}”），即使场上是 Boss/精英；顶部目标栏会正确显示 Boss 名称与 HP/MAX。`combat.boss.hp_fmt` 与 `ui.hud.boss`（i18n 中已存在）未被使用，如后续要“首领”标签/专属 Boss 血条样式，需单独改 `action_hud.gd`。
5. **多语言**：使用的 key 均已在 `zh_CN.json` / `en.json` 中存在，未新增或修改数据文件。Boss 头顶 `BossName` 文本在锁定时随 `_set_lock_target` 刷新；普通敌人无头顶名字。
6. **瞬移边界**：落点始终限制在 `bounds` 内并保留 0.68m 边距；如果 `bounds` 极小（半径不足 2.15m），回退为夹取点，可能离玩家较近，但不会出界。
7. **光弹**：窥眼只在 `range = 7.5m` 内起手，弹道为直线（发射瞬间瞄准最近队伍目标）；可被玩家震刀窗口弹开（不造成伤害），但不会造成敌人硬直/反击伤害，也不修改 `_parried_once`；自动游玩不会尝试弹反光弹。
8. **性能**：每帧仅多一次光弹数组更新与 Boss 计时递减；无新增常驻节点（Boss 的 `BossName` 与光弹都随敌人/光弹生命周期释放）。
