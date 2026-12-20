# -*- coding: utf-8 -*-
"""抓取 2009 年全年日历（日历网 rili.com.cn 万年历 2009 年 1-12 月页面）→ data/calendar/2009.json
用法：python tools/fetch_calendar.py   （离线缓存到 tools/_downloads/cal/，可重复运行）
输出字段：date / weekday(1=周一..7=周日) / lunar / festival / school_day / special
"""
import datetime
import json
import os
import re
import time
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CACHE = os.path.join(ROOT, "tools", "_downloads", "cal")
OUT = os.path.join(ROOT, "data", "calendar", "2009.json")
YEAR = 2009
WEEKDAY_CN = ["", "周一", "周二", "周三", "周四", "周五", "周六", "周日"]


def fetch_month(m: int) -> str:
    os.makedirs(CACHE, exist_ok=True)
    path = os.path.join(CACHE, "%d_%02d.html" % (YEAR, m))
    if os.path.exists(path) and os.path.getsize(path) > 5000:
        return open(path, encoding="utf-8", errors="replace").read()
    url = "https://www.rili.com.cn/wannianli/%d/%02d/" % (YEAR, m)
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    for attempt in range(3):
        try:
            with urllib.request.urlopen(req, timeout=40) as r:
                html = r.read().decode("utf-8", errors="replace")
            if len(html) > 5000:
                open(path, "w", encoding="utf-8").write(html)
                return html
        except Exception as e:  # noqa: BLE001
            print("retry", m, attempt, e)
            time.sleep(2)
    raise RuntimeError("fetch failed: month %d" % m)


def parse_month(html: str, m: int) -> dict:
    out = {}
    # 每格：<a href="/wannianli/2009/MMDD.html">D</a> ... </td>
    cell_re = re.compile(r'href="/wannianli/%d/(\d{2})(\d{2})\.html">\s*(\d+)\s*</a>(.*?)</td>' % YEAR, re.S)
    for mm, dd, day_txt, rest in cell_re.findall(html):
        if int(mm) != m:
            continue
        date = "%d-%02d-%02d" % (YEAR, m, int(dd))
        lunar = ""
        festival = ""
        lm = re.search(r"<div class=['\"]r2['\"]>(.*?)</div>", rest)
        if lm:
            lunar = re.sub(r"<[^>]+>", "", lm.group(1)).strip()
        jm = re.search(r"<div class=['\"]jie['\"]>(.*?)</div>", rest)
        if jm:
            festival = re.sub(r"<[^>]+>", "", jm.group(1)).strip()
        out[date] = {"lunar": lunar, "festival": festival}
    return out


def main() -> None:
    days = []
    for m in range(1, 13):
        html = fetch_month(m)
        parsed = parse_month(html, m)
        for d in range(1, 32):
            try:
                dt = datetime.date(YEAR, m, d)
            except ValueError:
                break
            ds = dt.isoformat()
            info = parsed.get(ds, {})
            wd = dt.isoweekday()
            special = ""
            if ds == "2009-03-01":
                special = "first_school_day"  # 作者指定：3/1（周日）作为特殊开学第一天照常上课
            days.append({
                "date": ds,
                "weekday": wd,
                "weekday_cn": WEEKDAY_CN[wd],
                "lunar": info.get("lunar", ""),
                "festival": info.get("festival", ""),
                "school_day": (wd <= 6) or ds == "2009-03-01",
                "special": special,
            })
        print("month %02d: %d days" % (m, sum(1 for x in days if x["date"].startswith("%d-%02d" % (YEAR, m)))))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    data = {
        "year": YEAR,
        "source": "日历网 rili.com.cn 万年历 2009 年 1-12 月（公历/星期/农历/节日节气）",
        "start_date": "2009-03-01",
        "days": days,
    }
    json.dump(data, open(OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("wrote", OUT, len(days), "days")


if __name__ == "__main__":
    main()
