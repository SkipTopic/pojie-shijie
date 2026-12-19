# 步骤 10 · 剧情全量重置（v0.5）：严格按作者 17:30 口述重做第一章

> 作者 17:30 指令：**整个游戏全部重新返回，严格按照口述修改；没有说的剧情不要制作。**
> 口述流程：上课 → 放学 → 被留下打扫卫生 → 最后一个走（第一天）→ 走廊听到争吵 → 看到镜子里、手伸进镜子里 → 两个学姐离开 → 好奇推门 → 意外进入镜中世界 → 随手捡起武器 → **实时动作战斗教学（挥刀 / 震刀 / 攻击范围判定，不要回合制）** → 战斗教学完成 → 两位学姐赶来救场、看到主角已清怪很震惊 → 带到**镜中大厅**（主城：很多电脑、显示器，类似 P3 广场/游戏大厅）→ **博士**详细介绍（我们是什么、目的、几年前的事故、秘密研究、寻找符合资质的同学、会提供帮助、邀请加入当队长）→ 主角成为队长 → 开始正式生活，进入**第二章**。

## 1. 删除的旧内容（全部移除，不再存在于游戏中）

- 旧序章「七年前 · 镜界研究所（许闻）」（`chapter0.json` + `lab_corridor_stage.gd` + `lab_room_stage.gd`）
- 旧三天剧情：转学第一天教室认识同学（`chapter0` 教室对白/星标/确认框）、第二天/第三天家与教室、镜界·裂隙两场回合制战斗、镜界·深层倒影 Boss、第一幕结局（`chapter1/2.json` 旧内容、`home_stage.gd`、`rift_stage.gd`、`school_stage.gd`）
- 旧回合制战斗：`battle_system.gd`、`battle_ui.gd`、`battle.json`
- 旧草稿序章：`prologue.json`；重复对话确认框：`confirm_dialog.gd`
- 旧剧情截图：`docs/reports/m_*.png`、`docs/reports/w_*.png`

## 2. 新增 / 重写文件

| 文件 | 说明 |
|---|---|
| `scripts/stages/classroom_stage.gd`（重写） | 第一章 · 教室（第一天放学后打扫）：保留 6×5 课桌椅 `DesksMesh`/黑板/讲台/前门，改为黄昏灯光 + 西窗夕阳橙 + 挂钟 17:40 + 值日道具（扫帚/水桶/拖把/垃圾袋/簸箕），无学生、无 NPC；固定机位 |
| `scripts/stages/school_corridor_stage.gd`（新） | 教学楼走廊：西墙夜景窗/长椅/垃圾桶，东墙矮剖切 + 三间教室门（门牌）+ 公告栏 + 消防栓，尽头社团活动室（门缝暖光 + 门牌 + `open_club_door()` 绕门轴推开门缝）；`LISTEN_Z=-4.2`、`ENTER_Z=-5.9` |
| `scripts/stages/clubroom_stage.gd`（新） | 社团活动室：中央旧穿衣镜（发光镜面/水波/木框/底座/镜钥装置指示灯）+ 家具/窗/海报；`MIRROR_POS=(0,0,-1.55)`、`TOUCH_DIST=1.55` |
| `scripts/stages/mirror_arena_stage.gd`（新） | 镜中世界入口（战斗教学场）：网格地面 + 发光边界 + 裂缝 + 悬浮碎镜 + 碎镜天空 + 铁管道具（`hide_weapon()`）+ `ActionCombat` 子节点 + `show_senpais()` |
| `scripts/stages/mirror_hall_stage.gd`（新） | 镜中大厅（主城）：三块大屏、主控台、左右电脑桌（各 3 显示器 + 椅子）、8 台服务器机柜、中央发光圆台、入口立柱；NPC 钟怀远/顾清岚/夏栀 + 2 研究员群演；`DOCTOR_POS=(0,0,-3.4)`、`DOCTOR_TALK_DIST=2.1` |
| `scripts/systems/action_combat.gd`（新） | 实时动作战斗教学（详见 §3） |
| `scripts/ui/action_hud.gd`（新） | 战斗 HUD：HP 条、剩余镜屑数、顶部教学提示条、右下「挥刀」「震刀」圆形按钮（含原始触摸兜底）、受击红屏、toast |
| `scripts/systems/character_rig.gd` | 新增 `play_attack(kind, dur)` 挥刀（抬臂→斜劈→收势，髋部扭转）/ 震刀（双臂前架）姿态覆盖，结束后自动恢复 |
| `scripts/boot/main.gd`（重写） | 新流程控制器（约 720 行）：标题章节选择（第一章 / 第二章待续）→ 教室 → 走廊 → 社团教室 → 镜中世界战斗教学 → 学姐 → 镜中大厅 → 博士 → 队长 → 结束画面；`--flow` 关键流程自动回归（对话自动 + 战斗自动） |
| `scripts/systems/dialogue_db.gd` | `DLG_PATHS` 改为 `chapter1.json`、`chapter2.json` |
| `data/dialogues/chapter1.json`（重写） | 第一章 · 镜之门 8 个场景：`p_classroom` / `p_corridor` / `p_clubroom` / `p_mirror_arrive` / `p_senpai_arrive` / `p_hall_arrive` / `p_hall_doctor` / `p_hall_captain` |
| `data/dialogues/chapter2.json`（重写） | 第二章 · 正式生活占位 `ch2_teaser`（待续，未接入流程） |
| `data/characters.json`（精简） | 只保留 7 个本章角色：林昼、顾清岚、夏栀、钟怀远、陈立、研究员甲/乙（夏栀/顾清岚改为高三学姐、镜界研究所成员） |
| `export_presets.cfg` | `version/name=0.5`、`version/code=5`、`export_path=build/android/pojie_shijie_v0.5.apk` |

## 3. 实时动作战斗（`ActionCombat`）

- 玩家（`PlayerController`）：摇杆 / WASD 移动；`try_attack()` 挥刀、`try_parry()` 震刀。
- **挥刀**：冷却 0.44s；动作 0.34s；第 0.10s 结算一次**扇形范围判定**（半径 1.75m、±68°，以角色朝向为中线）→ 命中所有存活镜屑：伤害 20（硬直中 ×1.5 = 30）+ 击退 0.42m；同时生成扇形刀光网格特效；攻击前自动面向 2.4m 内最近敌人；出招期间移动锁定。
- **震刀**：冷却 0.80s；按下后 0.42s 弹反窗口；窗口内镜屑扑击命中判定落在玩家 → 弹反成功：该镜屑硬直 1.45s、受 24 点反击伤害、金色震屏 + toast「震刀成功！」；否则照常受伤（10 伤害、红屏、震屏、击退 0.5m）。
- **镜屑 AI**：chase（追击，1.45m/s，进入 1.35m 且冷却结束）→ telegraph（0.62s：红圈收拢 + 头顶「!」+ 膨胀抖动 + 滴答音）→ strike（向前冲 0.20s，命中判定 1.8m）→ recover（0.42s）→ chase（冷却 1.15s）；被震刀 → stagger（1.45s 抖动、受击 ×1.5）→ chase。HP 40，头顶血条；死亡碎成光点。
- **教学步骤**：0 移动（累计 2m）→ 1 挥刀（1 只）→ 2 震刀（2 只，至少成功弹反 1 次；若全被打死还没弹反会补 1 只）→ 3 清场（追加 2 只，全部清空）→ 4 完成发 `tutorial_finished`。
- **战败**：HP 归零 → 黑屏文字「……被镜屑扑倒了。」「再来一次。」→ HP 回满、重新生成当前步骤。
- **auto 模式**（`--auto-combat` / `--flow`）：自动走位、等蓄力末段按震刀、硬直/冷却好后挥刀——用于开发侧关键流程自测（作者要求后续所有测试由作者做，但开发侧需保证关键部分不出问题）。

## 4. 验证

- `python tools/validate.py` → **PASS**（22 脚本、4 JSON、角色 13 个（含怪物 6）、冒烟 OK、assets 8.8MB）。
- `--flow`（自动对白 + 自动战斗，覆盖完整第一章）→ `FLOW stage=classroom → corridor → corridor_listened → clubroom → arena → hall → FLOW_OK stage=end elapsed=52.9s`，无 SCRIPT ERROR / 超时 / missing。说明移动、挥刀、范围判定、震刀弹反、硬直、清场、学姐对话、大厅、博士对话、结局全部走通。
- `--chapter=1`（第二章待续入口）与 `--stage=...` 各场景截图：`docs/reports/v5_title.png`、`v5_classroom.png`、`v5_corridor.png`、`v5_corridor_dialogue.png`、`v5_clubroom.png`、`v5_arena.png`、`v5_hall.png`、`v5_end.png` 逐张复核。
- APK v0.5：`build/android/pojie_shijie_v0.5.apk`，37,649,393 字节，`com.pojieshijie.mobile` 0.5(5)，arm64-v8a，`screenOrientation=11`，v2+v3 签名，zipalign 通过，SHA-256 `4fa3e06fac66527e42f625c537229bbf075ebd83c4f15f8aa9e4f12bfb261b28`；包内确认 `action_combat/action_hud/clubroom_stage/school_corridor_stage/mirror_hall_stage/mirror_arena_stage` 字节码与 `chapter1/2.json`。

## 5. 踩坑

1. 旧 `--check-only` 过滤规则只忽略"标识符找不到 autoload"的脚本本身；若**舞台脚本依赖引用 autoload 的战斗脚本**，会报 `Failed to compile depended scripts` 而无法被过滤 → `ActionCombat` 改为 `get_node_or_null("/root/AudioManager")` 取音频管理器，不直接写 `AudioManager` 标识符。
2. 角色朝向约定：`PlayerController` 用 `atan2(dir.x, dir.z)` 设 `model.rotation.y`，即 **rotation.y=0 面向 +Z（南/镜头方向）**，面向北（屏幕上方）需 `rotation_degrees=(0,180,0)`；`ActionCombat._forward(yaw) = (sin yaw, 0, cos yaw)` 与此一致。新 `_setup_player` 已统一设为面向北。
3. 战斗场第一版地面过暗、敌人看不清 → 提亮环境光与地面、加网格线、加平行光；敌人出生点用「玩家朝向 × 距离 ± 侧向偏移」计算，保证在玩家面前。
4. `--flow` 第一次跑（auto 模式）在 49.6s 走完全程；调整朝向与画面后复跑 52.9s 仍通过。
