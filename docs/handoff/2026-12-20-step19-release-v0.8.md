# 步骤 19 · v0.8 发布（联调 / 双语截图 / APK / 文档）

> 作者 2026-12-20 口述需求，确认项：UI+对白全部双语、2009-03-01 特殊开学日、警觉条随机 2–5 格、按规划连续开发。本步完成 v0.8 的联调、双语截图复核、APK 导出与校验、文档同步。

## 1. 交付物

| 文件 | 说明 |
|---|---|
| `build/android/pojie_shijie_v0.8.apk` | **39,721,868 字节（约 37.9 MB）**；`com.pojieshijie.mobile` v0.8(8)；arm64-v8a；`screenOrientation=11`（userLandscape）；v2+v3 debug 签名；zipalign `-c -P 16 4` 通过；SHA-256 `22b8f30201a4e1e201a72108f58266051139dcaf1dd13c74b0b648b1e8f44c6f` |
| `build/windows/pojie_shijie_v0.8_windows_x64.zip` | Windows 64 位版（47,653,418 字节；解压后单文件 `pojie_shijie_v0.8.exe` 120,467,800 字节，内嵌 pck；SHA-256 `87463bd9530726f911ff3caa7dda8fa6604089cbebf79f50eb498eab11e7daf5`；exe SHA-256 `e3d0d27560d0998948ea43fe8ef8421251d6051f46bf5f4bb1b2091725cd343f`；`--headless --quit-after 60` 冒烟退出码 0） |
| `scenes/maps/*.tscn` | 12 个独立地图场景（新增 `mirror_floor1.tscn`，全部重新烘焙） |
| `data/i18n/` | `zh_CN.json` / `en.json`（UI 313 key）+ `dialogue_en.json`（对白 254 key） |
| `data/calendar/2009.json`、`data/town/linjiang.json`、`data/{items,weapons,affection,shops}.json` | 新增数据表 |
| `docs/design/游戏完整流程.md` | v0.8 单一流程事实来源（已同步全部新流程/系统/参数） |
| `docs/design/2026-12-20-系统规划.md` | 系统规划稿（Q1–Q18） |
| `docs/handoff/2026-12-20-step13-18-v0.8-systems.md` | step13–18 实现记录 |
| `docs/reports/v8_*.png` | 中/英标题、设置、背包、状态（个人/羁绊）、对白、战斗（队伍/手枪）、夜晚家、凌晨潜入、城镇地图、第 1 层、商店、存档面板 |
| `交接文档.md`、`AGENTS.md`、`README-手机版验收.md`、`README.md`、`CREDITS.md`、`export_presets.cfg` | 已更新到 v0.8 |

## 2. 验证

- `python tools/validate.py` → **PASS**（47 脚本 / 19 JSON / 角色 22 / UI key 313×2 / 对白 key 254×1 / assets 10.1MB）。
- `--flow`（自动对白 + 自动动作战斗 + 新流程）→ **FLOW_OK stage=home elapsed=180.2s**：
  `lab_corridor → home(day1) → school(day1) → clean → corridor → corridor_listened → clubroom → arena → hall → home_night_install → mirror_installed → stealth → floor1 → floor1_cleared → hall_return → next_day`
- `--stage=hall --save-test` → `SAVE_TEST written=true`；`SAVE_TEST restored currency=123 bandage=2`（写入→篡改→读回一致）。
- 截图复核（真实窗口渲染 + `--locale=` 切换）：
  - 标题：`v8_title_zh.png` / `v8_title_en.png` / `v8_title_ja.png`（4 章节按钮 + 继续游戏/无存档提示；英/日文完整无缺字）。
  - 设置：`v8_settings_zh.png` / `v8_settings_en.png`（滑块、语言切换（简体中文 / English）、状态占位行、返回主菜单/关闭）。
  - 背包：`v8_backpack_zh.png`（日常使用提示「只能在镜世界中使用」）、`v8_backpack_weapons_en.png`。
  - 状态：`v8_status_zh.png`（数值 7 项 + 装备 + 镜币 + 队伍加成）、`v8_status_bonds_zh.png`（4 人好感条/Lv/加成）。
  - 对白：`v8_dialogue_en.png`（目标栏/对白/提示均切换）。
  - 战斗：`v8_battle_party_zh.png`（左侧队伍血条 + 顶部目标血条 + 锁定圈）、`v8_battle_pistol_en.png`（Shoot 按钮）。
  - 新流程：`v8_home_night_zh.png`、`v8_stealth_zh.png`（噪音条 + 警觉条 + 凌晨时间）、`v8_town_zh.png`（5 地点）、`v8_floor1_zh.png`（第 1 层 + 队伍血条 + 目标血条 + 宝箱/石柱）、`v8_shop_zh.png`、`v8_save_zh.png`。
- APK 校验：`aapt2 dump badging`（0.8(8)、arm64-v8a、label 破裂的世界）；`xmltree`（screenOrientation=11）；`apksigner verify`（v2/v3 true）；`zipalign -c -P 16 4` 通过；包内 12 个 `assets/scenes/maps/*.tscn.remap`、3 个 `assets/data/i18n/*.json`（zh_CN/en + dialogue_en）。

## 3. 已知限制（同流程文档 §5.2）

- 3D 烘焙场景内的静态 Label3D（门牌/黑板/大屏文字等）仍为中文。
- 周日城镇是 2D 地图面板（非 3D 可走街区），动作仅买咖啡/沿河散步。
- 镜界只做了第 1 层；第 2 层楼梯提示尚未开放；敌人只有镜屑一种。
- 凌晨潜入父母为纯数值机制（噪音/警觉条），无实体巡逻/视野。
- 读档回第 1 层会重置该层敌人；第二章「正式生活」后续剧情待作者补充。

## 3.1 GitHub 发布（2026-12-20 14:15）

- 推送：`origin master:main` → `4fafa77`（含 v0.8 APK 与 Windows 包）。
- Release：**v0.8** https://github.com/SkipTopic/pojie-shijie/releases/tag/v0.8 （id 489758428）
  - `pojie_shijie_v0.8.apk`（39,721,868 字节）
  - `pojie_shijie_v0.8_windows_x64.zip`（47,653,418 字节）
- 备注：按作者要求**移除日语**，仅保留简体中文 + English（`Loc.SUPPORTED = ["zh_CN", "en"]`；新增语言只需扩展 `Loc.SUPPORTED`/`LOCALE_NAMES` 并补 `data/i18n/<code>.json` / `dialogue_<code>.json` 与可选字体）。

## 4. 下一步

等作者真机试玩 v0.8 反馈（语言切换/字体、面板手感、武器/队友战斗、潜入难度、第 1 层节奏），再按作者说明继续第二章与 200 层后续内容。
