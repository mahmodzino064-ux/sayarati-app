#!/usr/bin/env python3
"""يولّد أيقونة التطبيق (PNG) بدون أي مكتبات خارجية."""
import math
import pathlib
import struct
import zlib

OUT = pathlib.Path(__file__).resolve().parent.parent / "assets" / "icon"
SIZE = 1024
SS = 2  # supersampling
BG = (14, 124, 102)  # kSeed
WHITE = (255, 255, 255)


def rounded_rect(x, y, cx, cy, hw, hh, r):
    dx = abs(x - cx) - (hw - r)
    dy = abs(y - cy) - (hh - r)
    dx = max(dx, 0.0)
    dy = max(dy, 0.0)
    return dx * dx + dy * dy <= r * r


def circle(x, y, cx, cy, r):
    return (x - cx) ** 2 + (y - cy) ** 2 <= r * r


def car_mask(x, y, scale, cx=512.0, cy=512.0):
    """شكل سيارة مبسط: جسم + مقصورة + عجلتان."""
    # تحويل إلى إحداثيات التصميم 1024 ثم التكبير/التصغير
    u = (x - cx) / scale + 512.0
    v = (y - cy) / scale + 512.0

    # المقصورة (سقف مستدير)
    cabin = rounded_rect(u, v, 512, 470, 168, 120, 74)
    # الجسم
    body = rounded_rect(u, v, 512, 620, 330, 92, 72)
    # مقدمة ومؤخرة مستديرتان قليلاً (امتداد)
    if cabin or body:
        return "body"
    # العجلات
    for wx in (352.0, 672.0):
        if circle(u, v, wx, 704.0, 82.0):
            if circle(u, v, wx, 704.0, 34.0):
                return "hub"
            return "wheel"
    return None


def render(scale, with_bg):
    hi = SIZE * SS
    # نصف دقة عالية
    rows = []
    ss2 = SS * SS
    for py in range(hi):
        row = bytearray()
        y = (py + 0.5) * (SIZE / hi)
        for px in range(hi):
            x = (px + 0.5) * (SIZE / hi)
            r = g = b = a = 0
            for sy in range(SS):
                for sx in range(SS):
                    sx_ = x + (sx + 0.5) / SS * (SIZE / hi)
                    sy_ = y + (sy + 0.5) / SS * (SIZE / hi)
                    part = car_mask(sx_, sy_, scale)
                    if part in ("body", "wheel"):
                        r += WHITE[0]
                        g += WHITE[1]
                        b += WHITE[2]
                        a += 255
                    elif part == "hub":
                        if with_bg:
                            r += BG[0]
                            g += BG[1]
                            b += BG[2]
                            a += 255
                        # else: شفاف = فتحة
                    elif with_bg:
                        r += BG[0]
                        g += BG[1]
                        b += BG[2]
                        a += 255
            if a == 0:
                row += b"\x00\x00\x00\x00"
            else:
                n = ss2
                row += bytes(
                    (min(255, round(r / n)), min(255, round(g / n)), min(255, round(b / n)), min(255, round(a / n)))
                )
        rows.append(bytes(row))

    # تصغير 2x (box filter)
    out_rows = []
    for py in range(SIZE):
        row = bytearray()
        r1 = rows[py * 2]
        r2 = rows[py * 2 + 1]
        for px in range(SIZE):
            for c in range(4):
                s = r1[(px * 2) * 4 + c] + r1[(px * 2 + 1) * 4 + c]
                s += r2[(px * 2) * 4 + c] + r2[(px * 2 + 1) * 4 + c]
                row.append(s // 4)
        out_rows.append(bytes(row))
    return out_rows


def write_png(path, rows):
    raw = b"".join(b"\x00" + r for r in rows)

    def chunk(tag, data):
        c = tag + data
        return struct.pack(">I", len(data)) + c + struct.pack(">I", zlib.crc32(c) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 6, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9))
    png += chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)
    print(path, len(png), "bytes")


if __name__ == "__main__":
    write_png(OUT / "icon.png", render(scale=0.92, with_bg=True))
    write_png(OUT / "icon_fg.png", render(scale=0.72, with_bg=False))
