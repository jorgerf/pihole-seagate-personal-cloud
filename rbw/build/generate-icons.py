#!/usr/bin/env python3
"""Generate placeholder Pi-hole-style app icons (20/50/80 PNG) without external deps.

Draws a dark rounded square with a white pi symbol and a small red "hole" dot.
Replace these with official Pi-hole artwork for a public release if desired.
"""
import binascii
import struct
import zlib
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "resources" / "icons"


def chunk(tag, data):
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", binascii.crc32(tag + data) & 0xFFFFFFFF)


def make_icon(size):
    ss = 4  # supersampling
    w = h = size * ss
    bg = (11, 22, 34, 255)
    fg = (240, 244, 248, 255)
    accent = (220, 40, 70, 255)

    pixels = [[bg for _ in range(w)] for _ in range(h)]

    def rect(x0, y0, x1, y1, color):
        for y in range(max(0, int(y0)), min(h, int(y1))):
            for x in range(max(0, int(x0)), min(w, int(x1))):
                pixels[y][x] = color

    def circle(cx, cy, r, color):
        r2 = r * r
        for y in range(max(0, int(cy - r)), min(h, int(cy + r) + 1)):
            for x in range(max(0, int(cx - r)), min(w, int(cx + r) + 1)):
                if (x - cx) ** 2 + (y - cy) ** 2 <= r2:
                    pixels[y][x] = color

    # rounded-square border
    border = 1 * ss
    rect(border, border, w - border, h - border, (32, 54, 76, 255))
    rect(2 * border, 2 * border, w - 2 * border, h - 2 * border, bg)

    # pi symbol: top bar + two legs
    bar_y = h * 0.30
    bar_h = max(1.2 * ss, h * 0.055)
    bar_x0, bar_x1 = w * 0.18, w * 0.82
    rect(bar_x0, bar_y, bar_x1, bar_y + bar_h, fg)

    leg_w = max(1.2 * ss, w * 0.085)
    leg_top, leg_bot = bar_y, h * 0.72
    rect(w * 0.30 - leg_w / 2, leg_top, w * 0.30 + leg_w / 2, leg_bot, fg)
    rect(w * 0.70 - leg_w / 2, leg_top, w * 0.70 + leg_w / 2, leg_bot, fg)
    # small serif feet
    rect(w * 0.30 - leg_w * 0.9, leg_bot - bar_h * 0.6, w * 0.30 + leg_w * 0.2, leg_bot, fg)
    rect(w * 0.70 - leg_w * 0.2, leg_bot - bar_h * 0.6, w * 0.70 + leg_w * 0.9, leg_bot, fg)

    # red "hole" dot
    circle(w * 0.50, h * 0.80, max(ss, h * 0.055), accent)

    # downsample (box filter)
    raw = bytearray()
    for y in range(size):
        raw.append(0)
        for x in range(size):
            r = g = b = a = 0
            for dy in range(ss):
                for dx in range(ss):
                    pr, pg, pb, pa = pixels[y * ss + dy][x * ss + dx]
                    r += pr
                    g += pg
                    b += pb
                    a += pa
            n = ss * ss
            raw.extend((r // n, g // n, b // n, a // n))

    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        + chunk(b"IEND", b"")
    )


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for s in (20, 50, 80):
        (OUT / f"icon-{s}.png").write_bytes(make_icon(s))
        print(f"icon-{s}.png: {(OUT / f'icon-{s}.png').stat().st_size} bytes")


if __name__ == "__main__":
    main()
