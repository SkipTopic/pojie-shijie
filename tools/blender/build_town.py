# -*- coding: utf-8 -*-
"""build_town.py — 导出 3 个城镇道具 GLB 到 assets/models/props/（Blender 桥接内调用）。"""
import os
import json
import time
import dgeokit as K
import town_props as TP

ROOT = "C:/Users/admin/Desktop/破裂的世界/assets/models/props"
MANIFEST_DIR = "C:/Users/admin/Temp"


def build_town():
    t0 = time.time()
    rows = []
    for name in TP.BUILDERS:
        b = TP.build_town(name)
        full = ROOT + "/" + name + ".glb"
        st = K.export_builder(b, full)
        if st["tris"] > TP.BUDGETS[name]:
            raise RuntimeError("%s over budget: %d > %d" % (name, st["tris"], TP.BUDGETS[name]))
        rows.append({"rel": "assets/models/props/" + name + ".glb", "tid": "town", "kind": name,
                     "tris": st["tris"], "verts": st["verts"], "mats": st["mats"], "bytes": st["bytes"],
                     "budget": TP.BUDGETS[name]})
    out = {"rows": rows, "count": len(rows), "seconds": round(time.time() - t0, 1)}
    with open(MANIFEST_DIR + "/v25_b_manifest_town.json", "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, indent=1)
    return {"count": len(rows), "seconds": out["seconds"], "total_tris": sum(r["tris"] for r in rows)}
