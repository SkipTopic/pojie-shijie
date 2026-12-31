# v2.7 地牢楼层类型（Dungeon Floor Kind）模块报告

日期：2026-12-31
范围：楼层类型数据生成/校验 + `DungeonFloorKind` 纯函数效果模块 + `MirrorDungeonStage` / `ActionHUD` / `FloorSelectPanel` 显示 + i18n 源文件。
未改 `main.gd`（接线代码见下文，由主代理合入）；未运行 Godot / 未烘焙 / 未 git 提交；已重新运行 Python 生成与校验。

## 1. 改动摘要

| 文件 | 状态 | 说明 |
|---|---|---|
| `tools/gen_mirror_floors.py` | 修改 | 每层新增 `kind` 字段（FNV-1a 确定性哈希+权重）；`elite` 强敌层保底精英房（无精英房时把最深的普通战斗房升级，战斗房不足 3 间则换派生种子重试）；序列化输出 `kind`；打印各 kind 层数 |
| `tools/check_mirror_floors.py` | 修改 | `FLOOR_KEYS` 加 `kind`；校验枚举 / boss→boss / 1–4→normal / 与确定性哈希一致 / 非 Boss 分布（normal 50–70%，treasure/horde/elite/rare 各 ≥5 层且 ≤25%，合计 100%）/ elite 强敌层恰好 1 间精英房；非 Boss 精英房比例校验范围从 25–35% 调整为 30–42%（新语义） |
| `data/mirror_floors.json` | 重新生成 | 由 `zcode-python tools/gen_mirror_floors.py` 生成（277.9KB；不手改） |
| `scripts/systems/dungeon_floor_kind.gd` | 新建 | `class_name DungeonFloorKind`：所有效果倍率 / 额外怪 / 宝箱 / 商店折扣 / 裂隙 / 镜泉 / 文案 key / 颜色 的唯一纯函数来源 |
| `scripts/stages/mirror_dungeon_stage.gd` | 修改 | 新增 `var floor_kind: String = "normal"`（从 floor 数据读入）；入口房北墙上方显示 `FloorKindLabel`（Label3D，类型颜色，无碰撞）；`monster_spawns` 仅增加 v2.7 叠加顺序注释（行为不变） |
| `scripts/ui/action_hud.gd` | 修改 | 新增左上角默认隐藏的 `FloorLabel`；`set_floor_label(floor_no, kind)` / `set_floor_label_text(text, color)` / `clear_floor_label()` / `floor_label_text()`；normal 沿用旧 `dungeon.hud.floor_fmt`，特殊类型用 `dungeon.hud.floor_kind_fmt`；locale 切换自动重译；`set_active(false)` 清空并隐藏 |
| `scripts/ui/floor_select_panel.gd` | 修改 | 打开时读取 `data/mirror_floors.json` 的 kind；非普通层按钮底部加 `KindTag_<n>` 小标签（颜色/文字按类型，Boss 显示「守卫镜层 / Guardian Floor」），按钮数字同步着色；普通层保持旧样式；按钮节点名/信号/网格子节点数/`open()` 签名不变 |
| `tools/i18n_src/v27_dungeon_kind.json` | 新建 | 25 个 zh/en key（类型名/描述/toast、HUD/副标题格式、镜泉/商店提示、层区标题可选） |
| `tools/_agent_reports/v27_dungeon_kind.md` | 新建 | 本报告 |

**没有修改**：`main.gd`、`ui_additions.json`、`data/i18n/*.json`、`MerchantDB`、`ShopPanel`、`ActionCombat`、`scripts/autoload/*`、任何场景 `.tscn`。

## 2. 数据生成与校验

### 2.1 确定性类型分配（gen 与 check 使用同一算法）

```
Boss 层（floor % 5 == 0）        -> "boss"
第 1–4 层                         -> "normal"
第 5 层起非 Boss 层               -> FNV-1a("floor_kind|<floor>") % 100 落入权重桶
权重：normal 60 / treasure 14 / horde 14 / elite 7 / rare 5
```

- FNV-1a 32 位（不使用 Python 内置 `hash()`，避免 `PYTHONHASHSEED` 随机化）；同一层号重复生成结果完全一致。
- `check_mirror_floors.py` 会重新计算 `expected_floor_kind(floor)` 并要求数据中 `kind` 完全一致，同时做分布检查（因此手动改 JSON 或只改一边权重会被抓到）。

### 2.2 elite 强敌层实现

- 在 `generate_floor` 里，完成 `assign_roles` 之后：若 `kind == "elite"` 且布局尚无 `elite` 房：
  - 若普通战斗房 `< 3` 间：`continue`（换 `floor*1000+attempt` 派生种子重试；因为升级后要保留 ≥2 间普通战斗房，满足原 `combat 2..4` 校验）；
  - 否则把 BFS 深度最大的普通战斗房升级为 `elite`（深度并列取房间下标最小，确定性）。
- 随后统一由 `build_monsters` 的精英逻辑生成怪物：2–4 只、至少 2 种、含 `elite_signature_pool` 招牌怪（26 层起必含 `reflect_mage` / `shard_knight` / `crystal_golem` 之一），并通过 `basic_floor_ok` 与 `ensure_floor_diversity` 复验；失败自动重试。
- `basic_floor_ok` 新增：`kind == "elite"` 时要求 `elite` 房数量恰好为 1。
- 数据/效果一致：所有 `kind == "elite"` 层在 JSON 中都有 1 间 `type == "elite"` 房；运行时额外怪/奖励由 `DungeonFloorKind` 按层 kind + 房间 type 计算。

### 2.3 新分布（200 层）

```
kind     层数   占非 Boss 160 层   占比
boss      40      —（Boss 层）     —
normal   101      101             63.1%
treasure  19       19             11.9%
horde     20       20             12.5%
elite     12       12              7.5%
rare       8        8              5.0%
合计     200      160            100.0%
```

- 第 1–4 层：全部 `normal`；Boss 层 40 层全部 `boss`（`shard_guardian` 39 + `reflection_linzhou` 1）。
- `treasure` 层：9, 31, 52, 62, 78, 89, 92, 97, 102, 109, 116, 127, 137, 147, 157, 163, 168, 173, 178
- `horde` 层：7, 41, 46, 51, 54, 69, 74, 87, 91, 107, 108, 117, 118, 121, 126, 151, 162, 179, 183, 191
- `elite` 层：14, 21, 47, 63, 71, 96, 112, 143, 146, 154, 174, 184（12/12 有精英房）
- `rare` 层：19, 42, 66, 106, 119, 164, 189, 196
- 其他统计：房间数 hist=6:18 7:37 8:74 9:64 10:7；非 Boss 精英房 55/160 = 34.4%；特殊房楼层 135/200 = 67.5%；replica 23/136 = 16.9%（校验范围 6–20%）；怪物 12/12 种；总大小 277.9KB（上限 600KB）。
- **说明**：由于 3 个 `elite` 层（原本 2 战斗房的布局）重试换了种子，`elite_seq` 全局节拍相位随之后移，导致部分楼层布局/怪物混编/replica 与旧数据不同（总房间 1605，replica 15→23 层）。这是确定性结果，全部既有断言（200/10/40/6–10 房/连通/传送点/比例/怪物池）均通过；如需把 replica 拉回接近 12%，可另调 `REPLICA_CHANCE` 或尝试顺序（本模块未改）。

### 2.4 校验器改动要点（`tools/check_mirror_floors.py`）

- `FLOOR_KEYS = {"floor","theme","kind","is_boss","boss","rooms","portals"}`（严格 set 校验）。
- 每层：`kind` 必须在 `normal/treasure/horde/elite/rare/boss`；必须等于 `expected_floor_kind(fnum)`；Boss 层必须 `boss`；非 Boss 不能 `boss`；1–4 层必须 `normal`；`kind=="elite"` 时必须有且仅有 1 间精英房。
- 全局：非 Boss 五类合计 = 160；`normal` 占比 50%–70%；`treasure/horde/elite/rare` 各 ≥5 层且各 ≤25%；`elite` 强敌层有精英房 12/12。
- 原有 200 层 / 10 主题 / 40 Boss / 出口最深 / 裂隙距离 / 环路 / 连通 / 怪物池 / 多样性 / replica 比例 / 大小上限等断言保持不变。
- 非 Boss 精英房比例校验范围：原 `25%..35%` → 新 `30%..42%`（原约 30% 节拍 + 约 7.5% 强敌层保底）。

### 2.5 运行结果（已执行）

```
zcode-python tools/gen_mirror_floors.py
floors=200 rooms=1605 themes=10 size=277.9KB
floor kinds: normal=101 treasure=19 horde=20 elite=12 rare=8 boss=40

zcode-python tools/check_mirror_floors.py
floor kinds: normal=101  treasure=19  horde=20  elite=12  rare=8  boss=40
  non-boss kinds: normal=101(63.1%)  treasure=19(11.9%)  horde=20(12.5%)  elite=12(7.5%)  rare=8(5.0%)
  elite-kind floors: 12  with elite room=12/12
ALL OK: 200 floors, 10 themes, 40 boss floors — 全部校验通过
```

确定性复核：连续两次生成 `data/mirror_floors.json` 的 SHA-256 完全一致
`11E15AC228E6ABD2BF93B63522B635AA6EF6CE7FB59ECE2C6D9934186B7C7FF1`。

## 3. `DungeonFloorKind` API 清单（`scripts/systems/dungeon_floor_kind.gd`）

`class_name DungeonFloorKind extends RefCounted`，全部为 `static func`，纯函数、不读文件、不依赖 `GameState`（`apply_shop_discount` 通过回调取基础价）。

常量：
- `KIND_NORMAL="normal"`, `KIND_TREASURE="treasure"`, `KIND_HORDE="horde"`, `KIND_ELITE="elite"`, `KIND_RARE="rare"`, `KIND_BOSS="boss"`
- `KINDS := ["normal","treasure","horde","elite","rare","boss"]`（顺序）
- `WEIGHTS := {"normal":60,"treasure":14,"horde":14,"elite":7,"rare":5}`（仅文档，与 gen/check 保持一致）
- `MAX_RUNTIME_MONSTERS := 6`（基础最多 5 只 + 额外 1 只）
- `HORDE_ROOM_TYPES := ["combat","elite"]`

文案/展示：
| 签名 | 说明 |
|---|---|
| `static func normalize(kind: String) -> String` | 规范为小写已知类型；未知回退 `normal` |
| `static func is_valid(kind: String) -> bool` | 是否合法枚举 |
| `static func is_special(kind: String) -> bool` | 非 normal 且非 boss（有实际额外效果、需要醒目标示） |
| `static func label_key(kind: String) -> String` | `dungeon.kind.<kind>.name` |
| `static func desc_key(kind: String) -> String` | `dungeon.kind.<kind>.desc` |
| `static func toast_key(kind: String) -> String` | `dungeon.kind.<kind>.toast` |
| `static func color(kind: String) -> Color` | normal(0.72,0.82,0.94) / treasure(1,0.86,0.45) / horde(1,0.58,0.42) / elite(1,0.72,0.36) / rare(0.86,0.64,1) / boss(1,0.46,0.46) |

效果（按 `kind` + `room_type`，`room_type` 为房间 `type`：combat / elite / boss / treasure / shop / rest / exit / entrance / rift / replica）：
| 签名 | 语义 |
|---|---|
| `static func extra_monsters(kind: String, room_type: String) -> int` | horde：`combat`/`elite` 房 +1；elite：`elite` 房 +1；其它 0 |
| `static func runtime_monster_list(kind: String, room_type: String, base: Array, max_total: int = MAX_RUNTIME_MONSTERS) -> Array` | 返回 base 的副本 + 循环复用 base 中已有 kind 追加额外怪（保持 ≥2 种；不超过 max_total=6）；不改 base |
| `static func coin_mult(kind: String, room_type: String) -> float` | horde：combat/elite ×1.2；elite：elite 房 ×1.5；其它 1.0（boss 房恒 1.0） |
| `static func xp_mult(kind: String, room_type: String) -> float` | 同 `coin_mult` |
| `static func chest_coin_mult(kind: String) -> float` | treasure ×1.5；其余 1.0 |
| `static func chest_xp_mult(kind: String) -> float` | treasure ×1.5；其余 1.0 |
| `static func chest_extra_items(kind: String) -> Dictionary` | treasure → `{"bandage": 1}`；其余 `{}` |
| `static func shop_price_mult(kind: String) -> float` | rare 0.8；其余 1.0 |
| `static func discounted_price(base_price: int, kind: String) -> int` | `base<=0` 原样；否则 `max(1, roundi(base * mult))` |
| `static func apply_shop_discount(shop_data: Dictionary, kind: String, price_lookup: Variant = null) -> Dictionary` | 返回深拷贝；对每个 category.entries：有 `price` 用 `price`，无则 `price_lookup.call(entry)` 取基础价；>0 时写入折后 `"price"`；非 rare 直接返回深拷贝。`price_lookup` 传 `Callable`（lambda），不传/无效时仅处理已有 `price` 的条目 |
| `static func rift_reward_mult(kind: String) -> float` | rare ×1.5；其余 1.0 |
| `static func rest_bonus(kind: String) -> Dictionary` | rare → `{"items": {"bandage": 1}}`；其余 `{}` |
| `static func rest_bonus_toast_key(kind: String) -> String` | rare → `"dungeon.kind.rest_bonus_fmt"`；其余 `""` |

## 4. `main.gd` 接线建议（按函数名定位；未改 main.gd）

> 下面所有调用均需 `main` 先完成 i18n key 合并（见第 5 节）；`DungeonFloorKind` 是新 `class_name`，Godot 导入后可用。

### 4.1 进层：读 `kind` / HUD 标签 / 标题卡 / 进入 toast（`_enter_mirror_dungeon`）

在 `st := _load_map("mirror_dungeon") as MirrorDungeonStage`、`add_child(st)` 之后（`st.floor_kind` 已在 `_ready` 的 `_load_floor` 中读好）：

```gdscript
# 设置 ActionHUD 左上角层号+类型标签（注意：_clear_world() 会 set_active(false) 清掉它，所以每层都要重新设）
var floor_kind := st.floor_kind
if action_hud != null:
    action_hud.set_floor_label(_dungeon_floor, floor_kind)
```

把现有 title card 换成带类型副标题（normal 保持旧副标题完全不变）：

```gdscript
var theme_name := Loc.t("dungeon.theme." + st.theme_id)
var kind_name := Loc.t(DungeonFloorKind.label_key(floor_kind))
var sub := Loc.tf("dungeon.subtitle_fmt", {"theme": theme_name, "n": _dungeon_floor})
if floor_kind != "normal":
    sub = Loc.tf("dungeon.subtitle_kind_fmt", {"theme": theme_name, "n": _dungeon_floor, "kind": kind_name})
await hud.title_card(Loc.tf("dungeon.title_fmt", {"n": _dungeon_floor}), sub, 1.15)
```

在现有 `action_hud.toast(Loc.tf("dungeon.toast.enter_fmt", ...))` 之后加类型 toast（不同 toast 会互相覆盖，建议放在 night_mod toast 之后让类型提示最后显示；或自行合并文案）：

```gdscript
if action_hud != null and floor_kind != "normal":
    action_hud.toast(Loc.t(DungeonFloorKind.toast_key(floor_kind)), DungeonFloorKind.color(floor_kind))
```

**20 层主题段首层 title card（可选，`main` 负责）**：现有 `dungeon.theme.<theme_id>` key 全部可直接用：`Loc.t("dungeon.theme." + st.theme_id)`；本模块另附 `dungeon.theme_sector_title_fmt` / `dungeon.theme_sector_sub_fmt` 备用：

```gdscript
# 在正常 title_card 之后（或替代它）：
if _dungeon_floor > 1 and (_dungeon_floor - 1) % 20 == 0:
    var seg_from := _dungeon_floor
    var seg_to := mini(200, seg_from + 19)
    await hud.title_card(
        Loc.tf("dungeon.theme_sector_title_fmt", {"theme": theme_name}),
        Loc.tf("dungeon.theme_sector_sub_fmt", {"from": seg_from, "to": seg_to}),
        0.95)
```

### 4.2 刷怪：horde/elite 额外怪（`_dungeon_start_room_combat`）

把现有：

```gdscript
var mons: Array = room.get("monsters", [])
var spawns: Array = st.monster_spawns(rid, mons.size())
for i in mons.size():
    if i >= spawns.size():
        break
    combat.spawn_enemy_kind(spawns[i], str(mons[i]))
```

改为：

```gdscript
var base_mons: Array = room.get("monsters", [])
var mons: Array = DungeonFloorKind.runtime_monster_list(st.floor_kind, rtype, base_mons)
var spawns: Array = st.monster_spawns(rid, mons.size())
for i in mons.size():
    if i >= spawns.size():
        break
    combat.spawn_enemy_kind(spawns[i], str(mons[i]))
```

- `rtype` 该函数上文已有 `var rtype := str(room.get("type", "combat"))`。
- 与 quiet 夜晚词条的顺序：main 传 `base + extra` 的 `count` 给 `st.monster_spawns`；stage 只对普通 `combat` 房应用 `NightModifier.combat_delta`（-1，最少 1），精英房不减。所以 horde+quiet 普通战斗房净变化 = +1-1 = 0；elite 房永远保持 +1；不会冲突。**不要**把额外怪写进 `room["monsters"]`（保持数据与校验器一致）。

### 4.3 清房奖励：镜币 / 经验倍率（`_on_dungeon_room_cleared`）

现有奖励算完后乘上类型倍率（boss 层 kind=boss 恒 ×1.0，原数值不变）：

```gdscript
var floor_kind := st.floor_kind
var reward := 40 + _dungeon_floor * 4 + int(room.get("depth", 0)) * 8
if rtype == "elite":
    reward += 60
elif rtype == "boss":
    reward += 200
reward = int(round(float(reward) * NightModifier.coin_mult(_dungeon_night_mod) * DungeonFloorKind.coin_mult(floor_kind, rtype)))
GameState.add_currency(reward)

var xp_gain := 10 + _dungeon_floor * 2
if rtype == "elite":
    xp_gain += 25
elif rtype == "boss":
    xp_gain += 60
xp_gain = int(round(float(xp_gain) * DungeonFloorKind.xp_mult(floor_kind, rtype)))
GameState.add_xp(xp_gain)
```

（若想保留原有 `NightModifier` 单独 round 的写法，也可以在其结果上再 `reward = int(round(float(reward) * DungeonFloorKind.coin_mult(floor_kind, rtype)))`；普通/Boss 层结果一致，特殊层可能差 1 镜币。）

### 4.4 开箱奖励（`_dungeon_open_chest`）

```gdscript
var floor_kind := st.floor_kind
var coins := int(round(float(80 + _dungeon_floor * 6 + int(room.get("depth", 0)) * 12) * DungeonFloorKind.chest_coin_mult(floor_kind)))
GameState.add_currency(coins)
var extra_items: Dictionary = DungeonFloorKind.chest_extra_items(floor_kind)
var bandage_n := 1 + int(extra_items.get("bandage", 0))
GameState.add_item("bandage", bandage_n)
GameState.add_xp(int(round(float(8 + _dungeon_floor) * DungeonFloorKind.chest_xp_mult(floor_kind))))
if action_hud != null:
    action_hud.toast(Loc.tf("dungeon.toast.chest_fmt", {"name": Loc.t("item.bandage.name"), "n": bandage_n}), Color(1.0, 0.9, 0.58))
```

后续 `_dungeon_delayed_toast(Loc.tf("dungeon.toast.chest_coins_fmt", {"n": coins}), ...)` 继续用折后 `coins`。treasure 层：镜币/经验 ×1.5，绷带 1+1=2 卷。

### 4.5 商店 8 折（`_dungeon_shop_choice`）

`MerchantDB.build_shop()` 返回的结构是 `{id,title_key,title_args,page_size,categories:[{id,name_key,entries:[{type,id[,price]}]}]}`。`ShopPanel._price_of(e)` **优先读 `e["price"]`**，`_on_buy` 把 `_price_of(e)` 传给 `GameState.buy_weapon_for / buy_armor_for / buy_item_at`，所以只需在打开前把折后价写进 `shop_data` 的每个 entry：

```gdscript
var shop_data := MerchantDB.build_shop(floor_no, GameState.level, _merchant_room_id)
var floor_kind := "normal"
var stm := stage_obj as MirrorDungeonStage
if stm != null:
    floor_kind = stm.floor_kind
if floor_kind == DungeonFloorKind.KIND_RARE:
    var lookup := func(e: Dictionary) -> int:
        var t := str(e.get("type", "item"))
        var eid := str(e.get("id", ""))
        if t == "weapon":
            return int(GameState.weapon_def(eid).get("price", 0))
        if t == "armor":
            return int(GameState.armor_def(eid).get("price", 0))
        return int(GameState.item_def(eid).get("price", 0))
    shop_data = DungeonFloorKind.apply_shop_discount(shop_data, floor_kind, lookup)
shop_panel.open_merchant(shop_data)
```

- `apply_shop_discount` 对 rare 会把每个条目的 `"price"` 设为 `max(1, roundi(base * 0.8))`；ShopPanel 左侧列表 / 右页价格 / 实际扣款都使用 `_price_of(e)` → 显示与扣款一致。
- 非 rare 可跳过（或直接调用也返回未改价深拷贝）。
- 可选提示：`dungeon.kind.shop_discount_fmt` 可做 toast 或在商店关闭后显示；因 `shop_panel` 在 layer 38 会盖住 ActionHUD toast，不建议在打开前 toast。

### 4.6 裂隙奖励（`_dungeon_rift_choice`）

`reward` 在构造选项文本前就算好（保证「带走宝物（镜币 +N）」与到账一致）：

```gdscript
var stm := stage_obj as MirrorDungeonStage
var floor_kind := "normal"
if stm != null:
    floor_kind = stm.floor_kind
var reward := int(round(float(120 + _dungeon_floor * 10) * DungeonFloorKind.rift_reward_mult(floor_kind)))
```

### 4.7 镜泉额外绷带（`_dungeon_rest_choice` + `_dungeon_auto_events`）

建议在 main 加一个小工具方法：

```gdscript
func _dungeon_apply_rest_bonus(st: MirrorDungeonStage) -> void:
    var floor_kind := "normal"
    if st != null:
        floor_kind = st.floor_kind
    var bonus := DungeonFloorKind.rest_bonus(floor_kind)
    var items_v: Variant = bonus.get("items", {})
    if items_v is Dictionary:
        var items: Dictionary = items_v
        for iid_v in items.keys():
            GameState.add_item(str(iid_v), int(items[iid_v]))
    var tkey := DungeonFloorKind.rest_bonus_toast_key(floor_kind)
    if tkey != "" and action_hud != null:
        action_hud.toast(Loc.t(tkey), Color(0.68, 0.94, 1.0))
```

- 手动分支：`_dungeon_rest_choice` 的 `if picked == "drink":` 里，回满 HP / 现有 toast 之后调用 `_dungeon_apply_rest_bonus(stage_obj as MirrorDungeonStage)`（选「转身离开」不触发）。
- 自动分支：`_dungeon_auto_events` 的 `elif rtype == "rest"` 里，`event_done=true` + 回满 HP 之后也调用 `_dungeon_apply_rest_bonus(stage_obj as MirrorDungeonStage)`（否则自动回归/自动游玩会漏掉 rare 绷带）。

### 4.8 FloorSelectPanel

无需改 main。现有 `floor_select_panel.open(max_floor, title, hint, highlight)` 签名与信号不变；面板打开时自己读 `data/mirror_floors.json`，为非普通层按钮加 `KindTag_<n>` 标签（Boss 层显示「守卫镜层 / Guardian Floor」）。新增公开查询 `floor_select_panel.floor_kind_of(floor_no) -> String` 供测试用。

### 4.9 ActionHUD 使用与清理

- 进入地牢时调用 `action_hud.set_floor_label(_dungeon_floor, floor_kind)`（normal 显示旧格式「第 N 层 / Floor N」，特殊类型显示「第 N 层 · 秘宝镜层 / Floor N · Treasure Floor」）。
- 离开/过场：`_clear_world()` → `action_hud.set_active(false)` 已自动 `clear_floor_label()`；`ActionCombat.stop()` 同样调用 `set_active(false)` 清理。**每层进入必须重新设置**（`_enter_mirror_dungeon` 在 `_clear_world()` 之后执行即可）。
- 想直接塞自定义文本可用 `set_floor_label_text(text, color)`；非地牢（剧情战/教学/第 1 层）不调用则标签保持隐藏，不影响旧界面。

## 5. i18n（`tools/i18n_src/v27_dungeon_kind.json`，25 key）

未修改 `tools/i18n_src/ui_additions.json` 与 `data/i18n/*.json`。**主代理需要合并后再跑校验/截图**：

```python
# 方式 A（推荐，沿用仓库流程）：把 v27 文件条目追加进 tools/i18n_src/ui_additions.json
# 再执行：python tools/merge_i18n.py
# 方式 B：主代理用脚本把 v27 的 zh/en 分别写入 data/i18n/zh_CN.json、data/i18n/en.json
```

key 清单：
- 名称：`dungeon.kind.{normal,treasure,horde,elite,rare,boss}.name`
- 描述：`dungeon.kind.{normal,treasure,horde,elite,rare,boss}.desc`
- 进入 toast：`dungeon.kind.{normal,treasure,horde,elite,rare,boss}.toast`
- `dungeon.hud.floor_kind_fmt`：`第 {n} 层 · {kind}` / `Floor {n} · {kind}`
- `dungeon.kind.enter_fmt`：`踏入第 {n} 层 · {kind}：{desc}` / `Entering Floor {n} · {kind}: {desc}`（备用组合文案）
- `dungeon.subtitle_kind_fmt`：`{theme} · 第 {n} 层 · {kind}` / `{theme} · Floor {n} · {kind}`
- `dungeon.kind.rest_bonus_fmt`：`镜泉的微光凝成了一卷绷带` / `The spring's glow condensed into a bandage.`
- `dungeon.kind.shop_discount_fmt`：`奇遇镜层的商人给你打了 8 折` / `The merchant offers you 20% off on this rare floor.`
- `dungeon.theme_sector_title_fmt`：`镜界新区 · {theme}` / `New Mirror Sector · {theme}`（层区标题可选）
- `dungeon.theme_sector_sub_fmt`：`第 {from}–{to} 层` / `Floors {from}–{to}`（层区标题可选）

现有 10 个主题名 key `dungeon.theme.<theme_id>` 保持可用，无需新增。

## 6. 对现有测试的影响与建议

已逐项阅读 `main.gd` 相关自动测试（`_debug_dungeon_flow_test` / `_debug_v20_test` / `_debug_floor_jump_test` / `_debug_hall_return_test` / `_debug_climb_test` / `_debug_debug_menu_test` / `_debug_mirror_ui_test` / `_debug_night_stealth_test` 等）：

- **`dungeonflow`**：数据校验循环只依赖 floors/rooms/portals/is_boss，新增 `kind` 字段无影响；运行第 15 层（Boss 层，`kind="boss"`）——Boss 层无额外效果，奖励与流程不变；只断言 `currency > cur0`。第 15 层重生成后布局可能不同但校验器保证 5+ 房/连通/exit 最深/Boss 存在，自动通关应正常（如担心超时，可复跑 `--ui-test=dungeonflow` 确认）。
- **`v20test`**：地牢第 1 层、商人第 3 层均为 `normal`（1–4 固定 normal）；`MerchantDB.build_shop` 未改，第 3 层商店不走折扣；断言用 `shop_panel._price_of(ev)` 与实际扣款比，天然兼容任何折后价（rare 才折扣）。`ActionHUD` 新增隐藏 `FloorLabel` 不影响 `Btn_skill1/2/3` 查找。
- **`floortest` / `halltest` / `debugtest`**：`FloorSelectPanel` 的 `FloorGrid` 直接子节点仍为每个楼层一个 `Button`（`KindTag_<n>` 是按钮的子 Label，不改变 grid 子节点数）；`Btn_Floor_<n>` 名称、`pressed` 信号、`Btn_FloorCancel`、`open()` 签名不变。按钮高度 46→58、宽度不变，滚动正常；第 5/15 层会显示守卫标签。
- **`climbtest`**：逐层 `_dungeon_use_next_portal()` 不依赖清房；1–20 层中的特殊层（7 horde / 9 treasure / 14 elite / 19 rare）只在清房/刷怪时生效；主线尚未接线时完全无变化；接线后额外怪也由自动战斗处理。无精确货币断言。
- **`nighttest` / `daily3dflow` / `saveflow` / `mirroruitest` / `weapontest`**：日常 3/3 地牢为第 1 层（normal）；3/2 剧情地牢（`GameState.mirror_floor` 初始 1/2）为 normal；`ActionHUD.set_active(false)` 清标签不会残留。
- **`v26test`**：仅 `v26shot_floor` 截图辅助打开 FloorSelectPanel（max=15），按钮数 15 不变。
- **`--flow`**：大厅镜界阶梯第 1 层（normal）；不影响。

**建议主代理新增 `--ui-test=v27test`（或并在 `dungeonflow` 内）核心断言**：
1. 数据：200 层每层 `kind` 合法；1–4 全 normal；40 Boss 全 boss；非 Boss 分布（normal 101 / treasure 19 / horde 20 / elite 12 / rare 8）；所有 elite 层有 1 间精英房。
2. 纯函数：`DungeonFloorKind.extra_monsters` / `runtime_monster_list`（horde combat/elite +1、elite elite +1、boss 0；上限 6 且 ≥2 种）；`coin_mult`/`xp_mult`（horde 1.2、elite 精英 1.5、normal/boss 1.0）；`chest_*`（treasure 1.5 / 额外 bandage）；`discounted_price(100,"rare")==80`、`apply_shop_discount` 后 `ShopPanel._price_of` 与 `GameState.buy_*` 扣款为折后价；`rift_reward_mult("rare")==1.5`；`rest_bonus("rare")=={"items":{"bandage":1}}`。
3. `MirrorDungeonStage`：进入第 14/21 层（elite）`st.floor_kind=="elite"` 且 `st.find_child("FloorKindLabel", true, false)` 存在；第 19 层 rare、第 20 层 boss。
4. `ActionHUD`：`set_floor_label(19,"rare")` → `floor_label_text()` 含类型名；`set_active(false)` 后为空/不可见；normal 仍为旧「第 1 层 / Floor 1」。
5. `FloorSelectPanel`：`open(21,...)` 后 `Btn_Floor_19/KindTag_19` 存在（rare）、`Btn_Floor_20/KindTag_20`（boss）；`Btn_Floor_1` 无 `KindTag_1`（普通省略）；`FloorGrid.get_child_count()==21`。
6. 接线后集成：`--stage=dungeon_19` 自动清房（或直接调用）验证 rare 裂隙 1.5×、镜泉绷带 +1、商店 8 折；`dungeon_14` 验证精英房多 1 只怪、清房镜币/经验 ×1.5；`dungeon_7` 验证每战斗房多 1 只怪、×1.2；`dungeon_9` 开箱镜币/经验 ×1.5、绷带 ×2。

## 7. 风险与注意事项

1. **未运行 Godot**：按任务要求没有执行 Godot / 烘焙；新增 `class_name DungeonFloorKind` 需主代理跑 `pipeline.py check` / `validate.py` 的 import 步骤注册全局类缓存，并确认 GDScript 语法（尤其 `apply_shop_discount` 的 `Variant` 回调与 `is Callable` 判断）。
2. **i18n 未合并**：合并前 `Loc.t("dungeon.kind.*")` / `dungeon.hud.floor_kind_fmt` 会显示 `⟦key⟧`；必须先按第 5 节合并并跑 `validate.py` 的 `[i18n]`。
3. **数据变化**：由于 3 个强敌层重试导致 `elite_seq` 相位后移，约半数楼层的房间/怪物混编/replica 与旧 JSON 不同（房间 1592→1605；replica 15→23 层 = 16.9%，仍在校验 6–20% 范围内但高于旧目标 12%）。所有旧断言通过；若作者/主代理希望数据改动最小化，可在后续稳定后固定 `elite_seq` 处理策略再生成，但当前无需额外动作。
4. **`ActionHUD.set_active(false)` 会清空层号标签**：`_clear_world()` / `ActionCombat.stop()` 都触发它，因此 `_enter_mirror_dungeon` 每层进入必须重新 `set_floor_label`；若将来有流程在地牢内 stop 后不重进却继续显示 HUD，需要补设。
5. **刷怪叠加顺序**：额外怪只能由 main 在 `runtime_monster_list` 里加，不能改 room 数据或让 stage 再乘；quiet 的 -1 由 stage 继续负责（horde+quiet 普通战斗房净 0；精英房不受 quiet 影响）。`runtime_monster_list` 上限 6，101+ 层基础 5 只的 horde 战斗房可到 6。
6. **商店折扣**：`MerchantDB.build_shop` 的条目默认不带 `price`（用 def 价），必须给 `apply_shop_discount` 传 `lookup` 回调，否则没有 `price` 的条目不会打折；已写入 `price` 的条目会直接折。ShopPanel 显示与购买都读 `_price_of(e)`，无需改 ShopPanel。
7. **镜泉 rare**：手动 `_dungeon_rest_choice` 与自动 `_dungeon_auto_events` 两条路径都要调用 `_dungeon_apply_rest_bonus`，否则自动回归/自动游玩漏发。
8. **一致性维护**：`gen_mirror_floors.py`、`check_mirror_floors.py`、`DungeonFloorKind.WEIGHTS` 三处的权重/哈希必须同步；`check` 会按算法复算 `kind`，不同步会 FAIL。
9. **FloorSelectPanel**：普通层不显示标签（符合「普通可省略」）；特殊层标签 `clip_text=true`，若以后翻译更长会被截断；按钮高度 46→58，如后续有像素级截图基线需更新。
10. **Boss 层无额外效果**：`kind == "boss"` 所有倍率 1.0 / 额外怪 0 / 折扣 1.0；但 Boss 层入口 `FloorKindLabel` 会显示「守卫镜层 / Guardian Floor」，HUD 层号标签显示 `第 N 层 · 守卫镜层`（normal 格式不变）。
