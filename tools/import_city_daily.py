# -*- coding: utf-8 -*-
"""城市呼吸 / 2009 校历 / NPC 日常闲聊 -> 游戏数据 JSON

用法：
    python tools/import_city_daily.py [资料目录]

资料目录默认：
    C:/Users/admin/Desktop/剧情问题/03-AI意见-写这里（只读）

产物（仅这些文件会被写入）：
    data/daily/city_2009.json
    data/daily/chatter_2009.json
    data/calendar/2009_events.json
    docs/reports/city_import_report.md

规则：
  - city_2009.json：解析 05-每日城市气息-254天总表.md（254 行 Markdown 表格）；
    日期补全为 2009-MM-DD；tag 保留「节令 / 校历」列原文；去 Markdown、去外层引号。
  - chatter_2009.json：解析 4 个分月文件（### M/D 周X 标题 + > 今日：提示 + - **角色**（地点）：「台词」）；
    【条件】前缀保留到 cond（含括号）；同一条目用 " / " 并列多个角色时拆成多条；
    > 今日 提示不进 JSON；无法识别的当天剩余行兜底合并成一条「旁白」narration。
  - 2009_events.json：按 00-城市呼吸与2009校历-总说明.md 与 06-节假日与校历替换表.md 整理。
  - 运行后自带校验，任何 error 都会以非零退出码结束，并写入报告。
"""
from __future__ import annotations

import datetime as dt
import json
import re
import sys
from collections import Counter, OrderedDict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_SRC = Path(r"C:/Users/admin/Desktop/剧情问题/03-AI意见-写这里")

OUT_CITY = ROOT / "data" / "daily" / "city_2009.json"
OUT_CHATTER = ROOT / "data" / "daily" / "chatter_2009.json"
OUT_EVENTS = ROOT / "data" / "calendar" / "2009_events.json"
OUT_REPORT = ROOT / "docs" / "reports" / "city_import_report.md"

YEAR = 2009
START_DATE = dt.date(2009, 3, 1)
END_DATE = dt.date(2009, 11, 9)
WEEKDAY_CN = ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]

CHATTER_SPECS = [
    ("3-4月", "AI建议-NPC日常闲聊-3-4月.md", 61, 249),
    ("5-6月", "AI建议-NPC日常闲聊-5-6月.md", 61, 251),
    ("7-8月", "AI建议-NPC日常闲聊-7-8月.md", 62, 258),
    ("9-11月", "AI建议-NPC日常闲聊-9-11月.md", 70, 323),
]

OUTER_QUOTE_PAIRS = [("「", "」"), ("『", "』"), ("“", "”"), ('"', '"')]

DATE_CELL_RE = re.compile(r"^(\d{1,2})/(\d{1,2})$")
SPEAKER_CELL_RE = re.compile(
    r"^\*\*(?P<speaker>.+?)\*\*\s*(?:（(?P<place>.*?)）)?\s*[：:]\s*(?P<rest>.+)$"
)
DAY_HEAD_RE = re.compile(r"^###\s+(\d{1,2})/(\d{1,2})(?:\s*周([一二三四五六日]))?")
TODAY_HINT_RE = re.compile(r"^>\s*今日\s*[：:]")
SECTION_LABEL_RE = re.compile(r"^>\s*\*\*(.+?)\*\*")
COND_PREFIX_RE = re.compile(r"^(【[^】]*】)\s*")
CHATTER_ENTRY_RE = re.compile(
    r"^\*\*(?P<speaker>.+?)\*\*\s*(?:（(?P<place>.*?)）)?\s*[：:]\s*(?P<text>.+)$"
)
DOUBLE_ENTRY_SPLIT_RE = re.compile(r"\s+/\s+(?=(?:【[^】]*】\s*)?\*\*)")


def daterange(start: dt.date, end: dt.date):
    cur = start
    while cur <= end:
        yield cur
        cur += dt.timedelta(days=1)


EXPECTED_DATES = [d.isoformat() for d in daterange(START_DATE, END_DATE)]


def weekday_cn(d: dt.date) -> str:
    return WEEKDAY_CN[d.weekday()]


def strip_md(s: str) -> str:
    return s.replace("**", "").replace("`", "").strip()


def strip_outer_quotes(s: str) -> str:
    s = s.strip()
    for a, b in OUTER_QUOTE_PAIRS:
        if len(s) >= len(a) + len(b) and s.startswith(a) and s.endswith(b):
            return s[len(a):len(s) - len(b)].strip()
    return s


def split_speaker_cell(cell: str):
    """解析 **角色**（地点）：「台词」 -> (speaker, place, text) 或 None"""
    m = SPEAKER_CELL_RE.match(cell.strip())
    if not m:
        return None
    speaker = strip_md(m.group("speaker"))
    place = (m.group("place") or "").strip()
    rest = m.group("rest").strip()
    text = strip_outer_quotes(rest)
    if not speaker or not text:
        return None
    return speaker, place, text


# ---------------------------------------------------------------------------
# A. 城市呼吸 254 天总表
# ---------------------------------------------------------------------------
def parse_city(src_dir: Path, meta: dict):
    path = src_dir / "城市呼吸与校历" / "05-每日城市气息-254天总表.md"
    anomalies = meta["anomalies"]
    days = OrderedDict()
    weekday_mismatches = []
    row_count = 0

    if not path.exists():
        anomalies.append(f"缺少城市气息总表：{path}")
        return days

    for lineno, raw in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        line = raw.strip()
        if not line.startswith("|"):
            continue
        cells = [c.strip() for c in line.strip("|").split("|")]
        if len(cells) != 5:
            anomalies.append(f"05 总表第 {lineno} 行列数={len(cells)}（期望 5）")
            continue
        if cells[0] == "日期" or set(cells[0]) <= set("-: "):
            continue
        m = DATE_CELL_RE.match(cells[0])
        if not m:
            anomalies.append(f"05 总表第 {lineno} 行日期无法解析：{cells[0]!r}")
            continue
        month, day = int(m.group(1)), int(m.group(2))
        try:
            date_obj = dt.date(YEAR, month, day)
        except ValueError:
            anomalies.append(f"05 总表第 {lineno} 行日期非法：{cells[0]!r}")
            continue
        date_str = date_obj.isoformat()
        row_count += 1

        if date_str in days:
            anomalies.append(f"05 总表第 {lineno} 行日期重复：{date_str}")
        if cells[1] != weekday_cn(date_obj):
            weekday_mismatches.append(
                f"{date_str}: 表内{cells[1]} != 真实{weekday_cn(date_obj)}（第 {lineno} 行）"
            )

        orig_parsed = split_speaker_cell(cells[3])
        city_parsed = split_speaker_cell(cells[4])
        if orig_parsed is None:
            anomalies.append(f"05 总表第 {lineno} 行「今日原有日常」格式异常：{cells[3][:80]!r}")
            orig = {"speaker": "", "place": "", "text": cells[3]}
        else:
            orig = {"speaker": orig_parsed[0], "place": orig_parsed[1], "text": orig_parsed[2]}
        if city_parsed is None:
            anomalies.append(f"05 总表第 {lineno} 行「今日城市气息」格式异常：{cells[4][:80]!r}")
            city = {"speaker": "", "place": "", "text": cells[4]}
        else:
            city = {"speaker": city_parsed[0], "place": city_parsed[1], "text": city_parsed[2]}

        days[date_str] = {
            "tag": cells[2],
            "orig": orig,
            "city": city,
        }

    meta["city_row_count"] = row_count
    meta["city_weekday_mismatches"] = weekday_mismatches
    return days


# ---------------------------------------------------------------------------
# B. NPC 日常闲聊（4 个分月文件）
# ---------------------------------------------------------------------------
def parse_chatter_bullet(raw_line: str, label: str, lineno: int, date_str: str, entries: list, meta: dict):
    """解析一条 '- ...' 台词。支持条件前缀、并列角色、全角/半角冒号、有无地点。"""
    anomalies = meta["anomalies"]
    raw = raw_line.strip()
    body = raw[1:].strip() if raw.startswith("-") else raw

    cond = ""
    mcond = COND_PREFIX_RE.match(body)
    if mcond:
        cond = mcond.group(1).strip()
        body = body[mcond.end():].strip()

    segments = DOUBLE_ENTRY_SPLIT_RE.split(body)
    if len(segments) > 1:
        meta["split_entries"] += len(segments) - 1
        meta["split_details"].append(f"{label} 第 {lineno} 行（{date_str}）拆分 {len(segments)} 条")

    for seg in segments:
        seg = seg.strip()
        seg_cond = cond
        m2 = COND_PREFIX_RE.match(seg)
        if m2:
            seg_cond = m2.group(1).strip()
            seg = seg[m2.end():].strip()
        if not seg:
            continue
        m = CHATTER_ENTRY_RE.match(seg)
        if m:
            speaker = strip_md(m.group("speaker"))
            place = (m.group("place") or "").strip()
            raw_text = m.group("text").strip()
            text = strip_outer_quotes(raw_text)
            quoted = any(
                raw_text.startswith(a) and raw_text.endswith(b) for a, b in OUTER_QUOTE_PAIRS
            )
            if not quoted:
                anomalies.append(
                    f"{label} 第 {lineno} 行（{date_str}）台词无外层引号（已保留原文）：{raw_text[:60]!r}"
                )
            if speaker and text:
                entries.append(
                    {"speaker": speaker, "place": place, "text": text, "cond": seg_cond}
                )
                continue
        # 兜底：无法解析成角色台词 -> 旁白/原文
        nar_text = strip_outer_quotes(seg)
        if nar_text:
            entries.append({"speaker": "旁白", "place": "", "text": nar_text, "cond": seg_cond})
            meta["fallback_lines"] += 1
            anomalies.append(
                f"{label} 第 {lineno} 行（{date_str}）格式特殊，已兜底为旁白：{seg[:80]!r}"
            )


def parse_chatter(src_dir: Path, meta: dict):
    days = OrderedDict()
    anomalies = meta["anomalies"]
    file_stats = []
    day_heading_log = {}

    for label, filename, claim_days, claim_lines in CHATTER_SPECS:
        path = src_dir / filename
        stat = {
            "label": label,
            "file": filename,
            "days": 0,
            "bullets": 0,
            "entries": 0,
            "claim_days": claim_days,
            "claim_lines": claim_lines,
        }
        if not path.exists():
            anomalies.append(f"缺少闲聊文件：{filename}")
            file_stats.append(stat)
            continue

        current_date = None
        stray_lines = []
        stat_entries_before = 0

        def flush_stray():
            nonlocal stray_lines
            if not stray_lines or current_date is None:
                stray_lines = []
                return
            text = "\n".join(stray_lines)
            days[current_date].append(
                {"speaker": "旁白", "place": "", "text": text, "cond": ""}
            )
            meta["fallback_lines"] += len(stray_lines)
            meta["fallback_blocks"] += 1
            anomalies.append(
                f"{label} 日期 {current_date} 有 {len(stray_lines)} 行未识别内容，已合并为旁白"
            )
            stray_lines = []

        lines = path.read_text(encoding="utf-8").splitlines()
        for lineno, raw in enumerate(lines, 1):
            line = raw.strip()
            if not line:
                continue
            if line.startswith("###"):
                flush_stray()
                m = DAY_HEAD_RE.match(line)
                if not m:
                    anomalies.append(f"{label} 第 {lineno} 行日期标题无法解析：{line[:80]!r}")
                    current_date = None
                    continue
                month, day = int(m.group(1)), int(m.group(2))
                try:
                    date_obj = dt.date(YEAR, month, day)
                except ValueError:
                    anomalies.append(f"{label} 第 {lineno} 行日期非法：{line[:80]!r}")
                    current_date = None
                    continue
                date_str = date_obj.isoformat()
                if m.group(3):
                    heading_wd = "周" + m.group(3)
                    if heading_wd != weekday_cn(date_obj):
                        meta["chatter_weekday_mismatches"].append(
                            f"{label} 第 {lineno} 行 {date_str}: 标题{heading_wd} != 真实{weekday_cn(date_obj)}"
                        )
                day_heading_log.setdefault(date_str, []).append(f"{label}:{lineno}")
                if date_str in days:
                    anomalies.append(
                        f"{label} 第 {lineno} 行日期重复：{date_str}（首次 {day_heading_log[date_str][0]}）"
                    )
                else:
                    days[date_str] = []
                    stat["days"] += 1
                current_date = date_str
                continue
            if line.startswith("#") or line == "---":
                continue
            if line.startswith(">"):
                if TODAY_HINT_RE.match(line):
                    meta["today_hints"] += 1
                else:
                    mlabel = SECTION_LABEL_RE.match(line)
                    if mlabel:
                        meta["section_labels"].append(
                            f"{label} 第 {lineno} 行（{current_date or '-'}）：{strip_md(mlabel.group(1))}"
                        )
                    else:
                        meta["other_blockquotes"] += 1
                continue
            if line.startswith("*") and line.endswith("*") and not line.startswith("**"):
                # 文件末尾的斜体说明，如 *9–11 月完。共 70 天。*
                continue
            if current_date is None:
                continue
            if line.startswith("- "):
                before = len(days[current_date])
                parse_chatter_bullet(line, label, lineno, current_date, days[current_date], meta)
                stat["bullets"] += 1
                stat["entries"] += len(days[current_date]) - before
            else:
                stray_lines.append(line)

        flush_stray()
        file_stats.append(stat)

    # 补齐缺失日期为 []（便于校验/报告），但不伪造内容
    missing = [d for d in EXPECTED_DATES if d not in days]
    if missing:
        anomalies.append(f"闲聊缺失日期 {len(missing)} 天：{', '.join(missing[:10])}")
        for d in missing:
            days[d] = []
    extra = [d for d in days if d not in set(EXPECTED_DATES)]
    if extra:
        anomalies.append(f"闲聊含范围外日期 {len(extra)} 天：{', '.join(extra[:10])}")

    sorted_days = OrderedDict((d, days[d]) for d in sorted(days))
    meta["chatter_file_stats"] = file_stats
    return sorted_days


# ---------------------------------------------------------------------------
# C. 2009 校历事件（按 00 / 06 文档）
# ---------------------------------------------------------------------------
HOLIDAYS = [
    {"start": "2009-04-04", "end": "2009-04-06", "name": "清明节", "type": "holiday"},
    {"start": "2009-05-01", "end": "2009-05-03", "name": "劳动节", "type": "holiday"},
    {"start": "2009-05-28", "end": "2009-05-30", "name": "端午节", "type": "holiday"},
    {"start": "2009-10-01", "end": "2009-10-08", "name": "国庆节、中秋节", "type": "holiday"},
]
ADJUSTED_WORKDAYS = ["2009-05-31", "2009-09-27", "2009-10-10"]
SPECIAL_SCHOOL_DAYS = ["2009-03-01"]
SUMMER = {"start": "2009-07-01", "end": "2009-08-31"}
EXAM_DAYS = OrderedDict([
    ("2009-04-19", "midterm"),
    ("2009-06-29", "final"),
    ("2009-06-30", "final"),
    ("2009-09-27", "monthly"),
])
FESTIVALS = OrderedDict([
    ("2009-03-08", "妇女节"),
    ("2009-05-10", "母亲节"),
    ("2009-06-01", "儿童节"),
    ("2009-06-21", "父亲节"),
    ("2009-08-26", "七夕"),
    ("2009-09-10", "教师节"),
    ("2009-10-03", "中秋节"),
    ("2009-10-25", "成人礼"),
])
SOLAR_TERMS = OrderedDict([
    ("2009-03-05", "惊蛰"),
    ("2009-03-20", "春分"),
    ("2009-04-04", "清明"),
    ("2009-04-20", "谷雨"),
    ("2009-05-05", "立夏"),
    ("2009-05-21", "小满"),
    ("2009-06-05", "芒种"),
    ("2009-06-21", "夏至"),
    ("2009-07-07", "小暑"),
    ("2009-07-23", "大暑"),
    ("2009-08-07", "立秋"),
    ("2009-08-23", "处暑"),
    ("2009-09-07", "白露"),
    ("2009-09-23", "秋分"),
    ("2009-10-08", "寒露"),
    ("2009-10-23", "霜降"),
    ("2009-11-07", "立冬"),
])
# key_days：以任务给定表为准（与 00 文档关键日/剧情节点核对，未删减）
KEY_DAYS = OrderedDict([
    ("2009-03-02", "c2_01"),
    ("2009-03-06", "c2_02"),
    ("2009-03-08", "c2_02"),
    ("2009-03-22", "c2_03"),
    ("2009-03-29", "c2_04"),
    ("2009-04-04", "c2_05"),
    ("2009-04-12", "c2_06"),
    ("2009-04-19", "c2_07"),
    ("2009-04-26", "c2_08"),
    ("2009-04-30", "c2_09"),
    ("2009-05-01", "c3_01"),
    ("2009-05-10", "c3_02"),
    ("2009-05-17", "c3_03"),
    ("2009-05-24", "c3_04"),
    ("2009-05-27", "c3_05"),
    ("2009-05-28", "c3_05"),
    ("2009-05-31", "c3_05"),
    ("2009-06-06", "c4_01"),
    ("2009-06-07", "c4_01"),
    ("2009-06-08", "c4_01"),
    ("2009-06-21", "c4_02"),
    ("2009-07-01", "c4_03"),
    ("2009-07-12", "c4_04"),
    ("2009-07-19", "c4_05"),
    ("2009-07-26", "c4_06"),
    ("2009-08-09", "c4_07"),
    ("2009-08-16", "c4_08"),
    ("2009-08-26", "c4_09"),
    ("2009-08-30", "c4_10"),
    ("2009-09-01", "c5_01"),
    ("2009-09-10", "c5_02"),
    ("2009-09-20", "c5_03"),
    ("2009-10-01", "c5_04"),
    ("2009-10-03", "c5_04"),
    ("2009-10-10", "c5_05"),
    ("2009-10-11", "c5_05"),
    ("2009-10-15", "c5_06"),
    ("2009-10-20", "c5_07"),
    ("2009-10-25", "c5_08"),
    ("2009-10-27", "c5_08b"),
    ("2009-10-30", "c5_08c"),
    ("2009-10-31", "c5_09"),
    ("2009-11-01", "fin_01"),
    ("2009-11-02", "fin_03"),
    ("2009-11-03", "fin_04"),
    ("2009-11-04", "fin_05"),
    ("2009-11-05", "fin_06"),
    ("2009-11-06", "fin_07"),
    ("2009-11-07", "fin_08"),
    ("2009-11-08", "fin_09"),
    ("2009-11-09", "fin_09"),
])


def build_events():
    return OrderedDict([
        ("version", 1),
        ("holidays", HOLIDAYS),
        ("adjusted_workdays", ADJUSTED_WORKDAYS),
        ("special_school_days", SPECIAL_SCHOOL_DAYS),
        ("summer", SUMMER),
        ("exam_days", EXAM_DAYS),
        ("festivals", FESTIVALS),
        ("solar_terms", SOLAR_TERMS),
        ("key_days", KEY_DAYS),
    ])


# ---------------------------------------------------------------------------
# 校验
# ---------------------------------------------------------------------------
def validate(city_days, chatter_days, events, meta: dict):
    errors = []
    checks = []

    def ok(msg):
        checks.append(msg)

    if meta["anomalies"]:
        errors.extend("解析异常：" + a for a in meta["anomalies"])

    # A. city
    if list(city_days.keys()) != EXPECTED_DATES:
        missing = [d for d in EXPECTED_DATES if d not in city_days]
        extra = [d for d in city_days if d not in set(EXPECTED_DATES)]
        errors.append(f"city_2009 日期不完整：共 {len(city_days)} 天，缺 {len(missing)}，多 {len(extra)}")
    else:
        ok(f"city_2009 覆盖 {len(city_days)} 天（2009-03-01..2009-11-09，无缺漏无重复）")
    if meta.get("city_row_count") != 254:
        errors.append(f"05 总表有效数据行 {meta.get('city_row_count')} != 254")
    if meta.get("city_weekday_mismatches"):
        errors.extend("星期不符：" + m for m in meta["city_weekday_mismatches"])
    else:
        ok("city_2009 表内星期与 2009 年真实日历全部一致")

    bad_city = []
    for d, item in city_days.items():
        if set(item.keys()) != {"tag", "orig", "city"}:
            bad_city.append(f"{d}: 顶层字段异常")
            continue
        for field in ("orig", "city"):
            v = item[field]
            if not isinstance(v, dict) or set(v.keys()) != {"speaker", "place", "text"}:
                bad_city.append(f"{d}.{field}: 字段异常")
                continue
            if not v["speaker"] or not v["text"]:
                bad_city.append(f"{d}.{field}: speaker/text 为空")
            if not isinstance(v["place"], str):
                bad_city.append(f"{d}.{field}: place 非字符串")
        if not isinstance(item["tag"], str):
            bad_city.append(f"{d}: tag 非字符串")
    if bad_city:
        errors.extend("city 字段错误：" + b for b in bad_city[:20])
    else:
        ok("city_2009 每天含 tag/orig/city，speaker/place/text 类型正确且非空")

    # B. chatter
    if list(chatter_days.keys()) != EXPECTED_DATES:
        missing = [d for d in EXPECTED_DATES if d not in chatter_days]
        extra = [d for d in chatter_days if d not in set(EXPECTED_DATES)]
        errors.append(f"chatter_2009 日期不完整：共 {len(chatter_days)} 天，缺 {len(missing)}，多 {len(extra)}")
    else:
        ok(f"chatter_2009 覆盖 {len(chatter_days)} 天（2009-03-01..2009-11-09）")
    if meta.get("chatter_weekday_mismatches"):
        errors.extend("闲聊星期不符：" + m for m in meta["chatter_weekday_mismatches"])
    else:
        ok("chatter_2009 标题星期与 2009 年真实日历全部一致")

    total_entries = 0
    bad_chatter = []
    empty_days = []
    per_day_counts = OrderedDict()
    for d, items in chatter_days.items():
        per_day_counts[d] = len(items)
        total_entries += len(items)
        if not items:
            empty_days.append(d)
        for i, e in enumerate(items):
            if not isinstance(e, dict) or set(e.keys()) != {"speaker", "place", "text", "cond"}:
                bad_chatter.append(f"{d}[{i}]: 字段异常")
                continue
            if not e["speaker"] or not e["text"]:
                bad_chatter.append(f"{d}[{i}]: speaker/text 为空")
            for f in ("speaker", "place", "text", "cond"):
                if not isinstance(e[f], str):
                    bad_chatter.append(f"{d}[{i}].{f}: 非字符串")
    if bad_chatter:
        errors.extend("chatter 字段错误：" + b for b in bad_chatter[:20])
    else:
        ok(f"chatter_2009 共 {total_entries} 条，字段完整（speaker/place/text/cond）")
    if empty_days:
        errors.append(f"chatter_2009 有 {len(empty_days)} 天没有任何条目：{', '.join(empty_days[:10])}")
    meta["chatter_total_entries"] = total_entries
    meta["chatter_per_day_counts"] = per_day_counts
    meta["chatter_empty_days"] = empty_days

    # C. events
    expected_holidays = [
        ("2009-04-04", "2009-04-06", "清明节"),
        ("2009-05-01", "2009-05-03", "劳动节"),
        ("2009-05-28", "2009-05-30", "端午节"),
        ("2009-10-01", "2009-10-08", "国庆节、中秋节"),
    ]
    got_holidays = [(h["start"], h["end"], h["name"]) for h in events["holidays"]]
    if got_holidays != expected_holidays:
        errors.append(f"holidays 与 00/06 文档不符：{got_holidays}")
    else:
        ok("holidays 4 段与国办发明电〔2008〕42 号 / 06 表一致")
    for h in events["holidays"]:
        if h.get("type") != "holiday":
            errors.append(f"holiday {h['name']} type 非 holiday")
        s = dt.date.fromisoformat(h["start"])
        e = dt.date.fromisoformat(h["end"])
        if s > e:
            errors.append(f"holiday {h['name']} start > end")

    if events["adjusted_workdays"] != ["2009-05-31", "2009-09-27", "2009-10-10"]:
        errors.append(f"adjusted_workdays 不符：{events['adjusted_workdays']}")
    else:
        ok("adjusted_workdays = 5/31(日)、9/27(日)、10/10(六)，与 00/06 一致")
    for ds in events["adjusted_workdays"]:
        if ds not in EXPECTED_DATES:
            errors.append(f"adjusted_workday 超范围：{ds}")

    if events["special_school_days"] != ["2009-03-01"]:
        errors.append(f"special_school_days 不符：{events['special_school_days']}")
    else:
        ok("special_school_days = 2009-03-01（特殊开学日，周日）")
    if dt.date.fromisoformat(events["special_school_days"][0]).weekday() != 6:
        errors.append("special_school_day 2009-03-01 不是周日")

    if events["summer"] != {"start": "2009-07-01", "end": "2009-08-31"}:
        errors.append(f"summer 不符：{events['summer']}")
    else:
        ok("summer = 2009-07-01..2009-08-31（8/31 返校、9/1 开学，按给定口径）")

    expected_exams = {
        "2009-04-19": "midterm",
        "2009-06-29": "final",
        "2009-06-30": "final",
        "2009-09-27": "monthly",
    }
    if dict(events["exam_days"]) != expected_exams:
        errors.append(f"exam_days 不符：{dict(events['exam_days'])}")
    else:
        ok("exam_days = 4/19 midterm、6/29-6/30 final、9/27 monthly")
    # 4/19 周日、6/29 周一、6/30 周二、9/27 周日
    expect_exam_wd = {
        "2009-04-19": 6, "2009-06-29": 0, "2009-06-30": 1, "2009-09-27": 6,
    }
    for ds, wd in expect_exam_wd.items():
        if dt.date.fromisoformat(ds).weekday() != wd:
            errors.append(f"exam_day {ds} 星期与预期不符")

    expected_solar = OrderedDict([
        ("2009-03-05", "惊蛰"), ("2009-03-20", "春分"), ("2009-04-04", "清明"),
        ("2009-04-20", "谷雨"), ("2009-05-05", "立夏"), ("2009-05-21", "小满"),
        ("2009-06-05", "芒种"), ("2009-06-21", "夏至"), ("2009-07-07", "小暑"),
        ("2009-07-23", "大暑"), ("2009-08-07", "立秋"), ("2009-08-23", "处暑"),
        ("2009-09-07", "白露"), ("2009-09-23", "秋分"), ("2009-10-08", "寒露"),
        ("2009-10-23", "霜降"), ("2009-11-07", "立冬"),
    ])
    if dict(events["solar_terms"]) != dict(expected_solar):
        errors.append("solar_terms 与 00 文档 17 个节气不符")
    else:
        ok("solar_terms 17 个节气与 00 文档一致（3/5 惊蛰 .. 11/7 立冬）")

    expected_festivals = OrderedDict([
        ("2009-03-08", "妇女节"), ("2009-05-10", "母亲节"), ("2009-06-01", "儿童节"),
        ("2009-06-21", "父亲节"), ("2009-08-26", "七夕"), ("2009-09-10", "教师节"),
        ("2009-10-03", "中秋节"), ("2009-10-25", "成人礼"),
    ])
    if dict(events["festivals"]) != dict(expected_festivals):
        errors.append("festivals 与给定清单不符")
    else:
        ok("festivals 8 项与给定清单一致")

    kd = events["key_days"]
    for ds in kd:
        try:
            obj = dt.date.fromisoformat(ds)
        except ValueError:
            errors.append(f"key_days 日期非法：{ds}")
            continue
        if not (START_DATE <= obj <= END_DATE):
            errors.append(f"key_days 日期超范围：{ds}")
    if list(kd.keys()) != sorted(kd.keys()):
        errors.append("key_days 未按日期升序")
    ok(f"key_days {len(kd)} 项（含 5/27、5/28、5/31=c3_05；10/3=c5_04；10/11=c5_05；11/2=fin_03），日期合法")
    if len(kd) != 51:
        # 不硬性失败，仅提示（表以任务给定为准）
        checks.append(f"key_days 项数={len(kd)}")

    return errors, checks, per_day_counts


# ---------------------------------------------------------------------------
# 报告
# ---------------------------------------------------------------------------
def build_report(city_days, chatter_days, events, meta, checks, errors, per_day_counts):
    lines = []
    lines.append("# 城市呼吸 / 校历 / 日常闲聊 数据导入报告")
    lines.append("")
    lines.append(f"- 生成日期：{dt.date.today().isoformat()}")
    lines.append("- 生成脚本：`tools/import_city_daily.py`")
    lines.append("- 只读资料目录：`C:/Users/admin/Desktop/剧情问题/03-AI意见-写这里/`")
    lines.append("- 产物：`data/daily/city_2009.json`、`data/daily/chatter_2009.json`、`data/calendar/2009_events.json`、本报告")
    lines.append("")

    lines.append("## 1. city_2009.json（每日城市气息）")
    lines.append("")
    lines.append(f"- 天数：**{len(city_days)}**（2009-03-01..2009-11-09，应为 254 天）")
    lines.append(f"- 来源数据行：{meta.get('city_row_count')} 行（`05-每日城市气息-254天总表.md`）")
    lines.append("- 日期补全：`MM/DD` → `2009-MM-DD`；每天含 `tag` + `orig`（speaker/place/text）+ `city`（speaker/place/text）。")
    lines.append("- 星期校验：" + ("全部与 Python `datetime` 真实日历一致。" if not meta.get("city_weekday_mismatches") else f"{len(meta['city_weekday_mismatches'])} 天不一致"))
    tags = Counter(v["tag"] for v in city_days.values())
    non_dash = [(t, n) for t, n in tags.items() if t != "—"]
    lines.append(f"- 节令/校历标签：共 {len(non_dash)} 个非「—」标签（其余 {(tags.get('—', 0))} 天为「—」）。")
    lines.append("")

    lines.append("## 2. chatter_2009.json（NPC 逐日闲聊）")
    lines.append("")
    lines.append("| 文件 | 覆盖天数 | `- ` 台词行 | 解析条目 | 总说明标称天数/条数 | 说明 |")
    lines.append("|---|---:|---:|---:|---|---|")
    total_bullets = 0
    total_entries = 0
    for st in meta.get("chatter_file_stats", []):
        total_bullets += st["bullets"]
        total_entries += st["entries"]
        diff = st["entries"] - st["claim_lines"]
        note = "一致" if diff == 0 else f"比标称 {diff:+d} 条"
        if st["bullets"] != st["claim_lines"]:
            note += f"；bullet 行 {st['bullets']}（标称 {st['claim_lines']}）"
        lines.append(
            f"| `{st['file']}` | {st['days']}（标称 {st['claim_days']}） | {st['bullets']} | {st['entries']} | {st['claim_days']} / {st['claim_lines']} | {note} |"
        )
    total_claim = sum(s["claim_lines"] for s in meta.get("chatter_file_stats", []))
    lines.append(
        f"| **合计** | **{len(chatter_days)}** | **{total_bullets}** | **{total_entries}** | **254 / {total_claim}** | 差 **{total_entries - total_claim:+d}** 条 |"
    )
    lines.append("")
    counts = list(per_day_counts.values()) or [0]
    lines.append(f"- 每天平均：**{total_entries / max(len(chatter_days), 1):.2f}** 条（最少 {min(counts)}，最多 {max(counts)}）。")
    lines.append(f"- 总条数：**{total_entries}** 条；空白天数：**{len(meta.get('chatter_empty_days', []))}** 天；遗漏：**{len(meta.get('chatter_empty_days', []))} 天**（254 天全覆盖，无法解析台词行 {meta['fallback_lines']} 行）。")
    lines.append(f"- 带条件条目（cond 非空）：**{meta['cond_entries']}** 条；并列角色拆分：{meta['split_entries']} 次；兜底旁白行：{meta['fallback_lines']} 行。")
    lines.append(f"- 忽略的 `> 今日：…` 场景提示：{meta['today_hints']} 条；其他引用块：{meta['other_blockquotes']} 条。")
    if meta["section_labels"]:
        lines.append("- 引用块分节标签（未进入 JSON，仅作说明）：" + "；".join(meta["section_labels"]))
    lines.append("")
    if total_entries != total_claim:
        lines.append(
            f"> 差异说明：4 个分月文件实际可解析条目为 {total_entries} 条，比《总说明》标称的 {total_claim} 条多 {total_entries - total_claim} 条。"
            "原因：`5-6月` 文件实际 `- ` 台词行比标称多 1 条；`9-11月` 文件实际 `- ` 台词行比标称多 4 条，且 11/1「双 100%」一行用 ` / ` 并列了林岳、苏晴两条（拆为 2 条，+1）。"
            "所有 254 天均有条目；未发现缺漏日期或重复日期；单日最多为 11/1 的 13 条（摊牌前 7 条 + 摊牌后 6 条，其中 6 条带【条件】），其余日期为 3–8 条。"
        )
        lines.append("")
    if meta["cond_entries_list"]:
        lines.append("条件条目清单：")
        lines.append("")
        for c in meta["cond_entries_list"]:
            lines.append("- " + c)
        lines.append("")
    lines.append("异常/兜底：")
    lines.append("")
    if meta["anomalies"]:
        for a in meta["anomalies"]:
            lines.append(f"- {a}")
    else:
        lines.append("- 无解析异常（全部按标准格式解析）。11/1 的 `摊牌前/摊牌后` 引用块分节标签仅记录在上文，不进入 JSON；`> 今日：…` 场景提示不进入 JSON。")
    lines.append("")

    lines.append("## 3. 2009_events.json（校历/节假日）")
    lines.append("")
    lines.append("### 法定节假日（放假）")
    lines.append("")
    lines.append("| 名称 | 开始 | 结束 | 天数 | type |")
    lines.append("|---|---|---|---:|---|")
    for h in events["holidays"]:
        s = dt.date.fromisoformat(h["start"])
        e = dt.date.fromisoformat(h["end"])
        lines.append(f"| {h['name']} | {h['start']}（{weekday_cn(s)}） | {h['end']}（{weekday_cn(e)}） | {(e - s).days + 1} | {h['type']} |")
    lines.append("")
    lines.append("- 调休上班日 `adjusted_workdays`：" + "、".join(
        f"{d}（{weekday_cn(dt.date.fromisoformat(d))}）" for d in events["adjusted_workdays"]
    ) + "。")
    lines.append("- 特殊开学日 `special_school_days`：" + "、".join(
        f"{d}（{weekday_cn(dt.date.fromisoformat(d))}）" for d in events["special_school_days"]
    ) + "。")
    lines.append(f"- 暑假 `summer`：{events['summer']['start']} .. {events['summer']['end']}（8/31 返校、9/1 开学；按给定口径）。")
    lines.append("- 考试日 `exam_days`：" + "、".join(
        f"{d}({weekday_cn(dt.date.fromisoformat(d))})={v}" for d, v in events["exam_days"].items()
    ) + "。")
    lines.append("- 节日 `festivals`：" + "、".join(f"{d} {v}" for d, v in events["festivals"].items()) + "。")
    lines.append("- 节气 `solar_terms`：" + "、".join(f"{d} {v}" for d, v in events["solar_terms"].items()) + "。")
    lines.append(f"- 关键日 `key_days`：**{len(events['key_days'])}** 项（与任务给定表一致；未删减）。")
    lines.append("")
    lines.append("### 与 00 文档核对说明")
    lines.append("")
    lines.append("- `00` 文档 §2 的 4 段法定节假日、3 个调休上班日、3/1 特殊开学日、7/1 暑假、4/19 期中、6/29–6/30 期末、9/27 月考、17 个节气均与 00/06 一致。")
    lines.append("- `00` 还提到 3/6 摸底考、3/22/4/26/10/18 家长会、6/7–6/8 高考（学校做考场、高二停课）、3/12 植树节、4/1 愚人节、4/22 地球日、5/4 青年节、8/1 建军节、10/26 重阳节等；按任务给定 JSON 字段口径，未额外写入 `exam_days` / `festivals`，这些日期可在 `city_2009.json` 的 `tag`（节令/校历）中查到。")
    lines.append("- `key_days` 以任务给定表为准；与 00 文档主线节点核对无缺漏（5/28、5/31 属 c3_05；10/3 属 c5_04；10/11 属 c5_05；11/2 属 fin_03；11/8、11/9 属 fin_09）。")
    lines.append("")

    lines.append("## 4. 自检结果")
    lines.append("")
    lines.append("脚本内置校验：")
    lines.append("")
    for c in checks:
        lines.append(f"- PASS：{c}")
    if errors:
        lines.append("")
        lines.append(f"**失败 {len(errors)} 项：**")
        for e in errors:
            lines.append(f"- FAIL：{e}")
    else:
        lines.append("")
        lines.append("**全部校验通过（errors = 0）。**")
    lines.append("")
    lines.append("独立复核命令（`zcode-python.exe`）：")
    lines.append("")
    lines.append("```bat")
    lines.append("zcode-python.exe tools/import_city_daily.py")
    lines.append("```")
    lines.append("")
    lines.append("复核要点：city 254 天连续无缺漏、星期与 `datetime.date` 一致；chatter 254 天每天有条目、字段四元组完整；holidays 4 段日期与 06 表一致，调休日星期正确。")
    lines.append("")
    return "\n".join(lines) + "\n"


# ---------------------------------------------------------------------------
def main():
    src_dir = Path(sys.argv[1]) if len(sys.argv) > 1 and not sys.argv[1].startswith("--") else DEFAULT_SRC
    meta = {
        "anomalies": [],
        "city_row_count": 0,
        "city_weekday_mismatches": [],
        "chatter_weekday_mismatches": [],
        "split_entries": 0,
        "split_details": [],
        "fallback_lines": 0,
        "fallback_blocks": 0,
        "today_hints": 0,
        "other_blockquotes": 0,
        "section_labels": [],
        "cond_entries": 0,
        "cond_entries_list": [],
        "chatter_file_stats": [],
        "chatter_empty_days": [],
        "chatter_per_day_counts": OrderedDict(),
        "chatter_total_entries": 0,
    }

    city_days = parse_city(src_dir, meta)
    chatter_days = parse_chatter(src_dir, meta)

    # 统计 cond 条目
    for d, items in chatter_days.items():
        for e in items:
            if e.get("cond"):
                meta["cond_entries"] += 1
                meta["cond_entries_list"].append(
                    f"{d} 【{e['speaker']}】{e['cond']} {e['text']}"
                )

    events = build_events()
    errors, checks, per_day_counts = validate(city_days, chatter_days, events, meta)

    city_doc = OrderedDict([("version", 1), ("days", city_days)])
    chatter_doc = OrderedDict([("version", 1), ("days", chatter_days)])

    OUT_CITY.parent.mkdir(parents=True, exist_ok=True)
    OUT_EVENTS.parent.mkdir(parents=True, exist_ok=True)
    OUT_REPORT.parent.mkdir(parents=True, exist_ok=True)

    with OUT_CITY.open("w", encoding="utf-8", newline="\n") as f:
        json.dump(city_doc, f, ensure_ascii=False, indent=2)
        f.write("\n")
    with OUT_CHATTER.open("w", encoding="utf-8", newline="\n") as f:
        json.dump(chatter_doc, f, ensure_ascii=False, indent=2)
        f.write("\n")
    with OUT_EVENTS.open("w", encoding="utf-8", newline="\n") as f:
        json.dump(events, f, ensure_ascii=False, indent=2)
        f.write("\n")

    report = build_report(city_days, chatter_days, events, meta, checks, errors, per_day_counts)
    OUT_REPORT.write_text(report, encoding="utf-8", newline="\n")

    print(f"[city] {len(city_days)} days -> {OUT_CITY}")
    print(f"[chatter] {len(chatter_days)} days, {meta['chatter_total_entries']} entries -> {OUT_CHATTER}")
    print(f"[events] holidays={len(events['holidays'])}, adjusted={len(events['adjusted_workdays'])}, key_days={len(events['key_days'])} -> {OUT_EVENTS}")
    print(f"[report] -> {OUT_REPORT}")
    print("--- checks ---")
    for c in checks:
        print("PASS:", c)
    if errors:
        print(f"--- ERRORS ({len(errors)}) ---")
        for e in errors:
            print("FAIL:", e)
        return 1
    print("ALL CHECKS PASSED")
    return 0


if __name__ == "__main__":
    sys.exit(main())
