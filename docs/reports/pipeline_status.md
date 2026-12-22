# 制作流水线状态看板（自动生成）

> 生成时间：2026-12-22 14:20　命令：`zcode-python tools/pipeline.py status`
> 说明：本文件由 `tools/pipeline.py` 生成，数据来自仓库文件统计；不要手工编辑。

## 1. 仓库与基线

- HEAD：`7cd6a95`；未提交变更：**0** 项
- 脚本：**65** 个 / **26936** 行 GDScript；场景 **41** 个（地图 **40** 张）；数据 JSON **65** 个
- 文档：docs 下 **61** 篇 md；工具：tools 下 **24** 个脚本
- 包体统计：assets **10.0MB** + build **905.9MB**（硬上限 1024MB）

## 2. 内容规模

| 卷/文件 | 天数 | 步骤 |
|---|---:|---:|
| flow_vol1.json | 10 | 32 |
| flow_vol2.json | 7 | 23 |
| flow_vol3.json | 12 | 36 |
| flow_vol4.json | 13 | 24 |
| flow_vol5.json | 9 | 19 |
| **合计** | **51** | **134** |

| 对白文件 | 场景 | 行 | 选项组 |
|---|---:|---:|---:|
| chapter0.json | 14 | 148 | 2 |
| chapter1.json | 9 | 70 | 0 |
| chapter2.json | 11 | 37 | 1 |
| chapter_day2.json | 10 | 120 | 5 |
| chapter_day3.json | 9 | 112 | 4 |
| chapter_vol1.json | 36 | 550 | 5 |
| chapter_vol2.json | 30 | 530 | 8 |
| chapter_vol3.json | 36 | 883 | 12 |
| chapter_vol4.json | 22 | 544 | 3 |
| chapter_vol5.json | 18 | 762 | 1 |
| **合计** | | **3756** | |

- 角色 **43**；题库 **170** 题；期中卷 **5** 科
- 双语：UI 911 key ×2；对白 3667；流程 163；题库 1300；日常 508；闲聊 1087

## 3. 代码热点（行数 Top 10）

| 文件 | 行数 |
|---|---:|
| `scripts/boot/main.gd` | 7130 |
| `scripts/systems/action_combat.gd` | 2031 |
| `scripts/stages/story_location_stage.gd` | 1731 |
| `scripts/story/story_director.gd` | 995 |
| `scripts/stages/school_zone_stage.gd` | 794 |
| `scripts/stages/mirror_dungeon_stage.gd` | 784 |
| `scripts/ui/daily_loop_ui.gd` | 723 |
| `scripts/ui/exam_panel.gd` | 691 |
| `scripts/autoload/game_state.gd` | 677 |
| `scripts/stages/town_life_stage.gd` | 553 |

- `scripts/boot/main.gd` 中与 debug/test/flow 相关的行约 **415** 行（重构时优先拆出调试/测试壳）

## 4. 流水线门禁（单一入口 `tools/pipeline.py`）

| 层级 | 命令 | 内容 | 何时跑 |
|---|---|---|---|
| L0 | `pipeline.py fast` | 仓库卫生 + JSON/i18n + 剧情数据检查（不开 Godot） | 每次改数据/文案/文档后 |
| L1 | `pipeline.py check` | L0 + `validate.py` 全量（import / `--check-only` / 冒烟 / 数据 / i18n / 包体） | **每次改动后必跑** |
| L2 | `pipeline.py ui <name>` / `story <vol>` / `flow` | 定向自测（titleflow/hubflow/zoneflow/dailyflow；vol1..5/bad/...；--flow） | 改到对应系统时 |
| L3 | `pipeline.py full` | 4 个 UI + 全部剧情分支 + flow（作者全量回归） | 发版前/作者测试 |
| L4 | `pipeline.py apk [路径]` | APK 包名/架构/aapt2/apksigner/zipalign/SHA-256 | 导出后 |

> 流程规范见 `docs/design/制作流水线.md`。全流程/真机测试由作者负责，开发侧以 L0+L1 为提交门槛、按改动范围跑 L2。

