# -*- coding: utf-8 -*-
"""合并流程英文映射：把 tools/i18n_src/flow_en_vol*.json 合并进 data/i18n/flow_en.json。
用法：python tools/merge_flow_en.py
"""
import glob
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "data", "i18n", "flow_en.json")
SRC_DIR = os.path.join(ROOT, "tools", "i18n_src")


def main():
    merged = {}
    if os.path.exists(OUT):
        merged.update(json.load(open(OUT, encoding="utf-8")))
    files = sorted(glob.glob(os.path.join(SRC_DIR, "flow_en_vol*.json")))
    added = 0
    changed = 0
    for f in files:
        try:
            d = json.load(open(f, encoding="utf-8"))
        except Exception as e:  # noqa: BLE001
            print("BAD JSON", os.path.basename(f), e)
            return 1
        if not isinstance(d, dict):
            print("BAD TYPE", os.path.basename(f))
            return 1
        for k, v in d.items():
            if str(k) not in merged:
                added += 1
            elif merged.get(str(k)) != str(v):
                changed += 1
            merged[str(k)] = str(v)
    merged = {k: merged[k] for k in sorted(merged.keys())}
    json.dump(merged, open(OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
    print("flow_en: files=%d keys=%d added=%d changed=%d" % (len(files), len(merged), added, changed))
    return 0


if __name__ == "__main__":
    sys.exit(main())
