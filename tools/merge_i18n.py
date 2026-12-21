# -*- coding: utf-8 -*-
"""把 tools/i18n_src/ui_additions.json（key -> {zh, en}）合并进 data/i18n/zh_CN.json 与 en.json。
用法：python tools/merge_i18n.py
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ADD = os.path.join(ROOT, "tools", "i18n_src", "ui_additions.json")
ZH = os.path.join(ROOT, "data", "i18n", "zh_CN.json")
EN = os.path.join(ROOT, "data", "i18n", "en.json")


def main():
    adds = json.load(open(ADD, encoding="utf-8"))
    zh = json.load(open(ZH, encoding="utf-8"))
    en = json.load(open(EN, encoding="utf-8"))
    n_add = 0
    for k, v in adds.items():
        if not isinstance(v, dict) or "zh" not in v or "en" not in v:
            print("BAD entry", k)
            return 1
        if k not in zh:
            n_add += 1
        zh[k] = v["zh"]
        en[k] = v["en"]
    json.dump(zh, open(ZH, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
    json.dump(en, open(EN, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
    missing = [k for k in zh.keys() if k not in en or str(en[k]).strip() == ""]
    extra = [k for k in en.keys() if k not in zh]
    print("merged %d entries (%d new); zh=%d en=%d missing_en=%d extra_en=%d" % (len(adds), n_add, len(zh), len(en), len(missing), len(extra)))
    if missing:
        print("MISSING", missing[:10])
        return 1
    if extra:
        print("EXTRA", extra[:10])
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
