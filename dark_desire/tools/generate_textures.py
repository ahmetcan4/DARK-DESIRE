#!/usr/bin/env python3
"""
DARK DESIRE — Procedural Tileable Ground Texture Generator
Generates crisp 256x256 PNG textures using Python zlib/struct for distinct world floors.
"""

import os
import struct
import zlib

OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "materials")


def write_png(path, w, h, pixels):
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        for x in range(w):
            r, g, b = pixels[y * w + x]
            raw.extend((max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b))))
    compressed = zlib.compress(bytes(raw), 6)

    def chunk(tag, data):
        return struct.pack("!I", len(data)) + tag + data + struct.pack("!I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack("!2I5B", w, h, 8, 2, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", compressed) + chunk(b"IEND", b"")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(png)


def make_tile(path, base_rgb, mortar_rgb, accent_rgb, step=32, accent_ring=False):
    w, h = 256, 256
    pix = []
    for y in range(h):
        for x in range(w):
            gx, gy = x % step, y % step
            edge = (gx < 2 or gy < 2)
            noise = ((x * 37 + y * 17) % 13) - 6
            if edge:
                col = mortar_rgb
            elif accent_ring and ((x - 128) ** 2 + (y - 128) ** 2 in range(5200, 5800)):
                col = accent_rgb
            else:
                col = (base_rgb[0] + noise, base_rgb[1] + noise, base_rgb[2] + noise)
            pix.append(col)
    write_png(path, w, h, pix)


def main():
    make_tile(os.path.join(OUT_DIR, "floor_hub.png"), (42, 24, 46), (22, 12, 28), (195, 45, 95), 32, True)
    make_tile(os.path.join(OUT_DIR, "floor_city.png"), (44, 34, 38), (22, 16, 18), (180, 50, 40), 32, False)
    make_tile(os.path.join(OUT_DIR, "floor_temple.png"), (64, 60, 74), (36, 32, 44), (215, 175, 70), 64, True)
    make_tile(os.path.join(OUT_DIR, "floor_forest.png"), (26, 42, 32), (16, 26, 20), (80, 195, 110), 48, False)
    make_tile(os.path.join(OUT_DIR, "floor_dungeon.png"), (34, 42, 56), (18, 22, 32), (65, 185, 235), 32, False)
    make_tile(os.path.join(OUT_DIR, "floor_castle.png"), (32, 18, 38), (16, 8, 22), (210, 45, 165), 32, True)
    print("Generated 6 tileable PNG ground textures.")


if __name__ == "__main__":
    main()
