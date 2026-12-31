#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""镜界 200 层迷宫布局数据生成器（纯 Python 标准库）。

用法：
    python tools/gen_mirror_floors.py
    python tools/gen_mirror_floors.py --out data/mirror_floors.json

设计参考元气骑士（Soul Knight）地牢结构：
- 5×5 逻辑格；入口房固定在中心 (2,2)。
- 从入口房随机生长 6–9 个相连房间（先长成一棵树，再随机加 0–2 条额外环路）。
- 房间类型：entrance / combat / elite / treasure / shop / rest / exit / boss / rift，
  以及 v2.4 新增的 replica（复制品教室，纯演出无战斗无奖励）。
- replica：30 层起、非 Boss 层按 12% 概率在树边上额外长出一间叶子房（不占任何类型名额，
  每层最多 1 间；新房深度 <= 原最深，保证 exit 仍是最深；总房间数变为 7–10）。
- 每层有 3 个传送点：return（返回镜门，入口房）、next（下一层镜梯，出口房）、
  rift（镜界裂隙，裂隙房）；return/next/rift 三个 id 始终齐全。
- 每 5 层一个 Boss 层（floor % 5 == 0）；第 200 层 Boss 为 reflection_linzhou，
  其余 Boss 层为 shard_guardian。
- v2.7 楼层类型 kind：boss（Boss 层）/ normal / treasure / horde / elite / rare。
  第 1–4 层固定 normal；第 5 层起非 Boss 层按确定性 FNV 哈希 + 权重
  （normal 60 / treasure 14 / horde 14 / elite 7 / rare 5）分配，只由层号决定。
  elite 强敌层保证有精英房：若布局原本没有精英房，生成阶段把最深的普通战斗房
  升级为精英房（并从合法池生成 2–4 只精英怪，26 层起含高阶招牌怪）；若该布局
  升级后普通战斗房会少于 2 间，则换派生种子重试（确定性）。
- 怪物池随层数解锁；每层每个战斗房至少 2 种怪，全层至少 3 种（第 1–2 层至少 2 种）。

确定性：同一层以 floor 作为随机种子（若极少数布局需要重试，则用
floor * 1000 + attempt 派生种子），重复运行结果完全一致。
"""
from __future__ import annotations

import argparse
import json
import random
import sys
from collections import Counter, deque
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_OUT = ROOT / "data" / "mirror_floors.json"

VERSION = 1
GRID_SIZE = 5
MAX_FLOOR = 200
CENTER = (2, 2)

# 10 个主题，每 20 层一段
THEME_IDS = [
    "mirror_corridor",   # 1–20
    "shadow_nest",       # 21–40
    "glass_garden",      # 41–60
    "echo_abyss",        # 61–80
    "reflection_hall",   # 81–100
    "deep_mirror",       # 101–120
    "cracked_vault",     # 121–140
    "frozen_glass",      # 141–160
    "void_throne",       # 161–180
    "final_glass",       # 181–200
]
THEMES = [
    {
        "id": tid,
        "from": 1 + i * 20,
        "to": (i + 1) * 20,
        "name_key": "dungeon.theme.%s" % tid,
    }
    for i, tid in enumerate(THEME_IDS)
]

BOSS_PERIOD = 5
EXTRA_BOSS_FLOORS = {20, 50, 100, 150, 195, 200}
FINAL_FLOOR = 200
NORMAL_BOSS = "shard_guardian"
FINAL_BOSS = "reflection_linzhou"

# 房间类型（与 schema 完全一致）
ROOM_TYPES = ("entrance", "combat", "elite", "treasure", "shop", "rest", "exit", "boss", "rift", "replica")

# v2.7 楼层类型（kind）：与 scripts/systems/dungeon_floor_kind.gd 的常量保持一致
FLOOR_KINDS = ("normal", "treasure", "horde", "elite", "rare", "boss")
FLOOR_KIND_WEIGHTS = [
    ("normal", 60),
    ("treasure", 14),
    ("horde", 14),
    ("elite", 7),
    ("rare", 5),
]
FLOOR_KIND_FIXED_NORMAL_MAX = 4   # 第 1–4 层固定 normal

# v2.4 复制品教室（replica）：30 层起非 Boss 层约 12% 概率多出一间叶子房
REPLICA_MIN_FLOOR = 30
REPLICA_CHANCE = 0.12

# 怪物 kind 全集
FULL_MONSTER_KINDS = [
    "mirror_shard",
    "mirror_wisp",
    "shadow_hand",
    "watcher_eye",
    "cracked_mask",
    "glass_spider",
    "echo_bat",
    "reflect_mage",
    "shard_knight",
    "mirror_priest",
    "mimic_chest",
    "crystal_golem",
]

# 房间数权重：非 Boss 层 6–9；Boss 层 7–9（要容纳 entrance/exit/rift/treasure/boss/2 combat）
NON_BOSS_ROOM_WEIGHTS = [(6, 10), (7, 25), (8, 35), (9, 30)]
BOSS_ROOM_WEIGHTS = [(7, 10), (8, 40), (9, 50)]

# 额外环路数量权重：0–2 条
LOOP_WEIGHTS = [(0, 25), (1, 45), (2, 30)]

# 特殊房（shop/rest）出现概率（房间数允许时）
SPECIAL_ROLL_CHANCE = 0.78       # 非 Boss 层（N=7/8 时掷骰；N=9 时必出，保证战斗房数 2–4）
BOSS_SPECIAL_ROLL_CHANCE = 0.65  # Boss 层（N=8/9 时掷骰）
# 非 Boss 层精英房：对“可替换一个战斗房”的楼层按 3/7 的固定节拍出现（约 30% 楼层）
ELITE_PATTERN_MOD = 7
ELITE_PATTERN_OK = (0, 1, 2)
BOSS_ELITE_CHANCE = 0.42         # Boss 层可选 0–1 个 elite

DIRS = ((1, 0), (-1, 0), (0, 1), (0, -1))


# ---------------------------------------------------------------------------
# 基础工具
# ---------------------------------------------------------------------------

def is_boss_floor(floor: int) -> bool:
    return (floor % BOSS_PERIOD == 0) or (floor in EXTRA_BOSS_FLOORS)


def theme_for(floor: int) -> dict:
    idx = (floor - 1) // 20
    return THEMES[idx]


def _fnv1a(text: str) -> int:
    """32 位 FNV-1a 哈希（不依赖 Python 内置 hash 的随机化，跨进程/跨平台稳定）。"""
    h = 2166136261
    for ch in text:
        h ^= ord(ch)
        h = (h * 16777619) & 0xFFFFFFFF
    return h


def floor_kind_for(floor: int) -> str:
    """楼层类型只由层号决定：Boss 层 boss；1–4 层 normal；5 层起非 Boss 权重哈希。"""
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


def weighted_choice(rng: random.Random, items: list[tuple]) -> object:
    """按权重选一个元素；items = [(value, weight), ...]，权重需为正数。"""
    total = sum(w for _, w in items)
    r = rng.random() * total
    acc = 0.0
    for value, weight in items:
        acc += weight
        if r < acc:
            return value
    return items[-1][0]


def bfs_dist(adj: list[set[int]], start: int = 0) -> list[int]:
    dist = [-1] * len(adj)
    dist[start] = 0
    dq = deque([start])
    while dq:
        u = dq.popleft()
        for v in adj[u]:
            if dist[v] < 0:
                dist[v] = dist[u] + 1
                dq.append(v)
    return dist


# ---------------------------------------------------------------------------
# 布局（5×5 格 + 树 + 0–2 条环路）
# ---------------------------------------------------------------------------

def free_neighbors(cell: tuple[int, int], occupied: set[tuple[int, int]]) -> list[tuple[int, int]]:
    col, row = cell
    out = []
    for dc, dr in DIRS:
        nc, nr = col + dc, row + dr
        if 0 <= nc < GRID_SIZE and 0 <= nr < GRID_SIZE and (nc, nr) not in occupied:
            out.append((nc, nr))
    return out


def grow_layout(rng: random.Random, n: int):
    """从中心 (2,2) 随机生长 n 个房间（树），再加 0–2 条额外环路。返回 (cells, adj) 或 None。"""
    cells: list[tuple[int, int]] = [CENTER]
    occupied = {CENTER}
    parents = [-1]
    adj: list[set[int]] = [set()]
    active = [0]

    while len(cells) < n:
        # 只保留还有空邻居的可扩展节点
        active = [i for i in active if free_neighbors(cells[i], occupied)]
        if not active:
            return None
        # 偏向最后一个节点，形成向外延伸的主路径
        if rng.random() < 0.66:
            ti = active[-1]
        else:
            ti = rng.choice(active)
        frees = free_neighbors(cells[ti], occupied)
        nxt = None
        # 约一半概率沿原方向继续（走廊感）
        if parents[ti] >= 0 and rng.random() < 0.5:
            pc = cells[parents[ti]]
            cc = cells[ti]
            dc, dr = cc[0] - pc[0], cc[1] - pc[1]
            straight = (cc[0] + dc, cc[1] + dr)
            if straight in frees:
                nxt = straight
        if nxt is None:
            nxt = rng.choice(frees)
        nid = len(cells)
        cells.append(nxt)
        occupied.add(nxt)
        parents.append(ti)
        adj.append({ti})
        adj[ti].add(nid)
        active.append(nid)

    # 额外环路：只在正交相邻但尚未连边的房间对之间添加
    loop_candidates = []
    for i in range(n):
        ci = cells[i]
        for j in range(i + 1, n):
            if j in adj[i]:
                continue
            cj = cells[j]
            if abs(ci[0] - cj[0]) + abs(ci[1] - cj[1]) == 1:
                loop_candidates.append((i, j))
    loop_roll = int(weighted_choice(rng, LOOP_WEIGHTS))
    if loop_roll > 0 and loop_candidates:
        k = min(loop_roll, len(loop_candidates))
        for a, b in rng.sample(loop_candidates, k):
            adj[a].add(b)
            adj[b].add(a)
    return cells, adj


# ---------------------------------------------------------------------------
# 复制品教室（replica）额外叶子房
# ---------------------------------------------------------------------------

def add_replica_leaf(rng: random.Random, cells: list[tuple[int, int]],
                     adj: list[set[int]], dist: list[int]) -> bool:
    """在已有的树边上追加一间叶子房（replica）。

    约束（保证既有硬约束不被破坏）：
    - 只挂在深度 < 最深的节点上 → 新叶子深度 <= 原最深，exit 仍是最深节点之一；
    - 只加一条边 + 一个节点 → 环路数不变（0–2）；
    - 不改动任何已有房间的类型/数量。
    返回 True 表示已追加（cells/adj 原地修改），False 表示没有可用格子（跳过本层 replica）。
    """
    max_d = max(dist) if dist else 0
    if max_d < 2:
        return False
    occupied = set(cells)
    cands = []
    for i, cell in enumerate(cells):
        if dist[i] >= max_d:
            continue
        for nb in free_neighbors(cell, occupied):
            cands.append((i, nb))
    if not cands:
        return False
    host, new_cell = rng.choice(cands)
    new_id = len(cells)
    cells.append(new_cell)
    adj.append({host})
    adj[host].add(new_id)
    return True


# ---------------------------------------------------------------------------
# 房间类型数量规划
# ---------------------------------------------------------------------------

def plan_room_types(floor: int, rng: random.Random, n: int, is_boss: bool, elite_seq: int):
    """返回 (plan, next_elite_seq)。

    plan = {"special": ""|"shop"|"rest", "elite": bool, "combat": int}

    非 Boss 层（4 个固定房：entrance/exit/rift/treasure）：
      - 战斗类房间（combat + elite）共 2–4 个；elite 出现时替换其中一个 combat，
        且普通 combat 仍保证 >= 2。
      - special 在 N=7/8 时按概率 0.78 出现；N=9 时必出（否则战斗类会超过 4）。
    精英节拍：在“可替换战斗房”的非 Boss 层里按 elite_seq % 7 < 3 选约 3/7 ≈ 42.9%，
      乘上可替换楼层比例约 70.5% 后，整体约 30% 的非 Boss 层有 elite。
    """
    if is_boss:
        # 固定 5 个：entrance / exit / rift / treasure / boss
        has_special = (n >= 8) and (rng.random() < BOSS_SPECIAL_ROLL_CHANCE)
        base_fight = n - 5 - (1 if has_special else 0)
        has_elite = (base_fight >= 3) and (rng.random() < BOSS_ELITE_CHANCE)
        combat = base_fight - (1 if has_elite else 0)
        special_type = ""
        if has_special:
            special_type = "shop" if floor % 2 == 1 else "rest"
        return {"special": special_type, "elite": has_elite, "combat": combat}, elite_seq

    has_special = (n == 9) or (n >= 7 and rng.random() < SPECIAL_ROLL_CHANCE)
    base_fight = n - 4 - (1 if has_special else 0)
    next_seq = elite_seq
    has_elite = False
    if base_fight >= 3:
        has_elite = (elite_seq % ELITE_PATTERN_MOD) in ELITE_PATTERN_OK
        next_seq = elite_seq + 1
    combat = base_fight - (1 if has_elite else 0)
    special_type = ""
    if has_special:
        special_type = "shop" if floor % 2 == 1 else "rest"
    return {"special": special_type, "elite": has_elite, "combat": combat}, next_seq


# ---------------------------------------------------------------------------
# 房间角色分配
# ---------------------------------------------------------------------------

def assign_roles(floor: int, rng: random.Random, n: int, dist: list[int],
                 adj: list[set[int]], plan: dict, is_boss: bool):
    """把角色写到长度 n 的列表；返回 list[str] 或 None（布局不满足条件时重试）。"""
    roles = [""] * n
    roles[0] = "entrance"

    max_d = max(dist[1:]) if n > 1 else 0
    deep_nodes = [i for i in range(1, n) if dist[i] >= 2]
    if max_d < 2 or len(deep_nodes) < 2:
        return None

    # 出口：尽量是最深节点（优先叶子）
    deepest = [i for i in range(1, n) if dist[i] == max_d]
    deepest_leaves = [i for i in deepest if len(adj[i]) == 1]
    exit_id = rng.choice(deepest_leaves or deepest)
    roles[exit_id] = "exit"

    # 裂隙：距离入口 >= 2 的另一条支线（优先叶子，尽量不抢出口）
    rest_deep = [i for i in deep_nodes if i != exit_id]
    leaves_deep = [i for i in rest_deep if len(adj[i]) == 1]
    rift_id = rng.choice(leaves_deep or rest_deep)
    roles[rift_id] = "rift"

    free = [i for i in range(1, n) if not roles[i]]

    if is_boss:
        # Boss 房：剩余房间中尽量深（优先叶子）
        b_max = max(dist[i] for i in free)
        b_deep = [i for i in free if dist[i] == b_max]
        b_leaves = [i for i in b_deep if len(adj[i]) == 1]
        boss_id = rng.choice(b_leaves or b_deep)
        roles[boss_id] = "boss"
        free.remove(boss_id)

    # 奖励房：优先叶子
    leaves = [i for i in free if len(adj[i]) == 1]
    treasure_id = rng.choice(leaves or free)
    roles[treasure_id] = "treasure"
    free.remove(treasure_id)

    # 特殊房（shop/rest）：优先非叶子
    if plan["special"]:
        nonleaf = [i for i in free if len(adj[i]) >= 2]
        special_id = rng.choice(nonleaf or free)
        roles[special_id] = plan["special"]
        free.remove(special_id)

    # 精英房
    if plan["elite"]:
        elite_id = rng.choice(free)
        roles[elite_id] = "elite"
        free.remove(elite_id)

    # 其余全部为普通战斗房
    for i in free:
        roles[i] = "combat"

    counts = Counter(roles)
    if counts.get("combat", 0) != plan["combat"]:
        return None
    if counts.get("elite", 0) != (1 if plan["elite"] else 0):
        return None
    if plan["special"] and counts.get(plan["special"], 0) != 1:
        return None
    return roles


# ---------------------------------------------------------------------------
# 怪物池 / 怪物生成
# ---------------------------------------------------------------------------

def monster_weights(floor: int) -> list[tuple[str, float]]:
    """按层数返回 [(kind, weight), ...]，严格对应设计文档的解锁表。"""
    if floor <= 5:
        return [
            ("mirror_shard", 10), ("mirror_wisp", 8), ("shadow_hand", 8),
            ("watcher_eye", 5), ("cracked_mask", 5),
        ]
    if floor <= 10:
        return [
            ("mirror_shard", 10), ("mirror_wisp", 8), ("shadow_hand", 8),
            ("watcher_eye", 5), ("cracked_mask", 5), ("glass_spider", 6),
        ]
    if floor <= 25:
        return [
            ("mirror_shard", 10), ("mirror_wisp", 8), ("shadow_hand", 8),
            ("watcher_eye", 5), ("cracked_mask", 5), ("glass_spider", 6),
            ("echo_bat", 6), ("mimic_chest", 3),
        ]
    if floor <= 50:
        return [
            ("mirror_shard", 9), ("mirror_wisp", 8), ("shadow_hand", 8),
            ("watcher_eye", 5), ("cracked_mask", 5), ("glass_spider", 6),
            ("echo_bat", 6), ("mimic_chest", 3),
            ("reflect_mage", 4), ("shard_knight", 3),
        ]
    if floor <= 100:
        return [
            ("mirror_shard", 8), ("mirror_wisp", 7), ("shadow_hand", 8),
            ("watcher_eye", 5), ("cracked_mask", 5), ("glass_spider", 6),
            ("echo_bat", 6), ("mimic_chest", 3),
            ("reflect_mage", 4), ("shard_knight", 3),
            ("mirror_priest", 3), ("crystal_golem", 2),  # 晶石魔像低权重
        ]
    # 101–150 与 151–200：全池，crystal_golem / shard_knight 权重提高
    return [
        ("mirror_shard", 6), ("mirror_wisp", 6), ("shadow_hand", 6),
        ("watcher_eye", 4), ("cracked_mask", 4), ("glass_spider", 5),
        ("echo_bat", 5), ("mimic_chest", 3),
        ("reflect_mage", 5), ("shard_knight", 6),
        ("mirror_priest", 4), ("crystal_golem", 5),
    ]


def elite_signature_pool(floor: int, weights: list[tuple[str, float]]) -> list[tuple[str, float]]:
    """精英房的“招牌怪”：优先高阶怪（shard_knight / crystal_golem / reflect_mage 等）。"""
    available = {k for k, _ in weights}
    if floor >= 26:
        priorities = [("crystal_golem", 3), ("shard_knight", 3), ("reflect_mage", 3)]
    elif floor >= 11:
        priorities = [("echo_bat", 3), ("glass_spider", 3), ("cracked_mask", 3), ("watcher_eye", 2)]
    elif floor >= 6:
        priorities = [("glass_spider", 3), ("cracked_mask", 3), ("watcher_eye", 3), ("shadow_hand", 2)]
    else:
        priorities = [("cracked_mask", 3), ("watcher_eye", 3), ("shadow_hand", 2), ("mirror_wisp", 2)]
    picks = [(k, w) for k, w in priorities if k in available]
    return picks or list(weights)


def combat_count_range(floor: int, is_boss: bool) -> tuple[int, int]:
    """普通战斗房怪物数量范围；Boss 层怪物数量略减（封顶 5）。"""
    if floor < 26:
        lo, hi = 2, 3
    elif floor < 101:
        lo, hi = 3, 4
    else:
        lo, hi = 3, 5
    if is_boss:
        hi = max(lo, hi - 1)
    return lo, hi


def roll_combat_monsters(rng: random.Random, count: int,
                         weights: list[tuple[str, float]]) -> list[str]:
    """抽 count 只怪：前两只必不同，之后按已出现次数降权以鼓励多样性。"""
    res: list[str] = []
    for i in range(count):
        pool = list(weights)
        if i == 1:
            pool = [(k, w) for k, w in pool if k != res[0]]
        if res:
            counts = Counter(res)
            pool = [(k, w / (1.0 + 0.8 * counts.get(k, 0))) for k, w in pool]
        res.append(weighted_choice(rng, pool))
    rng.shuffle(res)
    return res


def roll_elite_monsters(rng: random.Random, count: int, weights: list[tuple[str, float]],
                        signature: str) -> list[str]:
    """精英房 2–4 只：至少含 1 只招牌高阶怪，且至少有 2 种不同 kind。"""
    res = [signature]
    others = [(k, w) for k, w in weights if k != signature]
    res.append(weighted_choice(rng, others))
    while len(res) < count:
        counts = Counter(res)
        adj = [(k, w / (1.0 + 0.8 * counts.get(k, 0))) for k, w in weights]
        res.append(weighted_choice(rng, adj))
    rng.shuffle(res)
    return res


def ensure_floor_diversity(monsters_by_id: dict[int, list[str]], fighting_ids: list[int],
                           weights: list[tuple[str, float]], min_kinds: int) -> None:
    """保证全层战斗/精英房合计至少 min_kinds 种怪（必要时把重复怪替换成未出现过的池内怪）。"""
    kinds = [k for k, _ in weights]
    while True:
        union: set[str] = set()
        counts: Counter = Counter()
        for rid in fighting_ids:
            for k in monsters_by_id[rid]:
                union.add(k)
                counts[k] += 1
        if len(union) >= min_kinds:
            return
        missing = [k for k in kinds if k not in union]
        if not missing:
            return
        changed = False
        for new_kind in missing:
            for rid in fighting_ids:
                lst = monsters_by_id[rid]
                before_set = set(lst)
                for idx, old in enumerate(lst):
                    after = lst[:idx] + [new_kind] + lst[idx + 1:]
                    after_set = set(after)
                    if len(after_set) < 2:
                        continue
                    if len(after_set) < len(before_set):
                        continue
                    new_union = set(union)
                    if counts[old] == 1:
                        new_union.discard(old)
                    new_union.add(new_kind)
                    if len(new_union) > len(union):
                        monsters_by_id[rid] = after
                        changed = True
                        break
                if changed:
                    break
            if changed:
                break
        if not changed:
            return


def build_monsters(floor: int, rng: random.Random, roles: list[str],
                   weights: list[tuple[str, float]], is_boss: bool) -> dict[int, list[str]]:
    monsters_by_id: dict[int, list[str]] = {}
    sig_pool = elite_signature_pool(floor, weights)
    lo, hi = combat_count_range(floor, is_boss)
    for i, role in enumerate(roles):
        if role == "combat":
            cnt = rng.randint(lo, hi)
            monsters_by_id[i] = roll_combat_monsters(rng, cnt, weights)
        elif role == "elite":
            cnt = rng.randint(2, 4)
            signature = weighted_choice(rng, sig_pool)
            monsters_by_id[i] = roll_elite_monsters(rng, cnt, weights, signature)
        else:
            monsters_by_id[i] = []
    fighting_ids = [i for i, role in enumerate(roles) if role in ("combat", "elite")]
    ensure_floor_diversity(monsters_by_id, fighting_ids, weights, 2 if floor <= 2 else 3)
    return monsters_by_id


# ---------------------------------------------------------------------------
# 组装与单层生成
# ---------------------------------------------------------------------------

def basic_floor_ok(floor: int, is_boss: bool, cells, adj, roles, monsters_by_id,
                   weights, kind: str = "") -> bool:
    n = len(roles)
    if n != len(cells):
        return False
    # 角色数量
    counts = Counter(roles)
    if counts.get("entrance", 0) != 1 or counts.get("exit", 0) != 1 or counts.get("rift", 0) != 1:
        return False
    if counts.get("treasure", 0) != 1 or counts.get("elite", 0) > 1:
        return False
    # v2.7 强敌层必须恰好有 1 间精英房（生成阶段无精英时升级最深战斗房）
    if kind == "elite" and counts.get("elite", 0) != 1:
        return False
    if counts.get("shop", 0) + counts.get("rest", 0) > 1:
        return False
    # replica（v2.4）：每层最多 1 间，只允许出现在 30 层起的非 Boss 层
    if counts.get("replica", 0) > 1:
        return False
    if counts.get("replica", 0) and (is_boss or floor < REPLICA_MIN_FLOOR):
        return False
    if is_boss:
        if counts.get("boss", 0) != 1 or counts.get("combat", 0) < 2:
            return False
    else:
        if counts.get("boss", 0) != 0 or not (2 <= counts.get("combat", 0) <= 4):
            return False
        if counts.get("combat", 0) + counts.get("elite", 0) < 2:
            return False
    # 入口在中心
    e_idx = roles.index("entrance")
    if cells[e_idx] != CENTER:
        return False
    # 连通 + 出口/裂隙距离 >= 2
    dist = bfs_dist(adj, e_idx)
    if any(d < 0 for d in dist):
        return False
    exit_idx = roles.index("exit")
    rift_idx = roles.index("rift")
    max_d = max(dist)
    if dist[exit_idx] < 2 or dist[exit_idx] != max_d:
        return False
    if dist[rift_idx] < 2:
        return False
    # 环路数 0–2
    edges = sum(len(a) for a in adj) // 2
    loops = edges - (n - 1)
    if not (0 <= loops <= 2):
        return False
    # 怪物池约束与多样性
    weights_kinds = {k for k, _ in weights}
    lo, hi = combat_count_range(floor, is_boss)
    union: set[str] = set()
    for i, role in enumerate(roles):
        ms = monsters_by_id.get(i, [])
        if role == "combat":
            if not (lo <= len(ms) <= min(hi, 5)):
                return False
            if len(set(ms)) < 2:
                return False
        elif role == "elite":
            if not (2 <= len(ms) <= 4) or len(set(ms)) < 2:
                return False
            if floor >= 26 and not any(k in ("reflect_mage", "shard_knight", "crystal_golem") for k in ms):
                return False
        elif ms:
            return False
        for k in ms:
            if k not in weights_kinds:
                return False
            union.add(k)
    required = 2 if floor <= 2 else 3
    if len(union) < required:
        return False
    return True


def make_room(rid: str, role: str, cell: tuple[int, int], links: list[str],
              monsters: list[str]) -> dict:
    # 注意：replica（v2.4）故意保持 portal/event 为空——靠 "type": "replica" 区分。
    # 不要把 event 写成 "replica"：main.gd 的通用 event 分支（shop/rest）会把非空 event 当镜泉处理。
    return {
        "id": rid,
        "type": role,
        "col": cell[0],
        "row": cell[1],
        "links": links,
        "monsters": monsters,
        "elite": role == "elite",
        "chest": role == "treasure",
        "portal": {"entrance": "return", "exit": "next", "rift": "rift"}.get(role, ""),
        "event": {"shop": "shop", "rest": "rest"}.get(role, ""),
    }


def assemble_floor(floor: int, kind: str, is_boss: bool, cells, adj, roles, monsters_by_id) -> dict:
    n = len(roles)
    rooms = []
    for i in range(n):
        links = ["r%d" % j for j in sorted(adj[i])]
        rooms.append(make_room("r%d" % i, roles[i], cells[i], links, monsters_by_id.get(i, [])))
    id_by_role = {roles[i]: "r%d" % i for i in range(n) if roles[i] in ("entrance", "exit", "rift")}
    portals = {
        "return": id_by_role["entrance"],
        "next": id_by_role["exit"],
        "rift": id_by_role["rift"],
    }
    boss_name = ""
    if is_boss:
        boss_name = FINAL_BOSS if floor == FINAL_FLOOR else NORMAL_BOSS
    return {
        "floor": floor,
        "theme": theme_for(floor)["id"],
        "kind": kind,
        "is_boss": is_boss,
        "boss": boss_name,
        "rooms": rooms,
        "portals": portals,
    }


def upgrade_deepest_combat_to_elite(roles: list[str], dist: list[int]) -> bool:
    """v2.7 强敌层兜底：把最深的普通战斗房升级为 elite。

    约束：升级后普通战斗房仍需 >= 2 间（check_mirror_floors 的 2..4 规则），
    所以只有原普通战斗房 >= 3 间时才允许升级，否则返回 False 让调用方换种子重试。
    深度相同按房间下标（id 顺序）取最小，保证确定性。
    """
    combat_ids = [i for i, role in enumerate(roles) if role == "combat"]
    if len(combat_ids) < 3:
        return False
    deepest = max(combat_ids, key=lambda i: (dist[i], -i))
    roles[deepest] = "elite"
    return True


def generate_floor(floor: int, elite_seq: int):
    """生成单层，返回 (floor_obj, next_elite_seq)。最多重试 200 次（确定性派生种子）。"""
    is_boss = is_boss_floor(floor)
    kind = floor_kind_for(floor)
    for attempt in range(200):
        seed = floor if attempt == 0 else floor * 1000 + attempt
        rng = random.Random(seed)
        n = int(weighted_choice(rng, BOSS_ROOM_WEIGHTS if is_boss else NON_BOSS_ROOM_WEIGHTS))
        layout = grow_layout(rng, n)
        if layout is None:
            continue
        cells, adj = layout
        dist = bfs_dist(adj, 0)
        if any(d < 0 for d in dist):
            continue
        plan, next_seq = plan_room_types(floor, rng, n, is_boss, elite_seq)
        roles = assign_roles(floor, rng, n, dist, adj, plan, is_boss)
        if roles is None:
            continue
        # v2.7 强敌层：没有精英房时升级最深的普通战斗房；战斗房不够（升级后会 <2）则重试
        if kind == "elite" and "elite" not in roles:
            if not upgrade_deepest_combat_to_elite(roles, dist):
                continue
        # v2.4 复制品教室：30 层起非 Boss 层约 12% 概率多长一间叶子房（不占任何类型名额）
        if (not is_boss) and floor >= REPLICA_MIN_FLOOR and rng.random() < REPLICA_CHANCE:
            if add_replica_leaf(rng, cells, adj, dist):
                roles.append("replica")
        weights = monster_weights(floor)
        monsters_by_id = build_monsters(floor, rng, roles, weights, is_boss)
        if not basic_floor_ok(floor, is_boss, cells, adj, roles, monsters_by_id, weights, kind):
            continue
        return assemble_floor(floor, kind, is_boss, cells, adj, roles, monsters_by_id), next_seq
    raise RuntimeError("floor %d: failed to generate a valid layout after 200 attempts" % floor)


def generate_all() -> dict:
    floors = []
    elite_seq = 0
    for floor in range(1, MAX_FLOOR + 1):
        fl, elite_seq = generate_floor(floor, elite_seq)
        floors.append(fl)
    return {
        "version": VERSION,
        "grid_size": GRID_SIZE,
        "max_floor": MAX_FLOOR,
        "themes": THEMES,
        "floors": floors,
    }


# ---------------------------------------------------------------------------
# JSON 输出（紧凑、可读、标准 JSON：每个房间一行）
# ---------------------------------------------------------------------------

def dumps_payload(payload: dict) -> str:
    j = lambda o: json.dumps(o, ensure_ascii=False, separators=(",", ":"))
    out: list[str] = []
    out.append("{")
    out.append(' "version": %d,' % payload["version"])
    out.append(' "grid_size": %d,' % payload["grid_size"])
    out.append(' "max_floor": %d,' % payload["max_floor"])
    out.append(' "themes": [')
    themes = payload["themes"]
    for i, t in enumerate(themes):
        out.append("  %s%s" % (j(t), "," if i < len(themes) - 1 else ""))
    out.append(" ],")
    out.append(' "floors": [')
    floors = payload["floors"]
    for fi, fl in enumerate(floors):
        out.append("  {")
        out.append('   "floor": %d,' % fl["floor"])
        out.append('   "theme": %s,' % j(fl["theme"]))
        out.append('   "kind": %s,' % j(fl["kind"]))
        out.append('   "is_boss": %s,' % j(fl["is_boss"]))
        out.append('   "boss": %s,' % j(fl["boss"]))
        out.append('   "rooms": [')
        rooms = fl["rooms"]
        for ri, room in enumerate(rooms):
            out.append("    %s%s" % (j(room), "," if ri < len(rooms) - 1 else ""))
        out.append("   ],")
        out.append('   "portals": %s' % j(fl["portals"]))
        out.append("  }%s" % ("," if fi < len(floors) - 1 else ""))
    out.append(" ]")
    out.append("}")
    return "\n".join(out) + "\n"


def main() -> int:
    ap = argparse.ArgumentParser(description="生成镜界 200 层迷宫布局数据 data/mirror_floors.json")
    ap.add_argument("--out", default=str(DEFAULT_OUT), help="输出路径（默认 data/mirror_floors.json）")
    args = ap.parse_args()
    out_path = Path(args.out)
    if not out_path.is_absolute():
        out_path = ROOT / out_path
    payload = generate_all()
    text = dumps_payload(payload)
    # 自检：标准 json 可解析且与内存对象一致
    parsed = json.loads(text)
    if parsed != payload:
        print("ERROR: JSON roundtrip mismatch", file=sys.stderr)
        return 1
    out_path.parent.mkdir(parents=True, exist_ok=True)
    with open(out_path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    size_kb = len(text.encode("utf-8")) / 1024.0
    n_rooms = sum(len(fl["rooms"]) for fl in payload["floors"])
    kind_counts = Counter(fl["kind"] for fl in payload["floors"])
    print("generated: %s" % out_path)
    print("floors=%d rooms=%d themes=%d size=%.1fKB" % (len(payload["floors"]), n_rooms, len(payload["themes"]), size_kb))
    print("floor kinds: " + " ".join("%s=%d" % (k, kind_counts.get(k, 0)) for k in FLOOR_KINDS))
    return 0


if __name__ == "__main__":
    sys.exit(main())
