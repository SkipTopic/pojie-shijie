# Step 45 · 调试菜单扩展（跳到周末 / 跳过当前日期 / 无限金钱 / 无限血量）+ 设置内调试入口（2026-12-23）

> 作者口述需求：① 主菜单 debug 菜单增加「直接跳转到星期六」以便测试周末；② debug 菜单增加「当开始新游戏时金钱无限、血量无限」的选项，方便后续测试；③ 进入游戏后的设置面板（语言切换旁边）增加一个 debug 菜单，作用与主菜单 debug 完全相同、界面一模一样，并在其中增加「跳过当前日期」（例如直接跳到第二天 / 第三天）和「无限血量」；④ 反馈周日只能去买花然后直接跳到下周一，「好像没有把整个城市做出来」。

## 1. 调试菜单（共用组件 `DebugMenu`）

新增 `scripts/ui/debug_menu.gd`（`class_name DebugMenu`），主菜单左上 `debug` 与游戏内「设置 → 调试」共用同一套界面/功能：

- **章节直达**：沿用 6 个入口（0 序章 / 1 第一天 / 2 第一章 / 3 第二章 3/2 / 4 第三章 5/1 / 5 终章 11/1）。
- **周末跳转**：`跳到星期六`、`跳到星期日` —— 跳到当前日期之后最近的一个周六/周日（主菜单从 2009-03-01 之后找第一个；3/7 周六、3/8 周日）；进入目标日期开头（主菜单跳转 = 新开局状态 `_prep_story_state`；游戏内跳转 = 保留当前存档进度）。
- **跳过当前日期（仅游戏内显示）**：`明天 +1` / `后天 +2` —— 按日历推进到当前日期 +1/+2 天开头（`_debug_goto_date`：关设置面板、停 StoryDirector、清场景、`_enter_day(target)`）；面板底部显示 `当前日期：…`。
- **作弊开关**：`金钱无限` / `血量无限`（按钮文字显示 开/关，开启时金色高亮）。切换立即写入 `Settings`（`user://settings.cfg` 的 `[debug] infinite_money / infinite_hp`，跨启动保留），并调用 `GameState.sync_debug_cheats()` 即时生效；`GameState.reset()`（开始新游戏/章节选择/返回主菜单重开）与 `from_dict()`（读档）都会再次套用，因此主菜单开启后「开始新游戏」直接金钱无限 + 血量无限。
- **界面一致**：主菜单 debug 面板与游戏内设置「调试」面板尺寸/位置（640 宽，`(24,84)`）、按钮样式、章节/周末/作弊按钮完全一致；游戏内版本多一行「跳过当前日期」和底部当前日期。

### 主菜单 / 设置接入

- `TitleMenu`：新增信号 `debug_saturday_requested / debug_sunday_requested / debug_cheat_toggled(kind,on)`；`_build_debug_panel()` 改为止创建 `DebugMenu(in_game=false)`；`refresh_debug()` 刷新开关状态。`--title-debug` 行为不变。
- `SettingsPanel`：语言按钮旁新增「调试」按钮（位于 English 右侧，`Btn_Debug`）；点击后展开同一个 `DebugMenu`（`in_game = not _from_title`；主菜单设置里打开时与主菜单 debug 一致，无跳过日期）；关闭调试菜单回到设置面板；`ESC` 先关调试再关设置；新增信号 `debug_chapter_requested / debug_saturday_requested / debug_sunday_requested / debug_skip_days_requested / debug_cheat_toggled`。新增 `open_debug()` 供 `--panel=settings --tab=debug` 截图/调试。

### 作弊实现（`Settings` + `GameState`）

- `Settings`：新增 `debug_infinite_money`、`debug_infinite_hp`（加载/保存于 `settings.cfg` 的 `[debug]`），`set_debug_cheat(kind, on)`。
- `GameState`：新增 `debug_infinite_money / debug_infinite_hp`、`DEBUG_INFINITE_MONEY=99999`、`sync_debug_cheats()`：
  - 金钱无限：开启后 `currency` 至少 99999，`add_currency(-n)` 扣款后自动补回 ≥99999（商店/超市/车票等照常购买）；
  - 血量无限：`damage_player()` 返回 0 且 HP 保持满值，`add_stat("hp", …)` 保持满血（ActionCombat 基于 `GameState.damage_player`，所以实时战斗不再掉血）。
- 作弊开关不进存档结构（`to_dict` 不加字段），由 `Settings` 持久化并在 `reset / from_dict` 套用。

### main.gd

- `_ready` 调 `GameState.sync_debug_cheats()`；接入 TitleMenu / SettingsPanel 的调试信号。
- 新增：`_on_debug_chapter_requested`（游戏内先关面板/停剧情再走 `_start_chapter`）、`_on_debug_cheat_toggled`、`_refresh_debug_menus`、`_on_debug_jump_saturday/_sunday`、`_debug_jump_to_weekday`、`_next_weekday_after`、`_on_debug_skip_days`、`_debug_goto_date`、`_close_settings_for_debug`、`_reset_daily_runtime_state`；`_on_chapter_selected` 抽出 `_start_chapter(idx)` 供主菜单与游戏内调试共用。
- `_debug_open_panel("settings")` 支持 `--tab=debug` 直接打开调试子菜单。

## 2. 周日「只能买花然后跳到下周一」的原因（未改剧情）

- 2009-03-08 是**妇女节关键日**（`flow_vol1.json` 的 `c2_02`）：教室领摸底考成绩 → 校门口花店买康乃馨 → 回家晚饭 → `finish_day` 进入 3/9 周一，所以看起来只有「买花」。
- 城市探索（临江地图 → 超市/广场/公园 3D、街坊 NPC 日期对话）只在**非关键日的周日**自由活动里出现（如 3/15 周日）；按现行校历规则「周一至周六上课、周日自由活动」，3/7 周六是上学日，3/8 周日又恰好是关键日，因此第一个周末看不到城市。
- 本次未改 3/8 关键日剧情（遵守「没有口述的剧情不要制作」）；调试菜单新增的「跳到星期日 / 跳过当前日期」可直达 3/15 自由周日测试城市（3/8 关键日 → 在设置调试里再点「跳到星期日」→ 3/15）。是否把城市/3/8 买花后的自由探索进一步扩展，待作者确认。

## 3. 自检（`--ui-test=debugtest`）

新增 `main.gd` `_debug_debug_menu_test()`（`--ui-test=debugtest`）覆盖：
1. 主菜单 debug 图标/按钮：章节 0..5、跳到星期六、跳到星期日、金钱无限、血量无限、关闭；主菜单不含跳过日期按钮。
2. 点击切换无限金钱/血量：`Settings` 与 `GameState` 同步；`damage_player(50)` 返回 0 且 HP 满；`add_currency(-20)` 后仍 ≥99999。
3. 主菜单「跳到星期六」→ 2009-03-07 3D 清晨家（周六按校历为上学日，`_daily3d_phase="home_morning"`）；重置后作弊仍生效（新游戏金钱/血量无限）。
4. 游戏内设置「调试」：`in_game=true`，含 `Btn_Skip1/Btn_Skip2/DebugDate`，与主菜单同一 DebugMenu。
5. 跳过 +1 → 3/8 关键日（`STAGE_STORY`、`story.active`）；再跳过 +2 → 3/10 普通上学日 3D（`story` 已停、设置面板已关）。
6. 跳到星期日 → 3/15 自由周日（`weekend_morning`、`weekday=7`、临江地图 `town` 选项存在）。
7. 游戏内章节直达 → 3/2 章节起点。
8. 测试结束恢复 `Settings` 作弊开关原值（避免污染 settings.cfg）。

## 4. 验证记录

- `--ui-test=debugtest` → `UI_TEST debugtest OK`（zh_CN 与 `--locale=en` 均通过；测试后已复位 zh_CN）
- `--ui-test=titleflow` → `TITLE_TEST titleflow OK`
- `--ui-test=hubflow` → `UI_TEST hubflow OK`
- `--ui-test=saveflow` → `UI_TEST saveflow OK`
- `--ui-test=rigtest` → `RIG_TEST OK`（回归）
- `zcode-python tools/pipeline.py check`：hygiene / data / check_story_data / validate 脚本/数据/i18n/冒烟通过（69 脚本 / 65 JSON / **UI key 963×2** / 对白 3667×1）；仅既有 `size` FAIL（build/ 历史 1649.6MB > 1GB，未删旧包）
- 真实窗口截图（`opengl3_angle`）：`docs/reports/v112_title_debug.png`（主菜单 debug：章节 + 跳到星期六/日 + 金钱/血量开关）、`docs/reports/v112_settings_panel.png`（设置面板语言旁「调试」按钮）、`docs/reports/v112_settings_debug.png`（游戏内设置调试：同一界面 + 跳过当前日期 + 当前日期）
- 未 bump 版本号、未导出 APK/Windows、未 push（等作者验收/指令）

## 5. 改动文件

- 新增 `scripts/ui/debug_menu.gd`（+ `.uid`）
- `scripts/ui/title_menu.gd`、`scripts/ui/settings_panel.gd`
- `scripts/autoload/settings.gd`、`scripts/autoload/game_state.gd`
- `scripts/boot/main.gd`（接线 + 跳转/作弊 + `--ui-test=debugtest` + `--tab=debug`）
- `tools/i18n_src/ui_additions.json`、`data/i18n/zh_CN.json`、`data/i18n/en.json`（+12 key）
- `docs/design/游戏完整流程.md`、`AGENTS.md`、`交接文档.md`、本文件
- 截图与 `.import`：`docs/reports/v112_title_debug.png`、`v112_settings_panel.png`、`v112_settings_debug.png`（及 step44 三张截图的 `.import`）
