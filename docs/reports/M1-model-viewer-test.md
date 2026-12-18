# 模型与阵容查看器测试报告

> 时间：2026-12-18 20:10 ｜ 引擎：Godot 4.7.2-stable（`gl_compatibility` + `opengl3_angle`）
> 场景：`tests/character_viewer.tscn`（脚本 `tests/character_viewer.gd`）

## 1. 产出物

| 类别 | 数量 | 位置 | 三角面 |
|---|---|---|---|
| 角色低模 GLB | 7 | `assets/models/characters/` | 316–388（预算 300–800 ✅） |
| 怪物低模 GLB | 6 | `assets/models/monsters/` | 48–352 |
| 概念图/三视图 | 9 | `generated-images/` | — |
| 生成脚本 | 1 | `tools/gen_models.py`（Blender 5.2.6 无界面运行，可重跑） | — |

角色：`lin_zhou` 林昼（316）、`gu_qinglan` 顾清岚（352）、`xia_zhi` 夏栀（376）、`zhong_huaiyuan` 钟怀远（388）、`lin_yue` 林岳（340）、`su_qing` 苏晴（356）、`chen_li` 陈立（376）。
怪物：`mirror_shard` 镜屑（48）、`shadow_hand` 影手（96）、`watcher_eye` 窥眼（252）、`cracked_mask` 裂面（168）、`shard_guardian` 碎镜守卫（304）、`reflection_linzhou` 倒影·林昼（352）。

## 2. 测试结果

- `--headless --import`：13 个 GLB + 46 个音频全部导入无报错。
- 真实窗口运行（opengl3_angle，1280×720 窗口 / 640×360 内部）：查看器 45 帧内完成渲染并截图，退出码 0。
- 截图：
  - `docs/reports/lineup_characters.png` — 7 角色阵容（标题：角色阵容 — 破裂的世界）
  - `docs/reports/lineup_monsters.png` — 6 怪物阵容
  - `docs/reports/closeup_lin_zhou.png` — 主角林昼特写（修正眼睛被刘海遮挡后复测通过）
- 运行日志：`VIEWER model=... meshes=1` × 13，`VIEWER save_err=0`。

## 3. 复现命令

```bash
GODOT="D:/Godot/4.7.2-stable/Godot_v4.7.2-stable_win64_console.exe"
# 角色阵容
"$GODOT" --path "C:/Users/admin/Desktop/破裂的世界" --rendering-method gl_compatibility --rendering-driver opengl3_angle \
  res://tests/character_viewer.tscn -- --group=characters --spacing=1.2 --frames=45 --out="docs/reports/lineup_characters.png"
# 怪物阵容
"$GODOT" --path "C:/Users/admin/Desktop/破裂的世界" --rendering-method gl_compatibility --rendering-driver opengl3_angle \
  res://tests/character_viewer.tscn -- --group=monsters --spacing=1.7 --frames=45 --out="docs/reports/lineup_monsters.png"
# 单个特写
"$GODOT" --path "C:/Users/admin/Desktop/破裂的世界" --rendering-method gl_compatibility --rendering-driver opengl3_angle \
  res://tests/character_viewer.tscn -- --group=characters --only=lin_zhou --frames=45 --out="docs/reports/closeup_lin_zhou.png"
```

## 4. 已知问题 / 后续

- 角色目前只有站姿静态模型，无骨骼/动画；行走、挥刀动画留待后续（可先用整体位移 + 简单旋转）。
- 模型为纯色材质（无贴图），PS1 顶点抖动/仿射 UV/抖动后处理尚未接入。
- 林昼特写首版刘海遮眼，已把眼睛与眼镜下移到 z=1.60 并复测通过。
