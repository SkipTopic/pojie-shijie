# 课堂抽问 / 期中考试面板说明（QuizPanel / ExamPanel）

新增文件：
- `scripts/ui/quiz_panel.gd`（`class_name QuizPanel`）
- `scripts/ui/exam_panel.gd`（`class_name ExamPanel`）
- 本说明 `docs/reports/quiz_ui.md`
- Godot 4.7 运行/导入时为两个脚本自动生成的 `scripts/ui/quiz_panel.gd.uid`、`scripts/ui/exam_panel.gd.uid`（与仓库内其它脚本一致；不需要可删，下次导入会重建）。

未修改 `main.gd`、`ui_kit.gd`、`data/i18n/*` 或其它已有文件。

---

## QuizPanel（每日课堂抽问，1 题四选一）

`class_name QuizPanel extends CanvasLayer`，`layer = 38`，`visible = false`，`_ready()` 只连 `Loc.locale_changed`，首次 `open_question` 才构建界面。

### 公开 API

```gdscript
signal answered(qid: String, chosen: int, correct: bool)  # 点「确定」结算一次发出
signal closed                                             # 点「完成」/ Esc / close() 关闭后发出

var auto := false     # 自动化测试：延迟约 0.05s 自动选正确答案并结算，再约 0.15s 自动关闭
var streak := 0       # 可选：调用方在 open_question 前设置当前连对次数（含本题），答对且 >=2 时显示 ui.quiz.streak_fmt

func open_question(q: Dictionary, subject_name: String, teacher_name: String = "") -> void
func is_open() -> bool
func close() -> void
```

- `q`：`data/quiz_bank.json` 的题目 dict（`id/subject/level/question/passage/options/answer/explain`）。
- 流程：选项 A/B/C/D（可点击/触摸，或键盘 `1`–`4` 选择）→「确定」（未选时禁用）→ 禁用选项、显示对错 / 解析 / 奖励文案 → 底部按钮变为「完成」→ 关闭。
- `answered` 在「确定」时发出**一次**（先刷新结果 UI，再发信号）；`answered` 之后面板仍保持打开，等玩家点「完成」/ Esc 才发 `closed`。
- 未结算时按 Esc 直接 `close()`：发 `closed`，**不发** `answered`。
- 键盘：`Esc` 关闭；`Enter` / 小键盘 Enter / `Space` 等同于点「确定」（已结算则等同「完成」）；`1`–`4` 选择选项。
- 答对奖励文案按题目 `level` 显示 `ui.quiz.gain_fmt`：level 1 → `iq=1, skill=2, imp=1`；level 2 → `1/3/2`；level 3 → `2/4/2`；答错显示 `ui.quiz.gain_wrong`。真实数值由调用方在 `answered` 里结算。
- 老师行：`teacher_name` 非空时显示在标题右侧（金色）。若 `Loc.has_key("ui.quiz.teacher_line")` 为真，则用 `ui.quiz.teacher_fmt` 显示 `{teacher}：“{line}”`；当前没有这个 key，所以只显示老师名字。
- 语言切换：连接 `Loc.locale_changed`，打开状态下原地重建（保留已选/已结算状态，不会重复发 `answered`）。
- 语音：通过 `/root/AudioManager` 的 `play_sfx` 播放 `ui_click/ui_confirm/ui_error`（不存在则静默）；`auto` 模式不播音。

### 文本翻译 helper

- 题目：`quiz.<qid>.q`、`quiz.<qid>.o0`–`.o3`、`quiz.<qid>.p`（passage）、`quiz.<qid>.e`（explain）。`Loc.has_key` 为真用 `Loc.t`，否则用数据里的中文字段。
- 科目名：若 `Loc.has_key("quiz.subject.<subject>")` 用翻译，否则用调用方传入的 `subject_name`（再否则用 `q.subject`）。
- 标题：`Loc.tf("ui.quiz.subject_fmt", {"subject": subject_name})`。

---

## ExamPanel（2009-04-19 期中卷，5 科 × 8 题 = 40 题）

`class_name ExamPanel extends CanvasLayer`，`layer = 38`，`visible = false`。

### 公开 API

```gdscript
signal finished(result: Dictionary)  # 报告页点「继续」/ Esc（或 auto 完成）时发出，随后 close()
signal closed

var auto := false              # 自动化测试：自动开始、自动选对、每 0.05s 推进一题，最后自动 finished + closed
var auto_wrong_ratio := 0.0    # 可选（配合 auto）：按确定性黄金比例序列让约该比例的题选错；0=全对，1=全错

func open_paper(paper: Dictionary) -> void   # paper 为 data/exam_midterm.json 内容
func is_open() -> bool
func close() -> void
```

`result` 结构：

```gdscript
{
  "scores": {"chinese": 90, "math": 80, ...},  # 每科得分（答对题 score 之和）
  "total": 450,                                 # 所有科目总和
  "avg": 90.0,                                  # total / 科目数（保留 2 位小数）
  "rank": "high" | "excellent" | "good" | "pass" | "low"
}
```

评级（按平均分）：`>=90 high`、`>=80 excellent`、`>=70 good`、`>=60 pass`、`<60 low`。

### 流程（`_phase`：`intro` → `question` → `subject_done` → `report`）

1. **开场介绍页**：`ui.exam.title`、`ui.exam.intro`、「开始考试」（`ui.exam.start`）。`Esc` 关闭（只发 `closed`，不发 `finished`）。
2. **逐题作答页**：标题 `Loc.tf("ui.exam.subject_fmt", {"subject": 科目名, "n": 题号, "total": 本科题数})`；题干、`passage`（有则显示在独立可滚动原文框）、4 个 A/B/C/D 单选项；底部左「返回」（`ui.common.back`，用于上一题，本科目第一题禁用）、中间已答进度 `x / 40`（纯数字）、右「下一题」（`ui.quiz.next`）。未选当前题时「下一题」禁用。考试中不显示对错、解析或分数。
   - 允许返回上一题检查/修改答案（本科目内）；已选答案保留在 `_answers` 中。
   - 最后一题点「下一题」后进入 `subject_done` 过渡页。
3. **科目完成过渡页**：`Loc.tf("ui.exam.subject_done", {"subject": 科名})`，「返回」回到本科目最后一题，「继续」（`ui.exam.continue`）进入下一科；最后一科后进入报告页。
4. **成绩报告页**：`ui.exam.report_title`；每科一行 `Loc.tf("ui.exam.score_fmt", {"subject": 科名, "score": 得分})`；平均分行 `Loc.tf("ui.exam.total_fmt", {"avg": 平均分, "rank": Loc.t("ui.exam.rank_<rank>")})`，平均分显示为整数或一位小数（如 `90`、`87.5`）；底部「继续」（`ui.exam.continue`）。
   - 点「继续」→ 先 `finished.emit(result)`，再 `close()`（发 `closed`）；在点「继续」/ Esc 之前不会关闭。
   - 报告页 `Esc` 等同「继续」（发 `finished` + `closed`）。
5. **考试进行中（`question`/`subject_done`）`Esc` 被忽略**（防误触丢进度）；外部可随时调用 `close()`：只发 `closed`，不发 `finished`。
6. **键盘**：`Enter` / 小键盘 Enter：介绍页=开始、答题页=下一题（需已选）、过渡页=继续、报告页=继续；答题页 `1`–`4` 选择选项。
7. **auto 模式**：`_process` 每累计 0.05s 走一步：`intro`→开始、`question`→记录正确选项并立即推进下一题、`subject_done`→继续、`report`→`finished` + 关闭。整卷 40 题约 2.4–3.5s（47 步 × 0.05s + 重建开销）。`auto_wrong_ratio > 0` 时用 `fposmod(n * 0.6180339887, 1.0) < ratio` 决定某题选错（选 `answer + 1` 的下一项），测试各评级用。
8. 每页只重建当前题目页面（`_rebuild()` 释放旧 `_root` 再建新页，不预建 40 页）。

### 文本翻译 helper

- 题目：`mid.<qid>.q`、`mid.<qid>.o0`–`.o3`、`mid.<qid>.p`（passage）；`Loc.has_key` 为真用 `Loc.t`，否则用数据中文字段。`mid.<qid>.e` 当前不显示（考试中不给解析），helper 支持但不调用。
- 科目名：`quiz.subject.<id>`（`Loc.has_key` 为真用翻译），否则用 `subject.name`。

---

## 样式与布局

- 逻辑分辨率 1280×720（`canvas_items` 拉伸），`CanvasLayer.layer = 38`；根 `Control` 1280×720 `MOUSE_FILTER_STOP` 拦截点击/滚轮，半透明 `ColorRect` 压暗背景。
- 颜色/面板/字体全部沿用 `UiKit` 与 `Loc.font()`（像素字体）：深色底 `UiKit.C_BG`、蓝边框 `UiKit.C_BORDER`、金色 `UiKit.C_GOLD`、次要文字 `UiKit.C_DIM`；按钮 8px 圆角、2px 边框、金色高亮选中/主按钮、灰色禁用态；自绘 12px 滚动条。
- QuizPanel 面板：`(120,16)` 1040×688。标题 30px（左上）+ 老师名 20px 金色（右上）；有 `passage` 时上方原文框 `(28,62)` 984×150（内嵌 `PassageScroll` 956×130、文字 18px、宽 900，可上下滚动），题目区滚动框 `(28,220)` 984×390；无原文时题目区 `(28,62)` 984×548。题目/选项/结算结果都在滚动框内（`MarginContainer` 边距 14/10，正文宽 940）；选项按钮 20px、`AUTOWRAP_WORD_SMART` 自动换行、最小高 48；结算结果用 `PanelContainer`（对=绿框、错=红框，含 `答对了！` / `答错了。正确答案是 X。`、`解析：…`、奖励/鼓励文案、可选连对文案），结算后自动把结果框滚入视野。底部右侧固定「确定 / 完成」按钮 200×52。
- ExamPanel 面板：介绍页 640×380 @ `(320,170)`；答题页同 QuizPanel 的 `(120,16)` 1040×688（原文框/滚动区/底部按钮位置一致，底部为「返回」「x / 40」「下一题」）；科目完成页 620×300 @ `(330,210)`；报告页 660×580 @ `(310,70)`（标题 38px、各科 27px、平均分 30px 金色、「继续」按钮 200×58）。
- 中英切换：`Loc.set_locale` 发 `locale_changed` 时，打开中的面板会重建（Quiz 保留选择/结算状态且不重发 `answered`；Exam 保留题号、已选答案、当前页面/成绩）。

---

## 用到的 i18n key

全部使用现有 key（`tools/i18n_src/ui_additions.json` 已合并的版本），**没有硬编码中文**，**无需新增 key**。

QuizPanel：
- UI：`ui.quiz.subject_fmt`、`ui.quiz.submit`、`ui.quiz.finish`、`ui.quiz.correct`、`ui.quiz.wrong`、`ui.quiz.explain`、`ui.quiz.gain_fmt`、`ui.quiz.gain_wrong`、`ui.quiz.streak_fmt`（可选 `streak>=2`）、`ui.quiz.teacher_fmt`（仅在可选 key `ui.quiz.teacher_line` 存在时）
- 数据翻译：`quiz.<qid>.q` / `.o0`–`.o3` / `.p` / `.e`、`quiz.subject.<id>`

ExamPanel：
- UI：`ui.exam.title`、`ui.exam.intro`、`ui.exam.start`、`ui.exam.subject_fmt`、`ui.exam.subject_done`、`ui.exam.report_title`、`ui.exam.score_fmt`、`ui.exam.total_fmt`、`ui.exam.rank_high` / `rank_excellent` / `rank_good` / `rank_pass` / `rank_low`、`ui.exam.continue`、`ui.quiz.next`、`ui.common.back`
- 数据翻译：`mid.<qid>.q` / `.o0`–`.o3` / `.p`、`quiz.subject.<id>`

现有但**未使用**（留给调用方/后续）：`ui.quiz.title`、`ui.quiz.next`（抽问面板不用）、`ui.quiz.today_done`、`ui.exam.reward_fmt`。

### 可选新增 key（非必需，不新增也完全可用）

- `ui.quiz.teacher_line`：一句短口头禅/鼓励语；提供后抽问面板会用 `ui.quiz.teacher_fmt` 显示 `{teacher}：“{line}”`（注意保持短句，标题右侧宽度 388px 单行）。不提供时只显示老师名字。
- `ui.quiz.prev` / `ui.exam.prev`：若想给考试「上一题」单独文案；当前用 `ui.common.back`（返回/Back）。

### 翻译文件现状

- 当前 `scripts/autoload/loc.gd` 已为 `en` 加载 `data/i18n/quiz_en.json`（`quiz.*` / `mid.*` / `quiz.subject.*`）。中文 `zh_CN` 不含这些 key → helper 回退数据原文；英文下走翻译。实际截图已核对英文界面（如 `Class Quiz · Chinese`、`Incorrect. The answer is D.`、`Chinese: 80 / 100`、`Average: 70 (Good)`）。
- 若以后翻译表改名/移除，面板会自动回退中文字段，不会出现 `⟦key⟧` 或崩溃。

---

## 测试情况

按分工未跑完整 `tools/validate.py`。

1. **`--check-only`**：`quiz_panel.gd` / `exam_panel.gd` 仅报 `Identifier not found: Loc`（`--check-only --script` 独立模式不注册 autoload 的已知误报，`validate.py` 的 `CHECK_ONLY_IGNORE` 会过滤），无其它语法/编译错误。
2. **临时 headless 自测场景**（`tests/_tmp_quiz_ui_test.tscn`，已删除）：**170 项断言全部 PASS，0 FAIL**。覆盖：
   - QuizPanel：`_ready` 不显示；打开/关闭；4 选项；未选禁用确定；选后启用；确定只发一次 `answered(qid, chosen, correct)`；对/错文案、解析、level 1/2/3 奖励文案、`streak` 文案；选错不显示 `gain_fmt`；结算后选项禁用且不重复结算；「完成」/Esc（结算前/后）关闭行为；passage 框与超长原文滚动；语言切换保留状态且不重发 `answered`；`auto` 自动答对、约 0.24s 自动关闭；长内容结算后结果框滚入视野。
   - ExamPanel：介绍页与 Esc（不触发 finished）；手动用按钮完整答完 40 题（逐题标题 `语文 · 第 n / 8 题` 等）；未选时下一题禁用；上一题返回保留答案；科目完成过渡页与返回最后一题；报告页 5 科分数行、`平均分：100（年级前列）`；`finished` 在 `closed` 之前且只发一次；`result` 字段（scores/total/avg/rank）；等级边界 90/80/70/60/50 分别 high/excellent/good/pass/low；平均分 87.5 显示 `87.5`；`auto` 全对整卷约 2.4–3.6s 完成并 `finished`→`closed`；`auto_wrong_ratio=1.0` 全错 low、`0.5` 约一半错；含 passage 的题显示原文且考试中无对错/解析；答题中 Esc 忽略、外部 `close()` 只发 `closed`；空卷不崩溃直接进报告 low；语言切换保留选择与题号。
3. **真实窗口渲染核对**（`--rendering-method gl_compatibility --rendering-driver opengl3_angle`，临时截图 11 张，已删除）：
   `quiz_zh_selected`、`quiz_zh_correct`、`quiz_zh_passage_wrong`、`quiz_en_passage`、`exam_zh_intro`、`exam_zh_q1_selected`、`exam_zh_passage`、`exam_zh_subject_done`、`exam_zh_report`、`exam_en_report`、`exam_en_passage`。
   核对中修了一个布局问题：长原文/滚动内容的文字与按钮右边会被滚动条压住 → 改为 `MarginContainer` + 固定正文宽度（940 / 900），复测无遮挡。
4. **已知说明/限制**：
   - `ExamPanel` 答题中 `Esc` 不关闭（需走完或调用 `close()`）；`QuizPanel` 结算前 `Esc` 关闭不结算。
   - `QuizPanel.auto` 自动结算后再延迟约 0.15s 才发 `closed`；若调用方在 `answered` 回调里直接 `close()` 也兼容。
   - `ExamPanel` 自动模式每题仍会重建当前题页面（不预建 40 页）；`auto` 是测试/自动剧情用，正常游玩无感。
   - 3D 场景/其它 UI 未改动，不影响既有面板层级（`ConfirmDialog` layer 42 仍在其上）。
