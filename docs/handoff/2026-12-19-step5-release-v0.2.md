# 交接文档 · 步骤 5：全流程回归 + APK v0.2 + 文档交付 · 2026-12-19

## 1. 本步做了什么

| 项 | 结果 |
|---|---|
| 导出预设 | `export_presets.cfg`：`version/code=2`、`version/name="0.2"`、`export_path="build/android/pojie_shijie_v0.2.apk"`（旧 v0.1 APK 已从 `build/android/` 移除，避免混淆） |
| APK 导出 | `build/android/pojie_shijie_v0.2.apk`，**37,599,156 字节（35.9MB）**，SHA-256 `8128488c5a0ad24803a743151c67343a097f970411e9d22728a90353657a5657` |
| APK 校验 | badging：`com.pojieshijie.mobile` versionCode 2 / versionName 0.2 / label 破裂的世界 / `native-code: arm64-v8a` / 图标 `res/mipmap-anydpi-v26/icon.xml`；manifest：`screenOrientation=11`（userLandscape）；`apksigner verify`：v2 + v3 true，CN=Android Debug；`zipalign -c -P 16 4` 通过；包内 278 项，确认含 `assets/data/battle.json`、`chapter1/2.json`、`rift_stage/battle_system/battle_ui/character_rig` 的 `.gdc`、全部角色/怪物 `.scn` |
| 全量回归 | `python tools/validate.py` → **PASS**（23 脚本 / 7 JSON / 16 角色 / assets 8.6MB）；`--flow` → **FLOW_OK stage=end elapsed=206.5s**，16 行 FLOW 日志无 SCRIPT ERROR / 超时 |
| 文档 | `README-手机版验收.md` 重写为 v0.2；根目录 `交接文档.md` 重写为 v0.2 最终状态；`AGENTS.md`、`项目总方案.md` §15、`CREDITS.md`、memory 更新；`docs/handoff/step1..5` 共 5 份 |

## 2. v0.2 相对 v0.1 的完整变更清单

1. **镜头**：`CameraRig` 默认 `(0,11,5)` / look `(0,0.7,-0.6)`（俯角约 61.5°）；镜室、学校按上帝视角重排为微缩沙盘；家与通道延伸/加厚；去掉所有悬空灯带与挡镜头墙体。
2. **角色动画**：`tools/gen_models.py` 导出关节层级 GLB（Hips→Head/ArmL→ForeL/ArmR→ForeR/LegL/LegR）；`CharacterRig` 实现走路、待机、小动作、注视、说话手势、倾听点头；玩家/NPC/对话全部接入。
3. **剧情**：新增 `data/dialogues/chapter1.json`（10 场 120 行，5 处选项）与 `chapter2.json`（9 场 112 行，4 处选项），由子代理 `story-writer` 撰写；`DialogueDB` 支持多章节 + 怪物名。
4. **场景**：`HomeStage` 增加 `evening / night` 模式（夜晚含浴室镜）；`SchoolStage` 增加 `npc_filter`；新增 `RiftStage`（裂隙 / 深层）。
5. **战斗**：`data/battle.json` + `BattleSystem` + `BattleUI`：3 场遭遇（镜屑×2、影手+窥眼、倒影·林昼 Boss 280HP），弱点 ×1.6 + 追击（1 More）、同伴自动、失败自动重试、自动战斗（`--flow` / `--auto-battle`）。
6. **流程**：`main.gd` 重写为三天完整流程（序章 → 第一天 → 第二章前的第二天「镜界初探」→ 第三天「倒影」→「第 一 幕 · 完」）；新增调试参数 `--battle=`、`--auto-battle`、`--stage=home_evening|home_night|school_day2|school_day3|rift|rift_deep`。
7. **修复**：战斗界面与 HUD 目标重叠；Boss 说话人显示英文 id；战斗初始化顺序越界；`HomeStage` 出生点覆盖。

## 3. 给下一次会话的提醒

- 继续写剧情：在 `data/dialogues/` 新建 `chapter3.json`，加入 `scripts/systems/dialogue_db.gd` 的 `DLG_PATHS`，再在 `main.gd` 按现有 `_dayN_*` 模式接流程即可。
- 真机验收反馈优先：若作者报告触控/性能/闪退问题，先复现（桌面窗口 `--flow` / 截图）再改。
- 所有新场景遵守步骤 1 交接文档里的「上帝俯视设计规则」。
