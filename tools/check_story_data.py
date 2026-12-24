# -*- coding: utf-8 -*-
"""检查五卷对白 JSON（data/dialogues/chapter_vol*.json）与 flow（data/story/flow_vol*.json）的一致性。"""
import glob
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ALLOWED_SPEAKERS = {"narration", "player", "???"}
COND_KEYS = {"flag", "not_flag", "flag_eq", "aff_gte", "aff_lt", "aff_eq", "heart_unlocked", "not_heart_unlocked",
             "has_item", "owns_weapon", "mirror_floor_gte", "all", "any", "not", "cond"}
EFFECT_KEYS = {"flag", "flags", "affection", "parent_aff", "parent_aff_short", "set_affection", "unlock_heart",
               "stat", "items", "weapon", "weapons", "equip", "currency", "mirror_floor", "counter"}


def main():
    chars = {}
    cd = json.load(open(os.path.join(ROOT, "data/characters.json"), encoding="utf-8"))
    for c in cd["characters"]:
        chars[c["id"]] = c
    md = json.load(open(os.path.join(ROOT, "data/monsters.json"), encoding="utf-8"))
    for m in md["monsters"]:
        chars[m["id"]] = m
    scenes = {}
    scene_file = {}
    errors = []
    warns = []
    for f in sorted(glob.glob(os.path.join(ROOT, "data/dialogues/chapter_vol*.json"))):
        d = json.load(open(f, encoding="utf-8"))
        nlines = 0
        nchoice = 0
        for sc in d.get("scenes", []):
            sid = sc.get("id", "")
            if sid in scenes:
                errors.append("duplicate scene id %s (%s / %s)" % (sid, scene_file.get(sid), os.path.basename(f)))
            scenes[sid] = sc
            scene_file[sid] = os.path.basename(f)
            if sc.get("cond"):
                for k in sc["cond"]:
                    if k not in COND_KEYS:
                        errors.append("%s cond unknown key %s" % (sid, k))
            for i, ln in enumerate(sc.get("lines", [])):
                nlines += 1
                if not isinstance(ln, dict):
                    errors.append("%s[%d] not dict" % (sid, i))
                    continue
                if "choice" in ln:
                    nchoice += 1
                    if ln.get("if"):
                        for k in ln["if"]:
                            if k not in COND_KEYS:
                                errors.append("%s[%d] choice if unknown %s" % (sid, i, k))
                    for j, ch in enumerate(ln["choice"]):
                        if not isinstance(ch, dict) or not ch.get("text"):
                            errors.append("%s[%d].c%d missing text" % (sid, i, j))
                        eff = ch.get("effect", {})
                        if eff:
                            for k in eff:
                                if k not in EFFECT_KEYS:
                                    errors.append("%s[%d].c%d unknown effect %s" % (sid, i, j, k))
                        if ch.get("if"):
                            for k in ch["if"]:
                                if k not in COND_KEYS:
                                    errors.append("%s[%d].c%d choice-if unknown %s" % (sid, i, j, k))
                else:
                    sp = ln.get("speaker", "")
                    if sp and sp not in ALLOWED_SPEAKERS and sp not in chars:
                        errors.append("%s[%d] speaker %s not in characters.json" % (sid, i, sp))
                    if not str(ln.get("text", "")).strip():
                        warns.append("%s[%d] empty text" % (sid, i))
                    if ln.get("if"):
                        for k in ln["if"]:
                            if k not in COND_KEYS:
                                errors.append("%s[%d] line if unknown %s" % (sid, i, k))
                    eff = ln.get("effect", {})
                    if eff:
                        for k in eff:
                            if k not in EFFECT_KEYS:
                                errors.append("%s[%d] unknown line effect %s" % (sid, i, k))
        print("%s scenes=%d lines=%d choices=%d" % (os.path.basename(f), len(d.get("scenes", [])), nlines, nchoice))
    # flows
    flow_days = 0
    flow_scenes = set()
    maps_ok = {"home", "classroom", "classroom_clean", "clubroom", "school_corridor", "mirror_hall", "mirror_floor1",
               "lab_entrance", "lab_corridor", "lab_room", "mirror_arena", "car", "school_ride", "old_school", "old_school_basement", "hospital",
               "river_park", "graveyard", "qingshi_du", "repair_shop", "auditorium", "school_gate", "school_office",
               "street_shop", "mirror_lake"}
    anchors = {
        "home": {"default", "bed_side", "bed_wake", "living", "kitchen", "mirror", "exit", "desk", "center", "balcony"},
        "classroom": {"default", "seat", "front", "door", "back_door", "podium", "center", "aisle_w", "aisle_e", "window",
                      "seat_sit", "xia_zhi_seat", "zhou_seat"},
        "classroom_clean": {"default", "seat", "front", "door", "back_door", "podium", "center", "aisle_w", "aisle_e", "window"},
        "clubroom": {"default", "door", "mirror", "center", "desk", "window"},
        "school_corridor": {"default", "start", "center", "door", "listen", "end"},
        "mirror_hall": {"default", "doctor", "center", "girl_left", "girl_right", "save", "shop", "exit"},
        "mirror_floor1": {"default", "spawn", "center", "south", "north", "stairs", "chest", "return", "east", "west"},
        "lab_corridor": {"default", "center", "north", "south", "west", "east"},
        "lab_room": {"default", "center", "mirror", "west", "east"},
        "mirror_arena": {"default", "spawn", "center", "west", "east", "north"},
    }
    new_anchors = {
        "car": {"default", "center", "dad", "door", "curb"},
        "old_school": {"default", "center", "gate", "guard", "corridor", "classroom", "clubroom", "mirror", "yard"},
        "old_school_basement": {"default", "center", "door", "wall", "stairs"},
        "hospital": {"default", "center", "clinic", "corridor", "ward", "desk"},
        "river_park": {"default", "center", "bench", "river", "stall", "tree"},
        "graveyard": {"default", "center", "grave", "car", "steps"},
        "qingshi_du": {"default", "center", "stone_table", "river", "banyan", "steps"},
        "repair_shop": {"default", "center", "shen", "door", "radio"},
        "auditorium": {"default", "center", "stage", "backstage", "parent_seat", "empty_seat", "door"},
        "school_gate": {"default", "center", "gate", "line", "guard", "board"},
        "school_office": {"default", "center", "dean", "door", "sofa"},
        "street_shop": {"default", "center", "wang", "counter", "shelf"},
        "mirror_lake": {"default", "center", "north", "south", "east", "west"},
    }
    anchors.update(new_anchors)
    flow_dates = set()
    for f in sorted(glob.glob(os.path.join(ROOT, "data/story/flow_vol*.json"))):
        d = json.load(open(f, encoding="utf-8"))
        for day in d.get("days", []):
            flow_days += 1
            date = day.get("date", "")
            flow_dates.add(date)
            if not re.match(r"^2009-\d\d-\d\d$", date):
                errors.append("flow %s bad date %s" % (os.path.basename(f), date))
            steps = day.get("steps", [])
            if not steps:
                errors.append("flow %s %s no steps" % (os.path.basename(f), date))
            for st in steps:
                mid = st.get("id", "?")
                mp = st.get("map", "")
                if mp not in maps_ok:
                    errors.append("flow %s %s step %s unknown map %s" % (os.path.basename(f), date, mid, mp))
                def chk_scene(sid, where):
                    if sid:
                        flow_scenes.add(sid)
                        if sid not in scenes:
                            errors.append("flow %s %s %s missing scene %s" % (os.path.basename(f), date, where, sid))
                for key in ("scenes_before", "scenes_after"):
                    for sid in st.get(key, []) or []:
                        chk_scene(sid, mid + "." + key)
                for tr in st.get("triggers", []) or []:
                    chk_scene(tr.get("scene", ""), mid + "." + str(tr.get("id", "")))
                    for v in tr.get("scene_variants", []) or []:
                        chk_scene(v.get("scene", ""), mid + "." + str(tr.get("id", "")) + ".variant")
                    for sid in tr.get("scenes_after", []) or []:
                        chk_scene(sid, mid + "." + str(tr.get("id", "")) + ".scenes_after")
                    for ak in ("anchor",):
                        if tr.get(ak) and mp in anchors and tr[ak] not in anchors[mp]:
                            errors.append("flow %s %s step %s trigger %s unknown anchor %s on %s" % (
                                os.path.basename(f), date, mid, tr.get("id", ""), tr[ak], mp))
                    npc = tr.get("npc")
                    if isinstance(npc, dict):
                        nid = npc.get("id", "")
                        if nid and nid not in chars:
                            errors.append("flow %s %s step %s npc %s not in characters" % (os.path.basename(f), date, mid, nid))
                b = st.get("battle", {})
                if isinstance(b, dict):
                    for sid in b.get("post_scenes", []) or []:
                        chk_scene(sid, mid + ".battle.post_scenes")
                    for e in b.get("enemies", []) or []:
                        if isinstance(e, dict) and e.get("anchor") and mp in anchors and e["anchor"] not in anchors[mp]:
                            errors.append("flow %s %s step %s battle enemy anchor %s unknown on %s" % (
                                os.path.basename(f), date, mid, e["anchor"], mp))
                for ak in ("spawn", "boss_anchor"):
                    pass
                spn = st.get("spawn")
                if isinstance(spn, str) and mp in anchors and spn not in anchors[mp]:
                    errors.append("flow %s %s step %s unknown spawn %s on %s" % (os.path.basename(f), date, mid, spn, mp))
    print("flows: days=%d dates=%s new_scenes_ref=%d" % (flow_days, len(flow_dates), len(flow_scenes)))
    unused = [s for s in scenes if s not in flow_scenes and not s.startswith("c2_0") ] if flow_scenes else []
    print("errors=%d warnings=%d" % (len(errors), len(warns)))
    for e in errors[:80]:
        print("  ERR", e)
    for w in warns[:20]:
        print("  WARN", w)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
