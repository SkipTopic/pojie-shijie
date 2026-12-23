# CREDITS — 素材、工具与许可登记

> 本项目代码、剧情、设定与原创美术 / 低模以 **MIT License** 开源（见 `LICENSE`，署名「海盗船长暗金（GitHub: SkipTopic）」）；第三方素材均为 CC0 / 开源许可，遵循各自原有许可，来源与许可原文留档于 `assets/_licenses/` 与 `tools/_downloads/`。

## 引擎与工具

| 名称 | 版本 | 许可 | 用途 | 来源 |
|---|---|---|---|---|
| Godot Engine（标准版） | 4.7.2-stable | MIT | 游戏引擎 | https://godotengine.org |
| Blender | 5.2.6 LTS | GPL-3.0（仅作建模工具，不随游戏分发） | 低模生成（`tools/gen_models.py` 无界面运行） | https://www.blender.org |
| WorkBuddy AI 内置生图（ImageGen） | — | 生成内容归项目使用 | 角色三视图 / 怪物概念图（`generated-images/`） | 本机工具 |
| OpenJDK | 17.0.2（Temurin 系） | GPL-2.0 with Classpath Exception（仅作打包工具，不随游戏分发） | Android APK 签名/构建（`D:/Android/jdk17`） | https://adoptium.net |
| Android SDK Build-Tools / Platform / Platform-Tools | 35.0.0 / android-35 / 37.0.3 | Apache-2.0 等（仅作打包工具，不随游戏分发） | APK 打包、对齐、签名校验（`D:/Android/sdk`） | https://developer.android.com/studio |

## 音频（CC0）

### Kenney（CC0 1.0）— https://kenney.nl
| 素材包 | 用途 | 许可原文 |
|---|---|---|
| Interface Sounds | UI 点击/确认/返回、镜面玻璃/镜门音效（`ui_*.ogg`、`mirror_*.ogg`） | `assets/_licenses/kenney_interface-sounds_License.txt` |
| RPG Audio | 门、脚步、刀、硬币、翻书、吱呀声（`door_*.ogg`、`footstep_*.ogg`、`knife_*.ogg`、`creak_*.ogg` 等） | `assets/_licenses/kenney_rpg-audio_License.txt` |
| Impact Sounds | 打击/玻璃破碎/金属命中（`hit_*.ogg`、`glass_break.ogg`） | `assets/_licenses/kenney_impact-sounds_License.txt` |
| Music Jingles（8-Bit jingles） | 短乐句 17 首（`assets/audio/bgm/jingles_nes00–16.ogg`） | `assets/_licenses/kenney_music-jingles_License.txt` |

### OpenGameArt（CC0）— https://opengameart.org
| 文件 | 曲目 | 作者 | 许可 | 来源页 |
|---|---|---|---|---|
| `assets/audio/bgm/bgm_menu.ogg` | Tragic ambient main menu | brandon75689（Submitted by HaelDB） | CC0 | https://opengameart.org/content/tragic-ambient-main-menu |
| `assets/audio/bgm/bgm_rift.ogg` | Cave Theme | Brandon75689（Submitted by HaelDB） | CC0 | https://opengameart.org/content/cave-theme |
| `assets/audio/bgm/bgm_battle.ogg` | Fast fight / battle music | Ville Nousiainen / Xythe / mutkanto（Submitted by Bonsaiheldin） | CC0 | https://opengameart.org/content/fast-fight-battle-music |
| `assets/audio/bgm/bgm_town.mp3` | Town Theme RPG | cynicmusic | CC0 | https://opengameart.org/content/town-theme-rpg |

## 字体

| 名称 | 版本 | 许可 | 用途 | 来源 |
|---|---|---|---|---|
| Fusion Pixel Font（缝合像素字体）12px proportional — zh_hans / latin（woff2） | 2026.11.10 | **SIL OFL 1.1**（`assets/_licenses/fusion-pixel-OFL.txt`；仓库代码 MIT） | 多语言像素 UI 字体：简中 `fusion-pixel-12px-zh_hans.woff2`、拉丁 `fusion-pixel-12px-latin.woff2`（v0.8 新增 ja / latin，2026-12-20 从官方 release 提取） | https://github.com/TakWolf/fusion-pixel-font |

> 已排除：Zpix（最像素）— 其 README 为付费授权（非开源），下载后已删除、不采用。

## 模型与图像（项目自制）

| 内容 | 生成方式 | 位置 |
|---|---|---|
| 10 个角色低模 GLB（304–428 三角面；含序章新增 许闻 / 方岚 / 高远；**v0.2 起为关节层级**：Hips/Head/ArmL/ArmR/ForeL/ForeR/LegL/LegR，供 CharacterRig 程序化动画） | `tools/gen_models.py`（Blender 无界面脚本按三视图生成） | `assets/models/characters/` |
| 6 个怪物低模 GLB（48–352 三角面） | 同上 | `assets/models/monsters/` |
| 9 张角色三视图 / 怪物设定图 | WorkBuddy ImageGen 生成（参考图，不直接进游戏包） | `generated-images/` |
| 应用图标 192px / 432px（`icon_192.png` / `icon_432.png`） | `tools/gen_icon.gd` 从 `generated-images/bosses_lineup.png` 裁切「倒影·林昼」头像 | `assets/` |

## 命名与设定

- 角色/怪物/组织命名全部原创，见 `docs/design/角色与怪物设定.md`；不使用《女神异闻录3》角色名与素材。

## 纪念图片（仅 README 展示，不随游戏分发）

| 文件 | 来源 | 说明 |
|---|---|---|
| `docs/reports/mobuzuoxheng/avatar.jpg` | B 站 UP 主「Silence默不作声」公开主页头像（space.bilibili.com/2102787368） | 仅作 README「制作初衷与纪念」展示，版权归原作者所有 |
| `docs/reports/mobuzuoxheng/video_leave_school.jpg` | 其 B 站视频《我，16岁高中生辍学，创建工作室开发游戏！这次，我要玩一次大的》封面（BV1HA411r7sV） | 同上，仅作纪念展示，版权归原作者所有 |
