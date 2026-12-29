#!/usr/bin/env python3
"""Aggregate weak-tier performance evidence across the first slice and gate budgets."""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PERF = ROOT / "docs" / "perf"
ROWS = [
    ("Shell (fa)", "stage-00-weak.json"),
    ("Chronicle (fa)", "stage-01-weak.json"),
    ("Gate / session (fa)", "stage-02-weak.json"),
    ("World map (fa)", "stage-03-weak.json"),
    ("City (fa)", "stage-04-weak.json"),
    ("City live economy (fa)", "stage-05-weak.json"),
    ("Commanders (fa)", "stage-06-weak.json"),
    ("Map march HUD (fa)", "stage-07-weak.json"),
    ("Map battle active (fa)", "stage-07-battle-weak.json"),
    ("Alliance & chat (fa)", "stage-08-weak.json"),
]
LIMIT_DRAW = 150
LIMIT_RAM = 800
LIMIT_TEX = 256


def assets_size_mb():
    total = 0
    for p in (ROOT / "client" / "assets").rglob("*"):
        if p.is_file() and p.suffix not in (".import", ".uid"):
            total += p.stat().st_size
    return total / (1024.0 * 1024.0)


def main():
    out = PERF / "stage-09-slice-weak.md"
    lines = [
        "# Stage 09 slice — weak-tier performance summary",
        "",
        "Profile: 1280x720, GL Compatibility, `--quality=weak`, software llvmpipe on Moz3 (no GPU).",
        "60 fps device gate still must be measured on 2 GB Android hardware (llvmpipe CPU floor is not representative).",
        "",
        "| Screen | Draw calls (<=150) | RAM MB (<=800) | Texture MB (<=256) | p50 ms | p95 ms |",
        "|---|---:|---:|---:|---:|---:|",
    ]
    failures = []
    for label, fname in ROWS:
        path = PERF / fname
        if not path.exists():
            failures.append(f"missing perf report: {fname}")
            continue
        d = json.loads(path.read_text())
        draw = float(d.get("draw_calls", 0))
        ram = float(d.get("static_memory_mb", 0))
        tex = float(d.get("texture_memory_mb", 0))
        p50 = float(d.get("frame_time_ms_p50", 0))
        p95 = float(d.get("frame_time_ms_p95", 0))
        if draw > LIMIT_DRAW:
            failures.append(f"{label}: draw calls {draw:.0f} > {LIMIT_DRAW}")
        if ram > LIMIT_RAM:
            failures.append(f"{label}: RAM {ram:.1f} > {LIMIT_RAM}")
        if tex > LIMIT_TEX:
            failures.append(f"{label}: texture {tex:.1f} > {LIMIT_TEX}")
        lines.append(f"| {label} | {draw:.0f} | {ram:.1f} | {tex:.1f} | {p50:.1f} | {p95:.1f} |")
    size = assets_size_mb()
    lines += [
        "",
        f"Client art/audio/font asset footprint: **{size:.2f} MB** (raw files; initial download/size budget <=500 MB, RAM cap 800 MB per Amin 2026-12-29).",
        "APK/AAB export size is measured in the release pipeline (stage 30, outside the first slice).",
        "",
        "Gate checked in CI: draw calls <=150, RAM <=800 MB, texture memory <=256 MB on every slice screen.",
    ]
    if failures:
        lines += ["", "## Gate failures"] + [f"- {f}" for f in failures]
    out.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(out.read_text())
    if failures:
        sys.exit(1)


if __name__ == "__main__":
    main()
