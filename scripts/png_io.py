"""Small stdlib-only PNG reader/writer helpers for procedural original art."""
import struct
import zlib
from pathlib import Path


def write_png(path, width, height, rgba):
    """Write an 8-bit RGBA PNG from a bytes/bytearray of length width*height*4."""
    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)
        raw += rgba[y * stride : (y + 1) * stride]

    def chunk(kind, payload):
        c = struct.pack(">I", len(payload)) + kind + payload
        c += struct.pack(">I", zlib.crc32(kind + payload) & 0xFFFFFFFF)
        return c

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 6))
    png += chunk(b"IEND", b"")
    Path(path).parent.mkdir(parents=True, exist_ok=True)
    Path(path).write_bytes(png)


def new_rgba(width, height, color=(0, 0, 0, 0)):
    return bytearray(bytes(color) * (width * height))


def blend_pixel(buf, width, x, y, r, g, b, a):
    """Alpha-over a straight-alpha RGBA pixel."""
    if x < 0 or y < 0:
        return
    i = (y * width + x) * 4
    if i < 0 or i + 4 > len(buf):
        return
    sa = a / 255.0
    da = buf[i + 3] / 255.0
    out_a = sa + da * (1.0 - sa)
    if out_a <= 0.0:
        buf[i : i + 4] = b"\x00\x00\x00\x00"
        return
    for k, sc in enumerate((r, g, b)):
        dc = buf[i + k]
        buf[i + k] = int(max(0, min(255, round((sc * sa + dc * da * (1.0 - sa)) / out_a))))
    buf[i + 3] = int(max(0, min(255, round(out_a * 255))))


def blit(dst, dw, src, sw, sh, ox, oy):
    for y in range(sh):
        dy = oy + y
        if dy < 0:
            continue
        row_s = y * sw * 4
        row_d = (dy * dw + ox) * 4
        if row_d < 0 or row_d + sw * 4 > len(dst):
            continue
        seg = src[row_s : row_s + sw * 4]
        # straight alpha over
        for x in range(sw):
            a = seg[x * 4 + 3]
            if a == 0:
                continue
            di = row_d + x * 4
            da = dst[di + 3] / 255.0
            sa = a / 255.0
            oa = sa + da * (1.0 - sa)
            if oa <= 0:
                continue
            for k in range(3):
                dst[di + k] = int(
                    max(
                        0,
                        min(
                            255,
                            round(
                                (seg[x * 4 + k] * sa + dst[di + k] * da * (1.0 - sa))
                                / oa
                            ),
                        ),
                    )
                )
            dst[di + 3] = int(round(oa * 255))
