# 交接文档 · 步骤 7：按户型图 1:1 重建家 + 床上醒来 · 2026-12-19

## 1. 本步做了什么

| 项 | 内容 |
|---|---|
| 家场景重建 | 完全重写 `scripts/stages/home_stage.gd`：按 `docs/design/2026-12-19-户型图与教室参考.md` 的平面坐标还原中国两室一厅一厨一卫一阳台（室内 9.6×8.6m）：北排厨房（3.1×1.8，L 橱柜/水槽/灶台/冰箱/明窗）｜卫生间（2.0×1.8，洗手台+**浴室镜**+马桶+淋浴）｜玄关（入户门/鞋柜）；东北林昼卧室（3.0×4.2，床/床头柜/书桌/椅子/衣柜，北窗+东窗）；西侧客厅餐厅（5.1×6.8，餐桌 4 椅/沙发/茶几/地毯/电视柜/绿植）；东南主卧（4.5×4.4，双人床/衣柜/梳妆台/床头柜，朝南）；南侧阳台（3.1×1.1，洗衣机/晾衣架/盆栽/玻璃栏杆）。 |
| 俯视适配 | 北/西/东外墙 2.6m 带窗；南墙与全部内隔墙为 1.05m 矮剖切墙（深色压顶）；门洞净宽 ≥1.1m（卫生间/林昼卧室/主卧/厨房开口/阳台 2.3m 推拉门/玄关全开）；家具障碍用 `obstacles`（餐桌/沙发/茶几/电视柜/书桌/椅子/衣柜/冰箱/橱柜/洗衣机/床等）。 |
| 点位常量 | `HomeStage.BED_WAKE_POS=(2.5,0.64,-2.25)` 仰卧床上、`BED_SIDE_POINT=(2.55,0,-1.72)` 床尾站立、`LIVING_POINT=(-1.9,0,0.25)`、`MIRROR_FRONT_POINT=(-1.2,0,-3.0)` 浴室镜前、`EXIT_POS=(0.95,0,-3.9)` 入户门前、`LIVING_TRIGGER_RECT=Rect2(-4.8,-2.4,5.1,6.8)`。家用机位 `cam_offset=(0,12.6,6.0)`（稍远、不倾斜）。 |
| 床上醒来 | `main._enter_home_day1`：以 `BED_WAKE_POS` 出生 → `_set_player_lying(true)`（`player.model.rotation_degrees=(-90,0,0)`，头朝北面朝上；对话期间 `_on_dialogue_line` 跳过注视/手势）→ 播 `home_morning` → `_stand_up_from_bed()` 0.6s 补间到 `BED_SIDE_POINT` 并站起面向房间 → 解锁。 |
| 流程适配 | `main.gd`：day1 客厅触发改用 `living_trigger_rect.has_point`；day2 清晨/深夜、day3 清晨出生点改 `BED_SIDE_POINT`；day2 傍晚出生 `LIVING_POINT`；day2/day3 深夜对话后 `_goto_mirror_view()`（短暂黑屏把主角挪到浴室镜前）+ `boost_mirror`；day3 深夜场景 `show_dad_night=true` 在沙发前放林岳（对话后 `hide_dad()`）；day3 回房（`_day3_back_home`）出生在浴室镜前；`_check_triggers` 床边/入户门判定改用新点位；`_debug_enter_home("morning")` 出生 `BED_WAKE_POS` 并仰卧（用于截图）。 |
| 截图 | `docs/reports/w_home.png`（清晨·床上）、`w_home_evening.png`（傍晚·餐桌）、`w_home_night.png`（深夜·浴室镜微光）；`_crop_bed.png` 为床铺放大复核图。 |

## 2. 验证

- `python tools/validate.py` → PASS（22 脚本 / 7 JSON / 21 角色）。
- 截图复核：房间齐全清晰、墙体横平竖直；主角仰卧在床上（头在枕头上、脚在床尾，无穿模）；傍晚暖橙夕照、父母在餐桌；深夜冷蓝 + 浴室镜发光并显示「浴室镜」。
- 发现并修复：`_debug_enter_home("morning")` 原先仍用 `BED_SIDE_POINT`，导致截图里主角躺在床前地板上；已改为 `BED_WAKE_POS`。

## 3. 给下一次会话

- 家的一切坐标/门洞/家具都在 `home_stage.gd`；改布局后请同步 `docs/design/2026-12-19-户型图与教室参考.md` 与 `main.gd` 里的触发点（已全部引用 `HomeStage.*` 常量）。
- 下一步（step8）：新增 `ClassroomStage`（黑板/讲台/6×5 课桌椅/坐姿同学），并把 `_goto_school` 切到教室。
