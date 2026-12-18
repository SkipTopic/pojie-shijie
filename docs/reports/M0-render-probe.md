# M0 渲染驱动探测报告

> 时间：2026-12-18 19:40 ｜ 机器：云桌面 VM（Windows Server 2022，2 核 4 线程，无独立 GPU）
> 探测场景：`tests/render_probe.tscn`（3D 方块/球/圆柱 + 地面 + 中文 Label），窗口 1280×720，内部 640×360（viewport 拉伸）
> 引擎：`D:\Godot\4.7.2-stable\Godot_v4.7.2-stable_win64_console.exe`（4.7.2.stable.official.ed1daf0bf）

## 结果

| 驱动 | 渲染器 | 适配器（实际后端） | 窗口 | 稳态帧率（10→150 帧） | 截图非黑 | 结论 |
|---|---|---|---|---|---|---|
| `opengl3_angle` | gl_compatibility | ANGLE 2.1.1 → D3D11 → **Microsoft Basic Render Driver**（WARP 软件） | 1280×720 ✅ | **53.5 fps** | ✅ | **主驱动（锁定）** |
| `opengl3` | gl_compatibility | OpenGL 4.2 Core，Mesa 24.0.1 → **D3D12（Microsoft Basic Render Driver）** | 1280×720 ✅ | 36.4 fps | ✅ | 备选（回退） |

- 两个驱动都不需要 Mesa 外部 DLL，Godot 自带 Mesa/ANGLE 即可在本机软件渲染。
- 截图：`docs/reports/probe_opengl3_angle.png`（640×360）、`docs/reports/probe_opengl3.png`。
- 结论：**锁定 `gl_compatibility` + `opengl3_angle`**，回退顺序 `opengl3_angle → opengl3`；d3d12/Forward+ 不采用（本作不需要，且已确认 Compatibility 可用）。
- 注意：53.5 fps 是"3 个基础几何体 + 一盏平行光"的基线，加入角色/沙盘/后处理后需复测；目标 ≥30 fps。

## 运行命令

```bash
GODOT="D:/Godot/4.7.2-stable/Godot_v4.7.2-stable_win64_console.exe"
"$GODOT" --path "C:/Users/admin/Desktop/破裂的世界" \
  --rendering-method gl_compatibility --rendering-driver opengl3_angle \
  res://tests/render_probe.tscn -- --frames=150 --out="C:/Users/admin/Desktop/破裂的世界/docs/reports/probe_opengl3_angle.png"
```

## 环境事实（实测）

- 虚拟屏幕：2464×1280；窗口 1280×720 可正常显示。
- 中文 Label 在 640×360 内部分辨率下正常渲染（默认字体）。
- `--headless --import` 正常；`--version` = `4.7.2.stable.official.ed1daf0bf`。
