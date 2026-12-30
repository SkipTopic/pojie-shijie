# -*- coding: utf-8 -*-
"""build_dungeon.py — 通过 Blender（blender-mcp 桥接）生成全部迷宫主题 GLB 与共享交互道具 GLB。
用法（在 Blender 无界面桥接运行中）：
  zcode-python C:/Users/admin/Temp/v25_call.py build_dungeon build_themes "[]" 240
  zcode-python C:/Users/admin/Temp/v25_call.py build_dungeon build_shared "[]" 120
可重复运行（每次覆盖导出）。
"""
import os
import json
import time
import dgeokit as K
import dungeon_kit as DK
import dungeon_props as DP
import shared_props as SP
from dungeon_themes import THEME_ORDER, LARGE_PROPS, PALETTES

ROOT = "C:/Users/admin/Desktop/破裂的世界/assets/models/dungeon"
MANIFEST_DIR = "C:/Users/admin/Temp"


def _export(b, rel_path, budget):
    full = ROOT + "/" + rel_path
    st = K.export_builder(b, full)
    if st["tris"] > budget:
        raise RuntimeError("%s over budget: %d > %d" % (rel_path, st["tris"], budget))
    st["rel"] = "assets/models/dungeon/" + rel_path
    st["budget"] = budget
    return st


def build_theme(tid):
    rows = []
    rows.append(_export(DK.build_floor(tid), tid + "/floor.glb", 400))
    rows.append(_export(DK.build_corridor(tid), tid + "/corridor.glb", 200))
    rows.append(_export(DK.build_wall(tid), tid + "/wall.glb", 180))
    rows.append(_export(DK.build_door(tid), tid + "/door.glb", 300))
    for name in DP.PROP_BUILDERS[tid]:
        budget = 900 if name in LARGE_PROPS else 400
        rows.append(_export(DP.build_prop(tid, name), tid + "/" + name + ".glb", budget))
    return rows


def build_themes():
    t0 = time.time()
    rows = []
    for tid in THEME_ORDER:
        rows.extend(build_theme(tid))
    out = {
        "rows": [{"rel": r["rel"], "tid": r["rel"].split("/")[1], "kind": os.path.basename(r["rel"]).replace(".glb", ""),
                  "tris": r["tris"], "verts": r["verts"], "mats": r["mats"], "bytes": r["bytes"], "budget": r["budget"]}
                 for r in rows],
        "count": len(rows),
        "seconds": round(time.time() - t0, 1),
    }
    with open(MANIFEST_DIR + "/v25_b_manifest_themes.json", "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, indent=1)
    return {"count": len(rows), "seconds": out["seconds"], "total_tris": sum(r["tris"] for r in rows)}


def build_shared():
    t0 = time.time()
    rows = []
    for name in SP.BUILDERS:
        rows.append(_export(SP.build_shared(name), "shared/" + name + ".glb", SP.BUDGETS[name]))
    out = {
        "rows": [{"rel": r["rel"], "tid": "shared", "kind": name, "tris": r["tris"], "verts": r["verts"],
                  "mats": r["mats"], "bytes": r["bytes"], "budget": SP.BUDGETS[name]}
                 for name, r in zip(SP.BUILDERS.keys(), rows)],
        "count": len(rows),
        "seconds": round(time.time() - t0, 1),
    }
    with open(MANIFEST_DIR + "/v25_b_manifest_shared.json", "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, indent=1)
    return {"count": len(rows), "seconds": out["seconds"], "total_tris": sum(r["tris"] for r in rows)}


# 渲染验收图用的预览场景摆放（与 render_preview.py 共用）
PROP_SLOTS = [
    (-4.55, -2.55, 0.25), (-2.70, 2.55, -0.15), (2.95, 2.50, -0.25), (4.65, -2.45, 0.30), (0.15, 3.35, 0.0),
]
