#!/usr/bin/env python3
"""Cut the painted outfits into tops, bottoms, shoes and an apron that mix.

Every outfit was painted in the same poses (tools/pack_hero_looks.py), so a top
from one sits on the bottoms of another. This sorts each outfit's pixels into
parts by colour, near where the tank top and jeans have theirs, and writes one
sheet per piece (same layout as the outfits) to assets/sprites/painted/clothes/,
its hair and skin mask to assets/sprites/masks/clothes/, and the store's little
pictures to clothes/shop.png. What each piece is called: data/outfits.lua.

    python3 tools/cut_clothes.py [folder for a preview]      # needs Pillow, numpy, scipy

The outfits that are only worn in pieces live in art_raw/looks/, the ones worn
whole in assets/sprites/painted/looks/. Run tools/make_hero_masks.py first if an
outfit changed.
"""
import os
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SOURCES = [os.path.join(ROOT, p) for p in ("art_raw/looks", "assets/sprites/painted/looks")]
MASKS = [os.path.join(ROOT, p) for p in ("art_raw/looks/masks", "assets/sprites/masks/looks")]
OUT = os.path.join(ROOT, "assets/sprites/painted/clothes")
OUT_MASKS = os.path.join(ROOT, "assets/sprites/masks/clothes")
FW, FH, W, H = 96, 100, 864, 200
X, Y = np.meshgrid(np.arange(W) % FW, np.arange(H) % FH)
COL = np.meshgrid(np.arange(W) // FW, np.arange(H))[0]
TOP, BOTTOM, SHOES, LEGS = 1, 2, 3, 4


# ------------------------------------------------------------ colours
def grey(h, s, v): return (s < 0.34) & (v < 0.52) & ((h < 75) | (s < 0.12))
def slacks(h, s, v): return (v < 0.68) & ((h > 50) | (s < 0.2))
def denim(h, s, v): return (h > 180) & (h < 245) & (s > 0.10)
def green(h, s, v): return (h > 70) & (h < 175) & (s > 0.08)
def green_plaid(h, s, v): return green(h, s, v) | ((h > 35) & (h < 80) & (s < 0.28) & (v > 0.45))
def blue_plaid(h, s, v): return (h > 180) & (h < 260) & (s > 0.08)
def navy(h, s, v): return (h > 195) & (h < 265) & (s > 0.10) & (v < 0.47)
def pale_grey(h, s, v): return (s < 0.17) & (v > 0.27)
def brown(h, s, v): return (h > 3) & (h < 34) & (s > 0.36) & (v < 0.70)
def tan(h, s, v): return (h > 22) & (h < 44) & (s > 0.28) & (s < 0.66) & (v > 0.42)
def dark(h, s, v): return v < 0.36
def anything(h, s, v): return v >= 0


def hsv(a):
    rgb = a[..., :3] / 255.0
    hi, lo = rgb.max(-1), rgb.min(-1)
    d = np.where(hi > lo, hi - lo, 1)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    h = np.where(hi == r, ((g - b) / d) % 6, np.where(hi == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    return np.where(hi > lo, h, 0), np.where(hi > 0, (hi - lo) / np.maximum(hi, 1e-6), 0), hi


def from_hsv(h, s, v):
    i = (h / 60) % 6
    f = lambda n: v - v * s * np.clip(np.minimum((n + i) % 6, 4 - (n + i) % 6), 0, 1)
    return np.stack([f(5), f(3), f(1)], -1)


def recoloured(a, where, hue, sat, light=1.0):
    """The same cloth in another colour, keeping its light and shade."""
    h, s, v = hsv(a)
    o = a.copy()
    o[where, :3] = (from_hsv(np.full(h.shape, float(hue)), np.full(h.shape, float(sat)), np.clip(v * light, 0, 1))[where] * 255).round()
    return o


# ------------------------------------------------------------ sorting pixels
def read(folders, name, mode):
    for f in folders:
        p = os.path.join(f, name + ".png")
        if os.path.exists(p):
            return np.array(Image.open(p).convert(mode))
    raise SystemExit("no picture called " + name)


def islands(m):
    lab, n = nd.label(m, np.ones((3, 3)))
    return lab, nd.sum(m, lab, range(1, n + 1)) if n else []


def frames_nearest(seeds, solid):
    """Every solid pixel takes the part of the closest sorted one in its own frame."""
    out = np.zeros(seeds.shape, int)
    for r in range(2):
        for c in range(W // FW):
            at = np.s_[r * FH:(r + 1) * FH, c * FW:(c + 1) * FW]
            if seeds[at].any():
                i = nd.distance_transform_edt(seeds[at] == 0, return_distances=False, return_indices=True)
                out[at] = np.where(solid[at], seeds[at][i[0], i[1]], 0)
    return out


def sort_parts(a, bottom, shoe, zones=None, legs=False):
    """Which part each pixel of an outfit belongs to. zones = the jeans' parts."""
    solid = a[..., 3] > 100
    h, s, v = hsv(a)
    line = (v < 0.25) & solid                       # outlines belong to whatever they go round
    if zones is None:                               # the jeans themselves
        low = Y > np.where(COL == 6, 66, 49)
        # (crouching from the front, the forward boot stands taller than the one she kneels on)
        shin = (COL == 6) & (np.arange(H)[:, None] < FH) & (X > 53) & (Y > 77)
        feet = (Y > np.where(COL == 6, 86, 78)) | ((COL == 2) & (X < 33) & (Y > 62)) | shin
    else:
        low = nd.binary_dilation(zones == BOTTOM, iterations=4)
        feet = nd.binary_dilation(zones == SHOES, iterations=3)
    skin = (h > 12) & (h < 34) & (s > 0.2) & (s < 0.6) & (v > 0.72)
    seeds = np.where(solid & ~line, TOP, 0)
    seeds[bottom(h, s, v) & solid & ~line & low & ~skin] = BOTTOM
    seeds[shoe(h, s, v) & solid & (~line | (shoe is dark)) & feet & ~skin] = SHOES
    if zones is None:                               # the pale cuff above that boot
        seeds[shin & solid & ~line & ~skin & (seeds == TOP) & (Y < 88)] = BOTTOM
    for k in (TOP, BOTTOM, SHOES):                  # specks join what's round them
        lab, sizes = islands(seeds == k)
        for i, z in enumerate(sizes, 1):
            if z < 16:
                seeds[lab == i] = 0
    if legs:                                        # bare legs: skin where the jeans' look has jeans or boots
        seeds[skin & solid & (zones == BOTTOM)] = LEGS
    if zones is not None:                           # and a heel in a slipper isn't part of the top
        seeds[(seeds == TOP) & skin & (zones == SHOES)] = LEGS
    parts = frames_nearest(seeds, a[..., 3] > 0)
    # a stray bit of "top" away from the body (a pale trouser cuff) is part of the bottoms
    for r in range(2):
        for c in range(8):
            at = np.s_[r * FH:(r + 1) * FH, c * FW:(c + 1) * FW]
            lab, sizes = islands(parts[at] == TOP)
            for i in range(1, len(sizes) + 1):
                bit = lab == i
                if i != 1 + int(np.argmax(sizes)) and skin[at][bit].mean() < 0.25 and Y[at][bit].min() > 60:
                    parts[at][bit] = BOTTOM
    # the last column: the two fists go with the top, the front boot with the shoes
    over = (COL == 8) & (parts > 0)
    parts[over] = np.where(Y[over] > 72, SHOES, TOP)
    return parts


def only(a, where):
    o = a.copy()
    o[~where] = 0
    return o


def over(*layers):
    im = Image.fromarray(layers[0])
    for l in layers[1:]:
        im = Image.alpha_composite(im, Image.fromarray(l))
    return np.array(im)


# ------------------------------------------------------------ one hero's pieces
def pieces_of(who):
    looks, masks = {}, {}

    def look(n):
        if n not in looks:
            looks[n], masks[n] = read(SOURCES, f"{who}_{n}", "RGBA"), read(MASKS, f"{who}_{n}", "RGB")
        return looks[n]

    out = {}

    def keep(name, picture, n, where):
        mask = masks[n].copy()
        mask[~where] = 0
        out[name] = (picture, mask)

    thea = who == "thea"
    tank = look("tank")
    zones = sort_parts(tank, denim, brown)
    # the tank's waist, tucked under every top, so a short one leaves no gap
    waist = (zones == TOP) & (Y > 44) & (masks["tank"][..., 1] < 128) & (COL < 8)
    waist = nd.binary_erosion(waist, np.ones((1, 3)))
    for r in range(2):                               # (just the waist, not bits of outline round her hands)
        for c in range(8):
            at = np.s_[r * FH:(r + 1) * FH, c * FW:(c + 1) * FW]
            lab, sizes = islands(waist[at])
            if len(sizes):
                waist[at] = lab == 1 + int(np.argmax(sizes))
    waist = only(tank, waist)

    # tops
    def top(name, n, bottom, change=None, legs=False, shoe=brown, under=None):
        a = look(n)
        where = sort_parts(a, bottom, shoe, zones, legs) == TOP
        picture = only(a, where)
        if change:
            picture = change(picture)
        keep("top_" + name, over(waist if under is None else under, picture), n, where)

    def cloth(a, skin_of):                           # a top's cloth: neither skin, hair nor outline
        m = masks[skin_of]
        return (a[..., 3] > 0) & (m[..., 0] < 128) & (m[..., 1] < 128) & (COL >= 0)

    look("tunic")
    shirt = look("everyday")
    h, s, v = hsv(shirt)
    blue = (shirt[..., 3] > 200) & (h > 195) & (h < 225) & (s > 0.15) & (v > 0.45)
    hue, sat = np.median(h[blue]), np.median(s[blue])

    def fabric(a):                                   # the tunic's cloth, whichever colour it was painted
        hh, ss, vv = hsv(a)
        c = cloth(a, "tunic") & (vv > 0.3)
        return c & ((hh > 185) & (hh < 235) & (ss > 0.1) if thea else ((hh < 70) & (ss < 0.32) & (vv > 0.45)))

    if thea:
        top("shirt", "tunic", grey)
        top("tunic", "tunic", grey, lambda a: recoloured(a, fabric(a), 40, 0.14, 1.22))
    else:
        top("shirt", "tunic", grey, lambda a: recoloured(a, fabric(a), hue, sat, 0.86))
        top("tunic", "tunic", grey)
    top("tank", "tank", denim)
    top("tee", "pyjamas", green_plaid if thea else blue_plaid)
    sweat = navy if thea else pale_grey             # the sweatpants' colour
    # (behind it, the waist in the hoodie's own blue, or white shows under the hem)
    top("hoodie", "hoodie", sweat, under=recoloured(waist, waist[..., 3] > 0, 216, *((0.12, 0.66) if thea else (0.36, 0.46))))
    top("winter_coat", "winter", grey)
    top("wool_coat", "winter_date", grey)
    # the jacket hangs open: her shirt comes down over the jeans (it was tucked into the green
    # skirt, whose waistband and scraps go), and his belt sits on denim. No scraps down the legs
    def open_jacket(a):
        hh, ss, vv = hsv(a)
        skin = masks["spring_date"][..., 1] > 128
        band = (hh > 60) & (hh < 200) & (ss > 0.12) & (a[..., 3] > 0) & (COL < 8)
        a = recoloured(a, band & (Y < 64), 40, 0.16, 2.2) if thea else a.copy()
        a[(COL == 3) & (Y > 63) & ~skin] = 0
        bent = (COL == 4) & (np.arange(H)[:, None] < FH) & (Y > 56)
        a[bent & ((Y > 70) | (band & ~nd.binary_dilation(skin)))] = 0
        for r in range(2):
            for c in range(8):
                at = np.s_[r * FH:(r + 1) * FH, c * FW:(c + 1) * FW]
                lab, sizes = islands(a[at][..., 3] > 0)
                for i in range(1, len(sizes) + 1):
                    bit = lab == i
                    if i != 1 + int(np.argmax(sizes)) and c < 8 and Y[at][bit].min() > 50 and skin[at][bit].mean() < 0.2:
                        a[at][bit] = 0
        return a
    top("jacket", "spring_date", green if thea else grey, open_jacket, legs=thea,
        under=only(waist, COL != 4) if thea else recoloured(waist, waist[..., 3] > 0, 208, 0.36, 0.62))
    top("raincoat", "raincoat", grey)
    if not thea:
        top("summer_shirt", "summer_date", slacks)

    # her cloth goes on a little way behind her hands when she bends, so no gap shows round them
    def behind_hands(picture):
        if not thea:
            return picture
        o = picture.copy()
        for r in range(72, 56, -1):                  # (up from the thigh, a row at a time)
            for x in range(FW * 4 + 45, FW * 4 + 58):
                below = [y for y in range(r + 1, r + 6) if picture[y, x, 3] > 200]
                if o[r, x, 3] < 255 and below:
                    o[r, x] = picture[below[-1], x]
        return o

    # bottoms: each with the jeans' waist behind it in its own colour, for short tops
    jeans = zones == BOTTOM

    def bottom(name, n, colour, legs=False):
        a = look(n)
        parts = sort_parts(a, colour, brown, zones, legs)
        own = parts == BOTTOM
        picture = only(a, own | (parts == LEGS))
        h1, s1, v1 = hsv(a)
        m = own & (v1 > 0.3)
        band = jeans & ((Y < 64) | (COL == 6) | (name in ("trousers", "sweatpants")))      # (painted short, for tall boots)
        light = np.median(v1[m]) / np.median(hsv(tank)[2][jeans & (hsv(tank)[2] > 0.3)])
        behind = recoloured(only(tank, band), band, np.median(h1[m]), np.median(s1[m]), light)
        keep("bottom_" + name, over(behind, picture) if legs else behind_hands(over(behind, picture)), n, parts == LEGS)

    keep("bottom_jeans", behind_hands(only(tank, jeans)), "tank", zones < 0)
    bottom("trousers", "tunic", grey)
    bottom("pyjamas", "pyjamas", green_plaid if thea else blue_plaid)
    bottom("sweatpants", "hoodie", sweat)
    if thea:
        bottom("skirt", "spring_date", green, True)
    else:
        bottom("slacks", "summer_date", slacks)

    # shoes. Low ones bring the bare ankle above them, up to under the shortest cuff
    boots = zones == SHOES
    keep("shoes_boots", only(tank, boots), "tank", zones < 0)
    bare = look("underthings")
    # (from just inside the cuffs down)
    above = np.zeros((9, 3), bool)
    above[4:] = True                                 # (reaches up, not down)
    inside = nd.binary_dilation(boots, above, iterations=2) & nd.binary_erosion(jeans, np.ones((1, 3)))
    cuff = (nd.binary_dilation(boots, iterations=2) | inside) & (bare[..., 3] > 0)
    feet = cuff | ((COL == 8) & (Y > 72))
    keep("shoes_bare", only(bare, feet), "underthings", feet)
    for name, n in (("slippers", "pyjamas"), ("sandals" if thea else "loafers", "summer_date")):
        a = look(n)
        if name == "loafers":                        # painted winding up the other way, seen from behind: turn his feet round
            a, at = a.copy(), np.s_[FH:, 3 * FW:4 * FW]
            a[at] = a[at][:, ::-1]
        near = nd.binary_dilation(boots, iterations=2)
        h1, s1, v1 = hsv(a)
        cloth_there = ((green_plaid if thea else blue_plaid) if n == "pyjamas" else green if thea else slacks)(h1, s1, v1)
        cloth_there &= (h1 > 45) | (s1 < 0.15)
        cloth_there = nd.binary_dilation(cloth_there & (a[..., 3] > 0) & (v1 > 0.2), iterations=1) if not thea or n == "pyjamas" else cloth_there
        foot = near & (a[..., 3] > 0) & ~cloth_there
        lab, sizes = islands(foot)                       # (no scraps of sock)
        foot = np.isin(lab, [i for i, z in enumerate(sizes, 1) if z > 12])
        # the foot itself is this outfit's, the ankle above it the bare one's. The bare foot
        # stops one pixel away beside and under the shoe, but touches it from above.
        beside = np.array([[0, 0, 0], [1, 1, 1], [1, 1, 1]], bool)
        picture = over(only(bare, feet & ~nd.binary_dilation(foot, beside)), only(a, foot))
        lab, sizes = islands(picture[..., 3] > 60)
        scraps = np.isin(lab, [i for i, z in enumerate(sizes, 1) if z < 30]) & (COL < 8)
        keep("shoes_" + name, only(picture, ~nd.binary_dilation(scraps)), n, foot)

    # one-piece clothes whose shoes can still be changed
    whole = [("overalls", denim), ("plaid", denim), ("coveralls", anything), ("dress", denim)]
    if thea:
        whole.append(("summer_date", anything))
    for n, _ in whole:
        a = look(n)
        parts = sort_parts(a, lambda h, s, v: v < 0, brown, zones)
        keep("full_" + n, only(a, parts != SHOES), n, parts != SHOES)

    # the apron: the everyday clothes' tan cloth and strings
    a = shirt
    h, s, v = hsv(a)
    skin = masks["everyday"][..., 1] > 128
    m = tan(h, s, v) & (a[..., 3] > 100) & ~skin & (masks["everyday"][..., 0] < 128) & (Y > np.where(COL == 6, 52, 26)) & (COL < 8) & ~boots
    lab, sizes = islands(m)
    m = np.isin(lab, [i for i, z in enumerate(sizes, 1) if z > 12])
    front = np.arange(H)[:, None] < FH               # (the back is only strings: filling between them takes the shirt too)
    m = (nd.binary_closing(m, np.ones((3, 3)), iterations=2) & front) | m
    m &= ~skin
    m |= nd.binary_dilation(m) & (v < 0.42) & (h < 50) & (a[..., 3] > 100) & ~skin & (masks["everyday"][..., 0] < 128) & (Y > 26)      # its outline
    keep("extra_apron", only(a, m), "everyday", zones < 0)
    return who, out


def little_pictures(both):
    """The store's and the mirror's picture of each piece: worn, or close up for shoes. And where each one is."""
    cells, lines = [], []
    for who, p in both.items():
        for name in p:
            kind = name.split("_")[0]
            parts = {"shoes": "shoes_boots", "bottom": "bottom_jeans", "top": "top_tank"}
            parts[kind] = name
            order = [parts["shoes"], name] if kind == "full" else [parts["shoes"], parts["bottom"], parts["top"]]
            if kind == "extra":
                order.append(name)
            im = Image.fromarray(over(*[p[n] for n in order])).crop((0, 0, FW, FH))
            if kind == "shoes":
                im = im.crop((24, 64, 72, 100)).resize((48, 36), Image.LANCZOS)
            else:
                im = im.resize((48, 50), Image.LANCZOS)
            cells.append(im)
            lines.append(f"  {who}_{name} = {{ row = {(len(cells) - 1) // 10 + 1}, frames = {{ {(len(cells) - 1) % 10 + 1} }} }},")
        for f in sorted(os.listdir(SOURCES[1])):              # and the clothes worn whole
            if f.startswith(who) and "everyday" not in f:
                cells.append(Image.open(os.path.join(SOURCES[1], f)).convert("RGBA").crop((0, 0, FW, FH)).resize((48, 50), Image.LANCZOS))
                lines.append(f"  {f[:-4]} = {{ row = {(len(cells) - 1) // 10 + 1}, frames = {{ {(len(cells) - 1) % 10 + 1} }} }},")
    sheet = Image.new("RGBA", (480, 50 * -(-len(cells) // 10)))
    for i, im in enumerate(cells):
        sheet.paste(im, (i % 10 * 48, i // 10 * 50 + 50 - im.height))
    sheet.save(os.path.join(OUT, "shop.png"), optimize=True)
    with open(os.path.join(ROOT, "data/clothes_art.lua"), "w") as f:
        f.write("-- data/clothes_art.lua: written by tools/cut_clothes.py. Don't edit by hand.\n"
                "-- Every piece of clothing in assets/sprites/painted/clothes/, and where its little\n"
                "-- picture is in clothes/shop.png.\nreturn {\n" + "\n".join(lines) + "\n}\n")


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(OUT_MASKS, exist_ok=True)
    with ProcessPoolExecutor() as pool:
        both = dict(pool.map(pieces_of, ("thea", "theo")))
    little_pictures({who: {k: v[0] for k, v in out.items()} for who, out in both.items()})
    for who, out in both.items():
        for name, (picture, mask) in out.items():
            Image.fromarray(picture).save(os.path.join(OUT, f"{who}_{name}.png"), optimize=True)
            if mask.any():
                Image.fromarray(mask).save(os.path.join(OUT_MASKS, f"{who}_{name}.png"), optimize=True)
        print(who, len(out), "pieces")
    if len(sys.argv) > 1:
        for who, out in both.items():
            p = {k: v[0] for k, v in out.items()}
            names = lambda k: [n for n in p if n.startswith(k)]
            rows = [over(p["shoes_boots"], p[b], p[t]) for t in names("top") for b in ("bottom_jeans",)]
            rows += [over(p["shoes_boots"], p[b], p["top_tank"]) for b in names("bottom")]
            rows += [over(p[s], p[b], p["top_tee"]) for s in names("shoes") for b in ("bottom_jeans", names("bottom")[-1])]
            rows += [over(p["shoes_boots"], p[f]) for f in names("full")]
            rows += [over(p["shoes_boots"], p["bottom_trousers"], p["top_shirt"], p["extra_apron"]), over(p["shoes_slippers"], p["bottom_jeans"], p["top_tee"], p["extra_apron"])]
            sheet = Image.new("RGBA", (1536, 100 * len(rows)), (139, 166, 115, 255))
            for i, r in enumerate(rows):
                im = Image.fromarray(r)
                sheet.alpha_composite(im.crop((0, 0, 768, 100)), (0, i * 100))
                sheet.alpha_composite(im.crop((0, 100, 768, 200)), (768, i * 100))
            sheet.convert("RGB").save(os.path.join(sys.argv[1], who + "_mixed.png"))
            print(len(rows), "rows")


if __name__ == "__main__":
    main()
