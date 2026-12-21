# -*- coding: utf-8 -*-
"""五卷剧情文案 -> data/dialogues/chapter_vol1..5.json
用法：python tools/import_story.py [剧本目录]
剧本目录默认 C:/Users/admin/Desktop/剧情问题/03-AI意见-写这里/完整剧情文案（只读参考）。
规则：
  - 按原场景（c2_01..c5_09 / fin_*）拆分；场景内按 ### / #### 小节再拆成子场景 <orig>_01、<orig>_02...
  - 说话人中文名 -> character id；内心 -> think=true
  - 选项框 > **【选项】** 下的 > N. 解析为 choice（text / reply / effect）
  - 分支小节自动加 cond（苏晴/林岳心结、fin_01 四分支）
  - 元数据行（地点/出场/本场作用/转场/状态/flag 等）不进入对白
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = sys.argv[1] if len(sys.argv) > 1 else r"C:/Users/admin/Desktop/剧情问题/03-AI意见-写这里/完整剧情文案"
OUT = os.path.join(ROOT, "data", "dialogues")

SPEAKERS = {
    "林昼": "lin_zhou", "夏栀": "xia_zhi", "顾清岚": "gu_qinglan", "周航": "zhou_hang",
    "陈立": "chen_li", "林岳": "lin_yue", "苏晴": "su_qing", "钟怀远": "zhong_huaiyuan",
    "方岚": "fang_lan", "高远": "gao_yuan", "许闻": "xu_wen", "沈砚": "shen_yan",
    "夏棠": "xia_tang", "沈遥": "shen_yao", "顾清晏": "gu_qingyan", "高小满": "gao_xiaoman",
    "门卫老周": "guard_zhou", "小卖部王姐": "wang_jie", "王姐": "wang_jie", "食堂张阿姨": "aunt_zhang",
    "教导主任": "dean", "下棋大爷": "chess_uncle",
    "同学甲": "student_a", "同学乙": "student_b", "同学丙": "student_c",
    "梁老师": "teacher_liang", "梁素梅": "teacher_liang",
    "温老师": "teacher_wen", "温可欣": "teacher_wen", "Miss Wen": "teacher_wen",
    "鲁老师": "teacher_lu", "鲁志强": "teacher_lu", "唐老师": "teacher_tang", "唐文静": "teacher_tang",
    "研究员甲": "researcher_a", "研究员乙": "researcher_b",
    "倒影·林昼": "reflection_linzhou", "镜中的苏晴": "mirror_su_qing", "镜中的林岳": "mirror_lin_yue",
    "镜中的夏栀": "mirror_xia_zhi", "舞台上的夏栀": "stage_xia_zhi",
    "林昼\"": "mirror_lin_zhou", "“林昼”": "mirror_lin_zhou", "\"林昼\"": "mirror_lin_zhou",
    "女生": "npc_girl", "班长": "npc_monitor", "售货员": "npc_sales", "警察": "police",
    "校方": "school_staff", "夏栀的阿姨": "xia_aunt", "小女孩": "npc_child",
    "摊主": "npc_vendor", "路人": "npc_vendor", "？？？": "???", "???": "???",
}
META_NAMES = {"地点", "出场", "本场作用", "日期", "状态", "本场转场", "本场转场 / 状态", "转场", "flag",
              "状态变化", "触发", "本卷写作约定", "本卷新增/使用的变量（建议）", "写手", "依据", "接续",
              "卷主题", "卷末状态", "本卷场景", "本场转场 / 状态"}
BRANCH_RE = re.compile(r"^(#{3,4})\s+(.*)$")
SCENE1_RE = re.compile(r"^##\s+(c2_\d+)\b[·\s]*(.*)$")
SCENE2_RE = re.compile(r"^###\s+场景\s+(c3_\d+)\b[·\s]*(.*)$")
SCENE3_RE = re.compile(r"^###\s+场景\s+(c4_\d+)\b[·\s]*(.*)$")
SCENE4_RE = re.compile(r"^##\s+(c5_\d+[a-z]?)\b[·\s]*(.*)$")
SCENE5_RE = re.compile(r"^##\s+(fin_\d+[a-z_]*)\b[·\s]*(.*)$")
SUB_RE = re.compile(r"^(#{3,4})\s+(.*)$")
SP_RE = re.compile(r"^\s*(?:>\s*)?\*\*([^*]+?)\*\*\s*(?:[（(]([^）)]*)[）)])?\s*[：:]\s*(.*)$")
SP_NOC_RE = re.compile(r"^\s*(?:>\s*)?\*\*([^*]+?)\*\*\s*[（(]([^）)]*)[）)]\s*$")
NARR_RE = re.compile(r"^\s*[（(](旁白|画面|音效|画面·[^）)]*)[）)]\s*(.*)$")
CHOICE_HDR_RE = re.compile(r"^\s*>\s*\*\*【选项】\*\*")
OPT_RE = re.compile(r"^\s*>\s*(\d+)\.\s*(.*)$")
NOTE_RE = re.compile(r"^\s*>\s*(.*)$")


def strip_md(s: str) -> str:
    s = s.replace("**", "")
    s = s.replace("`", "")
    return s.strip()


def strip_quotes(s: str) -> str:
    s = s.strip()
    pairs = [("「", "」"), ("“", "”"), ('"', '"'), ("『", "』")]
    changed = True
    while changed:
        changed = False
        for a, b in pairs:
            if s.startswith(a) and s.endswith(b) and len(s) >= 2:
                s = s[len(a):len(s) - len(b)].strip()
                changed = True
    return s


def clean_narr(s: str) -> str:
    s = strip_md(s)
    s = s.replace("（画面）", "").replace("（音效）", "【音效】")
    return s.strip()


def parse_effect(text: str):
    """从选项效果的【...】文本中解析 effect 与剩余文本。返回 (effect, flags, remarks)"""
    eff = {}
    flags = []
    remarks = []
    # 收集【...】段
    parts = re.findall(r"【([^】]*)】", text)
    rest = re.sub(r"【[^】]*】", "", text).strip()
    # 去掉尾部省略号
    rest = re.sub(r"[…\.]{2,}$", "", rest).strip()
    rest = rest.strip("。；; ")
    for raw in parts:
        p = strip_md(raw)
        # 跳过“效果：”前缀
        p = re.sub(r"^(效果|后果)[：:]", "", p)
        if not any(k in p for k in ["好感", "信任", "flag", "IQ", "EQ", "精力", "锁定", "上限", "封顶",
                                    "林岳", "苏晴", "顾清岚", "夏栀", "周航", "沈砚", "林昼", "父母"]):
            remarks.append(p)
            continue
        # flags
        for m in re.finditer(r"flag\s*`([a-zA-Z0-9_]+)`", p):
            flags.append(m.group(1))
        # 心结 → 100 锁定
        for who, key, flag in [("苏晴", "su_qing", "mom_heart_unlocked"), ("林岳", "lin_yue", "dad_heart_unlocked")]:
            if who in p and re.search(r"→\s*100|到\s*100|升[至到]\s*100", p) and ("锁定" in p or "心结" in p):
                eff.setdefault("set_affection", {})[key] = 100
                flags.append(flag)
        # 父母好感
        pa = {}
        def addp(k, n):
            pa[k] = pa.get(k, 0) + n
        # 形如 林岳/苏晴好感 +2
        for m in re.finditer(r"(林岳|苏晴)(?:/|、)(林岳|苏晴)(?:好感)?\s*\+\s*(\d+)", p):
            addp("lin_yue" if "林岳" in (m.group(1), m.group(2)) else "su_qing", int(m.group(3)))
            if "林岳" in (m.group(1), m.group(2)) and "苏晴" in (m.group(1), m.group(2)):
                addp("su_qing", int(m.group(3)))
        # 形如 林岳 +5；苏晴 +5 / 林岳好感 +2（≤80）
        for m in re.finditer(r"(林岳|苏晴)(?:好感)?\s*([+＋])\s*(\d+)", p):
            addp("lin_yue" if m.group(1) == "林岳" else "su_qing", int(m.group(3)))
        # 父母好感 +1
        for m in re.finditer(r"父母(?:好感)?\s*\+\s*(\d+)", p):
            addp("lin_yue", int(m.group(1)))
            addp("su_qing", int(m.group(1)))
        if pa:
            eff["parent_aff"] = pa
        # 队友/伙伴好感信任
        af = {}
        for cname, cid in [("顾清岚", "gu_qinglan"), ("夏栀", "xia_zhi"), ("周航", "zhou_hang"), ("沈砚", "shen_yan")]:
            for m in re.finditer(cname + r"(?:好感|信任)?\s*\+\s*(\d+)", p):
                af[cid] = af.get(cid, 0) + int(m.group(1))
        if af:
            eff["affection"] = af
        # 林昼属性
        st = {}
        for m in re.finditer(r"林昼\s*(IQ|EQ|精力)\s*([+-]?\s*\d+)", p):
            key = {"IQ": "iq", "EQ": "eq", "精力": "energy"}[m.group(1)]
            st[key] = st.get(key, 0) + int(m.group(2).replace(" ", ""))
        if st:
            eff["stat"] = st
        # 其他提醒（如 苏晴警觉 +1）
        if "警觉" in p:
            remarks.append(p)
    if flags:
        if len(flags) == 1 and "flags" not in eff:
            eff["flag"] = flags[0]
        else:
            eff["flags"] = flags
            eff.pop("flag", None)
    if eff.get("flag") in flags and "flags" in eff:
        eff.pop("flag")
    return eff, rest


def add_dialogue_line(lines, spk, text, think=False, cue=""):
    text = strip_quotes(strip_md(text))
    if text == "":
        return
    # 电话/通讯器/门外/门内/回声 等舞台提示保留为前缀
    if cue in ("电话", "通讯器", "电话，压得很低", "通讯器，声音有些失真", "声音", "声音，很远", "回声", "回声，很轻", "低语", "短信"):
        text = "（%s）%s" % (cue.split("，")[0], text)
    ln = {"speaker": spk, "text": text}
    if think:
        ln["think"] = True
    lines.append(ln)


def parse_block(lines_md, orig_id, seq, heading, warnings):
    """解析一个小节 -> (scene_dict, extra)"""
    lines = []
    i = 0
    n = len(lines_md)
    while i < n:
        raw = lines_md[i]
        s = raw.strip()
        if not s or s == "---":
            i += 1
            continue
        if CHOICE_HDR_RE.match(raw):
            # 收集接下来的 > N. 选项（以及可能的说明）
            opts = []
            j = i + 1
            while j < n:
                r2 = lines_md[j]
                if OPT_RE.match(r2):
                    rawopt = OPT_RE.match(r2).group(2).strip()
                    # 去掉行尾续行（下一行以 >  2 空格开头且不是选项/标题）
                    while j + 1 < n and lines_md[j + 1].strip().startswith(">") and not OPT_RE.match(lines_md[j + 1]) \
                            and not CHOICE_HDR_RE.match(lines_md[j + 1]) and not lines_md[j + 1].strip().startswith("> **"):
                        j += 1
                        rawopt += " " + lines_md[j].strip()[1:].strip()
                    # 解析选项
                    if "→" in rawopt:
                        left, right = rawopt.split("→", 1)
                    elif "->" in rawopt:
                        left, right = rawopt.split("->", 1)
                    else:
                        left, right = rawopt, ""
                    ctext = strip_quotes(strip_md(left).strip().rstrip("。"))
                    eff, reply = parse_effect(right)
                    reply = strip_quotes(strip_md(reply))
                    reply = reply.replace('"', "")
                    reply = re.sub(r"^[：:]\s*", "", reply).strip()
                    ch = {"text": ctext}
                    if reply and reply not in ("继续正文", "继续正文。", "仍进入下文", "仍进入下文。"):
                        ch["reply"] = reply
                    if eff:
                        ch["effect"] = eff
                    opts.append(ch)
                    j += 1
                elif raw_r_empty(lines_md, j):
                    j += 1
                else:
                    break
            if opts:
                lines.append({"choice": opts})
            else:
                warnings.append("%s: choice block with no options at line %d" % (orig_id, i))
            i = j
            continue
        m = SP_RE.match(raw)
        if m:
            name = strip_md(m.group(1)).strip()
            cue = (m.group(2) or "").strip()
            text = m.group(3).strip()
            if name in META_NAMES:
                i += 1
                continue
            if "分支" in name or "结算" in name or name.startswith("本") or name.startswith("状态") or name.startswith("flag") or name.startswith("【"):
                i += 1
                continue
            if name in SPEAKERS:
                sid = SPEAKERS[name]
                add_dialogue_line(lines, sid, text, think=("内心" in cue), cue=cue)
            else:
                warnings.append("%s: unknown speaker '%s' at: %s" % (orig_id, name, s[:60]))
            i += 1
            continue
        m = SP_NOC_RE.match(raw)
        if m:
            name = strip_md(m.group(1)).strip()
            cue = (m.group(2) or "").strip()
            if name in SPEAKERS and cue:
                add_dialogue_line(lines, "narration", "%s%s。" % (name, cue))
            i += 1
            continue
        m = NARR_RE.match(raw)
        if m:
            tag = m.group(1)
            text = m.group(2).strip()
            if text:
                if tag.startswith("音效"):
                    lines.append({"speaker": "narration", "text": "【音效】" + strip_quotes(strip_md(text))})
                else:
                    lines.append({"speaker": "narration", "text": clean_narr(text)})
            i += 1
            continue
        if s.startswith("###") or s.startswith("####"):
            i += 1
            continue
        if s.startswith(">"):
            # 引用块：可能是电话/短信（**名字**：）、信件、备注
            body = s.lstrip(">").strip()
            if not body or body.startswith("**"):
                m2 = SP_RE.match(raw)
                if m2:
                    name = strip_md(m2.group(1)).strip()
                    cue = (m2.group(2) or "").strip()
                    text = m2.group(3).strip()
                    if name in SPEAKERS:
                        add_dialogue_line(lines, SPEAKERS[name], text, think=("内心" in cue), cue=cue)
                        i += 1
                        continue
                # 【判定】之类：跳过
                i += 1
                continue
            if body.startswith("「") or body.startswith("“") or body.startswith("林昼：") or body.startswith("——"):
                b = body
                if b.startswith("「") and not b.endswith("」"):
                    b = b + "」"
                lines.append({"speaker": "narration", "text": strip_md(b)})
                i += 1
                continue
            # 其他引用：信件/公告/便签
            if body.startswith("**") is False and len(body) > 4 and not body.startswith("接续") and not body.startswith("本卷"):
                # 信件/公告：去掉引号
                bb = strip_md(body)
                if bb.endswith("」") or bb.startswith("「") or bb.startswith("近日") or bb.startswith("林昼"):
                    lines.append({"speaker": "narration", "text": strip_md(bb)})
                elif body.startswith("「"):
                    lines.append({"speaker": "narration", "text": strip_md(bb)})
                else:
                    # 普通引用备注，忽略
                    pass
            i += 1
            continue
        if s.startswith("|") or s.startswith("```") or s.startswith("*第") or s.startswith("*第"):
            i += 1
            continue
        # 纯叙述行（少）：跳过“本场/状态/flag/转场/写手备注”等说明
        if any(s.startswith(k) for k in ["**地点**", "**出场**", "**本场", "**日期**", "**flag**", "flag ", "本卷", "**本卷", "- ", "> "]):
            i += 1
            continue
        if s.startswith("（以下") or s.startswith("（若") or s.startswith("若 "):
            # 条件说明，跳过（分支由小节/flow 处理）
            i += 1
            continue
        if s in ("**地点**",) or "**地点**" in s or "**出场**" in s or "**本场作用**" in s:
            i += 1
            continue
        if s.startswith("*") and s.endswith("*"):
            i += 1
            continue
        # 其他行：作为旁白保留（但过滤明显的制作备注）
        if re.match(r"^\*\*.*\*\*：", s):
            i += 1
            continue
        if s.startswith("**") and s.endswith("**"):
            i += 1
            continue
        if len(s) > 2 and not s.startswith("【") and not s.startswith("—"):
            lines.append({"speaker": "narration", "text": strip_md(s).replace("（旁白）", "").strip()})
        i += 1
    scene_id = "%s_%02d" % (orig_id, seq)
    return {"id": scene_id, "name": heading or orig_id, "lines": lines}


def raw_r_empty(lines_md, j):
    return j < len(lines_md) and lines_md[j].strip() == ""


def split_subblocks(md_lines):
    """按 ### / #### 标题拆小节（标题行本身作为 name，不进入内容）"""
    blocks = []
    cur_name = ""
    cur = []
    for raw in md_lines:
        m = SUB_RE.match(raw)
        if m:
            if cur or cur_name:
                blocks.append((cur_name, cur))
            cur_name = strip_md(m.group(2)).strip()
            cur = []
        else:
            cur.append(raw)
    if cur or cur_name:
        blocks.append((cur_name, cur))
    return blocks


def branch_cond(orig, heading):
    h = heading or ""
    # 苏晴心结（c3_02）
    if orig == "c3_02":
        if "分支 A" in h or "完整心结" in h or "≥ 80" in h or "≥80" in h:
            return {"aff_gte": {"su_qing": 80}}
        if "分支 B" in h or "短版本" in h or "< 80" in h or "<80" in h:
            return {"aff_lt": {"su_qing": 80}}
    # 林岳心结（c4_02）
    if orig == "c4_02":
        if "完整心结" in h or "≥ 80" in h or "≥80" in h:
            return {"aff_gte": {"lin_yue": 80}}
        if "短版本" in h or "< 80" in h or "<80" in h:
            return {"aff_lt": {"lin_yue": 80}}
    # 终章 11/1 四分支
    if orig.startswith("fin_01"):
        if "分支 A" in h:
            return {"all": [{"aff_gte": {"lin_yue": 100}}, {"aff_gte": {"su_qing": 100}}]}
        if "分支 B" in h:
            return {"all": [{"aff_gte": {"lin_yue": 100}}, {"aff_lt": {"su_qing": 100}}]}
        if "分支 C" in h:
            return {"all": [{"aff_gte": {"su_qing": 100}}, {"aff_lt": {"lin_yue": 100}}]}
        if "分支 D" in h:
            return {"all": [{"aff_lt": {"lin_yue": 100}}, {"aff_lt": {"su_qing": 100}}]}
    return None


def convert_volume(path, vol_idx):
    text = open(path, encoding="utf-8").read()
    raw_lines = text.splitlines()
    # 找到所有原场景起始行
    scene_starts = []
    for idx, raw in enumerate(raw_lines):
        m = None
        if vol_idx == 1:
            m = SCENE1_RE.match(raw)
        elif vol_idx == 2:
            m = SCENE2_RE.match(raw)
        elif vol_idx == 3:
            m = SCENE3_RE.match(raw)
        elif vol_idx == 4:
            m = SCENE4_RE.match(raw)
        elif vol_idx == 5:
            m = SCENE5_RE.match(raw)
        if m:
            scene_starts.append((idx, m.group(1), m.group(2).strip()))
    scenes = []
    warnings = []
    for k, (start, orig, title) in enumerate(scene_starts):
        end = scene_starts[k + 1][0] if k + 1 < len(scene_starts) else len(raw_lines)
        body = raw_lines[start + 1:end]
        blocks = split_subblocks(body)
        seq = 0
        for heading, blines in blocks:
            seq += 1
            sc = parse_block(blines, orig, seq, heading, warnings)
            cond = branch_cond(orig, heading)
            if cond is not None:
                sc["cond"] = cond
            sc["base"] = orig
            if not sc["lines"]:
                # 空小节（纯说明）仍保留？去掉空场景
                continue
            scenes.append(sc)
    return scenes, warnings


def main():
    files = sorted(f for f in os.listdir(SRC) if re.match(r"0[1-5]-.*\.md$", f))
    if len(files) != 5:
        print("WARN files=", files)
    all_warns = []
    for vi, fname in enumerate(files, 1):
        scenes, warns = convert_volume(os.path.join(SRC, fname), vi)
        all_warns.extend(warns)
        out = {
            "id": "chapter_vol%d" % vi,
            "title": "第二章 · 正式生活" if vi == 1 else ("第三章 · 妈妈，我没事" if vi == 2 else ("第四章 · 高考与暑假" if vi == 3 else ("第五章 · 倒计时" if vi == 4 else "终章 · 11月1日与结局"))),
            "volume": vi,
            "scenes": scenes,
        }
        path = os.path.join(OUT, "chapter_vol%d.json" % vi)
        with open(path, "w", encoding="utf-8") as fo:
            json.dump(out, fo, ensure_ascii=False, indent=1)
        nlines = sum(len(s["lines"]) for s in scenes)
        nchoices = sum(1 for s in scenes for l in s["lines"] if "choice" in l)
        print("vol%d: scenes=%d lines=%d choices=%d -> %s" % (vi, len(scenes), nlines, nchoices, os.path.basename(path)))
    print("WARNINGS (%d):" % len(all_warns))
    for w in all_warns[:40]:
        print("  ", w)


if __name__ == "__main__":
    main()
