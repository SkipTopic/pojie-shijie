# 交接 · 从仓库移除 build/ 构建产物 + 清理本地旧包 + 立规矩（2026-12-24 晚）

## 作者反馈

> 「不是，build里面不是没用的apk吗？为什么不删除？写入长期记忆和交接文档里面，把没用的垃圾不要推到github！」

原因：早期版本（v0.7 / v0.8 / v1.0–v1.3）曾用 `git add -f` 把 APK / Windows zip 强制加进 git 跟踪，虽然 `.gitignore` 已写 `build/`，但已跟踪文件仍留在仓库里；之后 v1.4 起改用 GitHub Release 附件发布，旧文件一直没从索引移除。GitHub 上 `build/android/` 仍显示 6 个旧 APK + 1 个旧 zip。

## 处理

1. **停止跟踪**：`git rm -r --cached build/` 移除 7 个已跟踪构建产物：
   - `build/android/pojie_shijie_v0.7.apk`、`v0.8`、`v1.0`、`v1.1`、`v1.2`、`v1.3`
   - `build/windows/pojie_shijie_v0.8_windows_x64.zip`
   提交后 GitHub 仓库不再有 `build/` 目录（`.gitignore` 的 `build/` 生效，本地文件不受影响）。
2. **清理本地旧包**：`build/` 只保留最新版 v1.16.1 的产物（`build/android/pojie_shijie_v1.16.1.apk`(+`.idsig`)、`build/windows/pojie_shijie_v1.16.1.exe`、`pojie_shijie_v1.16.1_windows_x64.zip`），其余历史版本 APK / idsig / exe / zip 删除。`build/` 由约 2.1GB 降到约 220MB，`tools/validate.py` 的包体统计步骤（assets+build ≤ 1GB）恢复 PASS。
3. **立规矩（已写入长期记忆与交接文档）**：
   - `build/` 永不进 git（`git add -f` 也不行）；发布产物只作为 **GitHub Release 附件**上传。
   - 每次发版后本地 `build/` 只保留最新版本，旧包及时删除（否则 validate 包体步骤会因历史包超 1GB 报 FAIL）。
   - 需要回溯旧版本时用 GitHub Releases 附件，不依赖仓库内文件。
4. 说明：本次只清理当前分支（`main` HEAD）与本地旧包，**不重写 git 历史**——旧提交里仍带有这些旧 APK 的历史对象（GitHub 仓库体积不会因此立刻变小）。如作者要求彻底瘦身，可另行做历史重写 + 强推（破坏性操作，需作者明确同意）。

## 文档同步

- `AGENTS.md`：禁止项与仓库约定补充「不提交/不强制跟踪 `build/`，发布只走 Release 附件；本地 build 只留最新版」。
- `交接文档.md`：作者规则新增第 ⑧ 条（同上）+ 版本索引本步 + 环境速查说明。
- `.workbuddy-ai/memory/MEMORY.md`：作者规则/踩坑写入同一规则。
- 记录：本文件 `docs/handoff/2026-12-24-step53-untrack-build.md`。

## 结果

- 提交：`chore: 从 git 移除 build/ 构建产物（旧 APK/zip 不再跟踪；发布只走 Release 附件）+ 清理本地旧包 + 文档立规矩`（提交号见 git log）。
- 验证：`git ls-files build/` 为空；`python tools/validate.py` PASS（清理本地旧包后 size 步骤恢复通过）。
