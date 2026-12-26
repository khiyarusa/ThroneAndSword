#!/usr/bin/env python3
"""Encode real client PNG frames into an animated GIF using only stdlib.

Usage: scripts/gif_from_pngs.py <frames_dir> <out.gif> [width=480] [delay_cs=9]
Frames are downscaled (nearest neighbour) and quantized to a 6x6x6 royal-friendly
web palette; no external tools or dependencies required.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from verify_screenshots import read_png  # noqa: E402


def quantize_palette():
    pal = []
    for r in range(6):
        for g in range(6):
            for b in range(6):
                pal.append((r * 51, g * 51, b * 51))
    while len(pal) < 256:
        pal.append((0, 0, 0))
    return pal[:256]


def to_indices(width, height, channels, data, target_w):
    scale = max(1, round(width / target_w))
    out_w = width // scale
    out_h = height // scale
    indices = bytearray(out_w * out_h)
    idx = 0
    for y in range(0, height - scale + 1, scale):
        row = y * width * channels
        for x in range(0, width - scale + 1, scale):
            p = row + x * channels
            r = data[p] // 51
            g = data[p + 1] // 51
            b = data[p + 2] // 51
            indices[idx] = r * 36 + g * 6 + b
            idx += 1
    return out_w, out_h, indices[:idx]


def lzw_encode(indices, min_code_size=8):
    clear = 1 << min_code_size
    end = clear + 1
    code_size = min_code_size + 1
    out = bytearray()
    bit_buf = 0
    bit_cnt = 0

    def emit(code):
        nonlocal bit_buf, bit_cnt
        bit_buf |= code << bit_cnt
        bit_cnt += code_size
        while bit_cnt >= 8:
            out.append(bit_buf & 0xFF)
            bit_buf >>= 8
            bit_cnt -= 8

    emit(clear)
    if len(indices) == 0:
        emit(end)
    else:
        table = {}
        next_code = end + 1
        prefix = indices[0]
        for k in indices[1:]:
            key = (prefix, k)
            if key in table:
                prefix = table[key]
                continue
            emit(prefix)
            if next_code >= 4096:
                emit(clear)
                table = {}
                next_code = end + 1
                code_size = min_code_size + 1
            else:
                table[key] = next_code
                next_code += 1
                if next_code > (1 << code_size) and code_size < 12:
                    code_size += 1
            prefix = k
        emit(prefix)
        emit(end)
    if bit_cnt > 0:
        out.append(bit_buf & 0xFF)
    return bytes(out)


def write_gif(frames, out_path, delay_cs):
    width, height = frames[0][0], frames[0][1]
    palette = quantize_palette()
    header = b"GIF89a"
    header += width.to_bytes(2, "little") + height.to_bytes(2, "little")
    header += bytes([0xF7, 0, 0])  # global color table, 256 entries
    pal_bytes = bytearray()
    for r, g, b in palette:
        pal_bytes += bytes([r, g, b])
    # loop forever
    netscape = b"\x21\xFF\x0BNETSCAPE2.0\x03\x01\x00\x00\x00"
    chunks = [header, bytes(pal_bytes), netscape]
    for _w, _h, indices in frames:
        gce = bytes([0x21, 0xF9, 0x04, 0x04]) + delay_cs.to_bytes(2, "little") + bytes([0, 0])
        img_desc = b"\x2C" + (0).to_bytes(2, "little") + (0).to_bytes(2, "little")
        img_desc += width.to_bytes(2, "little") + height.to_bytes(2, "little") + bytes([0])
        lzw = lzw_encode(indices)
        data = bytearray()
        for i in range(0, len(lzw), 255):
            block = lzw[i : i + 255]
            data.append(len(block))
            data += block
        data.append(0)
        chunks += [gce, img_desc, bytes([8]), bytes(data)]
    chunks.append(b"\x3B")
    Path(out_path).write_bytes(b"".join(chunks))


def main():
    if len(sys.argv) < 3:
        print(__doc__, file=sys.stderr)
        return 2
    frames_dir = Path(sys.argv[1])
    out_gif = Path(sys.argv[2])
    target_w = int(sys.argv[3]) if len(sys.argv) > 3 else 480
    delay_cs = int(sys.argv[4]) if len(sys.argv) > 4 else 9
    pngs = sorted(frames_dir.glob("frame_*.png"))
    if not pngs:
        print(f"no frames found in {frames_dir}", file=sys.stderr)
        return 1
    frames = []
    for png in pngs:
        w, h, ch, data = read_png(png)
        ow, oh, idx = to_indices(w, h, ch, data, target_w)
        frames.append((ow, oh, idx))
    out_gif.parent.mkdir(parents=True, exist_ok=True)
    write_gif(frames, out_gif, delay_cs)
    size_kb = out_gif.stat().st_size / 1024.0
    print(f"GIF_OK {out_gif} frames={len(frames)} size={frames[0][0]}x{frames[0][1]} {size_kb:.1f}KB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
