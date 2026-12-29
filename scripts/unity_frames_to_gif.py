#!/usr/bin/env python3
"""Assemble a motion GIF from the Unity capture frame sequence.

Usage: unity_frames_to_gif.py <frames_dir> <out.gif> [fps=10] [max_width=960]
Frames are the `frame_000.png ...` files written by KhiyarCapture.Motion.
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image


def main() -> int:
    if len(sys.argv) < 3:
        print("usage: unity_frames_to_gif.py <frames_dir> <out.gif> [fps] [max_width]")
        return 2
    frames_dir = Path(sys.argv[1])
    out = Path(sys.argv[2])
    fps = float(sys.argv[3]) if len(sys.argv) > 3 else 10.0
    max_width = int(sys.argv[4]) if len(sys.argv) > 4 else 960
    files = sorted(frames_dir.glob("frame_*.png"))
    if not files:
        print(f"no frames in {frames_dir}")
        return 1
    frames = []
    for f in files:
        im = Image.open(f).convert("RGB")
        if im.width > max_width:
            im = im.resize((max_width, int(round(im.height * max_width / im.width))), Image.LANCZOS)
        # palette-quantise for a compact GIF
        frames.append(im.convert("P", palette=Image.ADAPTIVE, colors=192))
    out.parent.mkdir(parents=True, exist_ok=True)
    frames[0].save(out, save_all=True, append_images=frames[1:], duration=int(round(1000 / fps)), loop=0, optimize=True)
    print(f"{out}: {len(frames)} frames, {out.stat().st_size // 1024} KB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
