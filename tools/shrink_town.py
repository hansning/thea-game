#!/usr/bin/env python3
"""Shrink Bramblewick's buildings to the mockups' scale (Hans, 2026-12-15).

ChatGPT's building paintings are taller and chunkier than Gemini's, so on the
old footprints they towered over Thea. Each building patch in src/map.lua
VILLAGE is cut to about 60% each way, kept against its nearest street (so
front doors stay on the sidewalk), and the freed tiles become lawn. The
"more" buildings in data/village.lua are found by their top-left tile, so
their "at" is moved to match. Run once: python3 tools/shrink_town.py
"""
import re

SCALE = 0.6
KEEP = {"7"}        # the church keeps its size (tall, on its hill)
STREET = set("cs")

src = open("src/map.lua").read()
a = src.index("local VILLAGE = {")
b = src.index("\n}", a)
block = src[a:b]
rows = re.findall(r'"([^"]*)"', block)
g = [list(r) for r in rows]
H, W = len(g), len(g[0])

import math
base = {}
for m in re.finditer(r"(\w+)\s*=\s*\{ base = \{ ([\d, ]+) \}", open("data/building_base.lua").read()):
    lx, ly, fx, fy, rx, ry = map(int, m.group(2).split(","))
    base[m.group(1)] = (math.hypot(fx - lx, fy - ly), math.hypot(rx - fx, ry - fy))
vtext = open("data/village.lua").read()
digit_art, more_art = {}, {}
for m in re.finditer(r"\[(\d)\] = \{[^\n]*?art = \"(\w+)\"(, art_flip = true)?", vtext):
    digit_art[m.group(1)] = (m.group(2), bool(m.group(3)))
for m in re.finditer(r"at = \{ (\d+), (\d+) \}, art = \"(\w+)\"(, art_flip = true)?", vtext):
    more_art[(int(m.group(1)), int(m.group(2)))] = (m.group(3), bool(m.group(4)))

seen = set()
moves = {}           # old top-left (col, row), 1-based -> new top-left
for r in range(H):
    for c in range(W):
        ch = g[r][c]
        if (c, r) in seen or not (ch.isdigit() or ch == "&"):
            continue
        # this building's patch (same letter, connected)
        stack, cells = [(c, r)], []
        seen.add((c, r))
        while stack:
            x, y = stack.pop(); cells.append((x, y))
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < W and 0 <= ny < H and (nx, ny) not in seen and g[ny][nx] == ch:
                    seen.add((nx, ny)); stack.append((nx, ny))
        x1 = min(x for x, _ in cells); x2 = max(x for x, _ in cells)
        y1 = min(y for _, y in cells); y2 = max(y for _, y in cells)
        w, h = x2 - x1 + 1, y2 - y1 + 1
        if ch in KEEP or w * h <= 6:
            continue
        art = digit_art.get(ch) if ch != "&" else more_art.get((x1 + 1, y1 + 1))
        total = max(4, round((w + h) * SCALE))      # left wall + right wall, in tiles
        if art and art[0] in base:
            L, R = base[art[0]]
            if art[1]:
                L, R = R, L                          # mirrored: the walls swap
            nw = max(2, min(total - 2, round(total * L / (L + R))))
            nh = total - nw
        else:
            nw, nh = max(2, round(w * SCALE)), max(2, round(h * SCALE))
        nw, nh = min(nw, w), min(nh, h)
        def street_dist(dx, dy):
            for d in range(1, 4):
                xs = range(x1, x2 + 1) if dy else [x2 + d if dx > 0 else x1 - d]
                ys = range(y1, y2 + 1) if dx else [y2 + d if dy > 0 else y1 - d]
                for xx in xs:
                    for yy in ys:
                        if 0 <= xx < W and 0 <= yy < H and g[yy][xx] in STREET:
                            return d
            return 9
        up, down, left, right = street_dist(0, -1), street_dist(0, 1), street_dist(-1, 0), street_dist(1, 0)
        ny1 = y1 if up < down else (y2 - nh + 1 if down < up else y1 + (h - nh) // 2)
        nx1 = x1 if left < right and left < 3 else (x2 - nw + 1 if right < left and right < 3 else x1 + (w - nw) // 2)
        for x, y in cells:
            g[y][x] = "l"
        for y in range(ny1, ny1 + nh):
            for x in range(nx1, nx1 + nw):
                g[y][x] = ch
        if ch == "&":
            moves[(x1 + 1, y1 + 1)] = (nx1 + 1, ny1 + 1)
        print(ch, (x1 + 1, y1 + 1), f"{w}x{h} -> {nw}x{nh} at", (nx1 + 1, ny1 + 1))

new_rows = ["".join(r) for r in g]
for old, new in zip(rows, new_rows):
    block = block.replace('"' + old + '"', '"' + new + '"', 1)
src = src[:a] + block + src[b:]
open("src/map.lua", "w").write(src)

v = open("data/village.lua").read()
def fix(m):
    key = (int(m.group(1)), int(m.group(2)))
    if key in moves:
        return "at = { %d, %d }" % moves[key]
    return m.group(0)
v = re.sub(r"at = \{ (\d+), (\d+) \}", fix, v)
open("data/village.lua", "w").write(v)
print(len(moves), "more-buildings moved")
