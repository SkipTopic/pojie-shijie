# 交接文档 · 步骤 2：角色分件 + 走路/对话/待机动画 · 2026-12-19

> 作者反馈：角色走路是“平移”的，要有迈腿摆臂；其他角色和说话人对话时头要看向对方；再加点小动作。
> 本文件是步骤 2 的交接记录；总交接见根目录 `交接文档.md`。

## 1. 做了什么

| 项 | 改动 | 文件 |
|---|---|---|
| 分件 GLB | 人形角色不再 join 成单网格，改为导出**关节层级**：`Hips → [躯干各件, Head(头/眼/眼镜/发型), ArmL → ForeL(前臂+手), ArmR → ForeR, LegL, LegR]`。关节枢轴（base 1.75m，按身高缩放）：髋 (±0.0975,0,0.90)、肩 (±0.215,0,1.42)、肘 (±0.222,0,1.14)、颈 (0,0,1.47)。10 个角色全部重新导出（三角面 304–428 不变）；6 个怪物保持单网格 | `tools/gen_models.py`（`build_human` 返回分组 dict、`export_rig`、`reset_scene`） |
| 程序化动画 | 新增 `CharacterRig`（extends Node3D）：`setup(inst)` 挂模型并缓存关节；`moving / move_speed / talking / set_look(node) / set_look_point(v) / clear_look()` | `scripts/systems/character_rig.gd`（新） |
| 走路 | 步频 `10.2 rad/s × speed`；腿 `±0.62 rad` 前后摆；臂反相 `±0.55 rad` + 前摆时屈肘（`Fore` −0.35…−0.63）；手臂微外展；髋部起伏 `|sin|×0.032` + 侧摆 0.04；头部抵消晃动 | 同上 |
| 待机 | 呼吸（髋 y `sin×0.008`）、髋微摆、手臂微摆；随机小动作每 2.6–6.6s 触发一次（0 左右张望 / 1 低头整理袖口 / 2 换重心 / 3 抬头望天 / 4 挠头），持续 1.3–2.5s，用 `sin(p·π)` 包络淡入淡出；**注视/说话时不会触发小动作** | 同上 |
| 对话注视 | 身体先转向目标（`clamp ±0.85 rad`，5/s 插值，作用于 `model_root.rotation.y`），头补足剩余偏航（`clamp ±0.95`，7/s），并按目标高度加俯仰；无目标时缓慢回正 | 同上 |
| 说话 / 倾听 | 说话人：右手抬起做手势（`−0.30…−0.52 rad` + 屈肘，3.4Hz 摆动）、左手小幅、头部 7.5Hz 轻点；倾听者：每 1.1–2.7s 轻点一次头（0.42s 脉冲） | 同上 |
| 接入玩家 | `PlayerController.set_model` 改为创建 `CharacterRig` 并把 `model` 指向 rig；`_physics_process` 里设置 `rig.moving / move_speed`，删除旧的整模上下颠簸 | `scripts/systems/player_controller.gd` |
| 接入 NPC | `StageBase.add_npc` 创建 `CharacterRig`（名字 `Npc_<id>`，`rotation_degrees.y = yaw_deg`），`npc.node` 与 `npc.rig` 都指向 rig；npc 字典新增 `rig` 字段 | `scripts/stages/stage_base.gd` |
| 对话联动 | `DialogueUI` 新增信号 `line_started(speaker)`（每句台词显示时发出；选项行发 `"__choice__"`）。`main.gd` 的 `_on_dialogue_line`：NPC 说话 → 该 NPC 看玩家并 `talking=true`，玩家与其余 NPC 看向他；玩家说话（lin_zhou/xu_wen）→ 玩家看最近的 NPC 并 `talking=true`，4.8m 内 NPC 看玩家；旁白 → 全部放松；选项 → 停手势保留注视；对话结束 `_clear_dialogue_focus()` | `scripts/ui/dialogue_ui.gd`、`scripts/boot/main.gd` |
| 调试参数 | 新增 `--autowalk` / `--autowalk=back`：每帧把摇杆值设为前/后，用于截图走路姿态 | `scripts/boot/main.gd` |

## 2. 踩坑 / 约定

- 角色朝向：模型面向 +Z；关节绕 **X 轴正角 = 向后摆、负角 = 向前摆**（腿 `+sw` 前迈时同侧臂 `-sw` 后摆，即自然步态）。
- `CharacterRig` 不要旋转自己（`rotation.y` 由 PlayerController / add_npc 设定）；身体转向只改 `model_root.rotation.y = _body_yaw`。
- `find_child("Hips", true, false)` 必须传 `owned=false`（实例化场景节点 owner 不一定匹配）。
- `wrapf` 在 Godot 4 是 `wrapf(v, min, max)`，要写 `wrapf(a, -PI, PI)`。
- 玩家 `player.model` 现在就是 `CharacterRig`，`main._setup_player` 里的 `player.model.rotation_degrees = (0,180,0)` 仍然有效（旋转的是 rig）。
- 怪物仍是单网格（`mirror_shard` 等），后续战斗里用整节点浮动/缩放做演出。

## 3. 验证

- 截图复核：通道 `--autowalk` 走路姿态（腿一前一后、臂反相摆动屈肘）；学校 `school_xiazhi` 对话（夏栀抬手手势、陈立/顾清岚转身看她、林昼转向她）；镜室 `lab_experiment`（钟怀远朝玩家伸手，高远/方岚/许闻看向他）。
- 官方截图 `docs/reports/m_*.png` 已按上帝视角 + 新动画全部重拍。
- `python tools/validate.py` → **PASS**；`--flow` → **FLOW_OK stage=end elapsed=59.4s**。

## 4. 下一步（步骤 3）

- 多章节对白加载：`DialogueDB` 需要加载 `chapter1.json`、`chapter2.json`（子代理已写好，见 `data/dialogues/`，待校验与接入）。
- 新场景：`home_night`（可复用 HomeStage 加夜色参数）、`rift_stage`（镜界·裂隙）、`rift_deep_stage`（镜界·深层）。
- 回合制战斗 + 第一章/第二章流程接入（详见步骤 3/4 交接文档）。
