"""Generate original procedural particle sprites for the live Godot 3D scene.

All pixels are computed from city-scene equations (no third-party art).
Outputs: client/assets/3d/{soft_circle,smoke_puff,flame_puff,spark_glint}.png
Recorded in SOURCES.md before use.
"""
from pathlib import Path
import math
import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "client" / "assets" / "3d"
OUT.mkdir(parents=True, exist_ok=True)


def save(name, arr):
    arr = np.clip(arr, 0, 255).astype(np.uint8)
    Image.fromarray(arr, "RGBA").save(OUT / name)
    print("wrote", OUT / name)


def soft_circle(size=64):
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    cx = cy = (size - 1) * 0.5
    d = np.sqrt((x - cx) ** 2 + (y - cy) ** 2) / (size * 0.5)
    a = np.clip(1.0 - d, 0.0, 1.0) ** 2.2
    out = np.zeros((size, size, 4), np.float32)
    out[..., 0:3] = 255
    out[..., 3] = a * 255
    save("soft_circle.png", out)


def smoke_puff(size=96):
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    cx = cy = (size - 1) * 0.5
    dx = (x - cx) / (size * 0.5)
    dy = (y - cy) / (size * 0.5)
    # lumpy billow from layered low-frequency sine blobs
    ang = np.arctan2(dy, dx)
    r = np.sqrt(dx * dx + dy * dy)
    wob = 0.14 * np.sin(ang * 3.0 + 1.7) + 0.09 * np.sin(ang * 5.0 - 0.6) + 0.05 * np.sin(ang * 8.0 + 2.2)
    rr = r / (1.0 + wob)
    a = np.clip(1.0 - rr, 0.0, 1.0) ** 1.7
    shade = 0.72 + 0.22 * np.clip(1.0 - rr, 0.0, 1.0) + 0.06 * np.sin(x * 0.41 + y * 0.37)
    out = np.zeros((size, size, 4), np.float32)
    out[..., 0] = 236 * shade
    out[..., 1] = 226 * shade
    out[..., 2] = 214 * shade
    out[..., 3] = a * 255
    save("smoke_puff.png", out)


def flame_puff(size=96):
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    cx = (size - 1) * 0.5
    dx = (x - cx) / (size * 0.5)
    dy = (y - (size - 1) * 0.62) / (size * 0.5)
    # teardrop: wide at base, tapering upward
    taper = np.clip(1.0 - np.clip(-dy, 0.0, 1.0) * 0.85, 0.12, 1.0)
    r = np.sqrt((dx / taper) ** 2 + (dy * 0.82) ** 2)
    core = np.clip(1.0 - r * 1.6, 0.0, 1.0)
    outer = np.clip(1.0 - r, 0.0, 1.0) ** 1.5
    out = np.zeros((size, size, 4), np.float32)
    out[..., 0] = 255
    out[..., 1] = 120 + 130 * core
    out[..., 2] = 30 + 120 * core ** 2
    out[..., 3] = outer * 255
    save("flame_puff.png", out)


def spark_glint(size=64):
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    cx = cy = (size - 1) * 0.5
    dx = (x - cx) / (size * 0.5)
    dy = (y - cy) / (size * 0.5)
    r = np.sqrt(dx * dx + dy * dy)
    core = np.clip(1.0 - r * 2.4, 0.0, 1.0) ** 2
    ray = np.clip(1.0 - np.abs(dx) * 6.0, 0.0, 1.0) * np.clip(1.0 - np.abs(dy) * 1.1, 0.0, 1.0)
    ray2 = np.clip(1.0 - np.abs(dy) * 6.0, 0.0, 1.0) * np.clip(1.0 - np.abs(dx) * 1.1, 0.0, 1.0)
    a = np.clip(core + (ray + ray2) * 0.75, 0.0, 1.0)
    out = np.zeros((size, size, 4), np.float32)
    out[..., 0] = 255
    out[..., 1] = 226
    out[..., 2] = 140
    out[..., 3] = a * 255
    save("spark_glint.png", out)


if __name__ == "__main__":
    soft_circle()
    smoke_puff()
    flame_puff()
    spark_glint()
