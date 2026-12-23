#!/usr/bin/env python3
"""Fit the painted hats onto Thea's and Leo's heads, in every pose.

The heroes' heads are the same drawing in each pose, moved and tilted. So a hat is
placed by hand once, on the standing picture (HATS and BROW below), and this finds how
the head moved in the other poses and moves the hat the same way.

Reads art_raw/hats/<hat>.png (and <hat>_back.png, seen from behind; without one the
front stands in). Writes to assets/sprites/painted/hats/:
  <hero>_<hat>.png   the hat alone, laid over the clothes (src/wardrobe.lua)
  <hero>_cut.png     see-through where hair would poke out over any hat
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
LOOKS = os.path.join(ROOT, "assets/sprites/painted/looks")
OUT = os.path.join(ROOT, "assets/sprites/painted/hats")
FW, FH, TALL, POSES = 96, 100, 16, 8        # (the ninth picture is only fists and a boot)

# mirrored?, width in pixels, tilt in degrees (+ = anticlockwise), and the spot of the
# hat that sits on the brow: how far across and down its picture
HATS = {
    "sun":     (True,  34, -10, 0.50, 0.76),
    "felt":    (False, 32,   0, 0.50, 0.80),
    "flatcap": (True,  25,  -4, 0.47, 0.84),
    "bucket":  (True,  27, -12, 0.50, 0.80),
    "toque":   (True,  23, -14, 0.50, 0.86),
    "trapper": (True,  24,   0, 0.50, 0.40),
}
# the brow on the standing picture: front, back. And the box round the skull, without the ponytail
BROW = {"thea": ((50, 17), (50, 17)), "theo": ((49, 16), (49, 16))}
SKULL = (-9, -10, 12, 14)
# the lining Thea's or Leo's face shows through (parts of the picture)
FACE_HOLE = {"trapper": [(0.27, 0.46), (0.62, 0.46), (0.62, 0.95), (0.27, 0.72)]}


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


def hat_picture(name, back):
    mirror, width, tilt, ax, ay = HATS[name]
    path = os.path.join(RAW, name + "_back.png")
    own_back = back and os.path.exists(path)
    im = Image.open(path if own_back else os.path.join(RAW, name + ".png")).convert("RGBA")
    if name in FACE_HOLE and not back:
        hole = Image.new("L", im.size)
        ImageDraw.Draw(hole).polygon([(x * im.width, y * im.height) for x, y in FACE_HOLE[name]], fill=255)
        a = np.array(im)
        a[np.array(hole) > 0] = 0
        im = Image.fromarray(a)
    if name == "trapper" and back and not own_back:   # no fur or lining from behind: blue leather all over
        a = np.array(im).astype(float)
        fur = (a[..., 2] < a[..., 0] + 6) & (a[..., 3] > 0)
        a[fur, :3] = a[fur, :3].mean(-1, keepdims=True) * 0.62 * (0.80, 0.98, 1.18)
        im = Image.fromarray(a.clip(0, 255).astype("uint8"))
    if own_back:
        mirror, tilt = False, 0
    return ImageOps.mirror(im) if mirror else im, width, tilt, ax, ay


def place(name, back, spot, turn):
    """One picture with the hat on it, its brow spot at `spot`, tilted a further `turn` (+ = anticlockwise)."""
    im, width, tilt, ax, ay = hat_picture(name, back)
    im = im.rotate(tilt, expand=True, resample=Image.BICUBIC)
    im = im.crop(im.getbbox())
    big = 4                                           # turn it large, then shrink once: sharper
    im = im.resize((width * big, round(im.height * width * big / im.width)), Image.LANCZOS)
    page = Image.new("RGBA", (FW * big * 3, (FH + TALL) * big * 3))
    cx, cy = page.width // 2, page.height // 2
    page.paste(im, (round(cx - ax * im.width), round(cy - ay * im.height)))
    page = page.rotate(turn, center=(cx, cy), resample=Image.BICUBIC)
    left, top = cx - spot[0] * big, cy - (spot[1] + TALL) * big
    return page.crop((left, top, left + FW * big, top + (FH + TALL) * big)).resize((FW, FH + TALL), Image.LANCZOS)


def fit(who):
    sheet = Image.open(os.path.join(LOOKS, who + "_everyday.png")).convert("RGBA")
    size = (sheet.width, 2 * (FH + TALL))
    hats = {n: Image.new("RGBA", size) for n in HATS}
    cut = Image.new("RGBA", size, (255, 255, 255, 255))
    ys, xs = np.mgrid[0:FH + TALL, 0:FW]
    for row in range(2):
        brow = BROW[who][row]
        moves = head_moves(sheet, row, brow)
        print(who, "back" if row else "front", moves)
        for col, (dx, dy, turn) in enumerate(moves):
            spot, at = (brow[0] + dx, brow[1] + dy), (col * FW, row * (FH + TALL))
            for n in HATS:
                hats[n].paste(place(n, row == 1, spot, turn), at)
            # everything over the skull and above the brow is under the hat
            t = math.radians(turn)
            across = (xs - spot[0]) * math.cos(t) - (ys - TALL - spot[1]) * math.sin(t)
            down = (xs - spot[0]) * math.sin(t) + (ys - TALL - spot[1]) * math.cos(t)
            keep = np.where((across >= -9) & (across <= 12) & (down < -2) & (down > -22), 0, 255).astype("uint8")
            cut.paste(Image.fromarray(np.dstack([keep] * 4)), at)
    return who, hats, cut, sheet


def main():
    os.makedirs(OUT, exist_ok=True)
    shop = Image.new("RGBA", (48 * len(HATS), 50))
    for i, n in enumerate(HATS):
        im = Image.open(os.path.join(RAW, n + ".png")).convert("RGBA")
        im.thumbnail((42, 40), Image.LANCZOS)
        shop.paste(im, (i * 48 + (48 - im.width) // 2, 46 - im.height))
    shop.save(os.path.join(OUT, "shop.png"), optimize=True)
    with ProcessPoolExecutor() as pool:
        for who, hats, cut, sheet in pool.map(fit, BROW):
            cut.save(os.path.join(OUT, who + "_cut.png"), optimize=True)
            for n, im in hats.items():
                im.save(os.path.join(OUT, f"{who}_{n}.png"), optimize=True)
            if len(sys.argv) > 1:
                rows = []
                body = Image.new("RGBA", cut.size)
                for r in range(2):
                    body.paste(sheet.crop((0, r * FH, sheet.width, (r + 1) * FH)), (0, r * (FH + TALL) + TALL))
                a = np.array(body)
                a[np.array(cut)[..., 3] == 0] = 0
                for n in hats:
                    rows.append(Image.alpha_composite(Image.fromarray(a), hats[n]))
                page = Image.new("RGBA", (FW * POSES * 2, (FH + TALL) * len(rows)), (218, 225, 205, 255))
                for i, im in enumerate(rows):
                    for r in range(2):
                        page.alpha_composite(im.crop((0, r * (FH + TALL), FW * POSES, (r + 1) * (FH + TALL))), (r * FW * POSES, i * (FH + TALL)))
                page.convert("RGB").save(os.path.join(sys.argv[1], who + "_hats.png"))


if __name__ == "__main__":
    main()
