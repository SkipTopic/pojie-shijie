# 交接文档 · 步骤 3：第一章「镜界初探」+ 镜界裂隙 + 回合制战斗 · 2026-12-19

> 作者要求“把后面的剧情做一做，不仅限于第一章”。本步实现 **第一天之后的两天剧情框架 + 新场景 + 首场回合制战斗**；对白由子代理 `story-writer` 撰写（`data/dialogues/chapter1.json` 10 场 120 行、`chapter2.json` 9 场 112 行，已校验）。

## 1. 新增 / 改动文件

| 文件 | 说明 |
|---|---|
| `data/battle.json`（新） | 战斗数据：玩家（林昼 HP80/SP30/ATK14）、5 个指令（攻击 1.0× / 裂镜·斩 6SP 1.9× / 镜旋 10SP 1.15× 全体 / 防御 / 创可贴 2 个回 35HP）、同伴（顾清岚 HP70 ATK12 冰·霜线 1.5×；夏栀 HP60 ATK11 火·橘焰 1.5×）、3 场遭遇：`rift_1` 镜屑×2（弱斩，同伴夏栀）、`rift_2` 影手 44HP（弱火）+ 窥眼 40HP（弱雷），同伴顾清岚、`boss` 倒影·林昼 280HP（弱斩，同伴顾清岚+夏栀） |
| `scripts/systems/battle_system.gd`（新） | `BattleSystem`：回合流程（玩家指令 → 弱点命中 1.6× 且获得追击 1 More → 同伴自动行动（优先克制目标）→ 敌方随机攻击（55% 倾向玩家）→ 下一回合）；`guard` 减伤 50%；`item_patch`；`auto=true` 时自动战斗（`--flow` / `--auto-battle`）；信号 `log_line / updated / finished("win"/"lose")`；3D 演出：`_lunge` 前冲、`_anim_hit` 缩放脉冲、`_anim_die` 缩小下沉 |
| `scripts/ui/battle_ui.gd`（新） | `BattleUI`（CanvasLayer 28）：顶部压条 + 标题、右上敌人卡片（名字 / HP / 弱点 / 金框选中，可点选目标）+ HP 条、消息行、底部面板（林昼 HP/SP 条与数值、同伴血量、5 个指令按钮；SP 不足/已用尽自动置灰）、伤害飘字 |
| `scripts/stages/rift_stage.gd`（新） | `RiftStage`（`deep=false` 裂隙 / `deep=true` 深层）：上帝俯视沙盘。裂隙：碎镜地面、4 处镜面水洼、7 条发光裂缝、8 块悬浮镜片、远景黑柱、来时的镜面出口（z=5.3）、同伴顾清岚(-2.0,2.2)/夏栀(2.0,2.0)；深层：镜面湖、黑色巨镜（带青色发光框 + “镜 界 · 深 层”标签）、发光裂缝（左右两段在 z=1.3 把同伴隔开）、悬浮镜片、同伴 (±3.3,2.5)。方法：`spawn_enemies / clear_enemies / show_core / show_shadow / hide_shadow / show_boss / hide_boss`；`_process` 里镜核旋转浮动、镜片轻微起伏 |
| `scripts/stages/home_stage.gd` | 新增 `mode`：`morning / evening / night`（不同环境光与窗光；night 加东墙“浴室镜”发光镜面 + `boost_mirror`，不放父母 NPC）；`spawn_point` 可被 main 预置 |
| `scripts/stages/school_stage.gd` | 新增 `npc_filter`：第二天只放 夏栀/陈立，第三天只放 夏栀/顾清岚 |
| `scripts/systems/dialogue_db.gd` | 一次加载 `chapter0/1/2.json`；把 `monsters.json` 的中文名/配色并入名字表（修复 Boss 说话人显示为 `reflection_linzhou` 的问题） |
| `scripts/boot/main.gd` | 重写为多天流程控制器（见 §2）；新增调试参数 `--battle=rift_1|rift_2|boss`、`--auto-battle`、`--stage=home_evening|home_night|school_day2|school_day3|rift|rift_deep` |

## 2. 流程（`main.gd`）

```
标题 → 序章（通道→镜室→事故）→ 第一天·家（morning→客厅→玄关出门）→ 第一天·临江二中（3 人）→ 放学旁白 school_end
→ 第二天·清晨家 d2_home_morning → 出门 → 第二天·学校（夏栀 d2_school_morning、陈立 d2_class_chenli）→ 校门
→ 傍晚家 d2_home_evening → 走到床边 → 深夜家 d2_home_night → 镜面荡开 → 镜界·裂隙
→ d2_rift_arrive → 向前走(z<1.2) → 战斗 rift_1 → d2_rift_after_battle1 → 继续走(z<-1.0) → 战斗 rift_2
→ 镜核 + 倒影闪现 → d2_rift_after_battle2 → 走回“来时的镜面”(z>4.4) → 深夜家 d2_home_back → d2_end
→ 第三天·清晨家 d3_home_morning → 出门 → 第三天·学校（夏栀 d3_school_xiazhi、顾清岚 d3_school_guqinglan）→ 校门
→ 深夜家 d3_home_night → 镜界·深层 → d3_rift_deep_arrive → 走向倒影(z<0.9) → d3_boss_pre → 战斗 boss
→ 倒影消散 → d3_boss_after → 清晨家 d3_home_back → d3_end → 结束画面「第 一 幕 · 完」
```

- 触发开关：`_home_living_armed / _home_exit_armed / _home_bed_armed / _school_exit_armed / _rift_step(1,2,4) / _rift_deep_step(1)`，`_clear_world()` 全部复位。
- 战斗：`_run_encounter(enc_id, st, positions, pre_enemies)` —— 开战前清空 HUD 目标（避免与战斗标题重叠）、记录节点初始位置/缩放，**失败自动重试**（红闪 + 「……你倒下了。再试一次。」），胜利后恢复 BGM 与目标。Boss 战直接复用 `st.boss_node`。
- 对话表演（步骤 2）对第二/三天全部场景自动生效。

## 3. 验证

- `python tools/validate.py` → **PASS**（7 个 JSON：含 battle.json、chapter1/2.json）。
- `--flow` 全流程（真实窗口 + 自动对白 + 自动战斗）→ **FLOW_OK stage=end elapsed=217.6s**，16 行 FLOW 日志无 SCRIPT ERROR / 超时；三场战斗均自动取胜。
- 截图复核：`m_home_evening.png`（夕照+父母）、`m_home_night.png`（冷蓝+浴室镜）、`m_rift.png`（裂隙沙盘+来时的镜面）、`m_battle_shard.png`（遭遇战 UI：敌人卡片/指令面板/敌人可见）、`m_battle_eye.png`（影手+窥眼）、`m_d2_school_dialogue.png`（夏栀手势、陈立看向她、林昼转向她）。

## 4. 踩坑

- `BattleUI.open()` 里会 `refresh()`，必须**先 `battle.start()` 再 `battle_ui.open()`**，否则 `party[0]` 越界。
- 战斗中隐藏 HUD 目标（保存/恢复 `GameState.objective`），否则与战斗标题重叠。
- `--battle=` 调试直开战斗时要把玩家传送到触发点（rift_1 z=1.3 / rift_2 z=-1.2 / boss z=1.0），否则敌人离玩家太远会被顶部卡片挡住。
- 本环境里 bash heredoc 内的 `\n` 转义会被写成字面 `/n`，写多行补丁请用三引号真换行。
- 退出时偶发 `ERROR: 1 resources still in use at exit` 是截图进程 `get_tree().quit()` 的无害噪声。

## 5. 下一步（步骤 4）

- 第二章已随本步代码一并落地（深层场景、Boss 战、9 个场景、新结束画面），步骤 4 做专项复核 + 交接文档 + 官方截图（`m_rift_deep / m_boss_pre / m_boss_battle / m_end`）。
