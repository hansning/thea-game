#!/usr/bin/env python3
"""Give Bramblewick's buildings one scale: every front door the same height.

    python3 tools/scale_town.py [--dry]

Each painting was drawn at its own scale, and the game stretches it to fit
its footprint, so a cottage could end up with a door twice the height of the
store's. DOOR below is the height of each painting's front door in the packed
picture's pixels (measured by eye, 2026-12-15). For every building patch in
src/map.lua VILLAGE the script works out how tall its door is drawn now and
resizes the footprint (left wall : right wall kept from data/building_base.lua)
so the door comes out TARGET screen units tall. A patch only
grows into plain lawn; it's kept against its nearest street like shrink_town.py.
"""
import math
import re
import sys

TARGET = 30          # door height on screen (iso units): the farmhouse door (PR 124), about Thea's height (Hans 2026-12-15: "Thea scale")
DOOR = {
    "bakery_green": 100, "barn": 50, "boathouse_open": 60, "cafe_wisteria": 74, "church": 67,
    "cottage_sign": 94, "farmhouse": 40, "g_apothecary": 74, "g_general_store": 87,
    "g_porch_cottage": 80, "g_red_cottage": 95, "g_shop_row": 60, "g_boathouse": 80, "g_yellow_house": 62, "g_stone_houses": 67, "g_town_hall": 87, "greenhouse": 74,
    "house_awning": 94, "house_deck": 67, "house_red": 87, "lighthouse_rock": 54, "shop_twostorey": 67,
}
GROW_INTO = set("lg.")   # lawn-like tiles a building may take over
STREET = set("cs")
DRY = "--dry" in sys.argv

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
    base[m.group(1)] = (math.hypot(fx - lx, fy - ly), math.hypot(rx - fx, ry - fy), rx - lx)
vtext = open("data/village.lua").read()
digit_art, more_art = {}, {}
for m in re.finditer(r"\[(\d)\] = \{[^\n]*?art = \"(\w+)\"(, art_flip = true)?", vtext):
    digit_art[m.group(1)] = (m.group(2), bool(m.group(3)))
for m in re.finditer(r"at = \{ (\d+), (\d+) \}, art = \"(\w+)\"(, art_flip = true)?", vtext):
    more_art[(int(m.group(1)), int(m.group(2)))] = (m.group(3), bool(m.group(4)))

patches = []
seen = set()
for r in range(H):
    for c in range(W):
        ch = g[r][c]
        if (c, r) in seen or not (ch.isdigit() or ch == "&"):
            continue
        stack, cells = [(c, r)], []
        seen.add((c, r))
        while stack:
            x, y = stack.pop(); cells.append((x, y))
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < W and 0 <= ny < H and (nx, ny) not in seen and g[ny][nx] == ch:
                    seen.add((nx, ny)); stack.append((nx, ny))
        patches.append((ch, cells))

moves = {}
for ch, cells in patches:
    x1 = min(x for x, _ in cells); x2 = max(x for x, _ in cells)
    y1 = min(y for _, y in cells); y2 = max(y for _, y in cells)
    w, h = x2 - x1 + 1, y2 - y1 + 1
    art = digit_art.get(ch) if ch != "&" else more_art.get((x1 + 1, y1 + 1))
    if not art or art[0] not in base or art[0] not in DOOR or ch == "7":
        continue
    L, R, span = base[art[0]]
    if art[1]:
        L, R = R, L
    door_now = DOOR[art[0]] * (16 * (w + h)) / span
    total = max(4, round((w + h) * TARGET / door_now))
    nw = max(2, round(total * L / (L + R)))
    nh = max(2, total - nw)
    # where it may stand: its own tiles plus lawn
    own = set(cells)
    def free(x, y):
        if not (0 <= x < W and 0 <= y < H) or not ((x, y) in own or g[y][x] in GROW_INTO):
            return False
        # never touch another building with the same letter: the two would
        # join into one patch (map.buildingAt finds buildings by patch)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < W and 0 <= ny < H and g[ny][nx] == ch and (nx, ny) not in own:
                return False
        return True
    def street_dist(dx, dy):
        for d in range(1, 4):
            xs = range(x1, x2 + 1) if dy else [x2 + d if dx > 0 else x1 - d]
            ys = range(y1, y2 + 1) if dx else [y2 + d if dy > 0 else y1 - d]
            if any(0 <= xx < W and 0 <= yy < H and g[yy][xx] in STREET for xx in xs for yy in ys):
                return d
        return 9
    up, down, left, right = street_dist(0, -1), street_dist(0, 1), street_dist(-1, 0), street_dist(1, 0)
    placed = None
    while nw >= 2 and nh >= 2 and not placed:
        ny1 = y1 if up < down else (y2 - nh + 1 if down < up else y1 + (h - nh) // 2)
        nx1 = x1 if left < right and left < 3 else (x2 - nw + 1 if right < left and right < 3 else x1 + (w - nw) // 2)
        if all(free(x, y) for y in range(ny1, ny1 + nh) for x in range(nx1, nx1 + nw)):
            placed = (nx1, ny1)
        else:   # no room to grow that much: shrink a step, keeping the shape
            if nw / max(L, 1) > nh / max(R, 1): nw -= 1
            else: nh -= 1
    if not placed:
        continue
    nx1, ny1 = placed
    print(f"{ch} {art[0]:16} {w}x{h} door {door_now:5.1f} -> {nw}x{nh} door {DOOR[art[0]] * 16 * (nw + nh) / span:5.1f}")
    if DRY:
        continue
    for x, y in cells:
        g[y][x] = "l"
    for y in range(ny1, ny1 + nh):
        for x in range(nx1, nx1 + nw):
            g[y][x] = ch
    if ch == "&":
        moves[(x1 + 1, y1 + 1)] = (nx1 + 1, ny1 + 1)

if not DRY:
    new_rows = ["".join(r) for r in g]
    for old, new in zip(rows, new_rows):
        block = block.replace('"' + old + '"', '"' + new + '"', 1)
    open("src/map.lua", "w").write(src[:a] + block + src[b:])
    v = open("data/village.lua").read()
    v = re.sub(r"at = \{ (\d+), (\d+) \}",
               lambda m: "at = { %d, %d }" % moves.get((int(m.group(1)), int(m.group(2))), (int(m.group(1)), int(m.group(2)))), v)
    open("data/village.lua", "w").write(v)
    print(len(moves), "more-buildings moved")
