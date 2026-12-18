# 「破裂的世界」· AI 驱动 Godot 开发方案

> 调研日期：2026-12-18 ｜ 适用对象：用 AI（WorkBuddy / Claude Code / Cursor 等）驱动 Godot 做游戏
> 事实来源：Godot 官方 4.7 / 4.8 发布说明、4.8 迁移指南提示、各 MCP 仓库 README 与 Godot Asset Library 条目

---

## 0. 结论摘要（TL;DR）

| 问题 | 结论 |
|---|---|
| 新项目用 4.7 还是 4.8 | **4.8-stable（2026-12-10）**。它是"打磨版"而非"重构版"，破坏面窄；4.7.2 作为回退基线保留 |
| 已有 4.7 项目 | **不急着升**，等 4.8.1 维护版发布后再评估 |
| 4.8 有没有官方 AI/MCP 功能 | **没有**。官方发布说明未提及任何 AI/Agent/MCP 能力，AI 能力全部来自外部 MCP 与 Agent |
| 哪个 godot-mcp 好 | 分场景：**IvanMurzak/Godot-MCP**（唯一明确 CI 覆盖 4.8，需 .NET）＞ **Coding-Solo/godot-mcp**（MIT、最省事、能力浅）＞ **vberAI**（工具最全、仅非商业）＞ godot-devtool（小众） |
| 总体架构 | **文件层为主（Agent 直接改文本 + headless 校验闭环），MCP 编辑器层为辅**；不把正确性押在任何单一 MCP 上 |

---

## 1. 事实基线（时间线）

| 版本 | 发布日期 | 规模 | 维护版 | 状态 |
|---|---|---|---|---|
| Godot 4.7 "Lights, Camera, Action!" | 2026-06-18 | 300+ 贡献者，1,600+ PR | 4.7.1（07-14）、4.7.2（08-18） | 成熟稳定 |
| Godot 4.8 "Putting all the pieces together!" | 2026-12-10 | 约 400 贡献者，2,000+ commit | **暂无 4.8.1** | 发布 8 天，早期采用期 |

4.8 预发布节奏：beta1（10-29）→ beta5（11-24）→ rc1（11-27）→ rc2（12-04，修回归、回滚 3 项改动）→ rc3（12-08）→ stable（12-10）。

---

## 2. Godot 4.8 更新了什么

### 2.1 六大亮点
1. **Trail3D 节点**（PR #117107）：原生 3D 拖尾 VFX，支持按时间/距离设生命周期、billboard、world-space UV pinning、自定义 spatial shader。
2. **Android SDK Manager**（PR #121849）：编辑器内自动下载/配置 Android 与 Java SDK；Gradle build 目录自动创建与重建。
3. **主屏幕插件改为 Dock**（PR #113051）：主屏幕成为可浮动、可关闭的普通 Dock；新增 `add_dock()`；旧 main-screen 虚拟方法**已弃用但兼容**。
4. **VisualShader 节点组 / 子图**（PR #99404）：可视化着色器里复用节点块（类似函数）。
5. **纹理 mip 层级流送**（PR #113429）：按相机距离渐进加载/卸载纹理，可设内存预算；支持 Forward+ 与 Mobile。
6. **OpenXR Spatial Containers + visionOS XR 模块 + XREAL Aura**：系统管理的空间容器；原生 visionOS XR（手部追踪、眼动+捏合）。

### 2.2 编辑器
- **Symbol Rename（实验性，PR #117949）**：基于 Find in Files 的符号重命名，已知缺陷见 issue #123958。
- Find in Files **替换预览**（PR #122659）；脚本方法大纲改 Tree 视图（PR #121534）。
- FileSystem Dock：`Ctrl`+滚轮缩放、**glob 搜索**（`*` / `?`，PR #119103）。
- **Game view 中直接编辑 CanvasItem 的 position / size / scale**（PR #122510）；FileSystem 右键 **Play Scene**（PR #111941）。
- 新建内置节点**自动创建所需资源**并在 Inspector 自动展开（PR #88647）；**弃用属性置灰**并提示替代项（PR #121364）。
- **属性剪贴板（property clipboard）暴露给插件**（PR #87087）；`add_dock()` 支持自定义 Dock 标题/图标/即时更新。
- 2D 编辑器新增 **View Information / View Frametime** 面板（PR #122848）；默认取色器改 HSV Circle；新项目默认嵌入 Game view。

### 2.3 脚本 / 核心
- GDScript：错误与警告在编辑器中**加波浪下划线**、精确定位（PR #119588）；`"""..."""` 当注释用会触发 standalone expression **警告**（非错误）；关闭流程多阶段化、抗崩溃（PR #120976）。
- .NET：**最低 TFM 升至 .NET 10.0**，支持 C# 13/14，需 Visual Studio 2026（PR #123738）；新增 `[IgnoreMember]`；C++↔C# 互操作优化。
- Core：**对象变体属性在文本格式中逐属性换行**（PR #92102）→ `.tscn`/`.tres` 的 git diff 更可读；**批量移除子节点 6×–220× 加速**（PR #120942，16,000 次操作 3,134 ms → 14 ms）。
- **模糊搜索 API 暴露给脚本**（PR #107126），纯增量，不改变标准搜索行为。

### 2.4 2D / 3D / GUI / 动画 / 物理
- 3D：`BoneSpaceAdjuster3D` + Skeleton3D `skin_scale`（PR #120609）；freelook 惯性默认重开；GridMap 八分体可视化；3D 视口轴覆盖。
- GUI：Control **主题音效**（按钮/切页播放 AudioStream，PR #111455）；`Tree` 粘性父项；Label/RichTextLabel **字号自适应**（PR #116791）；SpinBox 新 `Format` + 复数格式（弃用 prefix/suffix）；TabBar 四种 Tab Sizing。
- 动画：**Makima 插值**（PR #123835）；AnimationNodeObservers 事件信号（PR #118789）。
- 物理：**非分配式查询方法**（PR #113970，部分场景 >10× 提速）；`get_velocity_at_(local_)position()`。

### 2.5 渲染
- 方向光**屏幕空间接触阴影**（PR #118045）；Forward+ **multi-bounce AO**（PR #115426，新项目默认开）。
- GDShader 支持 bool 常量隐式转 float/int/uint（PR #120715）；ASTC 6×6（PR #115003）；方向光贴图镜面高光（PR #109737）。
- **Compatibility 渲染器支持 Decal**（PR #118070），Web 首次支持 decal；多层投影相机（实验性）。

### 2.6 平台 / 输入 / 其他
- Web 编辑器调试器改走 **MessagePort**（PR #123327）：支持 profiling、live scene editing、remote scene tree、performance monitors；**GDScript 调试尚未实现**。
- Windows 原生 toast 通知（PR #121711）；修复 8,000 Hz 高轮询鼠标性能问题（PR #109639）。
- Android：AAR 导出、触摸交互全面改进、竖屏 Project Manager；Apple：`.gdip` 支持 SPM、CoreAudio 空闲休眠、macOS 编辑器分架构下载（PR #119708）。
- 输入：手柄触摸板多点触控（PR #111714）；`InputEventScreenTouch.long_press`；陀螺仪自动校准；`Input.get_device_orientation()`。
- 其他：伪本地化预览、导出 Options 过滤框、导入保留 alpha test 覆盖度、Android/iOS AccessKit 屏幕阅读器。

### 2.7 破坏性变更与弃用（升级必读）

| 项 | 影响 | 处理 |
|---|---|---|
| .NET 最低 TFM → **.NET 10.0** | C# 项目与 C# 插件需重编；VS 2022 只支持到 .NET 9，需 VS 2026 | 升级 SDK；或暂留 4.7.2 |
| main-screen 虚拟方法**弃用** | 老式主屏幕插件 | 旧插件仍兼容；新插件用 `add_dock()`；Dock 型 MCP 插件不受影响 |
| SpinBox `prefix` / `suffix` 弃用 | 用旧属性的 UI 代码 | 迁移到 `Format` + `Plural Format` |
| macOS 编辑器不再 universal 单包 | 下载/分发 | 官网自动检测架构；导出可选单架构 |
| XR 相机需正确设 current | 同时存在 Camera3D 与 XRCamera3D 的 XR 项目 | 检查当前相机 |
| LibGodot 覆盖宿主生命周期 | 现在**故意崩溃**并提示不支持 | 宿主应用勿覆盖 |
| 新项目默认值变化 | 嵌入 Game view、multi-bounce AO 开、忽略失焦手柄 | 旧项目保留原偏好，不受影响 |
| `"""..."""` 当注释 | 产生 warning | 改 `#` 注释，或关闭该警告 |
| DualSense/DualShock 触摸板 | 由普通按钮变为触摸板输入 | 相关输入逻辑适配 |
| 对象变体属性逐行输出 | 文本格式变化 | 升级后运行一次 **Project Upgrade Tool**，避免首次保存产生大 diff |

---

## 3. Godot 4.7 vs 4.8 对比

| 维度 | 4.7（4.7.2） | 4.8 |
|---|---|---|
| 定位 | 渲染与工作流增强：HDR 输出、AreaLight3D、Control offset transform、DrawableTexture2D、内置 Asset Store、GABE 稳定、2D Scene Paint、VirtualJoystick、`Tween.tween_await()`、按需下载导出模板 | 填坑与整合：Trail3D、Android SDK Manager、Dock 化、VisualShader 节点组、纹理流送、OpenXR Spatial Containers、.NET 10 |
| 新节点/类 | `AreaLight3D`、`DrawableTexture2D`、`VirtualJoystick`、`MeshLibrary` 专用编辑器 | `Trail3D`、`BoneSpaceAdjuster3D`、XR Spatial Container |
| 渲染 | HDR 输出（Win/macOS/iOS/visionOS/Wayland）、Clearcoat 改进、每 pass 独立环境 UBO | 屏幕空间接触阴影、multi-bounce AO、纹理流送、Compatibility 支持 Decal、ASTC 6×6 |
| 编辑器 | 2D Scene Paint、3D 跟随选中、trackball 旋转、顶点吸附、MeshLibrary 编辑器、Create 对话框过滤 | Dock 可浮动/关闭、符号重命名（实验）、Game view 编辑 CanvasItem、glob 搜索、替换预览、弃用属性置灰、属性剪贴板 API |
| 脚本 | 键鼠设备 ID、GDExtension 设置分区 | .NET 10、GDScript 波浪下划线、关闭抗崩溃、模糊搜索 API、对象属性逐行输出 |
| 平台 | Android XR / Steam Frame 首日支持、Android PiP、Wayland 触屏、iOS 手柄改 SDL3、Perfetto 默认追踪 | visionOS XR 模块、XREAL Aura、WebXR 恢复、Web 编辑器调试器、Windows toast、高轮询鼠标修复 |
| 破坏性 | 较少 | 集中在 .NET 10、main-screen 弃用、SpinBox、macOS 分架构 |
| 成熟度 | 2 个维护版，插件生态验证充分 | 发布 8 天，无维护版；部分插件尚未标注支持 |
| AI 相关 | 无 | 无官方 AI 功能；但有若干**间接利好 Agent 循环**的改动（见 §4） |

---

## 4. 对 AI 工作流意味着什么

### 4.1 官方没有 AI 功能，但 4.8 有 7 处对 Agent 循环的实质增益

1. **`.tscn` / `.tres` 对象属性逐行输出**（PR #92102）：AI 每改一个属性，diff 从"整行重写"变为"单行变更"，**回滚、审查、冲突解决成本显著下降**——这是对 AI 协作最重要的一条。
2. **批量移除子节点 220× 加速**（PR #120942）：程序化生成/清空场景、跑压力测试时不再卡编辑器。
3. **GDScript 错误行内波浪线 + 精确 tooltip**（PR #119588）：Agent 读错误更准，减少"改错行"。
4. **属性剪贴板 API 暴露给插件**（PR #87087）：MCP 插件可复用 Inspector 的复制/粘贴语义，批量改属性更可靠。
5. **`add_dock()` 与 Dock 可浮动**（PR #113051）：MCP/工具面板形态更自由，多显示器工作流改善；旧 main-screen 插件仍兼容。
6. **Game view 直接改 CanvasItem 位置/尺寸/缩放**（PR #122510）+ **FileSystem 右键 Play Scene**（PR #111941）：人类与 AI 混合调 UI 的往返次数减少。
7. **模糊搜索 API 暴露给脚本**（PR #107126）：插件可实现命令面板、资源检索等 Agent 友好入口。

> 另有 Symbol Rename（实验性，PR #117949）可做重命名重构，但官方标注已知缺陷（issue #123958），**不要让 Agent 无人值守地批量用**。

### 4.2 对 AI 不利的三点

1. **模型先验滞后**：4.8 发布仅 8 天，训练语料里 4.8 新 API（Trail3D、主题音效、纹理流送、`add_dock()`）几乎为零，Agent 容易"用 4.7 的写法硬套 4.8"或凭空编造属性名。→ **必须把实时 API schema 喂给 Agent**（MCP 的 `rql-schema`，或本地 `godot --doctool` 导出的类参考 XML）。
2. **.NET 10 断层**：任何 C# 插件（含 IvanMurzak 的 Godot-MCP）在 4.8 下都要 .NET 10 SDK 重新编译；VS 2022 不够用。纯 GDScript 项目不受影响。
3. **4.8.0 早期回归风险**：rc2 阶段还在回滚改动；无 4.8.1。生产发布建议等 4.8.1，或锁死 4.8-stable 并在升级前做冒烟测试。

### 4.3 版本结论

| 场景 | 选择 | 理由 |
|---|---|---|
| 新项目 + 愿意装 .NET 10 SDK | **4.8 .NET 版** | 唯一明确 CI 覆盖 4.8 的 MCP（IvanMurzak）原生可用；diff 与校验体验更好 |
| 新项目 + 纯 GDScript | **4.8 标准版** | 新项目默认值更合理；Coding-Solo 这类 CLI 型 MCP 与版本弱相关；等 vberAI 验证 4.8 |
| 现有 4.7 项目 / 商业发行 / 依赖 vberAI | **4.7.2** | 两个维护版、插件验证充分；升级收益不足以抵消 4.8.0 风险 |
| 学习/非商业 + 想要最大中文工具面 | **4.7.2 + vberAI** | 作者实测只到 4.7.1；许可证限非商业 |

**一句话**：对 AI 来说，4.8 不是"AI 版本"，但它的**文本 diff、错误反馈、批量操作**三项正好打在 Agent 循环的痛点上；新项目没有理由停在 4.7，老项目等 4.8.1。

---

## 5. godot-mcp 生态对比（同名仓库很多，认准 owner）

| 项目 | 架构 | 工具面 | Godot 版本 | 依赖 | 许可 | 优势 | 风险 |
|---|---|---|---|---|---|---|---|
| **Coding-Solo/godot-mcp** | Node MCP（stdio）→ Godot CLI + 内置 `godot_operations.gd` | 约 14 个：启动编辑器、运行/停止、抓调试输出、项目分析、建场景/加节点/存场景、UID 管理 | 4.x（UID 工具需 4.4+） | Node ≥ 18，无需项目内装插件 | MIT | 最省事（`npx @coding-solo/godot-mcp`）、许可证干净、不污染项目 | **能力浅**：无实时编辑器/运行态检查/截图/Undo；npm 包停在 0.1.1（约 10 个月前）；headless 改场景时若编辑器同时打开有冲突风险 |
| **IvanMurzak/Godot-MCP** | C# 编辑器插件 + `godot-cli`（Node 22.14+）+ 本地 GameDev-MCP-Server 或云中继 ai-game.dev | 25 个内置工具 / 10 族：RQL 查询与变更、脚本增删改校验、`dotnet build`、C# 执行、三种截图、`game-run`、运行态诊断（可选） | **4.3–4.8，CI 逐版本测试**（PR #569，2026-12-12） | **Godot .NET 版 + .NET 10 SDK + C# 解决方案**（GDScript 项目也要建 .csproj） | Apache-2.0（RQL/CodeExec 为 PolyForm Shield，仅限 AI 工具竞品） | 唯一明确支持 4.8；实时编辑器 + 截图 + 运行态反馈；RQL 省 token（官方基准 2–3 次调用/8k tokens vs 37 次/169k）；默认云可切**本地离线** | 安装最重；默认走云中继（可切本地免账号）；.NET 编辑器**不能导出 Web**（需切标准版）；社区较小（约 450 star） |
| **DaxianLee/godot-mcp（vberAI）** | 纯 GDScript 编辑器插件，本机 `http://127.0.0.1:2000/mcp` | 28 分类 / 88 工具 / 559 动作：场景树、UI 搭建、校验、运行时输入模拟、截图、粒子、着色器… | 作者实测 4.5.1 / 4.6.2 / **4.7.1**（macOS），**未列 4.8** | Godot 4.5+，无 Node/.NET | **非商业许可，商用需书面授权** | 中文文档、离线、一键配置多客户端、工具面最大、可按需启用子集 | 许可证是商用硬伤；工具太多会撑爆上下文（必须开子集）；未验证 4.8；插件会联网检查版本（可关） |
| **wangdiandao/godot-devtool** | Node stdio + native / headless_godot / editor_ws / runtime_ws 四路由 | 235 个（`tools/list` 只暴露入口工具 + 分类，需 `get_capabilities` 按需取 schema） | Godot 4.x | Node ≥ 18，可选编辑器插件 | README 未标明，需查 LICENSE | 路由分层设计合理、运行时 QA 工具丰富 | 小众、复杂度高、许可未确认，不作为首选 |

> 选择原则：**能装 .NET → IvanMurzak；不能装 → Coding-Solo 打底；非商业/中文优先 → vberAI；其余观望。**

---

## 6. 推荐方案（三选一）

### 方案 A（推荐 · 商业/长期 · 4.8）
```
Godot 4.8-stable .NET 版 + .NET 10 SDK
  ├─ IvanMurzak/Godot-MCP（本地模式，不走云中继）
  ├─ Coding-Solo/godot-mcp（可选：轻量 run/log 补充）
  ├─ 自建 scripts/validate.ps1（headless 校验闭环）
  ├─ AGENTS.md（Agent 规则）
  └─ git（每步提交，可回滚）
```
- 适用：打算长期做、可能商业发行、能接受装 .NET SDK。
- 成本：.NET 10 SDK 约数百 MB；Web 导出需切标准版编辑器。
- 收益：实时 schema 查询（压幻觉）、截图与运行态反馈、官方 CI 覆盖 4.8。

### 方案 B（轻量 · 纯 GDScript · MIT）
```
Godot 4.8-stable 标准版
  ├─ Coding-Solo/godot-mcp（npx，MIT）
  ├─ 自建 addons/dev_ops/ops.gd（补足场景操作：加节点/设属性/存场景，headless 调用）
  ├─ scripts/validate.ps1
  └─ AGENTS.md + git
```
- 适用：不想装 .NET、想保持许可证干净、以 GDScript 为主。
- 代价：MCP 只负责"跑 + 读日志"，场景搭建靠 Agent 写文本 + 自建脚本；需自己补运维脚本。

### 方案 C（非商业/学习 · 中文工具面最大 · 4.7.2）
```
Godot 4.7.2 + vberAI Godot MCP（启用精简子集）
```
- 适用：学习、原型、非商业项目。
- 商用前必须：取得作者书面授权，或迁移到方案 A/B。

### 通用架构原则（三方案都适用）
1. **文件层是主干**：`.gd` / `.tscn` 是纯文本，Agent 直接读写 + headless 校验，永远可用，不依赖 MCP 存活。
2. **MCP 是感官**：只用来"看"（场景树、属性、截图、运行日志）和"精确改"（带 Undo 的编辑器内操作）。
3. **校验是裁判**：任何改动以 headless 校验结果为准，不以模型自述为准。
4. **最小权限**：MCP 只启用需要的工具子集；`csharp-exec` / `console-*` / 任意 shell 类工具默认关闭，用时再开。
5. **小步提交**：一次只做一件事，校验通过即 `git commit`。

---

## 7. 实施路线（分阶段）

### Phase 0 · 环境（约 0.5 天）
- 下载 Godot **4.8-stable**（方案 A 选 .NET 版，方案 B/C 选标准版），固定路径如 `D:\Tools\Godot\Godot_v4.8-stable_win64.exe`。
- 方案 A：安装 **.NET 10 SDK**；确认 `dotnet --version` ≥ 10。
- 安装 Node.js（方案 A ≥ 22.14；方案 B ≥ 18）。
- 工作区 `git init`，写 `.gitignore`：
  ```
  .godot/
  *.tmp
  export/
  ```
- 目录骨架：
  ```
  破裂的世界/
    project.godot
    scenes/         # 场景（main.tscn、ui/、levels/、entities/）
    scripts/        # GDScript（autoload/、systems/、ui/）
    assets/         # 美术/音频（sprites/、audio/、fonts/）
    addons/         # 插件（godot_mcp 等）
    tests/          # 校验脚本与测试场景
    tools/          # validate.ps1 等
    AGENTS.md
  ```

### Phase 1 · 项目骨架（约 0.5 天）
- 用编辑器或直接写 `project.godot` 初始化：渲染器按类型选（2D/像素 → Compatibility 或 Mobile；3D → Forward+）。
- 建 `main.tscn` 主场景、输入映射（`move_left/right/up/down`、`interact`、`pause`）、Autoload（`Game`、`Audio`、`Events`）。
- 方案 A 额外执行：`Project → Tools → C# → Create C# solution`。
- 首次提交 `chore: init project skeleton`。

### Phase 2 · Agent 规则文件 `AGENTS.md`（约 0.5 天）
必须写清：
- 引擎版本 **4.8-stable** 与渲染器；禁止使用 4.7 已弃用写法（SpinBox prefix/suffix、main-screen 插件 API）。
- 目录归属与命名规范（`snake_case` 文件、`PascalCase` 节点、场景根节点类型约定）。
- **验证命令**（见 Phase 4），要求每次改动后必须执行并贴出结果。
- 禁止项：不手改 `.godot/`、不删 `uid://` 引用、不直接改 `.import`、不无人值守跑 Symbol Rename、不批量重命名资源、不提交二进制大文件。
- MCP 使用边界：只读/带 Undo 的写操作可用；任意代码执行类工具需先说明再调用。
- 提交规范：一步一提交，commit message 说明"改了什么 + 校验结果"。
- 不确定 4.8 API 时：先查 `rql-schema`（方案 A）或本地类参考，再写代码。

### Phase 3 · MCP 接入（约 0.5 天）
- **方案 A**：按 IvanMurzak 仓库 `docs/install.md` 安装插件与 `godot-cli`；连接方式选**本地模式**（免账号、离线）；在客户端配置片段。
- **方案 B**：`~/.workbuddy-ai/mcp.json`（WorkBuddy 的 MCP 配置）加入：
  ```json
  {
    "mcpServers": {
      "godot": {
        "command": "npx",
        "args": ["@coding-solo/godot-mcp"],
        "env": { "GODOT_PATH": "D:\\Tools\\Godot\\Godot_v4.8-stable_win64.exe" }
      }
    }
  }
  ```
  写完后在 WorkBuddy 连接器管理页对新服务器点"信任"启用。
- **方案 C**：项目内启用 vberAI 插件 → 启动服务器 → 客户端加 `{"url":"http://127.0.0.1:2000/mcp"}` → **在插件面板里关掉不需要的工具分类**。
- 验收：让 Agent 调一次只读工具（列场景树 / 取版本 / 取项目信息），确认返回正确。

### Phase 4 · 校验闭环 `tools/validate.ps1`（约 0.5 天）
顺序执行，任一失败即停：
1. **资源导入**：`godot --headless --path . --import`（新资源/改 import 后必须）。
2. **脚本语法**：对每个 `.gd` 跑 `godot --headless --path . --check-only --script <file>`。
   ⚠️ 已知坑：4.6.x 起 `--check-only` 遇语法错误**仍可能返回退出码 0**，必须同时扫描 stderr 关键字：`SCRIPT ERROR`、`Parse Error`、`Failed to load script`。
3. **主场景冒烟**：`godot --headless --path . res://scenes/main.tscn --quit-after 120`，扫描输出中的 `ERROR` / `SCRIPT ERROR` / `WARNING`。
4. **（可选）导出检查**：`godot --headless --path . --export-release "Windows Desktop" export/game.exe` 验证导出预设可用。
5. 输出结构化结果：`PASS/FAIL + 错误行 + 涉及文件`，方便 Agent 直接消费。

### Phase 5 · 日常迭代循环
```
需求 → 拆成 1 个可验证的小目标
  → Agent 读相关文件/场景（MCP 只读工具）
  → 改代码/场景（文件编辑 或 MCP 带 Undo 的写操作）
  → validate.ps1 必须 PASS
  → 需要画面/运行态确认时：MCP 截图 / 运行场景 / 读日志
  → git commit
  → 每 3–5 步人工 review 一次 diff
```
- 4.8 的逐行属性输出让 diff 很小，review 成本低——**务必利用**。
- 视觉/手感类问题不要指望 headless 校验，用截图或人工试玩兜底。

### Phase 6 · 发布与升级（后续）
- 4.8.1 发布后：读迁移说明 → 在分支上升级 → 跑 Phase 4 全量校验 + 冒烟 → 合并。
- 导出模板：4.7 起支持按平台/架构按需下载，4.8 沿用；CI 里固定模板版本。
- 若采用 .NET 版：Web 导出改用同版本**标准版**编辑器（.NET 编辑器不支持 Web 导出）。
- 每次引擎升级后重跑一次 `Project Upgrade Tool`，避免首次保存产生格式 diff。

---

## 8. 风险与缓解

| 风险 | 概率 | 影响 | 缓解 |
|---|---|---|---|
| 4.8.0 早期回归 | 中 | 中 | 锁 4.8-stable；保留 4.7.2 备份；生产发布等 4.8.1；每步小提交 |
| 模型幻觉 4.8 新 API | **高** | 中 | 方案 A 用 `rql-schema` 实时查；方案 B 用 `godot --doctool` 导出类参考放 `docs/`；AGENTS.md 要求"先查后写" |
| MCP 工具过多撑爆上下文 | 中 | 中 | 只启用子集；vberAI 必须关分类；IvanMurzak 按需开 runtime 工具 |
| 场景/资源被写坏 | 中 | 高 | git + 小步提交；不让 Agent 并发"编辑器打开 + headless 改同一场景"；批量改动前打 tag |
| 许可证踩坑（vberAI 非商业） | 高（若商用） | 高 | 商用前换方案 A/B 或取得书面授权 |
| 云中继泄露源码 | 低 | 高 | IvanMurzak 选本地模式；不把密钥写进项目 |
| `--check-only` 退出码不可靠 | 确定 | 中 | 校验脚本扫 stderr 关键字，不只看 `$LASTEXITCODE` |
| .NET 10 / VS 2026 依赖 | 确定（方案 A） | 低 | 只装 SDK 用命令行构建即可，不必装 VS |
| 实验性功能（Symbol Rename）出错 | 中 | 中 | 只人工使用，不进自动化 |

---

## 9. 待你确认的 4 个决策

1. **项目类型**：2D 还是 3D？像素风还是高清？（决定渲染器、是否需要 4.8 的 Trail3D / 纹理流送）
2. **是否商业发行**？（决定 vberAI 是否可用）
3. **是否接受 Godot .NET 版 + .NET 10 SDK**？（决定方案 A 还是 B）
4. **主用哪个 AI 客户端**：WorkBuddy / Claude Code / Cursor？（决定 MCP 配置写到哪里）

确认后即可执行：初始化 4.8 项目骨架、写 `AGENTS.md`、配置 MCP、生成 `validate.ps1` 并跑通第一条校验。
