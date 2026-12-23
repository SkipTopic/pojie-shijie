# Step 44 · 修复人物「绕肚脐旋转 90°」：CharacterRig 偏移逐帧累积（2026-12-23）

> 作者反馈（口述）：所有人物在主角靠近/接触时，整个身体会像在肚脐眼上钉了钉子一样、以中间为轴旋转 90°（像躺在板子上翻倒）。要求找出根因并修复，人物动作保持正常；可开子代理监督。

## 根因

`scripts/systems/character_rig.gd` 的 `_process` 在旧实现里：

1. 走/待机/坐姿的「基础姿态」直接存在关节 `rotation` 上，待机分支用 `lerpf(关节.rotation, 基准目标, delta*率)` 从上一帧的值平滑过去；
2. 对话手势（`talking`）与待机小动作（`_idle_t >= 0`）的偏移却用 `+=` 直接累加到同一关节：
   - `arm_l/arm_r.rotation.x += o_arm_*`
   - `fore_l/fore_r.rotation.x += o_fore_*`
   - `hips.rotation.z += o_hips_roll`
3. 偏移是「每帧绝对量」没有乘 `delta`，而基础 lerp 的衰减率是 `4/s` / `7/s`，平衡值 ≈ `偏移 / (率 × delta)` —— **帧率越高，角度越大**。

角色 GLB 结构（Godot 实际导入，已用 headless 实例化确认）：

```
lin_zhou [Node3D] pos=(0,0,0)
  Hips [Node3D] pos=(0, 0.8718, 0)     ← 肚脐/胯部高度（各角色 y≈0.81–0.88）
    Head / ArmL→ForeL / ArmR→ForeR / LegL / LegR / torso / ...
```

全身所有部件都是 `Hips` 的子节点，因此 `hips.rotation.z` 的滚动 = **以肚脐/胯部为轴、把整个人在冠状面内像木板一样滚转**；转到 90° 即横躺，与作者描述完全一致。

### 数值（旧代码，单次 2.0s「换重心」小动作峰值 `hips.rotation.z`）

| 帧率 | 30 | 60 | 90 | 120 | 144 |
|---|---|---|---|---|---|
| 峰值 | 28.9° | 57.0° | 85.1° | 113.2° | 135.6° |

（`project.godot` 未限制 `max_fps`，90/120Hz Android 正好冲到 ~90–113°。）

同一机制下其它累积量（2.2s 内峰值）：
- 对话说话手势右臂：30fps 124°、60fps 249°、120fps 499°（绕肩转圈）；
- 待机「挠头」右臂：60fps 791°、120fps 1581°；
- 待机「整理袖口」手臂/前臂、说话前臂同样成倍放大。

触发条件：所有人物（主角 / `StageBase.add_npc` / `add_decor_npc` / `WandererNpc` / `TeammateAI` / `StealthPatrol` / `CharPreview`）都用 `CharacterRig`。玩家靠近或接触后人物停下进入待机，随机小动作每 2.6–6.6s 触发一次（1/5 概率「换重心」）；对话时 `main._on_dialogue_line` 设 `talking=true`，说话者手臂逐帧累加；且正在进行的待机动作不会因对话开始而中止，接触瞬间可能仍在滚转。

已排除的其它来源（子代理独立核查 + 代码/探针证据）：
- `_set_player_lying` 的 `rotation_degrees=(-90,0,0)` 只用于第一天床上醒来演出，绕 `Rig` 根（脚底）放倒，`_player_lying` 时对话注视提前 return，`_stand_up_from_bed` 归零；
- `CharacterRig` 注视 `model_root.rotation.y` 仅 Y 轴且限制 ±0.85 rad；
- `PlayerController / WandererNpc / TeammateAI / StealthPatrol` 只写 `rotation.y`；
- `ActionCombat` stagger 的 `node.rotation.z` 最大 0.2 rad（11.5°）仅怪物节点、Boss 闪现归零；
- 全仓 `.gd/.tscn` 无其它角色相关的 X/Z 轴 90° 旋转 / `look_at` / Animation。

## 修复

`scripts/systems/character_rig.gd` 改为「基础姿态 + 本帧偏移」每帧重算，偏移不再落回关节持久值：

- 新增基础姿态成员：`_base_arm_l_x / _base_arm_r_x / _base_fore_l_x / _base_fore_r_x / _base_hips_roll`（`setup()` 重置 0）；
- 每帧 step 1 先更新基准：
  - 走路分支直接写基准（`-sw*0.55` 等，与旧值一致）；
  - 待机分支对**基准变量**做 `lerpf(基准, 目标, delta*率)`（旧的平滑手感不变）；
  - 坐姿分支写关节后同步 `_base_*`，起身回待机可平滑过渡；
- step 4 写回改为绝对赋值：
  - `arm_l.rotation.x = _base_arm_l_x + o_arm_l`（其余同理 `arm_r / fore_l / fore_r`）；
  - `hips.rotation.z = _base_hips_roll + o_hips_roll`；
- 删除恒为 0 的 `o_leg_l/o_leg_r` 与对应 `+=` 写回，消除残留的 `+=` 关节写入；
- 说话/待机偏移数值与动画意图不变：换重心髋部滚动 0.07 rad（≈4°）、挠头抬臂 1.70 rad（≈97°）、说话手臂前抬 0.30–0.52 rad（≈17–30°）与前臂 0.55–0.87 rad；注视、坐姿、挥刀/震刀、躺床、战斗 stagger 均不受影响。

## 子代理监督

独立子代理（只读调查）定位同一根因并复核了工作区修复：
- 确认 GLB `Hips` 位于肚脐/胯部高度且全身为其子节点；
- 确认旧代码 `+=` 累积与各帧率峰值；
- 排除其它 X/Z 轴旋转来源；
- 独立复跑 `--ui-test=rigtest`（`RIG_TEST OK`，30/60/120fps 数值一致）、`--ui-test=hubflow`（OK）、`pipeline.py fast`（仅既有 size FAIL）；
- 提出并已采纳的非阻断清理：删除 `o_leg_l/o_leg_r` 的 `+=` 写回、`setup()` 重置 `_base_*`。

## 回归自检（新增 `--ui-test=rigtest`）

`main.gd` `_debug_rig_test()`（`--ui-test=rigtest`）以固定 delta 30/60/120fps 驱动 `CharacterRig._process`，断言：
- 换重心：髋部滚转 ≤ 0.14 rad（实测 4.3°）、手臂 ≤ 0.14 rad（实测 2.8°）；
- 挠头：抬臂 1.4–2.0 rad（实测 96.5°）、前臂 0.95–1.5 rad（实测 76.7°）；
- 说话手势：手臂 0.25–0.80 rad（实测 29.2°）、前臂 0.80–1.25 rad（实测 57.9°）；
- 30fps 与 120fps 的髋部峰值差 ≤ 0.05 rad（帧率无关）；
- 走路摆腿、坐姿、注视转头仍正常。

修复前旧代码在同一自检下 60fps 换重心即 57°、120fps 113°，会直接 FAIL；修复后 30/60/120fps 数值完全一致：

```
RIG_TEST kind2 fps=30/60/120 hips_roll=4.3deg arm_r=2.8deg
RIG_TEST kind4 fps=30/60/120 arm_r=96.5deg fore_r=76.7deg
RIG_TEST talk  fps=30/60/120 arm_r=29.2deg fore_r=57.9deg
RIG_TEST OK
```

## 验证记录

- `--ui-test=rigtest` → `RIG_TEST OK`（30/60/120fps 数值一致，无报错）
- `--ui-test=hubflow` → `UI_TEST hubflow OK`
- `zcode-python tools/pipeline.py check` → hygiene/data/i18n/check_story_data/validate 脚本与数据通过（69 脚本 / 65 JSON / UI 951×2 / 对白 3667×1）；仅既有 `size` FAIL（build/ 历史 1649.6MB > 1GB 硬上限，与本次无关，未删旧包）
- 真实窗口截图（`--rendering-driver opengl3_angle`）：`docs/reports/v111fix_town.png`、`docs/reports/v111fix_dialogue.png`、`docs/reports/v111fix_dialogue2.png`，人物站立/坐姿正常
- 未 bump 版本号、未导出 APK/Windows、未 push（等作者验收/指令）

## 改动文件

- `scripts/systems/character_rig.gd`
- `scripts/boot/main.gd`（新增 `_debug_rig_test()` + `_make_rig_for_test()` + `--ui-test=rigtest` 分发）
- `docs/design/游戏完整流程.md`、`AGENTS.md`、`交接文档.md`、本文件
- 截图 `docs/reports/v111fix_town.png`、`docs/reports/v111fix_dialogue.png`、`docs/reports/v111fix_dialogue2.png`
