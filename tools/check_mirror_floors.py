#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""校验 data/mirror_floors.json（镜界 200 层迷宫布局数据）。

用法：
    zcode-python tools/check_mirror_floors.py
    zcode-python tools/check_mirror_floors.py --path data/mirror_floors.json

检查内容：
- 顶层 schema / 10 个主题分段（每段 20 层）/ 200 层连续编号；
- 每层 6–10 个房间（无 replica 的楼层 6–9，有 replica 的楼层 7–10）、入口在中心 (2,2)、
  格子不重复、links 正交相邻且双向对称、全层连通、树 + 0–2 条环路、连接层级差 <= 1、无孤立房；
- 每层恰好 1 个 entrance / exit / rift / treasure，0–1 个 shop/rest（二选一），
  0–1 个 elite，普通战斗房数量符合规则；Boss 层（floor % 5 == 0）另有 1 个 boss 房
  且至少 2 个普通 combat 房；第 200 层 Boss = reflection_linzhou，其余 = shard_guardian；
- 楼层类型 kind（v2.7）：枚举 normal/treasure/horde/elite/rare/boss；Boss 层必须 boss，
  第 1–4 层必须 normal；第 5 层起非 Boss 层必须等于确定性 FNV 哈希+权重
  （normal 60 / treasure 14 / horde 14 / elite 7 / rare 5）算出的类型；
  非 Boss 层分布：normal 50–70%，treasure/horde/elite/rare 各 >= 5 层且各 <= 25%，
  五类合计 100%（= 160 层）；elite 强敌层必须恰好有 1 间精英房；
- replica（v2.4 复制品教室）：每层 0–1 间，只允许 30 层起的非 Boss 层（≥30 非 Boss 楼层比例约 12%）；
  无 monsters/elite/chest/portal/event；
- portals 三键 return/next/rift 齐全、互不相同且与房间 portal 字段一致；
  exit 到 entrance 图距离 >= 2 且为最深节点之一（实际取最深），rift 距离 >= 2；
- 怪物 kind 在全集与当层已解锁池内；每个战斗/精英房至少 2 种不同 kind；
  全层至少 3 种（第 1–2 层至少 2 种）；战斗房怪物数量按层数范围；精英房 2–4 只且
  26 层起至少含 1 只高阶怪；Boss 房 monsters 为空；
- 汇总统计：房间数范围、各类型总数、Boss 层数、连通/出口/下一层入口、
  特殊房比例（>= 50%）、非 Boss 层精英房比例（30–42%，v2.7 强敌层保底精英房后）、
  楼层类型分布、怪物种类数统计等。

全部通过退出码 0，否则输出 FAIL 明细并返回 1。
"""
from __future__ import annotations

import argparse
import json
import sys
from collections import Counter, deque
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_PATH = ROOT / "data" / "mirror_floors.json"

MAX_FLOOR = 200
GRID_SIZE = 5
CENTER = (2, 2)
SIZE_LIMIT_KB = 600

EXPECTED_THEMES = [
    ("mirror_corridor", 1, 20),
    ("shadow_nest", 21, 40),
    ("glass_garden", 41, 60),
    ("echo_abyss", 61, 80),
    ("reflection_hall", 81, 100),
    ("deep_mirror", 101, 120),
    ("cracked_vault", 121, 140),
    ("frozen_glass", 141, 160),
    ("void_throne", 161, 180),
    ("final_glass", 181, 200),
]
EXTRA_BOSS_FLOORS = {20, 50, 100, 150, 195, 200}
FINAL_FLOOR = 200

ROOM_TYPES = ("entrance", "combat", "elite", "treasure", "shop", "rest", "exit", "boss", "rift", "replica")
ROOM_TYPE_ORDER = ("entrance", "combat", "elite", "treasure", "shop", "rest", "exit", "boss", "rift", "replica")
REPLICA_MIN_FLOOR = 30
REPLICA_RATIO_MIN = 0.06
REPLICA_RATIO_MAX = 0.20
PORTAL_VALUES = {"", "return", "next", "rift"}
EVENT_VALUES = {"", "shop", "rest"}
TOP_KEYS = {"version", "grid_size", "max_floor", "themes", "floors"}
THEME_KEYS = {"id", "from", "to", "name_key"}
FLOOR_KINDS = ("normal", "treasure", "horde", "elite", "rare", "boss")
NON_BOSS_KINDS = ("normal", "treasure", "horde", "elite", "rare")
SPECIAL_KINDS = ("treasure", "horde", "elite", "rare")
# v2.7 与 tools/gen_mirror_floors.py 保持一致：确定性 FNV-1a + 权重
FLOOR_KIND_WEIGHTS = (
    ("normal", 60),
    ("treasure", 14),
    ("horde", 14),
    ("elite", 7),
    ("rare", 5),
)
FLOOR_KIND_FIXED_NORMAL_MAX = 4
FLOOR_KEYS = {"floor", "theme", "kind", "is_boss", "boss", "rooms", "portals"}
ROOM_KEYS = {"id", "type", "col", "row", "links", "monsters", "elite", "chest", "portal", "event"}
PORTAL_KEYS = {"return", "next", "rift"}

FULL_MONSTER_KINDS = {
    "mirror_shard", "mirror_wisp", "shadow_hand", "watcher_eye", "cracked_mask",
    "glass_spider", "echo_bat", "reflect_mage", "shard_knight", "mirror_priest",
    "mimic_chest", "crystal_golem",
}
HIGH_TIER_KINDS = {"reflect_mage", "shard_knight", "crystal_golem"}

THEME_BY_FLOOR = {}
for _tid, _a, _b in EXPECTED_THEMES:
    for _f in range(_a, _b + 1):
        THEME_BY_FLOOR[_f] = _tid


def is_int(v) -> bool:
    return isinstance(v, int) and not isinstance(v, bool)


def is_boss_floor(floor: int) -> bool:
    return (floor % 5 == 0) or (floor in EXTRA_BOSS_FLOORS)


def _fnv1a(text: str) -> int:
    """32 位 FNV-1a（与生成器同一算法，保证类型只由层号决定且可重跑）。"""
    h = 2166136261
    for ch in text:
        h ^= ord(ch)
        h = (h * 16777619) & 0xFFFFFFFF
    return h


def expected_floor_kind(floor: int) -> str:
    if is_boss_floor(floor):
        return "boss"
    if floor <= FLOOR_KIND_FIXED_NORMAL_MAX:
        return "normal"
    roll = _fnv1a("floor_kind|%d" % floor) % 100
    acc = 0
    for kind, weight in FLOOR_KIND_WEIGHTS:
        acc += weight
        if roll < acc:
            return kind
    return "normal"


def allowed_monster_kinds(floor: int) -> set[str]:
    """严格对应设计文档的怪物池解锁表。"""
    pool = {"mirror_shard", "mirror_wisp", "shadow_hand", "watcher_eye", "cracked_mask"}
    if floor >= 6:
        pool.add("glass_spider")
    if floor >= 11:
        pool.update(("echo_bat", "mimic_chest"))
    if floor >= 26:
        pool.update(("reflect_mage", "shard_knight"))
    if floor >= 51:
        pool.update(("mirror_priest", "crystal_golem"))
    return pool


def combat_count_range(floor: int, is_boss: bool) -> tuple[int, int]:
    if floor < 26:
        lo, hi = 2, 3
    elif floor < 101:
        lo, hi = 3, 4
    else:
        lo, hi = 3, 5
    if is_boss:
        hi = max(lo, hi - 1)
    return lo, hi


def validate(data, file_size_bytes: int | None = None):
    errors: list[str] = []

    def err(msg: str) -> None:
        errors.append(msg)

    stats: dict = {
        "room_hist": Counter(),
        "type_totals": Counter(),
        "boss_floors": 0,
        "boss_names": Counter(),
        "nonboss_floors": 0,
        "elite_nonboss": 0,
        "elite_boss": 0,
        "special_floors": 0,
        "shop_floors": 0,
        "rest_floors": 0,
        "replica_floors": 0,
        "replica_eligible": 0,
        "replica_boss": 0,
        "loops_hist": Counter(),
        "connected_ok": 0,
        "portals_ok": 0,
        "exit_dists": [],
        "rift_dists": [],
        "exit_deepest_ok": 0,
        "exit_checked": 0,
        "rift_checked": 0,
        "floor_kind_counts": [],
        "floor12_kind_counts": [],
        "floor_kind_totals": Counter(),
        "nonboss_kind_totals": Counter(),
        "elite_kind_floors": 0,
        "elite_kind_with_room": 0,
        "kind_appearances": Counter(),
        "kind_floors": Counter(),
        "combat_count_hist": Counter(),
        "elite_count_hist": Counter(),
        "combat_rooms": 0,
        "combat_monsters_total": 0,
        "elite_rooms": 0,
        "elite_monsters_total": 0,
        "theme_floors": Counter(),
        "floors_valid": 0,
    }

    if not isinstance(data, dict):
        err("top-level: JSON root 不是对象")
        return errors, stats

    if set(data.keys()) != TOP_KEYS:
        err("top-level: keys 不符合 schema: %s" % sorted(data.keys()))
    if data.get("version") != 1:
        err("top-level: version=%r，期望 1" % (data.get("version"),))
    if data.get("grid_size") != GRID_SIZE:
        err("top-level: grid_size=%r，期望 %d" % (data.get("grid_size"), GRID_SIZE))
    if data.get("max_floor") != MAX_FLOOR:
        err("top-level: max_floor=%r，期望 %d" % (data.get("max_floor"), MAX_FLOOR))

    themes = data.get("themes")
    if not isinstance(themes, list):
        err("top-level: themes 不是数组")
        themes = []
    if len(themes) != len(EXPECTED_THEMES):
        err("top-level: themes 数量 %d != %d" % (len(themes), len(EXPECTED_THEMES)))
    for i, (exp_id, exp_from, exp_to) in enumerate(EXPECTED_THEMES):
        if i >= len(themes):
            break
        t = themes[i]
        if not isinstance(t, dict):
            err("themes[%d]: 不是对象" % i)
            continue
        if set(t.keys()) != THEME_KEYS:
            err("themes[%d]: keys 不符合 schema: %s" % (i, sorted(t.keys())))
        if t.get("id") != exp_id:
            err("themes[%d]: id=%r，期望 %r" % (i, t.get("id"), exp_id))
        if t.get("from") != exp_from or t.get("to") != exp_to:
            err("themes[%d]: 范围 %r-%r，期望 %d-%d" % (i, t.get("from"), t.get("to"), exp_from, exp_to))
        exp_key = "dungeon.theme.%s" % exp_id
        if t.get("name_key") != exp_key:
            err("themes[%d]: name_key=%r，期望 %r" % (i, t.get("name_key"), exp_key))

    if file_size_bytes is not None:
        if file_size_bytes > SIZE_LIMIT_KB * 1024:
            err("file size: %.1fKB 超过 %dKB 上限" % (file_size_bytes / 1024.0, SIZE_LIMIT_KB))

    floors = data.get("floors")
    if not isinstance(floors, list):
        err("top-level: floors 不是数组")
        floors = []
    if len(floors) != MAX_FLOOR:
        err("top-level: floors 数量 %d != %d" % (len(floors), MAX_FLOOR))

    seen_floors = set()
    for idx, fl in enumerate(floors):
        exp_floor = idx + 1
        if not isinstance(fl, dict):
            err("floors[%d]: 不是对象" % idx)
            continue
        fnum = fl.get("floor")
        if not is_int(fnum) or fnum != exp_floor:
            err("floors[%d]: floor=%r，期望 %d" % (idx, fnum, exp_floor))
        if not is_int(fnum) or not (1 <= fnum <= MAX_FLOOR):
            fnum = exp_floor
        if fnum in seen_floors:
            err("floors[%d]: 重复 floor %d" % (idx, fnum))
        seen_floors.add(fnum)
        tag = "floor %d" % fnum

        if set(fl.keys()) != FLOOR_KEYS:
            err("%s: keys 不符合 schema: %s" % (tag, sorted(fl.keys())))
        expected_theme = THEME_BY_FLOOR.get(fnum)
        if fl.get("theme") != expected_theme:
            err("%s: theme=%r，期望 %r" % (tag, fl.get("theme"), expected_theme))
        stats["theme_floors"][fl.get("theme")] += 1

        is_boss = is_boss_floor(fnum)
        kind = fl.get("kind")
        expected_kind = expected_floor_kind(fnum)
        if not isinstance(kind, str) or kind not in FLOOR_KINDS:
            err("%s: kind=%r 非法（允许 %s）" % (tag, kind, "/".join(FLOOR_KINDS)))
        else:
            if kind != expected_kind:
                err("%s: kind=%r，期望 %r（确定性哈希+权重）" % (tag, kind, expected_kind))
            stats["floor_kind_totals"][kind] += 1
            if not is_boss:
                stats["nonboss_kind_totals"][kind] += 1
        if is_boss and kind != "boss":
            err("%s: Boss 层 kind=%r，必须为 boss" % (tag, kind))
        if (not is_boss) and kind == "boss":
            err("%s: 非 Boss 层 kind 不能为 boss" % tag)
        if fnum <= FLOOR_KIND_FIXED_NORMAL_MAX and kind != "normal":
            err("%s: 第 1–%d 层 kind=%r，必须为 normal" % (tag, FLOOR_KIND_FIXED_NORMAL_MAX, kind))
        if fl.get("is_boss") is not is_boss:
            err("%s: is_boss=%r，期望 %r" % (tag, fl.get("is_boss"), is_boss))
        expected_boss = ""
        if is_boss:
            expected_boss = "reflection_linzhou" if fnum == FINAL_FLOOR else "shard_guardian"
        if fl.get("boss") != expected_boss:
            err("%s: boss=%r，期望 %r" % (tag, fl.get("boss"), expected_boss))
        if is_boss:
            stats["boss_floors"] += 1
            stats["boss_names"][fl.get("boss")] += 1
        else:
            stats["nonboss_floors"] += 1

        rooms_raw = fl.get("rooms")
        if not isinstance(rooms_raw, list):
            err("%s: rooms 不是数组" % tag)
            continue
        n_rooms = len(rooms_raw)
        stats["room_hist"][n_rooms] += 1
        if not (6 <= n_rooms <= 10):
            err("%s: 房间数 %d 不在 6..10" % (tag, n_rooms))

        room_by_id: dict[str, dict] = {}
        cells_seen: dict[tuple, str] = {}
        for ri, room in enumerate(rooms_raw):
            rtag = "%s room[%d]" % (tag, ri)
            if not isinstance(room, dict):
                err("%s: 不是对象" % rtag)
                continue
            if set(room.keys()) != ROOM_KEYS:
                err("%s: keys 不符合 schema: %s" % (rtag, sorted(room.keys())))
            rid = room.get("id")
            if not isinstance(rid, str) or rid == "":
                err("%s: id 无效: %r" % (rtag, rid))
                continue
            if rid in room_by_id:
                err("%s: 重复 id %r" % (rtag, rid))
                continue
            room_by_id[rid] = room
            rtype = room.get("type")
            if rtype not in ROOM_TYPES:
                err("%s: 未知 type=%r" % (rtag, rtype))
            else:
                stats["type_totals"][rtype] += 1
            col, row = room.get("col"), room.get("row")
            if not (is_int(col) and is_int(row) and 0 <= col < GRID_SIZE and 0 <= row < GRID_SIZE):
                err("%s: col/row 无效: %r,%r" % (rtag, col, row))
            elif (col, row) in cells_seen:
                err("%s: 格子 (%d,%d) 与 %s 重复" % (rtag, col, row, cells_seen[(col, row)]))
            else:
                cells_seen[(col, row)] = rid
            monsters = room.get("monsters")
            if not isinstance(monsters, list) or any(not isinstance(m, str) for m in monsters):
                err("%s: monsters 必须是字符串数组" % rtag)
            for bf in ("elite", "chest"):
                if not isinstance(room.get(bf), bool):
                    err("%s: %s 必须是 bool" % (rtag, bf))
            if room.get("portal") not in PORTAL_VALUES:
                err("%s: portal=%r 非法" % (rtag, room.get("portal")))
            if room.get("event") not in EVENT_VALUES:
                err("%s: event=%r 非法" % (rtag, room.get("event")))

        # 按类型收集房间 id
        ids_by_type: dict[str, list[str]] = {t: [] for t in ROOM_TYPES}
        for rid, room in room_by_id.items():
            t = room.get("type")
            if t in ids_by_type:
                ids_by_type[t].append(rid)
        entrance_ids = ids_by_type["entrance"]
        exit_ids = ids_by_type["exit"]
        rift_ids = ids_by_type["rift"]
        treasure_ids = ids_by_type["treasure"]
        shop_ids = ids_by_type["shop"]
        rest_ids = ids_by_type["rest"]
        elite_ids = ids_by_type["elite"]
        boss_ids = ids_by_type["boss"]
        combat_ids = ids_by_type["combat"]
        replica_ids = ids_by_type["replica"]
        unknowns = [rid for rid, r in room_by_id.items() if r.get("type") not in ROOM_TYPES]
        if unknowns:
            err("%s: 存在未知类型房间 %s" % (tag, unknowns))

        # 每层基础房间数量规则
        if len(entrance_ids) != 1:
            err("%s: entrance 数量 %d != 1" % (tag, len(entrance_ids)))
        if len(exit_ids) != 1:
            err("%s: exit 数量 %d != 1" % (tag, len(exit_ids)))
        if len(rift_ids) != 1:
            err("%s: rift 数量 %d != 1" % (tag, len(rift_ids)))
        if len(treasure_ids) != 1:
            err("%s: treasure 数量 %d != 1" % (tag, len(treasure_ids)))
        if len(shop_ids) > 1 or len(rest_ids) > 1 or len(shop_ids) + len(rest_ids) > 1:
            err("%s: shop/rest 总数 %d 超过 1" % (tag, len(shop_ids) + len(rest_ids)))
        if len(elite_ids) > 1:
            err("%s: elite 数量 %d 超过 1" % (tag, len(elite_ids)))
        # v2.7 强敌层：必须恰好有 1 间精英房（无精英房时生成阶段把最深普通战斗房升级）
        if kind == "elite":
            stats["elite_kind_floors"] += 1
            if len(elite_ids) != 1:
                err("%s: elite 强敌层应有 1 间精英房，实际 %d" % (tag, len(elite_ids)))
            else:
                stats["elite_kind_with_room"] += 1
        # replica（v2.4 复制品教室）：每层最多 1 间、只允许 30 层起的非 Boss 层
        if len(replica_ids) > 1:
            err("%s: replica 数量 %d 超过 1" % (tag, len(replica_ids)))
        if replica_ids:
            stats["replica_floors"] += 1
            if is_boss:
                stats["replica_boss"] += 1
                err("%s: Boss 层不允许出现 replica 房 %s" % (tag, replica_ids))
            if fnum < REPLICA_MIN_FLOOR:
                err("%s: replica 房只允许出现在 %d 层及以上" % (tag, REPLICA_MIN_FLOOR))
        if not replica_ids and n_rooms > 9:
            err("%s: 无 replica 的楼层房间数 %d 超过 9" % (tag, n_rooms))
        if replica_ids and n_rooms < 7:
            err("%s: 有 replica 的楼层房间数 %d 少于 7" % (tag, n_rooms))
        if (not is_boss) and fnum >= REPLICA_MIN_FLOOR:
            stats["replica_eligible"] += 1
        if is_boss:
            if len(boss_ids) != 1:
                err("%s: Boss 层 boss 房数量 %d != 1" % (tag, len(boss_ids)))
            if len(combat_ids) < 2:
                err("%s: Boss 层普通 combat 房数量 %d < 2" % (tag, len(combat_ids)))
            stats["elite_boss"] += len(elite_ids)
        else:
            if boss_ids:
                err("%s: 非 Boss 层出现 boss 房 %s" % (tag, boss_ids))
            if not (2 <= len(combat_ids) <= 4):
                err("%s: 非 Boss 层 combat 房数量 %d 不在 2..4" % (tag, len(combat_ids)))
            if len(combat_ids) + len(elite_ids) < 2:
                err("%s: 普通/精英战斗房合计 %d < 2" % (tag, len(combat_ids) + len(elite_ids)))
            stats["elite_nonboss"] += len(elite_ids)
        spec_n = len(shop_ids) + len(rest_ids)
        if spec_n:
            stats["special_floors"] += 1
        if shop_ids:
            stats["shop_floors"] += 1
        if rest_ids:
            stats["rest_floors"] += 1
        if is_boss and len(combat_ids) > 4:
            err("%s: Boss 层 combat 房数量 %d 超过设计上限 4" % (tag, len(combat_ids)))

        # 入口必须在中心 (2,2)
        if len(entrance_ids) == 1:
            ent = room_by_id[entrance_ids[0]]
            if (ent.get("col"), ent.get("row")) != CENTER:
                err("%s: entrance 在 (%r,%r)，期望中心 %s" % (tag, ent.get("col"), ent.get("row"), CENTER))

        # links：正交相邻、双向对称、去重、不指向自身/未知房间
        link_sets: dict[str, set[str]] = {}
        for rid, room in room_by_id.items():
            links = room.get("links")
            if not isinstance(links, list):
                err("%s %s: links 不是数组" % (tag, rid))
                link_sets[rid] = set()
                continue
            seen_links = set()
            for lid in links:
                if not isinstance(lid, str):
                    err("%s %s: links 含非字符串 %r" % (tag, rid, lid))
                    continue
                if lid == rid:
                    err("%s %s: 自环 link" % (tag, rid))
                    continue
                if lid not in room_by_id:
                    err("%s %s: link 指向未知房间 %r" % (tag, rid, lid))
                    continue
                if lid in seen_links:
                    err("%s %s: links 重复 %r" % (tag, rid, lid))
                    continue
                seen_links.add(lid)
                c1, r1 = room.get("col"), room.get("row")
                c2, r2 = room_by_id[lid].get("col"), room_by_id[lid].get("row")
                if is_int(c1) and is_int(r1) and is_int(c2) and is_int(r2):
                    if abs(c1 - c2) + abs(r1 - r2) != 1:
                        err("%s: link %s-%s 不是上下左右相邻格" % (tag, rid, lid))
            link_sets[rid] = seen_links
        for rid, ls in link_sets.items():
            for lid in ls:
                if rid not in link_sets.get(lid, set()):
                    err("%s: link %s->%s 不对称（缺反向）" % (tag, rid, lid))
        for rid, room in room_by_id.items():
            if n_rooms > 1 and not link_sets.get(rid):
                err("%s %s: 孤立房（无 link）" % (tag, rid))

        # 连通性 + BFS 层级
        start_id = entrance_ids[0] if len(entrance_ids) == 1 else next(iter(room_by_id), None)
        dist: dict[str, int] = {}
        if start_id is not None:
            dist[start_id] = 0
            dq = deque([start_id])
            while dq:
                u = dq.popleft()
                for v in link_sets.get(u, ()):
                    if v not in dist:
                        dist[v] = dist[u] + 1
                        dq.append(v)
            if len(dist) != len(room_by_id):
                err("%s: 房间不连通（可达 %d/%d）" % (tag, len(dist), len(room_by_id)))
            else:
                stats["connected_ok"] += 1
            for u, ls in link_sets.items():
                if u not in dist:
                    continue
                for v in ls:
                    if v in dist and abs(dist[u] - dist[v]) > 1:
                        err("%s: 连接 %s-%s 的 BFS 层级差 > 1" % (tag, u, v))

        # 环路数（树 + 0–2 条额外环路）
        edge_count = sum(len(ls) for ls in link_sets.values()) // 2
        cycles = edge_count - (len(room_by_id) - 1) if room_by_id else 0
        stats["loops_hist"][cycles] += 1
        if not (0 <= cycles <= 2):
            err("%s: 环路数 %d 不在 0..2（E=%d, V=%d）" % (tag, cycles, edge_count, len(room_by_id)))

        # portals 字段与映射
        portals = fl.get("portals")
        if not isinstance(portals, dict):
            err("%s: portals 不是对象" % tag)
            portals = {}
        else:
            if set(portals.keys()) != PORTAL_KEYS:
                err("%s: portals keys 不符合 schema: %s" % (tag, sorted(portals.keys())))
        for pk in ("return", "next", "rift"):
            target = portals.get(pk)
            if not isinstance(target, str) or target not in room_by_id:
                err("%s: portals.%s=%r 不是有效房间 id" % (tag, pk, target))
        if len(entrance_ids) == 1:
            if room_by_id[entrance_ids[0]].get("portal") != "return":
                err("%s: entrance 的 portal 必须是 \"return\"" % tag)
            if portals.get("return") != entrance_ids[0]:
                err("%s: portals.return=%r 应指向 entrance %s" % (tag, portals.get("return"), entrance_ids[0]))
        if len(exit_ids) == 1:
            if room_by_id[exit_ids[0]].get("portal") != "next":
                err("%s: exit 的 portal 必须是 \"next\"" % tag)
            if portals.get("next") != exit_ids[0]:
                err("%s: portals.next=%r 应指向 exit %s" % (tag, portals.get("next"), exit_ids[0]))
        if len(rift_ids) == 1:
            if room_by_id[rift_ids[0]].get("portal") != "rift":
                err("%s: rift 的 portal 必须是 \"rift\"" % tag)
            if portals.get("rift") != rift_ids[0]:
                err("%s: portals.rift=%r 应指向 rift %s" % (tag, portals.get("rift"), rift_ids[0]))
        portal_targets = [portals.get(k) for k in ("return", "next", "rift")]
        if all(isinstance(x, str) and x in room_by_id for x in portal_targets):
            if len(set(portal_targets)) != 3:
                err("%s: portals return/next/rift 必须指向 3 个不同房间" % tag)
            else:
                stats["portals_ok"] += 1

        # 出口/裂隙到入口的图距离
        if len(exit_ids) == 1 and exit_ids[0] in dist:
            ed = dist[exit_ids[0]]
            stats["exit_dists"].append(ed)
            stats["exit_checked"] += 1
            if ed < 2:
                err("%s: exit 到 entrance 距离 %d < 2" % (tag, ed))
            max_dist = max(dist.values())
            if ed != max_dist:
                err("%s: exit 距离 %d 不是最深 %d" % (tag, ed, max_dist))
            else:
                stats["exit_deepest_ok"] += 1
        if len(rift_ids) == 1 and rift_ids[0] in dist:
            rd = dist[rift_ids[0]]
            stats["rift_dists"].append(rd)
            stats["rift_checked"] += 1
            if rd < 2:
                err("%s: rift 到 entrance 距离 %d < 2" % (tag, rd))

        # 逐房间字段一致性
        for rid, room in room_by_id.items():
            rtype = room.get("type")
            ms_raw = room.get("monsters")
            ms = ms_raw if isinstance(ms_raw, list) else []
            elite = room.get("elite")
            chest = room.get("chest")
            portal = room.get("portal")
            event = room.get("event")
            rtag = "%s %s(%s)" % (tag, rid, rtype)

            def need(cond: bool, msg: str) -> None:
                if not cond:
                    err("%s: %s" % (rtag, msg))

            if rtype == "entrance":
                need(portal == "return", "portal 应为 return")
                need(event == "", "event 应为空")
                need(elite is False, "elite 应为 false")
                need(chest is False, "chest 应为 false")
                need(ms == [], "monsters 应为空")
            elif rtype == "combat":
                need(portal == "", "portal 应为空")
                need(event == "", "event 应为空")
                need(elite is False, "elite 应为 false")
                need(chest is False, "chest 应为 false")
                need(len(ms) > 0, "monsters 不能为空")
            elif rtype == "elite":
                need(portal == "", "portal 应为空")
                need(event == "", "event 应为空")
                need(elite is True, "elite 应为 true")
                need(chest is False, "chest 应为 false")
                need(len(ms) > 0, "monsters 不能为空")
            elif rtype == "treasure":
                need(portal == "", "portal 应为空")
                need(event == "", "event 应为空")
                need(elite is False, "elite 应为 false")
                need(chest is True, "chest 应为 true")
                need(ms == [], "monsters 应为空")
            elif rtype == "shop":
                need(portal == "", "portal 应为空")
                need(event == "shop", "event 应为 shop")
                need(elite is False, "elite 应为 false")
                need(chest is False, "chest 应为 false")
                need(ms == [], "monsters 应为空")
            elif rtype == "rest":
                need(portal == "", "portal 应为空")
                need(event == "rest", "event 应为 rest")
                need(elite is False, "elite 应为 false")
                need(chest is False, "chest 应为 false")
                need(ms == [], "monsters 应为空")
            elif rtype == "exit":
                need(portal == "next", "portal 应为 next")
                need(event == "", "event 应为空")
                need(elite is False, "elite 应为 false")
                need(chest is False, "chest 应为 false")
                need(ms == [], "monsters 应为空")
            elif rtype == "rift":
                need(portal == "rift", "portal 应为 rift")
                need(event == "", "event 应为空")
                need(elite is False, "elite 应为 false")
                need(chest is False, "chest 应为 false")
                need(ms == [], "monsters 应为空")
            elif rtype == "boss":
                need(portal == "", "portal 应为空")
                need(event == "", "event 应为空")
                need(elite is False, "elite 应为 false")
                need(chest is False, "chest 应为 false")
                need(ms == [], "monsters 应为空（Boss 由程序单独生成）")
            elif rtype == "replica":
                need(portal == "", "portal 应为空")
                need(event == "", "event 应为空（replica 用 type 区分，event 必须为空）")
                need(elite is False, "elite 应为 false")
                need(chest is False, "chest 应为 false")
                need(ms == [], "monsters 应为空")

        # 怪物池 / 数量 / 多样性
        allowed = allowed_monster_kinds(fnum)
        lo, hi = combat_count_range(fnum, is_boss)
        floor_kinds: set[str] = set()
        for rid, room in room_by_id.items():
            rtype = room.get("type")
            ms_raw = room.get("monsters")
            if not isinstance(ms_raw, list):
                continue
            if any(not isinstance(m, str) for m in ms_raw):
                continue
            ms = list(ms_raw)
            if rtype in ("combat", "elite"):
                if len(set(ms)) < 2:
                    err("%s %s(%s): 至少需要 2 种不同 monster kind，实际 %r" % (tag, rid, rtype, ms))
                for k in ms:
                    if k not in FULL_MONSTER_KINDS:
                        err("%s %s(%s): 未知 monster kind %r" % (tag, rid, rtype, k))
                        continue
                    stats["kind_appearances"][k] += 1
                    if k not in allowed:
                        err("%s %s(%s): kind %r 在 %d 层尚未解锁" % (tag, rid, rtype, k, fnum))
                    floor_kinds.add(k)
                if rtype == "combat":
                    stats["combat_rooms"] += 1
                    stats["combat_monsters_total"] += len(ms)
                    stats["combat_count_hist"][len(ms)] += 1
                    if not (lo <= len(ms) <= hi):
                        err("%s %s(combat): 怪物数 %d 不在 [%d,%d]" % (tag, rid, len(ms), lo, hi))
                else:
                    stats["elite_rooms"] += 1
                    stats["elite_monsters_total"] += len(ms)
                    stats["elite_count_hist"][len(ms)] += 1
                    if not (2 <= len(ms) <= 4):
                        err("%s %s(elite): 怪物数 %d 不在 2..4" % (tag, rid, len(ms)))
                    if fnum >= 26 and not any(k in HIGH_TIER_KINDS for k in ms):
                        err("%s %s(elite): 26 层起应尽量包含高阶怪（%s 之一），实际 %r"
                            % (tag, rid, "/".join(sorted(HIGH_TIER_KINDS)), ms))
            else:
                if ms:
                    err("%s %s(%s): 非战斗房 monsters 应为空，实际 %r" % (tag, rid, rtype, ms))
        req_kinds = 2 if fnum <= 2 else 3
        if len(floor_kinds) < req_kinds:
            err("%s: 全层怪物种类数 %d < %d（%s）" % (tag, len(floor_kinds), req_kinds, sorted(floor_kinds)))
        stats["floor_kind_counts"].append(len(floor_kinds))
        if fnum <= 2:
            stats["floor12_kind_counts"].append(len(floor_kinds))
        for k in floor_kinds:
            stats["kind_floors"][k] += 1
        stats["floors_valid"] += 1

    # ---- 全局统计约束 ----
    n_floors = len(floors)
    if stats["nonboss_floors"] != 160:
        err("非 Boss 层数量 %d != 160" % stats["nonboss_floors"])
    if stats["boss_floors"] != 40:
        err("Boss 层数量 %d != 40（每 5 层一个）" % stats["boss_floors"])
    if stats["boss_names"].get("reflection_linzhou", 0) != 1:
        err("reflection_linzhou 应只在第 200 层出现一次，实际 %d" % stats["boss_names"].get("reflection_linzhou", 0))
    if stats["boss_names"].get("shard_guardian", 0) != 39:
        err("shard_guardian 应出现 39 次，实际 %d" % stats["boss_names"].get("shard_guardian", 0))
    for tid, a, b in EXPECTED_THEMES:
        if stats["theme_floors"].get(tid, 0) != (b - a + 1):
            err("主题 %s 的楼层数 %d != %d" % (tid, stats["theme_floors"].get(tid, 0), b - a + 1))

    special_ratio = stats["special_floors"] / float(n_floors) if n_floors else 0.0
    if special_ratio < 0.50:
        err("特殊房楼层比例 %.1f%% < 50%%" % (special_ratio * 100.0))
    # v2.7 非 Boss 层精英房：原有 ~30% 节拍 + 约 7.5% 强敌层保底精英房 → 30%..42%
    elite_ratio = stats["elite_nonboss"] / float(stats["nonboss_floors"]) if stats["nonboss_floors"] else 0.0
    if not (0.30 <= elite_ratio <= 0.42):
        err("非 Boss 层精英房比例 %.1f%% 不在 30%%..42%%" % (elite_ratio * 100.0))

    # ---- v2.7 楼层类型 kind 全局校验 ----
    kind_totals = stats["floor_kind_totals"]
    nb_kinds = stats["nonboss_kind_totals"]
    nb_total = stats["nonboss_floors"]
    if kind_totals.get("boss", 0) != stats["boss_floors"]:
        err("kind=boss 层数 %d != Boss 层数 %d" % (kind_totals.get("boss", 0), stats["boss_floors"]))
    if sum(nb_kinds.values()) != nb_total:
        err("非 Boss 层 kind 合计 %d != %d" % (sum(nb_kinds.values()), nb_total))
    if nb_total > 0:
        normal_n = nb_kinds.get("normal", 0)
        normal_ratio = normal_n / float(nb_total)
        if not (0.50 <= normal_ratio <= 0.70):
            err("非 Boss 层 normal 占比 %.1f%%（%d/%d）不在 50%%..70%%" % (
                normal_ratio * 100.0, normal_n, nb_total))
        for k in SPECIAL_KINDS:
            n = nb_kinds.get(k, 0)
            ratio = n / float(nb_total)
            if n < 5:
                err("非 Boss 层 kind=%s 层数 %d < 5" % (k, n))
            if ratio > 0.25:
                err("非 Boss 层 kind=%s 层数 %d 占比 %.1f%% > 25%%" % (k, n, ratio * 100.0))
        if normal_n + sum(nb_kinds.get(k, 0) for k in SPECIAL_KINDS) != nb_total:
            err("非 Boss 层五类 kind 合计 %d != %d（应占 100%%）" % (
                normal_n + sum(nb_kinds.get(k, 0) for k in SPECIAL_KINDS), nb_total))
    if stats["elite_kind_floors"] != nb_kinds.get("elite", 0):
        err("强敌层统计 %d != kind=elite 层数 %d" % (stats["elite_kind_floors"], nb_kinds.get("elite", 0)))
    if stats["elite_kind_with_room"] != stats["elite_kind_floors"]:
        err("强敌层含精英房 %d/%d（每个 elite 强敌层必须恰好 1 间精英房）" % (
            stats["elite_kind_with_room"], stats["elite_kind_floors"]))
    if stats["floors_valid"] != MAX_FLOOR:
        err("有效楼层数 %d != %d" % (stats["floors_valid"], MAX_FLOOR))
    if len(stats["room_hist"]) and (min(stats["room_hist"]) < 6 or max(stats["room_hist"]) > 10):
        err("房间数范围超出 6..10")
    eligible = stats["replica_eligible"]
    replica_ratio = stats["replica_floors"] / float(eligible) if eligible else 0.0
    if not (REPLICA_RATIO_MIN <= replica_ratio <= REPLICA_RATIO_MAX):
        err("30 层起非 Boss 层 replica 房比例 %.1f%% 不在 %.0f%%..%.0f%%（目标约 12%%）" % (
            replica_ratio * 100.0, REPLICA_RATIO_MIN * 100.0, REPLICA_RATIO_MAX * 100.0))
    used_kinds = len(stats["kind_appearances"])
    if used_kinds != len(FULL_MONSTER_KINDS):
        err("怪物 kind 仅使用 %d/%d 种" % (used_kinds, len(FULL_MONSTER_KINDS)))

    stats["special_ratio"] = special_ratio
    stats["elite_ratio"] = elite_ratio
    stats["replica_ratio"] = replica_ratio
    return errors, stats


def print_report(path: Path, size_bytes: int, data, stats: dict, errors: list[str]) -> None:
    print("=" * 64)
    print("镜界 200 层迷宫数据校验（%s）" % path.name)
    print("file: %s (%.1f KB)" % (path.as_posix(), size_bytes / 1024.0))
    if isinstance(data, dict):
        print("top-level: version=%r grid_size=%r max_floor=%r themes=%d floors=%d" % (
            data.get("version"), data.get("grid_size"), data.get("max_floor"),
            len(data.get("themes") or []), len(data.get("floors") or []),
        ))
    rh = stats["room_hist"]
    if rh:
        total_rooms = sum(k * v for k, v in rh.items())
        avg_rooms = total_rooms / float(sum(rh.values()))
        print("rooms/floor: min=%d max=%d avg=%.2f  hist=%s" % (
            min(rh), max(rh), avg_rooms, " ".join("%d:%d" % (k, rh[k]) for k in sorted(rh))))
    tt = stats["type_totals"]
    print("room types: " + "  ".join("%s=%d" % (t, tt.get(t, 0)) for t in ROOM_TYPE_ORDER))
    print("boss floors: %d  (shard_guardian=%d, reflection_linzhou=%d)" % (
        stats["boss_floors"], stats["boss_names"].get("shard_guardian", 0),
        stats["boss_names"].get("reflection_linzhou", 0)))
    ex = stats["exit_dists"]
    rd = stats["rift_dists"]
    print("portals: return/next/rift complete=%d/%d  "
          "exit_dist>=2 & deepest=%d/%d (min=%s max=%s)  "
          "rift_dist>=2=%d/%d (min=%s max=%s)" % (
              stats["portals_ok"], MAX_FLOOR,
              stats["exit_deepest_ok"], stats["exit_checked"],
              min(ex) if ex else "-", max(ex) if ex else "-",
              sum(1 for x in rd if x >= 2), stats["rift_checked"],
              min(rd) if rd else "-", max(rd) if rd else "-"))
    loops = stats["loops_hist"]
    print("graph: connected=%d/%d  extra_loops=%s  links orthogonal+symmetric=checked" % (
        stats["connected_ok"], MAX_FLOOR,
        " ".join("%d:%d" % (k, loops[k]) for k in sorted(loops))))
    print("special floors: %d/%d (%.1f%%)  shop=%d  rest=%d" % (
        stats["special_floors"], len(data.get("floors") or []) if isinstance(data, dict) else 0,
        stats["special_ratio"] * 100.0, stats["shop_floors"], stats["rest_floors"]))
    print("elite: non-boss=%d/%d (%.1f%%)  boss=%d  total=%d" % (
        stats["elite_nonboss"], stats["nonboss_floors"], stats["elite_ratio"] * 100.0,
        stats["elite_boss"], stats["elite_nonboss"] + stats["elite_boss"]))
    kt = stats["floor_kind_totals"]
    nk = stats["nonboss_kind_totals"]
    nb_total = stats["nonboss_floors"]
    print("floor kinds: " + "  ".join("%s=%d" % (k, kt.get(k, 0)) for k in FLOOR_KINDS))
    print("  non-boss kinds: " + "  ".join("%s=%d(%.1f%%)" % (
        k, nk.get(k, 0), (nk.get(k, 0) / float(nb_total) * 100.0) if nb_total else 0.0) for k in NON_BOSS_KINDS))
    print("  elite-kind floors: %d  with elite room=%d/%d" % (
        stats["elite_kind_floors"], stats["elite_kind_with_room"], stats["elite_kind_floors"]))
    print("replica rooms: %d/%d floors>=30 non-boss (%.1f%%)  boss=%d" % (
        stats["replica_floors"], stats["replica_eligible"], stats.get("replica_ratio", 0.0) * 100.0,
        stats["replica_boss"]))
    fk = stats["floor_kind_counts"]
    if fk:
        f1 = stats["floor12_kind_counts"]
        print("monster distinct kinds/floor: min=%d max=%d avg=%.2f  floor1-2=%s  floor>=3 min=%s" % (
            min(fk), max(fk), sum(fk) / float(len(fk)),
            f1, min(fk[2:]) if len(fk) > 2 else "-"))
    ka = stats["kind_appearances"]
    kf = stats["kind_floors"]
    print("monster kinds used: %d/%d" % (len(ka), len(FULL_MONSTER_KINDS)))
    print("  appearances: " + "  ".join("%s=%d" % (k, ka.get(k, 0)) for k in sorted(FULL_MONSTER_KINDS)))
    print("  floors-used: " + "  ".join("%s=%d" % (k, kf.get(k, 0)) for k in sorted(FULL_MONSTER_KINDS)))
    cc = stats["combat_count_hist"]
    ec = stats["elite_count_hist"]
    if stats["combat_rooms"]:
        print("combat room monsters: rooms=%d min=%d max=%d avg=%.2f hist=%s" % (
            stats["combat_rooms"], min(cc), max(cc),
            stats["combat_monsters_total"] / float(stats["combat_rooms"]),
            " ".join("%d:%d" % (k, cc[k]) for k in sorted(cc))))
    if stats["elite_rooms"]:
        print("elite room monsters: rooms=%d min=%d max=%d avg=%.2f hist=%s" % (
            stats["elite_rooms"], min(ec), max(ec),
            stats["elite_monsters_total"] / float(stats["elite_rooms"]),
            " ".join("%d:%d" % (k, ec[k]) for k in sorted(ec))))
    print("-" * 64)
    if errors:
        print("FAIL: %d 个问题" % len(errors))
        for e in errors[:30]:
            print("  - " + e)
        if len(errors) > 30:
            print("  ... 其余 %d 条省略" % (len(errors) - 30))
    else:
        print("ALL OK: 200 floors, 10 themes, 40 boss floors — 全部校验通过")


def main() -> int:
    ap = argparse.ArgumentParser(description="校验 data/mirror_floors.json（镜界 200 层迷宫布局数据）")
    ap.add_argument("--path", default=str(DEFAULT_PATH), help="待校验 JSON 路径（默认 data/mirror_floors.json）")
    args = ap.parse_args()
    path = Path(args.path)
    if not path.is_absolute():
        path = ROOT / path
    if not path.exists():
        print("FAIL: 找不到文件 %s" % path)
        return 1
    size_bytes = path.stat().st_size
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except Exception as e:  # noqa: BLE001
        print("FAIL: JSON 解析失败: %s" % e)
        return 1
    errors, stats = validate(data, size_bytes)
    print_report(path, size_bytes, data, stats, errors)
    return 0 if not errors else 1


if __name__ == "__main__":
    sys.exit(main())
