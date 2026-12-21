# -*- coding: utf-8 -*-
"""合并 NPC 日常闲聊英译：data/i18n/chatter_en_{a,b}.json -> data/i18n/chatter_en.json
并按 data/daily/chatter_2009.json 校验 key 完整（chatter.<date>.<index>）。
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "data", "daily", "chatter_2009.json")
OUT = os.path.join(ROOT, "data", "i18n", "chatter_en.json")


def main():
    days = json.load(open(SRC, encoding="utf-8"))["days"]
    need = []
    for ds, arr in days.items():
        for i in range(len(arr)):
            need.append("chatter.%s.%d" % (ds, i))
    merged = {}
    for name in ("chatter_en_a.json", "chatter_en_b.json"):
        p = os.path.join(ROOT, "data", "i18n", name)
        if not os.path.exists(p):
            print("MISSING part", name)
            return 1
        merged.update(json.load(open(p, encoding="utf-8")))
    missing = [k for k in need if k not in merged or str(merged[k]).strip() == ""]
    extra = [k for k in merged if k not in need]
    print("chatter_en: required=%d translated=%d missing=%d extra=%d" % (
        len(need), len(need) - len(missing), len(missing), len(extra)))
    for k in missing[:10]:
        print("  MISSING", k)
    for k in extra[:10]:
        print("  EXTRA", k)
    out = {k: merged[k] for k in need if k in merged}
    json.dump(out, open(OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
    print("wrote", OUT, len(out), "keys")
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
