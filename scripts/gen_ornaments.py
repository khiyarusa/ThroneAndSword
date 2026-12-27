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


def banner():
    # Royal crimson banner on a gold pole; original geometry for UI life.
    parts = [
        '<svg xmlns="http://www.w3.org/2000/svg" width="140" height="240" viewBox="0 0 140 240">',
        "<defs>",
        '<linearGradient id="cloth" x1="0" y1="0" x2="1" y2="1">',
        '<stop offset="0" stop-color="#B32738"/>',
        '<stop offset="0.55" stop-color="#8E1B2A"/>',
        '<stop offset="1" stop-color="#5C101B"/>',
        "</linearGradient>",
        '<linearGradient id="gold" x1="0" y1="0" x2="0" y2="1">',
        f'<stop offset="0" stop-color="{GOLD_LIGHT}"/>',
        f'<stop offset="1" stop-color="{GOLD_DARK}"/>',
        "</linearGradient>",
        "</defs>",
        # pole and finials
        f'<rect x="8" y="14" width="124" height="6" rx="3" fill="url(#gold)"/>',
        f'<circle cx="8" cy="17" r="7" fill="{GOLD_LIGHT}" stroke="{GOLD_DARK}" stroke-width="1.4"/>',
        f'<polygon points="8,4 12,12 8,14 4,12" fill="{GOLD}"/>',
        # cloth with swallowtail
        '<path d="M18 22 L122 22 L122 206 Q108 196 96 208 Q84 220 70 210 Q56 200 44 212 Q32 224 18 208 Z" fill="url(#cloth)" stroke="#4A0D16" stroke-width="1.6"/>',
        # folds
        '<path d="M40 26 Q44 110 36 196" fill="none" stroke="#4A0D16" stroke-width="1.2" opacity="0.55"/>',
        '<path d="M70 26 Q66 116 74 204" fill="none" stroke="#D14A58" stroke-width="1.1" opacity="0.4"/>',
        '<path d="M100 26 Q94 108 102 194" fill="none" stroke="#4A0D16" stroke-width="1.2" opacity="0.55"/>',
        # gold trim bands and emblem
        f'<rect x="18" y="30" width="104" height="5" fill="{GOLD}"/>',
        f'<rect x="18" y="184" width="104" height="4" fill="{GOLD_DARK}" opacity="0.9"/>',
        f'<polygon points="{star_points(70, 98, 30, 13, 8)}" fill="{GOLD}" stroke="{GOLD_DARK}" stroke-width="1"/>',
        f'<circle cx="70" cy="98" r="7" fill="#5C101B" stroke="{GOLD_LIGHT}" stroke-width="1.4"/>',
        # tassels
        f'<path d="M18 208 L14 232" stroke="{GOLD}" stroke-width="2"/>',
        f'<path d="M122 206 L126 230" stroke="{GOLD}" stroke-width="2"/>',
        "</svg>",
    ]
    return "\n".join(parts)


def torch():
    # Stone-and-iron wall sconce with layered flame.
    parts = [
        '<svg xmlns="http://www.w3.org/2000/svg" width="120" height="210" viewBox="0 0 120 210">',
        "<defs>",
        '<radialGradient id="flame" cx="0.5" cy="0.72" r="0.55">',
        '<stop offset="0" stop-color="#FFF3C4"/>',
        '<stop offset="0.35" stop-color="#F5B63A"/>',
        '<stop offset="0.72" stop-color="#D0571E"/>',
        '<stop offset="1" stop-color="#7A1B10" stop-opacity="0.25"/>',
        "</radialGradient>",
        '<linearGradient id="iron" x1="0" y1="0" x2="1" y2="0">',
        '<stop offset="0" stop-color="#2A2F36"/>',
        '<stop offset="0.5" stop-color="#5A626C"/>',
        '<stop offset="1" stop-color="#1C2026"/>',
        "</linearGradient>",
        "</defs>",
        # wall plate and bracket
        '<path d="M44 150 L76 150 L70 200 L50 200 Z" fill="url(#iron)" stroke="#14171B" stroke-width="1.5"/>',
        f'<circle cx="60" cy="168" r="4" fill="{GOLD}"/>',
        f'<circle cx="60" cy="188" r="3" fill="{GOLD_DARK}"/>',
        f'<path d="M30 138 Q60 162 90 138 L84 150 Q60 172 36 150 Z" fill="url(#iron)" stroke="#14171B" stroke-width="1.5"/>',
        f'<rect x="26" y="130" width="68" height="10" rx="4" fill="url(#iron)" stroke="{GOLD_DARK}" stroke-width="1"/>',
        # flame body
        '<path d="M60 16 Q84 56 82 88 Q80 118 60 128 Q40 118 38 88 Q36 58 60 16 Z" fill="url(#flame)"/>',
        '<path d="M60 42 Q74 72 72 96 Q70 114 60 120 Q50 114 48 96 Q46 70 60 42 Z" fill="#FFE39A" opacity="0.85"/>',
        '<path d="M56 74 Q62 90 60 108 Q56 104 54 92 Q52 82 56 74 Z" fill="#FFF8DC" opacity="0.9"/>',
        # sparks
        '<circle cx="44" cy="34" r="2.4" fill="#FFD77A"/>',
        '<circle cx="78" cy="44" r="2" fill="#FFB24A"/>',
        '<circle cx="66" cy="10" r="1.8" fill="#FFE9A8"/>',
        "</svg>",
    ]
    return "\n".join(parts)


def caravan():
    # Marching royal column silhouette: spearmen, banner bearer and pack camel.
    def soldier(x, spear=True, cloak=True):
        bits = [
            f'<path d="M{x} 70 L{x+11} 70 L{x+13} 92 L{x-2} 92 Z" fill="#0D1A28"/>',
            f'<circle cx="{x+5.5}" cy="62" r="6" fill="#0D1A28"/>',
            f'<polygon points="{x+2},58 {x+5.5},44 {x+9},58" fill="#162738"/>',
        ]
        if spear:
            bits.append(f'<line x1="{x+14}" y1="22" x2="{x+14}" y2="90" stroke="#8A6A17" stroke-width="2.2"/>')
            bits.append(f'<polygon points="{x+14},16 {x+18.5},28 {x+14},25 {x+9.5},28" fill="#C9A227"/>')
        if cloak:
            bits.append(f'<path d="M{x-1} 70 Q{x-9} 84 {x-3} 92 L{x+2} 78 Z" fill="#5C101B"/>')
        return "".join(bits)

    parts = [
        '<svg xmlns="http://www.w3.org/2000/svg" width="320" height="96" viewBox="0 0 320 96">',
        # banner bearer
        '<line x1="150" y1="14" x2="150" y2="92" stroke="#8A6A17" stroke-width="2.6"/>',
        '<polygon points="150,10 162,22 150,20 138,22" fill="#C9A227"/>',
        '<path d="M150 22 L186 28 L178 40 L188 52 L150 50 Z" fill="#8E1B2A" stroke="#5C101B" stroke-width="1"/>',
        '<polygon points="163,31 167,38 163,45 159,38" fill="#E3C15C"/>',
        soldier(140, True, True),
        soldier(78, True, True),
        soldier(34, True, False),
        soldier(226, True, True),
        # pack camel silhouette with saddle
        '<path d="M258 58 Q266 44 278 46 Q286 34 296 44 Q306 48 312 58 L310 70 L302 70 L300 90 L294 90 L294 72 L274 72 L272 90 L266 90 L266 70 L256 70 Z" fill="#0D1A28"/>',
        '<path d="M276 46 Q286 36 294 46 L290 56 L280 56 Z" fill="#8E1B2A"/>',
        '<circle cx="310" cy="58" r="3.6" fill="#0D1A28"/>',
        '</svg>',
    ]
    return "\n".join(parts)



def star_icon():
    cx, cy = 32, 32
    pts = star_points(cx, cy, 28, 12, 5, -math.pi / 2)
    return "\n".join([
        '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">',
        "<defs>",
        '<linearGradient id="g" x1="0" y1="0" x2="0" y2="1">',
        f'<stop offset="0" stop-color="{GOLD_LIGHT}"/>',
        f'<stop offset="1" stop-color="{GOLD_DARK}"/>',
        "</linearGradient>",
        "</defs>",
        f'<polygon points="{pts}" fill="url(#g)" stroke="#5C4510" stroke-width="2" stroke-linejoin="round"/>',
        f'<polygon points="{star_points(cx, cy, 12, 6, 5, -math.pi / 2)}" fill="{GOLD_LIGHT}" opacity="0.55"/>',
        "</svg>",
    ])


def alliance_crest():
    # Original sun-shield crest for the seeded royal alliance.
    parts = [
        '<svg xmlns="http://www.w3.org/2000/svg" width="192" height="224" viewBox="0 0 192 224">',
        "<defs>",
        '<linearGradient id="g" x1="0" y1="0" x2="0" y2="1">',
        f'<stop offset="0" stop-color="{GOLD_LIGHT}"/>',
        f'<stop offset="0.55" stop-color="{GOLD}"/>',
        f'<stop offset="1" stop-color="{GOLD_DARK}"/>',
        "</linearGradient>",
        '<radialGradient id="t" cx="0.5" cy="0.4" r="0.65">',
        '<stop offset="0" stop-color="#2A8F93"/>',
        '<stop offset="1" stop-color="#0B3B40"/>',
        "</radialGradient>",
        "</defs>",
        # pole
        f'<rect x="5" y="8" width="8" height="208" rx="4" fill="url(#g)"/>',
        f'<circle cx="9" cy="10" r="8" fill="{GOLD_LIGHT}" stroke="{GOLD_DARK}" stroke-width="2"/>',
        f'<polygon points="9,-8 14,2 9,5 4,2" fill="{GOLD}"/>',
        # crimson banner cloth
        '<path d="M20 18 L176 18 L176 200 Q154 186 132 200 Q110 214 88 200 Q66 186 44 200 Q32 208 20 198 Z" fill="#8E1B2A" stroke="#4A0D16" stroke-width="2"/>',
        f'<path d="M20 30 L176 30 L176 38 L20 38 Z" fill="url(#g)"/>',
        f'<path d="M20 182 L176 182 L176 190 L20 190 Z" fill="{GOLD_DARK}" opacity="0.9"/>',
        # turquoise sun shield
        f'<circle cx="98" cy="98" r="54" fill="url(#t)" stroke="url(#g)" stroke-width="5"/>',
        f'<polygon points="{star_points(98, 98, 42, 17, 12)}" fill="url(#g)" stroke="{GOLD_DARK}" stroke-width="1.5"/>',
        f'<circle cx="98" cy="98" r="12" fill="#8E1B2A" stroke="{GOLD_LIGHT}" stroke-width="2.5"/>',
        # crossed swords under shield
        f'<path d="M64 142 L132 188 M132 142 L64 188" stroke="url(#g)" stroke-width="6" stroke-linecap="round"/>',
        f'<circle cx="98" cy="165" r="9" fill="{GOLD}" stroke="{GOLD_DARK}" stroke-width="2"/>',
        # tassels
        f'<path d="M20 198 L14 222" stroke="{GOLD}" stroke-width="3"/>',
        f'<path d="M176 200 L182 222" stroke="{GOLD}" stroke-width="3"/>',
        "</svg>",
    ]
    return "\n".join(parts)

if __name__ == "__main__":
    (OUT / "emblem.svg").write_text(emblem(), encoding="utf-8")
    (OUT / "divider.svg").write_text(divider(), encoding="utf-8")
    (OUT / "backdrop.svg").write_text(backdrop(), encoding="utf-8")
    (OUT / "pattern.svg").write_text(pattern(), encoding="utf-8")
    (OUT / "ember.svg").write_text(ember(), encoding="utf-8")
    (OUT / "banner.svg").write_text(banner(), encoding="utf-8")
    (OUT / "torch.svg").write_text(torch(), encoding="utf-8")
    (OUT / "caravan.svg").write_text(caravan(), encoding="utf-8")
    (OUT / "star.svg").write_text(star_icon(), encoding="utf-8")
    (OUT / "alliance_crest.svg").write_text(alliance_crest(), encoding="utf-8")
    print("wrote emblem.svg, divider.svg, backdrop.svg, pattern.svg, ember.svg, banner.svg, torch.svg, caravan.svg, star.svg, alliance_crest.svg")
