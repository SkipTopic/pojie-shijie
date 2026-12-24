# Step 54 · 课堂抽问改为老师口头点名问答（2026-12-24；含第二轮真机反馈修订）

## 本次要求

非关键日 3D 上午/下午课堂的「课堂抽问」从试卷式 `QuizPanel` 改为《女神异闻录3》式老师口头点名问答。第一阶段只改交互与界面，不改题库文本，不改 `ExamPanel`/期中考试，不改剧情/对白/流程 JSON、`.tscn`、地图、`.godot/`、`build/`，不 push，不 bump 版本号。

第二轮作者真机反馈：
1. 修复讲解最后一句点击时 `_on_root_gui_input` 在 `close()` 把 `_root` 置空后仍调用 `_root.accept_event()` 的报错（`scripts/ui/quiz_panel.gd:170`）。
2. 底部对话框必须沿用 `DialogueUI` 旧框同位置/尺寸/颜色/字号（`(48,498) 1184×198` 等）；删掉/停用自绘 `SpeechPanel`、金色 `TeacherPlate`、加高提问框、`C_MIN_SPEECH_FS` 字号自动缩小那一套。
3. 不缩字号、不加高框：旧框 `1120×120@26px` 放不下时按句子/标点/英文单词边界靠近中点对半切，仍放不下递归二分；点名、题目、对错点评、讲解每句都按此分页，原文不丢。
4. 保持原流程/接口/信号/奖励/auto/中英双语；更新 `quizoral` 断言，重生成 7 张截图，更新四份文档。

## 实现

- **`scripts/ui/quiz_panel.gd`**
  - **旧 `DialogueUI` 同款底框**：新增 `_add_dialogue_panel()`，`DialoguePanel` 位于 `(48,498)`、大小 `1184×198`，StyleBoxFlat：`bg (0.035,0.045,0.08,0.94)`、`border (0.55,0.68,0.92,0.9)`、边框 3px、圆角 10、无阴影。`NameLabel` `(30,12)`、26px、白色、文本为 main 传入的 `teacher_name`；`DialogueText` `(30,54)`、`1120×120`、26px、行距 8、颜色 `(0.93,0.95,1.0)`、WORD_SMART 自动换行；`HintLabel` `(1000,158)`、`160×30`、18px、`ui.dialogue.hint`。`C_SCREEN_SIZE` 之外不再有任何自绘对话框。原 `SpeechPanel`、`TeacherPlate`、`SpeechAccent`、`TeacherMark`、`C_SPEECH_POS/C_SPEECH_SIZE`、`C_QUESTION_SPEECH_POS/C_QUESTION_SPEECH_SIZE`、`C_MIN_SPEECH_FS`、`_fit_speech_label()` 均已删除/停用。`HintLabel` 在选项激活（题目最后一页）时隐藏；`QuestionBoard` 在旧框上方（`(48,32) 1184×446`，底边 478 < 498），不会压住底框；问答板的 `ChooseHint` 使用 `ui.quiz.oral_choose_hint`（不是第二种对话框）。
  - **分页**：`_text_fits_one_page()` 用 `Loc.font()` 按 `1120×120@26px/行距 8` 度量；`_paginate_text()` 递归二分：优先在靠近中点的句末（`。；;！？!?`/换行/英文句号）切，其次 `，,：:、…—` 等标点切，英文再优先空白（单词边界），最后才字符中点；`_paginate_into()` 递归直到每页放得下。点名、题目、对错点评、每条讲解都经过 `_paginate_text()`；每页始终 26px，不缩字号、不加高框，原文（忽略空白）不丢。
  - **流程/交互**：`roll → question → result → explain`。点名台词「`{name}，你来回答一下这个问题。`」；`question` 原文分页，翻到最后一页才显示问答板与 A–D 选项（`options_active()`）；点击选项或按 1–4 立即提交并 `answered.emit` 一次；答对/答错点评引用正确选项文本并分页；`explain` 先按原规则拆成 2–4 条，再对每条分页显示并逐句讲解，最后一句之后再点一次才 `close()`。点击/Enter/Space 均可翻页/继续；在选项激活页 Enter/Space 不提交、不推进，必须选项点击或 1–4。
  - **报错修复确认**：`_on_root_gui_input` 现在先 `_root.accept_event()`，再 `_advance()`（已保留作者修正）。`roll`/`result`/`explain` 的点击都走这条路径；最后一句点击后 `close()` 置 `_root=null`，没有后续空值调用。
  - **接口/信号保持**：`open_question(q, subject_name, teacher_name)`、`is_open()`、`close()`、`answered(qid, chosen, correct)`（选完立即一次）、`closed`、`auto`（短延迟自动选对→逐页经过讲解→自动关闭）、`streak` 均保留；未作答 Esc/close 只 `closed` 不发 `answered`；已作答 Esc 不发第二次 `answered`。`auto` 会自动翻完所有分页。
  - **passage**：在问答板左侧 `PassagePane` + `PassageScroll`（`Reading` 标签）内嵌滚动阅读，右侧选项仍可滚动；不是旧试卷材料框。`QuestionBoard` 右侧顶部有 `ChooseHint`。
- **`scripts/boot/main.gd`**
  - 新增/重写 `--ui-test=quizoral` → `_debug_quiz_oral_test()` + 审计 helper：验证旧 `DialogueUI` 同款底框位置/尺寸/颜色/字号/行距/提示；`SpeechPanel`/`TeacherPlate` 不存在；点名、题目、点评、讲解分页后每页 26px 不溢出；roll/result/explain 逐页点击，最后一句点击后 `is_open()==false`、`_root==null`、`closed==1`、`answered==1`；1–4 数字键与按钮点击；Enter/Space 翻页；未作答 Esc；`auto` 自动经过全部分页；中英 170×2 全题库分页原文一致；长英文题 CH-018 进入选项前隐藏问答板；passage 滚动区。
  - `_debug_daily3d_flow_test()` 的最终输出按启动参数打印 `UI_TEST daily3dflow OK ...`（原统一打印 `dailyflow`），流程断言未变。
  - `_on_daily_quiz_requested` / `_on_quiz_answered` / `_on_quiz_closed` / `_daily3d_after_quiz` 未改：IQ / `skill_<科目>` / `teacher_<科目>` / 连对 3 次 +1 IQ 与 `daily_quiz[_pm]_<date>` / `daily_quiz[_pm]_ok_<date>` flag 结算原样保留；`_daily3d_awaiting_quiz` 仍由 `closed` 接到 `_daily3d_after_quiz`。
- **i18n**：`tools/i18n_src/ui_additions.json` 最终只新增 5 条在用 key：`ui.quiz.oral_call_fmt`、`oral_correct_fmt`、`oral_wrong_fmt`、`oral_choose_hint`、`oral_passage_tag`；已移除未用的 `oral_hint`/`oral_end_hint`（提示统一用旧 `ui.dialogue.hint`）。`merge_i18n.py` 后 UI 1094×2，`missing_en=0`。题干/选项/讲解英文仍用 `data/i18n/quiz_en.json`，未改。
- **`tools/pipeline.py`**：`UI_TESTS` / `UI_PASS` 纳入 `daily3dflow`，`pipeline.py ui daily3dflow` 可运行并匹配 `UI_TEST daily3dflow OK`；帮助文字同步。
- **截图**：真实窗口 ANGLE 重生成 7 张 `docs/reports/2026-12-24_quiz_oral_{zh_roll,zh_question,zh_result_wrong,zh_explain,zh_passage_question,en_question,en_passage_question}.png`（`save_err=0`）。

## 中英示例台词

- 点名：`林昼，你来回答一下这个问题。` / `Lin Zhou, answer this question.`
- 答对：`林昼同学说得对，应该是「柠檬汁」。` / `Lin Zhou, that's right. The correct answer is “Lemon juice”.`
- 答错：`林昼同学说得不对，正确答案应该是「柠檬汁」。` / `Lin Zhou, that's not right. The correct answer is “Lemon juice”.`
- 英文长讲解（NS-030 等）：分页后每页仍为 26px；同一段文字可连续点击/Enter/Space 逐页读完，内容和标点不丢。

## 验证（实际输出）

- `zcode-python tools/pipeline.py check`：`PASS stages=3 elapsed=54.2s`（hygiene / data / validate 全部 PASS）。
- `zcode-python tools/pipeline.py ui daily3dflow`：`[PASS] ui:daily3dflow 42.7s UI_TEST daily3dflow OK date=2009-07-01`；`PASS stages=1 elapsed=42.7s`。
- `zcode-python tools/pipeline.py ui dailyflow`：`[PASS] ui:dailyflow 42.7s UI_TEST dailyflow OK date=2009-07-01`；`PASS stages=1 elapsed=42.7s`。
- `"D:/Godot/4.7.2-stable/Godot_v4.7.2-stable_win64_console.exe" --headless --path . -- --ui-test=daily3dflow --locale=en`：`UI_TEST daily3dflow OK date=2009-07-01`（测试后已恢复原 `settings.cfg` 的 zh_CN）。
- `"D:/Godot/4.7.2-stable/Godot_v4.7.2-stable_win64_console.exe" --headless --path . -- --ui-test=quizoral`：`QUIZ_ORAL splits=340 pages=2669 multipage=100 max_page_len=179 auto_ms=432`；`UI_TEST quizoral OK`；输出无 `SCRIPT ERROR`（最后一句点击不再有 `Cannot call method 'accept_event' on a null value`）。
- 真实窗口截图命令：`Godot_v4.7.2-stable_win64_console.exe --path . --rendering-method gl_compatibility --rendering-driver opengl3_angle -- --ui-test=quizoral --shot=docs/reports/2026-12-24_quiz_oral.png --frames=100000` → 7 张截图 `save_err=0`，`QUIZ_ORAL splits=340 pages=2669 multipage=100 max_page_len=179 auto_ms=575`，`UI_TEST quizoral OK`。

## 未改 / 限制

- 未改 `data/quiz_bank.json` 的 170 题题干、选项、答案、`explain`；未改 `data/i18n/quiz_en.json`；未改 `scripts/ui/exam_panel.gd`、`data/exam_midterm.json`；未改任何剧情/对白/flow JSON；未改 `.tscn`、地图、`.godot/`、`build/`；未 push；未 bump 版本号，未导出 APK/Windows。
- 第一阶段选项仍用原题 A–D 字母（`explain` 有「A 项」等引用），键盘只映射 1–4，不重写题库引用；后续若要选项标签完全数字化/英文化，需单独阶段改题库文本与英译。
- 本机沙盒限制：Godot 需要写 `%APPDATA%/Godot/app_userdata/...` 的日志、临时存档与 settings；自测时对该 Godot 命令申请了完整访问，属于测试环境需要，不是项目改动。
