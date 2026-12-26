#!/usr/bin/env python3
"""Procedural original royal ornaments for Throne and Sword (stage 00).

All shapes are generated from geometry in this script. No third-party art.
Outputs: client/assets/theme/emblem.svg, client/assets/theme/divider.svg
"""
from pathlib import Path
import math

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "client" / "assets" / "theme"
OUT.mkdir(parents=True, exist_ok=True)

GOLD = "#C9A227"
GOLD_LIGHT = "#E3C15C"
GOLD_DARK = "#8A6A17"
CRIMSON = "#8E1B2A"
NAVY = "#0B1A2A"


def star_points(cx, cy, outer, inner, points=8, rot=-math.pi / 2):
    pts = []
    for i in range(points * 2):
        r = outer if i % 2 == 0 else inner
        a = rot + i * math.pi / points
        pts.append(f"{cx + r * math.cos(a):.2f},{cy + r * math.sin(a):.2f}")
    return " ".join(pts)


def emblem():
    cx, cy = 128, 128
    parts = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">',
        "<defs>",
        '<linearGradient id="gold" x1="0" y1="0" x2="0" y2="1">',
        f'<stop offset="0" stop-color="{GOLD_LIGHT}"/>',
        f'<stop offset="0.55" stop-color="{GOLD}"/>',
        f'<stop offset="1" stop-color="{GOLD_DARK}"/>',
        "</linearGradient>",
        '<radialGradient id="disc" cx="0.5" cy="0.42" r="0.7">',
        '<stop offset="0" stop-color="#173453"/>',
        f'<stop offset="1" stop-color="{NAVY}"/>',
        "</radialGradient>",
        "</defs>",
        # medallion base
        f'<circle cx="{cx}" cy="{cy}" r="112" fill="url(#disc)" stroke="url(#gold)" stroke-width="3"/>',
        f'<circle cx="{cx}" cy="{cy}" r="103" fill="none" stroke="{GOLD_DARK}" stroke-width="1.2"/>',
        # eight-point star lattice
        f'<polygon points="{star_points(cx, cy, 98, 74, 8, 0)}" fill="none" stroke="{GOLD}" stroke-width="1.6" opacity="0.75"/>',
        f'<polygon points="{star_points(cx, cy, 86, 68, 8, math.pi / 8)}" fill="none" stroke="{GOLD_DARK}" stroke-width="1.1" opacity="0.8"/>',
        # crimson banner ribbons behind sword
        '<path d="M96 108 Q128 96 160 108 L160 176 Q144 168 128 176 Q112 184 96 176 Z" fill="#8E1B2A" stroke="#5C101B" stroke-width="1.5"/>',
        f'<path d="M104 120 Q128 112 152 120" fill="none" stroke="{GOLD}" stroke-width="1.5" opacity="0.9"/>',
        # crown
        f'<path d="M92 98 L100 72 L114 88 L128 64 L142 88 L156 72 L164 98 Z" fill="url(#gold)" stroke="{GOLD_DARK}" stroke-width="1.5"/>',
        f'<rect x="91" y="98" width="74" height="8" rx="2" fill="{GOLD}" stroke="{GOLD_DARK}" stroke-width="1.2"/>',
        f'<circle cx="128" cy="64" r="5" fill="{GOLD_LIGHT}" stroke="{GOLD_DARK}" stroke-width="1"/>',
        f'<circle cx="100" cy="72" r="3.5" fill="{GOLD_LIGHT}"/>',
        f'<circle cx="156" cy="72" r="3.5" fill="{GOLD_LIGHT}"/>',
        # vertical sword (locked geometry, pointing down)
        f'<polygon points="122,112 134,112 134,172 128,188 122,172" fill="url(#gold)" stroke="{GOLD_DARK}" stroke-width="1.5"/>',
        f'<line x1="128" y1="118" x2="128" y2="172" stroke="{GOLD_LIGHT}" stroke-width="1.2" opacity="0.8"/>',
        # crossguard
        f'<path d="M104 112 L128 106 L152 112 L152 118 L128 113 L104 118 Z" fill="{GOLD_LIGHT}" stroke="{GOLD_DARK}" stroke-width="1.3"/>',
        # pommel
        f'<circle cx="128" cy="102" r="5" fill="{GOLD_LIGHT}" stroke="{GOLD_DARK}" stroke-width="1.2"/>',
        # flanking leaves
        f'<path d="M74 150 Q84 132 96 128" fill="none" stroke="{GOLD}" stroke-width="2" stroke-linecap="round"/>',
        f'<path d="M182 150 Q172 132 160 128" fill="none" stroke="{GOLD}" stroke-width="2" stroke-linecap="round"/>',
        f'<path d="M74 150 Q86 156 94 150" fill="none" stroke="{GOLD_DARK}" stroke-width="1.5" stroke-linecap="round"/>',
        f'<path d="M182 150 Q170 156 162 150" fill="none" stroke="{GOLD_DARK}" stroke-width="1.5" stroke-linecap="round"/>',
        # outer ring ticks
    ]
    for i in range(24):
        a = i * math.pi / 12
        r0, r1 = 110, 114 if i % 3 == 0 else 112
        x0, y0 = cx + r0 * math.cos(a), cy + r0 * math.sin(a)
        x1, y1 = cx + r1 * math.cos(a), cy + r1 * math.sin(a)
        parts.append(
            f'<line x1="{x0:.2f}" y1="{y0:.2f}" x2="{x1:.2f}" y2="{y1:.2f}" stroke="{GOLD_LIGHT}" stroke-width="1.1" opacity="0.65"/>'
        )
    parts.append("</svg>")
    return "\n".join(parts)


def divider():
    w, h = 720, 48
    cx = w / 2
    parts = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">',
        '<defs>',
        '<linearGradient id="fade" x1="0" y1="0" x2="1" y2="0">',
        '<stop offset="0" stop-color="#C9A227" stop-opacity="0"/>',
        '<stop offset="0.25" stop-color="#C9A227" stop-opacity="0.9"/>',
        '<stop offset="0.75" stop-color="#C9A227" stop-opacity="0.9"/>',
        '<stop offset="1" stop-color="#C9A227" stop-opacity="0"/>',
        "</linearGradient>",
        "</defs>",
        f'<line x1="20" y1="{h/2}" x2="{cx-44}" y2="{h/2}" stroke="url(#fade)" stroke-width="2"/>',
        f'<line x1="{cx+44}" y1="{h/2}" x2="{w-20}" y2="{h/2}" stroke="url(#fade)" stroke-width="2"/>',
        f'<polygon points="{star_points(cx, h/2, 17, 7, 8)}" fill="#C9A227" stroke="#8A6A17" stroke-width="1"/>',
        f'<circle cx="{cx-34}" cy="{h/2}" r="3" fill="#E3C15C"/>',
        f'<circle cx="{cx+34}" cy="{h/2}" r="3" fill="#E3C15C"/>',
        f'<path d="M{cx-60} {h/2} q-8 -10 -18 -4 q8 2 10 8" fill="none" stroke="#C9A227" stroke-width="1.6"/>',
        f'<path d="M{cx+60} {h/2} q8 -10 18 -4 q-8 2 -10 8" fill="none" stroke="#C9A227" stroke-width="1.6"/>',
        "</svg>",
    ]
    return "\n".join(parts)


def backdrop():
    return "\n".join([
        '<svg xmlns="http://www.w3.org/2000/svg" width="1280" height="720" viewBox="0 0 1280 720">',
        "<defs>",
        '<linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">',
        '<stop offset="0" stop-color="#0B1A2A"/>',
        '<stop offset="0.55" stop-color="#081523"/>',
        '<stop offset="1" stop-color="#040B12"/>',
        "</linearGradient>",
        '<radialGradient id="warm" cx="0.5" cy="0.46" r="0.55">',
        '<stop offset="0" stop-color="#4A3416" stop-opacity="0.55"/>',
        '<stop offset="0.45" stop-color="#2A1E0D" stop-opacity="0.25"/>',
        '<stop offset="1" stop-color="#000000" stop-opacity="0"/>',
        "</radialGradient>",
        '<radialGradient id="vig" cx="0.5" cy="0.5" r="0.75">',
        '<stop offset="0.45" stop-color="#000000" stop-opacity="0"/>',
        '<stop offset="1" stop-color="#000000" stop-opacity="0.65"/>',
        "</radialGradient>",
        "</defs>",
        '<rect width="1280" height="720" fill="url(#bg)"/>',
        '<ellipse cx="640" cy="331" rx="560" ry="420" fill="url(#warm)"/>',
        '<rect width="1280" height="720" fill="url(#vig)"/>',
        "</svg>",
    ])


def pattern():
    # 144x144 girih tile: octagram + square lattice, gold strokes.
    s = 144
    cx = cy = s / 2
    parts = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{s}" height="{s}" viewBox="0 0 {s} {s}">',
        f'<rect x="0" y="0" width="{s}" height="{s}" fill="none"/>',
        # two squares forming octagram (overlapping lattice across tile bounds)
        f'<polygon points="{star_points(cx, cy, 62, 50, 8, 0)}" fill="none" stroke="{GOLD}" stroke-width="1.4"/>',
        f'<polygon points="{star_points(cx, cy, 44, 36, 8, math.pi / 8)}" fill="none" stroke="{GOLD_DARK}" stroke-width="1.0"/>',
        f'<rect x="0.7" y="0.7" width="{s-1.4}" height="{s-1.4}" fill="none" stroke="{GOLD_DARK}" stroke-width="1.0" opacity="0.75"/>',
    ]
    for x, y in [(0, 0), (s, 0), (0, s), (s, s)]:
        parts.append(f'<circle cx="{x}" cy="{y}" r="3" fill="{GOLD}" opacity="0.8"/>')
    parts.append("</svg>")
    return "\n".join(parts)


def ember():
    return "\n".join([
        '<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32">',
        "<defs>",
        '<radialGradient id="e" cx="0.5" cy="0.5" r="0.5">',
        '<stop offset="0" stop-color="#FFE9A8" stop-opacity="1"/>',
        '<stop offset="0.35" stop-color="#E3C15C" stop-opacity="0.75"/>',
        '<stop offset="1" stop-color="#C9A227" stop-opacity="0"/>',
        "</radialGradient>",
        "</defs>",
        '<circle cx="16" cy="16" r="15" fill="url(#e)"/>',
        "</svg>",
    ])


if __name__ == "__main__":
    (OUT / "emblem.svg").write_text(emblem(), encoding="utf-8")
    (OUT / "divider.svg").write_text(divider(), encoding="utf-8")
    (OUT / "backdrop.svg").write_text(backdrop(), encoding="utf-8")
    (OUT / "pattern.svg").write_text(pattern(), encoding="utf-8")
    (OUT / "ember.svg").write_text(ember(), encoding="utf-8")
    print("wrote emblem.svg, divider.svg, backdrop.svg, pattern.svg, ember.svg")
