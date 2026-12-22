#!/usr/bin/env python3
"""Trace Hans's topographical picture into the area map's land (data/area_land.lua).

  python3 tools/make_area_map.py path/to/harrowmere_topography.jpeg

The picture (2000 x 1500 when shrunk) colours the land by height: green is
low, then yellow, orange, red, purple, and white on the peaks; blue is water.
This reads those colours, ignores the lettering, and writes one letter for
every 2 x 2 map squares (see the note at the top of data/area_land.lua).
It also prints a road route for each pair in ROUTES that keeps to gentle
ground, ready to paste into data/overworld.lua "roads".
Needs numpy, scipy and Pillow. It only runs on a computer, never in the game.
"""
import heapq
import sys

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as nd

LEFT, TOP, RIGHT, BOTTOM = 70, 78, 1930, 1430   # the map inside its frame
W, H = 256, 186                                 # letters traced from it
PAD = 6                                         # extra rows of lake on top
K = (RIGHT - LEFT) / 512                        # picture pixels per map square
LETTERS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"  # height, 0.5 of a level each

def square(x, y):
    """A point on the picture -> a square on the area map."""
    return round((x - LEFT) / K) + 1, round((y - TOP) / K) + PAD * 2 + 1

def box(x0, y0, x1, y1):
    s = W / (RIGHT - LEFT)
    m = np.zeros((H, W), bool)
    m[int((y0 - TOP) * s):int((y1 - TOP) * s) + 1, int((x0 - LEFT) * s):int((x1 - LEFT) * s) + 1] = True
    return m

# places: middle of the block on the picture, and its size in squares
PLACES = {
    "base.farm": (690, 815, 5, 4), "base.village": (818, 800, 8, 5),
    "base.north_woods": (735, 735, 4, 4), "base.saltwind": (575, 800, 2, 2),
    "base.applewood": (900, 725, 2, 2), "base.willowbend": (320, 850, 2, 2),
    "base.greystone": (985, 540, 2, 2), "base.heron_marsh": (1060, 905, 2, 2),
    "base.sandbar_point": (1560, 545, 2, 2), "base.cedar_hollow": (1150, 760, 2, 2),
    "base.gull_harbour": (470, 485, 2, 2), "base.cedar_crossing": (1345, 1086, 2, 2),
}

def peninsula_only(water):
    """Turn the mainland into lake (Hans, 2026-12-21: just the peninsula).
    The one strip where the traced land still joins it is cut, then every
    piece of land touching the bottom or the sides of the picture goes."""
    yy, xx = np.mgrid[0:H, 0:W]
    for (x0, y0), (x1, y1) in zip(NECK, NECK[1:]):
        dx, dy = x1 - x0, y1 - y0
        t = np.clip(((xx - x0) * dx + (yy - y0) * dy) / (dx * dx + dy * dy), 0, 1)
        water = water | (np.hypot(xx - x0 - t * dx, yy - y0 - t * dy) < 1.5)
    land, _ = nd.label(~water)
    edges = set(land[-1]) | set(land[:, 0]) | set(land[:, -1])
    return water | np.isin(land, sorted(edges - {0}))

NECK = [(234, 115), (240, 107), (247, 101)]                      # in traced letters

def trace(path):
    im = Image.open(path).convert("RGB").resize((2000, 1500)).crop((LEFT, TOP, RIGHT, BOTTOM))
    small = im.filter(ImageFilter.MedianFilter(9)).resize((W, H), Image.BOX)
    a = np.asarray(small).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    water = (b > r + 18) & (b > g - 12) & (r < 150)
    water |= box(520, 78, 1480, 165)                               # the title
    legend = box(70, 1235, 540, 1430)
    compass = box(560, 1235, 735, 1430)
    water &= ~(legend | compass)
    water = nd.binary_opening(water) | (water & nd.binary_dilation(nd.binary_opening(water), iterations=6))
    water = peninsula_only(water)
    # height from the hue (the hill shading changes only the brightness)
    hsv = np.asarray(small.convert("HSV")).astype(float)
    hue, sat = hsv[..., 0] * 360 / 255, hsv[..., 1] / 255
    hue = np.where(hue > 250, hue - 360, hue)                      # purple counts below red
    level = np.interp(hue, [-40, -12, 5, 16, 28, 36, 46, 58, 75, 100], [11, 10, 8.5, 7, 5, 4.2, 3, 2, 1.3, 0.8])
    level[(sat < 0.18)] = 0.8                                      # grey patches are low...
    peaks = box(600, 540, 800, 765) | box(690, 455, 800, 535) | box(1370, 845, 1545, 1045)
    level[peaks & (sat < 0.24)] = 15                               # ...but on the mountains they're the tops
    level[box(1460, 468, 1700, 600)] = 0.9                         # the dunes are sand, not a hill
    level[legend | compass | water] = 0.8
    level = nd.median_filter(level, 5)                             # drops the lettering and contour lines
    level = nd.gaussian_filter(level, 1.1)
    level = np.minimum(level, 0.7 + nd.distance_transform_edt(~water) * 1.6)   # down to the shore
    yy, xx = np.mgrid[0:H, 0:W] * (K * 2)                          # an oval of sand, slanting along the shore
    u, v = xx + LEFT - 1590, yy + TOP - 540
    sand = ((u * 0.85 + v * 0.53) / 135) ** 2 + ((v * 0.85 - u * 0.53) / 62) ** 2 < 1
    sand &= ~water
    pad = np.zeros((PAD, W))
    return np.vstack([pad > -1, water]), np.vstack([pad, level]), np.vstack([pad > 1, sand])

def flatten(level):
    """Level ground under each place, easing back into the hills around it."""
    yy, xx = np.mgrid[0:level.shape[0], 0:W]
    for x, y, w, h in PLACES.values():
        c, r = square(x, y)
        d = np.hypot(np.maximum(abs(xx - c / 2) - w / 4, 0), np.maximum(abs(yy - r / 2) - h / 4, 0))
        here = max(1, np.median(level[d < 1.5]))
        t = np.clip(1 - (d - 1) / 5, 0, 1)
        level = level * (1 - t) + here * t
    return level

# roads to route: a list of picture points each passes through
ROUTES = {
    "highway: broken bridge, Cedar Crossing, town": [(1349, 1117), (1330, 1080), (1330, 1050), (1120, 850), (853, 811)],
    "highway: town, home, west": [(814, 789), (690, 794), (585, 790), (330, 840)],
    "highway: home, Gull Harbour, the long point": [(746, 742), (795, 600), (915, 435), (740, 330), (482, 480), (240, 505)],
    "south shore road": [(840, 811), (815, 1025), (757, 1081)],
    "north: town, the peninsula, the dunes": [(853, 789), (1130, 640), (1440, 560), (1545, 540)],
    "lane to Greystone": [(853, 789), (930, 600), (975, 545)],
    "lane to Cedar Hollow": [(1130, 640), (1140, 750)],
    "lane to the marsh": [(1120, 850), (1065, 895)],
}

def route(water, level, pts):
    big = np.kron(level, np.ones((2, 2)))
    wet = np.kron(water, np.ones((2, 2))) > 0
    out = []
    for p, q in zip(pts, pts[1:]):
        (c, r), goal = square(*p), square(*q)
        best, prev, heap = {(c, r): 0}, {}, [(0, (c, r))]
        while heap:
            cost, at = heapq.heappop(heap)
            if at == goal:
                break
            if cost > best[at]:
                continue
            for dc in (-1, 0, 1):
                for dr in (-1, 0, 1):
                    n = (at[0] + dc, at[1] + dr)
                    if (dc or dr) and 6 < n[0] < 507 and 6 < n[1] < 379:
                        a, b = big[at[1] - 1, at[0] - 1], big[n[1] - 1, n[0] - 1]
                        new = cost + np.hypot(dc, dr) * (1 + 6 * abs(a - b) + 0.25 * b + (12 if wet[n[1] - 1, n[0] - 1] else 0))
                        if new < best.get(n, 1e9):
                            best[n], prev[n] = new, at
                            heapq.heappush(heap, (new, n))
        path = [goal]
        while path[-1] != (c, r):
            path.append(prev[path[-1]])
        out += simplify(path[::-1])[1 if out else 0:]
    return out

def simplify(path, slack=1.2):
    """Drop points that sit almost on the line between their neighbours."""
    if len(path) < 3:
        return path
    a, b = np.array(path[0]), np.array(path[-1])
    d = b - a
    off = [abs(d[0] * (p[1] - a[1]) - d[1] * (p[0] - a[0])) / max(np.hypot(*d), 1) for p in path]
    k = int(np.argmax(off))
    if off[k] < slack:
        return [path[0], path[-1]]
    return simplify(path[:k + 1], slack)[:-1] + simplify(path[k:], slack)

def main():
    water, level, sand = trace(sys.argv[1])
    level = flatten(level)
    rows = []
    for y in range(water.shape[0]):
        rows.append("".join("." if water[y, x] else "s" if sand[y, x]
                            else LETTERS[int(min(35, max(1, round(level[y, x] * 2))))] for x in range(W)))
    with open("data/area_land.lua", "w") as f:
        f.write("-- data/area_land.lua: the shape and height of the area map, Harrowmere.\n"
                "-- MADE BY tools/make_area_map.py from Hans's topographical picture (2026-12-21).\n"
                "-- One letter for every 2 x 2 map squares, north-west corner first:\n"
                "--   . = water   s = sand dunes   1 to 9, then A to Z = land, half a level of height each\n"
                "--   (so 2 is one level up, A is five levels, U is fifteen: a mountain top).\n"
                "return {\n" + "".join('  "%s",\n' % r for r in rows) + "}\n")
    for name, (x, y, w, h) in PLACES.items():
        c, r = square(x, y)
        print(name, "block = { col = %d, row = %d, w = %d, h = %d }" % (c - w // 2, r - h // 2, w, h))
    for name, pts in ROUTES.items():
        print("-- " + name + "\n{ " + ", ".join("{ %d, %d }" % p for p in route(water, level, pts)) + " },")
    if len(sys.argv) > 2:                                          # a quick look at what was traced
        img = np.clip(level / 15, 0, 1) * 215 + 40
        rgb = np.dstack([img, img, np.where(sand, 60, img)]).astype("uint8")
        rgb[water] = (40, 90, 150)
        Image.fromarray(rgb).resize((W * 4, water.shape[0] * 4), 0).save(sys.argv[2])

if __name__ == "__main__":
    main()
