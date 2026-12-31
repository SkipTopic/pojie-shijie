#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""《破裂的世界》制作流水线（单一入口）

用法（任意 Python 3.10+，例如 zcode-python.exe tools/pipeline.py ...）：
  fast                  L0：仓库卫生 + JSON/i18n + 剧情数据检查（不开 Godot，秒级）
  check / validate      L1（默认）：fast + validate.py 全量（导入/语法/冒烟/数据/i18n/包体）
  story <target>        L2：定向剧情回归（vol1..vol5 / bad / dad_only / mom_only / all / 日期）
  ui <name>             L2：定向 UI 自测（titleflow / hubflow / zoneflow / dailyflow / daily3dflow）
  flow                  L2：序章→第一天→第一章→3/2 自动回归（--flow）
  full                  L3：作者全量回归（check + 4 个 UI 自测 + 全部剧情分支 + flow）
  apk [path]            L4：校验 APK（包名/架构/aapt2/apksigner/zipalign/SHA-256）
  status [--no-write]   生成进度看板 docs/reports/pipeline_status.md
  list                  列出命令与阶段

约定：
- 本脚本只串流程，不替代已有工具（tools/validate.py、tools/check_story_data.py、Godot 回归参数）。
- 不修改任何项目数据；status 是唯一会写文件的命令（写 docs/reports/pipeline_status.md）。
- 退出码：0 全部通过；1 有阶段失败；2 用法/环境错误。
"""
from __future__ import annotations

import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GODOT = os.environ.get("GODOT_BIN", r"D:/Godot/4.7.2-stable/Godot_v4.7.2-stable_win64_console.exe")
BUILD_TOOLS = Path(os.environ.get("ANDROID_BUILD_TOOLS", r"D:/Android/sdk/build-tools/35.0.0"))
JAVA_HOME = os.environ.get("JAVA_HOME", r"D:/Android/jdk17")
APK_PACKAGE = "com.pojieshijie.mobile"

UI_TESTS = ["titleflow", "hubflow", "zoneflow", "dailyflow", "daily3dflow", "ridetest", "floortest", "skilltest", "v20test", "climbtest", "questtest", "v26test", "v27test", "v28test", "v29test"]
UI_PASS = {
    "titleflow": r"TITLE_TEST titleflow OK",
    "hubflow": r"UI_TEST hubflow OK",
    "zoneflow": r"ZONE_TEST zoneflow OK",
    "dailyflow": r"UI_TEST dailyflow OK",
    "daily3dflow": r"UI_TEST daily3dflow OK",
    "ridetest": r"UI_TEST ridetest OK",
    "floortest": r"UI_TEST floortest OK",
    "weapontest": r"UI_TEST weapontest OK",
    "skilltest": r"UI_TEST skilltest OK",
    "v20test": r"UI_TEST v20test OK",
    "climbtest": r"UI_TEST climbtest OK",
    "questtest": r"UI_TEST questtest OK",
    "v26test": r"UI_TEST v26test OK",
    "v27test": r"UI_TEST v27test OK",
    "v28test": r"UI_TEST v28test OK",
    "v29test": r"UI_TEST v29test OK",
}
STORY_TARGETS = ["vol1", "vol2", "vol3", "vol4", "vol5", "bad", "dad_only", "mom_only", "all"]
SKIP_DIRS = {".git", ".godot", "build", "tools/_downloads", "可能对你有帮助的资料", "参考别人的游戏", "generated-images", "assets"}
BIG_FILE_ALLOWED = {"build", "tools", "可能对你有帮助的资料", "参考别人的游戏", "generated-images", "assets", ".godot", ".git"}
SECRET_RE = re.compile(r"sk-api-[A-Za-z0-9_\-]{20,}")
REQUIRED_IGNORES = ["build/", ".godot/", "tools/_downloads/", "可能对你有帮助的资料/", "参考别人的游戏/"]


class Stage:
    def __init__(self, name: str, ok: bool, secs: float, summary: str, details: str = ""):
        self.name = name
        self.ok = ok
        self.secs = secs
        self.summary = summary
        self.details = details


def decode(raw: bytes) -> str:
    try:
        return raw.decode("utf-8")
    except UnicodeDecodeError:
        return raw.decode("gbk", errors="replace")


def run(cmd: list[str], timeout: int = 600, env_extra: dict | None = None) -> tuple[int, str, float]:
    env = os.environ.copy()
    env.setdefault("PYTHONUTF8", "1")
    env.setdefault("PYTHONIOENCODING", "utf-8")
    if env_extra:
        env.update(env_extra)
    t0 = time.time()
    try:
        p = subprocess.run([str(c) for c in cmd], cwd=str(ROOT), capture_output=True, timeout=timeout, env=env)
        return p.returncode, decode((p.stdout or b"") + (p.stderr or b"")), time.time() - t0
    except FileNotFoundError as e:
        return 127, f"[命令不存在] {e}", time.time() - t0
    except subprocess.TimeoutExpired as e:
        out = decode((e.stdout or b"") + (e.stderr or b"")) if (e.stdout or e.stderr) else ""
        return 124, out + f"\n[TIMEOUT after {timeout}s]", time.time() - t0


def tail(text: str, n: int = 18) -> str:
    lines = [ln.rstrip() for ln in text.splitlines() if ln.strip()]
    return "\n".join(lines[-n:])


def find_git() -> str | None:
    cand = [os.environ.get("GIT_BIN"), shutil.which("git")]
    home = Path.home()
    cand += sorted(home.glob(".workbuddy-ai/binaries/PortableGit/versions/*/cmd/git.exe"), reverse=True)
    cand += [r"C:/Program Files/Git/cmd/git.exe"]
    for c in cand:
        if c and Path(c).exists():
            return str(c)
    return None


def git_info() -> dict:
    git = find_git()
    info = {"git": git, "head": "", "dirty": 0, "status": ""}
    if not git:
        return info
    rc, out, _ = run([git, "rev-parse", "--short", "HEAD"], timeout=20)
    if rc == 0:
        info["head"] = out.strip().splitlines()[-1] if out.strip() else ""
    rc, out, _ = run([git, "status", "--porcelain"], timeout=30)
    if rc == 0:
        info["status"] = out
        info["dirty"] = len([ln for ln in out.splitlines() if ln.strip()])
    return info


def load_json(p: Path):
    return json.loads(p.read_text(encoding="utf-8"))


# ------------------------------------------------------------------ L0 stages

def stage_hygiene() -> Stage:
    t0 = time.time()
    errors: list[str] = []
    warns: list[str] = []
    # 1) 必要文件与单一事实来源
    for rel in ["project.godot", "AGENTS.md", "交接文档.md", "docs/design/游戏完整流程.md",
                "docs/design/story_flow_schema.md", "tools/validate.py", "tools/check_story_data.py"]:
        if not (ROOT / rel).exists():
            errors.append(f"缺少 {rel}")
    # 2) .gitignore 必须挡住大参考文件
    gi = (ROOT / ".gitignore").read_text(encoding="utf-8") if (ROOT / ".gitignore").exists() else ""
    for entry in REQUIRED_IGNORES:
        if entry not in gi.splitlines():
            errors.append(f".gitignore 缺少 {entry}")
    # 3) 禁止把密钥写进仓库文本
    exts = {".gd", ".py", ".json", ".md", ".txt", ".cfg", ".tscn", ".tres", ".sh", ".ps1", ".cmd"}
    for p in ROOT.rglob("*"):
        if not p.is_file() or p.suffix.lower() not in exts:
            continue
        rel = p.relative_to(ROOT).as_posix()
        if any(rel.startswith(x + "/") or f"/{x}/" in f"/{rel}" for x in ["tools/_downloads", "可能对你有帮助的资料", "参考别人的游戏", "build", ".godot", ".git"]):
            continue
        try:
            txt = p.read_text(encoding="utf-8", errors="ignore")
        except OSError:
            continue
        if SECRET_RE.search(txt):
            errors.append(f"疑似 API Key 明文: {rel}")
    # 4) 地图：MAP_SCENES、flow、scenes/maps 三者一致
    main_gd = (ROOT / "scripts/boot/main.gd").read_text(encoding="utf-8")
    m = re.search(r"const MAP_SCENES := \{(.*?)\n\}", main_gd, re.S)
    map_scenes = set(re.findall(r'"(\w+)":\s*"res://scenes/maps/(\w+)\.tscn"', m.group(1))) if m else set()
    declared = {a for a, b in map_scenes}
    for a, b in map_scenes:
        if a != b:
            errors.append(f"MAP_SCENES 键值不一致: {a} -> {b}")
    scene_files = {p.stem for p in (ROOT / "scenes/maps").glob("*.tscn")}
    if declared - scene_files:
        errors.append("MAP_SCENES 引用了不存在的场景: " + ", ".join(sorted(declared - scene_files)))
    if scene_files - declared:
        warns.append("scenes/maps 有未登记场景: " + ", ".join(sorted(scene_files - declared)))
    flow_maps = set()
    for f in sorted((ROOT / "data/story").glob("flow_vol*.json")):
        try:
            d = load_json(f)
        except Exception as e:  # noqa: BLE001
            errors.append(f"{f.name} JSON 解析失败: {e}")
            continue
        for day in d.get("days", []):
            for st in day.get("steps", []):
                if st.get("map"):
                    flow_maps.add(st["map"])
    if flow_maps - declared:
        errors.append("flow 使用了未登记地图: " + ", ".join(sorted(flow_maps - declared)))
    for p in sorted((ROOT / "scenes/maps").glob("*.tscn")):
        try:
            head = p.read_text(encoding="utf-8", errors="ignore")[:80]
        except OSError:
            continue
        if not head.startswith("[gd_scene"):
            errors.append(f"场景文件头异常: {p.relative_to(ROOT).as_posix()}")
    # 5) 大文件（>5MB）不得出现在未忽略的普通目录
    for p in ROOT.rglob("*"):
        if not p.is_file() or p.stat().st_size <= 5 * 1024 * 1024:
            continue
        rel_parts = p.relative_to(ROOT).parts
        if rel_parts and rel_parts[0] in BIG_FILE_ALLOWED:
            continue
        errors.append(f"大文件 >5MB 请放 assets/ 或加入 .gitignore: {p.relative_to(ROOT).as_posix()}")
    # 6) git 状态（只提示，不阻断开发中状态）
    g = git_info()
    if not g["git"]:
        warns.append("未找到 git 可执行文件（本地提交不可用；可用 GIT_BIN 指定）")
    elif g["dirty"]:
        warns.append(f"工作区有 {g['dirty']} 项未提交（HEAD {g['head']}）；一步一提交更安全")
    summary = "地图/场景/文档/忽略规则/密钥扫描 OK"
    if warns:
        summary += f"；提示 {len(warns)} 条"
    ok = not errors
    details = "\n".join([f"ERR {e}" for e in errors] + [f"WARN {w}" for w in warns]
                        + ([f"GIT HEAD={g['head']} dirty={g['dirty']}"] if g["git"] else []))
    return Stage("hygiene", ok, time.time() - t0, summary, details)


def stage_data() -> Stage:
    t0 = time.time()
    py = sys.executable
    details = []
    rc1, out1, _ = run([py, "tools/validate.py", "--skip-import", "--skip-check", "--skip-smoke"], timeout=120)
    rc2, out2, _ = run([py, "tools/check_story_data.py"], timeout=120)
    details.append("--- validate.py (data/i18n/size) ---\n" + tail(out1, 10))
    details.append("--- check_story_data.py ---\n" + tail(out2, 4))
    ok = rc1 == 0 and rc2 == 0
    summary = "JSON/i18n/包体 + 剧情引用/锚点/speaker/effect"
    if not ok:
        summary = f"失败（validate rc={rc1}, story rc={rc2}）"
    return Stage("data", ok, time.time() - t0, summary, "\n".join(details))


# ------------------------------------------------------------------ L1 stage

def stage_validate() -> Stage:
    t0 = time.time()
    py = sys.executable
    rc, out, _ = run([py, "tools/validate.py"], timeout=900)
    ok = rc == 0 and "PASS" in out.splitlines()[-1] if out.strip() else rc == 0
    last = tail(out, 8)
    return Stage("validate", ok, time.time() - t0, "validate.py 全量（导入/语法/冒烟/数据/i18n/包体）" if ok else "validate.py FAIL",
                 last)


# ------------------------------------------------------------------ L2 stages

def godot_ready() -> str | None:
    if not Path(GODOT).exists():
        return f"找不到 Godot: {GODOT}（可设环境变量 GODOT_BIN）"
    return None


def stage_story(target: str) -> Stage:
    t0 = time.time()
    err = godot_ready()
    if err:
        return Stage(f"story:{target}", False, 0.0, err)
    rc, out, _ = run([GODOT, "--headless", "--path", str(ROOT), "--", f"--story-test={target}"], timeout=900)
    ok = rc == 0 and ("STORY_TEST OK" in out) and ("STORY_TEST TIMEOUT" not in out)
    m = re.search(r"STORY_TEST OK ([^\n]+)", out)
    summary = ("STORY_TEST OK " + m.group(1).strip()) if m else "未通过"
    return Stage(f"story:{target}", ok, time.time() - t0, summary, tail(out, 14))


def stage_ui(name: str) -> Stage:
    t0 = time.time()
    err = godot_ready()
    if err:
        return Stage(f"ui:{name}", False, 0.0, err)
    rc, out, _ = run([GODOT, "--headless", "--path", str(ROOT), "--", f"--ui-test={name}"], timeout=300)
    ok = rc == 0 and re.search(UI_PASS[name], out) is not None and "FAIL" not in out
    m = re.search(r"(?:TITLE_TEST|UI_TEST|ZONE_TEST) [^\n]+", out)
    summary = m.group(0).strip() if m else "未通过"
    return Stage(f"ui:{name}", ok, time.time() - t0, summary, tail(out, 10))


def stage_flow() -> Stage:
    t0 = time.time()
    err = godot_ready()
    if err:
        return Stage("flow", False, 0.0, err)
    rc, out, _ = run([GODOT, "--headless", "--path", str(ROOT), "--", "--flow"], timeout=900)
    ok = rc == 0 and "FLOW_OK stage=" in out
    m = re.search(r"FLOW_OK [^\n]+", out)
    summary = m.group(0).strip() if m else "未通过"
    return Stage("flow", ok, time.time() - t0, summary, tail(out, 10))


# ------------------------------------------------------------------ L4 stage

def stage_apk(path_arg: str | None) -> Stage:
    t0 = time.time()
    if path_arg:
        apk = Path(path_arg)
        if not apk.is_absolute():
            apk = ROOT / apk
    else:
        cands = sorted((ROOT / "build/android").glob("pojie_shijie_v*.apk"), key=lambda p: p.stat().st_mtime)
        if not cands:
            return Stage("apk", False, time.time() - t0, "未找到 build/android/pojie_shijie_v*.apk")
        apk = cands[-1]
    if not apk.exists():
        return Stage("apk", False, time.time() - t0, f"找不到 APK: {apk}")
    errors: list[str] = []
    details: list[str] = []
    aapt2 = BUILD_TOOLS / "aapt2.exe"
    apksigner = BUILD_TOOLS / "apksigner.bat"
    zipalign = BUILD_TOOLS / "zipalign.exe"
    if aapt2.exists():
        rc, out, _ = run([aapt2, "dump", "badging", apk], timeout=120)
        pkg = re.search(r"package: name='([^']+)' versionCode='([^']+)' versionName='([^']+)'", out)
        arch = re.search(r"native-code: '([^']+)'", out)
        if rc != 0 or not pkg:
            errors.append("aapt2 dump badging 失败")
        else:
            details.append(f"package={pkg.group(1)} versionCode={pkg.group(2)} versionName={pkg.group(3)}")
            details.append(f"native-code={arch.group(1) if arch else '?'}")
            if pkg.group(1) != APK_PACKAGE:
                errors.append(f"包名不符: {pkg.group(1)}")
            if arch and "arm64-v8a" not in arch.group(1):
                errors.append("缺少 arm64-v8a")
    else:
        errors.append(f"找不到 aapt2: {aapt2}")
    if apksigner.exists():
        rc, out, _ = run([apksigner, "verify", "--verbose", "--print-certs", apk], timeout=120,
                         env_extra={"JAVA_HOME": JAVA_HOME})
        if rc != 0:
            errors.append("apksigner verify 失败")
        else:
            for line in out.splitlines():
                if "Verified using v" in line:
                    details.append(line.strip())
    else:
        errors.append(f"找不到 apksigner: {apksigner}")
    if zipalign.exists():
        rc, out, _ = run([zipalign, "-c", "-P", "16", "4", apk], timeout=60)
        if rc != 0:
            errors.append("zipalign 校验失败")
        else:
            details.append("zipalign OK")
    else:
        errors.append(f"找不到 zipalign: {zipalign}")
    h = hashlib.sha256(apk.read_bytes()).hexdigest()
    size = apk.stat().st_size
    details.append(f"size={size} bytes  sha256={h}")
    ok = not errors
    summary = f"{apk.name}（{size/1048576:.1f}MB）校验通过" if ok else f"{apk.name} 校验失败：{'; '.join(errors)}"
    return Stage("apk", ok, time.time() - t0, summary, "\n".join(details + ["ERR " + e for e in errors]))


# ------------------------------------------------------------------ status

def collect_metrics() -> dict:
    r = ROOT
    gd = sorted((r / "scripts").rglob("*.gd"))
    gd_lines = {p.relative_to(r).as_posix(): len(p.read_text(encoding="utf-8").splitlines()) for p in gd}
    tscn = sorted((r / "scenes").rglob("*.tscn"))
    data_files = sorted((r / "data").rglob("*.json"))
    stories = {}
    for f in sorted((r / "data/story").glob("flow_vol*.json")):
        d = load_json(f)
        days = d.get("days", [])
        stories[f.name] = {
            "days": len(days),
            "steps": sum(len(x.get("steps", [])) for x in days),
        }
    dialogues = {}
    for f in sorted((r / "data/dialogues").glob("*.json")):
        d = load_json(f)
        sc = d.get("scenes", [])
        dialogues[f.name] = {
            "scenes": len(sc),
            "lines": sum(len(s.get("lines", [])) for s in sc),
            "choices": sum(1 for s in sc for ln in s.get("lines", []) if isinstance(ln, dict) and "choice" in ln),
        }
    i18n = {}
    for f in ["zh_CN.json", "en.json", "dialogue_en.json", "flow_en.json", "quiz_en.json",
              "daily_en.json", "chatter_en.json"]:
        p = r / "data/i18n" / f
        i18n[f] = len(load_json(p)) if p.exists() else 0
    quiz = load_json(r / "data/quiz_bank.json") if (r / "data/quiz_bank.json").exists() else {}
    exam = load_json(r / "data/exam_midterm.json") if (r / "data/exam_midterm.json").exists() else {}
    chars = load_json(r / "data/characters.json").get("characters", [])
    assets = sum(p.stat().st_size for p in (r / "assets").rglob("*") if p.is_file())
    build = sum(p.stat().st_size for p in (r / "build").rglob("*") if p.is_file()) if (r / "build").exists() else 0
    main_lines = gd_lines.get("scripts/boot/main.gd", 0)
    main_text = (r / "scripts/boot/main.gd").read_text(encoding="utf-8") if (r / "scripts/boot/main.gd").exists() else ""
    main_debug = sum(1 for ln in main_text.splitlines() if re.search(r"debug|_test|flow", ln, re.I))
    return {
        "gd_files": len(gd), "gd_lines": sum(gd_lines.values()), "gd_top": sorted(gd_lines.items(), key=lambda x: -x[1])[:10],
        "tscn": len(tscn), "maps": len(list((r / "scenes/maps").glob("*.tscn"))),
        "data_json": len(data_files), "stories": stories, "dialogues": dialogues, "i18n": i18n,
        "quiz": len(quiz.get("questions", [])), "exam_subjects": len(exam.get("subjects", [])),
        "chars": len(chars), "assets_mb": assets / 1048576, "build_mb": build / 1048576,
        "main_lines": main_lines, "main_debug": main_debug,
        "docs_md": len(list((r / "docs").rglob("*.md"))),
        "tools": len(list((r / "tools").glob("*.py"))) + len(list((r / "tools").glob("*.gd"))),
    }


def stage_status(write: bool = True) -> Stage:
    t0 = time.time()
    m = collect_metrics()
    g = git_info()
    lines = []
    lines.append("# 制作流水线状态看板（自动生成）")
    lines.append("")
    lines.append(f"> 生成时间：{time.strftime('%Y-%m-%d %H:%M')}　命令：`zcode-python tools/pipeline.py status`")
    lines.append("> 说明：本文件由 `tools/pipeline.py` 生成，数据来自仓库文件统计；不要手工编辑。")
    lines.append("")
    lines.append("## 1. 仓库与基线")
    lines.append("")
    lines.append(f"- HEAD：`{g['head'] or '未知'}`；未提交变更：**{g['dirty']}** 项" + ("（建议先本地提交再继续）" if g['dirty'] else ""))
    lines.append(f"- 脚本：**{m['gd_files']}** 个 / **{m['gd_lines']}** 行 GDScript；场景 **{m['tscn']}** 个（地图 **{m['maps']}** 张）；数据 JSON **{m['data_json']}** 个")
    lines.append(f"- 文档：docs 下 **{m['docs_md']}** 篇 md；工具：tools 下 **{m['tools']}** 个脚本")
    lines.append(f"- 包体统计：assets **{m['assets_mb']:.1f}MB** + build **{m['build_mb']:.1f}MB**（硬上限 1024MB）")
    lines.append("")
    lines.append("## 2. 内容规模")
    lines.append("")
    lines.append("| 卷/文件 | 天数 | 步骤 |")
    lines.append("|---|---:|---:|")
    td = ts = 0
    for k, v in m["stories"].items():
        lines.append(f"| {k} | {v['days']} | {v['steps']} |")
        td += v["days"]; ts += v["steps"]
    lines.append(f"| **合计** | **{td}** | **{ts}** |")
    lines.append("")
    lines.append("| 对白文件 | 场景 | 行 | 选项组 |")
    lines.append("|---|---:|---:|---:|")
    tl = 0
    for k, v in m["dialogues"].items():
        lines.append(f"| {k} | {v['scenes']} | {v['lines']} | {v['choices']} |")
        tl += v["lines"]
    lines.append(f"| **合计** | | **{tl}** | |")
    lines.append("")
    lines.append(f"- 角色 **{m['chars']}**；题库 **{m['quiz']}** 题；期中卷 **{m['exam_subjects']}** 科")
    lines.append(f"- 双语：UI {m['i18n']['zh_CN.json']} key ×2；对白 {m['i18n']['dialogue_en.json']}；流程 {m['i18n']['flow_en.json']}；题库 {m['i18n']['quiz_en.json']}；日常 {m['i18n']['daily_en.json']}；闲聊 {m['i18n']['chatter_en.json']}")
    lines.append("")
    lines.append("## 3. 代码热点（行数 Top 10）")
    lines.append("")
    lines.append("| 文件 | 行数 |")
    lines.append("|---|---:|")
    for k, v in m["gd_top"]:
        lines.append(f"| `{k}` | {v} |")
    lines.append("")
    lines.append(f"- `scripts/boot/main.gd` 中与 debug/test/flow 相关的行约 **{m['main_debug']}** 行（重构时优先拆出调试/测试壳）")
    lines.append("")
    lines.append("## 4. 流水线门禁（单一入口 `tools/pipeline.py`）")
    lines.append("")
    lines.append("| 层级 | 命令 | 内容 | 何时跑 |")
    lines.append("|---|---|---|---|")
    lines.append("| L0 | `pipeline.py fast` | 仓库卫生 + JSON/i18n + 剧情数据检查（不开 Godot） | 每次改数据/文案/文档后 |")
    lines.append("| L1 | `pipeline.py check` | L0 + `validate.py` 全量（import / `--check-only` / 冒烟 / 数据 / i18n / 包体） | **每次改动后必跑** |")
    lines.append("| L2 | `pipeline.py ui <name>` / `story <vol>` / `flow` | 定向自测（titleflow/hubflow/zoneflow/dailyflow/daily3dflow；vol1..5/bad/...；--flow） | 改到对应系统时 |")
    lines.append("| L3 | `pipeline.py full` | 4 个 UI + 全部剧情分支 + flow（作者全量回归） | 发版前/作者测试 |")
    lines.append("| L4 | `pipeline.py apk [路径]` | APK 包名/架构/aapt2/apksigner/zipalign/SHA-256 | 导出后 |")
    lines.append("")
    lines.append("> 流程规范见 `docs/design/制作流水线.md`。全流程/真机测试由作者负责，开发侧以 L0+L1 为提交门槛、按改动范围跑 L2。")
    lines.append("")
    content = "\n".join(lines) + "\n"
    out = ROOT / "docs/reports/pipeline_status.md"
    if write:
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(content, encoding="utf-8")
    summary = f"L0/L1 数据已汇总；写入 {out.relative_to(ROOT).as_posix()}" if write else "已汇总（未写文件）"
    details = "\n".join(content.splitlines()[-8:])
    return Stage("status", True, time.time() - t0, summary, details)


# ------------------------------------------------------------------ main

HELP = """《破裂的世界》制作流水线
命令：
  fast                    L0 秒级检查（hygiene + data，不开 Godot）
  check | validate        默认：L0 + validate.py 全量（提交前必跑）
  story [vol1|vol2|vol3|vol4|vol5|bad|dad_only|mom_only|all|YYYY-MM-DD]  定向剧情回归
  ui [titleflow|hubflow|zoneflow|dailyflow|daily3dflow]                  定向 UI 自测
  flow                    序章→第一天→第一章→3/2 自动回归（--flow）
  full                    作者全量回归（validate + 4 UI + 全部剧情分支 + flow）
  apk [路径]              校验 APK（默认 build/android 最新）
  status [--no-write]     生成/刷新 docs/reports/pipeline_status.md
  list                    列出阶段矩阵
"""


def main() -> int:
    args = [a for a in sys.argv[1:]]
    cmd = args[0] if args else "check"
    rest = args[1:]
    if cmd in ("help", "-h", "--help"):
        print(HELP)
        return 0
    if cmd == "list":
        print(HELP)
        return 0
    stages: list[Stage] = []
    if cmd == "fast":
        stages.append(stage_hygiene())
        stages.append(stage_data())
    elif cmd in ("check", "validate"):
        stages.append(stage_hygiene())
        stages.append(stage_data())
        stages.append(stage_validate())
    elif cmd == "hygiene":
        stages.append(stage_hygiene())
    elif cmd == "data":
        stages.append(stage_data())
    elif cmd == "story":
        target = rest[0] if rest else "vol1"
        if target not in STORY_TARGETS and not re.match(r"^2009-\d\d-\d\d$", target):
            print(f"未知 story 目标: {target}（可用: {', '.join(STORY_TARGETS)} 或日期）")
            return 2
        stages.append(stage_story(target))
    elif cmd == "ui":
        name = rest[0] if rest else "titleflow"
        if name not in UI_TESTS:
            print(f"未知 ui 自测: {name}（可用: {', '.join(UI_TESTS)}）")
            return 2
        stages.append(stage_ui(name))
    elif cmd == "flow":
        stages.append(stage_flow())
    elif cmd in ("full", "all"):
        stages.append(stage_hygiene())
        stages.append(stage_data())
        stages.append(stage_validate())
        for name in UI_TESTS:
            stages.append(stage_ui(name))
        for t in ["vol1", "vol2", "vol3", "vol4", "vol5", "bad", "dad_only", "mom_only", "all"]:
            stages.append(stage_story(t))
        stages.append(stage_flow())
        stages.append(stage_status())
    elif cmd == "apk":
        stages.append(stage_apk(rest[0] if rest else None))
    elif cmd == "status":
        stages.append(stage_status(write="--no-write" not in rest))
    else:
        print(f"未知命令: {cmd}\n{HELP}")
        return 2

    print(f"== 《破裂的世界》流水线 · {cmd} ==")
    print(f"   root={ROOT}")
    all_ok = True
    for st in stages:
        flag = "PASS" if st.ok else "FAIL"
        print(f"[{flag}] {st.name:<18s} {st.secs:6.1f}s  {st.summary}")
        if not st.ok:
            all_ok = False
            if st.details:
                for ln in tail(st.details, 14).splitlines():
                    print("       " + ln)
    total = sum(s.secs for s in stages)
    print("-" * 64)
    print(("PASS" if all_ok else "FAIL") + f"  stages={len(stages)} elapsed={total:.1f}s")
    return 0 if all_ok else 1


if __name__ == "__main__":
    sys.exit(main())
