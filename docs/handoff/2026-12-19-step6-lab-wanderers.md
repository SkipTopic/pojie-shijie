# 交接文档 · 步骤 6：户型/教室资料收集 + 序章通道游走科学家 NPC · 2026-12-19

## 1. 本步做了什么

| 项 | 内容 |
|---|---|
| 资料收集 | 找到真实中国家庭户型图参考：房天下「长春公安局景苑小区 2室1厅1卫1厨 90.00㎡」户型报告（套内 64.5㎡、南北通透、1 阳台、明厨、客厅朝南；客厅 30.3㎡ 面宽 4.4m、卧室A 11.0㎡ 3.1×3.6、卧室B 10.7㎡ 3.4×3.6、厨房 5.2㎡ 3.1×1.8、卫生间 4.5㎡ 2.6×1.8、阳台 2.8㎡ 3.1×1.1），并以北京海淀南路12号 B02 90.02㎡ 户型作对照；教室参考 9m×7m 标准与国标（黑板≥4m、首排≥2.2m、过道≥0.6m）。详见 `docs/design/2026-12-19-户型图与教室参考.md`。 |
| 新模型 | `tools/gen_models.py` 新增 5 个角色并已用 Blender 生成：`researcher_a/b`（序章研究员群演）、`student_a/b/c`（教室同学群演，供后续教室用）；`data/characters.json` 登记（21 角色）。 |
| 游走 NPC 系统 | 新增 `scripts/systems/wanderer_npc.gd`（`WandererNpc`）：在 `Rect2` 区域内随机选点、慢走、停顿、避开障碍/玩家/其他游走者；`StageBase.add_wanderer()` 创建；`StageBase.decor_npcs` / `add_decor_npc()`（坐姿群演，供教室用）；`CharacterRig.sitting` 坐姿姿态（降髋 0.42m、腿前伸、手放桌面）。 |
| 碰撞 | `PlayerController.dynamic_blockers`（`{node, radius}`）：玩家移动时被游走 NPC 的圆形碰撞体挡住；`main._setup_player` 自动把场景 `wanderers` 绑定为玩家动态碰撞体并注入 `player` 引用。 |
| 序章通道 | `LabCorridorStage` 末尾新增 2 名游走研究员：`researcher_a`（起点 z=-6.4，速度 0.85）、`researcher_b`（z=-16.5，速度 0.72），活动范围 x∈[-1.55,1.55]、z∈[-27.2,-1.8]。不在 `npcs` 列表 → 不显示「对话」按钮、`--flow` 不会去对话；不可对话、有碰撞。 |

## 2. 验证

- `python tools/validate.py` → **PASS**（22 脚本、7 JSON、21 角色、assets 8.8MB）。
- 截图 `docs/reports/w_lab_wander_a.png`：通道中可见走动的白大褂研究员（远点 researcher_a），玩家在其后方；无异常。
- 说明：Blender 重新生成时 `fang_lan.glb / su_qing.glb / watcher_eye.glb` 出现无意义字节差异，已还原，保持 diff 干净。

## 3. 给下一次会话

- 游走 NPC 若要改范围/速度：`lab_corridor_stage.gd` 末尾 `add_wanderer(...)` 的 `bounds` 与 `speed`。
- 下一步（step7）：按设计文档的平面坐标重建 `HomeStage`，并在 `main.gd` 接入「床上醒来」演出。
