#!/usr/bin/env python3
"""Find the hair and the skin in the heroes' painted sheets.

Hair, boots, axe handles and earth are nearly the same brown, and skin is close
to the apron, so colour alone isn't enough (src/wardrobe.lua). This looks at the
shapes too: the hair is the big brown patch at the top of each figure.

Writes one small picture per sheet to assets/sprites/masks/: red = hair, green =
skin. The game reads them only when the hero's look changes (never kept in video
memory). Run again whenever a hero sheet in assets/sprites/painted/ changes:

    python3 tools/make_hero_masks.py            # needs Pillow
"""
import colorsys
import os
from concurrent.futures import ProcessPoolExecutor
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
PAINTED = os.path.join(ROOT, "assets/sprites/painted")
MASKS = os.path.join(ROOT, "assets/sprites/masks")
# every outfit (tools/pack_hero_looks.py), all with the same size of frame
# (the ones worn in pieces are in art_raw/looks/, their masks beside them: tools/cut_clothes.py)
RAW = os.path.join(ROOT, "art_raw/looks")
SHEETS = sorted({f"looks/{f[:-4]}" for d in (os.path.join(PAINTED, "looks"), RAW)
                 for f in os.listdir(d) if f[:5] in ("thea_", "theo_")})
FRAME = (96, 100)
# the yellowest hue that is still skin, where the apron comes close to it
YELLOWEST = {"thea": 32, "theo": 32}
# the brightest that hair can be (Leo's has light streaks)
BRIGHTEST = {"thea": 0.76, "theo": 0.88}
# the reddest hue that is still skin, where the clothes are pink
REDDEST = {"looks/thea_hanfu": 13}
HEAD_HIGH = 23             # from the top of the hair to the end of the ponytail, in pixels
AROUND = [(-1, -1), (0, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (0, 1), (1, 1)]


def hsv(p):
    h, s, v = colorsys.rgb_to_hsv(p[0] / 255, p[1] / 255, p[2] / 255)
    return h * 360, s, v


def hairy(p, dark, brightest=0.76):
    h, s, v = hsv(p)
    if dark and p[3] > 60 and v <= 0.47:      # near-black hair (Thea since 2026-12-21)
        return True
    return p[3] > 12 and (h <= 31 or h >= 350) and s >= (0.42 if v <= 0.76 else 0.5) and v <= brightest


def skinny(p):
    h, s, v = hsv(p)
    return p[3] > 100 and 4 <= h <= 38 and 0.22 <= s <= 0.62 and v >= 0.84


def erode(px):
    return {(x, y) for x, y in px if all((x + a, y + b) in px for a, b in AROUND)}


def grow(px, allowed):
    return px | {(x + a, y + b) for x, y in px for a, b in AROUND if (x + a, y + b) in allowed}


def patches(px):
    """Groups of touching pixels, biggest first."""
    left, out = set(px), []
    while left:
        todo, group = [left.pop()], set()
        while todo:
            x, y = todo.pop()
            group.add((x, y))
            for a, b in AROUND:
                q = (x + a, y + b)
                if q in left:
                    left.remove(q)
                    todo.append(q)
        out.append(group)
    return sorted(out, key=len, reverse=True)


def box(px):
    xs, ys = [x for x, _ in px], [y for _, y in px]
    return min(xs), min(ys), max(xs), max(ys)


def frame_masks(im, dark=False, yellowest=38, brightest=0.76, reddest=4):
    """The hair pixels and the skin pixels of one frame."""
    w, h = im.size
    at = {(x, y): im.getpixel((x, y)) for x in range(w) for y in range(h)}
    solid = {q for q, p in at.items() if p[3] > 12}
    if not solid:
        return set(), set()
    top = min(y for _, y in solid)        # hair is only near the top: a red coat is as brown as Leo's
    brown = {q for q in solid if q[1] <= top + HEAD_HIGH and hairy(at[q], dark, brightest)}
    cores = [g for g in patches(erode(brown)) if len(g) >= 4]
    heads = [g for g in cores if box(g)[1] < h * 0.45]
    if not heads:                         # only fists and a boot (the over-the-tool picture)
        return set(), {q for q in solid if q[1] < h * 0.78 and 4 <= hsv(at[q])[0] <= 38 and hsv(at[q])[2] >= 0.7}
    head = max(heads, key=len)
    x0, y0, x1, y1 = box(head)
    hair = set(head)
    for g in cores:                       # the ponytail and loose locks beside it
        a0, b0, a1, b1 = box(g)
        if g is not head and a0 >= x0 - 16 and a1 <= x1 + 16 and b0 >= y0 and b1 <= y1 + 8:
            hair |= g
    for _ in range(2):
        hair = grow(hair, brown)
    if dark:                              # the thin lock down the far side of Thea's face
        lock = {q for q in brown if x1 - 5 <= q[0] <= x1 + 3 and q[1] <= y1 + 9}
        for _ in range(9):
            hair = grow(hair, lock)
    face_box = (x0 - 2, y0, x1 + 2, y1 + 9)

    skin = set()
    for g in patches({q for q in solid if skinny(at[q]) and reddest <= hsv(at[q])[0] <= yellowest} - hair):
        # (a sheet with a limit has an apron nearly skin-coloured: skip specks without real pink)
        if len(g) >= 5 and (yellowest == 38 or sum(hsv(at[q])[0] <= 29 for q in g) >= 3):
            skin |= g
    # shaded skin: a little darker, right beside bright skin
    shade = {q for q in solid - hair
             if reddest <= hsv(at[q])[0] <= min(34, yellowest) and 0.25 <= hsv(at[q])[1] <= 0.6 and hsv(at[q])[2] >= 0.62}
    skin = grow(skin, shade)
    face = {q for q in shade if face_box[0] <= q[0] <= face_box[2] and face_box[1] <= q[1] <= face_box[3]}
    skin = grow(skin, face)
    # forearms and far hands were painted a little see-through; the apron is solid.
    # (2x2 blocks only, so the apron's soft one-pixel edge isn't picked up)
    thin = {q for q in solid - hair
            if 60 < at[q][3] < 250 and 14 <= hsv(at[q])[0] <= 37
            and 0.14 <= hsv(at[q])[1] <= 0.62 and hsv(at[q])[2] >= 0.56}
    arms = set()
    for x, y in thin:
        block = {(x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1)}
        if block <= thin:
            arms |= block
    for g in patches(arms):
        if len(grow(g, skin) & skin) >= 3 or sum(skinny(at[q]) for q in g) >= 3:
            skin |= g
    return hair, skin


def one(name):
    (fw, fh), dark = FRAME, "thea" in name
    hero = "thea" if dark else "theo"
    raw = os.path.join(RAW, os.path.basename(name) + ".png")
    im = Image.open(raw if os.path.exists(raw) else os.path.join(PAINTED, name + ".png")).convert("RGBA")
    mask = Image.new("RGB", im.size)
    for top in range(0, im.height, fh):
        for left in range(0, im.width, fw):
            hair, skin = frame_masks(im.crop((left, top, left + fw, top + fh)), dark=dark,
                                     yellowest=YELLOWEST[hero], brightest=BRIGHTEST[hero], reddest=REDDEST.get(name, 4))
            for x, y in skin:
                mask.putpixel((left + x, top + y), (0, 255, 0))
            for x, y in hair:
                mask.putpixel((left + x, top + y), (255, 0, 0))
    mask.save(os.path.join(RAW, "masks", os.path.basename(name) + ".png") if os.path.exists(raw) else os.path.join(MASKS, name + ".png"))


def main():
    os.makedirs(os.path.join(MASKS, "looks"), exist_ok=True)
    os.makedirs(os.path.join(RAW, "masks"), exist_ok=True)
    with ProcessPoolExecutor() as pool:
        list(pool.map(one, SHEETS))
    print(len(SHEETS), "masks")


if __name__ == "__main__":
    main()
