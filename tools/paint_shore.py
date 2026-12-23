#!/usr/bin/env python3
"""Paint a place's whole beach as one picture (Hans, 2026-12-23: the
shore should look like the painted mockups, not like stamped tiles).

    python3 tools/paint_shore.py ironwood

Reads the place's map letters from data/places.lua and works out how far every
spot is from the lake. From that it paints slim steps up by the woods, then
sand sloping gently into the water with no drop at the edge (Hans, 2026-12-23),
a wet band, clear shallows and curved joins to the grass and path.
Writes assets/sprites/painted/shore_<place>_<n>.png and data/shore_<place>.lua
(where each piece goes, and where the moving foam lies). src/shore_painting.lua
draws them into the cached ground. Run it again after changing the map letters.
"""
import os, re, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial import cKDTree

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "sprites", "painted")
PLACE = sys.argv[1] if len(sys.argv) > 1 else "ironwood"
WINTER = "winter" in sys.argv        # python3 tools/paint_shore.py ironwood winter
NAME = PLACE + ("_winter" if WINTER else "")
PREVIEW = next((a for a in sys.argv[2:] if a.endswith(".png")), None)     # (a picture to look at)
Q = 28                  # working dots per tile
PAD = 7                 # tiles painted past the map's edge, then faded away
# What differs from beach to beach. top = first map row of the painting (above it: grass).
# steps = tiles from the lake where the ground steps up (99 = no such step).
BEACHES = {
    "ironwood": dict(top=9, steps=[3.0, 5.0, 7.6], sand=".eL~", rocks=9, tufts=70),
    # (hills of sand: shaded slopes, crests, and mats of dune grass with a crumbling edge)
    "whistling_dunes": dict(top=3, steps=[3.2, 6.0, 99], sand="brLV~", rocks=5, tufts=0, dunes=True),
}
BEACH_HERE = BEACHES[PLACE]
DUNES = BEACH_HERE.get("dunes", False)
TOP, STEPS = BEACH_HERE["top"], BEACH_HERE["steps"]
LEVEL = 12              # picture pixels per level of height (src/world_draw.lua LEVEL, twice the size)
BEACH = 2.4                      # tiles of open sand, sloping down to the water
# (each step is up to 9 picture pixels high, 2 = 1 game pixel)
WATER_H = -30
LAKE = np.array([0x3f, 0x68, 0x7e], np.float32)      # data/palette.lua lake_deep
rng = np.random.default_rng(7)


def letters():
    text = open(os.path.join(ROOT, "data", "places.lua")).read()
    at = text.index('region = "%s"' % PLACE)
    block = text[text.index("ground = {", at):]
    return re.findall(r'^\s*"([^"]+)",\s*$', block[:block.index("\n      }")], re.M)


def hills(rows):
    """How high the game draws the ground, in levels, at every tile corner:
    the same sums as src/map.lua addHills and src/world_draw.lua cornerHeight."""
    text = open(os.path.join(ROOT, "data", "places.lua")).read()
    block = text[text.index('region = "%s"' % PLACE):]
    block = block[:block.index("ground = {")]
    if "hills = {" not in block:
        return np.zeros((len(rows) + 1, len(rows[0]) + 1), np.float32)
    tall = float(re.search(r"\blift = ([\d.]+)", block).group(1))
    rounds = re.findall(r"\{ ([\d.]+), ([\d.]+), ([\d.]+), ([\d.]+) \}", re.sub(r"--.*", "", block[block.index("hills = {"):]))
    ease = lambda t: t * t * (3 - 2 * t)
    row, c = np.mgrid[1:len(rows) + 1, 1:len(rows[0]) + 1].astype(np.float32)
    h = np.zeros(row.shape, np.float32)
    for hc, hr, reach, high in (map(float, m) for m in rounds):
        h += high * ease(np.clip(1 - np.hypot(c - hc, row - hr) / reach, 0, 1))
    water = np.array([[ch in "~+F=" for ch in line] for line in rows])
    near = nd.distance_transform_edt(~water)
    h = np.minimum(h * ease(np.clip((near - 1) / 3, 0, 1)), 7)
    h = np.pad(h, 1)
    return (h[:-1, :-1] + h[1:, :-1] + h[:-1, 1:] + h[1:, 1:]) / 4 * tall


rows = letters()
H, W = len(rows), len(rows[0])
grid = np.array([list(r) for r in rows])
grid = np.pad(grid, PAD, mode="edge")
gh, gw = grid.shape[0] * Q, grid.shape[1] * Q


def noise(size, seed, octaves=3):
    """Soft blotches from -1 to 1, about `size` tiles across."""
    r, out, amp = np.random.default_rng(seed), np.zeros((gh, gw), np.float32), 1.0
    for _ in range(octaves):
        n = r.standard_normal((int(gh / (size * Q)) + 4, int(gw / (size * Q)) + 4))
        big = np.asarray(Image.fromarray(n.astype(np.float32)).resize((gw, gh), Image.BICUBIC, box=(1, 1, n.shape[1] - 1, n.shape[0] - 1)))
        out += amp * big.astype(np.float32); amp *= 0.5; size = max(size / 2, 0.08)
    return out / np.abs(out).max()


def smooth(mask, blur, limit, wobble):
    """A mask of square tiles, turned into a curvy one."""
    big = np.kron(mask.astype(np.float32), np.ones((Q, Q), np.float32))
    return nd.gaussian_filter(big, blur * Q) + wobble > limit


def signed(mask):
    """Tiles to the mask's edge: negative inside it."""
    return (nd.distance_transform_edt(~mask) - nd.distance_transform_edt(mask)).astype(np.float32) / Q


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


yy, xx = np.mgrid[0:gh, 0:gw].astype(np.float32) / Q
warp1, warp2 = noise(1.4, 1), noise(1.4, 2)


def slabs(wide, deep, seed):
    """Irregular stone slabs: distance to the nearest crack, and a seed point each."""
    r = np.random.default_rng(seed)
    pts = [((j + (i % 2) * 0.5 + r.uniform(-.38, .38)) * wide, (i + r.uniform(-.36, .36)) * deep)
           for i in range(-1, int(grid.shape[0] / deep) + 2) for j in range(-1, int(grid.shape[1] / wide) + 2)]
    pts = np.array(pts)
    k = np.array([1 / wide, 1 / deep])
    where = np.stack([xx + warp1 * 0.28, yy + warp2 * 0.28], -1).reshape(-1, 2)
    d, i = cKDTree(pts * k).query(where * k, k=2)
    gap = ((d[:, 1] - d[:, 0]) * min(wide, deep)).reshape(gh, gw).astype(np.float32)
    return gap, i[:, 0].reshape(gh, gw), pts


# --- where things are ---------------------------------------------------
wet = grid == "~"
names, _ = nd.label(wet)
lake = names == names[-1, 0]
curvy = noise(1.6, 3)
main = smooth(lake, 0.75, 0.47, curvy * 0.2)
pools = smooth(wet & ~lake, 0.9, 0.42, noise(1.1, 140) * 0.2) if DUNES else smooth(wet & ~lake, 0.5, 0.33, curvy * 0.08)
d = signed(main)                                 # tiles from the lake
pool = signed(pools)
rock_tile = np.isin(grid, list(BEACH_HERE["sand"]))
corners = hills(rows)
lift = nd.map_coordinates(corners, [yy - PAD, xx - PAD], order=1, mode="nearest").astype(np.float32) * LEVEL      # picture pixels
mat = np.zeros((gh, gw), bool)                         # the mats of dune grass
if DUNES:
    mat = smooth(grid == "r", 0.62, 0.30, noise(.9, 141) * 0.12) & (d > 3.4) & (pool > .7)
    # a low crumbling bank under some of them, only up on the high ground
    bank_here = step(24, 44, lift) * step(-.1, .2, noise(4.5, 150))
else:
    bank_here = np.zeros((gh, gw), np.float32)
MAT_H = 12
path_tile = grid == "d"
rock = signed(~smooth(rock_tile | path_tile, 0.7, 0.42, noise(1.0, 4) * 0.16))   # tiles in from the grass
path = signed(smooth(path_tile, 0.65, 0.42, noise(0.9, 5) * 0.12))              # negative on the path

small, small_id, small_pts = slabs(1.5, 1.05, 11)      # the blocks an edge breaks along


def at_seed(field):
    p = np.clip((small_pts * Q).astype(int), 0, [gw - 1, gh - 1])
    return field[p[:, 1], p[:, 0]][small_id]


blocky = 0.92 * d + 0.08 * at_seed(d)
level = np.zeros((gh, gw), np.int8)
for n, s in enumerate(STEPS):            # (each step wanders on its own: wide here, narrow there, two meeting in one drop)
    wander = noise(4.0, 6 + n * 3) * 2.1
    level += np.where(d < BEACH, 0, blocky + 0.9 * wander + 0.1 * at_seed(wander)) > s
level[path < 0.25] = 3                                 # (the path stays level with the grass)
for n in range(1, names.max() + 1):                    # a pool lies on one shelf, never across a step
    if n != names[-1, 0]:
        i, j = np.argwhere(names == n).mean(0)
        near = np.hypot(yy - i - .5, xx - j - .5) < 0.95 + np.sqrt((names == n).sum() / np.pi) + curvy * 0.5
        level[near] = level[int((i + .5) * Q), int((j + .5) * Q)]
fossils = np.argwhere(grid[PAD:-PAD, PAD:-PAD] == "e")          # (row, column), counted from 0
for i, j in fossils + PAD:                             # a fossil slab lies on level sand too
    near = np.hypot(yy - i - .5, xx - j - .5) < 1.7 + curvy * 0.5
    level[near] = level[int((i + .5) * Q), int((j + .5) * Q)]
# (rounded off: sand has no square corners)
level = sum((nd.gaussian_filter((level > n).astype(np.float32), Q * .5) > .5).astype(np.int8) for n in range(3))
# Each step swells and dies away along the shore, so they aren't ruled lines:
# fall[n] = how much of step n is there, 0 to 1
fall = [step(-.32, .12, noise(5.0, 101 + n) + (-.15, .25, 0)[n]) * (STEPS[n] < 50) * (1 - mat) for n in range(3)]
height = np.zeros((gh, gw), np.float32)
for n in range(3):
    height -= np.where(level <= n, 9.0 * fall[n], 0)
height = WATER_H + (height - WATER_H) * np.clip(d / BEACH, 0, 1)      # the beach: down to the water, no edge
height[main] = WATER_H
height -= 7 * np.clip(1 - pool / .7, 0, 1)
height += lift + MAT_H * bank_here * mat

# --- colours, seen from straight above -----------------------------------
C = lambda *c: np.array(c, np.float32)
mix = lambda a, b, t: a + (b - a) * t[..., None]
blot, fine, warm = noise(2.6, 21), noise(0.35, 22, 2), noise(4.5, 23)
grain = nd.gaussian_filter(rng.standard_normal((gh, gw)), 0.8).astype(np.float32)
stone = np.broadcast_to(C(243, 226, 186), (gh, gw, 3)).copy()        # (sand; the name "stone" is from the first version)
stone = mix(stone, C(231, 211, 169), step(-.1, .8, blot) * 0.6)
stone = mix(stone, C(248, 233, 197), step(.05, .8, warm) * 0.6)
stone += (fine * 5 + grain * 6)[..., None]
stone += np.array([0, 0, 2, 4], np.float32)[level][..., None]
# ripples the wind and old waves left: thin broken lines that follow the shore
for off, seed in ((1.15, 131), (1.9, 132), (3.6, 133), (6.0, 134)):
    line = np.abs(d - off - noise(2.4, seed) * .7)
    stone = mix(stone, C(176, 146, 104), (line < .022) * step(.12, .4, noise(1.5, seed + 10)) * 0.6)
    stone = mix(stone, C(222, 198, 152), (1 - step(.0, .30, line)) * step(.0, .5, noise(1.5, seed + 10)) * 0.4)

if DUNES:                                              # the hills: light from the upper left, flat washes with crisp edges
    soft_lift = nd.gaussian_filter(lift, Q * .7)
    down_c, down_w = -np.gradient(soft_lift, axis=1) * Q, -np.gradient(soft_lift, axis=0) * Q
    away = (down_c - down_w) + .45 * (down_c + down_w)          # how much a slope turns from the light
    away = away / np.percentile(np.abs(away), 97) + noise(1.3, 142) * .28 + noise(3.2, 143) * .22
    stone = mix(stone, C(252, 239, 208), step(.25, .5, -away) * .6)
    stone = mix(stone, C(222, 196, 153), step(.25, .6, away) * .5)
    # the dunes' crests: long S-curves, sand lit up to the crest, and shade falling away behind it
    f = ((xx * .62 - yy * .40) / 6.2 + noise(6.0, 151, 2) * .8 + noise(1.6, 152, 2) * .05) % 1
    env = step(-.45, .1, noise(4.5, 153)) * step(4.5, 7.0, d) * step(1.2, 2.6, pool) * step(.5, 2.0, rock) * step(.6, 1.6, path)
    behind = np.where(f > .62, 1 - (f - .62) / .38, 0)          # 1 at the crest, 0 at the dune's foot
    stone = mix(stone, C(253, 243, 216), np.where(f <= .62, step(.25, .62, f), 0) * env * .75)
    stone = mix(stone, C(205, 174, 131), step(.0, .6, behind) * env * .72)
    stone = mix(stone, C(180, 147, 107), step(.62, .68, behind + noise(.9, 154) * .2) * env * .45)
    stone = mix(stone, C(140, 106, 70), ((f > .62) & (f < .626)) * step(.35, .7, env) * step(-.35, -.05, noise(1.3, 155)) * .8)
    # wind ripples in patches, running across the slopes
    wave_ = np.abs(((yy * 1.5 + xx * .45 + warp1 * .55 + noise(2.2, 145) * .5) % 1) - .5)
    stone = mix(stone, C(188, 156, 112), (wave_ < .04) * step(.12, .4, noise(1.7, 146)) * step(3, 5, d) * .42)

# the lit lip of each step, and the shade at its foot
for n in range(1, 4):
    up = level >= n
    if up.any() and not up.all():
        e = signed(up)                                 # negative up on the step
        stone = mix(stone, C(251, 242, 217), (e < 0) * (1 - step(0.02, 0.2, -e)) * 0.7 * fall[n - 1])
        stone = mix(stone, C(168, 140, 104), (e >= 0) * (1 - step(0.16, 0.24, e + noise(.5, 102, 2) * .08)) * 0.42 * fall[n - 1])

# pebbles, gathered at the feet of the steps
r = np.random.default_rng(31)
for _ in range(500 if DUNES else 900):
    px, py = r.uniform(PAD, PAD + W), r.uniform(PAD + TOP, PAD + H)
    i, j = int(py * Q), int(px * Q)
    if d[i, j] < 0.1 or rock[i, j] < 0.2 or pool[i, j] < 0.1:
        continue
    foot = 0 if level[i, j] < level[max(i - 9, 0):i, max(j - 9, 0):j].max() else 1
    if foot > 0.35 and r.random() > 0.10:
        continue
    a, b, turn = r.uniform(.03, .10), r.uniform(.03, .07), r.uniform(0, 3.1)
    y0, y1, x0, x1 = max(i - 4, 0), i + 5, max(j - 4, 0), j + 5
    dx, dy = xx[y0:y1, x0:x1] - px, yy[y0:y1, x0:x1] - py
    e = ((dx * np.cos(turn) + dy * np.sin(turn)) / a) ** 2 + ((dy * np.cos(turn) - dx * np.sin(turn)) / b) ** 2
    part = stone[y0:y1, x0:x1]
    tone = C(224, 214, 192) * r.uniform(.68, 1.03)
    stone[y0:y1, x0:x1] = np.where((e < 1)[..., None], tone, np.where((e < 2.2)[..., None], part * 0.8, part))

if DUNES:                                              # the grass mats: a soft olive wash, dabbed, with bare sand showing through
    e = signed(mat)
    dab = noise(.32, 148, 2)
    turf = np.broadcast_to(C(176, 172, 108), stone.shape) if not WINTER else np.broadcast_to(C(196, 172, 120), stone.shape)
    turf = mix(turf, turf * C(.80, .86, .78), step(.0, .25, dab) * .8)
    turf = mix(turf, C(214, 200, 146), step(.1, .35, -dab) * .6)
    stone = mix(stone, turf, step(.0, .55, -e + noise(.45, 147, 2) * .45) * step(-.75, -.1, noise(.8, 149)) * .82)
# grass creeping out from the woods
near = (1 - step(0.0, 1.1, rock + noise(0.5, 42, 2) * 0.8)) * 0.65
stone = mix(stone, C(150, 158, 98), near)


def painting(name, tiles):
    """The game's own big ground painting, laid as the game lays it."""
    im = np.asarray(Image.open(os.path.join(OUT, "ground_world", name + ".png")).convert("RGB"), np.float32)
    c, w = xx - PAD, yy - PAD
    u, v = ((c - w) * 16 / (32 * tiles)) % 1 * im.shape[1], ((c + w) * 8 / (16 * tiles)) % 1 * im.shape[0]
    return np.stack([nd.map_coordinates(im[..., k], [v, u], order=1, mode="wrap") for k in range(3)], -1)


path_edge = path + noise(0.4, 43, 2) * 0.3
stone = mix(stone, painting("dirt_path", 2), 1 - step(-0.25, 0.3, path_edge))
# the grass, where the tidy curve leaves a stone tile bare
stone = mix(stone, painting("meadow", 4), 1 - step(-0.12, 0.12, rock + noise(0.25, 44, 2) * 0.35))

if WINTER:                                             # light snow: thick at the feet of the steps, thin on top
    lay = noise(1.8, 121) + 0.35 * noise(.5, 122, 2) + step(.9, 2.2, d) * .35 - .28
    for n in range(1, 4):
        e = signed(level >= n)
        lay += (e >= 0) * (1 - step(.25, .8, e)) * .55 * fall[n - 1]
    snow = (lay > 0) & (d > .35) & (pool > .25) & (path_edge > .1) & (rock > .15)
    e = signed(snow)
    stone = stone * C(0.95, 0.965, 1.0)
    stone = mix(stone, C(206, 214, 222), ((e >= 0) & (e < .09)) * 0.75)
    stone = mix(stone, C(246, 245, 240), snow * 0.96)
    stone = mix(stone, C(214, 222, 230), snow * step(.15, .3, noise(.9, 123)) * 0.6)
    if DUNES:                                          # (blue shade behind the crests)
        stone = mix(stone, C(188, 201, 216), snow * step(.0, .5, behind) * env * .75)

# wet stone where the waves reach
# (two flat washes, one inside the other)
damp = noise(1.2, 45)
edge1, edge2 = 1.05 + damp * 0.45, 0.5 + damp * 0.25
soak = (d < edge1) * (0.30 + 0.12 * step(edge1 - .5, edge1, d)) + (d < edge2) * (0.22 + 0.18 * step(edge2, 0, d))
soak = np.maximum(soak, 0.5 * (1 - step(0.22, 0.3, pool + damp * 0.1)))
stone = mix(stone, stone * C(0.78, 0.66, 0.50), soak)
stone = mix(stone, C(150, 112, 72), (np.abs(d - edge1) < .02) * step(-.1, .3, noise(1.3, 46)) * 0.55)

# the water: a few flat washes with crisp edges, as in Hans's mockups
# (/mnt/project-files/thea/references/shore/), clear over the stone at first
deep = np.where(main, -d, np.where(pools, np.minimum(-pool * (1.3 if DUNES else 2.6), 2.6), 0)).astype(np.float32)
under = noise(1.8, 51) * 0.55 + noise(0.5, 53, 2) * 0.12
wash = deep + under * step(0.1, 1.2, deep)
sea = mix(stone * C(0.70, 0.80, 0.76), np.broadcast_to(C(186, 180, 136), stone.shape), step(0.0, 0.35, wash) * 0.7)
sea = mix(sea, np.broadcast_to(C(146, 172, 148), stone.shape), step(0.55, 1.15, wash) * 0.85)
sea = mix(sea, np.broadcast_to(C(104, 146, 148), stone.shape), step(1.2, 2.3, wash + noise(0.9, 54) * 0.2) * 0.85)
# (the bed slopes away: the green turns to deep blue bit by bit, with no ledge; Hans, 2026-12-23)
sea = mix(sea, np.broadcast_to(C(82, 126, 140), stone.shape), step(2.0, 3.3, wash + noise(1.4, 56) * 0.5))
sea = mix(sea, np.broadcast_to(LAKE, stone.shape), step(2.9, 4.6, wash + noise(2.0, 55) * 0.6))
sea += (noise(0.35, 52, 2) * 3)[..., None]
# darker blue tongues curling through the green, each with a thin ink edge
for off, seed in ((1.05, 75), (1.75, 76)):
    curl = wash - off - noise(1.7, seed) * 0.5
    much = np.clip((noise(1.9, seed + 5) + .05) * 2.2, 0, 1)
    sea = mix(sea, C(86, 126, 143), (np.abs(curl) < 0.17 * much) * 0.75 * main)
    sea = mix(sea, C(52, 78, 88), (np.abs(curl + 0.17 * much) < .016) * (much > .25) * 0.6 * main)
calm = noise(2.6, 77) + 0.5 * noise(1.1, 78)
sea = mix(sea, LAKE + 17, ((calm > .32) & main) * step(2.6, 3.4, wash) * 0.5 * (1 - step(3.6, 4.8, deep)))
if WINTER:
    ice = (deep < 0.75 + 0.35 * noise(1.5, 111) + 0.2 * noise(.5, 112, 2)) & main
    e = signed(ice)
    sea = mix(sea * C(1.0, 0.97, 0.99), np.broadcast_to(C(205, 221, 222), stone.shape), ice * 0.9)
    sea = mix(sea, C(240, 244, 240), ice * step(.05, .3, noise(.9, 113)) * 0.8)
    sea = mix(sea, C(96, 124, 132), ((e < 0) & (e > -.045)) * 0.8)
    sea = mix(sea, C(120, 146, 152), ice * (1 - step(.012, .03, small)) * step(.05, .2, noise(1.2, 114)) * 0.8)
# foam: long brush strokes that run along the shore, braiding, thinning out to points
FOAM = C(248, 245, 232)
for off, width, wander, gap, seed in ((0.05, .10, .05, -.6, 61), (0.36, .065, .30, .0, 62), (0.52, .05, .38, .10, 63), (0.85, .05, .40, .12, 64),
                                      (1.2, .05, .35, .16, 65), (1.9, .05, .45, .12, 66), (2.9, .05, .5, .14, 67)):
    if WINTER and off < 1:
        continue
    band = wash if off > 1.5 else deep
    wide = width * np.clip((noise(1.7, seed + 10, 2) - gap) * 3.2, 0, 1) * (0.8 + 0.4 * noise(.4, seed + 20))
    line = 1 - step(0.75, 1.1, np.abs(band - off - noise(1.3, seed) * wander) / np.maximum(wide, .001))
    sea = mix(sea, FOAM, np.where(wide > .008, line, 0) * main * (0.95 if off < .5 else 0.72 if off < 1.5 else 0.5))
sea = np.where(pools[..., None], mix(sea, C(246, 244, 230), (1 - step(.03, .06, np.abs(deep - .09))) * step(0, .1, noise(.8, 68)) * .8), sea)
is_water = main | pools
flat = np.where(is_water[..., None], sea, stone)

# --- see-through where the game's own ground should show -------------------
alpha = step(-0.75, -0.2, rock + noise(0.4, 71, 2) * 0.3)
alpha = np.where(main, 1 - step(5.0, 5.6, deep), alpha)
c, w = xx - PAD, yy - PAD
alpha = alpha * step(-.4, .8, c + warp1 * .3) * (1 - step(W - .8, W + .4, c + warp1 * .3)) * step(TOP - .8, TOP + .3, w) * (1 - step(H - 1.2, H - .1, w))

# --- tipped into the game's view -------------------------------------------
left = -(H + 1) * 32                                  # picture pixel 0, from the place's corner
top = (TOP - 1) * 16
pw, ph = (W + H + 2) * 32, (W + H + 1 - TOP) * 16
# (worked out at twice the size, then shrunk, so every line comes out smooth)
SS = 2
Yf, X = np.mgrid[(top + WATER_H) * SS:(top + ph) * SS, left * SS:(left + pw) * SS].astype(np.float32) / SS
full, (pw, ph) = (pw, ph), (pw * SS, ph * SS)
cc, ww = (X / 32 + Yf / 16) / 2, (Yf / 16 - X / 32) / 2
where = [(ww + PAD) * Q, (cc + PAD) * Q]
look = lambda a, o=1: nd.map_coordinates(a, where, order=o, mode="nearest")
col = np.stack([look(flat[..., k].astype(np.float32)) for k in range(3)], -1)
alp = look(alpha.astype(np.float32))
# (the edges are looked up as soft distances, then cut: smooth at any size)
soft = lambda mask: look(nd.gaussian_filter(signed(mask), 1.5))
hgt = np.zeros(alp.shape, np.float32)
shelf = np.zeros(alp.shape, np.int8)
for n in range(3):
    low = soft(level > n) > 0
    hgt -= np.where(low, 9 * look(fall[n]), 0)
    shelf += ~low
hgt = WATER_H + (hgt - WATER_H) * np.clip(look(d) / BEACH, 0, 1)
hgt -= 7 * np.clip(1 - look(pool) / .7, 0, 1)
in_lake = soft(main) < 0
hgt[in_lake] = WATER_H
if DUNES:
    hgt += MAT_H * look(bank_here) * (soft(mat) < 0)
hgt = np.round(hgt * SS)
sheer = hgt - np.roll(hgt, -2 * SS, 0) > 2.5 * SS             # a real drop, not a gentle slope
hgt = hgt + np.round(look(lift) * SS).astype(np.float32)
# upright joints in the steps, unevenly spaced
gaps = np.cumsum(np.random.default_rng(17).integers(15, 80, pw // 15)) * SS
blk = np.stack([np.searchsorted(gaps, np.arange(pw) + shift * SS) for shift in (0, 40, 95, 160)])
slope = look(nd.gaussian_filter(blocky, 9).astype(np.float32))
lean = np.tanh(np.gradient(slope, axis=1) * 60)                      # which way a step faces
rough, rough2 = look(noise(1.6, 81, 2)), look(noise(.9, 82, 2))
# ink scratches down the faces: a few together, of uneven length, leaning a little
hatch = np.zeros((40, pw // SS), np.float32)
r = np.random.default_rng(83)
x = 0
while x < pw // SS:
    x += r.integers(14, 95)
    for k in range(r.integers(1, 5)):
        lean_by, length, start = r.uniform(-.3, .1), r.uniform(5, 24), r.uniform(0, 3)
        for t in range(int(start), int(start + length)):
            at = int(x + k * r.uniform(3.2, 5) + t * lean_by)
            if t < 40 and 0 <= at < pw // SS:
                hatch[t, at] = 1 - 0.6 * (t - start) / length
across = np.broadcast_to(np.arange(pw) // SS, (ph, pw))
lo = WATER_H * SS
# which spot of ground shows at each dot of the picture: every spot is moved up by its height, and
# the nearest one that reaches a dot wins (a spot also covers what's straight below it, down to the next)
rows_n = hgt.shape[0]
at_y = np.arange(rows_n)[:, None] + lo - hgt.astype(int)
seen = np.zeros((ph, pw), np.int32)
i_, j_ = np.nonzero(at_y < ph)                         # (in order from the back to the front, so the nearest is kept)
seen[np.maximum(at_y[i_, j_], 0), j_] = i_
del i_, j_
seen = np.maximum.accumulate(seen, 0)
cols_n = np.arange(pw)[None]
take = lambda a: a[seen, cols_n]
down = (np.arange(ph)[:, None] - take(at_y)) / SS       # how far down a face this dot is
face = nd.median_filter((down > 0) & take(sheer), (3, 7))          # (no stray hairs where the ground is raised)
wet_face = take(in_lake)
b = blk[take(shelf), cols_n]                           # each block its own shade
rough_, rough2_ = take(rough), take(rough2)
tone = 0.93 - 0.09 * take(lean) - (b * 7 % 5) * 0.028 - 0.10 * step(-.1, .5, rough_) - np.minimum(down, 16) * 0.007
bed = (np.abs(down - 5 - b % 4 - rough_ * 2) < .7) & (rough2_ > .1)            # a broken seam in the bank
dark = tone - 0.26 * hatch[np.clip(down.astype(int), 0, 39), across] - 0.15 * bed
out = np.stack([take(col[..., k]) for k in range(3)], -1).astype(np.float32)
bank = np.where(wet_face[..., None], C(92, 138, 136), C(204, 192, 180) if WINTER else C(212, 183, 145))
out[face] = (bank * dark[..., None])[face]
oa = take(alp).astype(np.float32)
# ink lines along each face: a firm one under the lip, a broken one at the foot
dark_ink = np.where(wet_face[..., None], C(46, 72, 82), C(94, 70, 50))
lip = face & ~np.roll(face, SS, 0)
foot = ~face & np.roll(face, SS, 0)
gappy = rough2_
weight = lip * np.where(gappy > -.45, .85, .35) + foot * np.where(gappy > -.05, .55, 0)
weight = np.maximum(weight, np.roll(lip, SS, 0) * (gappy > .15) * .5)            # (the line swells here and there)
out = mix(out, dark_ink, np.clip(weight, 0, 1).astype(np.float32))
out = nd.gaussian_filter(out, (0.6, 0.6, 0))           # brushed, not cut
small_size = lambda a: a.reshape(full[1], SS, full[0], SS, -1).mean((1, 3)).squeeze()
out, oa = small_size(out), small_size(oa)
pw, ph = full

# --- boulders standing in the shallows, tufts on the stone ------------------
stones = Image.open(os.path.join(ROOT, "art_raw", "ready", "beach_stones.png")).convert("RGBA")   # (tools/cut_beach_stones.py)
stone_cut = lambda k: stones.crop((k * 128, 0, k * 128 + 128, 128))
marks = Image.open(os.path.join(OUT, "farm_rows.png")).convert("RGBA")
tufts = Image.open(os.path.join(OUT, "tufts.png")).convert("RGBA")
pic = Image.fromarray(np.dstack([np.clip(out, 0, 255), oa * 255]).astype(np.uint8), "RGBA")


def spot(cx, wy):
    i, j = int((wy + PAD) * Q), int((cx + PAD) * Q)
    return (cx - wy) * 32 - left, (cx + wy) * 16 - top - height[i, j], i, j


def fossil(n, x, y):
    """One fossil slab, half buried: its shade, the stone, the shells in it, and sand drifted against its foot."""
    global pic
    k, flip, small, prints = [(0, 0, 1, "S"), (2, 0, 1, "s"), (3, 0, 1, "c"), (1, 1, 1, "C"), (0, 1, .74, "sc"), (1, 0, .85, "S")][n % 6]
    im = stone_cut(k)
    if flip:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    if small != 1:
        im = im.resize((int(128 * small),) * 2, Image.LANCZOS)
    a = np.asarray(im, np.float32).copy()
    rows_, cols_ = np.nonzero(a[..., 3] > 128)
    t, b, l, rr = rows_.min(), rows_.max(), cols_.min(), cols_.max()
    # the shells: cut from Gemini's first fossil slabs, pressed into the top face
    where_ = {"S": [((324, 153, 366, 179), .46, .36, 1)], "s": [((324, 153, 366, 179), .42, .40, .62), ((324, 153, 366, 179), .66, .30, .45)],
              "C": [((412, 153, 450, 178), .5, .38, 1)], "c": [((412, 153, 450, 178), .42, .42, .7)],
              "sc": [((324, 153, 366, 179), .36, .40, .6), ((412, 153, 450, 178), .64, .36, .55)]}[prints]
    for box, u, v, size in where_:
        m = marks.crop(box)
        m = np.asarray(m.resize((int(m.width * size), int(m.height * size)), Image.LANCZOS), np.float32)[..., :3]
        mh, mw = m.shape[:2]
        i0, j0 = int(t + (b - t) * v - mh / 2), int(l + (rr - l) * u - mw / 2)
        part = a[i0:i0 + mh, j0:j0 + mw, :3]
        Y, Z = np.mgrid[-1:1:mh * 1j, -1:1:mw * 1j]
        soft_ = (1 - step(.62, 1.0, np.hypot(Y, Z)))[..., None]
        part += (np.clip(part.mean((0, 1)) + (m - m.mean((0, 1))) * 1.25, 0, 255) - part) * soft_
    r2 = np.random.default_rng(300 + n)
    wave = nd.gaussian_filter1d(r2.standard_normal(a.shape[1]), 5) * 14
    lowest = np.array([np.nonzero(a[:, c, 3] > 128)[0].max(initial=0) for c in range(a.shape[1])])
    sink = (b - t) * .20 + wave                         # how deep the sand lies against it
    Y = np.arange(a.shape[0])[:, None]
    a[..., 3] *= np.clip(lowest - sink - Y, 0, 1)
    a[..., :3] *= C(1.0, .965, .90)                      # (a little of the sand's warmth)
    foot_ = np.clip((Y - (lowest - sink - 7)) / 7, 0, 1)[..., None] * .45      # sand dusted up its foot
    a[..., :3] += (C(226, 206, 166) - a[..., :3]) * foot_
    if WINTER:
        blob = nd.gaussian_filter(r2.standard_normal(a.shape[:2]), 7)
        cap = step(-.1, .5, blob / blob.std() - 2.2 * (Y - t) / (b - t) + .2)       # (a dusting, thickest at the back)
        cap = cap * np.clip((a[..., :3].mean(-1) - 120) / 70, 0, 1) * .8                # (the cracks and ink lines stay dark)
        a[..., :3] += (C(246, 247, 245) - a[..., :3]) * cap[..., None]
    x0, y0 = int(x - a.shape[1] / 2), int(y + 13 - b)
    ground = np.asarray(pic.crop((x0 - 30, y0, x0 + a.shape[1] + 30, y0 + a.shape[0] + 24)), np.float32).copy()
    G, Z = np.mgrid[0:ground.shape[0], 0:ground.shape[1]].astype(np.float32)
    cx_, cy_, w_ = 30 + (l + rr) / 2, b - (b - t) * .36, (rr - l) / 2
    shade = 1 - step(.75, 1.25, np.hypot((Z - cx_ - 5) / (w_ + 3), (G - cy_) / (w_ * .36)))
    ground[..., :3] *= 1 - .22 * shade[..., None]
    at = (slice(0, a.shape[0]), slice(30, 30 + a.shape[1]))
    al = a[..., 3:] / 255
    ground[at][..., :3] += (a[..., :3] - ground[at][..., :3]) * al
    pic.paste(Image.fromarray(np.clip(ground, 0, 255).astype(np.uint8), "RGBA"), (x0 - 30, y0))


things, noise_t = [], noise(2.2, 95)
for n, (i, j) in enumerate(fossils):
    x, y, _, _ = spot(j + .5, i + .5)
    things.append(("fossil", j + .5, i + .5, x, y, n, 0))
    side = 1 if n % 2 else -1                          # a few loose stones beside it
    x, y, a, b = spot(j + .5 + .95 * side, i + .5 - .25 * side)
    if not is_water[a, b] and n % 3 != 2:
        things.append(("loose", j + .5 + .95 * side, i + .5 - .25 * side, x, y, .6 + .12 * (n % 3), 0))
r = np.random.default_rng(91)
for _ in range(4000):
    cx, wy = r.uniform(1, W - 1), r.uniform(TOP + 1, H - 2)
    x, y, i, j = spot(cx, wy)
    if main[i, j] and 0.5 < deep[i, j] < 2.0 and sum(t[0] == "rock" for t in things) < BEACH_HERE["rocks"]:
        kind, scale, gap = "rock", r.choice([.34, .45, .6, .8]) * (1.1 - deep[i, j] * .2), 3.0
    elif not is_water[i, j] and level[i, j] >= 2 and path[i, j] > .5 and 0.1 < rock[i, j] < 9 and noise_t[i, j] > .12 and sum(t[0] == "tuft" for t in things) < BEACH_HERE["tufts"]:
        kind, scale, gap = "tuft", r.uniform(.45, .85), 0.75
    else:
        continue
    if any(t[0] == "fossil" and np.hypot(cx - t[1], wy - t[2]) < 1.25 for t in things):
        continue
    if all((cx - t[1]) ** 2 + (wy - t[2]) ** 2 > max(gap, t[6]) ** 2 for t in things if t[0] == kind):
        things.append((kind, cx, wy, x, y, scale, gap))
for kind, cx, wy, x, y, scale, _ in sorted(things, key=lambda t: t[1] + t[2]):
    n = int(cx * 91 + wy * 57)
    if kind == "fossil":
        fossil(scale, x, y)                            # (scale = which slab)
        continue
    if kind == "loose":
        im, foot = stone_cut(4), (64, 118)
    elif kind == "rock":
        im = stone_cut(5 + n % 4)
        a = np.asarray(im, np.float32).copy()
        base = np.nonzero(a[..., 3].max(1) > 60)[0].max()
        up = base - np.arange(128)[:, None, None]
        a[..., :3] *= np.where(up < 9, 0.72, np.where(up < 13, 0.86, 1.0))      # wet to a hand above the water
        a[base - 3:, :, 3] = 0
        im, foot = Image.fromarray(a.astype(np.uint8), "RGBA"), (64, base - 4)
        # its rings on the water
        wide = np.count_nonzero(a[max(base - 12, 0):base, :, 3].max(0) > 60) * scale
        ring = np.asarray(pic, np.float32).copy()
        Y, Z = np.mgrid[0:ph, 0:pw]
        e = np.sqrt(((Z - x) / (wide * .56 + 3)) ** 2 + ((Y - y) / (wide * .22 + 3)) ** 2)
        wob = np.sin(np.arctan2(Y - y, Z - x) * 3 + n) > -0.55
        ring[..., :3] += ((np.abs(e - 1.0) < .09) & wob)[..., None] * 70 + ((np.abs(e - 1.45) < .05) & ~wob)[..., None] * 38
        pic = Image.fromarray(np.clip(ring, 0, 255).astype(np.uint8), "RGBA")
    else:
        im, foot = tufts.crop(((n % 3) * 96, 0, (n % 3) * 96 + 48, 48)), (24, 46)
        if WINTER:                                     # dry and gold
            a = np.asarray(im, np.float32).copy()
            a[..., :3] = a[..., 1:2] * C(1.12, .95, .68)
            im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
    if n % 2:
        im, foot = im.transpose(Image.FLIP_LEFT_RIGHT), (im.width - foot[0], foot[1])
    size = (max(1, int(im.width * scale)), max(1, int(im.height * scale)))
    layer = Image.new("RGBA", pic.size)
    layer.paste(im.resize(size, Image.LANCZOS), (int(x - foot[0] * scale), int(y - foot[1] * scale)))
    pic = Image.alpha_composite(pic, layer)

# --- where the moving foam lies: short stretches of the lake's edge ----------
edge = main & ~nd.binary_erosion(main)
gy, gx = np.gradient(nd.gaussian_filter(d, 6))
foam, taken = [], []
for i, j in r.permutation(np.argwhere(edge)):
    cx, wy = j / Q - PAD, i / Q - PAD
    if not (1 < cx < W - 1 and TOP < wy < H - 1):
        continue
    nx, ny = -gx[i, j], -gy[i, j]                       # out to the lake
    if nx + ny < 0.2 * np.hypot(nx, ny) or any((cx - a) ** 2 + (wy - b) ** 2 < 1.1 for a, b in taken):
        continue
    taken.append((cx, wy))
    L = np.hypot(nx, ny)
    foam.append((((cx - wy) * 16), (cx + wy) * 8 - WATER_H / 2, (nx - ny) / L * 8, (nx + ny) / L * 4, nx > ny))

pieces = []
for n, (px, py) in enumerate((px, py) for py in range(0, ph, 1024) for px in range(0, pw, 1024)):
    part = pic.crop((px, py, min(px + 1024, pw), min(py + 1024, ph)))
    box = part.getchannel("A").getbbox()
    name = "shore_%s_%d.png" % (NAME, n + 1)
    if not box:
        continue
    part.crop(box).save(os.path.join(OUT, name))
    pieces.append((name, (left + px + box[0]) / 2, (top + py + box[1]) / 2, part.crop(box).size))
with open(os.path.join(ROOT, "data", "shore_%s.lua" % NAME), "w") as f:
    f.write("-- Made by tools/paint_shore.py: don't edit by hand. x, y = screen units from the place's corner.\nreturn {\n  pieces = {\n")
    for name, x, y, _ in pieces:
        f.write('    { file = "%s", x = %.1f, y = %.1f },\n' % (name, x, y))
    f.write("  },\n  -- x, y, the way out to the lake (dx, dy), and which way the shore runs\n  foam = {\n")
    for x, y, dx, dy, east in foam:
        f.write("    { x = %.1f, y = %.1f, dx = %.1f, dy = %.1f, east = %s },\n" % (x, y, dx, dy, str(bool(east)).lower()))
    # (a sum of the map's letters: tests/shore_painting.lua says when they've changed since)
    letters_sum = 0
    for ch in "".join(rows):
        letters_sum = (letters_sum * 31 + ord(ch)) % 1000003
    f.write("  },\n  letters = %d,\n}\n" % letters_sum)
print(pieces, len(foam), "foam")
if PREVIEW:
    back = Image.new("RGBA", pic.size, (150, 160, 105, 255)); back.alpha_composite(pic); back.convert("RGB").save(PREVIEW)
