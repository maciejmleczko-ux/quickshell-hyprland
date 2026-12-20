#!/usr/bin/env python3
"""Static performance audit of the QML tree (config/).

Greps for patterns that cost RAM, VRAM or CPU in a Quickshell shell and prints one count
per check (and, with -v, every hit). It is a heuristic, not a parser: a hit is something to
look at, not necessarily a bug. Used before/after optimisation passes:

    python3 tests/perf_audit.py            # counts
    python3 tests/perf_audit.py -v         # counts + file:line of every hit
    python3 tests/perf_audit.py --json     # machine-readable
    python3 tests/perf_audit.py --root DIR # audit another config/ tree

Checks
  image-no-sourcesize   Image/AnimatedImage/BorderImage with a source but no sourceSize
                        (decoded at full resolution into GPU memory)
  image-sync-decode     Image with a non-trivial source and no `asynchronous: true`
  layer-always          `layer.enabled: true` (an offscreen texture for as long as the
                        item exists; `layer.enabled: <condition>` is not counted)
  shadow-unconditional  GlassShadow / RectangularShadow / MultiEffect loaded without any
                        condition (Loader `active:` or `visible`-like binding)
  timer-always          repeating Timer with `running: true` (runs while nothing is shown)
  timer-fast            repeating Timer with a literal interval < 100 ms
  process-poll          Timer that starts a Process (`.running = true`) on every tick
  canvas-fast           Canvas repainted from a Timer/animation faster than 30 Hz
  anim-infinite-free    infinite animation whose `running:` is missing or literally true
  anim-infinite-ungated infinite animation / FrameAnimation whose `running:` mentions neither
                        visibility (visible/live/shown/open/preview) nor Theme.reduceMotion
  overlay-eager         overlay module (shell.qml) whose PanelWindow is not inside a
                        LazyLoader – it stays in memory while closed
  perscreen-windows     PanelWindows created once per screen (Variants in shell.qml or
                        inside the module) – informational
"""
import json
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "config")
for _i, _a in enumerate(sys.argv):
    if _a == "--root" and _i + 1 < len(sys.argv):   # audit another tree (e.g. a checkout)
        ROOT = sys.argv[_i + 1]

# Overlays: shown on demand, must not exist while closed.
OVERLAYS = {
    "Launcher": "modules/launcher/Launcher.qml",
    "SettingsPanel": "modules/settings/SettingsPanel.qml",
    "WallpaperPicker": "modules/wallpaper/WallpaperPicker.qml",
    "Cheatsheet": "modules/cheatsheet/Cheatsheet.qml",
    "PowerMenu": "modules/power/PowerMenu.qml",
    "MediaPanel": "modules/media/MediaPanel.qml",
    "Sidebar": "modules/sidebar/Sidebar.qml",
    "DesktopEditor": "modules/desktop/DesktopEditor.qml",
    "WelcomeOverlay": "modules/welcome/WelcomeOverlay.qml",
    "Osd": "modules/osd/Osd.qml",
}


GATE = r"visible|\blive\b|shown|[oO]pen|preview|reduceMotion|presented|active"


def strip_comments(src: str) -> str:
    """Blank out // and /* */ comments, keeping line numbers and string contents."""
    out, i, n = [], 0, len(src)
    in_str = None
    while i < n:
        c = src[i]
        if in_str:
            out.append(c)
            if c == "\\" and i + 1 < n:
                out.append(src[i + 1]); i += 2; continue
            if c == in_str:
                in_str = None
            i += 1
            continue
        if c in "\"'`":
            in_str = c; out.append(c); i += 1; continue
        if src.startswith("//", i):
            j = src.find("\n", i)
            j = n if j < 0 else j
            out.append(" " * (j - i)); i = j; continue
        if src.startswith("/*", i):
            j = src.find("*/", i + 2)
            j = n if j < 0 else j + 2
            out.append("".join(ch if ch == "\n" else " " for ch in src[i:j])); i = j; continue
        out.append(c); i += 1
    return "".join(out)


def blocks(src: str, type_re: str):
    """Yield (line, body) of every `Type {` … `}` block (body includes nested blocks)."""
    for m in re.finditer(r"(?<![\w.])(" + type_re + r")\s*\{", src):
        start = m.end()
        depth, i = 1, start
        in_str = None
        while i < len(src) and depth:
            c = src[i]
            if in_str:
                if c == "\\": i += 2; continue
                if c == in_str: in_str = None
            elif c in "\"'`": in_str = c
            elif c == "{": depth += 1
            elif c == "}": depth -= 1
            i += 1
        yield src.count("\n", 0, m.start()) + 1, src[start:i - 1], m.group(1)


def own(body: str) -> str:
    """The block's own lines: nested `Type {}` blocks removed (property values kept)."""
    out, depth, i = [], 0, 0
    in_str = None
    while i < len(body):
        c = body[i]
        if in_str:
            if depth == 0: out.append(c)
            if c == "\\":
                if depth == 0 and i + 1 < len(body): out.append(body[i + 1])
                i += 2; continue
            if c == in_str: in_str = None
        elif c in "\"'`":
            in_str = c
            if depth == 0: out.append(c)
        elif c == "{":
            # a nested object starts with an uppercase type name before the brace
            prev = re.search(r"([A-Za-z_][\w.]*)\s*$", "".join(out[-60:]) if depth == 0 else "")
            if depth > 0 or (prev and prev.group(1).split(".")[-1][:1].isupper()):
                depth += 1
            else:
                out.append(c)
        elif c == "}" and depth > 0:
            depth -= 1
        elif depth == 0:
            out.append(c)
        i += 1
    return "".join(out)


def qml_files():
    for d, _, fs in os.walk(ROOT):
        for f in sorted(fs):
            if f.endswith(".qml"):
                p = os.path.join(d, f)
                yield os.path.relpath(p, ROOT), strip_comments(open(p, encoding="utf-8").read())


def audit():
    hits = {k: [] for k in [
        "image-no-sourcesize", "image-sync-decode", "layer-always", "shadow-unconditional",
        "timer-always", "timer-fast", "process-poll", "canvas-fast", "anim-infinite-free",
        "anim-infinite-ungated",
        "overlay-eager", "perscreen-windows"]}
    files = dict(qml_files())

    for rel, src in files.items():
        for line, body, typ in blocks(src, r"Image|AnimatedImage|BorderImage"):
            mine = own(body)
            if not re.search(r"\bsource\s*:", mine):
                continue
            if "sourceSize" not in mine:
                hits["image-no-sourcesize"].append(f"{rel}:{line}")
            if not re.search(r"asynchronous\s*:\s*true", mine) and not re.search(r"source\s*:\s*\"", mine):
                hits["image-sync-decode"].append(f"{rel}:{line}")

        for m in re.finditer(r"layer\.enabled\s*:\s*true\b", src):
            hits["layer-always"].append(f"{rel}:{src.count(chr(10), 0, m.start()) + 1}")

        for line, body, typ in blocks(src, r"Timer"):
            mine = own(body)
            rep = re.search(r"repeat\s*:\s*true", mine)
            if rep and re.search(r"running\s*:\s*true\b", mine):
                hits["timer-always"].append(f"{rel}:{line}")
            iv = re.search(r"interval\s*:\s*(\d+)\s*$", mine, re.M)
            if rep and iv and int(iv.group(1)) < 100:
                hits["timer-fast"].append(f"{rel}:{line}")
            if rep and re.search(r"\w+\.running\s*=\s*true", mine):
                hits["process-poll"].append(f"{rel}:{line}")
            if rep and "requestPaint" in mine and iv and int(iv.group(1)) < 33:
                hits["canvas-fast"].append(f"{rel}:{line}")

        for line, body, typ in blocks(src, r"Canvas"):
            if re.search(r"FrameAnimation|Animation\.Infinite", body) and "requestPaint" in body:
                hits["canvas-fast"].append(f"{rel}:{line}")

        for line, body, typ in blocks(src, r"\w*Animation(?: on \w+)?|\w*Animator(?: on \w+)?"):
            mine = own(body)
            if "Animation.Infinite" not in mine:
                continue
            r = re.search(r"running\s*:\s*([^\n;]+)", mine)
            if not r or r.group(1).strip() == "true":
                hits["anim-infinite-free"].append(f"{rel}:{line}")
            elif not re.search(GATE, r.group(1)):
                hits["anim-infinite-ungated"].append(f"{rel}:{line}")

        for line, body, typ in blocks(src, r"FrameAnimation"):
            # Without `running:` it is started / stopped imperatively (springs that settle).
            r = re.search(r"running\s*:\s*([^\n;]+)", own(body))
            if r and not re.search(GATE, r.group(1)):
                hits["anim-infinite-ungated"].append(f"{rel}:{line}")

        for line, body, typ in blocks(src, r"GlassShadow|RectangularShadow|MultiEffect"):
            # Only count instances placed directly (not the component files themselves).
            if os.path.basename(rel)[:-4] in ("GlassShadow", "CardShadow", "ArtBackdrop"):
                continue
            mine = own(body)
            if not re.search(r"\b(visible|active|enabled)\s*:", mine):
                hits["shadow-unconditional"].append(f"{rel}:{line}")

    # Overlays: PanelWindow inside a LazyLoader?
    for name, rel in OVERLAYS.items():
        src = files.get(rel, "")
        lazy = any("PanelWindow" in body for _, body, _ in blocks(src, r"LazyLoader"))
        if not lazy:
            hits["overlay-eager"].append(f"{rel} ({name})")

    shell = files.get("shell.qml", "")
    for line, body, _ in blocks(shell, r"Variants"):
        t = re.search(r"\b([A-Z]\w+)\s*\{", body)
        if t:
            hits["perscreen-windows"].append(f"shell.qml:{line} ({t.group(1)})")
    for rel, src in files.items():
        if rel == "shell.qml":
            continue
        for line, body, _ in blocks(src, r"Variants"):
            if "PanelWindow" in body or re.search(r"\b\w+Window\s*\{", body):
                hits["perscreen-windows"].append(f"{rel}:{line}")
    return hits


def main():
    hits = audit()
    if "--json" in sys.argv:
        print(json.dumps({k: len(v) for k, v in hits.items()}, indent=2))
        return
    verbose = "-v" in sys.argv
    for k, v in hits.items():
        print(f"{k:22} {len(v):4}")
        if verbose:
            for h in v:
                print(f"    {h}")


if __name__ == "__main__":
    main()
