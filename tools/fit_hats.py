#!/usr/bin/env python3
"""Fit the painted hats onto Thea's and Leo's heads, in every pose.

The heroes' heads are the same drawing in each pose, moved and tilted. So a hat is
placed by hand once, on the standing picture (HATS and BROW below), and this finds how
the head moved in the other poses and moves the hat the same way.

Reads art_raw/hats/<hat>.png (and <hat>_back.png, seen from behind; without one the
front stands in). Writes to assets/sprites/painted/hats/:
  <hero>_<hat>.png   the hat alone, laid over the clothes (src/wardrobe.lua)
  <hero>_<hat>_cut.png  see-through where the hair is under the hat
  shop.png           the little pictures, one per hat, in the order of HATS
Same layout as the outfits, but each picture is TALL pixels higher, for the pompom.

    python3 tools/fit_hats.py [folder for a preview]      # needs Pillow, numpy, scipy
"""
import math
import os
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image, ImageDraw, ImageOps
from scipy import ndimage as nd

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
RAW = os.path.join(ROOT, "art_raw/hats")
MASKS = os.path.join(ROOT, "assets/sprites/masks/looks")
LOOKS = os.path.join(ROOT, "assets/sprites/painted/looks")
OUT = os.path.join(ROOT, "assets/sprites/painted/hats")
HAIR = os.path.join(ROOT, "assets/sprites/painted/hair")
HAIR_MASKS = os.path.join(ROOT, "assets/sprites/masks/hair")
STYLES = {"thea": ["low_ponytail", "bob", "braid", "pixie"], "theo": ["side_part", "curls"]}   # new haircuts
TAILS = {"low_ponytail", "braid"}            # these hang out under every hat, the trapper hat too
FW, FH, TALL, POSES = 96, 100, 16, 8        # (the ninth picture is only fists and a boot)

# mirrored?, width in pixels, tilt in degrees (+ = anticlockwise), and the spot of the
# hat that sits on the brow: how far across and down its picture
HATS = {
    "sun":     (True,  30, -10, 0.50, 0.60),
    "felt":    (True,  24,  -3, 0.52, 0.74),
    "flatcap": (True,  22,  -4, 0.47, 0.74),
    "bucket":  (True,  24, -12, 0.46, 0.63),
    "toque":   (True,  19, -14, 0.50, 0.70),
    "trapper": (True,  19,   0, 0.50, 0.34),
    "headscarf": (True, 22, -6, 0.52, 0.52),
}
# the same for the pictures from behind, which are painted level (so no tilt)
BACKS = {
    "sun":     (False, 30, 0.49, 0.62),
    "felt":    (True,  24, 0.50, 0.68),
    "flatcap": (False, 22, 0.47, 0.80),
    "bucket":  (False, 23, 0.50, 0.66),
    "toque":   (True,  19, 0.50, 0.80),
    "trapper": (False, 19, 0.47, 0.40),
    "headscarf": (False, 21, 0.52, 0.45),
}
# the brow on the standing picture: front, back. And the box round the skull, without the ponytail
BROW = {"thea": ((50, 17), (50, 17)), "theo": ((49, 16), (49, 16))}
SKULL = (-9, -10, 12, 14)
# how far left of the brow hair goes away: Thea's ponytail starts right behind the hat
SIDE = {"thea": -6, "theo": -13}
BACK = {"thea": (0, 2), "theo": (2, 1)}    # and how far back from the brow (from the front, from behind), so they sit centred (Hans)
LOWER = {"thea": 2, "theo": 0}              # how far under the brow line the hats sit (Hans: low, but clear of the eyes)
# where the inside of the hat starts, left to right (parts of the picture, across and down).
# The head fills the hat (Hans, 2026-12-23), so the inside only shows beside it.
INSIDE = {
    "headscarf": [(0, .32), (.08, .28), (.2, .27), (.33, .31), (.45, .38), (.56, .48), (.65, .62), (.68, .66), (.55, .72)],
    "sun": [(0, .47), (.1, .48), (.2, .50), (.3, .55), (.4, .63), (.5, .70), (.6, .76), (.7, .82), (.8, .86), (1, .86)],
    "bucket": [(0, .64), (.2, .65), (.3, .69), (.4, .75), (.5, .80), (.6, .85), (.7, .87), (.8, .88), (.9, .90), (1, .88)],
    "toque": [(0, .70), (.15, .69), (.25, .70), (.35, .72), (.45, .75), (.55, .78), (.65, .82), (.75, .87), (.83, .93), (.9, 1)],
}
# the trapper hat: the lining the face shows through
FACE_HOLE = [(0.27, 0.46), (0.62, 0.46), (0.62, 0.95), (0.27, 0.72)]
PONYTAIL = {"thea"}                        # tucked up inside every hat (Hans)
NECK = ((-9, -6), (-7, -7))                # how far left of the brow her other hair ends, from the front (by the
                                           # ear, then the neck) and from behind
OUTLINE = (72, 68, 74, 225)
HIDES_HAIR = {"trapper"}                   # covers her other hair too


def frame(sheet, row, col):
    return sheet.crop((col * FW, row * FH, (col + 1) * FW, (row + 1) * FH))


def solid(im):
    """Colours as they look on a mid grey, so see-through edges compare fairly."""
    a = np.asarray(im, float)
    k = a[..., 3:] / 255
    return a[..., :3] * k + 128 * (1 - k)


def head_moves(sheet, row, brow):
    """For each pose: how far the head moved from the standing picture, and its tilt."""
    x0, y0, x1, y1 = (brow[0] + SKULL[0], brow[1] + SKULL[1], brow[0] + SKULL[2], brow[1] + SKULL[3])
    ys, xs = np.mgrid[max(0, y0):y1:2, x0:x1:2]      # (every other pixel is plenty)
    first = solid(frame(sheet, row, 0))
    want = first[ys, xs]
    moves = [(0, 0, 0)]
    for col in range(1, POSES):
        a = solid(frame(sheet, row, col))
        best = None
        for tilt in range(-32, 33, 4):
            t = math.radians(tilt)
            rx = (xs - brow[0]) * math.cos(t) + (ys - brow[1]) * math.sin(t) + brow[0]
            ry = -(xs - brow[0]) * math.sin(t) + (ys - brow[1]) * math.cos(t) + brow[1]
            for dy in range(-6, 50):
                for dx in range(-14, 22):
                    ix, iy = np.rint(rx + dx).astype(int), np.rint(ry + dy).astype(int)
                    if ix.min() < 0 or ix.max() >= FW or iy.max() >= FH:
                        continue
                    see = iy >= 0
                    d = np.abs(a[np.maximum(iy, 0), ix] - want).mean(-1)[see].mean() + abs(tilt) * 0.05
                    if best is None or d < best[0]:
                        best = (d, dx, dy, tilt)
        moves.append(best[1:])
    return moves


def polygon(size, points):
    m = Image.new("L", size)
    ImageDraw.Draw(m).polygon([(x * size[0], y * size[1]) for x, y in points], fill=255)
    return np.array(m) > 0


def hat_picture(name, back):
    """The hat in two layers: what's in front of the head, and the inside, behind it."""
    mirror, width, tilt, ax, ay = HATS[name]
    path = os.path.join(RAW, name + "_back.png")
    own_back = back and os.path.exists(path)
    im = Image.open(path if own_back else os.path.join(RAW, name + ".png")).convert("RGBA")
    a = np.array(im)
    inside = np.zeros(a.shape[:2], bool)
    if own_back:
        tilt = 0
        mirror, width, ax, ay = BACKS[name]
    elif name in INSIDE:
        inside = polygon(im.size, INSIDE[name] + [(1, 1), (0, 1)])
    if name == "trapper" and not back:
        a[polygon(im.size, FACE_HOLE)] = 0
    front, under = a.copy(), a.copy()
    front[inside], under[~inside] = 0, 0
    layers = [Image.fromarray(x) for x in (front, under)]
    return [ImageOps.mirror(x) for x in layers] if mirror else layers, width, tilt, ax, ay


def place(name, back, spot, turn, lower):
    """One picture of each layer, the hat's brow spot at `spot`, tilted a further `turn` (+ = anticlockwise)."""
    layers, width, tilt, ax, ay = hat_picture(name, back)
    layers = [x.rotate(tilt, expand=True, resample=Image.BICUBIC) for x in layers]
    box = Image.alpha_composite(*layers).getbbox()
    big, out = 4, []                                  # turn it large, then shrink once: sharper
    for im in layers:
        im = im.crop(box)
        im = im.resize((width * big, round(im.height * width * big / im.width)), Image.LANCZOS)
        page = Image.new("RGBA", (128 * big, 128 * big))        # room for a hat, turned
        cx, cy = page.width // 2, page.height // 2
        page.paste(im, (round(cx - ax * im.width), round(cy - ay * im.height)))
        page = page.rotate(turn, center=(cx, cy), resample=Image.BICUBIC)
        whole = Image.new("RGBA", (FW, FH + TALL))
        whole.paste(page.resize((128, 128), Image.LANCZOS), (spot[0] - 64, spot[1] + lower + TALL - 64))
        out.append(np.array(whole))
    return out


def all_moves(who):
    """head_moves for both rows. The heads move alike in every outfit and haircut."""
    sheet = Image.open(os.path.join(LOOKS, who + "_everyday.png")).convert("RGBA")
    return [head_moves(sheet, row, BROW[who][row]) for row in range(2)]


def fit(job):
    who, style, moves_of = job
    sheet = Image.open(os.path.join(LOOKS, who + "_everyday.png")).convert("RGBA")
    mask = Image.open(os.path.join(MASKS, who + "_everyday.png")).convert("RGB")
    if style:                                         # the same, with a new haircut (tools/fit_hair.py)
        a = np.array(sheet)
        a[np.array(Image.open(os.path.join(HAIR, f"{who}_{style}_cut.png")).convert("RGBA"))[..., 3] == 0] = 0
        sheet = Image.alpha_composite(Image.fromarray(a), Image.open(os.path.join(HAIR, f"{who}_{style}.png")).convert("RGBA"))
        mask = Image.open(os.path.join(HAIR_MASKS, f"{who}_{style}.png")).convert("RGB")
    high_tail = who in PONYTAIL and not style         # (a low ponytail, a braid or a bob hangs out under the hat)
    side = -14 if style else SIDE[who]
    size = (sheet.width, 2 * (FH + TALL))
    hats = {n: Image.new("RGBA", size) for n in HATS}
    cuts = {n: Image.new("RGBA", size, (255, 255, 255, 255)) for n in HATS}
    ys, xs = np.mgrid[0:FH + TALL, 0:FW]
    room = ((TALL, 0), (0, 0))
    for row in range(2):
        brow = BROW[who][row]
        for col, (dx, dy, turn) in enumerate(moves_of[row]):
            spot, at = (brow[0] + dx, brow[1] + dy), (col * FW, row * (FH + TALL))
            body = np.pad(np.array(frame(sheet, row, col))[..., 3] > 100, room)
            hair = np.pad(np.array(frame(mask, row, col))[..., 0] > 100, room)
            dark = np.pad(np.array(frame(sheet, row, col))[..., :3].max(-1) < 90, room)
            dim = np.pad(np.array(frame(sheet, row, col))[..., :3].max(-1) < 160, room)   # (her red hair tie too)
            t = math.radians(turn)
            across = (xs - spot[0]) * math.cos(t) - (ys - TALL - spot[1]) * math.sin(t)
            down = (xs - spot[0]) * math.sin(t) + (ys - TALL - spot[1]) * math.cos(t)
            skull = (across >= side) & (across <= 14) & (down > -22)
            back = BACK[who][row]
            sits = (spot[0] - round(back * math.cos(t)), spot[1] + round(back * math.sin(t)))
            for n in HATS:
                front, under = place(n, row == 1, sits, turn, LOWER[who])
                # hair over the skull is under the hat, down to the hat's front edge
                covered = front[..., 3] > 128
                edge = np.where(covered.any(0), FH + TALL - 1 - covered[::-1].argmax(0), 0)
                cut = skull & (ys < edge) & (down < 4 + LOWER[who])
                # and wisps past the sides of a narrow one
                cut |= skull & ~covered.any(0) & nd.binary_dilation(hair) & (down < LOWER[who])
                # and tufts in front of the hat, over the forehead
                right = FW - 1 - np.argmax(covered.any(0)[::-1])
                tuft = nd.binary_dilation(hair, iterations=2) & (dim | ~body | hair)
                cut |= tuft & (xs >= right) & ~covered & (across > 5) & (across < 20) & (down < 4 + LOWER[who])
                # a new haircut's hair is tucked in where it's wider than the hat, more the further out
                left = np.argmax(covered.any(0))
                taper = np.clip((left + 1 - xs) * 1.5, 0, 5) if style and style != "bob" else 0
                if n in HIDES_HAIR and style not in TAILS:                   # all of it, and the outline round it
                    tail = hair & (across < -5)
                    cut |= nd.binary_dilation(tail, iterations=3) & (across < -5) & ((down < 13) | dark & (down < 20))
                else:
                    fringe = nd.binary_dilation(hair, iterations=2) & (dim | ~body)
                    cut |= fringe & (across < -4) & (down < LOWER[who] + taper)      # none above the hat's edge
                    if high_tail:                   # the ponytail is tucked up inside; the hair by the neck stays
                        ear, neck = NECK[row]
                        cut |= fringe & (across < np.where(down < 8, ear, neck)) & (down < 22)
                if high_tail:     # where the ponytail lay on a shoulder, a new outline
                    rim = cut & body & (down > (11 if row else 16)) & (across < -6) & nd.binary_dilation(body & ~cut)
                    front[rim] = OUTLINE
                under[body & ~cut] = 0                # the head fills the hat
                whole = Image.alpha_composite(Image.fromarray(under), Image.fromarray(front))
                hats[n].paste(whole, at)
                cuts[n].paste(Image.fromarray(np.dstack([np.where(cut, 0, 255).astype("uint8")] * 4)), at)
    return who + ("_" + style if style else ""), hats, cuts, sheet


def main():
    os.makedirs(OUT, exist_ok=True)
    shop = Image.new("RGBA", (48 * len(HATS), 50))
    for i, n in enumerate(HATS):
        im = Image.open(os.path.join(RAW, n + ".png")).convert("RGBA")
        im.thumbnail((42, 40), Image.LANCZOS)
        shop.paste(im, (i * 48 + (48 - im.width) // 2, 46 - im.height))
    shop.save(os.path.join(OUT, "shop.png"), optimize=True)
    with ProcessPoolExecutor() as pool:
        moves = dict(zip(BROW, pool.map(all_moves, BROW)))
        jobs = [(who, style, moves[who]) for who in BROW for style in [None] + STYLES[who]]
        for who, hats, cuts, sheet in pool.map(fit, jobs):
            for n, im in hats.items():
                im.save(os.path.join(OUT, f"{who}_{n}.png"), optimize=True)
                cuts[n].save(os.path.join(OUT, f"{who}_{n}_cut.png"), optimize=True)
            if len(sys.argv) > 1:
                rows = []
                body = Image.new("RGBA", cuts["sun"].size)
                for r in range(2):
                    body.paste(sheet.crop((0, r * FH, sheet.width, (r + 1) * FH)), (0, r * (FH + TALL) + TALL))
                for n in hats:
                    a = np.array(body)
                    a[np.array(cuts[n])[..., 3] == 0] = 0
                    rows.append(Image.alpha_composite(Image.fromarray(a), hats[n]))
                page = Image.new("RGBA", (FW * POSES * 2, (FH + TALL) * len(rows)), (218, 225, 205, 255))
                for i, im in enumerate(rows):
                    for r in range(2):
                        page.alpha_composite(im.crop((0, r * (FH + TALL), FW * POSES, (r + 1) * (FH + TALL))), (r * FW * POSES, i * (FH + TALL)))
                page.convert("RGB").save(os.path.join(sys.argv[1], who + "_hats.png"))


if __name__ == "__main__":
    main()
