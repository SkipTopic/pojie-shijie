# DUNGEON-ART · 迷宫 10 主题场景重制汇报（v2.5 · 2026-12-31）

子代理：迷宫场景美术 + Blender 建模（Glm/OpenCode 子代理）。本文件是本次交付的汇报；详细设计/集成说明见 `docs/design/2026-12-31-迷宫主题场景重制.md`。

## 0. 一句话交付

- 10 个镜界主题（`mirror_corridor` / `shadow_nest` / `glass_garden` / `echo_abyss` / `reflection_hall` / `deep_mirror` / `cracked_vault` / `frozen_glass` / `void_throne` / `final_glass`）各一套 Blender 程序化低模 GLB：`floor / corridor / wall / door` + **5 个专属装饰道具**（共 90 个文件，21,655 面）。
- 8 个共用交互道具 GLB（返回镜门 / 下一层镜梯 / 镜界裂隙 / 宝箱 / 商店摊位 / 镜泉 / 裂隙水晶 / Boss 台座；4,300 面）；3 个城镇道具 GLB（套圈摊 / 世博横幅 / 公园橘猫；3,240 面）。
- 合计 **101 个 GLB / 29,195 三角面 / 2,100,568 字节（≈2.05 MB）**；独立只读解析器逐文件校验 **0 失败**（尺寸/原点/预算/单网格/材质）。
- 13 张 Cycles 验收图（10 主题 + 城镇主图 + 橘猫近景 + 共享道具合集）均逐张肉眼复核通过。
- **未运行 Godot / pipeline / validate / 烘焙 / git commit**；只写入了允许目录：`tools/blender/`、`assets/models/dungeon/`、`assets/models/props/`、`docs/design/2026-12-31-迷宫主题场景重制.md`、`docs/reports/v25_dungeon_blender_*.png`、`docs/reports/v25_props_blender_*.png`、`tools/_agent_reports/DUNGEON-ART.md`；临时脚本/中间清单只在 `C:\Users\admin\Temp\`。

## 1. 交付物路径

| 类别 | 路径 |
|---|---|
| 设计文档 | `docs/design/2026-12-31-迷宫主题场景重制.md` |
| 生成脚本（可复现/可重跑） | `tools/blender/`：`dgeokit.py`、`dungeon_themes.py`、`dungeon_kit.py`、`dungeon_props.py`、`shared_props.py`、`town_props.py`、`build_dungeon.py`、`build_town.py`、`render_preview.py`（含 `.gdignore`） |
| 迷宫主题 GLB（90） | `assets/models/dungeon/<theme_id>/{floor,corridor,wall,door,prop_*}.glb` |
| 共享交互道具 GLB（8） | `assets/models/dungeon/shared/*.glb` |
| 城镇道具 GLB（3） | `assets/models/props/{ring_toss_stall,expo_banner,park_cat}.glb` |
| 验收渲染图（13） | `docs/reports/v25_dungeon_blender_<theme_id>.png` ×10、`v25_props_blender_town.png`、`v25_props_blender_town_closeup.png`、`v25_props_blender_shared.png` |
| 只读 GLB 校验器（临时） | `C:\Users\admin\Temp\v25_validate_glb.py`（输出 `v25_glb_report.txt/.json`） |
| 本汇报 | `tools/_agent_reports/DUNGEON-ART.md` |

## 2. GLB 清单表（101 个）

说明：`三角面` = 解析 GLB JSON/BIN 后各 mesh primitive 的索引数/3（或非索引顶点数/3）之和；`字节数` = 文件大小；`尺寸` 为 glTF/Godot 坐标的包围盒（X 宽 × Y 高 × Z 深，米）。全部文件：1 节点 / 1 网格 / 多材质 primitive / 0 相机 / 0 灯光。

| # | 路径 | 三角面 | 字节数 | 材质 | 尺寸 X×Y×Z (m) | 预算 |
|---:|---|---:|---:|---:|---|---:|
| 1 | `assets/models/dungeon/cracked_vault/corridor.glb` | 192 | 14684 | 5 | 2.80 × 0.15 × 6.00 | 200 |
| 2 | `assets/models/dungeon/cracked_vault/door.glb` | 188 | 15740 | 6 | 2.80 × 1.60 × 0.47 | 300 |
| 3 | `assets/models/dungeon/cracked_vault/floor.glb` | 360 | 25216 | 8 | 13.00 × 0.15 × 9.00 | 400 |
| 4 | `assets/models/dungeon/cracked_vault/prop_amulet_stand.glb` | 236 | 16392 | 5 | 0.65 × 1.29 × 0.41 | 400 |
| 5 | `assets/models/dungeon/cracked_vault/prop_broken_pillar.glb` | 207 | 15888 | 6 | 0.86 × 1.52 × 0.56 | 400 |
| 6 | `assets/models/dungeon/cracked_vault/prop_coin_fountain.glb` | 316 | 19584 | 6 | 0.86 × 1.04 × 0.86 | 400 |
| 7 | `assets/models/dungeon/cracked_vault/prop_cracked_safe.glb` | 216 | 18612 | 9 | 1.06 × 1.53 × 0.72 | 400 |
| 8 | `assets/models/dungeon/cracked_vault/prop_treasure_pile.glb` | 308 | 23208 | 9 | 0.90 × 0.64 × 0.90 | 400 |
| 9 | `assets/models/dungeon/cracked_vault/wall.glb` | 168 | 14676 | 7 | 1.00 × 1.43 × 0.45 | 180 |
| 10 | `assets/models/dungeon/deep_mirror/corridor.glb` | 180 | 13604 | 5 | 2.80 × 0.14 × 6.00 | 200 |
| 11 | `assets/models/dungeon/deep_mirror/door.glb` | 288 | 20372 | 6 | 2.80 × 1.54 × 0.48 | 300 |
| 12 | `assets/models/dungeon/deep_mirror/floor.glb` | 368 | 24468 | 7 | 13.00 × 0.15 × 9.00 | 400 |
| 13 | `assets/models/dungeon/deep_mirror/prop_drowned_lamp.glb` | 232 | 16824 | 6 | 0.40 × 1.22 × 0.47 | 400 |
| 14 | `assets/models/dungeon/deep_mirror/prop_mirror_ladder.glb` | 168 | 14068 | 6 | 0.78 × 1.32 × 0.70 | 400 |
| 15 | `assets/models/dungeon/deep_mirror/prop_nested_gate.glb` | 192 | 16288 | 7 | 0.98 × 1.55 × 0.36 | 400 |
| 16 | `assets/models/dungeon/deep_mirror/prop_water_obelisk.glb` | 156 | 12280 | 5 | 0.45 × 1.52 × 0.45 | 400 |
| 17 | `assets/models/dungeon/deep_mirror/prop_well_ring.glb` | 284 | 18720 | 6 | 1.20 × 0.72 × 1.20 | 400 |
| 18 | `assets/models/dungeon/deep_mirror/wall.glb` | 156 | 13584 | 7 | 1.00 × 1.43 × 0.45 | 180 |
| 19 | `assets/models/dungeon/echo_abyss/corridor.glb` | 192 | 15252 | 6 | 2.80 × 0.14 × 6.00 | 200 |
| 20 | `assets/models/dungeon/echo_abyss/door.glb` | 280 | 19992 | 7 | 2.80 × 1.60 × 0.47 | 300 |
| 21 | `assets/models/dungeon/echo_abyss/floor.glb` | 388 | 23944 | 6 | 13.00 × 0.15 × 9.00 | 400 |
| 22 | `assets/models/dungeon/echo_abyss/prop_echo_horn.glb` | 184 | 16312 | 7 | 0.59 × 1.34 × 0.86 | 400 |
| 23 | `assets/models/dungeon/echo_abyss/prop_resonance_ring.glb` | 280 | 19516 | 7 | 0.92 × 1.43 × 0.68 | 400 |
| 24 | `assets/models/dungeon/echo_abyss/prop_ripple_basin.glb` | 324 | 21092 | 6 | 0.98 × 0.84 × 0.98 | 400 |
| 25 | `assets/models/dungeon/echo_abyss/prop_sound_bell.glb` | 324 | 24648 | 9 | 0.99 × 1.72 × 0.50 | 900（大） |
| 26 | `assets/models/dungeon/echo_abyss/prop_wave_stele.glb` | 180 | 14088 | 6 | 0.72 × 1.48 × 0.42 | 400 |
| 27 | `assets/models/dungeon/echo_abyss/wall.glb` | 156 | 12704 | 6 | 1.00 × 1.43 × 0.44 | 180 |
| 28 | `assets/models/dungeon/final_glass/corridor.glb` | 188 | 15676 | 7 | 2.80 × 0.15 × 6.00 | 200 |
| 29 | `assets/models/dungeon/final_glass/door.glb` | 296 | 21336 | 7 | 2.80 × 1.61 × 0.48 | 300 |
| 30 | `assets/models/dungeon/final_glass/floor.glb` | 400 | 27332 | 8 | 13.00 × 0.15 × 9.00 | 400 |
| 31 | `assets/models/dungeon/final_glass/prop_altar_steps.glb` | 292 | 21144 | 8 | 1.14 × 1.00 × 1.14 | 400 |
| 32 | `assets/models/dungeon/final_glass/prop_crown_arch.glb` | 252 | 20372 | 8 | 1.06 × 1.57 × 0.36 | 400 |
| 33 | `assets/models/dungeon/final_glass/prop_glass_saint.glb` | 396 | 26784 | 8 | 0.55 × 1.52 × 0.61 | 400 |
| 34 | `assets/models/dungeon/final_glass/prop_halo_ring.glb` | 380 | 23484 | 6 | 0.88 × 1.55 × 0.60 | 400 |
| 35 | `assets/models/dungeon/final_glass/prop_light_pillar.glb` | 260 | 18784 | 7 | 0.59 × 1.91 × 0.59 | 900（大） |
| 36 | `assets/models/dungeon/final_glass/wall.glb` | 160 | 14048 | 7 | 1.00 × 1.43 × 0.45 | 180 |
| 37 | `assets/models/dungeon/frozen_glass/corridor.glb` | 188 | 15424 | 6 | 2.80 × 0.15 × 6.00 | 200 |
| 38 | `assets/models/dungeon/frozen_glass/door.glb` | 224 | 17972 | 7 | 2.80 × 1.60 × 0.47 | 300 |
| 39 | `assets/models/dungeon/frozen_glass/floor.glb` | 392 | 26940 | 7 | 13.00 × 0.15 × 9.00 | 400 |
| 40 | `assets/models/dungeon/frozen_glass/prop_frost_bloom.glb` | 328 | 22504 | 6 | 1.07 × 0.99 × 0.95 | 400 |
| 41 | `assets/models/dungeon/frozen_glass/prop_frozen_pillar.glb` | 264 | 19572 | 7 | 0.67 × 1.82 × 0.64 | 900（大） |
| 42 | `assets/models/dungeon/frozen_glass/prop_ice_arch.glb` | 288 | 20240 | 7 | 1.24 × 1.49 × 0.38 | 400 |
| 43 | `assets/models/dungeon/frozen_glass/prop_ice_spire.glb` | 184 | 14584 | 5 | 0.82 × 1.46 × 0.82 | 400 |
| 44 | `assets/models/dungeon/frozen_glass/prop_snow_lantern.glb` | 232 | 16780 | 6 | 0.53 × 1.14 × 0.44 | 400 |
| 45 | `assets/models/dungeon/frozen_glass/wall.glb` | 140 | 12084 | 6 | 1.00 × 1.43 × 0.45 | 180 |
| 46 | `assets/models/dungeon/glass_garden/corridor.glb` | 200 | 15768 | 6 | 2.80 × 0.15 × 6.00 | 200 |
| 47 | `assets/models/dungeon/glass_garden/door.glb` | 244 | 20012 | 9 | 2.80 × 1.59 × 0.47 | 300 |
| 48 | `assets/models/dungeon/glass_garden/floor.glb` | 388 | 26592 | 7 | 13.00 × 0.15 × 9.00 | 400 |
| 49 | `assets/models/dungeon/glass_garden/prop_crystal_planter.glb` | 209 | 17248 | 8 | 1.10 × 1.02 × 1.10 | 400 |
| 50 | `assets/models/dungeon/glass_garden/prop_dew_lamp.glb` | 200 | 15640 | 5 | 0.45 × 1.38 × 0.48 | 400 |
| 51 | `assets/models/dungeon/glass_garden/prop_glass_bloom.glb` | 219 | 17524 | 7 | 0.99 × 1.22 × 1.01 | 400 |
| 52 | `assets/models/dungeon/glass_garden/prop_glass_vine_arch.glb` | 276 | 18392 | 6 | 1.10 × 1.51 × 0.40 | 400 |
| 53 | `assets/models/dungeon/glass_garden/prop_leaf_fan.glb` | 168 | 13908 | 6 | 1.19 × 0.96 × 0.52 | 400 |
| 54 | `assets/models/dungeon/glass_garden/wall.glb` | 156 | 12800 | 6 | 1.00 × 1.43 × 0.44 | 180 |
| 55 | `assets/models/dungeon/mirror_corridor/corridor.glb` | 152 | 13308 | 6 | 2.80 × 0.14 × 6.00 | 200 |
| 56 | `assets/models/dungeon/mirror_corridor/door.glb` | 232 | 18200 | 7 | 2.80 × 1.60 × 0.48 | 300 |
| 57 | `assets/models/dungeon/mirror_corridor/floor.glb` | 336 | 24592 | 7 | 13.00 × 0.15 × 9.00 | 400 |
| 58 | `assets/models/dungeon/mirror_corridor/prop_cracked_frame.glb` | 148 | 13416 | 6 | 1.00 × 1.54 × 0.36 | 400 |
| 59 | `assets/models/dungeon/mirror_corridor/prop_lantern_post.glb` | 196 | 14492 | 6 | 0.40 × 1.39 × 0.52 | 400 |
| 60 | `assets/models/dungeon/mirror_corridor/prop_mirror_mobile.glb` | 304 | 22248 | 7 | 1.02 × 1.46 × 0.78 | 400 |
| 61 | `assets/models/dungeon/mirror_corridor/prop_shard_arch.glb` | 184 | 15384 | 6 | 1.16 × 1.52 × 0.50 | 400 |
| 62 | `assets/models/dungeon/mirror_corridor/prop_shard_pile.glb` | 168 | 14708 | 7 | 0.91 × 0.86 × 0.94 | 400 |
| 63 | `assets/models/dungeon/mirror_corridor/wall.glb` | 156 | 12844 | 6 | 1.00 × 1.43 × 0.44 | 180 |
| 64 | `assets/models/dungeon/reflection_hall/corridor.glb` | 156 | 14008 | 7 | 2.80 × 0.15 × 6.00 | 200 |
| 65 | `assets/models/dungeon/reflection_hall/door.glb` | 204 | 16720 | 7 | 2.80 × 1.60 × 0.47 | 300 |
| 66 | `assets/models/dungeon/reflection_hall/floor.glb` | 376 | 26712 | 8 | 13.00 × 0.15 × 9.00 | 400 |
| 67 | `assets/models/dungeon/reflection_hall/prop_candelabra.glb` | 236 | 15604 | 3 | 0.51 × 1.39 × 0.43 | 400 |
| 68 | `assets/models/dungeon/reflection_hall/prop_gilt_mirror.glb` | 192 | 14636 | 5 | 0.98 × 1.74 × 0.42 | 900（大） |
| 69 | `assets/models/dungeon/reflection_hall/prop_gold_frame.glb` | 168 | 13704 | 5 | 0.94 × 1.53 × 0.36 | 400 |
| 70 | `assets/models/dungeon/reflection_hall/prop_offset_column.glb` | 224 | 16788 | 7 | 0.62 × 1.93 × 0.62 | 900（大） |
| 71 | `assets/models/dungeon/reflection_hall/prop_velvet_bench.glb` | 168 | 13132 | 5 | 1.13 × 0.64 × 0.51 | 400 |
| 72 | `assets/models/dungeon/reflection_hall/wall.glb` | 156 | 13816 | 7 | 1.00 × 1.43 × 0.45 | 180 |
| 73 | `assets/models/dungeon/shadow_nest/corridor.glb` | 200 | 16636 | 7 | 2.80 × 0.15 × 6.00 | 200 |
| 74 | `assets/models/dungeon/shadow_nest/door.glb` | 224 | 18028 | 7 | 2.80 × 1.61 × 0.48 | 300 |
| 75 | `assets/models/dungeon/shadow_nest/floor.glb` | 392 | 27452 | 7 | 13.00 × 0.15 × 9.00 | 400 |
| 76 | `assets/models/dungeon/shadow_nest/prop_bone_spire.glb` | 232 | 18076 | 5 | 0.76 × 1.46 × 0.62 | 400 |
| 77 | `assets/models/dungeon/shadow_nest/prop_cocoon.glb` | 264 | 19152 | 6 | 0.80 × 1.46 × 0.69 | 400 |
| 78 | `assets/models/dungeon/shadow_nest/prop_hand_pod.glb` | 328 | 25108 | 7 | 0.94 × 0.88 × 0.92 | 400 |
| 79 | `assets/models/dungeon/shadow_nest/prop_vine_pillar.glb` | 308 | 20776 | 6 | 0.74 × 1.81 × 0.74 | 900（大） |
| 80 | `assets/models/dungeon/shadow_nest/prop_web_arch.glb` | 200 | 17036 | 7 | 1.17 × 1.46 × 0.36 | 400 |
| 81 | `assets/models/dungeon/shadow_nest/wall.glb` | 156 | 13072 | 6 | 1.00 × 1.43 × 0.44 | 180 |
| 82 | `assets/models/dungeon/shared/boss_dais.glb` | 848 | 49828 | 9 | 5.24 × 1.18 × 5.47 | 900 |
| 83 | `assets/models/dungeon/shared/chest.glb` | 292 | 20804 | 7 | 0.97 × 0.94 × 0.66 | 500 |
| 84 | `assets/models/dungeon/shared/mirror_spring.glb` | 680 | 38504 | 6 | 3.14 × 1.27 × 3.14 | 700 |
| 85 | `assets/models/dungeon/shared/portal_next.glb` | 516 | 37132 | 9 | 2.00 × 1.76 × 1.88 | 700 |
| 86 | `assets/models/dungeon/shared/portal_return.glb` | 640 | 37856 | 8 | 2.58 × 1.60 × 2.48 | 700 |
| 87 | `assets/models/dungeon/shared/portal_rift.glb` | 308 | 22384 | 6 | 1.52 × 1.42 × 1.26 | 600 |
| 88 | `assets/models/dungeon/shared/rift_crystal.glb` | 268 | 18776 | 5 | 0.86 × 1.28 × 0.76 | 500 |
| 89 | `assets/models/dungeon/shared/shop_stall.glb` | 748 | 50072 | 13 | 3.00 × 2.19 × 1.31 | 1000 |
| 90 | `assets/models/dungeon/void_throne/corridor.glb` | 200 | 16076 | 6 | 2.80 × 0.15 × 6.00 | 200 |
| 91 | `assets/models/dungeon/void_throne/door.glb` | 228 | 18652 | 7 | 2.80 × 1.60 × 0.47 | 300 |
| 92 | `assets/models/dungeon/void_throne/floor.glb` | 364 | 25540 | 8 | 13.00 × 0.15 × 9.00 | 400 |
| 93 | `assets/models/dungeon/void_throne/prop_crimson_brazier.glb` | 252 | 17964 | 6 | 0.69 × 1.14 × 0.69 | 400 |
| 94 | `assets/models/dungeon/void_throne/prop_floating_shards.glb` | 244 | 16832 | 5 | 0.82 × 1.38 × 0.83 | 400 |
| 95 | `assets/models/dungeon/void_throne/prop_obsidian_spike.glb` | 160 | 12036 | 4 | 0.79 × 1.46 × 0.65 | 400 |
| 96 | `assets/models/dungeon/void_throne/prop_throne_banner.glb` | 208 | 17972 | 8 | 0.64 × 1.56 × 0.35 | 400 |
| 97 | `assets/models/dungeon/void_throne/prop_void_throne.glb` | 312 | 21796 | 5 | 1.00 × 1.90 × 0.90 | 900（大） |
| 98 | `assets/models/dungeon/void_throne/wall.glb` | 180 | 14628 | 6 | 1.00 × 1.43 × 0.44 | 180 |
| 99 | `assets/models/props/expo_banner.glb` | 384 | 24892 | 6 | 6.10 × 0.68 × 0.10 | 400 |
| 100 | `assets/models/props/park_cat.glb` | 868 | 57756 | 10 | 0.92 × 0.47 × 0.88 | 1200 |
| 101 | `assets/models/props/ring_toss_stall.glb` | 1988 | 116720 | 18 | 2.90 × 2.28 × 1.55 | 2500 |

**分组汇总**：

| 组 | 文件数 | 三角面 | 字节数 |
|---|---:|---:|---:|
| 10 主题套件（floor/corridor/wall/door） | 40 | 9604 | 730504 |
| 10 主题道具（prop_* ×5/主题） | 50 | 12051 | 895340 |
| shared 共享交互道具 | 8 | 4300 | 275356 |
| props 城镇道具 | 3 | 3240 | 199368 |
| **合计** | **101** | **29195** | **2100568** |

**面数投影（单层，最坏主题 final_glass）**：10 房 ×（1 地板 + 4 墙 + 2 门 + 4 道具）+ 9 走廊 = 31,292 面；加共享 4,300 = **35,592 面**（5 道具/房 = 38,112 面）。距 50,000 预算余 14,408 面（或 11,888），达标。

**主题逐项（floor / corridor / wall / door；5 道具之和）**：

| 主题 | floor | corridor | wall | door | 5 道具合计 | 道具清单 |
|---|---:|---:|---:|---:|---:|---|
| mirror_corridor | 336 | 152 | 156 | 232 | 1000 | cracked_frame(148)、lantern_post(196)、mirror_mobile(304)、shard_arch(184)、shard_pile(168) |
| shadow_nest | 392 | 200 | 156 | 224 | 1332 | bone_spire(232)、cocoon(264)、hand_pod(328)、vine_pillar(308)、web_arch(200) |
| glass_garden | 388 | 200 | 156 | 244 | 1072 | crystal_planter(209)、dew_lamp(200)、glass_bloom(219)、glass_vine_arch(276)、leaf_fan(168) |
| echo_abyss | 388 | 192 | 156 | 280 | 1292 | echo_horn(184)、resonance_ring(280)、ripple_basin(324)、sound_bell(324)、wave_stele(180) |
| reflection_hall | 376 | 156 | 156 | 204 | 988 | candelabra(236)、gilt_mirror(192)、gold_frame(168)、offset_column(224)、velvet_bench(168) |
| deep_mirror | 368 | 180 | 156 | 288 | 1032 | drowned_lamp(232)、mirror_ladder(168)、nested_gate(192)、water_obelisk(156)、well_ring(284) |
| cracked_vault | 360 | 192 | 168 | 188 | 1283 | amulet_stand(236)、broken_pillar(207)、coin_fountain(316)、cracked_safe(216)、treasure_pile(308) |
| frozen_glass | 392 | 188 | 140 | 224 | 1296 | frost_bloom(328)、frozen_pillar(264)、ice_arch(288)、ice_spire(184)、snow_lantern(232) |
| void_throne | 364 | 200 | 180 | 228 | 1176 | crimson_brazier(252)、floating_shards(244)、obsidian_spike(160)、throne_banner(208)、void_throne(312) |
| final_glass | 400 | 188 | 160 | 296 | 1580 | altar_steps(292)、crown_arch(252)、glass_saint(396)、halo_ring(380)、light_pillar(260) |

## 3. 渲染验收图（Cycles CPU，800×450，12 采样，逐张肉眼复核）

| 文件 | 字节 | 内容 | 验收结论 |
|---|---:|---|---|
| `docs/reports/v25_dungeon_blender_mirror_corridor.png` | 425092 | 碎镜回廊：深蓝地板中心八角镜核 + 12 片放射碎镜 + 冷青描边；墙菱形镜片 + 冷青灯带；门楣裂镜拱徽；5 件镜片/灯柱/碎镜堆/残镜道具 | 通过：主题辨识强、比例正常、5 道具可见、门洞中空 |
| `docs/reports/v25_dungeon_blender_shadow_nest.png` | 406967 | 影手巢穴：紫黑暗坑 + 紫光环 + 8 条脉管 + 四角网膜；紫灯带 + 斜缠藤条墙；爪角门；藤蔓柱/影茧/骨刺/卵荚/网拱 | 通过：暗紫氛围成立，脉管与角落道具清晰 |
| `docs/reports/v25_dungeon_blender_glass_garden.png` | 412380 | 琉璃庭院：青绿六瓣花菱 + 四角大玻璃叶 + 花坛方块；青绿灯带 + 叶形嵌片；花冠门；琉璃花/叶扇/花坛/藤拱/露珠灯 | 通过：绿松石色调与花叶母题明显区别于其他主题 |
| `docs/reports/v25_dungeon_blender_echo_abyss.png` | 426610 | 回音深渊：三圈同心涟漪 + 声盘；波纹墙；声钟门；声钟架/波环碑/共振环/号角/涟漪盆 | 通过：同心环 + 波纹读感好，道具位置无遮挡 |
| `docs/reports/v25_dungeon_blender_reflection_hall.png` | 434060 | 倒影回廊：3×3 菱形拼花 + 金对角交叉 + 中央金框；金腰线/金菱标墙；金色山花门；金边立镜/错位柱/空框/丝绒长凳/烛台 | 通过：灰金镜厅质感最好，一眼可辨 |
| `docs/reports/v25_dungeon_blender_deep_mirror.png` | 413215 | 深镜迷宫：两圈方形回廊线 + 中央八角深井；嵌镜板墙；三重镜框门；井口/镜门/方尖碑/斜梯/沉水灯 | 通过：最暗最雾，方形迷宫线与深井明确 |
| `docs/reports/v25_dungeon_blender_cracked_vault.png` | 414805 | 裂镜宝库：四块大石板 + 8 条金裂 + 中央库徽钥匙孔；金裂墙；断楔石门；宝物堆/破柱/金库柜/金币泉/金饰架 | 通过：暖金与石缝质感清楚，宝物道具密度足 |
| `docs/reports/v25_dungeon_blender_frozen_glass.png` | 406062 | 霜镜秘廊：六臂大雪花 + V 形短枝 + 亮冰珠 + 六边霜核；冰棱墙；冰冠门；冰柱簇/霜花/冰封柱/冰拱/霜灯 | 通过：冰白高亮与雪花轮廓最醒目 |
| `docs/reports/v25_dungeon_blender_void_throne.png` | 414903 | 虚空镜座：双层八角台座 + 血红光环 + 四向血纹射线 + 黑曜齿；血红灯带 + 黑牙墙；三尖冠门；王座/浮刺/火盆/浮刃/旗柱 | 通过：血红暗调与王座剪影鲜明 |
| `docs/reports/v25_dungeon_blender_final_glass.png` | 430335 | 终焉镜界：白金礼仪双环 + 8 道放射光芒 + 四向金线；白金灯带墙；圆环光轮门；祭坛/镜环/圣光柱/圣像/冠冕拱 | 通过：最亮最圣洁，与霜镜的雪花/裂镜的暖金区分明显 |
| `docs/reports/v25_props_blender_town.png` | 371024 | 城镇：套圈摊（红白条纹棚/柜台/招牌/奖品架）+ 世博横幅（红底金徽 + 挂绳挂环）+ 公园橘猫（圆垫/食盆） | 通过：三件套同框比例正常，无遮挡，招牌/横幅无文字 |
| `docs/reports/v25_props_blender_town_closeup.png` | 326236 | 公园橘猫近景：趴姿橘猫（耳/眼/粉鼻/前爪/背纹/卷尾）+ 圆垫 + 蓝食盆猫粮 | 通过：造型可爱可读，高 0.465m |
| `docs/reports/v25_props_blender_shared.png` | 368829 | 共享道具同场：Boss 台座/商店摊位/下一层镜梯/返回镜门/镜泉/裂隙/宝箱/裂隙水晶 | 通过：8 件全可辨，配色中性偏冷 + 青/紫发光，可融入各主题 |

所有 13 张图均用 `Read` 工具打开看过：无黑屏、无比例异常、无大面积过曝/死黑；主题之间轮廓/摆件/灯带颜色/地面纹样均不同（非换色复用）。渲染曾因 Blender 中文界面导致材质未写入（全灰）与 `ring_xy` 顶面错位（垫子黑洞）各回炉一次，均已从源头修复并重渲。

## 4. 给集成方的特别注意（浓缩版；完整见设计文档 §4–§5）

- **尺寸/坐标**：1 unit = 1m；glTF/Godot Y 上、+Z 为正面；`floor` 13×9 顶面 y=0（基座 -0.12）、`corridor` 2.8×6、`wall` 1.0×1.425×0.40（主体 1.35，沿 X 缩放拼长墙）、`door` 2.80 宽 × 1.54–1.61 高，**门洞净空 2.32×1.30**、`prop_*` 原点底面中心、正面 +Z、占地 ≤1.25²、高 ≤1.58（7 个大型 1.72–1.93：`prop_vine_pillar / prop_sound_bell / prop_gilt_mirror / prop_offset_column / prop_frozen_pillar / prop_void_throne / prop_light_pillar`）。
- **替换映射**：`_build_room` 的 `add_plane`+网格 → `floor.glb`；`_build_corridor` 的 `add_plane` → `corridor.glb`（`scale.z=length/6`，X 向转 90°）；`_wall()` → `wall.glb`（`scale.x=段长`；位置 `(pos.x,0,pos.z)`）；`_add_portal` → shared `portal_return/portal_next/portal_rift`；`_add_chest` → `chest.glb`（保持 `Chest` 节点名/`room['chest_node']`）；`_add_shop_prop` → `shop_stall.glb`（`(c.x,0,c.z-2.75)`）；`_add_rest_prop` → `mirror_spring.glb`（`(c.x,0,c.z)`）。`_add_replica_room_decor / _add_floor_ring / _build_lights / _add_room_label` 保留。
- **摆放规则**：全部无碰撞；不得占门洞/走廊口（`|x|≤1.6` 或 `|z|≤1.6` 通道带）、`portal_pos` 半径 1.9m、`chest_pos` 1.4m、`event_pos` 1.9m、`boss_pos` 2.2m、房间中心战斗区；推荐四角 `(±4.55,±2.55)` 与贴墙 `(±2.9,±2.65)/(0.15,±3.45)`；每房 4–5 个、确定性哈希选取；大型只靠墙。
- **`_next_ring_mat` 解锁/封印变色**：GLB 是静态网格 → 需在 `portal_next` 实例下保留/追加一个细环（`TorusMesh` 或旧 `_add_floor_ring` 风格）供 `_update_next_portal_visual()` 改色；或遍历子材质覆盖。`boss` 房建议移除旧 `_add_floor_ring(c,3.0)`（会埋在 `boss_dais.glb` 下）。
- **不能动**：`ROOM_HALF_W/H、SPACING_X/Z、WALL_H/T、CORRIDOR_HALF、COMBAT_MARGIN`；`rooms` 字典字段/`room_order`/`layout`；房间矩形 13×9 与 `room_combat_rect`；`room_at/room_entry_pos/monster_spawns/boss_spawn_pos/portal_pos/portal_room_id/find_path/reachable_from/uncleared_combat_rooms/is_next_portal_unlocked/set_next_portal_unlocked/open_chest`；`ActionCombat`/`Chest`/`Label3D` 节点名；`data/mirror_floors.json`；`--stage=dungeon[_N]`、`--ui-test=dungeonflow|nighttest|halltest|mirroruitest|saveflow`、`--flow`、`--story-test=2009-03-02`。
- **城镇**：`ring_toss_stall.glb` 2.90×2.28×1.55、原点底面中心、正面 +Z（建议 `(-2.4,0,0.94)`，障碍扩为约 `Rect2(-3.85,0.22,2.90,1.55)`）；`expo_banner.glb` 布面 5.70×0.44（整体 6.10×0.675×0.105，原点在流苏最低点 y=0，布面 y 0.08–0.52；对齐旧中心 1.66 用 `position.y=1.36`、`z=-2.72`）；`park_cat.glb` 0.915×0.465×0.884、正面 +Z（可直接放旧 `ParkCat` 位置 `(-3.6,0,2.3)` / yaw 168°，障碍约 `Rect2(-4.02,1.88,0.84,0.84)`）。
- **材质**：Principled BSDF 纯色（sRGB→线性写入 baseColorFactor）+ Emission（部分含 `KHR_materials_emissive_strength` 0.22–3.2）；无贴图/无 Alpha/无动画/无相机灯光/无骨骼；flat shading；若整体过亮可统一把 GLB 的 `emission_energy_multiplier` ×0.7–0.9。

## 5. 遇到的问题与取舍

1. **Blender 5.2 中文界面节点名**：`mat.node_tree.nodes.get("Principled BSDF")` 返回 None（实际名为「原理化 BSDF / 材质输出」），导致首版导出全为默认灰 0.8 材质、Cycles 图全白。已改为按 `node.type`（`BSDF_PRINCIPLED` / `OUTPUT_MATERIAL`）查找，重新导出后材质/发光全部正确写入 GLB（例：floor baseColorFactor `[0.022,0.03,0.073]`、glow `emissiveFactor [0.196,0.711,1]` + strength 2.4）。
2. **`ring_xy` 顶面用错层**：原实现把顶面画在 z0 层（导致高环内部露黑、垫子出现黑洞、圆环无顶）。已改为顶层顶点偏移 `2*m` 并修正端盖方向；全量重建重渲。
3. **MCP 沙箱**：`bpy.ops.wm.read_factory_settings/read_homefile` 被禁；改用 `clean_scene()` 手动移除 objects/meshes/materials/cameras/lights/worlds，稳定且 0.2s/资产。
4. **门洞净空**：首版门楣过低（1.06m）；按角色高 1.70m 与走廊墙高 1.35 的既有比例，改为立柱 1.46 + 门楣 1.30–1.50 + 顶部徽饰至 1.54–1.61，**净空 2.32×1.30m**，并把各主题门饰重排到门楣正面/顶部，避免垂入通道。
5. **城镇横幅原点**：流苏原会落到 y=-0.08；给 Builder 加 `z_off` 整体抬 0.08，使最低点=0、布面 y 0.08–0.52；接入换算见 §4/§5。
6. **贴图取舍**：按规则不贴纹理；主题差异靠几何母题 + 配色 + Emission，10 主题占 90 个 GLB 但总共仅 2.0MB。
7. **墙纹样拉伸**：墙模块 1.0m 为可缩放设计；集成按整段缩放时嵌饰会拉长（预览可见），换取整层 < 4 万面的预算。未改成 1m 平铺以避免面数爆炸。
8. **角色 1.70m 高过墙 1.425m / 门洞 1.30m**：沿用原工程低墙比例与 1.55m 门高规格的必然结果；如需改变需作者定夺（属玩法/比例改动，未擅自处理）。
9. **大型道具 7 件**：按需求「少数靠墙大型可到 1.9m」标注并在设计文档列出；其余 43 件全部 ≤1.58m。
10. **未接入 Godot 视觉验证**：按分工不运行 Godot/pipeline；Blender 渲染是导入实际导出的 GLB 后布景（非源码模型），等同于验证 GLB 可用性；Godot 实机灯光/材质导入表现需集成后复核。

## 6. 确认

- **未运行**：Godot（任何命令）、`pipeline.py`、`validate.py`、`tools/bake_*.gd`、i18n 合并、任何 git commit / push。
- **未修改**：`scripts/**`、`data/**`、`scenes/**`、其它已有文件（仅新建/写入 §1 所列路径；`git status` 若有需要由主代理核对）。
- **校验结果**：`v25_validate_glb.py` 遍历 101 个 GLB：**ALL GLB CHECKS PASSED (0 failures)**；每文件 1 节点、1 网格、1 个以上 primitive、无相机/灯光；预算 100% 达标。
- **总量**：101 文件 / 29,195 三角面 / 2,100,568 字节；生成耗时约 3.2s（主题 2.8s + shared 0.3s + town 0.1s）；渲染总耗时约 65s（10 主题 50s + 城镇 8s + 共享 4s）。

## 7. 复现命令（Blender 无界面桥接）

```powershell
start "" "D:\Blender\blender.exe" --background --online-mode --command blender_mcp
zcode-python C:\Users\admin\Temp\v25_call.py build_dungeon build_themes "[]" 300
zcode-python C:\Users\admin\Temp\v25_call.py build_dungeon build_shared "[]" 120
zcode-python C:\Users\admin\Temp\v25_call.py build_town build_town "[]" 120
zcode-python C:\Users\admin\Temp\v25_validate_glb.py
zcode-python C:\Users\admin\Temp\v25_call.py render_preview render_all_themes "[]" 400
zcode-python C:\Users\admin\Temp\v25_call.py render_preview render_town_all "[]" 300
zcode-python C:\Users\admin\Temp\v25_call.py render_preview render_shared "[\"C:/Users/admin/Desktop/破裂的世界/docs/reports/v25_props_blender_shared.png\"]" 300
```

（`v25_call.py` 为临时桥接调用器：`<module> <func> [json_args] [timeout]`；它把 `tools/blender` 与 `C:\Users\admin\Temp` 加入 `sys.path` 并 reload 模块后调用函数。）
