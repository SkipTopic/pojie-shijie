# 交接 · step30（制作流水线 + 调研报告）2026-12-21

> 依据作者 12-21 指示：调研 GitHub 上 Persona 3 FES 反编译项目、观看 `可能对你有帮助的资料/Persona Prototypes.mp4`（28:00，本地 MiniMax ASR 转写）、评估现有制作流程是否过复杂，并为大型项目落地一条流水线。
> 校验：`pipeline.py fast` PASS；`pipeline.py check` PASS（hygiene + data + validate.py 全量 47.5s）；`pipeline.py ui titleflow` PASS（8.4s）；`pipeline.py story vol5` PASS（`STORY_TEST OK ending=true_plus elapsed=63.4s`）；`pipeline.py apk` PASS（v1.0 APK 包名/架构/v2+v3 签名/zipalign/SHA-256 校验通过）。**未 push GitHub。**

## 1. 调研结论（详见 `docs/design/制作流水线.md`）

- **GitHub 三个项目**：
  - `snaku/Persona3-FES-Decompilation`：匹配反编译；`configure.py`→Ninja、`config/SLUS_216.21/` 符号/切分/校验和、按模块 include/src；单一配置源 + 逐字节匹配标准。
  - `C-GBL/P3FES-Decompilation`：静态重编译 + 渐进手写替换；CMake/Ninja/presets 固定工具链；`gate.ps1` 录制路线重放 + 内存/帧快照字节对比 + 每函数 pair test；`GOAL.md`/`STATE.md`/`CLAUDE.md` 会话协议；AI 写代码也必须过同一套测试。
  - `Raikaru/Persona4-Decompilation`：`make verify/build-progress`、整文件 `verify.py`、`fndiff/decomp_lint`、生成汇编 `--check` 可复现、decomp.dev CI 进度、`CONTRIBUTING` PR 清单、失败尝试归档。
  - 共性：单一事实来源 → 确定性构建 → 自动裁判门禁 → 一条命令 → 小步提交 → 量化进度。
- **视频《Persona Prototypes》**：P1 1996-08-02 原型（console 加载输出、debug 菜单 free mode/to BTL/ADV/3D）、P2 罪 demo、P2 罚 2000-11-17 原型（地牢/战斗/overworld 调试开关，沿用罪 debug 菜单）、P3 2007-05-25 调试版（开机 debug 菜单、贴图/模型查看、Persona/队伍编辑、日期变更、社群 rank、flag editor、SFD Play、Sound test、Calendar 任意日期；测试区按程序员分组）。启示：调试/测试入口应做成系统、数据按日期/flag 驱动需自动回归、复用优先、允许快速跳转但要有正式门禁。
- **现状审计**：58 脚本/20,656 行（`main.gd` 3,446 行，约 220 行 debug/test/flow）；35 场景/34 地图；38 JSON；五卷 51 天/133 step；对白五卷 3,268 行（当前加载 3,511 行）；约 8,000 条双语；docs 52 篇。结论：**内容规模合理，流程过度依赖人肉编排**（无单一入口、清单多处硬编码、新旧系统并存、测试嵌在产品代码、v1.0 未提交）。

## 2. 本次落地

| 文件 | 说明 |
|---|---|
| `tools/pipeline.py` | 单一入口：`fast` / `check`（默认）/ `story` / `ui` / `flow` / `full` / `apk` / `status` / `list`；统一 PASS/FAIL 与退出码；hygiene 检查地图/场景/flow 三方一致、`.gitignore`、密钥扫描、>5MB 大文件、git 状态提示 |
| `docs/design/制作流水线.md` | 调研报告 + 现状审计 + 五层门禁（L0–L4）+ 改动生命周期 + 检查矩阵 + 源/派生防漂移表 + 简化路线图（P0–P4）+ 调试工具建议 |
| `docs/reports/pipeline_status.md` | `pipeline.py status` 自动生成的进度看板（仓库基线/内容规模/代码热点/门禁矩阵），不手改 |
| `.gitignore` | 新增 `可能对你有帮助的资料/`（挡住 310MB 参考视频入库） |
| `AGENTS.md` / `交接文档.md` | 追加流水线规则与常用命令（注意：这两个文件仍带着 v1.0 未提交改动，需和 v1.0 基线一起本地提交） |

## 3. 发现的风险（需作者知道）

1. **v1.0 尚未提交**：HEAD 仍是 `8e5bb9f`（v0.9 文档）；工作区 **112 项未提交**（已跟踪 23 文件 +6,696/−598，大量新文件 untracked）。交接文档原写"本机无 git"不准确——PortableGit 在 `C:\Users\admin\.workbuddy-ai\binaries\PortableGit\versions\1.3.0\cmd\git.exe`，可本地提交（不 push）。建议下一步先做 v1.0 基线本地提交，再提交流水线/文档。
2. 参考视频 310MB 现已 gitignore；`tools/_downloads/` 下的 ffmpeg 临时工具也已 gitignore。
3. `main.gd` 3,446 行、地图/锚点清单在多处硬编码（`main.gd`/`check_story_data.py`/舞台脚本），后续按 `docs/design/制作流水线.md` P1/P2 拆分；本次未改任何游戏代码/剧情。

## 4. 下一步

1. 作者确认后做**本地分步提交**（v1.0 基线 → step30 流水线），不要 push。
2. 按路线图 P1 拆 `main.gd`（先抽 `DebugTools`/测试壳），P2 做 `content_build.py --check` 与清单单一来源。
3. 之后每次改动：`pipeline.py check` 必跑；改剧情/UI 加 L2；全量 L3 由作者跑。
