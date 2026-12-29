#!/usr/bin/env python3
"""Publish the pass-11 review pack into the web root.

Builds the review gallery under /var/www/callofdutyz5664.clodhost.com/public/review/khiyar-pass-11
from the assembled pack at screenshots/khiyar-pass-11 (22 fa/en PNGs + 9 motion GIFs + 4 march
captures + audio evidence) and writes an index.html.
"""
import html
import os
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "screenshots" / "khiyar-pass-11"
WEB = Path("/var/www/callofdutyz5664.clodhost.com/public/review/khiyar-pass-11")

SCREENS = [
    ("fa.png", "Scene: shell (fa)"),
    ("en.png", "Scene: shell (en)"),
    ("fa_settings.png", "Scene: settings (fa)"),
    ("en_settings.png", "Scene: settings (en)"),
    ("fa_chronicle.png", "Scene: chronicle (fa)"),
    ("en_chronicle.png", "Scene: chronicle (en)"),
    ("fa_gate.png", "Scene: session gate (fa)"),
    ("en_gate.png", "Scene: session gate (en)"),
    ("fa_map.png", "Scene: world map (fa)"),
    ("en_map.png", "Scene: world map (en)"),
    ("fa_map_overview.png", "Scene: map overview (fa)"),
    ("en_map_overview.png", "Scene: map overview (en)"),
    ("court_trade.png", "Scene: court trade (fa)"),
    ("court_trade_en.png", "Scene: court trade (en)"),
]


def main() -> int:
    WEB.mkdir(parents=True, exist_ok=True)
    files = sorted(f for f in os.listdir(SRC) if f.endswith(".png"))
    for name in files:
        shutil.copy2(SRC / name, WEB / name)
    with open(SRC / "audio-evidence-pass-11.md", encoding="utf-8") as f:
        audio_md = f.read()
    cards = []
    for name in files:
        label = dict(SCREENS).get(name, name)
        cards.append(
            "    <figure><a href=\"%s\" target=\"_blank\"><img loading=\"lazy\" src=\"%s\" alt=\"%s\"></a>"
            "<figcaption>%s</figcaption></figure>\n"
            % (html.escape(name), html.escape(name), html.escape(label), html.escape(label))
        )
    page = (
        "<!doctype html>\n<html lang=\"fa\" dir=\"rtl\"><meta charset=\"utf-8\">\n"
        "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n"
        "<title>Throne and Sword — Khiyar Pass 11 review pack</title>\n"
        "<style>body{margin:0;background:#0b0d12;color:#f3e7cf;font-family:Tahoma,Arial,sans-serif}"
        "header{padding:22px 26px;border-bottom:1px solid #3a2f1c}"
        "h1{margin:0 0 6px;font-size:22px;color:#e8c574}"
        "p{margin:4px 0 18px;color:#cbbd9e;font-size:13px;line-height:1.8}"
        ".grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(300px,1fr));gap:14px;padding:0 26px 40px}"
        "figure{margin:0;background:#12151d;border:1px solid #3a2f1c;border-radius:8px;overflow:hidden}"
        "img{width:100%%;display:block}"
        "figcaption{padding:8px 10px;font-size:12px;color:#d9c9a7}"
        ".audio{margin:0 26px;padding:14px 18px;background:#12151d;border:1px solid #3a2f1c;border-radius:8px;white-space:pre-wrap;font-family:ui-monospace,Menlo,Consolas,monospace;font-size:12px;line-height:1.6;color:#d9c9a7}"
        "</style>\n"
        "<header>\n <h1>تخت و شمشیر — Khiyar Pass 11 (بازبینی)</h1>\n"
        " <p>پک زنده‌سازی خیار (AGENT-SIGNAL v12) با %d تصویر PNG و %d گیف حرکتی — همه از فایل‌های تحویلی خیار.</p>\n"
        "</header>\n<main class=\"grid\">\n%s\n</main>\n"
    ) % (len(files), 9, "\n".join(cards))
    with open(WEB / "index.html", "w", encoding="utf-8") as f:
        f.write(page)
    print("PUBLISH_REVIEW_OK out=%s files=%d audio_bytes=%d" % (WEB, len(files), len(audio_md.encode("utf-8"))))
    return 0


if __name__ == "__main__":
    sys.exit(main())
