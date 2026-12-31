# v2.6 季节服装 GLB 独立审计报告（S4）

- 审计日期：2026-12-31
- 审计对象：`assets/models/characters/` 下 54 个季节服装 GLB（27 角色 × `_summer` / `_winter`）及 27 个基础 GLB
- 审计性质：独立只读审计（不修改模型/代码/数据，只写本报告）；不 git commit / push
- 结论：**通过**（54 个 GLB 技术规格全部通过；8/8 张分组渲染图齐全，27/27 个角色完成视觉复核；另以游戏内实拍 `v26_home_summer/winter.png` 作实机旁证）

---

## 一、审计方法

1. **独立纯 Python GLB 解析**（不信任 S1 自述、不调用 S1 脚本）：
   - `C:/Users/admin/Temp/s4_audit_glb.py`：逐字节解析 GLB（12 字节头 + JSON chunk + BIN chunk），校验 magic/version/长度/分块/缓冲长度/accessor 越界/索引越界；统计三角面（indices accessor count ÷ 3，无 indices 时 POSITION count ÷ 3）、节点层级、材质、用 **POSITION 原始顶点 + 节点世界矩阵** 计算精确包围盒（不是只取 accessor min/max）。
   - `s4_analyze.py` / `s4_palette_check.py` / `s4_bone_check.py` / `s4_bone_only_check.py` / `s4_extra_check.py`：统计、材质色板、骨骼 rest 变换对比、附加服装节点位置检查。
   - `s4_spotcheck_independent.py`：另写一套不依赖前者的极简解析器，对抽查模型重新计算面数、高度、脚底、层级、材质（两套结果一致）。
   - `s4_manifest_check.py`：与 `docs/reports/v26_outfits_manifest.json` 逐字段比对。
2. **渲染图检查**：`docs/reports/` 现有 `v26_outfits_{students,adults,lab,town}_{summer,winter}.png` **8/8 张齐全**（其中 `adults` / `lab` 4 张最初缺失，由协调方于 10:20–10:22 用同一 `tools/blender/characters_seasonal.py` 的 `render_group` 离线无界面 Cycles CPU、8 samples 补渲染；本审计只读查看，未自行重渲）；另查看游戏内实拍 `v26_home_summer.png` / `v26_home_winter.png` 作实机旁证；全部用图片查看工具逐张目视检查（结果见第八节）。
3. **基础文件未改动核对**：`os.stat` mtime + git（`D:\Android\git\cmd\git.exe status`）确认 27 个基础 GLB 无修改、54 个新 GLB 与 54 个 `.import` 为新增未跟踪文件。
4. **未做/未占用项**：**未调用 Blender MCP**（端口 9876 上 Blender 进程仍在、S1 可能仍在使用，按任务要求不强行占用，也不 taskkill）；未启动 Godot 实际导入渲染或游戏运行（纯文件解析 + 已有截图）。抽查模型用独立纯 Python 解析复核。

---

## 二、覆盖面与文件完整性

| 项目 | 实测 | 判定 |
|---|---|---|
| 基础 GLB | 27 个（27 个 id） | — |
| 新 GLB | 54 个 = 27 ×（`_summer` + `_winter`） | 全覆盖 |
| 遗漏 / 多余 | 遗漏 0 / 多余 0（目录内除 27 基础 + 54 新外无其它 `.glb`） | PASS |
| `.import` 文件 | 54/54 存在（Godot 已导入） | PASS |
| git 状态 | `assets/models/characters` 下 108 个未跟踪文件（54 GLB + 54 `.import`）；已跟踪文件 0 修改 | 基础模型未被改动 |
| 基础 GLB mtime | 27/27 均为 2026-12-19（15 个）/ 12-21（10 个 town_*）/ 12-24（`man_in_black`）/ 12-25（`lu_zhao`），全部早于今日 S1 生成时间（今日 09:47–09:48） | PASS |
| 54 新 GLB 总字节 | **2,490,328 字节**（2.49 MB 十进制 / 2.37 MiB） | 与预期 ~2.49MB 一致 |
| 单文件大小 | 38,056 – 64,644 字节，均值 46,117，中位 45,704 | — |
| 27 基础 GLB 总字节 | 993,868 字节（29,396 – 60,584） | 参考 |
| 分组（manifest） | students 7 + adults 4 + lab 6 + town 10 = 27；分组覆盖 27/27、无重复/遗漏 | 一致 |

---

## 三、GLB 结构与三角面

### 结构
- 54/54 通过：magic = `glTF`、version = 2、声明长度 = 实际长度、JSON 为第 1 chunk、BIN 为第 2 chunk、无多余 chunk/尾部字节、无外部 buffer uri、accessor 不越界、索引不越界、无 accessor 读取异常、`no_geometry` / `no_meshes` 0 个。
- 每文件 scene 默认索引 0，唯一非空场景名 `S1_GEN`；所有 54 个新文件额外带 **84 个空 Scene**（`scenes` 数组共 85 项，仅第 0 项有节点）——见 P2-1。
- 每文件每个 mesh 节点只被引用一次（无重复实例化导致的面数翻倍）；全部为 triangles 模式（无点/线/条带）。
- 无 skin、无 animation、无 camera、无扩展（`extensionsUsed` 为空）。

### 三角面（要求新模型 300–800）
| 集合 | 数量 | min | max | mean | 中位 | <300 | >800 |
|---|---:|---:|---:|---:|---:|---:|---:|
| 夏装 `_summer` | 27 | 360 | 576 | 429.19 | 424 | 0 | 0 |
| 冬装 `_winter` | 27 | 348 | 612 | 426.07 | 424 | 0 | 0 |
| **新模型合计** | **54** | **348** | **612** | **427.63** | **424** | **0** | **0** |
| 基础模型（参考） | 27 | 264 | 540 | 338.52 | 340 | 9 | 0 |

- 新模型 54/54 在 **300–800** 区间内；最小 348（`town_jog_uncle_winter` / `town_kite_aunt_winter` / `town_lao_zhao_winter` / `town_walk_aunt_winter` / `town_xu_clerk_winter`），最大 612（`lu_zhao_winter`）。
- 相对基础模型新增：夏装 +0 ～ +120 面，冬装 +60 ～ +108 面（`man_in_black_summer` 与基础同为 444 面，但服装节点已替换为短袖结构）。
- 基础模型有 9 个低于 300 面（最小 264，属既有资产，不适用新模型要求）。

### 逐角色面数与高度差（全 27 角色）

| id | 分组 | 基础面数 | 夏装面数 | 冬装面数 | 夏-基 | 冬-基 | 高度差 夏/冬 (%) |
|---|---|---:|---:|---:|---:|---:|---|
| lin_zhou | students | 316 | 436 | 412 | +120 | +96 | +0.0000 / +0.0000 |
| lu_zhao | students | 540 | 576 | 612 | +36 | +72 | +0.0100 / +0.0100 |
| gu_qinglan | students | 352 | 472 | 448 | +120 | +96 | +0.0000 / +0.0000 |
| xia_zhi | students | 376 | 484 | 460 | +108 | +84 | +0.0000 / +0.0000 |
| student_a | students | 280 | 400 | 376 | +120 | +96 | +0.0000 / +0.0000 |
| student_b | students | 352 | 472 | 448 | +120 | +96 | +0.0000 / +0.0000 |
| student_c | students | 376 | 496 | 472 | +120 | +96 | +0.0000 / +0.0000 |
| lin_yue | adults | 340 | 424 | 424 | +84 | +84 | +0.0000 / +0.0000 |
| su_qing | adults | 356 | 428 | 440 | +72 | +84 | +0.0000 / +0.0000 |
| chen_li | adults | 376 | 424 | 460 | +48 | +84 | +0.0000 / +0.0000 |
| man_in_black | adults | 444 | 444 | 516 | +0 | +72 | +0.0100 / +0.0100 |
| zhong_huaiyuan | lab | 388 | 472 | 496 | +84 | +108 | +0.0000 / +0.0000 |
| fang_lan | lab | 428 | 512 | 536 | +84 | +108 | +0.0000 / +0.0000 |
| gao_yuan | lab | 376 | 460 | 484 | +84 | +108 | +0.0000 / +0.0000 |
| xu_wen | lab | 304 | 388 | 412 | +84 | +108 | +0.0000 / +0.0000 |
| researcher_a | lab | 364 | 448 | 472 | +84 | +108 | +0.0000 / +0.0000 |
| researcher_b | lab | 340 | 424 | 448 | +84 | +108 | +0.0000 / +0.0000 |
| town_wang_jie | town | 300 | 396 | 360 | +96 | +60 | +0.0100 / +0.0100 |
| town_xu_clerk | town | 264 | 372 | 348 | +108 | +84 | +0.0100 / +0.0100 |
| town_lao_zhao | town | 288 | 384 | 348 | +96 | +60 | +0.0100 / +0.0100 |
| town_chess_grandpa | town | 288 | 396 | 372 | +108 | +84 | +0.0100 / +0.0100 |
| town_walk_aunt | town | 264 | 360 | 348 | +96 | +84 | +0.0100 / +0.0100 |
| town_grandpa_kid | town | 276 | 384 | 360 | +108 | +84 | +0.0100 / +0.0100 |
| town_fishing_grandpa | town | 288 | 396 | 372 | +108 | +84 | +0.0100 / +0.0100 |
| town_kite_aunt | town | 276 | 360 | 348 | +84 | +72 | +0.0100 / +0.0100 |
| town_jog_uncle | town | 264 | 360 | 348 | +96 | +84 | +0.0100 / +0.0100 |
| town_liu_shen | town | 324 | 420 | 384 | +96 | +60 | +0.0100 / +0.0100 |

（高度差为四舍五入到 2 位小数的百分比；精确最大值见第五节。）

---

## 四、节点与层级

- **54/54 全部层级正确（0 缺失、0 重复、0 父级错误）**：
  - 8 个必需名称 `Hips / Head / ArmL / ArmR / ForeL / ForeR / LegL / LegR` 在 54 个文件中各出现恰好 1 次。
  - `Hips` 为唯一根节点（无父级，且是默认场景 scene 0 的根节点），无分组中间层（`via_group = 0`）。
  - `Head`、`ArmL`、`ArmR`、`LegL`、`LegR` 直接为 `Hips` 的子；`ForeL` 直接为 `ArmL` 的子；`ForeR` 直接为 `ArmR` 的子。
  - 除 `Hips` 外无其它根节点；所有附加服装节点都挂在 `Hips` 或其下（手臂/前臂/头部）节点下。
- **所有节点仅含 translation（无 rotation/scale/matrix），非单位缩放节点 0 个**；骨架为标准 T-pose 静止姿态，与基础模型一致。
- **骨骼 rest 变换对比基础模型**：旋转矩阵 54/54 完全一致（差 0）；位置差在 30 个变体为 0，另 24 个变体（`lu_zhao`、`man_in_black` 与 10 个 `town_*` 的基础模型原本多一个 `Scene` 包装节点）≤ **0.00061 m（0.61 mm）**，为统一的坐标归一化，可忽略。
  - 说明：基础模型 `lu_zhao`、`man_in_black` 与 10 个 `town_*` 的 `Hips` 父级是名为 `Scene` 的旧包装节点；**新变体统一为 `Hips` 直接做根**（属修正/改进，不算问题）。
- **服装几何变化（符合换装逻辑）**：
  - 15 个夏装模型把 `upper_arm` / `upper_arm.001` 皮肤网格沿手臂下移 0.077–0.086 m，由新增的 `sleeve` / `sleeve_cuff` 覆盖上臂（短袖露前臂）；`lu_zhao` 用 `upper_skin` 新节点。
  - `town_jog_uncle` 夏装把 `calf` / `calf.001` 下移 5.1 mm（配合新增 `shorts` 短裤）。
  - 新增服装节点全部位于身体合理范围内（例：`lin_zhou_summer` 的 `sleeve` 挂在 ArmL/ArmR、中心 y≈1.303；`lin_zhou_winter` 的 `scarf_wrap` y=1.365–1.448、`scarf_tail_a/b` y≈1.14–1.39、`cuff` 挂在 ForeL/ForeR；`town_wang_jie_winter` 的 `coat_hem` y=0.67–0.83、`scarf_wrap` y=1.296–1.376、`cuff` 挂在 ForeL/ForeR），无零尺寸/异常缩放/脱离身体的附件。

---

## 五、尺寸（包围盒）

- 方法：读取每个 primitive 的 POSITION 顶点（float32），按节点世界矩阵变换后求并集 AABB（另一套独立解析器交叉验证抽查模型一致）。
- 新模型整体高度范围：**1.57775 – 1.80438 m**（与基础模型一致；最矮 `xia_zhi` / 最高 `man_in_black`）。
- **高度差（新 vs 基础）**：54 个变体全部 ≤ **0.00844%**（精确最大：`town_grandpa_kid_summer` +0.00844%；其次 `town_grandpa_kid_winter`、`town_fishing_grandpa` 等约 +0.0076%～+0.0084%；`lu_zhao` / `man_in_black` / 10 个 `town_*` 约 +0.008%～+0.010% 内）。**远低于 ≤5% 的判据**。
- **脚底最低点 y**：54 个变体 -0.00022 ～ 0.00000 m（**|y| ≤ 0.00022 m，远在 ±0.03 m 内**）；与基础模型一致（基础为 0.0 或 -0.0002 左右）。
- 无任何变体因围巾/外套/帽子改变总高度超过 0.0002 m。

---

## 六、材质

- 54/54：`images` 不存在、`textures` 不存在、`samplers` 不存在；材质中无任何 `*Texture` 引用；**无贴图**。
- 材质数：每模型 **8 – 13** 个（均值 10.39），全部 ≤ 16。
- 材质因子（按 glTF 默认值语义读取并确认均为显式写入）：
  - `metallicFactor` 全部 = **0**（0/54 异常，0 个省略）；
  - `roughnessFactor` 全部 = **0.95**（0/54 异常）；
  - `emissiveFactor` 全部为 0 / 无，无 `KHR_materials_emissive_strength`；
  - 无 KHR 扩展、无 `doubleSided` 之外的异常（全部 `doubleSided:true`，与基础模型一致）。
- **季节差异的静态证据**：
  - 54/54 夏装与冬装的材质色板集合均不相同（`all summer/winter palettes differ = True`）。
  - 节点层面：夏装新增 `sleeve`、`sleeve_cuff`、`upper_skin`、`shorts`、`button_*`、`placket`、`emblem` 等；冬装新增 `scarf_wrap`、`scarf_tail(_a/_b)`、`back_collar`、`cuff`、`coat_hem`、`coat_tail`、`stand_collar` 等。
  - 备注：6 个冬装的色板集合与基础色板完全相同（`man_in_black`、`town_chess_grandpa`、`town_jog_uncle`、`town_kite_aunt`、`town_liu_shen`、`town_xu_clerk`），但它们的冬装仍有新增的外套/围巾几何节点（色板复用原有深色/肤色），夏装则另有浅色/露臂变化；不影响夏/冬差异判定。

---

## 七、Manifest 核对（`docs/reports/v26_outfits_manifest.json`）

- 文件存在（55,589 字节，生成时间 10:07:31）；schema `pojie_shijie.v26_outfits_manifest.v1`；`total_files=54`、`total_bytes=2490328`、`tris_min=348`、`tris_max=612`、`height_diff_max_pct=0.012`、`failed_count=0`、`failures=[]`。
- 条目 54 条，(id, season) 唯一 54，与 27×2 期望集合完全一致（缺失 0、多余 0）；groups 共 27 id，无缺失/重复/多余。
- **逐项比对结果（54/54 全部通过）**：
  - `tris`、`verts`、`bytes`、`height`、`height_base`、`n_materials`、`hierarchy_ok`、`no_textures`、`file`、`group` 全部一致（0 差异）。
  - `hips_location` 与 GLB `Hips` 节点 y 平移 54/54 一致（差 ≤2 mm 内，实际全部 ≤0.2 mm）。
  - 所有 `*_ok` / `all_ok` 标记为 true 的 54 条经实测全部确实为 true（`hierarchy_ok`、`tris_ok`、`height_ok`、`feet_ok`、`materials_ok`、`no_textures`、`all_ok`），未发现“自报通过但实测失败”。
- 差异（均为非实质）：
  1. **材质名后缀**：manifest 的 `material_names` 54 条全部带 Blender 重名后缀（如 `S1_16161C.033`），而 GLB 内实际材质名为 `S1_16161C`；去掉 `.xxx` 后缀后基名集合与数量完全一致（54/54）。属 manifest 记录来源（Blender 重导入名）与导出文件命名差异。
  2. **height_diff_max_pct 精度**：manifest 记 0.012（8 条 `height_diff_pct` 记 0.011/0.012），按 GLB 实测精确计算最大为 0.00844%（因 manifest 高度只保留 4 位小数，1.6590 vs 1.6592 的舍入导致 0.003–0.004 个百分点差）。两种口径都远小于 5%。

---

## 八、验收渲染图检查

### 8.1 文件齐全性（8/8 齐全）
| 文件 | 状态 | 尺寸/字节 | 备注 |
|---|---|---|---|
| `v26_outfits_students_summer.png` | 存在 | 939×520 / 1,068,282 | mtime 09:46:04 |
| `v26_outfits_students_winter.png` | 存在 | 939×520 / 607,486 | mtime 09:46:29 |
| `v26_outfits_adults_summer.png` | 存在（后补） | 727×700 / 601,170 | mtime 10:20:45，协调方用 `render_group` 补渲染（8 samples） |
| `v26_outfits_adults_winter.png` | 存在（后补） | 727×700 / 607,399 | mtime 10:21:04，同上 |
| `v26_outfits_lab_summer.png` | 存在（后补） | 840×542 / 461,349 | mtime 10:21:22，同上 |
| `v26_outfits_lab_winter.png` | 存在（后补） | 840×542 / 484,053 | mtime 10:22:10，同上 |
| `v26_outfits_town_summer.png` | 存在 | 1266×520 / 808,720 | mtime 09:46:48 |
| `v26_outfits_town_winter.png` | 存在 | 1266×520 / 800,458 | mtime 09:47:10 |

- `adults` / `lab` 4 张分组图最初缺失（S1 已结束），后由协调方于 10:20–10:22 补齐；8/8 齐全后本审计逐张目视复核，覆盖全部 27 个角色。
- `students`/`town` 4 张的 `.png.import` 于 10:13:49 生成；后补 4 张是否已被 Godot 重新导入不影响本审计（PNG 文件本身完好）。

### 8.2 逐图目视检查（已存在的 4 张）
**students（7 人：lin_zhou、lu_zhao、gu_qinglan、xia_zhi、student_a、student_b、student_c）— 与 manifest 7 人一致**
- 夏装：全员短袖，露出前臂/上臂肤色；白/浅色短袖校服衬衫 + 藏青裙/长裤；`xia_zhi` 橙色领巾；`gu_qinglan`、`student_b`、`xia_zhi` 白袜露腿；`lu_zhao` 白底红黑细节短袖；`lin_zhou` 背带/背包。
- 冬装：全员深蓝长袖外套/长裤或裙 + 黑袜；每人围巾颜色区分（`lin_zhou` 灰、`lu_zhao` 红（白大褂外套）、`gu_qinglan` 红、`xia_zhi` 橙、`student_a` 灰、`student_b` 红、`student_c` 灰）。
- 身份保留：发型/发色/头身比例与夏装一致（`xia_zhi` 棕色双马尾、`gu_qinglan` 黑发发髻、`student_b` 棕发、`lin_zhou`/`student_a`/`student_c` 黑短发），无破损、无缺件、无严重穿模、脚底齐平、比例与身高一致。
- 结论：**通过**（7/7 夏冬差异明显、身份保留、观感正常）。

**town（10 人：town_wang_jie、town_xu_clerk、town_lao_zhao、town_chess_grandpa、town_walk_aunt、town_grandpa_kid、town_fishing_grandpa、town_kite_aunt、town_jog_uncle、town_liu_shen）— 与 manifest 10 人一致**
- 夏装：短袖上衣（棕/蓝/米/绿/紫红/浅蓝/绿/橙/红/青蓝）+ 围裙/帽子保留；`town_jog_uncle` 红短袖 + 白短裤露小腿；`town_lao_zhao` 米色短袖 + 蓝围裙。
- 冬装：全员长袖 + 浅色围巾（多数米白/浅灰）+ 长裤；`town_wang_jie` 棕色外套 + 米色围巾；`town_jog_uncle` 红色长袖 + 深色长裤 + 白围巾（与夏装白短裤差异明显）；`town_lao_zhao` 米色长袖 + 蓝围裙 + 围巾（色板接近夏天但袖长/围巾可见）。
- 身份保留：帽子（`town_chess_grandpa` 深色帽、`town_fishing_grandpa` 草帽、`town_liu_shen` 草帽）、围裙（`town_wang_jie`/`town_lao_zhao`/`town_liu_shen`）、发色/肤色与站姿全部保留；无破损、无缺件、无严重穿模、脚底齐平、比例一致。
- 小瑕疵：顶部角色名标签文字有重叠（长 id 互相压字），属渲染排版问题，非模型问题（P2）。
- 结论：**通过**（10/10 夏冬差异可辨、身份保留、观感正常）。

**adults（4 人：lin_yue、su_qing、chen_li、man_in_black）— 与 manifest 4 人一致（后补图，已复核）**
- 夏装：全员短袖、露前臂；`lin_yue` 灰色短袖衬衫 + 深色长裤 + 眼镜；`su_qing` 米色短袖上衣 + 棕色围裙；`chen_li` 白色短袖衬衫 + 深色门襟/领带 + 眼镜；`man_in_black` 黑色短袖 + 暗红领带 + 深色长裤。
- 冬装：全员长袖外套 + 围巾；`lin_yue` 灰外套 + 蓝灰围巾 + 白衬衫；`su_qing` 米色长外套 + 围巾 + 棕围裙；`chen_li` 白长袖 + 蓝灰围巾；`man_in_black` 黑色长外套（下摆/立领明显、长袖）+ 白衬衫暗红领带（深色装束下围巾不明显，但外套/袖长差异清楚可见）。
- 身份保留：眼镜（`lin_yue`、`chen_li`）、发髻（`su_qing`）、领带（`man_in_black`）、发色/体型/站姿全部保留；无破损、无缺件、无穿模、脚底齐平、比例正常、标签清晰。
- 结论：**通过**（4/4 夏冬差异明显、身份保留、观感正常）。

**lab（6 人：zhong_huaiyuan、fang_lan、gao_yuan、xu_wen、researcher_a、researcher_b）— 与 manifest 6 人一致（后补图，已复核）**
- 夏装：全员白色短袖实验大褂（露前臂/上臂肤色）+ 深色门襟/领带 + 胸牌（蓝/黄/紫）+ 深色长裤；`zhong_huaiyuan` 灰发眼镜、`fang_lan` 黑发发髻、`gao_yuan` 棕发眼镜、`xu_wen` 黑短发、`researcher_a` 黑发眼镜、`researcher_b` 棕波波头 + 紫色领带。
- 冬装：全员白色长袖大褂（袖口到手腕、露手背）+ 围巾（`zhong_huaiyuan`/`fang_lan`/`gao_yuan`/`xu_wen`/`researcher_a` 蓝灰或深蓝，`researcher_b` 紫色）+ 胸牌保留；发色/眼镜/发型与夏装完全对应。
- 无破损、无缺件、无穿模、脚底齐平、比例正常、标签清晰不重叠。
- 结论：**通过**（6/6 夏冬差异明显、身份保留、观感正常）。

**游戏内实拍补充旁证（`docs/reports/v26_home_summer.png` / `v26_home_winter.png`，其他代理产出的实机截图，非本审计产出）**
- `v26_home_summer.png`（2009-07-01 周三 上午，中文界面）：床上的主角林昼穿浅色短袖夏装，餐桌旁的苏晴穿浅色短袖夏装。
- `v26_home_winter.png`（2009-03-03 周二 早晨，英文界面）：林昼穿深蓝长袖外套冬装，苏晴穿深色长袖冬装，门口的林岳穿深色长袖外套。
- 两张实拍说明游戏内季节换装链路对主角与父母确实生效，与分组渲染图一致。

---

## 九、抽查（独立复核 2 个模型）

使用**第二套独立极简解析器**（`s4_spotcheck_independent.py`，仅按 GLB 规范读头/JSON/BIN、用 struct 直接读 float32、只按节点平移累加算世界 y，不引用审计主脚本）复核：

1. **`lin_zhou`（基础 / `lin_zhou_summer` / `lin_zhou_winter`）**
   - 基础：33,620 字节 / 316 面 / 高 1.69758 / 脚底 0 / 材质 9 个（metal 0，rough 0.95，无贴图）/ Hips 根 + 5 子骨 + Fore 两级正确。
   - 夏装：46,860 字节 / 436 面 / 高 1.69758（0.0000%）/ 脚底 0 / 材质 10 个（全 metal 0、rough 0.95、无贴图）/ 层级正确；新增 `sleeve`、`sleeve_cuff`（挂 ArmL/ArmR，短袖）、`button_0..2`、`placket`、`emblem`、`shoulder_trim`（挂 Hips 上衣位置）。
   - 冬装：44,684 字节 / 412 面 / 高 1.69758（0.0000%）/ 脚底 0 / 材质 11 个（全 metal 0、rough 0.95、无贴图）/ 层级正确；新增 `cuff`（挂 ForeL/ForeR）、`scarf_wrap`（y 1.365–1.448）、`scarf_tail_a/b`（胸前 y≈1.14–1.39）、`back_collar`、`shirt_strip`、`emblem`（挂 Hips）。
   - 与 students 渲染图一致（第一个角色夏短袖白衬衫、冬深蓝外套+灰围巾）。
2. **`town_wang_jie`（基础 / `town_wang_jie_winter` / `town_wang_jie_summer`）**
   - 基础：34,288 字节 / 300 面 / 高 1.65788 / 脚底 -0.00019 / 材质 9 个 / Hips 父级为旧 `Scene` 包装。
   - 夏装：43,140 字节 / 396 面 / 高 1.65801（+0.008%）/ 脚底 -0.00019 / 材质 10 个（全 0/0.95、无贴图）/ 层级正确；新增 `sleeve`、`sleeve_cuff`、`upper_skin`（挂 ArmL/ArmR，短袖露上臂）、`button_0..2`、`placket`。
   - 冬装：39,616 字节 / 360 面 / 高 1.65801（+0.008%）/ 脚底 -0.00019 / 材质 10 个（全 0/0.95、无贴图）/ 层级正确；新增 `cuff`（ForeL/ForeR）、`coat_hem`（y 0.67–0.83）、`scarf_wrap`（y 1.296–1.376）、`scarf_tail`（胸前）。
   - 与 town 渲染图一致（第一个角色夏珊瑚色短袖+米色围裙、冬棕色外套+米色围巾）。

---

## 十、问题清单（按严重度）

### P0（阻断：缺文件 / 层级坏 / 超面数 / 高度差过大 / 打不开 / 损坏）
- **无**（0 项）。
  - 54/54 文件存在且结构合法；0 个超 300–800；0 个层级错误；高度差最大 0.00844%（≤5%）；脚底偏差 ≤0.00022 m（≤±0.03）；0 个损坏/读取失败。

### P1（视觉季节差异不明显 / 明显破损 / 穿模 / 比例异常）
- **无**（0 项）。
  - 8 张分组渲染图覆盖 **27/27 人**（students 7 + adults 4 + lab 6 + town 10），全部可见夏冬差异、身份保留、无破损/缺件/严重穿模/比例异常；另游戏内实拍（主角 + 父母）旁证换装生效。

### P2（小瑕疵 / 建议改进）
1. **54 个新 GLB 均带 84 个空 Scene**：`scenes` 数组 85 项（仅 `S1_GEN` 非空），每个文件 JSON 冗余约 1.7–1.9 KB（估计合计约 0.1 MB、占 2.49MB 的约 4%）；不影响结构合法性与导入（54 个 `.import` 已生成），但建议导出时只保留默认场景。
2. **Manifest 材质名带 Blender 后缀**：`material_names` 54 条均为 `S1_XXXXXX.NNN`，GLB 内实际为 `S1_XXXXXX`；建议 manifest 记录 GLB 内真实名称或注明来源。
3. **town 渲染图顶部标签重叠**：10 个长 id 名称在 1266×520 图上互相压字，影响可读性；模型本身正常。
4. **（已关闭）adults / lab 分组渲染图最初未提供**：S1 阶段缺 `v26_outfits_{adults,lab}_{summer,winter}.png` 4 张；协调方已于 10:20–10:22 用 `render_group` 离线补渲染（8 samples）并补齐，现 8/8 齐全，本审计已逐张目视复核 10 人（见 8.2），无遗留问题。
5. （备注，不计问题）6 个冬装（`man_in_black` 与 5 个 `town_*`）材质色板与基础/夏装中的旧色板部分重合，冬装差异主要依靠新增外套/围巾几何；建议确认实机叠加光照后仍能一眼区分（已复核的 town 渲染图中差异可见）。

---

## 十一、未完成 / 无法检查项（诚实记录）
- **后补 4 张渲染图非本审计渲染**：`adults` / `lab` 4 张由协调方用 `render_group`（8 samples）生成，本审计只做只读目视复核；未独立复现渲染，也未对 PNG 做逐像素/差异算法分析（仅肉眼目视）。
- **未调用 Blender MCP 重新导入或渲染**：为避免与 S1 占用冲突（进程 8324 仍在监听 9876），改用独立纯 Python 解析交叉复核。
- **未在 Godot 中实际导入运行或播放动画**：本审计只做 GLB 二进制/几何/材质/层级分析 + 渲染图/实拍目视；`CharacterRig` 运行期表现依赖骨骼名/骨骼 rest 变换（已核对与基础一致）但未由本审计实机验证。
- 未检查实际导出的 APK/Windows 包是否包含新 GLB（不在本审计范围；`assets/models/characters/` 下 54 个 `.import` 已生成，说明 Godot 已扫描导入）。
- 视觉复核全部 27 人已完成；唯一未做的量化视觉检查是“颜色/像素差异度自动统计”（目前以目视对比 + 材质色板/节点差异静态分析为证据）。

---

## 十二、最终结论

**通过。**

- **技术规格：通过。** 54/54 个新 GLB 全部合法、可解析；三角面 348–612（全部在 300–800）；层级 54/54 正确（Hips 根，8 骨骼齐全且父子关系正确）；材质 8–13 个、无贴图、metal 0、rough 0.95；高度差最大 0.00844%（≪5%）、脚底偏差 ≤0.00022 m（≪±0.03）；27 个基础 GLB 未被改动；总字节 2,490,328 与预期一致；manifest 汇总与 54 条核心字段全部一致。
- **视觉验收：通过。** 8/8 张分组渲染图齐全，覆盖全部 **27/27 个角色**（students 7、adults 4、lab 6、town 10）：夏/冬季节差异明显、角色身份（发型/发色/眼镜/帽子/围裙/领带/胸牌）保留、无破损/缺件/严重穿模/比例异常、脚底齐平；另以游戏内实拍 `v26_home_summer/winter.png` 旁证主角与父母在引擎内换装生效。
- 不阻断发布；P2 项（54 个 GLB 各带 84 个空 Scene 冗余、manifest 材质名后缀误差、town 渲染图标签重叠、6 个冬装色板与基础重合依赖几何区分）建议后续按需清理，均不影响本结论。
