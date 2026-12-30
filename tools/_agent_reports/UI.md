# UI 交付报告（v2.4 评审实施 · 界面子代理）

> 基线 `story-redesign`；只写了 §2 所有权清单内的文件，未运行 Godot / pipeline / validate / 烘焙 / git。

## 完成清单（对照 §1/§4）

### 条目 11 · 收藏册（相册 / 临江年鉴 / 武器架）
- `scripts/ui/collection_panel.gd`（**新建**，`class_name CollectionPanel extends CanvasLayer`，`layer = 38`）
  - API：`signal closed`、`open(tab := "")`（tab 可传 `album`/`yearbook`/`weapons`，空串保留当前页）、`open_tab(tab)`、`close()`（末尾 `closed.emit()`）、`is_open()`、`select_tab(tab)`、`select_date(ds)`、`tab_id()`、`selected_date()`、`clear_cache()`；`_ready` 连 `Loc.locale_changed`、`GameState.inventory_changed`（打开时重建）。
  - **相册**：4 格 2×2（`photo_family` / `photo_tanabata` / `photo_festival` / `plush_bear`）。已获得（`GameState.has_item(id)`）：像素图标 `UiKit.item_icon_texture("photo"|"bear")` + `item.<id>.name` + `collect.album_owned` 小标 + `item.<id>.desc`；未获得：灰色「？」+「？？？」+ `collect.album_locked`。顶部进度 `collect.album_progress_fmt`（{n}/{total}）。
  - **临江年鉴**：读 `data/daily/city_2009.json`（254 天）；只列 `date <= TimeSystem.date_str()` 的日期（升序），左侧 `ScrollContainer` 每行「`YYYY-MM-DD` · 城市一句」，默认选中并滚到底部（今天 / 今天往前最近一条）；顶部进度 `collect.yearbook_fmt`（`{n}/254`）。右侧详情：`YYYY-MM-DD　周X` + 节日/节气/假日 tag（`TimeSystem.event_name` + `event.<tag>` 翻译）+ 城市气息 + 校园一句 + 提示。文本取法与 `DailyLoopUI._daily_line_at` 完全一致（先 `daily.<date>.<field>` i18n key，缺失回退 `speaker（place）：text`）。
  - **武器架**：`GameState.weapon_ids()`（15 把，文件序）两列网格；每格：图标（melee→`blade` / ranged→`pistol`）+ `weapon.<id>.name` + 状态：`GameState.own_weapon(id)` → `collect.weapon_owned`；否则 `data/shops.json` 的 `hall_shop` 有售 → `collect.weapon_shop`；否则 `collect.weapon_missing`。顶部 `collect.weapons_fmt`（{n}/{total}）。
  - 关键节点名（供测试）：`CollectionRoot`、`Tab_album` / `Tab_yearbook` / `Tab_weapons`、`BtnBack`、`ProgressLabel`、`AlbumCard_<id>`、`AlbumIcon_<id>`、`AlbumName_<id>`、`AlbumDesc_<id>`、`YearScroll`、`YearList`、`YearRow_<date>`、`YearbookDetailPanel`、`YearDetailDate/City/School/Tag`、`WeaponRackPanel`、`WeaponRow_<id>`、`WeaponIcon_<id>`、`WeaponName_<id>`、`WeaponStatus_<id>`。
- `scripts/ui/status_hub_panel.gd`：`TILES` **新增第 8 块** `{"id":"collection","key":"ui.hub.collection","rect":Rect2(356,470,196,150),"fsize":30}`（左下空档，与其余 7 块初始 rect 不重叠；`Tile_collection`）。**未动 `compendium`、未创建 `mystery`**；游走/互斥/避让返回键逻辑自动覆盖第 8 块。
- `scripts/ui/ui_kit.gd`：新增 `ICON_ITEM_PHOTO`（白框拍立得 + 小太阳 + 远山）、`ICON_ITEM_BEAR`（圆耳 + 脸 + 鼻嘴镂空）两个 14×14 像素图案；`ICON_ITEM_MAP` 追加 `"photo"`、`"bear"`。其它函数未动。

### 条目 12 · 套圈小游戏 + 公园喂猫
- `scripts/ui/ring_toss.gd`（**新建**，`class_name RingTossGame extends CanvasLayer`，`layer = 39`）
  - API：`signal finished(prize_id: String)`（`prize_id ∈ coins/coffee/plush_bear/none`）、`open()`、`close()`、`is_open()`、`state()`、`best_prize()`、`throws_done()`、`throw_now()`（按钮与测试共用，停下指针结算当前投）。
  - **规则（本代理设计）**：共 **三投，取最好一次**（`plush_bear > coffee > coins > none`）；指针在 960px 奖区条上往返（速度 380/425/470 px/s 逐投加快，起点/方向每投随机）。奖区从左到右：`coins 264 | coffee 144 | plush_bear 144 | coffee 144 | coins 264` → **coins 55% / coffee 30% / plush_bear 15%**，大奖居中更窄。点「掷！」（`minigame.ringtoss.throw`）停下 → 落在奖区即得该奖，显示「第 n/3 投」与已投出列表。
  - **结算**：三投投满 → 结果横幅显示约 1.4s → 自动 `close()` → `finished.emit(best)`；提前点「收手离开」（`minigame.ringtoss.close`）或 ESC → 立即按已投出最好成绩结算（一投未投 = `"none"`）。`close()` 永远不重复发 `finished`；`finished` 发出前面板已不可见（与 main 的 `_on_ring_toss_finished`：`set_panel_open(false)` + 发奖 + toast + `_unlock_player()` 顺序兼容；main 处理器里再调 `close()` 是 no-op）。
  - **不修改 GameState**：发奖、首次赢 `plush_bear` 判定、每日一次门控全部由 main 负责。
  - 关键节点名：`RingTossRoot`、`StallPanel`、`Zone_<prize>_<x0>`、`Pointer`、`BtnThrow`、`BtnLeave`、`ProgressLabel`、`HistoryLabel`、`ResultPanel`、`ResultLabel`。
- `scripts/stages/town_life_stage.gd`（未重烘任何 `.tscn`；道具全部 `_setup_runtime()` 运行期生成，`bake_skip_runtime=true` 自动跳过）
  - `LOC_CFG.plaza`：`action_kind` `"walk"` → **`"ring_toss"`**，`action_pos = Vector3(-2.4, 0.0, 1.95)`（半径 1.35 不变）。
  - `LOC_CFG.park`：`action_kind` `"walk"` → **`"feed_cat"`**，`action_pos = Vector3(-3.6, 0.0, 2.95)`（半径 1.3 不变）。
  - `_setup_v24_plaza_props()`（plaza）：**套圈摊**（中心 `(-2.4, 1.01)`，正面朝南：木桌 + 红布 + 四杆红白条纹遮阳棚 + 红招牌「套圈摊」+ 3 根木桩/竹圈 + 桌面奖品样品（小熊/咖啡/镜币摞）+ 暖光灯泡与补光）＋障碍 `Rect2(-3.3, 0.62, 1.8, 0.78)`；**世博横幅**（市政楼西翼立面、绿篱上方与窗台之间：`2.6×0.24` 红条 + `Label3D`「喜迎世博 2010 · 临江」，`Loc.font()`、`pixel_size = 0.0085`、fsize 20；en 文案 `Expo 2010 · Linjiang`）。标记节点 `RingTossStall`。
  - `_setup_v24_park_cat()`（park）：**长椅前橘猫**（球体拼装造型，抄学校中间花园小猫存档点，去掉项圈/「喵～」气泡/存档交互）+ 小垫子 + 猫食盆/猫粮 + 头顶小名牌「小橘猫」；障碍 `Rect2(-3.88, 2.02, 0.56, 0.56)`；节点 `ParkCat`。**不涉及存档**（纯喂猫）。
  - 运行期 3D 标签文案走 i18n：`town.ring_toss_sign`、`town.park_cat_label`、`town.expo_banner`。

### 条目 6 · 父母心结提示（`scripts/ui/social_panel.gd`）
- 选中 `lin_yue` / `su_qing` 时在好感行下追加 `HeartHint`（`UiKit.make_wrap_label`，fsize 17，宽 508）：`GameState.heart_unlocked(id)` 真 → `ui.social.heart_unlocked`（暖金色）；假 → `ui.social.heart_locked`（灰蓝色）。其它角色不加。
- 腾位置的两处布局微调（文案未改）：bio 换行标签高度 250→236；好感行 y 300→262。心结行 y=298、高 52（bio_box 高 356 内）。

### 条目 15 · 文案卫生
- `agent_add_ui.json` 覆盖两条既有 key：
  - `ui.title.footer`：`移动版 v2.4 ｜ 2009 · 临江 ｜ 720P 横屏`
  - `ui.title.ch5`：`终章 · 11月1日 ｜ 17 岁生日与七日闭镜`

### 条目 14 · 时代彩蛋（可选）
- 广场世博横幅（上述，运行期生成 + i18n）。

---

## 数据 / 接线请求（主代理逐条做）

1. **`_build_ui()` 实例化两个新节点**（目前 main 里 `collection_panel` / `ring_toss_game` 仍为 null）：
```gdscript
	collection_panel = CollectionPanel.new()
	collection_panel.name = "CollectionPanel"
	add_child(collection_panel)
	collection_panel.closed.connect(_on_sub_panel_closed.bind("collection"))

	ring_toss_game = RingTossGame.new()
	ring_toss_game.name = "RingTossGame"
	add_child(ring_toss_game)
```
   - `_sub_panel_by_id("collection")` 与 `_on_hub_tile_requested` / `_on_sub_panel_closed` 你已接好；`collection_panel.open()` 有默认参数，`panel.call("open")` 可直接调用。
   - `_open_ring_toss_game()` / `_on_ring_toss_finished()` 你已接好（`finished` 懒连接）；本游戏结算时会先 `close()` 再 `emit finished`，所以 main 那里无需再调 `ring_toss_game.close()`（调了也无害）。
2. **hub tile 断言（测试）**：现有断言只查 `Tile_compendium` 存在 / `Tile_mystery` 不存在，**无需改动**；若要覆盖新格子可加：
   - `status_hub.find_child("Tile_collection", true, false) != null`
   - `_on_hub_tile_requested("collection")` → `collection_panel.is_open() and _active_panel == "collection"`；`collection_panel.close()` → 回到 `status_hub`。
   - 可测：`collection_panel.open("yearbook")` → `_selected_date == TimeSystem.date_str()`、`ProgressLabel` 含 `/254`；`collection_panel.open("weapons")` → 15 个 `WeaponRow_*`；`GameState.add_item("photo_family", 1)` 后相册出现 `AlbumIcon_photo_family`。
3. **调试入口（可选）**：
   - `_debug_open_panel` 的默认 `_` 分支已能把 `--panel=collection` 路由到 `_on_hub_tile_requested("collection")`；若要 `--panel=collection --tab=yearbook|weapons` 生效，在 `_` 分支加：
     ```gdscript
     if panel_name == "collection" and _debug_tab != "":
         collection_panel._tab = _debug_tab
     ```
     （或直接 `collection_panel.open("yearbook")` / `select_tab()` / `select_date("2009-03-05")`。）
   - 可加 `--stage=ring_toss`：`_lock_player(); top_menu.set_panel_open(true); ring_toss_game.call("open")`（调试脚本退出前记得 `ring_toss_game.close(); _unlock_player()`，或直接 `throw_now()`×3 等 1.5s 自动结算）。
4. **`_do_town_action` 分支**：你的 `feed_cat`（eq+2 + `town.fed_cat`）与 `ring_toss`（每日 flag → `_open_ring_toss_game()` → `finished` 结算）与本交付完全对齐。补充说明：
   - 目前 `ring_toss` 分支没有镜币检查/扣费；`town.no_money_ringtoss`（镜币不足）已写进 `agent_add_ui.json`，若你决定收门票（建议 10 镜币）可在 `_do_town_action("ring_toss")` 里先判断 `GameState.currency < 10` → `_toast_line(Loc.t("town.no_money_ringtoss")); return`（不设 daily flag），否则 `GameState.add_currency(-10)` 再 `_open_ring_toss_game()`。
   - `town.ring_toss_done` 目前是通用文案「套圈摊的奖品已经结算了。」（因你按任一 prize 统一 toast）；若想按奖品分文案可改用 `finished` 的 prize_id 在 main 里拼，我未改你的结算。
   - 「首次赢 `plush_bear`」判定保持你现有逻辑（`got_plush_bear` flag + `add_item("plush_bear", 1)`，否则折 20 镜币）。
5. **新道具**：`photo_family/photo_tanabata/photo_festival/plush_bear` 已在 `data/items.json`（icon `photo`/`bear`）与 i18n `item.<id>.name/desc` 就位（只读确认）；本代理未改 items。
6. **i18n 合并**：把 `tools/i18n_src/agent_add_ui.json` 并入 `tools/i18n_src/ui_additions.json` 后跑 `merge_i18n.py`。其中 `ui.title.footer`、`ui.title.ch5` **覆盖**旧值（条目 15）。
7. **`--check-spawns` / MAP_AUDIT / teleporttest**：plaza/park 的 `action_pos` 已按 `_audit_reachable`（0.25m 网格 + 0.28 半径）复刻验证可达（见自检）；运行期 `obstacles.append` 发生在 `add_child(st)` 的 `_ready/bind_baked` 里，`_setup_player(st, …)` 读到的 `st.obstacles` 已含新障碍。

---

## i18n key 清单（`tools/i18n_src/agent_add_ui.json`，42 条，均 zh/en）

- 收藏册：`ui.hub.collection`、`collect.tab_album`、`collect.tab_yearbook`、`collect.tab_weapons`、`collect.album_locked`、`collect.album_owned`、`collect.album_progress_fmt`、`collect.yearbook_fmt`、`collect.yearbook_hint`、`collect.yearbook_empty`、`collect.weapon_owned`、`collect.weapon_shop`、`collect.weapon_missing`、`collect.weapons_fmt`
- 面板：`ui.social.heart_unlocked`、`ui.social.heart_locked`
- 小游戏：`minigame.ringtoss.title`、`minigame.ringtoss.hint`、`minigame.ringtoss.throw`、`minigame.ringtoss.again`、`minigame.ringtoss.prize_coins`、`minigame.ringtoss.prize_coffee`、`minigame.ringtoss.prize_bear`、`minigame.ringtoss.prize_none`、`minigame.ringtoss.close`、`minigame.ringtoss.throw_fmt`、`minigame.ringtoss.throw_done`、`minigame.ringtoss.history_fmt`、`minigame.ringtoss.history_none`、`minigame.ringtoss.result_fmt`、`minigame.ringtoss.result_none`、`minigame.ringtoss.result_wait`
- 城镇：`town.action.ring_toss`、`town.action.feed_cat`、`town.ring_toss_done`、`town.fed_cat`、`town.no_money_ringtoss`、`town.ring_toss_sign`、`town.park_cat_label`、`town.expo_banner`
- 标题：`ui.title.footer`（覆盖）、`ui.title.ch5`（覆盖）

（`collect.album_owned / album_progress_fmt / yearbook_hint / yearbook_empty / weapons_fmt`、`minigame.ringtoss.throw_fmt / throw_done / history_fmt / history_none / result_fmt / result_none / result_wait`、`town.ring_toss_sign / park_cat_label / expo_banner` 为规范清单之外、本代理顺手补的配套 key，均 zh/en 双语。）

---

## 索引平移记录
- **未改**任何对白 JSON / flow JSON，不涉及对白英文索引平移。
- UI key：新增 42 条（zh/en），覆盖既有 2 条（`ui.title.footer`、`ui.title.ch5`）。

---

## 自检结果
- `agent_add_ui.json`：Python `json.load` 通过；42 条 zh/en 全非空；zh/en 占位符集合一致（`{n}` `{total}` `{list}` `{prize}`）。
- 静态 key 审计（`Loc.t("…")` / `Loc.tf("…")` 字面 key）：5 个脚本全部命中 `data/i18n/zh_CN.json` 或 `agent_add_ui.json`；动态前缀 `collect.tab_*` / `minigame.ringtoss.prize_*` / `item.*` / `weapon.*` / `event.*` 已枚举核对全覆盖（`weapon.*.name` 15/15、`item.*` 4×2、`date.weekday.1..7`、`event.*` 29/29）。
- `zcode-python tools/check_story_data.py` → `errors=0 warnings=0`（flows days=52 / dates=52）。
- 启发式代码检查（Python）：6 个文件无重复 `func` 名、括号配平、全部 Tab 缩进；新增像素图案两枚均 14 行 ×14 列。
- 可达性复核（Python 复刻 `main._audit_reachable`：0.25m 网格 BFS、半径 0.28、`Rect2.grow` 障碍）：
  - plaza（按 `town_plaza.tscn` 现有 21 个 obstacles + 新摊 `Rect2(-3.3,0.62,1.8,0.78)`）：spawn→exit ✓、spawn→action_pos(-2.4,1.95) ✓、4 个 NPC 均在半径 2.1 内可搭话 ✓、新障碍不含任何 NPC ✓；action 圈与最近 NPC（`npc_grandpa_kid`(-2.4,3.35)）中心距 1.40 > 1.35（不会让 NPC 位置落在套圈圈内）。
  - park（`town_park.tscn` 4 个 obstacles + 猫 `Rect2(-3.88,2.02,0.56,0.56)`）：spawn→exit ✓、spawn→action_pos(-3.6,2.95) ✓、3 个 NPC 可搭话 ✓、猫障碍不含 NPC ✓。
- **未运行** Godot / pipeline / validate / 烘焙 / git（规范 §0 禁止）。

---

## 未完成 / 放弃项及原因
1. **`minigame.ringtoss.again` 未做成按钮**：main 的 `_on_ring_toss_finished` 在 `finished` 后即解锁玩家并恢复顶部图标，且 `_do_town_action` 用 `town_plaza_<date>` 每日一次门控；按任务说明「`close()` 在结算完自动调用并发 `finished`」实现为「三投完 → 结果横幅停留 1.4s → 自动 close + finished」。若日后想支持「同一天内反复玩/再来一次」，需要 main 改成在面板关闭时才结算，可再回来加按钮。
2. **3D 运行期标签的语言切换**：套圈摊 / 小橘猫 / 世博横幅的 Label3D 用 `Loc.font()` + `Loc.t()` 在生成时取当前语言；游戏中途切语言不会刷新已生成的 3D 标签（与现有运行期 Label3D 一致；重进场景即刷新）。
3. **未重烘 `town_plaza.tscn` / `town_park.tscn`**：所有新道具与障碍都在 `_setup_runtime()` 运行期生成/追加，烘焙场景保持原样（`tools/bake_town_scenes.gd` 重烘也不会包含它们，无需担心被覆盖）。
4. **`town.action.walk` / `town.walked_plaza` / `town.walked_park` / main 的 `"walk"` 分支**：保留未删（§0.4 不删除既有内容）；规则上不再有入口触发。
