#!/usr/bin/env python3
"""Painterly post-process for the original 3D-rendered commander portraits.

Adds warm/cool royal color grade, vignette, canvas grain and directional brush
texture over the Godot 3D bust renders. Pure stdlib; deterministic.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from png_io import write_png
from verify_screenshots import read_png

ROOT = Path(__file__).resolve().parent.parent
DIR = ROOT / "client" / "assets" / "commanders"


def hashf(x, y, s=0):
    h = (x * 374761393 + y * 668265263 + s * 2147483647) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFFFFFF) / 4294967295.0


def smooth(t):
    return t * t * (3.0 - 2.0 * t)


def vnoise(x, y, period=16, seed=0):
    xi, yi = math.floor(x), math.floor(y)
    xf, yf = x - xi, y - yi
    def h(ix, iy):
        return hashf(ix % period, iy % period, seed)
    a, b, c, d = h(xi, yi), h(xi + 1, yi), h(xi, yi + 1), h(xi + 1, yi + 1)
    return (a + (b - a) * smooth(xf)) * (1 - smooth(yf)) + (c + (d - c) * smooth(xf)) * smooth(yf)


def process(name):
    src = DIR / f"{name}.png"
    w, h, ch, data = read_png(src)
    if ch != 4:
        raise SystemExit(f"{src}: expected RGBA")
    out = bytearray(w * h * 4)
    for y in range(h):
        for x in range(w):
            i = (y * w + x) * 4
            r, g, b = data[i] / 255.0, data[i + 1] / 255.0, data[i + 2] / 255.0
            # royal color grade: deeper shadows, warm highlights, slight teal shadows
            lum = 0.299 * r + 0.587 * g + 0.114 * b
            r = r * (0.94 + 0.12 * lum) + 0.02 * lum
            g = g * (0.95 + 0.08 * lum)
            b = b * (0.92 + 0.02 * lum) + 0.025 * (1.0 - lum)
            # S-curve contrast
            for_ch = []
            for c in (r, g, b):
                c = max(0.0, min(1.0, c))
                c = c * c * (3.0 - 2.0 * c) * 0.35 + c * 0.65
                for_ch.append(c)
            r, g, b = for_ch
            # directional brush strokes + canvas grain
            u, v = x / w, y / h
            stroke = vnoise(u * 34.0 + v * 12.0, v * 90.0, 32, 11)
            stroke2 = vnoise(u * 70.0 - v * 24.0, v * 50.0 + 9.0, 32, 23)
            brush = (stroke - 0.5) * 0.07 + (stroke2 - 0.5) * 0.04
            grain = (hashf(x, y, 3) - 0.5) * 0.035
            k = 1.0 + brush + grain
            r, g, b = r * k, g * k, b * k
            # vignette + warm rim at upper left
            dx, dy = (u - 0.5) * 1.02, (v - 0.5) * 1.10
            vig = 1.0 - 0.42 * max(0.0, min(1.0, (math.sqrt(dx * dx + dy * dy) - 0.34) / 0.45)) ** 1.4
            r, g, b = r * vig, g * vig, b * vig
            rim = max(0.0, 1.0 - math.sqrt((u - 0.18) ** 2 + (v - 0.22) ** 2) / 0.55) * 0.07
            r += rim * 1.0
            g += rim * 0.78
            b += rim * 0.40
            out[i] = int(max(0, min(255, round(r * 255))))
            out[i + 1] = int(max(0, min(255, round(g * 255))))
            out[i + 2] = int(max(0, min(255, round(b * 255))))
            out[i + 3] = 255
    write_png(src, w, h, out)
    print(f"portrait post-processed: {name}.png")


def main():
    for name in ["ardeshir", "shapur", "farrokh", "kianoush"]:
        process(name)


if __name__ == "__main__":
    main()
