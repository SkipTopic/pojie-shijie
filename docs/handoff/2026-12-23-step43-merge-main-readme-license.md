# 交接 · 合并分支为 main + 重写 README + 新增 MIT 开源许可（2026-12-23 晚）

## 作者指令

> 「可以了，把主线接上，就是github不是有2条线吗？合并成一条线就好了，然后重新写readme，开源协议就说随便弄，甚至商业都可以，只是要标注我的名字就可以了。」

## 1) 分支合并（两条线 → 一条线）

- 合并前：`origin/main` = `db908c3`（v0.8，旧主线），`origin/v1.0-preview` = `b3905f0`（v1.11 最新，领先 main 41 个提交，main 是其祖先 → 可快进合并）；本地另有旧 `master`（`28dd3f1`，v0.9 时期，是 main 的祖先）。
- 操作：在 `b3905f0` 建本地 `main` 并切换 → 提交本次仓库整理 → `git push -u origin main`（快进 `db908c3..` 新提交）→ 删除远程 `v1.0-preview`（`git push origin --delete v1.0-preview`）→ 删除本地 `v1.0-preview` 与 `master`。
- 结果：仓库只剩 `main` 一条分支（本地 + 远程一致），GitHub 默认分支本就是 `main`；历史提交完整保留（v0.8 → v1.11 全部提交与 tag `v0.8` / `v1.1-beta` / `v1.6-beta` / `v1.8.1-beta` / `v1.11-beta` 不动）。
- 以后开发直接提交/推送到 `main`。

## 2) README 重写（`README.md`）

旧 README 停留在 v0.8（11 张地图、3 存档槽、第二章待续），已按 v1.11 现状整体重写：

- 游戏简介 / 故事背景 / 游戏特色（五卷主线 51 关键日 + 5 结局、全程 3D 日常、200 层地牢 + 12 怪 + 2 Boss、实时动作战斗与队友编成、凌晨潜行、校园 9 分区与城镇、题库/期中、15 槽明文存档与导出/导入、双语）。
- 游戏截图 10 张（`v110_day1_class_sit` / `v19_clean` / `v19_clubroom` / `v14_daily_ride` / `v17_daily_hall` / `v17_daily_party` / `v111_dungeon_hud` / `v16_dungeon_15_combat` / `v15_night_stealth` / `v111_save_slots`）。
- 下载与安装（最新 `v1.11-beta` Release：APK + Windows zip；历史 Releases；Godot 编辑器打开方式）。
- 操作说明、运行与开发命令（validate / 各 `--ui-test` / `--story-test` / `--flow` / `--check-spawns` / 导出命令）。
- 项目结构（40 个地图场景、66 个脚本、data 目录）、技术要点、制作初衷与纪念（保留 Silence默不作声 纪念段与 AI 制作说明）、文档、开源许可、已知限制。

## 3) 开源许可（`LICENSE` + `CREDITS.md`）

- 新增 **`LICENSE`：MIT License**，`Copyright (c) 2026 海盗船长暗金 (GitHub: SkipTopic)`（取自作者 GitHub 公开名；如需换成其他署名告诉作者即可改）。
- 含义：允许任何个人或商业使用、复制、修改、合并、发布、分发、再许可、出售；唯一条件是保留版权声明与许可声明（标注作者署名）。
- `README.md`「开源许可」段与 `CREDITS.md` 顶部说明同步：项目原创代码/剧情/设定/美术按 MIT；第三方素材（音频 CC0、字体 SIL OFL 1.1、Godot MIT 等）遵循各自原有许可；README 纪念图片不在 MIT 范围。

## 4) 文档与校验

- 更新 `README.md`（重写）、`LICENSE`（新增）、`CREDITS.md`（顶部许可说明）、`AGENTS.md`（末尾「仓库整理」约定）、`交接文档.md`（规则⑥/⑦、版本索引 42/43、环境速查项目根）。
- 本次仅文档/许可/分支整理，未改代码与数据；`git diff` 仅 README / LICENSE / CREDITS / AGENTS / 交接文档 / 本 handoff。未重跑 validate（上一轮 v1.11 已通过，代码零改动）。
- 推送与分支清理结果见下（提交后回填）。

## 5) 结果

- 提交：`c06212c` `docs(v1.11): 合并分支为 main + 重写 README（v1.11 现状）+ 新增 MIT LICENSE（署名 海盗船长暗金 / SkipTopic）`
- `origin/main` = `c06212c`（从 `db908c3` 快进合并，含 v1.11 全部内容；默认分支本就是 `main`）；`origin/v1.0-preview` 已删除；本地仅剩 `main`（旧 `v1.0-preview` 与 `master` 已删除）；tag `v0.8` / `v1.1-beta` / `v1.6-beta` / `v1.8.1-beta` / `v1.11-beta` 保留不动。
- 校验：`git ls-remote --heads origin` 仅 `refs/heads/main`；`README.md` 内 13 张图片与全部本地链接均存在；本次未改代码/数据，未重跑 validate。
