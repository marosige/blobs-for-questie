#!/usr/bin/env python3
# Cuts the blue B with its light outline out of Icons/icon.png into Icons/letter.png, for the quest log tab
# (no libraries needed).
#   python3 tools/make-letter-icon.py Icons
import struct, sys, zlib

OUT = sys.argv[1]


def read(path):
    data = open(path, "rb").read()
    pos, idat = 8, b""
    while pos < len(data):
        n, kind = struct.unpack(">I4s", data[pos:pos + 8])
        body = data[pos + 8:pos + 8 + n]
        if kind == b"IHDR":
            w, h, depth, color = struct.unpack(">IIBB", body[:10])
            assert (depth, color) == (8, 6), "expects 8-bit RGBA"
        elif kind == b"IDAT":
            idat += body
        pos += 12 + n
    raw, stride, rows, prev = zlib.decompress(idat), w * 4, [], bytes(w * 4)
    for y in range(h):
        f, line = raw[y * (stride + 1)], bytearray(raw[y * (stride + 1) + 1:(y + 1) * (stride + 1)])
        for i in range(stride):
            a = line[i - 4] if i >= 4 else 0
            b, c = prev[i], prev[i - 4] if i >= 4 else 0
            if f == 1:
                line[i] = (line[i] + a) & 255
            elif f == 2:
                line[i] = (line[i] + b) & 255
            elif f == 3:
                line[i] = (line[i] + (a + b) // 2) & 255
            elif f == 4:
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                line[i] = (line[i] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        rows.append(line)
        prev = line
    return w, h, [[tuple(r[x * 4:x * 4 + 4]) for x in range(w)] for r in rows]


def write(path, px):
    h, w = len(px), len(px[0])
    raw = b"".join(b"\0" + bytes(v for p in row for v in p) for row in px)

    def chunk(kind, body):
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))

    open(path, "wb").write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
                           + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


w, h, px = read(f"{OUT}/icon.png")


def blue(p):
    return p[3] > 128 and p[2] > p[0] + 50


def cream(p):   # 0..1: how much a pixel belongs to the light outline rather than to the brown disc
    r, g, b, _ = p
    return max(0.0, min(1.0, (r + g - 330) / 90.0))


BLUE = {(x, y) for y in range(h) for x in range(w) if blue(px[y][x])}
REACH = 7   # pixels the outline may lie away from the blue


def near(x, y):
    return any((x + dx, y + dy) in BLUE for dy in range(-REACH, REACH + 1) for dx in range(-REACH, REACH + 1)
               if dx * dx + dy * dy <= REACH * REACH)


out = [[(0, 0, 0, 0)] * w for _ in range(h)]
for y in range(h):
    for x in range(w):
        p = px[y][x]
        if (x, y) in BLUE:
            out[y][x] = p[:3] + (255,)
        elif near(x, y):
            a = cream(p)
            if a == 0 and p[2] > p[0]:   # the soft edge between the blue and the outline
                a = 1.0
            out[y][x] = p[:3] + (round(a * 255),)
write(f"{OUT}/letter.png", out)
print("ok")
