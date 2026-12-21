#!/usr/bin/env python3
"""Import classroom quiz bank + midterm exam from markdown into game data JSON.

Source (read-only): C:/Users/admin/Desktop/剧情问题/03-AI意见-写这里/课堂与题库/
Outputs:
  data/quiz_bank.json
  data/exam_midterm.json
  data/i18n/quiz_en.json  (when translation table is present)

Run: zcode-python.exe -X utf8 tools/import_quiz.py
"""
from __future__ import annotations

import argparse
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = Path(r"C:/Users/admin/Desktop/剧情问题/03-AI意见-写这里/课堂与题库")

SUBJECT_META = [
    ("chinese", "语文", "CH", "01-题库-语文.md"),
    ("math", "数学", "MA", "02-题库-数学.md"),
    ("english", "英语", "EN", "03-题库-英语.md"),
    ("physics", "物理", "PH", "04-题库-物理.md"),
    ("science", "自然科学", "NS", "05-题库-自然科学.md"),
]
SUBJECT_NAMES = {sid: name for sid, name, _, _ in SUBJECT_META}
SUBJECT_BY_PREFIX = {prefix: sid for sid, _, prefix, _ in SUBJECT_META}
SUBJECT_NAMES_EN = {
    "chinese": "Chinese",
    "math": "Mathematics",
    "english": "English",
    "physics": "Physics",
    "science": "Natural Science",
}
EXAM_FILE = "06-期中考试卷-A（春季4·19）.md"


def read_text(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def strip_md(text: str) -> str:
    """Remove markdown bold markers used for emphasis in the source."""
    return text.replace("**", "")


def clean_block_lines(lines: list[str], keep_blank: bool = False) -> list[str]:
    out: list[str] = []
    for raw in lines:
        s = raw.rstrip()
        if s.lstrip().startswith(">"):
            s = s.lstrip()[1:]
            if s.startswith(" "):
                s = s[1:]
        s = s.strip()
        if not s:
            if keep_blank and out and out[-1] != "":
                out.append("")
            continue
        out.append(strip_md(s))
    while out and out[0] == "":
        out.pop(0)
    while out and out[-1] == "":
        out.pop()
    return out


def split_options(raw: str) -> list[str]:
    """Split A/B/C/D options, supporting one-per-line and one-line layouts."""
    raw = raw.strip()
    # Options sharing one line are separated by an ideographic space before B./C./D.
    normalized = re.sub(r"\u3000(?=[A-D]\.)", "\n", raw)
    opts: dict[str, list[str]] = {}
    cur: str | None = None
    for line in normalized.splitlines():
        s = line.strip()
        if not s:
            continue
        m = re.match(r"^([A-D])\.\s*(.*)$", s)
        if m:
            cur = m.group(1)
            if cur in opts:
                raise ValueError(f"duplicate option label {cur} in: {raw[:120]!r}")
            opts[cur] = [strip_md(m.group(2).strip())]
        else:
            if cur is None:
                raise ValueError(f"option text before label: {s[:80]!r}")
            opts[cur].append(strip_md(s))
    result = []
    for label in "ABCD":
        if label not in opts:
            raise ValueError(f"missing option {label} in: {raw[:200]!r}")
        text = " ".join(x for x in opts[label] if x).strip()
        result.append(text)
    return result


def parse_time(text: str) -> int | None:
    m = re.search(r"(\d+(?:\.\d+)?)\s*(秒|分钟)", text)
    if not m:
        return None
    val = float(m.group(1))
    if m.group(2) == "分钟":
        val *= 60
    return int(round(val))


def parse_level(stars: str) -> int:
    n = stars.count("★")
    if n not in (1, 2, 3):
        raise ValueError(f"bad level: {stars!r}")
    return n


def parse_field_lines(lines: list[str], label: str) -> str | None:
    """Return the value of a `**label**：...` line (single-line field)."""
    pat = re.compile(r"^\*\*" + re.escape(label) + r"\*\*\s*[：:]\s*(.*)$")
    for ln in lines:
        m = pat.match(ln.strip())
        if m:
            return m.group(1).strip()
    return None


def parse_bank_file(subject: str, path: Path) -> list[dict]:
    text = read_text(path)
    lines = text.splitlines()

    # Locate question headers.
    header_re = re.compile(r"^###\s+([A-Z]{2}-\d{3})\s*·\s*(★+)(?:\s*·\s*(.*?))?\s*$")
    blocks: list[dict] = []
    for i, line in enumerate(lines):
        m = header_re.match(line)
        if not m:
            continue
        qid, stars, topic = m.group(1), m.group(2), (m.group(3) or "").strip()
        # Block runs until next ### header or EOF / horizontal rule.
        j = i + 1
        while j < len(lines):
            if lines[j].startswith("### ") or lines[j].strip() == "---":
                break
            j += 1
        blocks.append({
            "id": qid,
            "level": parse_level(stars),
            "topic": topic,
            "start": i,
            "end": j,
            "lines": lines[i + 1:j],
            "header_line": line,
        })
    if not blocks:
        raise ValueError(f"no question blocks in {path}")

    # Inline passages inside a question block (CH-025/026: 古诗原文 / 古词原文).
    for b in blocks:
        block_lines = b["lines"]
        for marker in ("古诗原文", "古词原文"):
            if f"**{marker}**" in "\n".join(block_lines):
                try:
                    mi = next(k for k, ln in enumerate(block_lines) if ln.strip() == f"**{marker}**")
                except StopIteration:
                    continue
                k = mi + 1
                quote: list[str] = []
                while k < len(block_lines):
                    s = block_lines[k].strip()
                    if s.startswith("**题干**") or s.startswith("**答案**"):
                        break
                    quote.append(block_lines[k])
                    k += 1
                b["inline_passage"] = "\n".join(clean_block_lines(quote, keep_blank=False))

    # External passages shared by multiple questions.
    shared: dict[str, str] = {}
    if subject == "chinese":
        # 文言文 original text after `**原文**` before CH-020
        for i, line in enumerate(lines):
            if line.strip() == "**原文**":
                j = i + 1
                buf = []
                while j < len(lines) and not lines[j].startswith("### "):
                    buf.append(lines[j])
                    j += 1
                shared["wenyan"] = "\n".join(clean_block_lines(buf))
                break
        # 《后座》 under `### 后座` before CH-027
        for i, line in enumerate(lines):
            if line.strip() == "### 后座":
                j = i + 1
                buf = []
                while j < len(lines) and not lines[j].startswith("### "):
                    buf.append(lines[j])
                    j += 1
                shared["houzuo"] = "\n".join(clean_block_lines(buf))
                break
        for b in blocks:
            n = int(b["id"].split("-")[1])
            if 20 <= n <= 24:
                b["passage"] = shared["wenyan"]
            elif 27 <= n <= 30:
                b["passage"] = shared["houzuo"]
    elif subject == "english":
        # Cloze passage: paragraph after the instruction quote before EN-017.
        cloze_paras: list[str] = []
        for i, line in enumerate(lines):
            if line.strip().startswith("> 阅读下面短文"):
                j = i + 1
                buf = []
                while j < len(lines) and not lines[j].startswith("### "):
                    s = lines[j].strip()
                    if s:
                        buf.append(s)
                    j += 1
                cloze_paras = buf
                break
        if not cloze_paras:
            raise ValueError("cloze passage not found")
        cloze = "\n".join(cloze_paras)
        cloze = re.sub(r"\*\*(\d{2})\*\*", r"____(\1)____", cloze)
        cloze = strip_md(cloze)
        shared["cloze"] = cloze
        # Passage A / Passage B under `### Passage X`
        cur_name = None
        buf: list[str] = []
        for line in lines:
            if line.startswith("### Passage "):
                cur_name = line.strip().split()[-1]
                buf = []
                continue
            if cur_name and line.startswith("### "):
                shared["passage_" + cur_name.lower()] = "\n".join(clean_block_lines(buf, keep_blank=True))
                cur_name = None
                continue
            if cur_name:
                buf.append(line)
        if cur_name:
            shared["passage_" + cur_name.lower()] = "\n".join(clean_block_lines(buf, keep_blank=True))
        for b in blocks:
            n = int(b["id"].split("-")[1])
            if 17 <= n <= 26:
                b["passage"] = shared["cloze"]
                b["topic"] = b["topic"] or "完形填空"
            elif 27 <= n <= 30:
                b["passage"] = shared["passage_a"]
                b["topic"] = b["topic"] or "阅读理解"
            elif 31 <= n <= 34:
                b["passage"] = shared["passage_b"]
                b["topic"] = b["topic"] or "阅读理解"

    questions = []
    for b in blocks:
        bl = b["lines"]
        # Find option start index: line beginning A.
        opt_start = None
        for k, ln in enumerate(bl):
            if re.match(r"^\s*A\.\s", ln):
                opt_start = k
                break
        if opt_start is None:
            raise ValueError(f"{b['id']}: option start not found")
        # Option region runs until `**答案**`.
        ans_idx = None
        for k in range(opt_start, len(bl)):
            if re.match(r"^\s*\*\*答案\*\*", bl[k]):
                ans_idx = k
                break
        if ans_idx is None:
            raise ValueError(f"{b['id']}: answer line not found")
        opt_raw = "\n".join(bl[opt_start:ans_idx])
        options = split_options(opt_raw)

        # Stem: `**题干**` plus following lines before options; inline passage markers excluded.
        stem_lines: list[str] = []
        ti = None
        for k, ln in enumerate(bl[:opt_start]):
            if re.match(r"^\s*\*\*题干\*\*", ln):
                ti = k
                break
        if ti is not None:
            first = re.sub(r"^\s*\*\*题干\*\*\s*[：:]\s*", "", bl[ti]).strip()
            if first:
                stem_lines.append(first)
            for ln in bl[ti + 1:opt_start]:
                s = ln.strip()
                if not s:
                    continue
                if s.startswith("**"):
                    # inline passage markers or other meta fields: skip
                    continue
                stem_lines.append(ln)
        else:
            # English reading/cloze: lines before options are the question.
            for ln in bl[:opt_start]:
                s = ln.strip()
                if not s:
                    continue
                if s.startswith("**"):
                    continue
                stem_lines.append(ln)
        stem = "\n".join(clean_block_lines(stem_lines))

        answer_letter = parse_field_lines(bl, "答案")
        explain_raw = None
        for k, ln in enumerate(bl):
            if re.match(r"^\s*\*\*解析\*\*", ln):
                explain_raw = re.sub(r"^\s*\*\*解析\*\*\s*[：:]\s*", "", ln.strip())
                # include any continuation lines until next field / end
                for nxt in bl[k + 1:]:
                    s = nxt.strip()
                    if not s:
                        continue
                    if s.startswith("**") or s == "---":
                        break
                    explain_raw += "\n" + s
                break
        if answer_letter is None or explain_raw is None:
            raise ValueError(f"{b['id']}: missing answer/explain")
        if answer_letter not in "ABCD" or len(answer_letter) != 1:
            raise ValueError(f"{b['id']}: bad answer {answer_letter!r}")
        explain = "\n".join(clean_block_lines(explain_raw.splitlines()))
        time_val = parse_time(parse_field_lines(bl, "建议用时") or "") or 45

        if not stem:
            # Cloze items in the English bank have no explicit stem; use the item's own number.
            num = str(int(b["id"].split("-")[1]))
            if f"____({num})____" not in b.get("passage", ""):
                raise ValueError(f"{b['id']}: cloze blank marker not found in passage")
            stem = f"根据短文，选择第 {num} 空最恰当的选项。"
            b["synthesized_stem"] = True

        passage = b.get("passage") or b.get("inline_passage") or ""
        q = {
            "id": b["id"],
            "subject": subject,
            "level": b["level"],
            "topic": b["topic"],
            "question": stem,
            "passage": passage,
            "options": options,
            "answer": "ABCD".index(answer_letter),
            "explain": explain,
            "time": time_val,
        }
        questions.append(q)
    return questions


def parse_answer_table(lines: list[str], prefix: str) -> dict[str, str]:
    """Parse `| CH-001 | A | CH-008 | A | ...` style answer quick-reference tables."""
    ans: dict[str, str] = {}
    pat = re.compile(r"^(" + prefix + r"-\d{3})$")
    for ln in lines:
        s = ln.strip()
        if not s.startswith("|"):
            continue
        cells = [c.strip() for c in s.strip("|").split("|")]
        for i in range(len(cells) - 1):
            m = pat.match(cells[i])
            if m and re.fullmatch(r"[A-D]", cells[i + 1]):
                qid, letter = m.group(1), cells[i + 1]
                if qid in ans and ans[qid] != letter:
                    raise ValueError(f"conflicting table answer for {qid}")
                ans[qid] = letter
    return ans


def load_bank() -> dict:
    all_q: list[dict] = []
    issues: list[str] = []
    for subject, name, prefix, fname in SUBJECT_META:
        path = SRC / fname
        qs = parse_bank_file(subject, path)
        expected_n = {"CH": 35, "MA": 35, "EN": 40, "PH": 30, "NS": 30}[prefix]
        ids = [q["id"] for q in qs]
        if ids != [f"{prefix}-{i:03d}" for i in range(1, expected_n + 1)]:
            issues.append(f"{subject}: id sequence mismatch: {len(ids)} questions")
        # Cross-check `**答案**` against the quick-reference table.
        table = parse_answer_table(read_text(path).splitlines(), prefix)
        for q in qs:
            if q["id"] in table and table[q["id"]] != "ABCD"[q["answer"]]:
                issues.append(f"{q['id']}: per-question answer {'ABCD'[q['answer']]} != table {table[q['id']]}")
            elif q["id"] not in table:
                issues.append(f"{q['id']}: missing in answer quick-reference table")
        missing_table = sorted(set(table) - set(ids))
        if missing_table:
            issues.append(f"{subject}: table ids not in parsed questions: {missing_table}")
        all_q.extend(qs)
    bank = {
        "version": 1,
        "subjects": [sid for sid, _, _, _ in SUBJECT_META],
        "subject_names": dict(SUBJECT_NAMES),
        "questions": all_q,
    }
    return {"bank": bank, "issues": issues}


EXAM_SUBJECTS = [
    ("chinese", "语文", "CH"),
    ("math", "数学", "MA"),
    ("english", "英语", "EN"),
    ("physics", "物理", "PH"),
    ("science", "自然科学", "NS"),
]
EXAM_SUBJECT_EN = {"chinese": "Chinese", "math": "Mathematics", "english": "English", "physics": "Physics", "science": "Natural Science"}

# ---------------------------------------------------------------------------
# English translations
# ---------------------------------------------------------------------------
EN_PASSAGES: dict[str, str] = {
    "wenyan": "North of the southern hill runs a stream, and beside it stands a thatched pavilion where young Zhao Sheng studied. Orphaned at an early age and poor, he could not afford a teacher, so he packed his book box, went into the hills, and settled in the pavilion. The pavilion had always been humble; when wind and rain came, his pages were soaked, but he did not mind. His neighbor, Old Man Chen, took pity on him, repaired the roof, and planted several bamboos outside. Zhao loved reading; whenever he obtained a book he would forget to eat in his joy. With no spare money at home, he often gathered ferns for food and wore tattered clothes and worn-out shoes, yet remained content. Every ten days Old Man Chen would come bringing firewood and rice to support him. Each morning Zhao rose, drew stream water to brew tea, and sat reading in the bamboo shade, his voice ringing clearly. A traveler passed by and asked, \"Living in this remote place with no teacher and no friend, can self-study really succeed?\" Zhao smiled and said, \"My teacher is in my books, my friends are by the stream. The pine wind talks with me, the mountain moon wanders with me—how could I be alone?\" The traveler sighed in admiration and left. Several years later, when Zhao had completed his studies and was about to leave, the old man saw him off at the stream. Zhao said, \"The bamboos have grown into a grove, the house is as it was; I have nothing with which to repay you.\" The old man said, \"I have heard that a gentleman gives words as gifts. If you gain something in days to come, simply do not forget this stream.\" Zhao bowed twice, untied the jade ring he wore, and gave it to him, saying, \"When you see this ring, you will see me.\" The old man smiled and accepted it. To this day, when villagers pass the stream pavilion, they still point to the lamp among the bamboos and call it the place where Zhao Sheng studied.",
    "houzuo": "① The year I entered junior high, Father polished that 28-inch bicycle until it gleamed, tied an old cotton pad onto the rear rack, and said, \"From now on I'll take you to school.\"\n② The road from home to school went up a long slope. Every morning Father bent his back and pushed the pedals stroke by stroke; the chain made a soft clicking sound. I sat behind him, hugging his waist, watching his white shirt soak up patches of sweat of different shades. Sometimes I called out, \"Dad, let me walk part of the way myself.\" Without turning his head, he said, \"Sit tight. Don't wriggle around.\"\n③ Later I grew taller and my feet could barely touch the ground, so I clamored to ride by myself. Father gave in, handed me the handlebars, and held on behind. I wobbled forward a dozen meters; when I turned my head, I found he had already let go and was standing by the roadside smiling at me, his forehead covered in sweat. That day I fell twice and scraped my knees; as he applied medicine, he said, \"As long as you learn, as long as you learn.\"\n④ Even later I entered senior high; the school was only ten minutes from home. The old bike leaned in a corner; Mother took the cotton pad off the rear rack, washed it, sewed it up, folded it, and put it in the cupboard. One rainy day after school, I had forgotten my umbrella and stood worried at the school gate when I suddenly saw Father pushing the old bike toward me, its bell ringing once in the rain. He patted the rear rack: \"Hop on.\"\n⑤ As I sat down, I realized the rear rack was much lower than I remembered. Father's back as he pedaled had grown thinner too, his white shirt clinging to his back, still marked by streak after streak of sweat. I rested my head gently against his back, just as I had as a child. The rain stung my face, cool and cold, yet I felt something inside me warming, little by little.",
    "shanze_qiuming": "Autumn Evening in the Mountain Hut\nWang Wei\nAfter the new rain in the empty hills, evening brings the breath of autumn.\nBright moonlight shines among the pines; clear spring flows over the stones.\nBamboo rustles as washerwomen return; lotuses stir as fishing boats come down.\nLet the spring fragrance fade as it will—the prince may stay here still.",
    "dingfengbo": "Calming Wind and Waves\nSu Shi\nOn the seventh day of the third month, I was caught in rain on the road to Shahu. My rain gear had been sent on ahead; my companions were all in a sorry state, but I alone did not notice. When the rain stopped, I wrote this ci.\nPay no heed to the sound of rain beating through the leaves; why not chant and whistle and stroll on slowly? Bamboo staff and straw sandals are lighter than a horse—who is afraid? A straw cloak in the mist and rain, I'll live my life as I please.\nThe biting spring wind sobers me from wine; a little cold, but the slanting sun on the hilltop greets me. Looking back at the dreary place I came through—I turn homeward: no wind, no rain, no sunshine either.",
}

EN_BANK: dict[str, dict] = {}
EN_BANK.update({
    # ---- English: explanations (q/options/passage already English -> fallback) ----
    "EN-001": {"e": '''The reply says "Not yet"—the homework is not finished, and "after dinner" refers to the future, so the simple future tense will do is used. A (simple present), B (simple past), and D (present perfect) do not fit the context.'''},
    "EN-002": {"e": '''The book has an active relationship with lie (lie on the desk), so the present participle lying is used as a postpositive attributive. lay is a transitive verb (to put) or the past tense of lie; lied is the past tense of lie (tell a lie); lain is the past participle of lie.'''},
    "EN-003": {"e": '''be used to means "be accustomed to"; to is a preposition and is followed by the gerund getting. be used to do means "be used to do something".'''},
    "EN-004": {"e": '''This is the emphatic structure with not until: It was not until... that.... The plain statement is He did not come back until midnight. (Partial inversion is used only when Not until midnight is placed at the beginning: Not until midnight did he come back.) Here it is an emphatic sentence, so only that is correct.'''},
    "EN-005": {"e": '''How long asks about a period of time, so a durative verb is needed. buy, borrow, and lend are momentary verbs and cannot be used with for two years; kept, the past participle of keep, can mean "keep/have kept".'''},
    "EN-006": {"e": '''"the + comparative..., the + comparative..." means "the more..., the more...". become is followed by an adjective as predicative, so the more confident is used.'''},
    "EN-007": {"e": '''In a subjunctive conditional contrary to present fact, be takes were in formal writing and exams (If I were you, I would...); was occasionally appears in speech, but were is required here. The main clause uses would + base verb.'''},
    "EN-008": {"e": '''When suggest means "advise", it is followed by a gerund (suggest doing sth.), not an infinitive; put off means "postpone".'''},
    "EN-009": {"e": '''ask sb. not to do sth. means "ask someone not to do something"; the negative form of the infinitive is not to do.'''},
    "EN-010": {"e": '''The antecedent school serves as an adverbial of place in the clause (worked in the school), so the relative adverb where is used; which/that serve as subject or object; when expresses time.'''},
    "EN-011": {"e": '''The negative answer to Must I...? is No, you needn't. (no need); mustn't means "must not/prohibited", can't means "cannot", and shouldn't means "should not".'''},
    "EN-012": {"e": '''"By the end of last term" is a past time point and means "by a certain time in the past, something had already been completed", so the past perfect had learned is used.'''},
    "EN-013": {"e": '''dress oneself means "dress oneself"; the subject the little boy and the object refer to the same person, so the reflexive pronoun himself is used.'''},
    "EN-014": {"e": '''It doesn't matter. is used to reply to an apology; You're welcome replies to thanks; That's right means "that's correct"; With pleasure means "gladly", used to agree to a request, not to reply to an apology.'''},
    "EN-015": {"e": '''The adverb fluently modifies the verb speaks; than signals the comparative more fluently.'''},
    "EN-016": {"e": '''put off = postpone; put up = put up/post; put on = put on/stage; put away = put away. The sentence means "The sports meeting was postponed because of the heavy rain."'''},
    "EN-017": {"q": "Choose the best word for blank 17 in the passage.", "e": '''come up means "(of seeds) sprout, come out"; didn't come up means they did not sprout. go up = rise/increase; get up = get out of bed; take up = occupy/begin to do.'''},
    "EN-018": {"q": "Choose the best word for blank 18 in the passage.", "e": '''The following text "you cannot hurry it" and "a lesson in patience" both show that one must not rush: race means a contest of speed, contrasting with hurry; game, job, and test do not directly correspond to "cannot hurry".'''},
    "EN-019": {"q": "Choose the best word for blank 19 in the passage.", "e": '''According to "keep a record of the weather", they began to care for the garden carefully, so carefully is used; carelessly (careless), angrily, and quietly do not fit.'''},
    "EN-020": {"q": "Choose the best word for blank 20 in the passage.", "e": '''shoots means "young sprouts, new shoots"; what "pushed through the soil" are shoots; roots are in the soil, and flowers and fruits appear only after the plants grow.'''},
    "EN-021": {"q": "Choose the best word for blank 21 in the passage.", "e": '''Tom arrived early every morning to see if the leaves had grown, so he became the most patient member, echoing the theme of patience; lazy/careless are the opposite of his behavior; proud cannot be inferred from "arriving early to observe".'''},
    "EN-022": {"q": "Choose the best word for blank 22 in the passage.", "e": '''By June they had harvested many tomatoes and beans, so picked is used; bought/sold/eaten do not fit the context of growing them themselves.'''},
    "EN-023": {"q": "Choose the best word for blank 23 in the passage.", "e": '''take sth. to somewhere means "carry something to a place"; lent (lend out), borrowed (borrow in), and showed (show) do not fit "send the vegetables to the school kitchen".'''},
    "EN-024": {"q": "Choose the best word for blank 24 in the passage.", "e": '''The soup made with vegetables they grew themselves tasted "better than" what was bought from the shop; better is used; than signals a comparative; worse/cheaper/saltier do not fit.'''},
    "EN-025": {"q": "Choose the best word for blank 25 in the passage.", "e": '''take time means "require time"; the subject of spend is usually a person (sb. spends time); save/waste do not fit "good things need time".'''},
    "EN-026": {"q": "Choose the best word for blank 26 in the passage.", "e": '''The whole text is about the class growing vegetables and sharing them together; work together echoes "the whole class shared it"; alone/quickly/silently do not fit.'''},
    "EN-027": {"e": '''From "she used to think the garden was boring" and her later interest in the seeds, we can infer that she had no interest in plants before; the text does not mention the garden being small, her grandmother not letting her play, or fear of insects.'''},
    "EN-028": {"e": '''The text quotes directly: "For Lily. Plant them and wait."'''},
    "EN-029": {"e": '''The grandmother uses "a seed grows where you cannot see it" to tell Lily to be patient; it does not literally mean seeds grow only at night or need no water.'''},
    "EN-030": {"e": '''The last sentence "whenever she felt impatient, she looked at the photo and remembered the seeds" shows she learned patience; B/C are not the main idea, and D is the opposite of the text.'''},
    "EN-031": {"e": '''The first paragraph explains: students bring books they no longer need and take home books that are new to them; it is not about selling books, listening to stories, or closing the library.'''},
    "EN-032": {"e": '''The text says "He was not sure if anyone would want it," showing he worried that no one would want his book; nothing else is mentioned.'''},
    "EN-033": {"e": '''The text says "Zhou Ming wrote answers in the margins"; B/C/D are not mentioned.'''},
    "EN-034": {"e": '''A year later the bird book came back to Zhou Ming with a note of thanks, showing that the exchange created a lasting connection. B refers to the boy who wrote the note, not Zhou Ming; A is not mentioned; D is the opposite of the text.'''},
    "EN-035": {"q": '''Which of the following is the best English translation of "我昨天太忙了，没来得及给你打电话。"?''', "e": '''so...that... introduces an adverbial clause of result, with so modifying the adjective busy; yesterday calls for the simple past; "have time to do sth." uses the infinitive. B should be too...to... or so...that..., not too...that...; C has the wrong tense; D should be have time to call.'''},
    "EN-036": {"q": '''Which of the following is the best English translation of "这本书花了我三天时间才读完。"?''', "e": '''It takes/took sb. some time to do sth. is a fixed pattern. The subject of spend should be a person (sb. spends time doing sth.), so A is wrong; after took, B needs the infinitive to finish; in D, I cannot take took directly to mean "spend time". C is correct in structure, tense, and finish reading.'''},
    "EN-037": {"q": '''Which is the best correction to the sentence "I am looking forward to hear from you soon."?''', "e": '''In look forward to, to is a preposition and is followed by a gerund: look forward to hearing from you. A (past tense), B (tense), and C (preposition) are all wrong. D is correct.'''},
    "EN-038": {"q": '''The sentence "Because he was ill, so he didn't come to school." misuses conjunctions. Which correction is correct and most concise?''', "e": '''because and so cannot be used together; keep because and drop so, or keep so and drop because. B drops so and is correct. A does not pair because with but; C needs a noun/noun phrase after because of, not a clause; D is unchanged.'''},
    "EN-039": {"q": '''Suppose you are Li Hua. Your British pen friend Peter wants to know about your school life. Write an 80–100 word email covering: (1) your favorite subject and why; (2) a club or activity you take part in; (3) how you have been feeling recently. Which writing plan is most appropriate?''', "o": ["Use a diary format beginning \"Dear Diary\"; write only about your favorite subject and do not respond to Peter.", "Use an argumentative essay format; discuss only \"whether English is important\" and omit the signature at the end.", "State the purpose of the reply at the beginning, cover the three points in order in the body, express hope for a reply at the end, and sign in letter format; use mainly the simple present and present perfect.", "Tell a childhood story entirely in the simple past; do not mention any club activity; end with \"Yours, Li Hua\"."], "e": '''The task is a reply to a pen friend, so it should follow the letter format: salutation, body, closing, and signature; the body must cover the three points; use the simple present for daily life and the present perfect for recent feelings. A is a diary, B is an argumentative essay, and D misses points and uses the wrong tense.'''},
    "EN-040": {"q": '''Write a 100–120 word essay titled "A Lesson I Learned This Year", describing one thing that happened to you this year and what you learned from it. Which writing plan is most appropriate?''', "o": ["First describe the cause, process, and result of the event, then write your feelings and the lesson learned; use mainly the simple past, and the simple present in the closing reflection.", "Write only the opinion \"learning is important\" and three reasons, without narrating a specific event.", "Use an expository essay to introduce the rules of the school sports meet; no personal feelings are needed.", "Put all ten years of experience from kindergarten to senior high into 100 words; no focus is needed."], "e": '''A narrative should focus on one specific event and develop as "cause—process—result—reflection"; use the simple past for narration and the simple present for the closing lesson. B lacks an event, C is an expository essay, and D is too broad with no focus.'''},
})

EN_BANK.update({
    # ---- Mathematics ----
    "MA-001": {
        "q": "Given sets A={x | x²-3x-4<0} and B={x | |x-1|<2}, A∩B = (  )",
        "o": ["(-1,3)", "(-1,4)", "(-2,4)", "(1,3)"],
        "e": "x²-3x-4<0 means (x-4)(x+1)<0, so -1<x<4; |x-1|<2 means -2<x-1<2, so -1<x<3. Their intersection is (-1,3).",
    },
    "MA-002": {
        "q": "The domain of f(x)=√(x-1)+1/(2-x) is (  )",
        "o": ["[1,2)", "(1,2)∪(2,+∞)", "[1,2)∪(2,+∞)", "(1,+∞)"],
        "e": "We need x-1≥0 and 2-x≠0, so x≥1 and x≠2, i.e. [1,2)∪(2,+∞).",
    },
    "MA-003": {
        "q": "Given sin α=3/5 and α∈(π/2,π), cos α = (  )",
        "o": ["4/5", "-3/4", "3/4", "-4/5"],
        "e": "α is in the second quadrant, so cos α<0; cos²α=1-sin²α=1-9/25=16/25, hence cos α=-4/5. D.",
    },
    "MA-004": {
        "q": "In an arithmetic sequence {a_n}, a₂=5 and a₅=11. The sum of the first 10 terms S₁₀ = (  )",
        "o": ["100", "110", "120", "130"],
        "e": "Common difference d=(a₅-a₂)/(5-2)=6/3=2, a₁=a₂-d=3; S₁₀=10a₁+10×9/2·d=30+90=120.",
    },
    "MA-005": {
        "q": "When x>0, the minimum value of f(x)=x+1/x is (  )",
        "o": ["1", "2", "2√2", "4"],
        "e": "For x>0, x+1/x≥2√(x·1/x)=2, with equality if and only if x=1.",
    },
    "MA-006": {
        "q": "Given vectors a=(1,2) and b=(m,-1), if a⊥b, then m = (  )",
        "o": ["-2", "-1/2", "1/2", "2"],
        "e": "a·b=1×m+2×(-1)=m-2; perpendicular means a·b=0, so m=2.",
    },
    "MA-007": {
        "q": "The center and radius of the circle x²+y²-4x+2y=0 are respectively (  )",
        "o": ["(2,-1), √5", "(-2,1), √5", "(2,-1), 5", "(-2,1), 5"],
        "e": "Completing the square gives (x-2)²+(y+1)²=4+1=5, so the center is (2,-1) and the radius is √5.",
    },
    "MA-008": {
        "q": "A bag contains 3 red balls and 2 white balls, identical except for color. Two balls are drawn at random without replacement. The probability that both are red is (  )",
        "o": ["1/5", "3/10", "2/5", "1/2"],
        "e": "Total ways C(5,2)=10; ways to choose two red balls C(3,2)=3; probability 3/10.",
    },
    "MA-009": {
        "q": "If a>b>0, which of the following inequalities must hold?",
        "o": ["ac>bc", "1/a>1/b", "a²>b²", "|a|<|b|"],
        "e": "In A, c may be negative or zero; in B, 1/a<1/b; in D, |a|>|b|; C follows from a>b>0, giving a²>b².",
    },
    "MA-010": {
        "q": "Given tan α=2, tan(α+π/4) = (  )",
        "o": ["3", "-3", "1/3", "-1/3"],
        "e": "tan(α+π/4)=(tan α+tan π/4)/(1-tan α·tan π/4)=(2+1)/(1-2)=-3.",
    },
    "MA-011": {
        "q": "A cube has edge length 2. The volume of its inscribed sphere is (  )",
        "o": ["π/6", "32π/3", "8π/3", "4π/3"],
        "e": "The inscribed sphere has radius r=edge/2=1, V=4/3·πr³=4π/3. D.",
    },
    "MA-012": {
        "q": "The equation of the line through (1,2) parallel to 2x-y+1=0 is (  )",
        "o": ["2x-y=0", "2x-y+4=0", "x+2y-5=0", "x-2y+3=0"],
        "e": "Parallel lines have the same slope; let 2x-y+C=0. Substituting (1,2) gives 2-2+C=0, so C=0; the line is 2x-y=0.",
    },
    "MA-013": {
        "q": "The variance of the data set 1, 2, 3, 4, 5 is (  )",
        "o": ["1", "4", "3", "2"],
        "e": "The mean is 3; using the textbook definition (divide by n), s²=[(1-3)²+(2-3)²+(3-3)²+(4-3)²+(5-3)²]/5=(4+1+0+1+4)/5=2. D.",
    },
    "MA-014": {
        "q": "The value of log₂8 + log₃(1/9) is (  )",
        "o": ["0", "1", "2", "5"],
        "e": "log₂8=3, log₃(1/9)=log₃(3⁻²)=-2, so the value is 3-2=1.",
    },
    "MA-015": {
        "q": "For f(x)=x³-3x²+1, the derivative at x=1 is f′(1) = (  )",
        "o": ["-3", "0", "3", "6"],
        "e": "f′(x)=3x²-6x, so f′(1)=3-6=-3.",
    },
    "MA-016": {
        "q": "The solution set of the inequality (x-1)/(x+2)≤0 is (  )",
        "o": ["(-2,1]", "[-2,1]", "(-2,1)", "(-∞,-2)∪(1,+∞)"],
        "e": "The inequality is equivalent to (x-1)(x+2)≤0 and x+2≠0. The roots are -2 and 1, and the quadratic opens upward, giving -2≤x≤1; excluding x=-2, where the denominator is zero, gives -2<x≤1, i.e. (-2,1]. A.",
    },
    "MA-017": {
        "q": "cos 15° = (  )",
        "o": ["(√6-√2)/4", "(√2-√6)/4", "(√6+√2)/2", "(√6+√2)/4"],
        "e": "cos 15°=cos(45°-30°)=cos45°cos30°+sin45°sin30°=(√2/2)(√3/2)+(√2/2)(1/2)=(√6+√2)/4. D. ((√6-√2)/4 is sin 15°.)",
    },
    "MA-018": {
        "q": "In a geometric sequence {a_n}, a₁=1 and common ratio q=2. The sum of the first 5 terms S₅ = (  )",
        "o": ["16", "31", "32", "63"],
        "e": "S₅=[a₁(1-q⁵)]/(1-q)=1×(1-2⁵)/(1-2)=31; alternatively 1+2+4+8+16=31. B.",
    },
    "MA-019": {
        "q": "Given x>0, y>0, and x+y=4, the maximum value of xy is (  )",
        "o": ["2", "8", "4", "16"],
        "e": "For x>0, y>0, x+y≥2√(xy), so 4≥2√(xy), √(xy)≤2, xy≤4; equality holds when x=y=2. The maximum is 4. C.",
    },
    "MA-020": {
        "q": "Given vectors a=(1,1) and b=(1,-1), |a+b| = (  )",
        "o": ["2", "√2", "0", "2√2"],
        "e": "a+b=(1+1,1-1)=(2,0), so |a+b|=√(2²+0²)=2. A.",
    },
    "MA-021": {
        "q": "The focus of the parabola y²=8x is (  )",
        "o": ["(0,2)", "(4,0)", "(0,4)", "(2,0)"],
        "e": "The standard form is y²=2px (p>0); 2p=8 gives p=4, and the focus is (p/2,0), i.e. (2,0). D.",
    },
    "MA-022": {
        "q": "In the expansion of (x+1)⁵, the coefficient of x³ is (  )",
        "o": ["5", "10", "15", "20"],
        "e": "The general term is C(5,k)x^(5-k)·1^k (k=0,1,…,5); setting 5-k=3 gives k=2, so the coefficient of x³ is C(5,2)=10. B.",
    },
    "MA-023": {
        "q": "The domain of f(x)=log₂(x²-2x-3) is (  )",
        "o": ["(-1,3)", "[-1,3]", "(-∞,-1)∪(3,+∞)", "(-∞,-3)∪(1,+∞)"],
        "e": "The argument must be positive: x²-2x-3>0, i.e. (x-3)(x+1)>0, giving x<-1 or x>3. The domain is (-∞,-1)∪(3,+∞). C. (At the endpoints the argument is 0 and cannot be used.)",
    },
    "MA-024": {
        "q": "Two fair dice are rolled. The probability that their sum is 7 is (  )",
        "o": ["1/12", "5/36", "7/36", "1/6"],
        "e": "There are 6×6=36 equally likely outcomes. Sums of 7 are (1,6), (2,5), (3,4), (4,3), (5,2), (6,1): 6 outcomes, so the probability is 6/36=1/6. D.",
    },
    "MA-025": {
        "q": "The range of f(x)=2^x on the interval [0,2] is (  )",
        "o": ["[1,4]", "[0,4]", "(1,4)", "[1,2]"],
        "e": "y=2^x is increasing on R; for 0≤x≤2, 2⁰≤2^x≤2², i.e. 1≤2^x≤4, so the range is [1,4]. A.",
    },
    "MA-026": {
        "q": "The solution set of x²-5x+6≤0 is (  )",
        "o": ["(-∞,2]∪[3,+∞)", "(2,3)", "[2,3]", "(-∞,2)∪(3,+∞)"],
        "e": "Factoring gives (x-2)(x-3)≤0. The quadratic opens upward, so the solution lies between the roots: 2≤x≤3, i.e. [2,3]. C.",
    },
    "MA-027": {
        "q": "In an arithmetic sequence {a_n}, a₁=1 and a₃+a₅=14. The common difference d and the sum of the first 10 terms S₁₀ are respectively (  )",
        "o": ["d=2, S₁₀=190", "d=2, S₁₀=100", "d=1, S₁₀=55", "d=2, S₁₀=90"],
        "e": "a₃=1+2d, a₅=1+4d; a₃+a₅=14 gives 2+6d=14, so d=2. Then a₁₀=1+9×2=19, S₁₀=10×(1+19)/2=100. B.",
    },
    "MA-028": {
        "q": "In △ABC, A=60°, a=√3, b=1. Side c and angle B are respectively (  )",
        "o": ["c=2, B=150°", "c=1, B=30°", "c=2, B=30°", "c=2, B=60°"],
        "e": "By the law of cosines, a²=b²+c²-2bc·cos A, so 3=1+c²-2·1·c·(1/2), i.e. c²-c-2=0, (c-2)(c+1)=0, hence c=2 (c=-1 discarded). By the law of sines, sin B=b·sin A/a=1×(√3/2)/√3=1/2, so B=30° or 150°; since b<a, B<A=60°, so B=30°. C. (Or use cos B=(a²+c²-b²)/(2ac)=(3+4-1)/(2·√3·2)=√3/2.)",
    },
    "MA-029": {
        "q": "Given f(x)=2sin(2x+π/6), its least positive period, maximum value, and f(π/6) are respectively (  )",
        "o": ["π; 2; 1", "π; 2; 2", "2π; 2; 2", "π; 1; 2"],
        "e": "T=2π/2=π; the maximum of sine is 1, so the maximum of f(x) is 2; f(π/6)=2sin(2×π/6+π/6)=2sin(π/3+π/6)=2sin(π/2)=2. B.",
    },
    "MA-030": {
        "q": "The line y=x+1 intersects the circle x²+y²=5 at points A and B. The chord length |AB| = (  )",
        "o": ["3√2", "2√5", "4", "2√2"],
        "e": "Substituting gives x²+(x+1)²=5, i.e. 2x²+2x-4=0, x²+x-2=0, so x=1 or x=-2; the intersection points are (1,2) and (-2,-1), so |AB|=√[(1+2)²+(2+1)²]=√18=3√2. Alternatively, the distance from the center to x-y+1=0 is d=1/√2, and the chord length is 2√(5-d²)=2√(5-1/2)=3√2. A.",
    },
    "MA-031": {
        "q": "A box contains 2 red balls and 3 white balls, identical except for color. Two balls are drawn at random without replacement. The probability of drawing exactly one red ball and one white ball is (  )",
        "o": ["1/10", "3/10", "2/5", "3/5"],
        "e": "Total ways to draw 2 from 5: C(5,2)=10; ways to draw one red and one white: C(2,1)C(3,1)=2×3=6; probability 6/10=3/5. D.",
    },
    "MA-032": {
        "q": "Cube ABCD-A₁B₁C₁D₁ has edge length 2. The volume of the triangular pyramid A₁-ABD is (  )",
        "o": ["2", "4/3", "8/3", "8"],
        "e": "Take △ABD as the base: AB=AD=2 and AB⊥AD, so its area S=1/2×2×2=2. The distance from A₁ to the plane ABD equals AA₁=2 (AA₁⊥ plane ABCD). Thus V=1/3×S×h=1/3×2×2=4/3. B.",
    },
    "MA-033": {
        "q": "Given f(x)=x³-3x+1, which statement is correct?",
        "o": ["Increasing on (-∞,-1) and (1,+∞); decreasing on (-1,1); local maximum -1, local minimum 3", "Increasing on (-1,1); decreasing on (-∞,-1) and (1,+∞); local maximum 3, local minimum -1", "Increasing on (-∞,-1) and (1,+∞); decreasing on (-1,1); local maximum 3, local minimum -1", "Increasing on (-∞,-1) and (1,+∞); decreasing on (-1,1); local maximum 3, local minimum 1"],
        "e": '''f′(x)=3x²-3=3(x-1)(x+1). For x<-1 or x>1, f′(x)>0; for -1<x<1, f′(x)<0. So the increasing intervals are (-∞,-1) and (1,+∞), and the decreasing interval is (-1,1). Also f(-1)=-1+3+1=3 is a local maximum and f(1)=1-3+1=-1 is a local minimum. C. (The two increasing intervals are listed separately, not as a union; f′(x)=0 at x=±1 does not affect monotonicity.)''',
    },
    "MA-034": {
        "q": "Given x>0, y>0, and x+y=1, the minimum value of 1/x+4/y and the values of x, y at which it is attained are respectively (  )",
        "o": ["minimum 8, x=y=1/2", "minimum 9, x=2/3, y=1/3", "minimum 10, x=y=1/2", "minimum 9, x=1/3, y=2/3"],
        "e": "Since x+y=1, 1/x+4/y=(x+y)(1/x+4/y)=1+4+y/x+4x/y=5+(y/x+4x/y)≥5+2√(y/x·4x/y)=5+4=9. Equality holds when y/x=4x/y, i.e. y=2x (x,y>0); with x+y=1, this gives x=1/3, y=2/3. The minimum is 9. D. (Cauchy–Schwarz also gives (x+y)(1/x+4/y)≥(1+2)²=9.)",
    },
    "MA-035": {
        "q": "The ellipse x²/4+y²/3=1 has left and right foci F₁ and F₂. Point P lies on the ellipse and |PF₁|=2. |PF₂| and the area of △PF₁F₂ are respectively (  )",
        "o": ["|PF₂|=2, area √3", "|PF₂|=2, area 2", "|PF₂|=2, area 2√3", "|PF₂|=4, area √3"],
        "e": "a²=4, a=2; b²=3, c²=a²-b²=1, c=1, so F₁F₂=2c=2. By the definition of an ellipse, |PF₁|+|PF₂|=2a=4, so |PF₂|=2. Thus △PF₁F₂ has all three sides equal to 2—an equilateral triangle of side 2—with area (√3/4)×2²=√3. A. (|PF₁|=2 lies in [a-c,a+c]=[1,3], so P exists, e.g. (0,±√3).)",
    },
})

EN_BANK.update({
    # ---- Physics ----
    "PH-001": {
        "q": "A car starts from rest and accelerates uniformly at 2 m/s² for 4 s. Its speed is (  )",
        "o": ["2 m/s", "4 m/s", "8 m/s", "16 m/s"],
        "e": "v=v₀+at=0+2×4=8 m/s. Displacement s=1/2at²=16 m.",
    },
    "PH-002": {
        "q": "An object falls freely from rest from a height of 20 m (g=10 m/s²). The time it takes to reach the ground is (  )",
        "o": ["2 s", "1 s", "3 s", "4 s"],
        "e": "h=1/2gt², 20=1/2×10×t², t²=4, t=2 s; landing speed v=gt=20 m/s. A.",
    },
    "PH-003": {
        "q": "A 2 kg object on a horizontal surface is pulled by a 6 N horizontal force; friction is 2 N. Its acceleration is (  )",
        "o": ["1 m/s²", "2 m/s²", "3 m/s²", "4 m/s²"],
        "e": "Net force Fnet=6-2=4 N; a=Fnet/m=4/2=2 m/s².",
    },
    "PH-004": {
        "q": "A 10 kg box is lifted uniformly to a height of 2 m (g=10 m/s²). The work done by the person on the box is (  )",
        "o": ["20 J", "100 J", "2000 J", "200 J"],
        "e": "Lifted uniformly, the force F=mg=100 N is in the direction of displacement; W=Fh=100×2=200 J. D.",
    },
    "PH-005": {
        "q": "A 20 kg object is lifted uniformly 5 m in 10 s (g=10 m/s²). The average power of the pulling force is (  )",
        "o": ["10 W", "50 W", "1000 W", "100 W"],
        "e": "W=mgh=20×10×5=1000 J; P=W/t=1000/10=100 W. D.",
    },
    "PH-006": {
        "q": "A 2 kg object moves at 4 m/s. Its kinetic energy is (  )",
        "o": ["4 J", "8 J", "16 J", "32 J"],
        "e": "Eₖ=1/2mv²=1/2×2×4²=16 J.",
    },
    "PH-007": {
        "q": "A 3 kg object moves at 4 m/s. The magnitude of its momentum is (  )",
        "o": ["3 kg·m/s", "7 kg·m/s", "24 kg·m/s", "12 kg·m/s"],
        "e": "p=mv=3×4=12 kg·m/s. D.",
    },
    "PH-008": {
        "q": "The voltage across a conductor is 6 V and its resistance is 3 Ω. The current through it is (  )",
        "o": ["2 A", "1 A", "0.5 A", "18 A"],
        "e": "I=U/R=6/3=2 A. A.",
    },
    "PH-009": {
        "q": "Two resistors of 4 Ω and 6 Ω are connected in series. The total resistance is (  )",
        "o": ["10 Ω", "4 Ω", "2 Ω", "24 Ω"],
        "e": "In series, R=R₁+R₂=4+6=10 Ω. A.",
    },
    "PH-010": {
        "q": "An electric kettle marked \"220 V 1100 W\" works normally. The current through it is (  )",
        "o": ["0.2 A", "2 A", "5 A", "20 A"],
        "e": "P=UI, I=P/U=1100/220=5 A; its resistance R=U/I=44 Ω.",
    },
    "PH-011": {
        "q": "A wave has frequency 2 Hz and wave speed 4 m/s. Its wavelength is (  )",
        "o": ["0.5 m", "2 m", "4 m", "8 m"],
        "e": "v=λf, λ=v/f=4/2=2 m.",
    },
    "PH-012": {
        "q": "A convex lens has focal length 10 cm. An object is placed 20 cm from the lens on the principal axis. The image distance from the lens is (  )",
        "o": ["10 cm", "20 cm", "30 cm", "40 cm"],
        "e": "u=20 cm=2f; by the rules of convex lens imaging, v=2f=20 cm, forming an inverted, same-size real image; or use 1/f=1/u+1/v.",
    },
    "PH-013": {
        "q": "A person shouts toward a cliff and hears the echo after 2 s (speed of sound 340 m/s). The distance from the person to the cliff is (  )",
        "o": ["170 m", "340 m", "680 m", "1360 m"],
        "e": "Sound travels there and back: s=vt=340×2=680 m; the distance is half: 680/2=340 m.",
    },
    "PH-014": {
        "q": "2 kg of water is heated from 20 ℃ to 70 ℃. The specific heat capacity of water is c=4.2×10³ J/(kg·℃). The heat absorbed is (  )",
        "o": ["4.2×10⁴ J", "2.1×10⁵ J", "4.2×10⁵ J", "8.4×10⁵ J"],
        "e": "Q=cmΔt=4.2×10³×2×(70-20)=4.2×10³×2×50=4.2×10⁵ J.",
    },
    "PH-015": {
        "q": "A person weighing 600 N stands with both feet; the total contact area with the ground is 0.04 m². The pressure on the ground is (  )",
        "o": ["1.5×10⁴ Pa", "1.5×10³ Pa", "2.4×10⁴ Pa", "6×10⁴ Pa"],
        "e": "p=F/S=600/0.04=15000 Pa=1.5×10⁴ Pa. A.",
    },
    "PH-016": {
        "q": "Which of the following speed unit conversions is correct?",
        "o": ["1 m/s=3.6 km/h", "1 m/s=0.36 km/h", "1 m/s=36 km/h", "1 m/s=3.6 km/s"],
        "e": "1 m/s=1×3600 m/h=3600 m/h=3.6 km/h; or check with 1 km/h=1/3.6 m/s. B and C have misplaced decimals; D uses km/s (1 m/s=0.001 km/s). A.",
    },
    "PH-017": {
        "q": "An object falls freely from rest from 45 m (g=10 m/s²). Its falling time and landing speed are respectively (  )",
        "o": ["3 s, 15 m/s", "3 s, 45 m/s", "4.5 s, 45 m/s", "3 s, 30 m/s"],
        "e": "From h=1/2gt², t=√(2h/g)=√(2×45/10)=3 s; landing speed v=gt=10×3=30 m/s (or v²=2gh). 15 m/s is the average speed v̄=h/t=45/3, not the landing speed; t=4.5 s comes from misusing t=h/g. D.",
    },
    "PH-018": {
        "q": "A 5 kg object moves uniformly in a straight line on a horizontal surface under a 15 N horizontal pull (g=10 m/s²). The kinetic friction f and coefficient of kinetic friction μ are respectively (  )",
        "o": ["f=15 N, μ=0.15", "f=15 N, μ=0.3", "f=50 N, μ=0.3", "f=15 N, μ=3"],
        "e": "Uniform motion means the horizontal forces balance: f=F=15 N; vertically N=mg=5×10=50 N, μ=f/N=15/50=0.3 (μ has no unit). A uses μ=0.15; C mistakes the normal force 50 N for friction; D uses mass 5 kg instead of normal force 50 N, giving μ=3. B.",
    },
    "PH-019": {
        "q": "A metal block has mass 54 g. A graduated cylinder contains 40 mL of water; after the block is fully immersed, the level rises to 60 mL. The volume and density of the block are respectively (  )",
        "o": ["60 cm³, 0.9 g/cm³", "20 cm³, 1.35 g/cm³", "40 cm³, 1.35 g/cm³", "20 cm³, 2.7 g/cm³"],
        "e": "1 mL=1 cm³; fully immersed, V=60−40=20 mL=20 cm³; ρ=m/V=54/20=2.7 g/cm³=2.7×10³ kg/m³ (close to aluminum). A uses the total volume 60 cm³; B and C get 1.35 g/cm³ from 54/40 (C also uses 40 cm³ as the block's volume). D.",
    },
    "PH-020": {
        "q": "A resistor of 10 Ω carries a current of 0.3 A. The voltage across it is (  )",
        "o": ["3 V", "0.03 V", "30 V", "0.3 V"],
        "e": "By Ohm's law, U=IR=0.3×10=3 V. B uses 0.3/10; C misplaces the decimal; D forgets to multiply by 10 Ω. A.",
    },
    "PH-021": {
        "q": "A 1000 W electric heater works normally for 2 h. The electrical energy consumed is (  )",
        "o": ["0.5 kW·h, 1.8×10⁶ J", "2 kW·h, 7.2×10⁶ J", "2 kW·h, 2×10³ J", "7.2 kW·h, 2.592×10⁷ J"],
        "e": "P=1000 W=1 kW, W=Pt=1 kW×2 h=2 kW·h; 1 kW·h=3.6×10⁶ J, so W=2×3.6×10⁶ J=7.2×10⁶ J. C fails to convert kW·h to J; A takes 0.5 h; D miscalculates kW·h. B.",
    },
    "PH-022": {
        "q": "A wave has frequency 5 Hz and wavelength 0.4 m. Its wave speed is (  )",
        "o": ["12.5 m/s", "0.08 m/s", "5.4 m/s", "2 m/s"],
        "e": "v=λf=0.4×5=2 m/s. A misuses v=f/λ; B misuses v=λ/f; C adds wavelength and frequency. D.",
    },
    "PH-023": {
        "q": "A person stands 2 m in front of a plane mirror. The distance from the image to the mirror and the distance between the person and the image are respectively (  )",
        "o": ["1 m, 2 m", "2 m, 2 m", "2 m, 4 m", "4 m, 4 m"],
        "e": "A plane mirror forms an upright, same-size virtual image, and image and object are equidistant from the mirror, so the image is 2 m from the mirror; the person-to-image distance is 2 m+2 m=4 m. A halves the image distance, B omits the object distance, D takes 4 m as the image distance. C.",
    },
    "PH-024": {
        "q": "A car starts from rest and accelerates uniformly, reaching 20 m/s after 5 s. Its acceleration and displacement in these 5 s are respectively (  )",
        "o": ["4 m/s², 50 m", "4 m/s², 100 m", "4 m/s², 25 m", "2 m/s², 50 m"],
        "e": "a=(v−v₀)/t=(20−0)/5=4 m/s²; s=v₀t+1/2at²=1/2×4×5²=50 m (or s=(v₀+v)/2×t=(0+20)/2×5=50 m, or the area under the v-t graph). B wrongly uses s=vt=100 m; C divides the average-velocity result by 2 again; D gets a=2 m/s². A.",
    },
    "PH-025": {
        "q": "A 4 kg object is on a horizontal ground with coefficient of kinetic friction μ=0.2. A horizontal pull of 20 N is applied (g=10 m/s²). The kinetic friction and acceleration are respectively (  )",
        "o": ["8 N, 5 m/s²", "8 N, 2 m/s²", "8 N, 3 m/s²", "0.8 N, 4.8 m/s²"],
        "e": "Vertically balanced, normal force N=mg=4×10=40 N, kinetic friction f=μN=0.2×40=8 N; F=20 N>f, so the object moves, net horizontal force Fnet=20−8=12 N, a=Fnet/m=12/4=3 m/s². A forgets to subtract friction (20/4=5); B takes friction 8 N as the net force; D uses mass 4 kg as normal force, f=0.2×4=0.8 N. C.",
    },
    "PH-026": {
        "q": "A 2 kg object falls freely from rest from 5 m (g=10 m/s², no air resistance). Its landing speed and falling time are respectively (  )",
        "o": ["5 m/s, 1 s", "10 m/s, 1 s", "10 m/s, 2 s", "50 m/s, 1 s"],
        "e": "By conservation of mechanical energy, mgh=1/2mv² gives v=√(2gh)=√(2×10×5)=10 m/s (m cancels, independent of mass); from h=1/2gt², t=√(2h/g)=√(2×5/10)=1 s. Check: mgh=2×10×5=100 J, landing KE 1/2mv²=1/2×2×10²=100 J. A takes average speed 5 m/s as landing speed; C doubles the time; D misuses v=gh. B.",
    },
    "PH-027": {
        "q": "Resistors R₁=6 Ω and R₂=12 Ω are connected in parallel across a 12 V source (internal resistance ignored). The total resistance, main current, and currents I₁ and I₂ through R₁ and R₂ are respectively (  )",
        "o": ["4 Ω, 3 A, 1.5 A, 1.5 A", "4 Ω, 3 A, 1 A, 2 A", "18 Ω, 0.67 A, 0.67 A, 0.67 A", "4 Ω, 3 A, 2 A, 1 A"],
        "e": "1/R=1/R₁+1/R₂=1/6+1/12=3/12=1/4, R=4 Ω; I=U/R=12/4=3 A; each parallel branch has 12 V, I₁=U/R₁=12/6=2 A, I₂=U/R₂=12/12=1 A. Check: I₁+I₂=2 A+1 A=3 A. A splits current equally; B swaps the branch currents (the smaller resistor should carry more); C treats them as series. D.",
    },
    "PH-028": {
        "q": "An electric kettle marked \"220 V 880 W\" works normally (ignore temperature effects on resistance). The current through it and its resistance are respectively (  )",
        "o": ["4 A, 55 Ω", "4 A, 220 Ω", "0.25 A, 880 Ω", "4 A, 880 Ω"],
        "e": "P=UI, I=P/U=880/220=4 A; the kettle can be treated as a pure resistive appliance, R=U/I=220/4=55 Ω (or R=U²/P=220²/880=55 Ω). Check: P=UI=220×4=880 W. B misuses R=P/I; C inverts I=U/P; D takes the power value as resistance. A.",
    },
    "PH-029": {
        "q": "A convex lens has focal length 10 cm. An object is 15 cm from the lens on the principal axis. The image distance, magnification (image height / object height), and nature of the image are respectively (  )",
        "o": ["v=15 cm, magnification 1, inverted, same-size real image", "v=30 cm, magnification 0.5, inverted, diminished real image", "v=30 cm, magnification 2, inverted, magnified real image", "v=−30 cm, magnification 2, upright, magnified virtual image"],
        "e": "From 1/f=1/u+1/v, 1/10=1/15+1/v, 1/v=1/10−1/15=1/30, v=30 cm (or v=uf/(u−f)=15×10/(15−10)=30 cm); magnification m=v/u=30/15=2. u=15 cm lies between f and 2f, giving an inverted, magnified real image; v=30 cm>2f agrees. B gives u/v=0.5; D uses the wrong sign formula; A's v=15 cm does not satisfy the lens equation. C.",
    },
    "PH-030": {
        "q": "An object of volume 100 cm³ is fully immersed in water (ρ=1.0×10³ kg/m³, g=10 m/s²). If it weighs 0.8 N, the buoyant force on it and its motion after release are respectively (  )",
        "o": ["0.8 N, suspended", "1 N, floats upward and finally floats", "1 N, sinks", "1 N, suspended"],
        "e": "V=100 cm³=100×10⁻⁶ m³=1×10⁻⁴ m³; fully immersed, Vdisp=V=1×10⁻⁴ m³, Fbuoy=ρwater·g·Vdisp=1.0×10³×10×1×10⁻⁴=1 N upward. Fbuoy=1 N>G=0.8 N, net force 0.2 N upward, so after release it rises; as it emerges, Vdisp and buoyancy decrease, and it finally floats with Fbuoy′=G=0.8 N (80 cm³ submerged). Also ρobject=G/(gV)=0.8/(10×1×10⁻⁴)=0.8×10³ kg/m³<ρwater, confirming it rises. A confuses gravity with buoyancy; C and D ignore Fbuoy>G. B.",
    },
})

EN_BANK.update({
    # ---- Natural Science ----
    "NS-001": {
        "q": "Which of the following changes is a chemical change?",
        "o": ["Melting of ice and snow", "Rusting of iron nails", "Boiling of water", "Dissolving of sugar"],
        "e": "Rusting iron forms a new substance (rust), a chemical change; melting ice, boiling water, and dissolving sugar are only changes of state or dissolution, without new substances—physical changes.",
    },
    "NS-002": {
        "q": "The main raw materials for photosynthesis in green plants are (  )",
        "o": ["Oxygen and water", "Organic matter and oxygen", "Carbon dioxide and oxygen", "Carbon dioxide and water"],
        "e": "Photosynthesis uses light energy in chloroplasts to convert carbon dioxide and water into organic matter and release oxygen; the raw materials are CO₂ and H₂O; oxygen and organic matter are products, not raw materials.",
    },
    "NS-003": {
        "q": "The structure that controls substances entering and leaving the cell is (  )",
        "o": ["Cell wall", "Cell membrane", "Cell nucleus", "Vacuole"],
        "e": "The cell membrane controls the movement of substances in and out, letting useful substances in and wastes out; the nucleus is the repository of genetic information; the cell wall supports and protects.",
    },
    "NS-004": {
        "q": "Water vapor rises, cools, and turns into tiny water droplets. This process is (  )",
        "o": ["Evaporation", "Sublimation", "Precipitation", "Condensation"],
        "e": "Water vapor cooling into liquid droplets is condensation (liquefaction); evaporation is liquid to gas; precipitation is water droplets/ice crystals falling from clouds; sublimation is solid directly to gas.",
    },
    "NS-005": {
        "q": "Which of the following common substances has a pH less than 7?",
        "o": ["Soapy water", "Limewater", "Lemon juice", "Salt water"],
        "e": "pH<7 is acidic; lemon juice contains citric acid and is acidic; soapy water and limewater are alkaline (pH>7); salt water is nearly neutral (pH≈7).",
    },
    "NS-006": {
        "q": "Which of the following metals reacts most vigorously with dilute hydrochloric acid?",
        "o": ["Magnesium", "Iron", "Copper", "Silver"],
        "e": "In the metal activity series, both magnesium and iron are before hydrogen, and magnesium is more active than iron, so magnesium reacts most vigorously; copper and silver are after hydrogen and do not react with dilute hydrochloric acid.",
    },
    "NS-007": {
        "q": "Around the first day of the lunar month, the Moon lies between the Sun and the Earth. The lunar phase we see is (  )",
        "o": ["New moon", "Full moon", "First quarter", "Last quarter"],
        "e": "When the Moon is between the Sun and the Earth, its illuminated half faces away from the Earth, so we see a new moon (almost invisible); when the Earth is between the Sun and the Moon, it is a full moon.",
    },
    "NS-008": {
        "q": "On the summer solstice in the Northern Hemisphere (around June 21), the Sun is directly overhead at (  )",
        "o": ["The equator", "The Arctic Circle", "The Tropic of Capricorn", "The Tropic of Cancer"],
        "e": "On the summer solstice, the Sun is directly overhead at the Tropic of Cancer (near 23.5°N); days are long and nights short in the Northern Hemisphere, and noon solar elevation reaches its yearly maximum at and north of the Tropic of Cancer. On the winter solstice it is over the Tropic of Capricorn; on the equinoxes over the equator.",
    },
    "NS-009": {
        "q": "Which statement about genetic material is correct?",
        "o": ["The cytoplasm is the repository of genetic information", "Chromosomes are composed of protein and DNA", "All organisms use RNA as their genetic material", "The number of genes must equal the number of chromosomes"],
        "e": "Chromosomes are mainly in the nucleus and composed of DNA and protein; the nucleus is the repository of genetic information; most organisms use DNA as their genetic material; a chromosome carries many genes, so gene number does not equal chromosome number.",
    },
    "NS-010": {
        "q": "In the food chain \"grass → rabbit → eagle\", considering only this chain, which has the least energy?",
        "o": ["Grass", "Rabbit", "Eagle", "All three have the same"],
        "e": "Energy decreases at each trophic level (transfer efficiency between adjacent levels is generally about 10%–20%); higher trophic levels have less energy; the eagle is at the highest trophic level and has the least energy.",
    },
    "NS-011": {
        "q": "Which of the following chemical formulas is written correctly?",
        "o": ["Water H₂O", "Carbon dioxide CO", "Oxygen O₃", "Sodium chloride NaCl₂"],
        "e": "Water is H₂O; carbon dioxide is CO₂; oxygen is O₂; sodium chloride is NaCl. B/C/D are wrong.",
    },
    "NS-012": {
        "q": "Which of the following describes a chemical property of a substance?",
        "o": ["Copper is a purplish-red solid", "Water boils at 100 ℃ under standard atmospheric pressure", "Iron rusts easily in moist air", "Alcohol evaporates easily"],
        "e": "Color, boiling point (100 ℃ for water at standard pressure), and volatility can be observed without a chemical change—physical properties; iron rusting involves a chemical change, so \"rusts easily\" is a chemical property.",
    },
    "NS-013": {
        "q": "In gas exchange in the human alveoli, oxygen entering the blood and carbon dioxide entering the alveoli mainly rely on (  )",
        "o": ["Respiratory movement", "Gas diffusion", "Blood circulation", "Digestion"],
        "e": "The oxygen concentration (partial pressure) in the alveoli is higher than in the blood, and carbon dioxide is lower, so gases exchange by diffusion; respiratory movement handles gas exchange between the lungs and outside air; blood circulation transports gases.",
    },
    "NS-014": {
        "q": "Among the Earth's internal layers, the outermost and thinnest layer is (  )",
        "o": ["Crust", "Mantle", "Outer core", "Inner core"],
        "e": "From outside to inside, the Earth's internal layers are crust, mantle, outer core, and inner core; the crust is the thinnest, averaging about 17 km; the mantle is the thickest.",
    },
    "NS-015": {
        "q": "In a chemical reaction, what always remains unchanged?",
        "o": ["Types of molecules", "Number of molecules", "Types and numbers of atoms", "Types of substances"],
        "e": "In a chemical reaction, molecules split into atoms, which recombine into new molecules; the types, numbers, and masses of atoms (and types of elements) do not change; molecular types and substance types definitely change, while the number of molecules may change.",
    },
    "NS-016": {
        "q": "The chemical formulas of carbon dioxide and oxygen are respectively (  )",
        "o": ["CO₂, O₂", "CO, O₂", "CO₂, O₃", "CO, O₃"],
        "e": "Carbon dioxide consists of carbon and oxygen; one CO₂ molecule has one carbon atom and two oxygen atoms, so CO₂; oxygen is a diatomic molecule, O₂. CO is carbon monoxide, O₃ is ozone; B, C, D are wrong.",
    },
    "NS-017": {
        "q": "Photosynthesis takes place mainly in the (  ) of mesophyll cells and releases (  ).",
        "o": ["Mitochondria; carbon dioxide", "Chloroplasts; oxygen", "Chloroplasts; carbon dioxide", "Nucleus; oxygen"],
        "e": "Chloroplasts are mainly found in mesophyll cells, contain chlorophyll, absorb light energy, and are the site of photosynthesis; photosynthesis takes in CO₂ and releases O₂. Mitochondria are the main site of respiration; the nucleus stores genetic information.",
    },
    "NS-018": {
        "q": "At room temperature, a solution with pH=3 is (  ), and a solution with pH=9 is (  ).",
        "o": ["acidic; acidic", "alkaline; alkaline", "neutral; alkaline", "acidic; alkaline"],
        "e": "At room temperature, pH<7 is acidic, pH=7 neutral, pH>7 alkaline. So pH=3 is acidic and pH=9 is alkaline. At the same temperature, lower pH means stronger acidity and higher pH means stronger alkalinity.",
    },
    "NS-019": {
        "q": "Water vapor cools and condenses into tiny droplets that gather high in the sky to form (  ); when droplets or ice crystals in clouds grow and fall to the ground as rain or snow, the process is called (  ).",
        "o": ["fog; precipitation", "cloud; evaporation", "cloud; precipitation", "fog; runoff"],
        "e": "Water vapor rises, cools, and condenses into tiny droplets or ice crystals that gather high in the sky to form clouds; when droplets/ice crystals grow too heavy for the air to hold, they fall as rain or snow—precipitation (\"rain\" is only one form). Fog is tiny droplets condensed near the ground; evaporation is liquid water becoming vapor; runoff is water flowing over or under the ground.",
    },
    "NS-020": {
        "q": "The blood cells responsible for transporting oxygen are (  ); too few of them can cause (  ).",
        "o": ["white blood cells; inflammation", "red blood cells; anemia", "platelets; anemia", "red blood cells; inflammation"],
        "e": "Red blood cells contain hemoglobin and transport oxygen; too few red blood cells or too little hemoglobin causes anemia. White blood cells mainly engulf pathogens and increase in inflammation; platelets are involved in stopping bleeding and clotting.",
    },
    "NS-021": {
        "q": "The Moon does not emit light itself; the moonlight we see is sunlight (  ) by it. The lunar phase around the 15th day of the lunar month is (  ).",
        "o": ["reflected; new moon", "refracted; new moon", "refracted; full moon", "reflected; full moon"],
        "e": "The Moon does not emit light but reflects sunlight; around the 15th (full moon), the Earth lies between the Sun and the Moon, and the Moon's illuminated side faces the Earth, forming a full moon. Around the 1st (new moon), the Moon lies between the Sun and the Earth.",
    },
    "NS-022": {
        "q": "Hydrogen burns in oxygen to form water: 2H₂ + O₂ —ignite→ 2H₂O. If 4 g of hydrogen burns completely, which result is correct?",
        "o": ["Needs 32 g of oxygen, produces 36 g of water", "Needs 16 g of oxygen, produces 18 g of water", "Needs 32 g of oxygen, produces 18 g of water", "Needs 8 g of oxygen, produces 36 g of water"],
        "e": "From 2H₂ + O₂ —ignite→ 2H₂O, the mass ratio H₂:O₂:H₂O = (2×2):32:(2×18) = 4:32:36 = 1:8:9. 4 g H₂ needs O₂ 4×8=32 g and produces H₂O 4×9=36 g; check 4 g+32 g=36 g, consistent with conservation of mass. Alternatively, 4 g H₂ is 2 mol, needing 1 mol O₂ (32 g) and producing 2 mol H₂O (36 g).",
    },
    "NS-023": {
        "q": "In an ecosystem, green plants are (  ), while most bacteria and fungi are (  ).",
        "o": ["producers; consumers", "producers; decomposers", "consumers; decomposers", "decomposers; producers"],
        "e": "Green plants make organic matter by photosynthesis and are producers; bacteria and fungi break down plant and animal remains into inorganic matter and are decomposers; animals are generally consumers.",
    },
    "NS-024": {
        "q": "Consider the changes: (1) iron rusting; (2) ice and snow melting; (3) food spoiling; (4) alcohol evaporating. Which pair consists of two chemical changes?",
        "o": ["(1)(2)", "(1)(4)", "(1)(3)", "(2)(4)"],
        "e": "The essential feature of a chemical change is the formation of new substances. Iron rusting forms rust and food spoiling forms new substances, so (1)(3) are chemical changes; melting ice is only ice becoming water and alcohol evaporation is only liquid to gas, both without new substances, so (2)(4) are physical changes. Thus (1)(3).",
    },
    "NS-025": {
        "q": "Which statement about the word equation, site, raw materials, and products of photosynthesis in green plants is correct?",
        "o": ["Carbon dioxide + water —light energy→ organic matter (stored energy) + oxygen (site: mitochondria)", "Organic matter + oxygen —light energy→ carbon dioxide + water (site: chloroplast)", "Carbon dioxide + oxygen —light energy→ organic matter (stored energy) + water (site: chloroplast)", "Carbon dioxide + water —light energy→ organic matter (stored energy) + oxygen (site: chloroplast)"],
        "e": "Photosynthesis is the process in which green plants, in light and in chloroplasts, synthesize organic matter (mainly starch, storing energy) from CO₂ and H₂O and release O₂, converting light energy into chemical energy stored in organic matter. Word equation: carbon dioxide + water —light energy→ organic matter (stored energy) + oxygen; site: chloroplast; condition: light energy; raw materials: carbon dioxide and water; products: organic matter and oxygen. A wrongly names mitochondria; B reverses reactants and products and has the wrong condition; C has wrong raw materials and products.",
    },
    "NS-026": {
        "q": "Which correspondence between water-cycle processes is correct?",
        "o": ["Evaporation—surface water (oceans, lakes, etc.) absorbs heat and becomes water vapor entering the atmosphere", "Condensation—droplets or ice crystals in clouds grow and fall to the ground as rain or snow", "Precipitation—water reaching the ground flows back to rivers, lakes, and seas over or under the ground", "Runoff—water vapor rises, cools, and condenses into tiny droplets or ice crystals"],
        "e": "Evaporation is surface water (oceans, lakes, etc.) absorbing heat and becoming water vapor entering the atmosphere; condensation is water vapor rising, cooling, and condensing into droplets or ice crystals to form clouds; precipitation is droplets or ice crystals in clouds growing and falling as rain or snow; runoff is water reaching the ground and partly flowing back to rivers, lakes, and seas over or under the ground. B describes precipitation, C describes runoff, D describes condensation. The water cycle links oceans, land, and atmosphere and constantly renews freshwater; plant transpiration is also part of it.",
    },
    "NS-027": {
        "q": "During quiet inhalation in humans, which description is correct?",
        "o": ["The diaphragm relaxes and its dome rises; intercostal muscles relax and ribs move down and inward; thoracic volume decreases, lung pressure is lower than outside, and air enters the lungs", "The diaphragm contracts and its dome descends; intercostal muscles contract and ribs move up and outward; thoracic volume increases, lung pressure is higher than outside, and air enters the lungs", "The diaphragm contracts and its dome descends; intercostal muscles contract and ribs move up and outward; thoracic volume increases, lung pressure is lower than outside, and air enters the lungs", "The diaphragm contracts and its dome rises; intercostal muscles contract and ribs move up and outward; thoracic volume decreases, lung pressure is lower than outside, and air enters the lungs"],
        "e": "Quiet inhalation is active: the diaphragm contracts and its dome descends; intercostal muscles (mainly external intercostals) contract and ribs move up and outward; thoracic volume increases, the lungs expand, lung pressure falls below atmospheric pressure, and outside air enters the lungs. Exhalation is the opposite: the diaphragm and external intercostals relax, the dome rises, thoracic volume decreases, and lung pressure is higher than atmospheric pressure (quiet exhalation is passive). A describes expiratory muscle/thorax changes and wrong pressure; B reverses the pressure relation; D has wrong dome, thorax, and pressure descriptions.",
    },
    "NS-028": {
        "q": "An ore sample has mass 60 g and volume 20 cm³. Its density is (  )",
        "o": ["3 g/cm³, i.e. 3×10⁻³ kg/m³", "3 g/cm³, i.e. 3×10³ kg/m³", "30 g/cm³, i.e. 3×10⁴ kg/m³", "1200 g/cm³, i.e. 1.2×10⁶ kg/m³"],
        "e": "From ρ=m/V, ρ=60 g/20 cm³=3 g/cm³. Unit conversion: 1 g/cm³=1×10⁻³ kg / 1×10⁻⁶ m³=1×10³ kg/m³, so 3 g/cm³=3×10³ kg/m³. A converts in the wrong direction; C and D have wrong density values.",
    },
    "NS-029": {
        "q": "The equation for the electrolysis of water is 2H₂O —electricity→ 2H₂↑ + O₂↑. If 8 g of hydrogen is produced, the mass of oxygen produced at the same time is (  )",
        "o": ["16 g", "32 g", "72 g", "64 g"],
        "e": "From 2H₂O —electricity→ 2H₂↑ + O₂↑, the stoichiometric ratio of H₂ to O₂ is 2:1, and the mass ratio is (2×2):32=4:32=1:8. Producing 8 g H₂ gives O₂ 8×8=64 g. Alternatively, 8 g H₂ is 4 mol, producing 2 mol O₂, i.e. 2×32=64 g. Check: 72 g of water is consumed, and 8 g H₂ + 64 g O₂ = 72 g, consistent with conservation of mass.",
    },
    "NS-030": {
        "q": "Which statement about the cause of lunar phases and the relative positions of the Sun, Earth, and Moon at new moon and full moon is correct?",
        "o": ["The Moon revolves around the Earth, so the relative positions of the Sun, Earth, and Moon keep changing, and the shape of the illuminated part of the Moon seen from Earth changes accordingly; new moon: Sun—Moon—Earth; full moon: Sun—Earth—Moon", "The Moon revolves around the Earth, so the relative positions of the Sun, Earth, and Moon keep changing, and the shape of the illuminated part of the Moon seen from Earth changes accordingly; new moon: Sun—Earth—Moon; full moon: Sun—Moon—Earth", "Lunar phases are caused by the Earth's shadow blocking the Moon; new moon: Sun—Moon—Earth; full moon: Sun—Earth—Moon", "Lunar phases are caused by periodic changes in the Moon's own brightness; new moon: Sun—Earth—Moon; full moon: Sun—Moon—Earth"],
        "e": "The Moon does not emit light; it only reflects sunlight. As the Moon revolves around the Earth, the relative positions of the Sun, Earth, and Moon keep changing, so the illuminated part seen from Earth changes, forming lunar phases. At new moon the Moon lies between the Sun and the Earth (Sun—Moon—Earth); at full moon the Earth lies between the Sun and the Moon (Sun—Earth—Moon). The Moon's sidereal period is about 27.3 days; since the Earth also revolves around the Sun, the phase cycle (synodic month) is about 29.5 days. The phases repeat from new moon → waxing crescent → first quarter → waxing gibbous → full moon → waning gibbous → last quarter → waning crescent. The Earth's shadow blocking the Moon causes a lunar eclipse, not lunar phases.",
    },
})

EN_BANK.update({
    # ---- Chinese: language-form items keep the Chinese test material; instructions and explanations are translated ----
    "CH-001": {
        "q": "Which of the following groups of words has all the pronunciations of the bolded characters correct?",
        "o": ["炽热（chì）　惩罚（chéng）　濒临（bīn）　强词夺理（qiǎng）", "哺育（bǔ）　潜滋暗长（qián）　锲而不舍（qì）　拾级而上（shè）", "拮据（jū）　戛然而止（jiá）　恪尽职守（kè）　鲜为人知（xiān）", "稽首（qǐ）　龟裂（jūn）　模样（mó）　脍炙人口（kuài）"],
        "e": '''A is entirely correct. In B, "锲" is read qiè; in C, "鲜" is read xiǎn (meaning "few"); in D, "模" is read mú. Polyphonic characters should be pronounced according to meaning: in "强词夺理" the "强" means "force/coerce" and is read qiǎng; in "鲜为人知" the "鲜" means "few" and is read xiǎn.''',
    },
    "CH-002": {
        "q": "Which of the following groups of words has all the pronunciations of the bolded characters correct?",
        "o": ["创伤（chuàng）　纤维（xiān）　嫉妒（jì）　叱咤风云（zhà）", "殷红（yīn）　瓜蔓（màn）　觥筹（gōng）　翘首以待（qiáo）", "筵席（yán）　拘泥（nì）　狡黠（xiá）　莘莘学子（shēn）", "龟裂（guī）　戏谑（xuè）　悭吝（qiān）　循规蹈矩（jǔ）"],
        "e": '''C is entirely correct. In A, "创" in "创伤" is read chuāng, and "嫉" in "嫉妒" is read jí; in B, "殷" in "殷红" is read yān, and "蔓" in "瓜蔓" is read wàn; in D, "龟" in "龟裂" is read jūn. These characters are easily misled by their phonetic components or common readings; remember them with word meaning.''',
    },
    "CH-003": {
        "q": "Which of the following groups contains no wrongly written characters?",
        "o": ["震憾　川流不息　一愁莫展　甘拜下风", "安详　迫不及待　首屈一指　走投无路", "脉搏　再接再厉　谈笑风生　默守成规", "凑合　世外桃园　走头无路　声名雀起"],
        "e": '''B is entirely correct. In A, "震憾" should be "震撼" and "一愁莫展" should be "一筹莫展"; in C, "默守成规" should be "墨守成规"; in D, "世外桃园" should be "世外桃源", "走头无路" should be "走投无路", and "声名雀起" should be "声名鹊起".''',
    },
    "CH-004": {
        "q": "Which of the following groups contains no wrongly written characters?",
        "o": ["寒暄　名信片　委曲求全　融会贯通", "陷阱　挖墙脚　墨守成规　变本加厉", "精萃　入场券　按部就班　不胫而走", "坐落　水笼头　一筹莫展　金榜题名"],
        "e": '''B is entirely correct. In A, "名信片" should be "明信片"; in C, "精萃" should be "精粹"; in D, "水笼头" should be "水龙头". Note that "厉" in "变本加厉" is not "励", and "胫" in "不胫而走" has the flesh radical.''',
    },
    "CH-005": {
        "q": "Which set of corrections to the four wrongly written characters in the passage is entirely correct?\n学习如逆水行舟，不进则退。面对接踵而至的考试，有人急功进利，有人妄自菲薄，也有人默默积蓄力量。老师常说：“凡事要再接再励，不能半途而费；遇到挫折，更不可一愁莫展。”",
        "o": ["“进”改为“近”，“励”改为“厉”，“费”改为“废”，“愁”改为“筹”", "“进”改为“劲”，“励”改为“厉”，“费”改为“废”，“愁”改为“筹”", "“进”改为“近”，“励”改为“厉”，“费”改为“废”，“愁”改为“畴”", "“进”改为“近”，“励”改为“厉”，“费”改为“废”，“愁”改为“仇”"],
        "e": '''A corrects all four: "急功近利" uses "近" (to pursue immediate gain); "再接再厉" uses "厉" (to sharpen, strive); "半途而废" uses "废" (to stop); "一筹莫展" uses "筹" (plan), not "愁". B's change from "进" to "劲" has no basis; C's "一畴莫展" and D's "一仇莫展" are not idioms.''',
    },
    "CH-006": {
        "q": "In which sentence is the bolded idiom used inappropriately?",
        "o": ["Before the school sports meet, the class monitor arranged all the preparations 井井有条 (neatly and methodically), and the classmates all praised his thoroughness.", "This essay is fluent in language and sincere in feeling, but its ending is rather rushed, with a touch of 虎头蛇尾 (a strong start and a weak finish).", "Facing his classmates' misunderstanding, he did not rush to defend himself; instead he 付之一笑 (laughed it off) and went on with his work.", "To win a prize in the bulletin-board contest, several classmates 处心积虑 (schemed painstakingly) over the layout and even asked the art teacher for advice."],
        "e": '''D's "处心积虑" means long and deliberate scheming; it is derogatory and inappropriate for classmates seriously designing a bulletin board—"尽心尽力" (do one's best) or "精心" (meticulously) would fit. A's "井井有条" describes being well organized; B's "虎头蛇尾" means starting well but ending poorly; C's "付之一笑" means laughing it off and not taking it to heart—all are used appropriately.''',
    },
    "CH-007": {
        "q": "In which sentence is the bolded idiom used inappropriately?",
        "o": ["In the debate, both sides 唇枪舌剑 (crossed verbal swords), exchanging arguments while the audience listened spellbound.", "This essay is 短小精悍 (short and pithy), yet it portrays the deep affection between grandparent and grandchild delicately and movingly.", "He is usually quiet, but on stage he 侃侃而谈 (spoke confidently and fluently) and won rounds of applause.", "Facing this sudden good news, he was overjoyed and so excited that he 忍俊不禁 (could not help laughing) and burst into tears."],
        "e": '''"忍俊不禁" means "cannot help laughing", which contradicts "burst into tears"; it could be changed to "情不自禁" (unable to contain oneself). A's "唇枪舌剑" describes fierce argument; B's "短小精悍" describes a short but forceful piece or speech; C's "侃侃而谈" means speaking confidently and unhurriedly—all are appropriate.''',
    },
    "CH-008": {
        "q": "Which set of words best fills the blanks in order?\n① The school literary club posted a writing ________ on the notice board, attracting many students to stop and read.\n② Registration ________ 5 p.m. this Friday; late applications will not be accepted.\n③ He repeatedly ________ that geometry problem and finally drew an auxiliary line on the scratch paper.\n④ After the match, the audience gave long-lasting applause, ________ everyone's approval of him.",
        "o": ["启事 (notice)　截至 (up to)　琢磨 (ponder)　反映 (reflect)", "启示 (inspiration)　截止 (cut off)　捉摸 (guess)　反应 (reaction)", "启事 (notice)　截止 (cut off)　琢磨 (ponder)　反应 (reaction)", "启示 (inspiration)　截至 (up to)　捉摸 (guess)　反映 (reflect)"],
        "e": '''① "启事" is a public notice posted in a newspaper or on a wall, while "启示" means inspiration, so "启事" is needed. ② "截至" can take a time object, while "截止" generally does not, so "截至" is used. ③ "琢磨" means thinking over repeatedly, while "捉摸" means guessing (often in negative sentences), so "琢磨" is used. ④ "反映" means showing an objective situation or opinion, while "反应" means a response to a stimulus, so "反映" is used.''',
    },
    "CH-009": {
        "q": "In which sentence is the bolded idiom used inappropriately?",
        "o": ["With the college entrance exam approaching, a tense atmosphere filled the classroom, yet he still reviewed 按部就班 (step by step) without the slightest panic.", "Zhou Hang is always rigorous; even when organizing an ordinary class-meeting record, he checks it repeatedly and never 敷衍了事 (does it carelessly).", "Xia Zhi is lively and gets along with classmates wherever she goes—truly 八面玲珑 (smooth and tactful in every way).", "After the teacher's explanation, he 如梦初醒 (awoke as from a dream); the key to the problem had been in the question all along."],
        "e": '''"八面玲珑" describes a person who is slick and tactful in dealing with people; it is derogatory and cannot describe someone lively and popular. A's "按部就班" means following proper order and steps; B's "敷衍了事" means doing things perfunctorily; D's "如梦初醒" means waking from confusion—all are appropriate.''',
    },
    "CH-010": {
        "q": "Which group uses all the bolded idioms appropriately?\n① His calligraphy has vigorous strokes and rigorous structure—truly 叹为观止 (breathtaking).\n② This article has a clear viewpoint and ample evidence—读来令人拍案叫绝 (one cannot help slapping the table in admiration).\n③ Facing classmates' good-natured jokes, he was not angry; instead he 随声附和 (chimed in) and laughed.\n④ After retiring, the old principal still cares about the school's development and often comes to guide its work—truly 老气横秋 (old-fashioned and arrogant).",
        "o": ["①②", "①③", "②④", "③④"],
        "e": '''① "叹为观止" praises something as superb—appropriate for calligraphy; ② "拍案叫绝" expresses strong admiration—appropriate for a good article; ③ "随声附和" means echoing others without one's own opinion, derogatory and ill-fitting; ④ "老气横秋" describes someone lacking vitality or acting superior, derogatory, and cannot praise the old principal. So ①②, A.''',
    },
    "CH-011": {
        "q": "Which of the following sentences has no grammatical error?",
        "o": ["通过这次读书节活动，使同学们感受到了经典作品的魅力。", "能否养成良好的阅读习惯，是提高语文素养的重要途径之一。", "临江二中的春季运动会，不仅锻炼了同学们的体魄，也增强了班级的凝聚力。", "为了防止类似事故不再发生，学校加强了对实验室的安全管理。"],
        "e": '''A's "通过……使……" leaves the sentence without a subject; delete either "通过" or "使". B's "能否" is two-sided while "是……途径" is one-sided—mismatch; delete "能否". D's "防止……不再发生" is a wrong negation; delete "不再". C is structurally complete and well collocated.''',
    },
    "CH-012": {
        "q": "Which of the following sentences has no grammatical error?",
        "o": ["这次班会，同学们围绕“怎样合理安排时间”为中心展开了热烈的讨论。", "他那和蔼可亲的面容和循循善诱的教导，时时回响在我的耳边。", "在这次“书香校园”读书节中，学校开展了名著分享、旧书交换、征文比赛等一系列丰富多彩的活动。", "通过这次社会实践活动，使同学们既开阔了眼界，又增强了团队合作意识。"],
        "e": '''A mixes two constructions, "围绕……" and "以……为中心"; use "围绕……展开" or "以……为中心". B's "面容" cannot "回响" (echo)—wrong subject-predicate collocation. D's "通过……使……" leaves no subject. C has no grammatical error.''',
    },
    "CH-013": {
        "q": "Which of the following sentences has no grammatical error?",
        "o": ["小卖部新到的两种橘子糖和奶糖很受同学们的欢迎。", "这次征文比赛，参赛的同学大约有五十人左右。", "他的作文本上，老师用红笔写了密密麻麻的批语，指出了文章中存在的问题和修改意见。", "为了防止在长跑中受伤，体育老师提醒大家，跑步前一定要认真做好准备活动。"],
        "e": '''A's "两种橘子糖和奶糖" is ambiguous; change it to "橘子糖和奶糖两种糖". B's "大约" and "左右" are redundant; delete one. C's "指出……修改意见" is a collocation error; change to "指出了文章中存在的问题，并提出了修改意见". D is clear and has no grammatical error.''',
    },
    "CH-014": {
        "q": "Which set of corrections to the four grammatical errors in the passage is entirely correct?\n① 阅读是获取知识、开阔视野、提高语文素养。② 然而，面对浩如烟海的书籍，让不少同学常常感到无从下手，不知道该读什么书。③ 有的同学只追求阅读的数量，却忽视了阅读的质量，结果收效甚微。④ 因此，我们不仅要选择适合自己的好书，而且还要养成边读边思考。⑤ 只有这样，才能真正让书籍成为我们成长道路上的良师益友。⑥ 我们要学会选择好书，防止不再把宝贵的时间浪费在劣质读物上。",
        "o": ["①在“提高语文素养”后加“的重要途径”；②把“让”改为“使”；④在“思考”后加“的习惯”；⑥删去“不再”", "①在“提高语文素养”后加“的重要途径”；②删去“让”；④在“思考”后加“的习惯”；⑥删去“不再”", "①在“提高语文素养”后加“的重要途径”；②删去“让”；④在“思考”后加“的时刻”；⑥删去“不再”", "①在“提高语文素养”后加“的重要途径”；②删去“让”；④在“思考”后加“的习惯”；⑥把“防止”改为“避免”"],
        "e": '''B is correct on all four: ① "阅读是……重要途径" supplies the missing object head; ② deleting "让" makes "不少同学" the subject; ④ "养成……习惯" is a complete collocation; ⑥ "防止" with "不再" is a double negation error, so delete "不再". A replaces "让" with "使", still leaving "面对……使……" without a subject; C's "养成……时刻" is a collocation error; D's "避免不再" is still a wrong negation. ③ and ⑤ have no grammatical error.''',
    },
    "CH-015": {
        "q": "Which of the following three quotations is written entirely correctly?\n（1）锲而舍之，朽木不折；锲而不舍，________。（《劝学》）\n（2）无边落木萧萧下，________。（杜甫《登高》）\n（3）同是天涯沦落人，________。（白居易《琵琶行》）",
        "o": ["①金石可缕　②不尽长江滚滚来　③同是天涯沦落人，相逢何必曾相识", "①金石可镂　②不尽长江滚来　③同是天涯沦落人，相逢何必曾相识", "①金石可镂　②不尽长江滚滚来　③同是天涯伦落人，相逢何必曾相识", "①金石可镂　②不尽长江滚滚来　③同是天涯沦落人，相逢何必曾相识"],
        "e": '''D has all three correct. In "金石可镂", "镂" has the metal radical and means "carve"; A's "缕" is wrong. "不尽长江滚滚来" must not omit a character; B lacks one "滚". "天涯沦落人" uses "沦" with the water radical; C's "伦" is wrong. The original lines are "锲而不舍，金石可镂", "无边落木萧萧下，不尽长江滚滚来", and "同是天涯沦落人，相逢何必曾相识".''',
    },
    "CH-016": {
        "q": "Which of the following three quotations is written entirely correctly?\n（1）明月松间照，________。（王维《山居秋暝》）\n（2）寄蜉蝣于天地，________。（苏轼《赤壁赋》）\n（3）但愿人长久，________。（苏轼《水调歌头》）",
        "o": ["①清泉石上流　②渺沧海之一粟　③千里共婵娟", "①清泉石上流　②渺沧海之一栗　③千里共婵娟", "①清泉石上留　②渺沧海之一粟　③千里共婵娟", "①清泉石上流　②渺沧海之一粟　③千里共蝉娟"],
        "e": '''A has all three correct. "清泉石上流" uses "流" (flowing); C's "留" is wrong. "粟" means millet; B's "栗" means chestnut—similar in form but different. "婵娟" uses "婵" with the woman radical; D's "蝉" is an insect and cannot be written in "婵娟". Also do not write "苍海" for "沧海".''',
    },
    "CH-017": {
        "q": "Which option has all the quotations written correctly?\n（1）In 《劝学》, Xunzi uses walking as a metaphor to show that learning requires accumulation from small things: \"________, ________\".\n（2）In Li Bai's 《行路难（其一）》, the poet expresses firm confidence that ideals will eventually be realized with \"________, ________\".\n（3）In Su Shi's 《定风波》, the line \"________\" depicts the poet wearing a straw cloak and facing wind and rain with an open mind.",
        "o": ["①故不积跬步，无以致千里　②长风破浪会有时，直挂云帆济沧海　③一蓑烟雨任平生", "①故不积跬步，无以至千里　②长风破浪会有时，直挂云帆济苍海　③一蓑烟雨任平生", "①故不积跬步，无以至千里　②长风破浪会有时，直挂云帆济沧海　③一蓑烟雨任平生", "①故不积跬步，无以至千里　②长风破浪会有时，直挂云帆济沧海　③一蓑烟雨任平身"],
        "e": '''C has all three correct. In A, "无以致千里" should use "至" (to reach); in B, "苍海" should be "沧海"; in D, "任平身" should be "任平生". Also pay attention to the characters "跬" in "跬步" and "蓑" in "一蓑烟雨".''',
    },
    "CH-018": {
        "q": "Which option has all the quotations written correctly?\n（1）In 《师说》, Han Yu puts forward the view \"________, ________\", pointing out that a disciple is not necessarily inferior to his teacher, nor is a teacher necessarily wiser than his disciple.\n（2）In 《兰亭集序》, Wang Xizhi uses the two lines \"________, ________\" to express the broad vision of looking up at the universe and down at all things.\n（3）In Tao Yuanming's 《饮酒（其五）》, the two lines \"________, ________\" describe the poet picking chrysanthemums by the eastern fence and casually catching sight of the southern hills.",
        "o": ["①弟子不必不如师，师不必贤于弟子　②仰观宇宙之大，俯查品类之盛　③采菊东篱下，悠然见南山", "①弟子不必不如师，师不必贤于弟子　②仰观宇宙之大，俯察品类之盛　③采菊东篱下，悠然见南山", "①弟子不必不如师，师不必贤于弟子　②仰观宇宙之大，俯察品类之盛　③采菊东篱下，悠悠见南山", "①弟子不必不如师，师不必贤如弟子　②仰观宇宙之大，俯察品类之盛　③采菊东篱下，悠然见南山"],
        "e": '''B has all three correct. In A, "俯查" should be "俯察" (observe); in C, "悠悠见南山" should be "悠然见南山"; in D, "师不必贤如弟子" should be "师不必贤于弟子" ("于" is a preposition meaning "than"). Also note that "盛" in "品类之盛" must not be written as "胜".''',
    },
    "CH-019": {
        "q": "Which option has all the quotations written correctly?\n（1）In 《劝学》, Xunzi uses wood and metal as metaphors to show that learning can improve a person: \"________, ________\".\n（2）In Wang Bo's 《滕王阁序》, the two lines \"________, ________\" paint a brightly colored autumn river evening scene with sunset clouds, a lone duck, autumn water, and the vast sky.\n（3）In Lu You's 《冬夜读书示子聿》, the two lines \"________, ________\" emphasize the importance of practice for gaining true knowledge.",
        "o": ["①故木受绳则直，金就砺则利　②落霞与孤骛齐飞，秋水共长天一色　③纸上得来终觉浅，绝知此事要躬行", "①故木受绳则直，金就厉则利　②落霞与孤鹜齐飞，秋水共长天一色　③纸上得来终觉浅，绝知此事要躬行", "①故木受绳则直，金就砺则利　②落霞与孤鹜齐飞，秋水共长天一色　③纸上得来终觉浅，绝知此事要弓行", "①故木受绳则直，金就砺则利　②落霞与孤鹜齐飞，秋水共长天一色　③纸上得来终觉浅，绝知此事要躬行"],
        "e": '''D has all three correct. In A, "孤骛" should be "孤鹜" ("鹜" is a wild duck, while "骛" means "pursue"); in B, "金就厉则利" should be "金就砺则利" ("砺" is a whetstone); in C, "弓行" should be "躬行", meaning to practice in person. Also do not omit "长" or "一" in "秋水共长天一色".''',
    },
})

EN_BANK.update({
    # ---- Chinese: classical / poetry / modern reading / language use / writing ----
    "CH-020": {
        "q": "Which of the following explanations of the bolded word in the sentence is incorrect?",
        "o": ["生少孤，家贫 — 孤: lost his father in childhood", "亭故简陋 — 故: therefore", "翁每旬必至 — 旬: ten days", "携薪米以给之 — 给: supply, relieve"],
        "e": '''In B, "故" means "originally, as it was"—"亭故简陋" means "the pavilion was originally humble"—not "therefore". A's "孤" means losing one's father in childhood; C's "旬" is ten days; D's "给" (read jǐ) means supply/relieve, which is correct.''',
        "p_key": "wenyan",
    },
    "CH-021": {
        "q": "In which group do the bolded words have the same meaning and grammatical function?",
        "o": ["① 南山之阴有溪　② 何独之有", "① 邻人陈翁怜之　② 翁送之溪上", "① 植竹数竿于亭外　② 不拘于时（《师说》）", "① 解所佩玉环以赠　② 以刀劈狼首（《狼》）"],
        "e": '''In B, both "之" are pronouns referring to Zhao Sheng. In A, ① is the structural particle "of", while ② marks object fronting; in C, ① is the preposition "at", while ② is the preposition "by"; in D, ① is a conjunction meaning "in order to", while ② is a preposition meaning "with".''',
        "p_key": "wenyan",
    },
    "CH-022": {
        "q": "The sentence \"有客过而问曰子居此荒僻无师无友独学能成乎\" in the passage needs punctuation (exactly three pauses). Which punctuation is most appropriate?",
        "o": ["有客过而问曰 / 子居此荒僻 / 无师无友 / 独学能成乎", "有客过而问 / 曰子居此荒僻 / 无师无友 / 独学能成乎", "有客过而问曰 / 子居此 / 荒僻无师无友 / 独学能成乎", "有客过而问曰 / 子居此荒僻无师 / 无友 / 独学能成乎"],
        "e": '''A is correct: "曰" introduces the question and should be followed by a pause; "子居此荒僻" is a complete subject-predicate clause ("荒僻" means a remote place); "无师无友" and "独学能成乎" each form their own sentence. B breaks after "问", splitting "问曰"; C separates "子居此", leaving the following "荒僻无师无友" tangled; D splits "无师无友", which is not a sentence.''',
        "p_key": "wenyan",
    },
    "CH-023": {
        "q": "Which translation of the two sentences in the passage is most accurate?\n（1）师在书中，友在溪上。松风与之语，山月与之游，何独之有？\n（2）吾闻君子赠人以言。子他日有得，毋忘此溪足矣。",
        "o": ["(1) My teacher is in my books, my friend is by the stream. The pine wind talks with me, the mountain moon roams with me—what is so unique about that? (2) I have heard that a gentleman gives people words. If you gain something in the future, it is enough not to forget this stream.", "(1) My teacher is in my books, my friend is by the stream. The pine wind talks with him, the mountain moon roams with him—how could he be lonely? (2) I have heard that a gentleman gives people words. If you gain something in the future, it is enough not to forget this stream.", "(1) My teacher is in my books, my friend is by the stream. The pine wind talks with me, the mountain moon roams with me—how could I be lonely? (2) I have heard that a gentleman gives people words. If you gain something in the future, it is enough not to forget this stream.", "(1) My teacher is in my books, my friend is by the stream. The pine wind talks with me, the mountain moon roams with me—how could I be lonely? (2) I have heard that a gentleman gives people words. If your son gains something in the future, it is enough not to forget this stream."],
        "e": '''C is most accurate. "之" refers to Zhao Sheng, who is speaking of himself here, so it should be translated as "me/I"; B's "him" is wrong in direct speech. "何独之有" is an object-fronting construction ("有何独"), meaning "how could I be lonely?"; A's "what is so unique" is wrong. D wrongly translates "子" as "son"; here "子" is a respectful form of address meaning "you". C also translates "赠人以言" ("以言赠人"), "有得" (gain something), "毋" (do not), and "足" (enough) accurately.''',
        "p_key": "wenyan",
    },
    "CH-024": {
        "q": "Chen the old man said, \"子他日有得，毋忘此溪足矣。\" Which understanding of this sentence's meaning is most appropriate?",
        "o": ["The old man hopes Zhao Sheng will return to rebuild the thatched pavilion after achieving fame and success, to repay his years of support; the sentence mainly expresses his expectation that Zhao will remember favors.", "The old man hopes that when Zhao Sheng succeeds in his studies, he will not forget the years of hard study by the stream and his roots, nor forget the old man's kindness in repairing the house, planting bamboos, and bringing firewood and rice; this is also encouragement and expectation, implicitly expressing an elder's care.", "The old man worries Zhao Sheng will forget to study after leaving, and uses \"this stream\" to remind him that even a small stream can nourish all things; the sentence mainly shows the importance of environment to growth.", "The old man thinks Zhao Sheng's success depends entirely on the quiet environment by the stream and his own support, and hopes he will often return to visit; the sentence mainly expresses the old man's pride and reluctance to part."],
        "e": '''B is correct: "有得" means succeeding in study and gaining something; "此溪" refers to the years of hard study by the stream and the days spent with the old man; "毋忘" is encouragement, showing an elder's expectation and care. A's "rebuild the pavilion" and "repay favors" have no textual basis; C twists "this stream" into "a stream nourishes all things"; D's "depends entirely on" absolutizes the cause and misreads the gift of words.''',
        "p_key": "wenyan",
    },
    "CH-025": {
        "q": "Which understanding and appreciation of this poem is most appropriate?",
        "o": ["The second couplet contrasts the stillness of bright moon and pine woods with the motion of the clear spring flowing, depicting the quiet, clear, lively scene in the mountains after rain; the last couplet says the fragrance of spring has faded, so the poet has no choice but to leave the mountain, expressing regret and helplessness over spring.", "In the second couplet, \"bright moon shines among the pines\" is a moving scene and \"clear spring flows over the stones\" is a still scene; the combination depicts the mountain night; the last couplet uses \"spring fragrance fades\" to contrast the beauty of autumn, expressing love for mountain life and the wish to retire from the world.", "The second couplet uses sound to set off silence, showing the forest's quiet through the spring's sound; the last couplet \"the prince may stay\" means noble youths may stay in the mountains, and the poet uses this to advise people not to retire from the world.", "The second couplet contrasts the stillness of bright moon and pine woods with the motion of the clear spring flowing, depicting the quiet, clear, lively scene in the mountains after rain; the last couplet says let spring fragrance fade as it will—autumn scenery remains beautiful, and the poet is willing to stay in the mountains, expressing love for mountain life and the wish to retire from the world."],
        "e": '''D is correct. In the second couplet, "bright moon shines among the pines" is still and "clear spring flows over the stones" is moving; the contrast gives a quiet, clear, lively scene. In the last couplet, "随意" means "let it be"; though spring fragrance fades, the autumn mountain scene still keeps one there, showing the poet's love of mountain life and desire to retire there. A says the poet "has to leave" and feels regret, opposite to the poem; B reverses stillness and motion; C misreads "王孙" (the poet refers to himself), and the last couplet expresses his own wish to stay, not advice to others.''',
        "p_key": "shanze_qiuming",
    },
    "CH-026": {
        "q": "Which understanding and appreciation of this ci poem is most appropriate?",
        "o": ["\"任\" means to let be, to allow: it depicts the poet in a straw cloak letting the rain fall, and shows his calm openness toward life's storms; the ending \"no wind, no rain, no sunshine either\" says wind, rain, and clear skies no longer weigh on his mind, expressing equanimity toward good and bad fortune.", "\"任\" means \"bear\", depicting the poet actively enduring the hardship of the storm; the ending expresses joy after the rain and shows he always longs for good times.", "\"任\" means \"let loose\", depicting the poet drowning sorrows in wine and passively withdrawing; the ending expresses a nihilistic sense that life is impermanent and everything passes.", "\"任\" means \"at will\", depicting the poet acting casually regardless of others' eyes; the ending expresses cherishing the sunshine after the storm, showing he values good times more."],
        "e": '''A is correct. "任" means to let be, to allow; on the surface it describes the poet in a straw cloak letting the misty rain fall, but it actually shows his calm, open-minded attitude toward life's storms. The ending "也无风雨也无晴" is about his state of mind, not just the weather: neither wind and rain nor sunshine disturbs him; good and bad fortune do not cling to his heart. B misreads "任" as "bear" and "always longs for good times" contradicts the ending; C's "let loose", "passive withdrawal", and "nihilism" go against the poem's tone; D's "at will" and "values good times more" also misread it.''',
        "p_key": "dingfengbo",
    },
    "CH-027": {
        "q": "Which understanding of the article's content is incorrect? (3 points)",
        "o": ["Paragraph ② describes Father bending his back to pedal uphill, the sweat marks on his white shirt, and \"me\" hugging his waist, showing Father's hard work taking \"me\" to school and \"my\" attachment to him.", "In Paragraph ③, Father \"had already let go\" yet still stood by the road smiling at \"me\", \"his forehead covered in sweat\", showing both that he let go so \"I\" could learn independence and that he secretly worried about \"me\".", "Paragraph ④ describes Mother taking the cotton pad off the rear rack, \"washing it, sewing it up, and folding it in the cupboard\"; this only shows that Mother loves cleanliness and has nothing to do with the thread of Father taking \"me\" to school.", "Paragraph ⑤'s \"the rear rack was much lower than I remembered\" and \"Father's back had grown thinner\" suggest that \"I\" have grown up and Father is aging, and contain \"my\" heartache for him."],
        "e": '''The detail of Mother washing and mending the cotton pad shows her cherishing old things and caring for family, and also indirectly shows that the old bicycle and this memory are treasured by the family—it is not "unrelated to the thread". A, B, and D are correct.''',
        "p_key": "houzuo",
    },
    "CH-028": {
        "q": "Which analysis of the article's artistic features is incorrect? (3 points)",
        "o": ["The article uses \"the rear rack\" as a thread linking \"my\" entering junior high, learning to ride, and entering senior high—clear structure.", "Paragraph ②'s \"the chain made a soft clicking sound\" uses sound to set off silence, showing the quiet morning and indirectly Father's effort pedaling uphill, creating a warm atmosphere of \"my\" ride with Father.", "Paragraph ④'s \"the bell rang once in the rain\" breaks the gloom of the rainy day, signals Father's arrival, and brings \"me\" surprise and reassurance.", "Paragraph ③'s description of \"me\" falling twice and scraping my knees is meant to criticize Father for not holding the bike properly and show \"my\" dissatisfaction with him."],
        "e": '''D is wrong. The fall while learning to ride shows the difficulty of learning and the reality of growing up, and sets up Father applying medicine and comforting "me"; it expresses fatherly love, not criticism or dissatisfaction. A, B, and C are correct.''',
        "p_key": "houzuo",
    },
    "CH-029": {
        "q": "The article mentions the \"sweat marks\" on Father's white shirt twice. Which analysis of this detail's function is most appropriate?",
        "o": ["Both \"sweat marks\" only show that Father sweats a lot when riding, indicating hot weather, and set up Father applying medicine for \"me\"; they have little to do with the article's theme of family love.", "The first shows Father's hard work bending over to pedal uphill, and the second shows that years later Father still does the same when taking \"me\"; the two echo each other, showing the enduring constancy of fatherly love and, through \"my\" observation, expressing \"my\" heartache, gratitude, and attachment, deepening the theme.", "The two \"sweat marks\" show Father worked desperately to buy \"me\" a bicycle; the second appearance criticizes \"me\" for still letting Father take me to school after growing up, expressing \"my\" guilt and self-reproach.", "The first \"sweat mark\" describes Father's hard work from Father's perspective, and the second describes Father's exhaustion from Mother's perspective; the repetition emphasizes Father's poor health and reminds \"me\" to care for his health."],
        "e": '''B is correct. The sweat marks in Paragraph ② are seen by "me" sitting on the rear rack and show Father's hard work pedaling uphill; in Paragraph ⑤, after growing up, "I" sit on the rear rack again and still see "streak after streak of sweat marks". The echo shows fatherly love unchanged over the years and contains "my" heartache, gratitude, and attachment. A's "only to show hot weather" has no textual basis; C's "buy a bicycle" and "criticize me" are fabricated; D reverses the perspectives, and "poor health" has no basis.''',
        "p_key": "houzuo",
    },
    "CH-030": {
        "q": "Which analysis of the advantages of using \"The Rear Rack\" (后座) as the title is most appropriate?",
        "o": ["\"The rear rack\" is merely where \"I\" sat when Father took me to school; the title states the place; the article mainly describes \"my\" learning to ride, and the rear rack is not a thread.", "\"The rear rack\" symbolizes Father's authority, implying \"I\" always depended on Father while growing up; the title mainly criticizes \"me\" for not being independent.", "\"The rear rack\" is a thread running through the whole article, linking Father cycling \"me\" to junior high and coming to pick \"me\" up in the rain, as well as \"my\" learning to ride and Father letting go; it is also a carrier and symbol of fatherly love, holding \"my\" memories of growing up. Using a concrete object in the title sees the big in the small; sitting on the rear rack again at the end echoes the title and earlier text, making the structure complete.", "\"The rear rack\" is just an ordinary bicycle part; the title is meant to create suspense so readers might think it is about repairing bicycles; the ending does not mention the rear rack again, so the title and ending do not echo."],
        "e": '''C is correct. "The rear rack" is the thread of the article, a carrier and symbol of fatherly love, holding "my" memories of growing up; using a concrete object in the title sees the big in the small, and sitting on the rear rack again at the end echoes the title and earlier text. A treats it only as a place and denies its role as a thread; B misreads fatherly love as authority and dependence; D says the ending does not mention the rear rack, contradicting the last paragraph, "As I sat down, I realized the rear rack was much lower than I remembered."''',
        "p_key": "houzuo",
    },
    "CH-031": {
        "q": "Choose the most appropriate set of sentences to fill the blanks in the passage below (each blank no more than 15 words).\n①________. Because a person's time and energy are limited and one cannot read all books, one must be selective in reading. ②________: some books need careful reading and repeated savoring; others only need skimming for the main idea. ③________, as long as one perseveres, one will gain something.",
        "o": ["①Reading requires choice ②Reading also requires method ③Therefore there is no need to persevere", "①Reading requires choice ②Reading should give equal effort to everything ③No matter which method is used", "①The more books the better ②Reading also requires method ③No matter which method is used", "①Reading requires choice ②Reading also requires method ③No matter which method is used"],
        "e": '''D is most appropriate: ① is a general lead echoing "must be selective"; ② introduces "careful reading" and "skimming", showing that reading needs method; ③ sums up the two ways and connects with "as long as one perseveres". A's "no need to persevere" contradicts "as long as one perseveres"; B's "equal effort" conflicts with the different demands of careful reading and skimming; C's "the more the better" contradicts "must be selective".''',
    },
    "CH-032": {
        "q": "Which of the following one-sentence news items best meets the requirements of including the time, subject, and core event, and not exceeding 30 characters (including punctuation)?\n为营造浓厚的读书氛围，临江二中于 4 月 7 日至 4 月 11 日举办“书香校园”读书节。活动期间，学校开展了名著分享会、旧书交换集市、“我最喜爱的一本书”征文比赛等多项活动。同学们踊跃参与，共交换图书八百余册，收到征文三百余篇。不少同学表示，读书节让自己重新找回了静下心来阅读的乐趣。",
        "o": ["4月7日至11日，临江二中举办“书香校园”读书节。", "临江二中举办“书香校园”读书节，同学们踊跃参与，共交换图书八百余册。", "4月7日至11日，临江二中开展名著分享会、旧书交换集市和征文比赛等多项活动。", "临江二中的同学们踊跃参加读书节，共交换图书八百余册，收到征文三百余篇。"],
        "e": '''A is 25 characters and includes the time (April 7–11), subject (Linjiang No. 2 Middle School), and core event (holding the "Scholarly Campus" Reading Festival)—concise and coherent. B is 34 characters, omits the time, and focuses on participation and the number of books exchanged; C is 38 characters, lists activities instead of the core event, and exceeds the limit; D is 35 characters, omits the time and core event, and piles up figures.''',
    },
    "CH-033": {
        "q": "A student plans to imitate the example below, choosing two other classics (not repeated in the example) and writing two sentences. Which continuation is most appropriate?\nReading Dawn Blossoms Plucked at Dusk, I see the green vegetable plot in the Hundred-Plant Garden; reading The Old Man and the Sea, I see the old man who refuses to give in on the sea; reading Souvenirs Entomologiques, I see the ant carrying food in the grass.",
        "o": ["Reading Journey to the West, I see Sun Wukong, mighty in his havoc in Heaven; reading Souvenirs Entomologiques, I see the ant carrying food in the grass.", "Reading Camel Xiangzi, I see Xiangzi running with his rickshaw under the blazing sun; reading Robinson Crusoe, I see Robinson surviving alone on a desert island.", "Reading Journey to the West, I see Sun Wukong, mighty in his havoc in Heaven; reading Twenty Thousand Leagues Under the Sea, I see Robinson surviving alone on a desert island.", "Reading Journey to the West and Camel Xiangzi, I see Sun Wukong in Heaven and Xiangzi pulling a rickshaw under the blazing sun."],
        "e": '''B is most appropriate: both sentences use the pattern "Reading ___, I see ...", forming parallelism; the characters match their works, and neither Camel Xiangzi nor Robinson Crusoe repeats the example. A repeats Souvenirs Entomologiques and its original sentence; C misattributes Robinson Crusoe's story to Twenty Thousand Leagues Under the Sea; D writes only one sentence instead of two clauses in the example's pattern.''',
    },
    "CH-034": {
        "q": "A student is planning an essay on the title \"Seeing\" (看见). Which writing plan is most appropriate?\nOn the road of growing up, there are always moments that make one suddenly \"see\": seeing one's own shortcomings, seeing others' quiet kindness, seeing the glimmer in ordinary days, and seeing a wider world...",
        "o": ["Use \"from not seeing to seeing\" as the thread: first write that \"I\" saw only Mother's nagging because of a quarrel, then saw her exhaustion preparing medicine late at night for \"me\", and finally understood the care behind the nagging; the material is small but has a turn, landing on understanding and growth.", "Understand \"seeing\" as \"good eyesight\": begin with seeing the small letters on the eye chart during a checkup, explain how to protect eyesight throughout, and end by calling on everyone to watch less TV.", "Write \"seeing\" as \"seeing others' shortcomings\": list classmates' flaws at the start and urge everyone to be more critical of others at the end; the material is about school life and the language is vivid.", "Only list \"I see the blue sky, I see the bright classroom, I see the lively playground\" in three parallel paragraphs, without writing the change from \"not seeing\" to \"seeing\" or any reflection."],
        "e": '''A is correct: it grasps the figurative meaning of "seeing" and the hints "growing up" and "suddenly see" in the material; the turn from "not seeing" to "seeing" is specific, and the theme lands on understanding and growth. B understands "seeing" only as eyesight, off the topic; C leads the theme toward criticizing others; D only lists scenery and lacks change and genuine reflection.''',
    },
    "CH-035": {
        "q": "A student is planning an essay on the topic \"Leaving Blank Space\" (留白). Which writing plan is most appropriate?\nSome people like to fill their schedules completely, believing that \"fast\" can grasp more; others are willing to leave half a day blank on weekends to read a light book, walk a small path, and watch a sunset.\nLife is like a painting: if it is painted too full, it leaves no room to breathe; leaving a little blank space gives it more lingering flavor.",
        "o": ["Focus only on the sentence \"Some people like to fill their schedules completely\", argue that \"fast can grasp more\", and advocate filling every day; never explain \"leaving blank space\", only mention at the end that \"blank space is also important\".", "Understand \"leaving blank space\" as \"doing nothing and giving up effort completely\", propose that \"studying hard is a waste of life\", and use several internet jokes as evidence—absolute and extreme.", "Start from the contrast between \"filling\" and \"leaving blank\", and understand \"leaving blank space\" as leaving room for the mind to breathe, think, and feel life; acknowledge that moderate blank space is beneficial while pointing out it is not laziness or wasting time, but a way to live and move forward with more lingering flavor—dialectical and closely tied to the material.", "Only introduce the composition technique of \"leaving blank space\" in Chinese painting, discuss ink and layout throughout, and end merely with \"life is also like a painting\", without connecting to growing up or the material's relation between \"fullness/effort\"—off topic."],
        "e": '''C is correct: it grasps the contrast between "filling" and "leaving blank" in the material, reveals the value of blank space for the mind, thought, and life, and does not equate it with laziness or wasting time—dialectical. A drifts from "leaving blank space" and talks only about "fast" and filling schedules; B misinterprets the concept and is extreme; D talks only about painting techniques without connecting to life or the material.''',
    },
})

# Exam-only English explanations (the exam uses shorter explanations than the bank).
EN_MID_E: dict[str, str] = {
    "EN-A01": '''"Not yet" in the reply shows the homework is not finished, and "after dinner" refers to the future, so the simple future will do is used.''',
    "EN-A02": '''In a subjunctive conditional contrary to present fact, be takes were in formal writing and exams; the main clause uses would + base verb.''',
    "EN-A03": '''"By the end of last term" means something had already been completed by a past time, so the past perfect had learned is used.''',
    "EN-A04": '''put off = postpone; put up = put up/post; put on = put on/stage; put away = put away. The sentence means "The sports meeting was postponed because of the heavy rain."''',
    "EN-A05": '''come up means "(of seeds) sprout, come out"; didn't come up means they did not sprout. go up = rise, get up = get out of bed, take up = occupy/begin to do.''',
    "EN-A06": '''She used to find the garden boring but later became interested in the seeds, so she had no interest in plants before; the text does not mention the garden being too small, her grandmother forbidding play, or fear of insects.''',
    "EN-A07": '''The grandmother uses the image of a seed growing where it cannot be seen to tell Lily to be patient—important changes may happen without our seeing them; it does not literally mean seeds grow only at night or need no water.''',
    "EN-A08": '''A narrative should center on one specific event and unfold as cause—process—result—reflection; use the simple past for narration and the simple present for the closing reflection. B lacks an event, C is expository, and D includes too much with no focus.''',
    "CH-A01": '''In A, the readings of 炽热、惩罚、濒临、强词夺理 are all correct. In B, 锲 is read qiè; in C, 鲜 is read xiǎn; in D, 模 is read mú.''',
    "CH-A02": '''处心积虑 means long-term scheming and is derogatory; it is inappropriate for describing classmates seriously designing a bulletin board. A, B, and C use their idioms appropriately.''',
    "CH-A03": '''C is structurally complete and well collocated. A's 通过……使…… lacks a subject; B's 能否 is two-sided while 是……途径之一 is one-sided; D's 防止……不再 is a wrong negation.''',
    "CH-A04": '''D has all three correct: 金石可镂, 不尽长江滚滚来, and 同是天涯沦落人，相逢何必曾相识. A's 缕 is a wrong character; B's 滚来 omits a 滚; C's 伦 is a wrong character.''',
    "CH-A05": '''In 亭故简陋, 故 means originally, as it was—not 所以. A's 孤 means orphaned in childhood, C's 旬 means ten days, and D's 给 means supply/relieve; all are correct.''',
    "CH-A06": '''C is the most accurate. 之 refers to Zhao Sheng, who is speaking of himself, so it should be translated as I/me; 何独之有 is object fronting, meaning how could I be lonely; 子 is a respectful term for you. A mistranslates 何独之有 as what is unique; B's him is wrong for direct speech; D mistranslates 子 as son.''',
    "CH-A07": '''The sweat marks in Paragraph ② show Father's hard work pedaling uphill; Paragraph ⑤ shows me seeing the sweat marks again after growing up. The two echo each other, showing fatherly love unchanged over the years and embodying my heartache, gratitude, and attachment, deepening the theme. A, C, and D are fabricated or reverse the perspective.''',
    "CH-A08": '''A closely follows the figurative meaning of 看见 and the hints 成长 and 忽然看见 in the material, forming a turn from 看不见 to 看见, with specific material and a theme of understanding and growth. B treats 看见 only as eyesight, C leads the theme toward criticizing others, and D only lists scenery without change or reflection; all are inappropriate.''',
    "MA-A01": '''x²-3x-4<0 means (x-4)(x+1)<0, so -1<x<4; |x-1|<2 means -2<x-1<2, so -1<x<3. Their intersection is (-1,3).''',
    "MA-A02": '''Completing the square gives (x-2)²+(y+1)²=5, so the center is (2,-1) and the radius is √5.''',
    "MA-A03": '''log₂8=3, log₃(1/9)=-2, so the value is 3-2=1.''',
    "MA-A04": '''The inequality is equivalent to (x-1)(x+2)≤0 and x+2≠0, giving -2<x≤1, i.e. (-2,1].''',
    "MA-A05": '''x+y≥2√(xy), so 4≥2√(xy), √(xy)≤2, xy≤4; equality holds when x=y=2, so the maximum is 4.''',
    "MA-A06": '''a₃+a₅=(1+2d)+(1+4d)=2+6d=14, so d=2; a₁₀=1+9×2=19, S₁₀=10(1+19)/2=100.''',
    "MA-A07": '''Solving y=x+1 with x²+y²=5 gives x²+(x+1)²=5, i.e. x²+x-2=0, so x=1 or x=-2; the intersections are (1,2) and (-2,-1), and |AB|=√[(1+2)²+(2+1)²]=√18=3√2.''',
    "MA-A08": '''a²=4, a=2; b²=3, c=√(a²-b²)=1, F₁F₂=2c=2. By the ellipse definition |PF₁|+|PF₂|=2a=4, so |PF₂|=2. △PF₁F₂ has all sides 2, an equilateral triangle of side 2, with area (√3/4)×2²=√3.''',
    "PH-A01": '''v=v₀+at=0+2×4=8 m/s.''',
    "PH-A02": '''Eₖ=½mv²=½×2×4²=16 J.''',
    "PH-A03": '''P=UI, I=P/U=1100/220=5 A.''',
    "PH-A04": '''Q=cmΔt=4.2×10³×2×(70-20)=4.2×10⁵ J.''',
    "PH-A05": '''Uniform linear motion: horizontal forces balance, f=F=15 N; N=mg=5×10=50 N, μ=f/N=15/50=0.3.''',
    "PH-A06": '''v=λf=0.4×5=2 m/s.''',
    "PH-A07": '''N=mg=4×10=40 N, f=μN=0.2×40=8 N; Fnet=20-8=12 N, a=Fnet/m=12/4=3 m/s².''',
    "PH-A08": '''From 1/f=1/u+1/v, 1/10=1/15+1/v, 1/v=1/30, v=30 cm; magnification m=v/u=30/15=2; u=15 cm lies between f and 2f, giving an inverted, magnified real image.''',
    "NS-A01": '''Rusting iron nails forms a new substance (rust) and is a chemical change; melting ice and snow, boiling water, and dissolving sugar only change state or dissolve, so they are physical changes.''',
    "NS-A02": '''pH<7 is acidic; lemon juice contains citric acid and is acidic; soapy water and limewater are alkaline, and salt water is nearly neutral.''',
    "NS-A03": '''Chromosomes are mainly composed of DNA and protein; the nucleus is the repository of genetic information; most organisms use DNA as genetic material; one chromosome carries many genes, so gene number does not equal chromosome number.''',
    "NS-A04": '''In the alveoli, oxygen concentration is higher than in the blood and carbon dioxide lower, so gases exchange by diffusion; respiratory movement handles gas exchange between the lungs and outside air, and blood circulation transports gases.''',
    "NS-A05": '''At room temperature, pH<7 is acidic and pH>7 is alkaline, so pH=3 is acidic and pH=9 is alkaline.''',
    "NS-A06": '''From 2H₂+O₂—ignite→2H₂O, the mass ratio H₂:O₂:H₂O=(2×2):32:(2×18)=4:32:36=1:8:9. 4 g H₂ needs O₂ 4×8=32 g and produces H₂O 4×9=36 g; check 4+32=36, consistent with conservation of mass.''',
    "NS-A07": '''Photosynthesis takes place in chloroplasts, using light energy to synthesize organic matter (storing energy) from carbon dioxide and water and release oxygen; D is correct in equation, site, raw materials, and products. A wrongly gives mitochondria as the site; B reverses reactants and products; C has wrong raw materials and products.''',
    "NS-A08": '''From 2H₂O—electricity→2H₂↑+O₂↑, the mass ratio of H₂ to O₂ is (2×2):32=1:8; producing 8 g H₂ gives O₂ 8×8=64 g. Check: 72 g of water is consumed, and 8 g+64 g=72 g.''',
}

EN_MID_OVERRIDE: dict[str, dict] = {
    "EN-A05": {
        "q": "Read the sentence below and choose the best option to fill in the blank.",
        "p": '''Last spring, our class started a small garden behind the school. At first, we were excited and planted everything quickly. But a week later, most of the seeds didn't ______ up. We were disappointed. Miss Wen told us to wait and watch.''',
    },
}



def parse_exam(path: Path) -> dict:
    lines = read_text(path).splitlines()
    end_answers = next(i for i, ln in enumerate(lines) if ln.startswith("## 参考答案与解析"))
    sections: list[tuple[int, str, str]] = []
    for i, ln in enumerate(lines[:end_answers]):
        m = re.match(r"^##\s+[一二三四五]、(.+?)（(\d+)\s*分）", ln)
        if m:
            name = m.group(1)
            sid = next(s for s, n, _ in EXAM_SUBJECTS if n == name)
            sections.append((i, sid, name))
    assert len(sections) == 5, sections

    issues: list[str] = []
    # --- answer quick-reference tables ---
    table_ans: dict[str, dict[int, dict]] = {sid: {} for sid, _, _ in EXAM_SUBJECTS}
    for i, ln in enumerate(lines):
        m = re.match(r"^####\s+(语文|数学|英语|物理|自然科学)（100 分）", ln)
        if not m:
            continue
        sid = next(s for s, n, _ in EXAM_SUBJECTS if n == m.group(1))
        j = i + 1
        while j < len(lines) and not lines[j].startswith("#"):
            row = lines[j].strip()
            if row.startswith("|"):
                cells = [c.strip() for c in row.strip("|").split("|")]
                if len(cells) >= 4 and cells[0].isdigit() and re.fullmatch(r"[A-D]", cells[1]):
                    num = int(cells[0])
                    table_ans[sid][num] = {
                        "answer": cells[1],
                        "score": int(cells[2]),
                        "source": cells[3],
                    }
            j += 1
    # --- per-question explanations ---
    expl: dict[str, dict[int, dict]] = {sid: {} for sid, _, _ in EXAM_SUBJECTS}
    details_start = next(i for i, ln in enumerate(lines) if ln.strip() == "### 二、每题解析")
    cur_sid = None
    for ln in lines[details_start:]:
        m = re.match(r"^####\s+(语文|数学|英语|物理|自然科学)\s*$", ln)
        if m:
            cur_sid = next(s for s, n, _ in EXAM_SUBJECTS if n == m.group(1))
            continue
        m = re.match(r"^(\d+)\.\s+\*\*([A-D])\*\*（([A-Z]{2}-\d{3})，(\d+)\s*分）：(.*)$", ln.strip())
        if m and cur_sid:
            num = int(m.group(1))
            expl[cur_sid][num] = {
                "answer": m.group(2),
                "source": m.group(3),
                "score": int(m.group(4)),
                "explain": strip_md(m.group(5).strip()),
            }

    out_subjects = []
    for si, (start, sid, name) in enumerate(sections):
        stop = sections[si + 1][0] if si + 1 < len(sections) else end_answers
        prefix = next(p for s, _, p in EXAM_SUBJECTS if s == sid)
        hs = [i for i in range(start, stop) if re.match(r"^###\s+", lines[i])]
        if len(hs) != 8:
            issues.append(f"exam {sid}: expected 8 questions, got {len(hs)}")
        qs_out = []
        prev_passage = ""
        for qn, h in enumerate(hs, start=1):
            m = re.match(r"^###\s+(\d+)\.（(\d+)\s*分）(.*)$", lines[h].strip())
            if not m:
                raise ValueError(f"bad exam header: {lines[h]!r}")
            num, score, topic = int(m.group(1)), int(m.group(2)), m.group(3).strip()
            if num != qn:
                issues.append(f"exam {sid}: question number {num} out of order (expected {qn})")
            nxt = hs[qn] if qn < len(hs) else stop
            block = [ln for ln in lines[h + 1:nxt] if ln.strip() != "---"]
            opt_start = next((k for k, l in enumerate(block) if re.match(r"^\s*A\.\s", l)), None)
            if opt_start is None:
                raise ValueError(f"exam {sid} q{num}: no options")
            pre = split_exam_preamble(block[:opt_start])
            opt_lines = [l for l in block[opt_start:] if l.strip()]
            options = split_options("\n".join(opt_lines))

            plain = [strip_md(x) for x in pre["plain"] if not (x.startswith("**") and x.endswith("**"))]
            quote = [strip_md(x) for x in pre["quote"]]
            if sid == "chinese":
                if qn in (1, 2, 3, 4):
                    question, passage = "\n".join(plain), ""
                elif qn == 5:
                    intro_re = re.compile(r"^阅读下面的文言短文，完成第\s*5\s*题。?$")
                    question = "\n".join(x for x in plain if not intro_re.match(x))
                    passage = "\n".join(quote)
                elif qn == 6:
                    intro_re = re.compile(r"^阅读上面的文言短文，完成第\s*6\s*题。?$")
                    question = "\n".join(x for x in plain if not intro_re.match(x))
                    passage = prev_passage
                elif qn == 7:
                    intro_re = re.compile(r"^阅读下面的散文《后座》，完成第\s*7\s*题。?$")
                    question = "\n".join(x for x in plain if not intro_re.match(x))
                    passage = "\n".join(quote)
                elif qn == 8:
                    question = "\n".join(plain + quote)
                    passage = ""
                else:
                    raise ValueError(f"unexpected chinese q{qn}")
            elif sid == "english":
                if qn in (1, 2, 3, 4):
                    question, passage = "\n".join(plain), ""
                elif qn == 5:
                    # [instruction, short cloze passage]
                    question = plain[0]
                    passage = "\n".join(plain[1:])
                elif qn == 6:
                    intro_re = re.compile(r"^阅读\s*Passage\s*A[，,].*第\s*6\s*题。?$")
                    rest = [x for x in plain if not intro_re.match(x)]
                    question = rest[-1]
                    passage = "\n".join(rest[:-1])
                elif qn == 7:
                    intro_re = re.compile(r"^根据上面的\s*Passage\s*A[，,].*第\s*7\s*题。?$")
                    question = "\n".join(x for x in plain if not intro_re.match(x))
                    passage = prev_passage
                elif qn == 8:
                    question, passage = "\n".join(plain), ""
                else:
                    raise ValueError(f"unexpected english q{qn}")
            else:
                question, passage = "\n".join(plain), ""
                if quote:
                    issues.append(f"exam {sid} q{num}: unexpected quote ignored")
            if passage:
                prev_passage = passage

            t = table_ans[sid].get(num)
            e = expl[sid].get(num)
            if not t or not e:
                raise ValueError(f"exam {sid} q{num}: missing answer table or explanation")
            if t["score"] != score or e["score"] != score:
                issues.append(f"exam {sid} q{num}: score mismatch header={score} table={t['score']} expl={e['score']}")
            if t["answer"] != e["answer"]:
                issues.append(f"exam {sid} q{num}: answer mismatch table={t['answer']} expl={e['answer']}")
            q = {
                "id": f"{prefix}-A{num:02d}",
                "question": question,
                "passage": passage,
                "options": options,
                "answer": "ABCD".index(t["answer"]),
                "explain": e["explain"],
                "score": score,
            }
            q["_source"] = t["source"]
            qs_out.append(q)
        total = sum(q["score"] for q in qs_out)
        if total != 100:
            issues.append(f"exam {sid}: total score {total} != 100")
        if [q["score"] for q in qs_out] != [10] * 6 + [20] * 2:
            issues.append(f"exam {sid}: score pattern {[q['score'] for q in qs_out]}")
        # check source mapping against statement in exam header table
        sources_header = {}
        for ln in lines[:end_answers]:
            if ln.strip().startswith("|"):
                cells = [c.strip() for c in ln.strip().strip("|").split("|")]
                if cells and cells[0] == name and len(cells) >= 2:
                    sources_header = dict(zip(range(1, 9), re.findall(r"[A-Z]{2}-\d{3}", cells[1])))
        for qn, q in enumerate(qs_out, start=1):
            if sources_header.get(qn) and sources_header[qn] != q["_source"]:
                issues.append(f"exam {sid} q{qn}: source header {sources_header[qn]} != answer table {q['_source']}")
        out_subjects.append({"id": sid, "name": name, "questions": qs_out})
    exam = {
        "version": 1,
        "title": "2009 年春季期中考试 A 卷",
        "date": "2009-04-19",
        "subjects": out_subjects,
    }
    return {"exam": exam, "issues": issues}


def split_exam_preamble(lines: list[str]) -> dict:
    """Split exam block lines (before options) into meta / plain / blockquote chunks."""
    meta: list[str] = []
    quote: list[str] = []
    plain: list[str] = []
    for raw in lines:
        s = raw.strip()
        if not s or s == "---":
            continue
        if s.startswith(">"):
            c = s[1:].strip()
            if not c:
                continue
            if c.startswith("说明："):
                meta.append(c)
            else:
                quote.append(c)
        else:
            if s.startswith("说明："):
                meta.append(s)
            else:
                plain.append(s)
    return {"meta": meta, "quote": quote, "plain": plain}


def exam_debug(path: Path) -> None:
    lines = read_text(path).splitlines()
    sections = []
    for i, ln in enumerate(lines):
        m = re.match(r"^##\s+[一二三四五]、(.+?)（(\d+)\s*分）", ln)
        if m:
            sections.append((i, m.group(1), int(m.group(2))))
    end = next(i for i, ln in enumerate(lines) if ln.startswith("## 参考答案与解析"))
    for si, (start, name, total) in enumerate(sections):
        stop = sections[si + 1][0] if si + 1 < len(sections) else end
        hs = [i for i in range(start, stop) if re.match(r"^###\s+", lines[i])]
        for hi, h in enumerate(hs):
            nxt = hs[hi + 1] if hi + 1 < len(hs) else stop
            block = lines[h + 1:nxt]
            opt_start = next((k for k, l in enumerate(block) if re.match(r"^\s*A\.\s", l)), len(block))
            pre = split_exam_preamble(block[:opt_start])
            print("=" * 10, name, lines[h].strip())
            print("  META:", pre["meta"])
            print("  QUOTE:", pre["quote"])
            print("  PLAIN:", pre["plain"])
            for l in block[opt_start:]:
                if l.startswith(">") or not l.strip():
                    continue
                print("  OPT?:", l[:100])


def validate_exam_against_bank(exam: dict, bank: dict) -> tuple[list[str], list[str]]:
    """Cross-check exam items against their bank sources; report diffs as info."""
    issues: list[str] = []
    diffs: list[str] = []
    by_id = {q["id"]: q for q in bank["questions"]}
    for subj in exam["subjects"]:
        for q in subj["questions"]:
            src = by_id[q["_source"]]
            if "ABCD"[q["answer"]] != "ABCD"[src["answer"]]:
                issues.append(f"{q['id']}: answer {'ABCD'[q['answer']]} != source {src['id']} answer {'ABCD'[src['answer']]}")
            if q["options"] != src["options"]:
                diffs.append(f"{q['id']} options differ from {src['id']}")
            if q["question"] != src["question"]:
                diffs.append(f"{q['id']} question differs from {src['id']}")
            if bool(q["passage"]) != bool(src["passage"]):
                diffs.append(f"{q['id']} passage presence differs from {src['id']}")
    return issues, diffs


def build_quiz_en(bank: dict, exam: dict) -> tuple[dict, list[str]]:
    """Build data/i18n/quiz_en.json content; requires exam questions to still carry _source."""
    out: dict[str, str] = {}
    issues: list[str] = []
    for sid in bank["subjects"]:
        out[f"quiz.subject.{sid}"] = SUBJECT_NAMES_EN[sid]
    bank_by_id = {}
    for q in bank["questions"]:
        qid = q["id"]
        bank_by_id[qid] = q
        t = EN_BANK.get(qid)
        if not t:
            issues.append(f"quiz_en: missing translation entry for {qid}")
            continue
        qtext = t.get("q")
        if qtext is None and q["subject"] == "english":
            qtext = q["question"]
        if not qtext:
            issues.append(f"quiz_en: missing question translation for {qid}")
            continue
        out[f"quiz.{qid}.q"] = qtext
        opts = t.get("o")
        if opts is None and q["subject"] == "english":
            opts = q["options"]
        if not opts or len(opts) != 4:
            issues.append(f"quiz_en: bad options translation for {qid}")
            continue
        for i, opt in enumerate(opts):
            out[f"quiz.{qid}.o{i}"] = opt
        e = t.get("e")
        if not e:
            issues.append(f"quiz_en: missing explanation translation for {qid}")
        else:
            out[f"quiz.{qid}.e"] = e
        if q["passage"]:
            p = None
            if "p_key" in t:
                p = EN_PASSAGES.get(t["p_key"])
                if p is None:
                    issues.append(f"quiz_en: unknown passage key {t['p_key']} for {qid}")
            elif "p" in t:
                p = t["p"]
            elif q["subject"] == "english":
                p = q["passage"]
            if not p:
                issues.append(f"quiz_en: missing passage translation for {qid}")
            else:
                out[f"quiz.{qid}.p"] = p
        elif "p_key" in t or "p" in t:
            issues.append(f"quiz_en: unexpected passage translation for {qid}")

    for subj in exam["subjects"]:
        for q in subj["questions"]:
            qid = q["id"]
            src_id = q.get("_source")
            if not src_id:
                issues.append(f"quiz_en: exam {qid} lost _source")
                continue
            src = bank_by_id[src_id]
            t = EN_BANK.get(src_id, {})
            ov = EN_MID_OVERRIDE.get(qid, {})
            qtext = ov.get("q", t.get("q"))
            if qtext is None and src["subject"] == "english":
                qtext = q["question"]
            if not qtext:
                issues.append(f"quiz_en: missing exam question translation for {qid}")
                continue
            out[f"mid.{qid}.q"] = qtext
            opts = t.get("o")
            if opts is None and src["subject"] == "english":
                opts = src["options"]
            if not opts or len(opts) != 4:
                issues.append(f"quiz_en: bad exam options translation for {qid}")
                continue
            for i, opt in enumerate(opts):
                out[f"mid.{qid}.o{i}"] = opt
            e = EN_MID_E.get(qid)
            if not e:
                issues.append(f"quiz_en: missing exam explanation translation for {qid}")
            else:
                out[f"mid.{qid}.e"] = e
            if q["passage"]:
                p = None
                if "p" in ov:
                    p = ov["p"]
                elif "p_key" in ov:
                    p = EN_PASSAGES.get(ov["p_key"])
                elif "p_key" in t:
                    p = EN_PASSAGES.get(t["p_key"])
                elif src["subject"] == "english":
                    p = q["passage"]
                if not p:
                    issues.append(f"quiz_en: missing exam passage translation for {qid}")
                else:
                    out[f"mid.{qid}.p"] = p
            elif "p" in ov or "p_key" in ov:
                issues.append(f"quiz_en: unexpected exam passage translation for {qid}")
    return out, issues


def validate_quiz_en(en: dict, bank: dict, exam: dict) -> list[str]:
    issues: list[str] = []
    expected: dict[str, str] = {}
    for sid in bank["subjects"]:
        expected[f"quiz.subject.{sid}"] = SUBJECT_NAMES_EN[sid]
    bank_by_id = {q["id"]: q for q in bank["questions"]}
    for q in bank["questions"]:
        for suf in ("q", "o0", "o1", "o2", "o3", "e"):
            expected[f"quiz.{q['id']}.{suf}"] = ""
        if q["passage"]:
            expected[f"quiz.{q['id']}.p"] = ""
    for subj in exam["subjects"]:
        for q in subj["questions"]:
            for suf in ("q", "o0", "o1", "o2", "o3", "e"):
                expected[f"mid.{q['id']}.{suf}"] = ""
            if q["passage"]:
                expected[f"mid.{q['id']}.p"] = ""
    missing = sorted(set(expected) - set(en))
    extra = sorted(set(en) - set(expected))
    if missing:
        issues.append(f"quiz_en: {len(missing)} missing keys, e.g. {missing[:8]}")
    if extra:
        issues.append(f"quiz_en: {len(extra)} unexpected keys, e.g. {extra[:8]}")
    empty = sorted(k for k, v in en.items() if not isinstance(v, str) or not v.strip())
    if empty:
        issues.append(f"quiz_en: {len(empty)} empty/non-string values, e.g. {empty[:8]}")
    # CJK check: allowed only in the Chinese subject (language content) and a few English
    # questions that quote the Chinese sentence to be translated.
    cjk_re = re.compile(r"[\u4e00-\u9fff]")
    allowed_cjk_prefixes = ("quiz.CH-", "mid.CH-")
    bad_cjk = []
    for k, v in en.items():
        if k.startswith(allowed_cjk_prefixes):
            continue
        if k in ("quiz.EN-035.q", "quiz.EN-036.q", "quiz.EN-037.q", "quiz.EN-038.q", "quiz.EN-035.e", "quiz.EN-036.e", "quiz.EN-037.e", "quiz.EN-038.e"):
            continue
        if cjk_re.search(v):
            bad_cjk.append(k)
    if bad_cjk:
        issues.append(f"quiz_en: {len(bad_cjk)} keys with CJK outside Chinese subject: {bad_cjk[:10]}")
    return issues


def write_json(path: Path, obj: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(obj, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--debug", action="store_true", help="print parsed summary")
    ap.add_argument("--exam-debug", action="store_true", help="print exam preamble classification")
    ap.add_argument("--no-write", action="store_true", help="parse and validate only")
    args = ap.parse_args()
    if args.exam_debug:
        exam_debug(SRC / EXAM_FILE)
        return 0
    res = load_bank()
    bank = res["bank"]
    exam_res = parse_exam(SRC / EXAM_FILE)
    exam = exam_res["exam"]
    issues = res["issues"] + exam_res["issues"]
    exam_issues, exam_diffs = validate_exam_against_bank(exam, bank)
    issues += exam_issues

    # Structural self-checks.
    qids = [q["id"] for q in bank["questions"]]
    if len(qids) != 170:
        issues.append(f"bank: expected 170 questions, got {len(qids)}")
    if len(set(qids)) != len(qids):
        issues.append("bank: duplicate ids")
    for q in bank["questions"]:
        if len(q["options"]) != 4:
            issues.append(f"{q['id']}: {len(q['options'])} options")
        if q["answer"] not in (0, 1, 2, 3):
            issues.append(f"{q['id']}: answer {q['answer']} out of range")
        if not isinstance(q["time"], int) or q["time"] <= 0:
            issues.append(f"{q['id']}: bad time {q['time']}")
    exam_ids = []
    for s in exam["subjects"]:
        if len(s["questions"]) != 8:
            issues.append(f"exam {s['id']}: expected 8 questions")
        if [q["score"] for q in s["questions"]] != [10] * 6 + [20] * 2:
            issues.append(f"exam {s['id']}: unexpected score pattern")
        if sum(q["score"] for q in s["questions"]) != 100:
            issues.append(f"exam {s['id']}: score total != 100")
        for q in s["questions"]:
            exam_ids.append(q["id"])
            if len(q["options"]) != 4:
                issues.append(f"{q['id']}: {len(q['options'])} options")
            if q["answer"] not in (0, 1, 2, 3):
                issues.append(f"{q['id']}: answer out of range")
    if len(exam_ids) != 40 or len(set(exam_ids)) != 40:
        issues.append(f"exam: expected 40 unique ids, got {len(exam_ids)}/{len(set(exam_ids))}")

    quiz_en, en_build_issues = build_quiz_en(bank, exam)
    issues += en_build_issues
    en_issues = validate_quiz_en(quiz_en, bank, exam)
    issues += en_issues

    print(f"bank: {len(bank['questions'])} questions")
    for subject in bank["subjects"]:
        qs = [q for q in bank["questions"] if q["subject"] == subject]
        lv = {i: sum(1 for q in qs if q["level"] == i) for i in (1, 2, 3)}
        print(f"  {subject}: {len(qs)}  levels={lv}  passage={sum(1 for q in qs if q['passage'])}")
    print(f"exam: {sum(len(s['questions']) for s in exam['subjects'])} questions, "
          f"total={sum(q['score'] for s in exam['subjects'] for q in s['questions'])}")
    print(f"quiz_en: {len(quiz_en)} keys")
    if exam_diffs:
        print("exam-vs-bank diffs:")
        for d in exam_diffs:
            print("  *", d)
    if issues:
        print("ISSUES:")
        for it in issues:
            print("  -", it)
    if args.debug:
        for q in bank["questions"]:
            print(json.dumps(q, ensure_ascii=False))

    # Strip internal-only keys before writing.
    for s in exam["subjects"]:
        for q in s["questions"]:
            q.pop("_source", None)
    if not args.no_write:
        write_json(ROOT / "data" / "quiz_bank.json", bank)
        write_json(ROOT / "data" / "exam_midterm.json", exam)
        write_json(ROOT / "data" / "i18n" / "quiz_en.json", quiz_en)
        print("wrote data/quiz_bank.json, data/exam_midterm.json, data/i18n/quiz_en.json")
    return 1 if issues else 0


if __name__ == "__main__":
    raise SystemExit(main())
