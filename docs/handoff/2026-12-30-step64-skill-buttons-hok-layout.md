# 交接 · 2026-12-30 · 战斗 HUD 技能按钮改版（王者荣耀式 3 技能按钮 + 技能设置装配）

> 作者口述需求：「进入迷宫后，右下角会有技能；弄三个按钮，布局和王者荣耀一模一样；可以自己挑选三个技能放上去；怎么挑选在技能设置里面设置。」
> 简要理解与落地：保留右下角大攻击键（挥刀/射击），在它左上侧按《王者荣耀》的弧形排布 3 个技能按钮（按钮 1 在左、按钮 2 在左上、按钮 3 在上方）；玩家在「状态 → 技能设置」面板里从 6 个已解锁技能中挑选 3 个装到按钮 1/2/3。版本号未升（仍 2.3）、未导出 APK/Windows、未 push（等作者验收）。

## 改了什么

### 1) `GameState` 3 技能槽位（`scripts/autoload/game_state.gd`）
- 新增 `SKILL_SLOT_COUNT = 3`、`skill_slots: Array`（`[slot0, slot1, slot2]`，元素为技能 id 或 `""`）。
- 新接口：
  - `skill_slots_effective()`：长度固定 3，过滤未解锁/重复，空槽按 `skills.json` 解锁顺序自动补齐（未装上的已解锁技能优先）。
  - `skill_slot_id(slot)` / `skill_slot_of(id)`。
  - `set_skill_slot(slot, id) -> bool`：未解锁/非法返回 false；技能已装在别的按钮时自动**交换**；`id=""` 清空（随后按规则补空）。
- 初始 Lv1 只有震刀：`["parry", "", ""]`；升级时（`add_xp`）自动把新解锁技能填进空槽（Lv2 火球术 → 按钮 2、Lv3 群体回血 → 按钮 3）；3 个满槽后新解锁技能由玩家在技能设置里自行更换。
- 存档：`to_dict()` 写 `skill_slots`（明文 JSON）；`from_dict()` 读回并归一化；旧档缺 `skill_slots` → 按当前等级已解锁的前 3 个自动补齐。
- 保留旧 `active_skill` / `set_active_skill` 与 `ActionCombat.try_skill` / `select_skill` 兼容旧测试与教学强制震刀；实际 3 个按钮读取 `skill_slots`。

### 2) `ActionCombat` 3 槽位释放（`scripts/systems/action_combat.gd`）
- 新增 `_equipped_skill_slot_ids()`、`skill_slot_id(slot)`、`try_skill_slot(slot)`、`_cast_skill_by_id(id)`；`try_skill()` 保留为兼容旧接口（按 `active_skill`）。
- `setup()` 连接 HUD 新信号 `skill_slot_pressed(slot)` → `try_skill_slot(slot)`（旧的 `skill_pressed`/`parry_pressed`/`skill_selected` 连接保留）。
- `_update_skill_hud()` 改为给 HUD 传 3 个槽位数据 `[{slot,id,name,unlocked,cd_left,cd_max}]` → `hud.set_skill_bar(slots)`（每帧刷新冷却倒计时）。
- 键盘：`K / Shift / 1` = 技能按钮 1；`L / 2` = 按钮 2；`X / U / 3` = 按钮 3；`J / 空格 / Z` 攻击、`R` 换弹保持。移除旧的 Q/E 切换与 4–6 直选（`select_skill` 方法仍保留给脚本/旧测试）。
- 自动游玩 `_auto_try_skill()` 改为遍历 3 个槽位，按原条件依次尝试（群体回血低血、火球射程内、旋风斩/镜霜新星范围、镜光护体低血），跳过震刀（震刀仍走自动弹反逻辑）。

### 3) `ActionHUD` 王者荣耀式布局（`scripts/ui/action_hud.gd`）
- 移除旧的单个技能按钮 + `SkillChip_<id>` chips。
- 保留右下角 164px 大攻击键；新增 3 个 112px 圆形技能按钮 `Btn_skill1/2/3`：
  - 位置（1280×720）：按钮 1 `(871,526)`（攻击键左侧）、按钮 2 `(924,393)`（左上）、按钮 3 `(1046,317)`（上方偏左），弧形围绕攻击键，互不重叠；兼容保留 `_btn_skill` / `_btn_parry` 指向按钮 1。
- `set_skill_bar(slots)` 替代旧 `set_skill_state`；每个按钮显示：技能名（就绪）、`名称\nx.xs`（冷却中，变暗）、`未解锁`（锁定）、`空`（空槽）；长英文名自动缩小字号（20/18/16/13/11）；`_process` 中按 就绪/冷却/锁定或空 区分脉动亮度。
- 新增信号 `skill_slot_pressed(slot: int)`；`_input` 原始触摸兜底检查大攻击键 + 3 个技能按钮；`_on_locale_changed` 按技能 id 重译名称。
- 弹药标签移到 `(1000, 268)`，避开技能按钮弧线。

### 4) `SkillsPanel` → 技能设置（`scripts/ui/skills_panel.gd`）
- 沿用原三栏布局/样式（左技能列表、中详情、右分类 + 返回）；状态面板里的入口文字改为「技能设置」（`ui.hub.skills`，英文仍 `Skills`）。
- 左侧 6 个技能行右侧显示「按钮 1/2/3」（已装配，金色）或「未装配」/ `Lv.n 解锁`；未解锁不可装配。
- 中间详情底部把原来的「设为当前技能」改为「装配到技能按钮：」+ 3 个槽位按钮（`Btn_Slot_1/2/3`），显示每个按钮当前的技能；点击把当前选中技能装到该按钮（已装在其他按钮会自动交换）；当前技能所在槽位金色高亮。
- 保留 `open/close/is_open/closed` 与 ESC 关闭。

### 5) i18n（`tools/i18n_src/ui_additions.json` → `merge_i18n.py`）
- 新增：`ui.skills.assign_label`、`ui.skills.slot_btn_fmt`、`ui.skills.equipped_slot_fmt`、`ui.skills.not_equipped`、`ui.skills.assign_hint`；覆盖 `ui.hub.skills`（技能设置 / Skills）；更新 `ui.skills.hint`、`ui.skills.active_hint` 文案。
- 合并后 zh_CN/en 各 1284 key。

### 6) 测试与调试
- 新增 `--ui-test=skilltest`（已登记 `tools/pipeline.py` 的 `UI_TESTS`/`UI_PASS`）：
  - Lv1 只有震刀在按钮 1、其余为空；未解锁不能装配；
  - Lv8 自动填满 3 按钮；替换/交换/查询；`skill_slots` 存档往返；旧档缺字段自动补前 3 个；
  - HUD 3 按钮命名/尺寸/弧形布局/互不重叠/不超出屏幕；文字/冷却/空槽/未解锁；原始触摸点击 emit `skill_slot_pressed`；
  - 技能设置面板 3 个槽位按钮装配与交换、关闭。
- 更新 `--ui-test=v20test`：`SkillChip_*` 断言改为 `Btn_skill1/2/3`；增加槽位交换/拒绝/存档往返/旧档兼容与「HUD 按钮 2 点击施放火球」断言。
- 顺手修复：`main._on_leveled_up` / `_on_teammate_leveled_up` 在启动调试 `--debug-level` 时 `dialogue`/UI 尚未创建的空引用；`current_stage == ""` 时不再排升级旁白（避免 `--stage=hall --panel=skills` 截图被升级对话挡住）。

## 验证记录（开发侧）
- `zcode-python tools/validate.py`：**PASS**（74 脚本 / 67 JSON / UI 1284×2 / 对白 4313×1；assets 10.2MB + build 210.7MB = 220.9MB）。
- 专项自测（headless）：
  - `--ui-test=skilltest`：**UI_TEST skilltest OK**（zh_CN 与 `--locale=en` 均通过）
  - `--ui-test=v20test`：**UI_TEST v20test OK**（zh_CN 与 `--locale=en` 均通过；测试前临时关闭了本地 `settings.cfg` 的调试作弊开关，测完已还原原设置）
  - `--ui-test=weapontest` / `dungeonflow` / `saveflow`：均 OK
- 真实窗口截图（ANGLE）：
  - `docs/reports/v24_dungeon_hud.png`（中文 HUD：大攻击键 + 3 技能按钮弧形）
  - `docs/reports/v24_dungeon_hud_en.png`（英文 HUD：Parry / Fireball / Healing Wave）
  - `docs/reports/v24_skills_panel.png`（技能设置面板：按钮 1/2/3 装配）
  - `docs/reports/v24_skills_panel_en.png`（英文面板）

## 备注/假设
- 布局按《王者荣耀》默认操作：右下大攻击键 + 左侧/左上/上方 3 个技能键（一技能在左、二技能左上、三技能在上）；未另设「补刀/推塔」小键。
- 没解锁满 3 个技能时，空槽显示「空/Empty」；升级解锁的新技能自动填进空槽。技能装配没有「清空」按钮（3 个槽位自动尽量填满已解锁技能，玩家通过装配/交换更换）。
- 版本号仍为 `2.3`（`project.godot`），未导出 APK / Windows、未 push；待作者验收后如需发版再升版本号打包。
- 旧的 `--ui-test` 相关文档（`docs/design/2026-12-25-v1.20-战斗成长装备系统*`）保留为历史记录；最新玩法以 `docs/design/游戏完整流程.md`、`AGENTS.md` 本节与 `交接文档.md` 为准。
