#!/usr/bin/env python3
"""《破裂的世界》校验闭环 validate.py

用法： python tools/validate.py [--skip-import] [--skip-check] [--skip-smoke]
输出： PASS 或 FAIL + 失败项明细（文件:原因），退出码 0/1。
"""
from __future__ import annotations

import json
import os
import re
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GODOT = os.environ.get("GODOT_BIN", r"D:/Godot/4.7.2-stable/Godot_v4.7.2-stable_win64_console.exe")
SKIP_DIRS = {".godot", "tools", "addons", "build", "docs", "generated-images", ".workbuddy-ai", ".git"}

ERR_PATTERNS = re.compile(r"SCRIPT ERROR|Parse Error|Failed to load script|Compile Error|Failed to load resource")
# --check-only --script 独立模式下不注册 autoload，会误报这两个标识符；真实运行由冒烟/流程测试覆盖
CHECK_ONLY_IGNORE = re.compile(r"Identifier not found: (AudioManager|GameState)\b")
SMOKE_ERR_PATTERNS = re.compile(r"SCRIPT ERROR|Parse Error|Failed to load script|Failed to load resource|ERROR:")


def run(cmd: list[str], timeout: int = 240) -> tuple[int, str]:
    try:
        p = subprocess.run(cmd, cwd=str(ROOT), capture_output=True, timeout=timeout)
        out = (p.stdout or b"") + (p.stderr or b"")
        return p.returncode, out.decode("utf-8", errors="replace")
    except subprocess.TimeoutExpired as e:
        out = (e.stdout or b"") + (e.stderr or b"")
        return 124, out.decode("utf-8", errors="replace") + f"\n[TIMEOUT after {timeout}s]"


def step_import(errors: list[str]) -> None:
    print("[1/5] 资源导入 --headless --import ...")
    rc, out = run([GODOT, "--headless", "--path", str(ROOT), "--import"])
    bad = [ln for ln in out.splitlines() if ERR_PATTERNS.search(ln)]
    if rc != 0:
        errors.append(f"import: 退出码 {rc}")
    for ln in bad[:10]:
        errors.append(f"import: {ln.strip()}")
    print("      -> " + ("OK" if not bad and rc == 0 else f"{len(bad)} 个问题"))


def step_scripts(errors: list[str]) -> None:
    print("[2/5] GDScript 语法检查 --check-only --script ...")
    files = []
    for p in sorted(ROOT.rglob("*.gd")):
        if any(part in SKIP_DIRS for part in p.parts):
            continue
        files.append(p)
    fails = 0
    for p in files:
        rel = p.relative_to(ROOT).as_posix()
        rc, out = run([GODOT, "--headless", "--path", str(ROOT), "--check-only", "--script", "res://" + rel], timeout=60)
        raw = [ln.strip() for ln in out.splitlines() if ERR_PATTERNS.search(ln)]
        autoload_artifact = [h for h in raw if CHECK_ONLY_IGNORE.search(h)]
        hits = [h for h in raw if not CHECK_ONLY_IGNORE.search(h)]
        if autoload_artifact:
            # --check-only 下 autoload 不可用会导致连锁 "Compilation failed"，过滤之（真实运行由冒烟/流程测试覆盖）
            hits = [h for h in hits if not (h.startswith("ERROR: Failed to load script") and "Compilation failed" in h)]
        if (hits or rc not in (0,)) and not (autoload_artifact and not hits):
            fails += 1
            msg = hits[0] if hits else f"退出码 {rc}"
            errors.append(f"script {rel}: {msg}")
    print(f"      -> 检查 {len(files)} 个脚本，失败 {fails} 个")


def step_smoke(errors: list[str]) -> None:
    print("[3/5] 主场景冒烟 --headless --quit-after 60 ...")
    rc, out = run([GODOT, "--headless", "--path", str(ROOT), "--quit-after", "60"])
    hits = [ln.strip() for ln in out.splitlines() if SMOKE_ERR_PATTERNS.search(ln)]
    # 过滤已知无害输出
    hits = [h for h in hits if "ALSA" not in h and "XDG" not in h]
    if rc != 0:
        errors.append(f"smoke: 退出码 {rc}")
    for h in hits[:10]:
        errors.append(f"smoke: {h}")
    ok = not hits and rc == 0
    print("      -> " + ("OK" if ok else f"{len(hits)} 个问题"))


def load_json(p: Path, errors: list[str]):
    try:
        return json.loads(p.read_text(encoding="utf-8"))
    except Exception as e:  # noqa: BLE001
        errors.append(f"data {p.relative_to(ROOT).as_posix()}: JSON 解析失败: {e}")
        return None


def step_data(errors: list[str]) -> None:
    print("[4/5] 数据校验 data/**/*.json ...")
    data_dir = ROOT / "data"
    if not data_dir.exists():
        print("      -> 无 data 目录，跳过")
        return
    files = sorted(data_dir.rglob("*.json"))
    parsed = {}
    for p in files:
        parsed[p] = load_json(p, errors)
    # 收集角色 id（含怪物，怪物也可以有台词）
    chars = {}
    cp = ROOT / "data" / "characters.json"
    if cp in parsed and isinstance(parsed[cp], dict):
        for c in parsed[cp].get("characters", []):
            if isinstance(c, dict) and "id" in c:
                chars[c["id"]] = c
    mp = ROOT / "data" / "monsters.json"
    if mp in parsed and isinstance(parsed[mp], dict):
        for m in parsed[mp].get("monsters", []):
            if isinstance(m, dict) and "id" in m:
                chars[m["id"]] = m
    # 模型文件引用检查
    for cid, c in chars.items():
        model = c.get("model")
        if model and isinstance(model, str) and model.startswith("res://"):
            if not (ROOT / model.replace("res://", "")).exists():
                errors.append(f"data: 角色 {cid} 的 model 不存在: {model}")
    # 对话说话人引用检查（兼容顶层 lines 与 scenes[].lines）
    for p, obj in parsed.items():
        if obj is None or "dialogues" not in p.as_posix() or not isinstance(obj, dict):
            continue
        line_sets: list[tuple[str, list]] = []
        if isinstance(obj.get("lines"), list):
            line_sets.append(("lines", obj["lines"]))
        if isinstance(obj.get("scenes"), list):
            for sc in obj["scenes"]:
                if isinstance(sc, dict) and isinstance(sc.get("lines"), list):
                    line_sets.append((str(sc.get("id", "?")), sc["lines"]))
        for label, lines in line_sets:
            for i, ln in enumerate(lines):
                if not isinstance(ln, dict):
                    errors.append(f"data {p.relative_to(ROOT).as_posix()} [{label}]: 第 {i+1} 行不是对象")
                    continue
                if "choice" in ln:
                    ch = ln.get("choice")
                    if not isinstance(ch, list) or len(ch) == 0:
                        errors.append(f"data {p.relative_to(ROOT).as_posix()} [{label}]: 第 {i+1} 行 choice 为空")
                    continue
                sp = ln.get("speaker")
                if sp and sp not in ("narration", "player", "???") and chars and sp not in chars:
                    errors.append(f"data {p.relative_to(ROOT).as_posix()} [{label}] 第 {i+1} 行 speaker '{sp}' 不在 characters.json")
    print(f"      -> 检查 {len(files)} 个 JSON，角色 {len(chars)} 个")


def dir_size(path: Path) -> int:
    if not path.exists():
        return 0
    return sum(f.stat().st_size for f in path.rglob("*") if f.is_file())


def step_size(errors: list[str]) -> None:
    print("[5/5] 包体统计 assets/ + build/ ...")
    a = dir_size(ROOT / "assets")
    b = dir_size(ROOT / "build")
    total = a + b
    limit = 1024 ** 3
    print(f"      -> assets={a/1024/1024:.1f}MB  build={b/1024/1024:.1f}MB  合计={total/1024/1024:.1f}MB（硬上限 1024MB）")
    if total > limit:
        errors.append(f"size: 合计 {total/1024/1024:.1f}MB 超过 1GB 硬上限")


def main() -> int:
    t0 = time.time()
    args = set(sys.argv[1:])
    errors: list[str] = []
    if not Path(GODOT).exists():
        print(f"FAIL: 找不到 Godot 可执行文件: {GODOT}")
        return 1
    if "--skip-import" not in args:
        step_import(errors)
    if "--skip-check" not in args:
        step_scripts(errors)
    if "--skip-smoke" not in args:
        step_smoke(errors)
    step_data(errors)
    step_size(errors)
    print("-" * 60)
    if errors:
        print(f"FAIL ({len(errors)} 个问题, {time.time()-t0:.1f}s)")
        for e in errors:
            print("  - " + e)
        return 1
    print(f"PASS ({time.time()-t0:.1f}s)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
