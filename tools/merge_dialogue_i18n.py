# -*- coding: utf-8 -*-
"""合并对白英译：data/i18n/dialogue_en.json（旧 chapter0/1/2）+ tools/i18n_src/dialogue_en_*.json（五卷）
用法：python tools/merge_dialogue_i18n.py
校验：chapter0/1/2 + chapter_vol1..5 的每一行/选项/reply 都有非空英文；输出统计。
"""
import glob
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "data", "i18n", "dialogue_en.json")
SRC_DIR = os.path.join(ROOT, "tools", "i18n_src")
DLG_DIR = os.path.join(ROOT, "data", "dialogues")
FILES = ["chapter0.json", "chapter1.json", "chapter2.json",
         "chapter_vol1.json", "chapter_vol2.json", "chapter_vol3.json", "chapter_vol4.json", "chapter_vol5.json",
         "chapter_friends.json"]


def required_keys():
    req = {}
    for fn in FILES:
        path = os.path.join(DLG_DIR, fn)
        if not os.path.exists(path):
            continue
        d = json.load(open(path, encoding="utf-8"))
        for sc in d.get("scenes", []):
            sid = sc.get("id", "")
            for i, ln in enumerate(sc.get("lines", [])):
                base = str(ln.get("key", "")) or ("dlg.%s.%03d" % (sid, i))
                if "choice" in ln:
                    for j, ch in enumerate(ln.get("choice", [])):
                        req["%s.c%d" % (base, j)] = str(ch.get("text", ""))
                        if str(ch.get("reply", "")) != "":
                            req["%s.r%d" % (base, j)] = str(ch.get("reply", ""))
                else:
                    req[base] = str(ln.get("text", ""))
    return req


def main():
    req = required_keys()
    merged = {}
    if os.path.exists(OUT):
        merged.update(json.load(open(OUT, encoding="utf-8")))
    new_files = sorted(glob.glob(os.path.join(SRC_DIR, "dialogue_en_*.json")))
    for f in new_files:
        try:
            d = json.load(open(f, encoding="utf-8"))
        except Exception as e:  # noqa: BLE001
            print("BAD JSON", os.path.basename(f), e)
            return 1
        if not isinstance(d, dict):
            print("BAD TYPE", os.path.basename(f))
            return 1
        for k, v in d.items():
            merged[str(k)] = str(v)
    missing = [k for k in req if k not in merged or str(merged[k]).strip() == ""]
    extra = [k for k in merged if k not in req]
    print("dialogue_en: required=%d translated=%d new_files=%d missing=%d extra=%d" % (
        len(req), len([k for k in req if k in merged and str(merged[k]).strip() != ""]), len(new_files), len(missing), len(extra)))
    for k in missing[:15]:
        print("  MISSING", k, "|", req[k][:40])
    for k in extra[:10]:
        print("  EXTRA", k)
    # 只保留有效 key，避免旧 key 残留
    out = {k: merged[k] for k in req if k in merged and str(merged[k]).strip() != ""}
    json.dump(out, open(OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
    print("wrote", OUT, len(out), "keys")
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
