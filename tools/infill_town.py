#!/usr/bin/env python3
"""Fill Bramblewick's empty lots with cottages (Hans, 2026-12-15).

After tools/shrink_town.py the town had lawn where the old big buildings
stood. This finds free lots beside a street (all lawn, with a lawn or street
ring round them, no villager spot inside) and puts a small cottage on each:
an "&" patch in src/map.lua VILLAGE plus an entry in data/village.lua "more".
Run once: python3 tools/infill_town.py
"""
import math
import re

LIMIT = 16
ARTS = ["house_deck", "house_awning", "cottage_sign", "house_red", "shop_twostorey"]
CLOSED = [
    "A cottage. Herbs dry in bunches by the door.",
    "A cottage. A cat watches from the windowsill.",
    "A house. Someone's practising the fiddle inside, badly.",
    "A cottage. Muddy boots wait on the step.",
    "A house. The smell of fresh bread drifts out.",
    "A cottage. Seed trays line the window ledge.",
    "A house. Wind chimes made of old spoons tinkle by the door.",
    "A cottage. Nobody answers, but the kettle's whistling.",
]

src = open("src/map.lua").read()
a = src.index("local VILLAGE = {")
b = src.index("\n}", a)
block = src[a:b]
rows = re.findall(r'"([^"]*)"', block)
g = [list(r) for r in rows]
H, W = len(g), len(g[0])

base = {}
for m in re.finditer(r"(\w+)\s*=\s*\{ base = \{ ([\d, ]+) \}", open("data/building_base.lua").read()):
    lx, ly, fx, fy, rx, ry = map(int, m.group(2).split(","))
    base[m.group(1)] = (math.hypot(fx - lx, fy - ly), math.hypot(rx - fx, ry - fy))

# villager spots (columns and rows from the village's top row, as tiles)
spots = set()
for m in re.finditer(r"\{ (\d+\.?\d*), (\d+\.?\d*) \}", open("data/villagers.lua").read()):
    x, y = float(m.group(1)), float(m.group(2))
    spots.add((int(x), int(y)))      # 0-based tile

OK_RING = set("l*cs")
placed = []
n = 0
for r in range(1, H - 1):
    for c in range(1, W - 1):
        if n >= LIMIT:
            break
        art = ARTS[n % len(ARTS)]
        flip = (n // len(ARTS)) % 2 == 1
        L, R = base[art]
        if flip:
            L, R = R, L
        w = 3 if L >= R else 2
        h = 5 - w
        if r + h >= H - 1 or c + w >= W - 1:
            continue
        cells = [(x, y) for y in range(r, r + h) for x in range(c, c + w)]
        if any(g[y][x] != "l" for x, y in cells):
            continue
        ring = [(x, y) for y in range(r - 1, r + h + 1) for x in range(c - 1, c + w + 1) if (x, y) not in cells]
        if any(g[y][x] not in OK_RING for x, y in ring):
            continue
        if any((x, y) in spots for x, y in cells + ring):
            continue
        # a street right below (its front), like the other houses
        if not any(g[r + h][x] in "cs" or (r + h + 1 < H and g[r + h + 1][x] in "cs") for x in range(c, c + w)):
            continue
        for x, y in cells:
            g[y][x] = "&"
        placed.append((c + 1, r + 1, art, flip, CLOSED[n % len(CLOSED)]))
        n += 1

new_rows = ["".join(x) for x in g]
for old, new in zip(rows, new_rows):
    block = block.replace('"' + old + '"', '"' + new + '"', 1)
open("src/map.lua", "w").write(src[:a] + block + src[b:])

v = open("data/village.lua").read()
i = v.index("  },\n  -- any other \"&\"")
lines = "".join('    { at = { %d, %d }, art = "%s", %sname = "A cottage",\n      closed = "%s" },\n'
                % (c, r, art, "art_flip = true, " if flip else "", closed) for c, r, art, flip, closed in placed)
v = v[:i] + "    -- infill cottages (tools/infill_town.py, 2026-12-15)\n" + lines + v[i:]
open("data/village.lua", "w").write(v)
for p in placed:
    print(p[:4])
