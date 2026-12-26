#!/usr/bin/env python3
"""Golden screenshot regression check (pure stdlib PNG reader).

Usage: scripts/verify_screenshots.py <actual_dir> <golden_dir>
Fails if a screenshot is missing, wrong size, blank, or drifts from golden.
"""
import struct
import sys
import zlib
from pathlib import Path

WIDTH, HEIGHT = 1280, 720
MAX_MEAN_DIFF = 4.0
MAX_CHANGED_RATIO = 0.12
MIN_STDDEV = 3.0


def read_png(path: Path):
    data = path.read_bytes()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError(f"{path}: not a PNG")
    pos = 8
    width = height = bit_depth = color_type = None
    idat = bytearray()
    while pos < len(data):
        (length,) = struct.unpack(">I", data[pos : pos + 4])
        ctype = data[pos + 4 : pos + 8]
        chunk = data[pos + 8 : pos + 8 + length]
        pos += 12 + length
        if ctype == b"IHDR":
            width, height, bit_depth, color_type, _, _, interlace = struct.unpack(">IIBBBBB", chunk)
            if bit_depth != 8 or interlace != 0:
                raise ValueError(f"{path}: unsupported PNG format")
        elif ctype == b"IDAT":
            idat += chunk
        elif ctype == b"IEND":
            break
    channels = {0: 1, 2: 3, 4: 2, 6: 4}.get(color_type)
    if channels is None:
        raise ValueError(f"{path}: unsupported color type {color_type}")
    raw = zlib.decompress(bytes(idat))
    stride = width * channels
    out = bytearray(height * stride)
    prev = bytearray(stride)
    idx = 0
    for y in range(height):
        ftype = raw[idx]
        idx += 1
        line = bytearray(raw[idx : idx + stride])
        idx += stride
        if ftype == 1:
            for i in range(channels, stride):
                line[i] = (line[i] + line[i - channels]) & 0xFF
        elif ftype == 2:
            for i in range(stride):
                line[i] = (line[i] + prev[i]) & 0xFF
        elif ftype == 3:
            for i in range(stride):
                left = line[i - channels] if i >= channels else 0
                line[i] = (line[i] + ((left + prev[i]) >> 1)) & 0xFF
        elif ftype == 4:
            for i in range(stride):
                a = line[i - channels] if i >= channels else 0
                b = prev[i]
                c = prev[i - channels] if i >= channels else 0
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                pred = a if pa <= pb and pa <= pc else (b if pb <= pc else c)
                line[i] = (line[i] + pred) & 0xFF
        elif ftype != 0:
            raise ValueError(f"{path}: bad PNG filter {ftype}")
        out[y * stride : (y + 1) * stride] = line
        prev = line
    return width, height, channels, bytes(out)


def verify(actual_dir: Path, golden_dir: Path, names):
    failures = []
    for name in names:
        actual_path = actual_dir / name
        golden_path = golden_dir / name
        if not actual_path.exists():
            failures.append(f"missing actual screenshot: {name}")
            continue
        if not golden_path.exists():
            failures.append(f"missing golden screenshot: {name}")
            continue
        w, h, ch, a = read_png(actual_path)
        gw, gh, gch, g = read_png(golden_path)
        if (w, h) != (WIDTH, HEIGHT):
            failures.append(f"{name}: size {w}x{h}, expected {WIDTH}x{HEIGHT}")
            continue
        if (gw, gh) != (w, h) or gch != ch:
            failures.append(f"{name}: golden format mismatch")
            continue
        # Non-blank check: luminance standard deviation on a sample grid
        n = len(a)
        step = ch * 37
        samples = list(a[::step])
        mean = sum(samples) / len(samples)
        var = sum((s - mean) ** 2 for s in samples) / len(samples)
        if var ** 0.5 < MIN_STDDEV:
            failures.append(f"{name}: screenshot looks blank")
        total = 0
        changed = 0
        pixels = w * h
        for i in range(0, n, ch):
            d = abs(a[i] - g[i]) + abs(a[i + 1] - g[i + 1]) + abs(a[i + 2] - g[i + 2])
            total += d
            if d > 72:
                changed += 1
        mean_diff = total / (pixels * 3)
        changed_ratio = changed / pixels
        status = "OK" if mean_diff <= MAX_MEAN_DIFF and changed_ratio <= MAX_CHANGED_RATIO else "DRIFT"
        print(f"{name}: {w}x{h} mean_diff={mean_diff:.3f} changed={changed_ratio * 100:.2f}% {status}")
        if status != "OK":
            failures.append(
                f"{name}: visual drift mean_diff={mean_diff:.3f} changed={changed_ratio * 100:.2f}%"
            )
    if failures:
        for f in failures:
            print(f"FAIL: {f}", file=sys.stderr)
        return 1
    return 0


def main():
    if len(sys.argv) < 3:
        print(__doc__, file=sys.stderr)
        return 2
    actual_dir = Path(sys.argv[1])
    golden_dir = Path(sys.argv[2])
    if len(sys.argv) > 3:
        names = sys.argv[3:]
    else:
        names = ["fa.png", "en.png", "fa_settings.png", "en_settings.png"]
    return verify(actual_dir, golden_dir, names)


if __name__ == "__main__":
    sys.exit(main())
