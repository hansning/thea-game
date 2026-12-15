#!/usr/bin/env python3
"""Grow Bramblewick to Thea's scale (Hans, 2026-12-15: "Thea scale").

    python3 tools/grow_town.py          (run once, then tools/scale_town.py)

The town's doors were drawn about 22 units tall, the farmhouse's 30 (about
Thea's height). The town was too dense for its buildings to grow in place, so
the whole village map is stretched by K = 30/22: streets, lawns, water and
building lots get bigger, and single things (trees, benches, market tables,
the notice board, gateposts...) stay single tiles at their stretched spot.
Every village position in the data moves with it: "more" buildings, hills,
shrubs, villagers' spots, the market stall and where customers come from.
Then tools/scale_town.py (TARGET 30) sizes each building by its door.
"""
import math
import re

K = 30 / 22
POINTS = set("*!-NLekZG^/[]")          # one-tile things: never stretched
BUILDING = set("0123456789&")


def tile(t):
    """A 1-based tile number in the old town -> the new one (its middle's new spot)."""
    return math.floor((t - 0.5) * K) + 1


src = open("src/map.lua").read()
a = src.index("local VILLAGE = {")
b = src.index("\n}", a)
block = src[a:b]
rows = re.findall(r'"([^"]*)"', block)
H, W = len(rows), len(rows[0])
NH, NW = math.ceil(H * K), math.ceil(W * K)


def ground(x, y):
    """What the ground is under a one-tile thing: the commonest plain ground next to it."""
    seen = {}
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        nx, ny = x + dx, y + dy
        if 0 <= nx < W and 0 <= ny < H:
            ch = rows[ny][nx]
            if ch not in POINTS and ch not in BUILDING:
                seen[ch] = seen.get(ch, 0) + 1
    return max(seen, key=seen.get) if seen else "l"


new = [[None] * NW for _ in range(NH)]
for j in range(NH):
    for i in range(NW):
        x, y = min(W - 1, int(i / K)), min(H - 1, int(j / K))
        ch = rows[y][x]
        new[j][i] = ground(x, y) if ch in POINTS else ch
for y in range(H):
    for x in range(W):
        if rows[y][x] in POINTS:
            new[tile(y + 1) - 1][tile(x + 1) - 1] = rows[y][x]
new_rows = ["".join(r) for r in new]
block = block[:block.index("{") + 1] + "\n" + "".join('  "%s",\n' % r for r in new_rows)
src = src[:a] + block.rstrip("\n") + src[b:]
src = src.replace("The village, Bramblewick (\"the Wick\"; 96 x 64 tiles, Hans 2026-12-08)",
                  "The village, Bramblewick (\"the Wick\"; %d x %d tiles since 2026-12-15, grown to Thea's scale by tools/grow_town.py)" % (NW, NH))
open("src/map.lua", "w").write(src)

# --- data/village.lua: "more" buildings by their top-left tile, and the hills
v = open("data/village.lua").read()
v = re.sub(r"at = \{ (\d+), (\d+) \}",
           lambda m: "at = { %d, %d }" % (math.ceil((int(m.group(1)) - 1) * K) + 1, math.ceil((int(m.group(2)) - 1) * K) + 1), v)
hs = v.index("hills = {")
he = v.index("\n  },", hs)
v = v[:hs] + re.sub(r"\{ (\d+), (\d+), ([\d.]+), ([\d.]+) \}",
                    lambda m: "{ %d, %d, %d, %s }" % (tile(int(m.group(1))), tile(int(m.group(2))),
                                                       round(float(m.group(3)) * K), m.group(4)), v[hs:he]) + v[he:]
open("data/village.lua", "w").write(v)

# --- data/plants.lua: the village's shrubs
p = open("data/plants.lua").read()
ps = p.index("  village = {")
pe = p.index("\n  },", ps)
p = p[:ps] + re.sub(r'\{ ("[\w.]+"), (\d+), (\d+) \}',
                    lambda m: "{ %s, %d, %d }" % (m.group(1), tile(int(m.group(2))), tile(int(m.group(3)))), p[ps:pe]) + p[pe:]
open("data/plants.lua", "w").write(p)

# --- data/villagers.lua: spots are world positions in tiles (decimals)
vl = open("data/villagers.lua").read()
vl = re.sub(r"(\w+) = \{ (\d+\.\d+), (\d+\.\d+) \}",
            lambda m: "%s = { %.1f, %.1f }" % (m.group(1), float(m.group(2)) * K, float(m.group(3)) * K), vl)
open("data/villagers.lua", "w").write(vl)

# --- data/farmers_market.lua: Thea's table and where customers come from (tiles)
fm = open("data/farmers_market.lua").read()
fm = re.sub(r"stall = \{ (\d+), (\d+) \}", lambda m: "stall = { %d, %d }" % (tile(int(m.group(1))), tile(int(m.group(2)))), fm)
cs = fm.index("comeFrom = {")
ce = fm.index("\n", cs)
fm = fm[:cs] + re.sub(r"\{ (\d+), (\d+) \}", lambda m: "{ %d, %d }" % (tile(int(m.group(1))), tile(int(m.group(2)))), fm[cs:ce]) + fm[ce:]
open("data/farmers_market.lua", "w").write(fm)
print("town", W, "x", H, "->", NW, "x", NH)
