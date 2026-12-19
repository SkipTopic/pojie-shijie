# AGENTS.md — 《破裂的世界》协作规则

## 引擎与环境（已实测）
- 引擎：**Godot 4.7.2-stable 标准版（纯 GDScript，禁止 .NET/C#）**，路径 `D:\Godot\4.7.2-stable\`。
  - 命令行用 `Godot_v4.7.2-stable_win64_console.exe`；导出模板在 `editor_data\export_templates\4.7.2.stable\`（便携模式 `_sc_`）。
- 渲染：**`gl_compatibility` + `opengl3_angle`**（实测 53.5fps @640×360；回退 `opengl3` 36.4fps；勿用 Forward+/d3d12）。
- 显示：窗口 1280×720，内部 640×360（viewport 拉伸，nearest）；中文 Label 在 640×360 下可读。
- 机器：云桌面 VM，无 GPU、2 核 4 线程、内存空闲约 2.5GB → **一次只跑一个重程序**；日常用 `--headless`。
- 项目根：`C:\Users\admin\Desktop\破裂的世界\`（所有路径用正斜杠或 `res://`）。

## 必须执行的校验
每次改动后运行：`python tools/validate.py`（PASS 才能提交）。它依次做：import → 每个 .gd `--check-only`（扫 stderr 关键字）→ 主场景冒烟 → data JSON 校验 → 包体统计。

真实窗口画面校验（headless 不验渲染）：用 `tests/render_probe.tscn` 方式或角色查看器场景，带 `--rendering-driver opengl3_angle` 运行并截图到 `docs/reports/`。

## 目录约定
- `assets/{models,textures,audio/{bgm,sfx},fonts}`：资源。模型用 GLB，贴图 64/128px（nearest、无 mipmap）。
- `data/*.json`、`data/dialogues/*.json`：内容表（角色/技能/敌人/物品/事件/对话），id 用小写 snake_case。
- `scenes/`：boot / town / rift / battle / ui；`scripts/`：autoload / systems / render / ui / boot。
- `tools/`：脚本（含 `.gdignore`，Godot 不扫描）；`docs/`：文档与报告（`docs/class_ref` 也 ignore）。
- `generated-images/`：概念图/三视图（生图产物）。
- `build/`：导出产物（已 gitignore）。

## 命名与规范
- 文件/节点：`snake_case.gd` / `snake_case.tscn`；类名 `PascalCase`；资源 id `snake_case`。
- 角色/怪物命名以 `docs/design/角色与怪物设定.md` 为准（原创名，禁止使用 P3 角色名）。
- 三角面预算：角色 300–800；单场景 < 5 万；贴图 ≤128px（少量 256）。

## 禁止项
- 不手改 `.godot/`；不提交 `build/`、`tools/_downloads/`、`.workbuddy-ai/`；不提交 >5MB 的二进制（大素材放 `assets/` 并登记 CREDITS）。
- 不用 .NET/C#；不用 d3d12/Forward+；不引入未登记许可的素材。
- API 不确定时先查 `docs/class_ref/`（`godot --doctool` 导出）或本地文档，不靠猜。

## 提交规范
- 一步一提交；commit message 写“改了什么 + 校验结果”，例：`feat: 角色/怪物低模 GLB + 查看器场景（validate PASS）`。

## Android 导出（2026-12-19 已打通）
- 工具链：`D:/Android/jdk17`（JDK 17）、`D:/Android/sdk`（platform-tools 37.0.3 / build-tools 35.0.0 / platforms/android-35）、`C:/Users/admin/.android/debug.keystore`（alias `androiddebugkey`，口令 `android`）；Godot 编辑器设置 `export/android/{java_sdk_path,android_sdk_path,debug_keystore,debug_keystore_user}` 已配好。
- 预设：根目录 `export_presets.cfg`（Android，arm64-v8a only，排除 `tests/ docs/ generated-images/ tools/`）；`project.godot` 必须保留 `textures/vram_compression/import_etc2_astc=true`（否则 Android 导出报错）、`window/handheld/orientation=4`（整型枚举，4=Sensor Landscape；写字符串会静默回落为 0 固定横屏）、`window/stretch/aspect="keep"`（16:9 居中 + 左右黑边）。
- 导出：`"$GODOT" --headless --path "C:/Users/admin/Desktop/破裂的世界" --export-debug "Android" "C:/Users/admin/Desktop/破裂的世界/build/android/pojie_shijie_v0.1.apk"`（日志里 `adb.exe kill-server` 的报错是无设备时的无害噪声）。
- 校验：`aapt2 dump badging`（包名/架构/图标）、`aapt2 dump xmltree --file AndroidManifest.xml`（screenOrientation=11=userLandscape）、`apksigner.bat verify`（需 `JAVA_HOME=D:/Android/jdk17`）、`zipalign -c -P 16 4`。
- 自动通关回归：`"$GODOT" --path . --rendering-method gl_compatibility --rendering-driver opengl3_angle -- --flow` → 应输出 `FLOW_OK stage=end elapsed=...`。
- 触屏要点：摇杆走原始 `InputEventScreenTouch/Drag`；Godot 只把第一根手指模拟为鼠标，所以「对话」按钮在 `main._input` 里另有原始触摸兜底；`emulate_mouse_from_touch` 保持默认开启。

## 当前进度（2026-12-19）
- 移动版 v0.1 已交付：新序章（镜界研究所 通道→三号镜室→事故）+ 七年后第一天（家→临江二中→放学旁白→序章完），摇杆/对话/选项/HUD，APK 在 `build/android/pojie_shijie_v0.1.apk`，验收说明见 `README-手机版验收.md`，交接见 `交接文档.md`。
- 下一步：作者真机验收反馈 → 回到主方案 M1 序列（战斗、昼夜/警觉度、存读档）。
