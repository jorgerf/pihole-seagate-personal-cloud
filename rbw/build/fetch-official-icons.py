#!/usr/bin/env python3
"""Generate Seagate RBW app icons from the official Pi-hole web favicon.

Source (pinned by blob SHA): pi-hole/web
  https://raw.githubusercontent.com/pi-hole/web/master/img/favicons/android-chrome-192x192.png
  git blob SHA1: 74da2e5dd84f1e25423519587659aaf7f07cc1cc

Only Python stdlib is required. Produces RGBA PNGs at 20x20, 50x50 and 80x80
in rbw/resources/icons/icon-<size>.png
"""
import binascii
import struct
import sys
import urllib.request
import zlib
from pathlib import Path

URL = "https://raw.githubusercontent.com/pi-hole/web/master/img/favicons/android-chrome-192x192.png"
EXPECTED_SHA1 = "74da2e5dd84f1e25423519587659aaf7f07cc1cc"
OUT = Path(__file__).resolve().parent.parent / "resources" / "icons"
SIZES = (20, 50, 80)


def chunk(tag, data):
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", binascii.crc32(tag + data) & 0xFFFFFFFF)


def paeth(a, b, c):
    p = a + b - c
    pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
    if pa <= pb and pa <= pc:
        return a
    return b if pb <= pc else c


def decode_png_rgba(data):
    assert data[:8] == b"\x89PNG\r\n\x1a\n", "Not a PNG"
    pos = 8
    idat = bytearray()
    palette = None
    trns = None
    width = height = bpp = color_type = None
    while pos < len(data):
        ln = struct.unpack(">I", data[pos:pos + 4])[0]
        tag = data[pos + 4:pos + 8]
        payload = data[pos + 8:pos + 8 + ln]
        pos += 12 + ln
        if tag == b"IHDR":
            width, height, depth, color_type, comp, filt, interlace = struct.unpack(">IIBBBBB", payload)
            assert depth == 8 and interlace == 0, "Only 8-bit non-interlaced PNG supported"
        elif tag == b"PLTE":
            palette = [tuple(payload[i:i + 3]) for i in range(0, len(payload), 3)]
        elif tag == b"tRNS":
            trns = list(payload)
        elif tag == b"IDAT":
            idat.extend(payload)
        elif tag == b"IEND":
            break

    channels = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[color_type]
    raw = zlib.decompress(bytes(idat))
    stride = width * channels
    out = []
    prev = bytearray(stride)
    p = 0
    for _ in range(height):
        ftype = raw[p]
        p += 1
        line = bytearray(raw[p:p + stride])
        p += stride
        for i in range(stride):
            a = line[i - channels] if i >= channels else 0
            b = prev[i]
            c = prev[i - channels] if i >= channels else 0
            if ftype == 1:
                line[i] = (line[i] + a) & 0xFF
            elif ftype == 2:
                line[i] = (line[i] + b) & 0xFF
            elif ftype == 3:
                line[i] = (line[i] + ((a + b) // 2)) & 0xFF
            elif ftype == 4:
                line[i] = (line[i] + paeth(a, b, c)) & 0xFF
            elif ftype != 0:
                raise ValueError("Unsupported PNG filter %d" % ftype)
        prev = line
        row = []
        for x in range(width):
            idx = x * channels
            if color_type == 3:
                pi = line[idx]
                r, g, b = palette[pi]
                a = trns[pi] if trns and pi < len(trns) else 255
            elif color_type == 6:
                r, g, b, a = line[idx:idx + 4]
            elif color_type == 2:
                r, g, b = line[idx:idx + 3]
                a = 255
            elif color_type == 0:
                r = g = b = line[idx]
                a = 255
            elif color_type == 4:
                r = g = b = line[idx]
                a = line[idx + 1]
            row.append((r, g, b, a))
        out.append(row)
    return width, height, out


def resize_rgba(src, size):
    sh = len(src)
    sw = len(src[0])
    out = []
    for y in range(size):
        row = []
        for x in range(size):
            # area-average sampling (supersampled box filter)
            x0, x1 = x * sw // size, max(x * sw // size + 1, (x + 1) * sw // size)
            y0, y1 = y * sh // size, max(y * sh // size + 1, (y + 1) * sh // size)
            r = g = b = a = n = 0
            for sy in range(y0, y1):
                for sx in range(x0, x1):
                    pr, pg, pb, pa = src[sy][sx]
                    wa = pa
                    r += pr * wa
                    g += pg * wa
                    b += pb * wa
                    a += wa
                    n += wa
            if n:
                row.append((r // n, g // n, b // n, a // (x1 - x0) // (y1 - y0)))
            else:
                row.append((0, 0, 0, 0))
        out.append(row)
    return out


def encode_rgba_png(rows):
    size = len(rows)
    raw = bytearray()
    for row in rows:
        raw.append(0)
        for px in row:
            raw.extend(px)
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        + chunk(b"IEND", b"")
    )


def main():
    cache = Path("/mnt/c/Users/braiz/AppData/Local/Temp/opencode/pihole-official-192.png")
    if cache.exists():
        data = cache.read_bytes()
    else:
        req = urllib.request.Request(URL, headers={"User-Agent": "pihole-seagate-personal-cloud"})
        data = urllib.request.urlopen(req, timeout=30).read()
        import hashlib
        if hashlib.sha1(data).hexdigest() != EXPECTED_SHA1:
            raise RuntimeError("Downloaded icon SHA1 does not match pinned upstream blob")
    w, h, src = decode_png_rgba(data)
    print(f"Source icon: {w}x{h}")
    OUT.mkdir(parents=True, exist_ok=True)
    for s in SIZES:
        png = encode_rgba_png(resize_rgba(src, s))
        (OUT / f"icon-{s}.png").write_bytes(png)
        print(f"icon-{s}.png: {len(png)} bytes")


if __name__ == "__main__":
    main()
