# 《破裂的世界》移动版 v0.1 · 手机验收说明

> 交付日期：2026-12-19　｜　目标机型：红米 K90 至尊版（全面屏 · 横屏 · 720P · 16:9 居中 + 左右黑边）
> 本包为 **Android debug 签名 APK**，个人试玩验收用；画面为 PS1 低模 3D 风格。

---

## 1. 交付物

| 文件 | 说明 |
|---|---|
| `build/android/pojie_shijie_v0.1.apk` | **安装包（35.8 MB）**，直接传到手机安装即可 |
| `docs/reports/m_*.png` | 10 张真实窗口渲染截图（见 §5） |
| `README-手机版验收.md` | 本文件 |

- 包名：`com.pojieshijie.mobile`　版本：`0.1`（versionCode 1）　应用名：**破裂的世界**
- SHA-256：`a2377299b86a85004c8cc0bbea44205b74b8293e9bc9feed41d835647b2db706`

---

## 2. 安装步骤（红米 K90 至尊版 / 小米 HyperOS）

1. 把 `pojie_shijie_v0.1.apk` 传到手机（数据线拷到「下载」目录，或用微信/QQ 发到手机后另存）。
2. 用「文件管理」点开 APK；系统提示「禁止安装未知来源应用」时，按提示允许当前应用（文件管理 / 微信）安装未知应用。
3. 点「安装」→ 完成。桌面出现图标（红眼裂痕头像，名「破裂的世界」）。
4. 打开应用：**自动横屏**（支持左右两个横屏方向，转 180° 画面跟随），全屏沉浸模式（隐藏状态栏/导航栏）。
5. 画面固定为 **16:9**，在 20:9 左右的全面屏上**左右留黑边、内容居中**（由 `stretch/aspect=keep` 保证）；挖孔/前摄落在黑边区域，不遮挡内容。

> 若系统报「安装包解析失败」：确认传输过程没有截断文件（大小应为 37,520,419 字节）。

---

## 3. 操作说明

| 操作 | 手机 | 桌面（开发调试） |
|---|---|---|
| 移动 | **左下角虚拟摇杆**（按住圆盘内任意位置拖动，向哪拖人往哪走） | WASD / 方向键 |
| 和 NPC 对话 | 走近 NPC，右下角出现圆形「**对话**」按钮，点击 | E 键 或 点击按钮 |
| 推进对白 | 点击屏幕任意位置（打字机中点击＝立即显示全文，再点＝下一句） | 空格 / 回车 / E |
| 选择分支 | 直接点选屏幕中部的选项按钮（共 2 处：方岚、镜室实验） | 同左 |
| 开始 / 重开 | 标题画面点屏幕；结束画面点「重新开始」 | 空格 / 回车 / R |

说明：对话与过场期间摇杆自动隐藏并锁定移动；按住摇杆时用另一根手指点「对话」也可以（已做原始触摸事件兜底）。

---

## 4. 流程与时长（约 8–10 分钟）

1. **标题**：「破裂的世界」→ 点击屏幕开始。
2. **序章 · 镜界研究所（七年前 · 实验当晚）**：通道里自动播放广播 → 可先和 **方岚**（怀疑派，含选项）、**高远**（乐观派）、**钟怀远**（博士）交谈 → 沿通道走到尽头，进入 **三号镜室**。
3. **三号镜室**：镜门/镜台/控制台 → 实验对白（含选项）→ 事故：警报「警告：能量回流失控」、镜面增亮、震屏、白光 → 黑屏三行字（「——实验失控。/ 镜界研究所被强制关停。/ 那场事故，被列为最高机密。」）→「七 年 后」。
4. **林昼的家（开学第一天 · 清晨）**：清晨对话 → 去客厅触发客厅对话（父母 苏晴 / 林岳）→ 从玄关出门。
5. **第一天 · 临江二中**：教学楼前和 **夏栀**、**顾清岚**、**陈立** 三人打招呼（目标 0/3 → 3/3）→ 走进教学楼。
6. **放学旁白**（4 行）→ **「序 章 完」** 结束画面 → 可「重新开始」。

---

## 5. 截图清单（`docs/reports/`）

| 文件 | 内容 |
|---|---|
| `m_title.png` | 标题画面 |
| `m_lab_corridor.png` | 序章 · 镜界研究所通道（主角许闻、目标提示、摇杆） |
| `m_dialogue.png` | 对话界面（方岚，打字机 + 说话人配色） |
| `m_choice.png` | 对话选项界面（两个选项按钮） |
| `m_lab_room.png` | 三号镜室（镜门、镜台、控制台、三名科学家） |
| `m_lab_experiment.png` | 镜室实验对白 |
| `m_lab_accident.png` | 事故警报（警报横幅 + 镜面增亮 + 警报灯） |
| `m_home.png` | 林昼的家（卧室/客厅/玄关、父母） |
| `m_home_dialogue.png` | 家 · 清晨对话 |
| `m_school.png` | 第一天 · 临江二中（教学楼与招牌、三名同学、主角） |
| `m_school_dialogue.png` | 和夏栀对话 |
| `m_end.png` | 「序 章 完」结束画面 |

---

## 6. 已验证项（2026-12-19）

| 项 | 结果 |
|---|---|
| `python tools/validate.py` | **PASS**（17 脚本语法、4 JSON、16 角色、主场景冒烟、包体 8.5MB） |
| 自动通关回归 `--flow`（真实窗口 + 自动点选） | **FLOW_OK stage=end elapsed=53.5s**，无脚本错误 |
| 截图人工复核 | 全部 12 张已逐张检查（构图、可读性、无遮挡/截断/乱码） |
| APK 清单（aapt2 badging） | 包名 `com.pojieshijie.mobile`、版本 0.1、应用名「破裂的世界」、`native-code: arm64-v8a`、图标已替换 |
| 横屏 | `screenOrientation=11`（userLandscape，支持左右横屏） |
| 签名 | `apksigner verify` 通过：v2 + v3 方案，debug 证书（CN=Android Debug） |
| 对齐 | `zipalign -c -P 16 4` 通过 |
| 包内代码 | 解包校验字节码含最新改动（`school_end`、`--stop-choice` 等） |

---

## 7. 已知限制（请知悉）

1. **未在真机上实测**：开发环境为云桌面（无安卓设备/模拟器、无 GPU）。已通过「桌面窗口真实渲染截图 + 自动通关回归 + APK 静态校验」把关；真机首启若有异常请按 §8 反馈。
2. **debug 签名**：仅供试玩安装，不能上架应用商店；部分系统会提示「未知来源/未通过安全检测」，属正常现象。
3. **仅 arm64-v8a**（覆盖红米 K90 至尊版及近年的安卓手机）；不含 32 位/x86 模拟器架构。
4. **模型为静态站姿**：角色/怪物为 PS1 风格低模，无骨骼动画；移动时有轻微走路起伏，无挥刀/受击等动作演出。
5. **渲染**：`gl_compatibility`（OpenGL ES 3.0）；场景为纯色几何 + 少量自发光，无实时阴影/后处理。
6. **内容范围**：v0.1 只含「序章（新·镜界研究所）+ 第一天（林昼家 / 临江二中）」，无战斗、无存档，单次通关约 8–10 分钟。
7. **音量**：BGM 与音效音量已做基础平衡，未针对手机扬声器细调。

---

## 8. 真机问题反馈模板

如遇问题，请记录：① 机型与系统版本；② 出问题的画面（截图）；③ 复现步骤；④ 现象（闪退 / 黑屏 / 无声音 / 按钮点不动 / 卡顿）。把 `pojie_shijie_v0.1.apk` 重装一次可排除安装损坏。

---

## 9. 重新打包（开发侧）

```bash
# 工具链（均位于 D 盘，已在 Godot 编辑器设置中配置）：
#   JDK 17      D:/Android/jdk17
#   Android SDK D:/Android/sdk （platform-tools / build-tools 35.0.0 / platforms/android-35）
#   调试签名库  C:/Users/admin/.android/debug.keystore （alias androiddebugkey，口令 android）
GODOT="/d/Godot/4.7.2-stable/Godot_v4.7.2-stable_win64_console.exe"
"$GODOT" --headless --path "C:/Users/admin/Desktop/破裂的世界" \
  --export-debug "Android" "C:/Users/admin/Desktop/破裂的世界/build/android/pojie_shijie_v0.1.apk"
```

- 导出预设：根目录 `export_presets.cfg`（排除 `tests/ docs/ generated-images/ tools/`；启用 `ETC2/ASTC` 纹理导入以满足 Android 导出要求）。
- 应用图标：`tools/gen_icon.gd` 从 `generated-images/bosses_lineup.png` 裁切「倒影·林昼」头像，输出 `assets/icon_192.png` 与 `assets/icon_432.png`。
- 自动通关回归：`"$GODOT" --path "C:/Users/admin/Desktop/破裂的世界" --rendering-method gl_compatibility --rendering-driver opengl3_angle -- --flow`
- 调试参数：`--stage=title|lab_corridor|lab_room|lab_accident|home|school|end`、`--say=<场景id>`、`--advance=N`、`--stop-choice`、`--frames=N --shot=<png>`（详见 `交接文档.md` §5）。
