# -*- coding: utf-8 -*-
"""检查五卷对白 JSON（data/dialogues/chapter_vol*.json）与 flow（data/story/flow_vol*.json）的一致性。"""
import glob
import json
import os
import re
import sys
from datetime import datetime

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ALLOWED_SPEAKERS = {"narration", "player", "???"}
COND_KEYS = {"flag", "not_flag", "flag_eq", "aff_gte", "aff_lt", "aff_eq",
             "aff_rank_gte", "aff_rank_lt", "aff_rank_eq",
             "heart_unlocked", "not_heart_unlocked",
             "has_item", "owns_weapon", "mirror_floor_gte", "all", "any", "not", "cond"}
EFFECT_KEYS = {"flag", "flags", "affection", "affection_daily", "parent_aff", "parent_aff_short", "set_affection", "unlock_heart",
               "stat", "items", "weapon", "weapons", "equip", "currency", "mirror_floor", "counter",
               "xp", "sleep_grade"}
FRIEND_PLACES = {"evening_study", "campus", "night_home"}
DATE_EVENT_PHASES = {"morning_home", "home_evening", "ride", "class_am", "class_pm",
                     "after_school", "evening_study", "night_home", "hall"}
AFF_TARGET_EFFECT_KEYS = ("affection", "affection_daily", "parent_aff", "parent_aff_short", "set_affection")
AFF_TARGET_COND_KEYS = ("aff_gte", "aff_lt", "aff_eq", "aff_rank_gte", "aff_rank_lt", "aff_rank_eq")


def valid_date_str(s, year=None):
    if not isinstance(s, str) or not re.match(r"^\d{4}-\d{2}-\d{2}$", s):
        return False
    try:
        dt = datetime.strptime(s, "%Y-%m-%d")
    except ValueError:
        return False
    if year is not None and dt.year != year:
        return False
    return True


def check_cond_keys(cond, where, errors, target_ids=None):
    if cond is None:
        return
    if not isinstance(cond, dict):
        errors.append("%s cond must be object" % where)
        return
    for k, v in cond.items():
        if k not in COND_KEYS:
            errors.append("%s cond unknown key %s" % (where, k))
            continue
        if k in AFF_TARGET_COND_KEYS and isinstance(v, dict) and target_ids:
            for aid in v.keys():
                if aid not in target_ids:
                    errors.append("%s cond %s unknown affection target %s" % (where, k, aid))
        if k in ("all", "any") and isinstance(v, list):
            for sub in v:
                check_cond_keys(sub, where, errors, target_ids)
        elif k == "not":
            check_cond_keys(v, where, errors, target_ids)


def check_effect_keys(eff, where, errors, target_ids=None):
    if eff is None:
        return
    if not isinstance(eff, dict):
        errors.append("%s effect must be object" % where)
        return
    for k, v in eff.items():
        if k not in EFFECT_KEYS:
            errors.append("%s unknown effect %s" % (where, k))
            continue
        if k in AFF_TARGET_EFFECT_KEYS:
            if not isinstance(v, dict):
                errors.append("%s effect %s must be object" % (where, k))
            elif target_ids:
                for aid in v.keys():
                    if aid not in target_ids:
                        errors.append("%s effect %s unknown affection target %s" % (where, k, aid))


def validate_affection(char_ids, errors):
    path = os.path.join(ROOT, "data/affection.json")
    stats = {"targets": 0, "thresholds": 0, "weekday_focus": 0}
    if not os.path.exists(path):
        errors.append("affection: missing data/affection.json")
        return {}, stats
    try:
        d = json.load(open(path, encoding="utf-8"))
    except Exception as e:
        errors.append("affection: bad JSON: %s" % e)
        return {}, stats
    if not isinstance(d, dict):
        errors.append("affection: root must be object")
        return {}, stats
    targets = {}
    tlist = d.get("targets")
    if not isinstance(tlist, list) or not tlist:
        errors.append("affection: targets must be a non-empty list")
    else:
        for i, t in enumerate(tlist):
            if not isinstance(t, dict):
                errors.append("affection: targets[%d] not object" % i)
                continue
            tid = t.get("id", "")
            if not isinstance(tid, str) or not tid:
                errors.append("affection: targets[%d] missing id" % i)
                continue
            if tid in targets:
                errors.append("affection: duplicate target id %s" % tid)
            targets[tid] = t
            if tid not in char_ids:
                errors.append("affection: target %s not in characters.json" % tid)
            init = t.get("initial", 0)
            if not isinstance(init, int) or isinstance(init, bool) or init < 0 or init > 100:
                errors.append("affection: target %s initial %r must be int 0..100" % (tid, init))
    rb = d.get("rank_bonus")
    if not isinstance(rb, list) or not rb:
        errors.append("affection: rank_bonus must be a non-empty list")
    else:
        for i, b in enumerate(rb):
            if not isinstance(b, dict) or not isinstance(b.get("atk"), int) or not isinstance(b.get("def"), int):
                errors.append("affection: rank_bonus[%d] must be object with int atk/def" % i)
    th = d.get("rank_thresholds")
    th_len = 0
    if not isinstance(th, list) or len(th) < 2:
        errors.append("affection: rank_thresholds must be a list of at least 2 ints")
    else:
        th_len = len(th)
        if not all(isinstance(x, int) and not isinstance(x, bool) for x in th):
            errors.append("affection: rank_thresholds must be ints")
        else:
            if th[0] != 0:
                errors.append("affection: rank_thresholds must start at 0 (got %r)" % (th[0],))
            for i in range(1, len(th)):
                if th[i] <= th[i - 1]:
                    errors.append("affection: rank_thresholds must be strictly increasing (index %d: %r <= %r)" % (i, th[i], th[i - 1]))
            if any(x < 0 or x > 100 for x in th):
                errors.append("affection: rank_thresholds values must be within 0..100")
    names = d.get("rank_names_key")
    if not isinstance(names, list) or not names:
        errors.append("affection: rank_names_key must be a non-empty list")
    else:
        if th_len and len(names) != th_len:
            errors.append("affection: rank_names_key count %d != rank_thresholds count %d" % (len(names), th_len))
        for i, k in enumerate(names):
            if not isinstance(k, str) or not k.strip():
                errors.append("affection: rank_names_key[%d] must be non-empty string" % i)
    wf = d.get("weekday_focus")
    if not isinstance(wf, dict) or not wf:
        errors.append("affection: weekday_focus must be a non-empty object")
    else:
        stats["weekday_focus"] = len(wf)
        parents = {tid for tid, t in targets.items()
                   if tid in ("lin_yue", "su_qing") or t.get("relation") in ("father", "mother", "parent")}
        for k, v in wf.items():
            ks = str(k)
            if not re.match(r"^[1-7]$", ks):
                errors.append("affection: weekday_focus key %r must be 1..7" % k)
            if not isinstance(v, str) or v not in targets:
                errors.append("affection: weekday_focus[%s] target %r not in targets" % (k, v))
            elif v in parents:
                errors.append("affection: weekday_focus[%s] must not be a parent target %s" % (k, v))
    stats["targets"] = len(targets)
    stats["thresholds"] = th_len
    return targets, stats


def validate_friend_events(all_scene_ids, char_ids, target_ids, errors):
    path = os.path.join(ROOT, "data/daily/friend_events.json")
    stats = {"chars": 0, "nodes": 0}
    if not os.path.exists(path):
        errors.append("friend_events: missing data/daily/friend_events.json")
        return stats
    try:
        d = json.load(open(path, encoding="utf-8"))
    except Exception as e:
        errors.append("friend_events: bad JSON: %s" % e)
        return stats
    if not isinstance(d, dict):
        errors.append("friend_events: root must be object")
        return stats
    chars = d.get("chars")
    if not isinstance(chars, dict):
        errors.append("friend_events: chars must be object")
        return stats
    stats["chars"] = len(chars)
    ids = set()
    flags = set()
    for cid, chain in chars.items():
        if cid not in char_ids:
            errors.append("friend_events: char %s not in characters.json" % cid)
        if not isinstance(chain, list):
            errors.append("friend_events: %s chain must be list" % cid)
            continue
        if not chain:
            errors.append("friend_events: %s chain is empty" % cid)
        for idx, node in enumerate(chain):
            stats["nodes"] += 1
            where = "friend_events %s[%d]" % (cid, idx)
            if not isinstance(node, dict):
                errors.append("%s not object" % where)
                continue
            nid = node.get("id", "")
            if not isinstance(nid, str) or not nid:
                errors.append("%s missing id" % where)
            else:
                where = "friend_events %s(%s)" % (cid, nid)
                if nid in ids:
                    errors.append("%s duplicate id %s" % (where, nid))
                ids.add(nid)
            scene = node.get("scene", "")
            if not isinstance(scene, str) or not scene:
                errors.append("%s missing scene" % where)
            elif scene not in all_scene_ids:
                errors.append("%s scene %s not found in dialogue" % (where, scene))
            if "min_aff" in node:
                ma = node.get("min_aff")
                if not isinstance(ma, int) or isinstance(ma, bool) or ma < 0 or ma > 100:
                    errors.append("%s min_aff %r must be int 0..100" % (where, ma))
            if "min_rank" in node:
                mr = node.get("min_rank")
                if not isinstance(mr, int) or isinstance(mr, bool) or mr < 1 or mr > 10:
                    errors.append("%s min_rank %r must be int 1..10" % (where, mr))
            frm = node.get("from", "")
            to = node.get("to", "")
            if frm != "" and not valid_date_str(frm):
                errors.append("%s from %r invalid date (YYYY-MM-DD)" % (where, frm))
            if to != "" and not valid_date_str(to):
                errors.append("%s to %r invalid date (YYYY-MM-DD)" % (where, to))
            if isinstance(frm, str) and isinstance(to, str) and frm and to and frm > to:
                errors.append("%s from %s > to %s" % (where, frm, to))
            place = node.get("place", "")
            if place != "" and place not in FRIEND_PLACES:
                errors.append("%s place %r not in %s" % (where, place, sorted(FRIEND_PLACES)))
            oflag = node.get("once_flag", "")
            if not isinstance(oflag, str) or not oflag.strip():
                # 运行时缺省 once_flag 时按 fe_<id>_done 处理（date_events.gd 同款规则）
                nid_def = str(node.get("id", "")).strip()
                oflag = ("fe_%s_done" % nid_def) if nid_def else ""
            if not isinstance(oflag, str) or not oflag.strip():
                errors.append("%s once_flag must be non-empty string (or node id for default fe_<id>_done)" % where)
            else:
                if oflag in flags:
                    errors.append("%s duplicate once_flag %s" % (where, oflag))
                flags.add(oflag)
            if "cond" in node:
                check_cond_keys(node.get("cond"), where, errors, target_ids)
            if "effect" in node:
                check_effect_keys(node.get("effect"), where, errors, target_ids)
    return stats


def validate_date_events(all_scene_ids, target_ids, errors):
    path = os.path.join(ROOT, "data/daily/date_events.json")
    stats = {"events": 0}
    if not os.path.exists(path):
        errors.append("date_events: missing data/daily/date_events.json")
        return stats
    try:
        d = json.load(open(path, encoding="utf-8"))
    except Exception as e:
        errors.append("date_events: bad JSON: %s" % e)
        return stats
    if not isinstance(d, dict):
        errors.append("date_events: root must be object")
        return stats
    events = d.get("events")
    if not isinstance(events, list):
        errors.append("date_events: events must be list")
        return stats
    ids = set()
    for idx, ev in enumerate(events):
        stats["events"] += 1
        where = "date_events[%d]" % idx
        if not isinstance(ev, dict):
            errors.append("%s not object" % where)
            continue
        eid = ev.get("id", "")
        if not isinstance(eid, str) or not eid:
            errors.append("%s missing id" % where)
        else:
            where = "date_events(%s)" % eid
            if eid in ids:
                errors.append("%s duplicate id %s" % (where, eid))
            ids.add(eid)
        date = ev.get("date", "")
        if not valid_date_str(date, year=2009):
            errors.append("%s date %r invalid (YYYY-MM-DD, year 2009)" % (where, date))
        elif date < "2009-03-01" or date > "2009-11-09":
            errors.append("%s date %s outside 2009-03-01..2009-11-09" % (where, date))
        phase = ev.get("phase", "")
        if not isinstance(phase, str) or phase not in DATE_EVENT_PHASES:
            errors.append("%s phase %r not in %s" % (where, phase, sorted(DATE_EVENT_PHASES)))
        scene = ev.get("scene", "")
        if not isinstance(scene, str) or not scene:
            errors.append("%s missing scene" % where)
        elif scene not in all_scene_ids:
            errors.append("%s scene %s not found in dialogue" % (where, scene))
        if "once" in ev and not isinstance(ev.get("once"), bool):
            errors.append("%s once must be bool" % where)
        fn = ev.get("family_night", False)
        if not isinstance(fn, bool):
            errors.append("%s family_night must be bool" % where)
        for sk in ("stay_scene", "go_scene", "morning_scene"):
            sv = ev.get(sk, "")
            if not isinstance(sv, str):
                errors.append("%s %s must be string" % (where, sk))
            elif sv != "" and sv not in all_scene_ids:
                errors.append("%s %s %s not found in dialogue" % (where, sk, sv))
        if fn is True:
            for sk in ("stay_scene", "go_scene", "morning_scene"):
                sv = ev.get(sk, "")
                if not isinstance(sv, str) or not sv:
                    errors.append("%s family_night requires %s" % (where, sk))
        if "sub_scenes" in ev:
            subs = ev.get("sub_scenes")
            if not isinstance(subs, dict):
                errors.append("%s sub_scenes must be object" % where)
            else:
                for k, v in subs.items():
                    if target_ids and k not in target_ids:
                        errors.append("%s sub_scenes unknown char %s" % (where, k))
                    if not isinstance(v, str) or not v:
                        errors.append("%s sub_scenes[%s] scene must be non-empty string" % (where, k))
                    elif v not in all_scene_ids:
                        errors.append("%s sub_scenes[%s] scene %s not found in dialogue" % (where, k, v))
        if "cond" in ev:
            check_cond_keys(ev.get("cond"), where, errors, target_ids)
        if "effect" in ev:
            check_effect_keys(ev.get("effect"), where, errors, target_ids)
    return stats


def main():
    chars = {}
    char_ids = set()
    cd = json.load(open(os.path.join(ROOT, "data/characters.json"), encoding="utf-8"))
    for c in cd["characters"]:
        chars[c["id"]] = c
        char_ids.add(c["id"])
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
    # v2.7：把其它运行时对白文件（chapter0/1/2 + chapter_friends）也计入场景表，用于日常事件 scene 校验
    all_scene_ids = set(scenes.keys())
    for fname in ("chapter0.json", "chapter1.json", "chapter2.json", "chapter_friends.json"):
        p = os.path.join(ROOT, "data", "dialogues", fname)
        if not os.path.exists(p):
            continue
        try:
            dd = json.load(open(p, encoding="utf-8"))
        except Exception:
            continue
        for sc in dd.get("scenes", []):
            sid = sc.get("id", "")
            if isinstance(sid, str) and sid:
                all_scene_ids.add(sid)
    # v2.7：好感表 / 伙伴支线 / 固定日期事件校验
    target_ids, aff_stats = validate_affection(char_ids, errors)
    fe_stats = validate_friend_events(all_scene_ids, char_ids, target_ids, errors)
    de_stats = validate_date_events(all_scene_ids, target_ids, errors)
    print("affection: targets=%d thresholds=%d weekday_focus=%d" % (
        aff_stats.get("targets", 0), aff_stats.get("thresholds", 0), aff_stats.get("weekday_focus", 0)))
    print("friend_events: chars=%d nodes=%d" % (fe_stats.get("chars", 0), fe_stats.get("nodes", 0)))
    print("date_events: events=%d" % de_stats.get("events", 0))
    unused = [s for s in scenes if s not in flow_scenes and not s.startswith("c2_0") ] if flow_scenes else []
    print("errors=%d warnings=%d" % (len(errors), len(warns)))
    for e in errors[:80]:
        print("  ERR", e)
    for w in warns[:20]:
        print("  WARN", w)
    if not errors:
        print("ALL OK")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
