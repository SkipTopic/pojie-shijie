# v2.7 统一面板基类 BasePanel + 确认框 ESC 冲突修复（子代理报告）

> 范围：新增 `scripts/ui/base_panel.gd`；修改 `scripts/ui/confirm_dialog.gd` 与 8 个面板
> （`settings_panel.gd` / `backpack_panel.gd` / `status_panel.gd` / `weapon_panel.gd` /
> `skills_panel.gd` / `party_panel.gd` / `quest_panel.gd` / `status_hub_panel.gd`）。
> 未改 `main.gd`、未改其它面板、未运行 Godot / 未烘焙 / 未提交。以下内容供主代理接线与后续转换参考。

---

## 1. BasePanel（`scripts/ui/base_panel.gd`）

`class_name BasePanel extends CanvasLayer`

### 1.1 统一职责
- **层级/显隐**：默认 `layer = 38`（常量 `PANEL_LAYER`；子类可在 `_init()` 里写 `layer = 40`，或声明同名常量 `PANEL_LAYER`——基类用 `get_script_constant_map()` 解析，最稳妥仍是 `_init` 里直接改 `layer`）；`_ready()` 置 `visible = false`。
- **打开状态**：`var _open := false`、`func is_open() -> bool`（保留旧内部字段名 `_open`，测试/外部直接访问不受影响）、`signal closed`（子类**不要**再声明 `signal closed`）。
- **关闭**：`close()` —— 未打开时无操作；顺序 `_open=false → visible=false → _on_closed() → closed.emit()`（与旧各面板一致，状态清理在发信号前）。
- **语言切换**：`_ready()` 里 `Loc.locale_changed.connect(_on_locale_changed)`（带 `is_connected` 去重，基类只连一次）；默认 `_on_locale_changed(_loc)`：`if _open: _rebuild()`。
- **ESC 统一处理（`_input`）**：
  ```gdscript
  func _input(event: InputEvent) -> void:
      _handle_cancel_event(event)

  func _handle_cancel_event(event: InputEvent) -> bool:
      if not _open or not visible:
          return false
      if not _is_cancel_event(event):
          return false
      if escape_blocked or ConfirmDialog.is_any_open():
          return false          # 不 set_input_as_handled → 让 ConfirmDialog 处理 ESC
      get_viewport().set_input_as_handled()
      _on_escape()
      return true
  ```
  - `_is_cancel_event`：`InputEventKey` 需 `pressed && !echo`，满足 `keycode == KEY_ESCAPE` 或 `is_action_pressed("ui_cancel")`；也兼容 `InputEventJoypadButton` / `InputEventAction` 的 `ui_cancel`。行为与旧的 `event.keycode == KEY_ESCAPE` 完全向后兼容（ESC 键一定命中）。
  - `escape_blocked`：基类成员变量（`var escape_blocked := false`），运行期可由 main 临时置位（SavePanel 后续转换时删掉自己的同名变量）。
  - `visible == false` 时不响应 ESC（覆盖 StatusHubPanel `hide_for_sub()` 期间隐藏但 `_open` 仍为 true 的语义）。
  - **确认框优先**：`ConfirmDialog` 比面板先加入 main（main.gd ~405 行，面板 ~424+），Godot `_input` 逆树序会先到面板；现在面板发现 `ConfirmDialog.is_any_open()` 就返回、不标记事件已处理，随后 ConfirmDialog `_input` 收到 ESC → 走取消 → `set_input_as_handled()`，面板保持打开。

### 1.2 可覆盖钩子（全部可选）
| 钩子 | 何时调用 | 默认行为 |
|---|---|---|
| `_on_panel_ready()` | 基类 `_ready()` 末尾（连接 GameState 信号等） | 空 |
| `_on_opened()` | `_show_panel()` 内，`_rebuild()` 之前 | 空 |
| `_on_closed()` | `close()` 内，`closed.emit()` 之前 | 空 |
| `_on_escape()` | ESC 被确认消费后 | `close()` |
| `_on_locale_changed(_loc: String)` | `Loc.locale_changed` | `if _open: _rebuild()` |
| `_rebuild()` | 子类实现 | 空 |

受保护 helper：`_show_panel()`（`_open=true; visible=true; _on_opened()`）、`_hide_panel()`（仅 `visible=false`，不改 `_open`）。

### 1.3 子类写法模板
```gdscript
class_name FooPanel
extends BasePanel
## 保留自己原有的 signal（closed 由基类提供，不要重复声明）

signal foo_requested

var _root: Control = null
var _msg := ""

func _on_panel_ready() -> void:            # 可选：额外信号连接
    if not GameState.inventory_changed.is_connected(_on_inv):
        GameState.inventory_changed.connect(_on_inv)

func open(arg := 0) -> void:               # 保留原有 open 签名
    _msg = ""
    # 这里做原有 open 的状态初始化
    _show_panel()
    _rebuild()

func _on_closed() -> void:                 # 可选：旧 close() 里的状态清理
    _msg = ""

func _on_escape() -> void:                 # 可选：默认就是 close()
    close()

func _on_locale_changed(_loc: String) -> void:   # 可选：默认 open 时 _rebuild()
    if _open:
        _rebuild()

func _rebuild() -> void:
    if _root != null:
        _root.queue_free()
    _root = Control.new()
    ...
```
**注意**：不要覆盖 `_ready()` / `is_open()` / `close()` / `_input()`（如需自定义按键，覆盖 `_input` 后把 ESC 交给 `_handle_cancel_event(event)`，或原样保留自己的 ESC 分支但记得先判断 `ConfirmDialog.is_any_open()`）；不要重复 `Loc.locale_changed.connect`；`layer` 用默认 38 时无需任何设置。

---

## 2. ConfirmDialog（`scripts/ui/confirm_dialog.gd`）

- 新增：
  - `static var _open_count := 0`
  - `static func is_any_open() -> bool`（`_open_count > 0`）
  - 实例 helper `_mark_open()` / `_clear_open()`（`_open` 状态与静态计数同步，计数下限 0）
  - `var _ask_seq := 0`（防重入兜底）
- 行为保持：`ask(text, yes_text := "", no_text := "") -> bool`、`cancel()`、`is_open()`、`_on_answer(yes)`、`answered` 信号、`_input`（Y/Enter/KP_Enter 确定、N/ESC 取消并 `set_input_as_handled`）、视觉/字体/音效全部不变。
- 计数清理覆盖所有路径：
  - `_on_answer()`（按钮 / 键盘 / 测试直接调用）→ `_clear_open()` → 发 `answered`；
  - `cancel()`（调试传送 / 外部取消）→ `_clear_open()` → 发 `answered(false)`；
  - `ask()` 的 `await answered` 返回后兜底：若同一 `_ask_seq` 且 `_open` 仍为 true（外部直接 `answered.emit()` 未走上面路径）→ 清状态并隐藏；
  - 连续两次 `ask()`（旧确认未答）：先 `answered.emit(false)` 结束旧协程再更新 `_ask_seq`，不会把计数加两次或让旧 await 永久挂起；
  - `_exit_tree()`：若 `_open` 仍为 true → `_clear_open()`、隐藏、`_result=false`、`answered.emit(false)`（节点被 free / 从树移除时不会把 `is_any_open()` 永远卡在 true，也让等待中的 `ask()` 以取消收尾）。
- 兼容性：`is_any_open()` 不依赖 main，任何节点（BasePanel）可直接调用；测试里 `confirm.is_open()` / `confirm._on_answer(true/false)` / `confirm.cancel()` 语义不变。

---

## 3. 已改 8 个面板逐项说明

所有面板均：`extends BasePanel`；删除自己的 `signal closed`、`_ready`（改用 `_on_panel_ready`）、`var _open`、`is_open`、`close`、`_on_locale_changed`（默认行为与旧实现逐字等价）、`_input`（ESC 走基类）。**UI 布局、文案、节点名、layer=38、信号名、open 签名、游戏逻辑均未变。**

1. **SettingsPanel**（`settings_panel.gd`）
   - 保留：`open(from_title := false)`、`is_debug_open()`、`open_debug()`、`open_debug_category(cat_id)`、`refresh_debug()`、`set_debug_context(in_dungeon, floor_no)`、`_from_title`、`_debug_menu`（main 测试直接读）、`_debug_open`、全部 11 个 debug/return 信号。
   - `open(from_title)`：设置 `_from_title`、`_debug_open=false` → `_show_panel()` → `_rebuild()`。
   - `_on_closed()`：`_debug_open=false`、`_debug_menu=null`（旧 `close()` 行为）。
   - `_on_escape()`：调试子页打开时先 `_debug_open=false; _rebuild()` 退回设置主页；否则 `close()`（旧 `_input` 逻辑）。
   - 修复点：设置里点「返回主菜单」弹 `confirm.ask` 时按 ESC 现在只取消确认框，不会连设置面板一起关掉。

2. **BackpackPanel**（`backpack_panel.gd`）
   - 保留：`open()`、`show_message(text, ok := true)`、`_on_use_item(id)`（测试直接调用）、`_selected/_msg/_msg_ok`、信号 `return_hub_requested` / `effect_applied(id, effect)` / `revive_requested`。
   - `_on_panel_ready()`：连接 `GameState.inventory_changed` / `currency_changed`（旧 `_ready` 内容）。
   - `open()`：先清 `_msg`、`_pick_default()`，再 `_show_panel()`、`_rebuild()`。
   - `return_hub_requested` 发出顺序不变：先 `close()`（基类 emit `closed`），再 `return_hub_requested.emit()`。

3. **StatusPanel**（`status_panel.gd`）
   - 保留：`open()`、`GRADE_LAYOUT`、节点名 `StatusRoot / PersonPreview / Grade_* / LevelLine`。
   - `_on_panel_ready()`：连接 `grades_changed` / `stats_changed` / `inventory_changed` / `leveled_up`。
   - `_on_changed` / `_on_leveled_up` 原样。

4. **WeaponPanel**（`weapon_panel.gd`）
   - 保留：`open()`、`_char/_kind/_selected/_msg`、节点名 `WeaponRoot / CharTab_* / Kind_weapon / Kind_armor / ListPanel / IconBox / DetailBox / Row_* / BtnEquip`。
   - `_on_panel_ready()`：连接 `GameState.inventory_changed`。
   - `open()` 重置 `_msg/_char="lin_zhou"/_kind="weapon"/_selected=""`、`_pick_default()` → `_show_panel()` → `_rebuild()`。

5. **SkillsPanel**（`skills_panel.gd`）
   - 保留：`open()`、`_on_select_skill(id)` / `_on_assign_slot(slot)` / `_on_cat(cat)`（测试直接调用前两个）、`_cat/_selected`、节点名 `SkillsRoot / Btn_Slot_1..3 / SkillRow_* / Cat_* / BtnBack`。
   - `open()` 重置 `_cat="active"`、按 `GameState.skill_slot_id(0)` 选默认项 → `_show_panel()` → `_rebuild()`。

6. **PartyPanel**（`party_panel.gd`）
   - 保留：`open()`、`_picked/_msg/_msg_ok`、节点名 `PartyRoot`、取消/确定按钮逻辑（`close()` 由基类提供）。
   - `open()`：复制 `party_ids_effective()`、清 `_msg` → `_show_panel()` → `_rebuild()`。

7. **QuestPanel**（`quest_panel.gd`）
   - 保留：`open()`、`refresh()`、`_msg/_msg_ok`、节点名 `QuestRoot`、`WeeklyQuests` 逻辑。
   - `open()`：清 `_msg/_msg_ok` → `_show_panel()` → `_rebuild()`；`refresh()` 保持 `if _open: _rebuild()`。

8. **StatusHubPanel**（`status_hub_panel.gd`）
   - 保留：`open()`、`hide_for_sub()`（→ `_hide_panel()`，只隐藏不关）、`show_again()`（`if _open: visible=true; _rebuild()`）、`tile_requested`、`TILES`、`_tiles/_rng`、`_process` 游走、节点名 `Tile_*`。
   - `_on_panel_ready()`：`_rng.seed = 20090301`（旧 `_ready`）。
   - `open()`：`_show_panel()` → `_reset_motion()` → `_rebuild()`。
   - ESC 仅在 `_open && visible` 时生效（与旧 `_input` 一致），子面板打开期间隐藏状态不会误消费 ESC。
   - hub→子面板→返回 hub 流程完全由 main `hide_for_sub()/show_again()` 驱动，无变化。

---

## 4. 未改面板转 BasePanel 逐文件指南

> 以下 10 个文件本轮**未修改**。转换时统一动作：
> `extends CanvasLayer → extends BasePanel`；删除 `signal closed`、`_ready` 里的 `layer/visible=false/Loc.locale_changed` 样板（其它信号连接移到 `_on_panel_ready()`）、`var _open`、`is_open()`、`close()`、`_input()` 里的纯 ESC 分支、`_on_locale_changed`（若逻辑只是 `if _open: _rebuild()`）；open 内 `_open=true; visible=true` → `_show_panel()`；旧 `close()` 中 `_open/visible` 之外的清理移到 `_on_closed()`（必须在 `closed.emit()` 前）。**保留所有节点名、信号、open 参数与顺序。**

### 4.1 SocialPanel（`social_panel.gd`）— 推荐转换（简单）
- 现状：layer 38；`signal closed`；`open()`（无参）、`close()`、`is_open()`；`select_char(id)` 打开时 `_rebuild()`；`_on_locale_changed` 仅 `if _open: _rebuild()`；`_input` 仅 ESC → close。
- 转换：删样板；`open()` 用 `_show_panel(); _rebuild()`；无 `_on_panel_ready`、无 `_on_closed` 额外状态。
- 保留：`_root`、`_selected`（main 调试 `social_panel._selected = _debug_tab` 直接赋值）、`select_char(id)`、`CARD_SIZES`。

### 4.2 TeammatePanel（`teammate_panel.gd`）— 推荐转换（简单）
- 现状：layer 38；`signal closed`；`open()`、`close()`（**关闭时 `_page = 0`**）；`select_char(id)` 设 `_page=1`；`_on_locale_changed` 同上；`_input` 仅 ESC。
- 转换：删样板；**必须** `_on_closed(): _page = 0`（保持旧 close 行为；hubflow 测试断言 `teammate_panel._page == 0` 打开时、`select_char` 后为 1）；`open()` 用 `_show_panel()`。
- 保留：`_page`、`_selected`（main 调试直接赋值）、`select_char`、节点名。

### 4.3 CompendiumPanel（`compendium_panel.gd`）— 推荐转换（简单）
- 现状：layer 38；`signal closed`；`open()`、`close()`、`is_locked()`；`select_monster(id)` 打开时 `_rebuild()`；`_on_locale_changed` 同上；`_input` 仅 ESC。
- 转换：删样板；`open()` → `_show_panel(); _rebuild()`；无额外钩子。
- 保留：`_locked`、`_selected`（main 调试直接赋值）、`is_locked()`、`select_monster()`、`MonsterGrid / ProgressLabel / DetailName / DetailBio / DetailSeen / MonsterPreview / PreviewPlaceholder` 节点名（`bestiary` 自测大量断言）。

### 4.4 CollectionPanel（`collection_panel.gd`）— 推荐转换，但只动样板
- 现状：layer 38；`signal closed`；`open(tab: String = "")`（`open_tab(tab)` 委托 open）、`select_tab(tab)`、`select_date(ds)`、`tab_id()`、`selected_date()`、`clear_cache()`；`_on_panel_ready()` 需连接 `GameState.inventory_changed`；`_on_locale_changed` 仅 `if _open: _rebuild()`；`_input` 仅 ESC。
- 转换：删样板，`_ready` 中的 `inventory_changed` 连接移到 `_on_panel_ready()`；`open(tab)` 的参数处理与滚动状态重置（`_scroll_pending_bottom = true; _scroll_retry = 0; _year_scroll_v = -1.0`）保持原位，最后 `_show_panel(); _rebuild()`；**不要动 `_remember_scroll/_restore_scroll`、年鉴局部刷新逻辑**。旧 `close()` 只有 `_open/visible/closed`，无需 `_on_closed`。
- 保留：`_tab/_selected_date/_year_rows/...` 全部内部字段与节点名。

### 4.5 SavePanel（`save_panel.gd`）— 推荐转换，注意点最多
- 现状：layer 38；信号 `closed` + `save_requested(slot)` / `load_requested(slot)` / `export_requested(slot)` / `import_requested(slot, path)`；`open(mode := "save", msg := "")`、`close()`、`set_message` / `finish_import` / `set_import_message`；**自有 `var escape_blocked := false`**；双视图 `_importing`（槽位列表 ↔ 导入文件列表）；`_input`：`if not _open or escape_blocked: return`，ESC 时 `_importing` 为真先退回槽位列表（清 `_import_selected`、`_msg/_msg_ok`、`_rebuild()`），否则 `close()`。
- 转换时：
  - 删除 `var escape_blocked := false`（改用 BasePanel 继承成员，避免重复声明/遮蔽）。
  - `open(mode, msg)`：设置 `_mode/_msg/_msg_ok/_importing=false/_import_selected=""` → `_show_panel()` → `_rebuild()`。
  - `_on_closed()`：`_importing = false; _import_selected = ""`（旧 close 行为）。
  - 覆盖 `_on_escape()`：若 `_importing` → `_importing=false; _import_selected=""; _msg=""; _msg_ok=true; _rebuild()`；否则 `close()`。注意：基类已处理 `escape_blocked` 与 `ConfirmDialog.is_any_open()`，不要在 `_on_escape` 重复判断。
  - `_on_locale_changed` 默认即可（旧实现仅 `if _open: _rebuild()`）。
  - 保留滚动恢复机制（`_remember_scroll` / `_restore_scroll` / `_list_scroll_v` / `_import_scroll_v` / `_scroll_node_key`、重建后两帧恢复、导入刷新回顶），`_rebuild` 里先 `_remember_scroll()` 的逻辑不能丢。
  - 保留测试直接访问的 `_msg`、`_importing`、`_rebuild()`（main.gd ~9402-9404、~10540-10542）。
  - main 现有 `save_panel.escape_blocked = true/false`（`_on_save_requested` ~3960、`_on_load_requested` ~3996）可保留（与 `is_any_open()` 双保险），转换后仍能编译。
  - 读档/导入扫描目录、15 槽滚动列表、导入页 5×3 按钮等业务代码不动。

### 4.6 FloorSelectPanel（`floor_select_panel.gd`）— 可选转换，注意 layer 与关闭顺序
- 现状：**layer 40**；无 locale 连接/无 `_on_locale_changed`（文字由 `open` 参数传入）；`signal floor_chosen(floor_no)` + `closed`；`open(max_floor, title_text, hint_text, highlight_floor := 0)`；`close()`；`_on_floor_pressed(n)` 手动：`_open=false; visible=false; floor_chosen.emit(n); closed.emit()`（保证点击后 `is_open()==false`、`floor_chosen` 恰好一次且在 `closed` 之前）；`_rebuild` 先 `remove_child(_root)` 再 `queue_free()` 防 `FloorRoot2` 重名；`_scroll_to_highlight.call_deferred()`。
- 转换要点：
  - `_init()` 里 `layer = 40`（或声明覆盖 `const PANEL_LAYER := 40`）；**不要**在 `_ready` 设 layer。
  - 若要严格保持「locale 切换不重建」，覆盖 `_on_locale_changed(_loc): pass`（基类会连接 Loc 信号；不覆盖则切换语言会按当前参数重建，按钮取消文字会刷新——通常可接受，但属行为变化）。
  - `_on_floor_pressed(n)` 不能直接调用 `close()`（会先发 `closed` 再发 `floor_chosen`，顺序反了）。保持原顺序，用基类字段写：
    ```gdscript
    _open = false
    visible = false
    _on_closed()
    floor_chosen.emit(n)
    closed.emit()
    ```
    （`_on_closed` 默认为空。）
  - `open(...)` 先设置参数与 `_highlight`，再 `_show_panel(); _rebuild(); _scroll_to_highlight.call_deferred()`；`close()` 用基类即可。
  - 保留全部节点名 `FloorRoot / FloorPanel / FloorTitle / FloorHint / FloorScroll / FloorGrid / Btn_Floor_<n> / Btn_FloorCancel` 与 `_scroll`、`_highlight_btn`。

### 4.7 ShopPanel（`shop_panel.gd`）— 推荐转换，保留额外按键
- 现状：layer 38；`signal closed`；`open()` 与 `open_merchant(shop_data: Dictionary)`（两个入口都 `_open=true; visible=true`）；`_on_locale_changed` 仅 `if _open: _rebuild()`；`_ready` 连接 `currency_changed` / `inventory_changed`；`_input`：ESC → `close()`；←/A → `_flip(-1)`；→/D → `_flip(1)`；1–4 → 切分类（均 `set_input_as_handled`）。
- 转换要点：
  - `_on_panel_ready()` 连接 `GameState.currency_changed/_on_changed`、`inventory_changed/_on_changed`。
  - `open()` / `open_merchant()` 保留各自状态初始化，最后 `_show_panel(); _rebuild()`；无额外 `_on_closed`（旧 close 只清 `_open/visible`，`_custom_shop/_merchant_mode` 不重置；main `_shop_from_dungeon` 逻辑不动）。
  - **保留 `_input` 覆盖**：先 `if _handle_cancel_event(event): return`（自动获得确认框保护 + ESC 关闭），再处理 ←/→/1–4 分支（原逻辑）；或用 `if not _open: return` 开头 + 自己 ESC 分支改为调用 `_handle_cancel_event`。不要只调用基类 `_input`，否则丢方向键/数字键。
  - 保留 `_cat/_page/_selected/_msg/_msg_ok/_target/_custom_shop/_merchant_mode` 及 `_categories()`/`_page_count()`（main 测试直接调用）。

### 4.8 QuizPanel（`quiz_panel.gd`）— 推荐转换，注意 `_input` 多按键与 locale 覆写
- 现状：layer 38；信号 `answered(qid, chosen, correct)` + `closed`；`open_question(q, subject_name, teacher_name := "")`；`close()` 负责清 `_phase=""`、`_auto_t=0`、释放 `_root` 并置 null、清 `_option_btns/_hint_label/_roll_pages/...` 后再发 `closed`；`_on_locale_changed` 需重新分页并按当前 phase 重置页码（**不能**用基类默认 `_rebuild()`）；`_input`：ESC → `_sfx` + `close()` + handled；Enter/KP_Enter/Space → 翻页/前进；作答阶段 1–4 → 选答案；`_process` 驱动 `auto`。
- 转换要点：
  - `open_question(...)`：原有全部状态重置后 `_show_panel(); _repaginate(); _rebuild()`。
  - `_on_closed()`：放旧 `close()` 里除 `_open=false/visible=false/closed.emit()` 之外的全部清理（`_phase=""`、`_auto_t=0.0`、`_root.queue_free(); _root=null`、`_option_btns.clear()` 等）。注意 `_rebuild`/`_process` 在关闭后依赖 `_root == null`，必须在 `closed.emit()` 前清完。
  - 覆盖 `_on_locale_changed(_loc)`：原逻辑（`_repaginate()` + 按 phase 重置页码 + `_rebuild()`），保留。
  - 覆盖 `_input(event)`：ESC 分支可改为 `if _handle_cancel_event(event): _sfx(...); return`——但注意 `_handle_cancel_event` 内部先 `_on_escape()`（默认 `close()`），音效应在关闭前播放：可覆盖 `_on_escape(): _sfx("ui_click.ogg", -12.0); close()`，然后 `_input` 开头 `if _handle_cancel_event(event): return`；或者保留原 ESC 分支但加 `if ConfirmDialog.is_any_open(): return`。注意测试会直接调用 `qp._input(ke)`（`send_key`），所以 `_input` 必须保留并可被直接调用。保留 Enter/Space/1–4 分支与 `set_input_as_handled()` 行为。
  - 保留字段：`auto`、`streak`、`_phase`、`_root`、`_option_btns`、`_explain_lines/_explain_index/_question_pages/...`、`_on_root_gui_input(mb)`（测试直接调用）、`_display_text()`、`_result_text()`、`_options_active()` 等。

### 4.9 ExamPanel（`exam_panel.gd`）— 可选转换，ESC 分阶段语义特殊
- 现状：layer 38；信号 `finished(result)` + `closed`；`open_paper(paper)`；`close()` 清理 `_auto_t=0`、释放 `_root` 置 null、清 `_scroll/_option_btns/_next_btn/_progress_lbl` 后发 `closed`；`_on_locale_changed` 仅 `if _open: _rebuild()`；`_input`：ESC 在 `intro` → 音效 + `close()`；在 `report` → 音效 + `_finish_exam()`；**考试进行中（question/subject_done）ESC 被忽略且不 `set_input_as_handled()`**；Enter 各阶段推进；1–4 答题；`_process` 驱动 `auto`。
- 转换要点：
  - `open_paper(paper)`：原有状态初始化 → `_show_panel()` → `_rebuild()`。
  - `_on_closed()`：旧 close 的清理（`_auto_t=0.0`、`_root.queue_free(); _root=null`、`_scroll=null`、清数组/引用）。
  - 若覆盖 `_on_escape`：`intro` → `_sfx(...); close()`；`report` → `_sfx(...); _finish_exam()`；其它 phase 无操作。但基类 `_handle_cancel_event` 会先 `set_input_as_handled()` 再调用 `_on_escape()`，因此「考试中忽略 ESC 且不标记 handled」这一细节会变成「忽略但仍标记 handled」。若需严格等价，保留自定义 `_input`：仅当 phase 为 `intro/report` 时调用 `_handle_cancel_event(event)`（或手动判断 `ConfirmDialog.is_any_open()`），其它 phase 直接 `return` 不标记；Enter/1–4 分支保留。
  - 保留 `auto`、`auto_wrong_ratio`、`_phase/_si/_qi/_answers/_result` 等（测试直接断言）。

### 4.10 TownMapPanel（`town_map.gd`）— 推荐转换（简单）
- 现状：layer 38；信号 `closed` + `return_home_requested` + `enter_location_requested(id)`；`open()`、`close()`、`is_open()`；`_ready` 里除 Loc 外还调 `_load_data()`；`_on_locale_changed` 仅 `if _open: _rebuild()`；`_input` 仅 ESC → close。
- 转换：`_on_panel_ready(): _load_data()`；`open()`：清 `_msg`、默认选中 `"home"` → `_show_panel()` → `_rebuild()`；无额外 `_on_closed`。
- 保留：`_selected/_msg/_locs/_loaded`、`_TownCanvas` 内部类、节点/交互逻辑；修复点：周日「回家」/地点确认弹 `confirm.ask` 时 ESC 不再穿透关闭地图面板。

### 4.11 不必转换的
- `TitleMenu`（layer 33，不是 layer 38 的弹窗面板，独立主菜单逻辑）、`TopMenu`、`HUD`/`ActionHUD`/`StealthHUD`、`DialogueUI`（有独立输入与自动播放状态机）、`DailyLoopUI`、`RingTossGame`（小游戏有自己的按键/流程）、`DebugMenu`（嵌在 SettingsPanel/TitleMenu 内的子控件，不是独立 CanvasLayer 面板）、`AffectionToast` 等非面板 UI。转换收益低且容易破坏现有输入/流程。

---

## 5. main.gd 统一协调器建议（本轮不需要改 main 即可运行）

### 5.1 现状（不需要改动即可工作）
- `_on_menu_panel_requested` / `_on_hub_tile_requested` / `_on_sub_panel_closed` / `_on_panel_closed` / `_open_save_panel` / `_open_shop_panel` / `_open_party_panel` / `_open_board_panel` 等都只依赖 `is_open()` / `open()` / `close()` / `closed` 信号与 `visible`，BasePanel 8 个面板接口完全不变。
- `ConfirmDialog.is_any_open()` 自动被所有 BasePanel 面板查询，**无需 main 为每个面板维护 `escape_blocked`**；现有的 `save_panel.escape_blocked` 赋值（~3960、~3996）可继续保留（兼容 SavePanel 未转换前）。
- `_close_all_panels_for_teleport()`（~992）与 `show_title()`（~1135）的手写面板列表仍可用（鸭子类型 `is_open()/close()`）。

### 5.2 建议后续收敛（低风险、可分步）
1. **面板统一注册表**：在 `_build_ui` 末尾维护 `_all_panels: Array[Node]`（或按 `group` 标记 `"ui_panel"`），`_close_all_panels_for_teleport()` 与 `show_title()` 遍历同一列表，避免新增面板漏加（现两处手写清单已不一致：`show_title` 没列 `town_map` 等但单独处理了）。
   - 保留每个面板的 `closed` 信号连接（绑定 id），**不要**用统一 `closed` 处理替代 `_on_sub_panel_closed.bind("backpack")` 等既有路由（hub→子面板→返回 hub 依赖 `_hub_sub` 与 `_active_panel`）。
2. **统一「打开面板」入口**：`_open_panel(panel_id, ...)` 集中做 `_active_panel = ...`、`top_menu.set_panel_open(true)`、`_set_action_combat_ui_paused(true)`、`player.locked`、`joystick.enabled=false`、`interact_btn.visible=false`，但保留各面板打开前的专属准备（`settings_panel.set_debug_context(...)`、`_settle_previous_week_quest()`、`save_panel.open(mode)`、`quest_panel.open()`）。
3. **统一「关闭恢复」**：`_on_panel_closed()` 保持唯一恢复点（`_active_panel=""`、`top_menu.set_panel_open(false)`、`_set_action_combat_ui_paused(false)` → 该方法内部 `sync_player_hp_from_state()`? 注意：回血同步是在 `ActionCombat.set_ui_paused(false)` 内部做的，不要绕开它直接改 `ui_paused`；再 `_unlock_player()`/`player.locked=false`）。`party_panel`/`quest_panel` /`save_panel` 等自定义 close 处理器目前各自 `_unlock_player()` 而未清 `_active_panel`/暂停战斗——后续可统一改为调用 `_on_panel_closed()`，但需逐个核对现有测试（如 `quest_panel` 关闭后 `_active_panel` 是否被期望为空、`save_panel` 的 `_active_panel=="load"` 清理、`shop_panel` 的 `_shop_from_dungeon` 分支）。
4. **标题页路径**：`_on_title_settings_pressed`（`_active_panel="settings"` + `settings_panel.open(true)`）与 `_on_title_load_pressed`（`_active_panel="load"` + `save_panel.open("load")`）继续保持手写 `_active_panel`，因为标题下没有 `player`/`top_menu` 解锁逻辑；`_on_sub_panel_closed` 已在 `STAGE_TITLE` 分支清空 `_hub_sub/_active_panel`。改造时保留 `top_menu.set_panel_open(true)` 以隐藏标题角标（若适用）。
5. **ESC 优先级的单一事实来源**：BasePanel 只负责「自己可见 + 没有 ConfirmDialog 打开 + 没被 escape_blocked」时消费 ESC；**main 仍是唯一协调者**，不接管面板可见性/ESC。若未来出现多个弹层（如面板上再叠子面板/小游戏），让最上层节点先处理 ESC；只有 `ConfirmDialog` 作为全局模态通过 `is_any_open()` 让所有 BasePanel 让路。
6. **`_on_return_to_title_requested`**：现在 `settings_panel` 继承 BasePanel 后，确认框期间 ESC 由 ConfirmDialog 消费；`confirm.ask` 返回 false 后设置面板仍打开，无需额外处理。

### 5.3 职责划分结论
- **BasePanel**：只管自身显示/隐藏、`_open` 状态、`closed` 信号、语言重建、ESC 取消与 `escape_blocked`/确认框让路；不碰玩家锁、不碰 `_active_panel`、不碰战斗暂停。
- **main**：面板打开/关闭的唯一协调者（`_active_panel`、`top_menu`、`player.locked`、`joystick`、`interact_btn`、`ActionCombat.set_ui_paused` + HP 同步、hub↔sub 路由、标题页路径）。Panel 不直接调用 main。

---

## 6. 测试建议（主代理运行）

未运行 Godot；静态检查：10 个文件 Tab 缩进、括号平衡、无重复 `_ready/_input/is_open/close/signal closed/var _open/escape_blocked`；8 个面板 `extends BasePanel` 且 `_open` 字段名保留。

### 6.1 必跑回归
- `--ui-test=titleflow`：`settings_panel._from_title` 仍存在；标题设置打开/关闭后 `_active_panel=""` 且 `joystick.enabled==false`；`save_panel` 未改（应通过）。
- `--ui-test=hubflow`：`status_hub.is_open()/visible`、`hide_for_sub()/show_again()`、`backpack_panel.close()` 返回 hub、`status_panel.close()` 返回 hub、`compendium_panel`、`status_hub.close()` 释放 `player.locked`、直接右上背包关闭等全部断言。
- `--ui-test=mirroruitest`：地牢菜单可见、打开背包暂停 `ActionCombat`、绷带回血同步、状态子面板暂停/恢复、返地灵无残留；重点验证 `status_hub.visible` 与 `backpack_panel.is_open()` 语义未变。
- `--ui-test=skilltest`：`skills_panel.open()`、`Btn_Slot_1/2/3`、`_on_select_skill()`、`close()` 状态。
- `--ui-test=saveflow`：`party_panel.is_open()/close()`、`save_panel` 未改的导入导出；若后续转换 SavePanel，重点重跑滚动/双视图/确认框。
- `--ui-test=questtest` / `--ui-test=v26test` / `--ui-test=debugtest`（若存在）：设置调试子页 (`open_debug`, `_debug_menu`, ESC 退调试页) 与委托板。
- `--ui-test=zoneflow`、`--ui-test=daily3dflow`、`--ui-test=nighttest`（涉及 panel 只间接）、`--ui-test=halltest`（`party_panel.close()`）。
- `--flow` 或至少 `pipeline.py check`（`validate.py` 全量）+ `--check-spawns` 无需（未改地图）。

### 6.2 建议补的 ESC 冲突断言（可加在 hubflow / 新 `paneltest`）
1. 打开任意 BasePanel（如 `status_hub` 或 `party_panel`/`settings_panel`）→ `confirm.ask("test")` 不 await（或 `ConfirmDialog.is_any_open()` 断言 true）→ 发送 `KEY_ESCAPE`（`get_viewport().push_input(ev)` 或直接按树序调用）→ 断言：`confirm.is_open()==false`、`confirm` 返回值 false、**面板仍 `is_open()==true` 且 `visible` 保持**、`ConfirmDialog.is_any_open()==false`。
2. 确认框关闭后再按 ESC → 面板关闭、`closed` 发出一次、main `_active_panel==""`、`player.locked==false`（按场景）。
3. 确认框「确定」按钮/Y/Enter：面板仍打开；确认框「取消」/N/ESC：面板仍打开。
4. `confirm.cancel()` 清理：`ConfirmDialog.is_any_open()` 变 false；随后 ESC 可正常关面板。
5. `confirm` 节点 `queue_free()`/`remove_child` 时若正打开：`ConfirmDialog.is_any_open()==false`，等待中的 `ask()` 返回 false（不泄漏计数）。
6. `SettingsPanel` 调试子页：打开调试 → ESC → 仍在设置主页（`is_debug_open()==false`、`is_open()==true`）→ 再 ESC 关闭面板。
7. `StatusHubPanel` 子面板期间：`hide_for_sub()` 后对 hub 直接调用 `_input(ESC)` 不应关闭（`visible=false`），子面板 ESC 正常返回 hub；`show_again()` 后 ESC 关闭 hub。
8. `escape_blocked=true` 时 ESC 不关面板、不标记 handled（确认框仍能收到）；恢复 false 后 ESC 正常。
9. `SavePanel`（后续转换后）：导入页 ESC 应退回槽位列表而不是关闭；`confirm.ask` 期间 ESC 只取消确认框（原有 `escape_blocked` 行为保持）。
10. `ExamPanel`（若转换）：intro/report ESC 行为与旧一致；question 阶段 ESC 不关闭不推进。

---

## 7. 备注 / 边界
- 未改 `ui_kit.gd`（不需要 modal 状态 helper；状态统一放 `ConfirmDialog._open_count`）。
- `BasePanel._init()` 解析 `PANEL_LAYER` 常量（`get_script_constant_map()`），子类若在 `_init` 里另设 `layer = 40`，会覆盖基类 `_init` 的值（GDScript 先执行父类 `_init`）；`FloorSelectPanel` 采用此方案。
- 直接覆盖子类 `_ready()` 时必须调用 `super._ready()`，否则会丢 `visible=false`、Locale 连接与 `_on_panel_ready()`；推荐一律用 `_on_panel_ready()`。
- 所有 8 个面板的 `_root` 重建方式、节点名、`closed` 时机与旧实现逐行等价；没有调整任何布局/文案/数值/音效。
