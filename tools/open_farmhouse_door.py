#!/usr/bin/env python3
"""Make the farmhouse's front door easy to see (Hans, 2026-12-24): paint it red,
and widen the porch steps and the gap between the posts so nothing hides it.

It edits the finished pictures, so nothing is painted again. The pictures as
tools/build_farmhouse.py made them, and Gemini's painted door, are in
art_raw/farmhouse_door/. If build_farmhouse.py is ever run again, copy its two new
pictures there and run this after it.

Use: python3 tools/open_farmhouse_door.py     (needs Python 3 and Pillow)
Positions are the same as in build_farmhouse.py (24 to a tile, from the back corner).
"""
import os

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

import build_farmhouse as bf
from build_farmhouse import BIG, DOOR, FINAL, FLOOR, PORCH, STOREY, T, X1, Y1, pt

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "art_raw", "farmhouse_door")
OUT = os.path.join(ROOT, "assets", "sprites", "painted")
FRONT = Y1 + PORCH
LEFT, RIGHT = (DOOR - 1) * T, (DOOR + 1) * T     # the new gap in the railing: two tiles
ALONG = (32, 16)                                 # one tile along the wall, in the picture's pixels
CORNERS = (46, 112, 46, 905, 466, 1028, 466, 235)  # the door and its frame in door.png
BOARD = STOREY / 15                              # one siding board
RED = {True: (0.80, 0.33, 0.28), False: (0.86, 0.29, 0.24)}   # worn (faded), mended


def small(layer):
    return layer.resize((bf.BOX[2] * FINAL, bf.BOX[3] * FINAL), Image.LANCZOS)


def area(points):
    """A soft-edged mask of a shape given in pt() points."""
    mask = Image.new("L", (bf.BOX[2] * BIG, bf.BOX[3] * BIG), 0)
    ImageDraw.Draw(mask).polygon(points, fill=255)
    return small(mask)


def outline(points, size):
    """The same for a shape given in the picture's own pixels."""
    mask = Image.new("L", (size[0] * 4, size[1] * 4), 0)
    ImageDraw.Draw(mask).polygon([(x * 4, y * 4) for x, y in points], fill=255)
    return mask.resize(size, Image.BOX)


def cut(im, mask):
    im = im.copy()
    im.putalpha(ImageChops.multiply(im.getchannel("A"), mask))
    return im


def moved(im, dx, dy):
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out.paste(im, (dx, dy))
    return out


def red_door(worn):
    """Gemini's door, straightened, with the brown wood turned barn red."""
    door = Image.open(os.path.join(RAW, "door.png")).convert("RGB")
    door = door.transform((420, 793), Image.QUAD, CORNERS, Image.BICUBIC)
    hue, sat, _ = door.convert("HSV").split()
    wood = ImageChops.multiply(hue.point(lambda h: 255 if 8 <= h <= 26 else 0), sat.point(lambda s: 255 if s > 95 else 0))
    leaf = Image.new("L", door.size, 0)
    ImageDraw.Draw(leaf).rectangle((84, 100, 364, 793), fill=255)     # never the frame
    ImageDraw.Draw(leaf).rectangle((325, 440, 364, 570), fill=0)      # nor the brass knob
    wood = ImageChops.multiply(wood, leaf).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(2))
    grey = ImageEnhance.Brightness(door.convert("L")).enhance(1.45)
    paint = Image.merge("RGB", [grey.point(lambda v, k=k: min(255, int(v * k))) for k in RED[worn]])
    return Image.composite(paint, door, wood).convert("RGBA")


def rebuild(name, worn):
    old = Image.open(os.path.join(RAW, name)).convert("RGBA")
    out = old.copy()

    # 1. lift the old pieces off, to use again
    post_x = round((pt(RIGHT - T, FRONT - 2)[0]) / BIG * FINAL)      # its middle
    post = cut(old, outline([(post_x - 3, 380), (post_x + 4, 380), (post_x + 4, 439), (post_x - 3, 435)], old.size))
    steps = cut(old, outline([(137, 416), (162, 428), (162, 431), (158, 440), (144, 456), (114, 440), (114, 434),
                              (121, 430), (121, 426), (127, 422), (137, 424)], old.size))

    # 2. the wall and the porch floor behind the wider gap
    big = bf.House(None, worn)
    clean = Image.open(os.path.join(RAW, "farmhouse_mended.png")).convert("RGBA")
    # clean boards from the side wall, laid flat (that wall is painted darker)
    side = [pt(X1, y, up) for y, up in ((70, BOARD * 14), (70, BOARD * 2), (50, BOARD * 2), (50, BOARD * 14))]
    side = [v / BIG * FINAL for p in side for v in p]
    siding = ImageEnhance.Brightness(clean.convert("RGB").transform((240, 307), Image.QUAD, side, Image.BICUBIC)).enhance(1 / 0.86).convert("RGBA")
    wall_right = RIGHT - 2
    big.tilt(siding, pt(LEFT + 20, Y1, BOARD * 14), pt(wall_right, Y1, BOARD * 14), pt(LEFT + 20, Y1, BOARD * 2))
    # the door stands on the porch floor
    door_top = FLOOR + 31
    big.tilt(red_door(worn), pt(LEFT, Y1, door_top), pt(LEFT + T, Y1, door_top), pt(LEFT, Y1, FLOOR - 0.6))
    back = small(big.out)
    # the floor boards
    tone = bf.House(None, worn)
    wood = [(176, 126, 82), (186, 136, 88), (170, 118, 76), (192, 142, 94)]
    n = 7                                                             # boards to a tile
    for i in range(-n, 2 * n + 2):
        xa, xb = LEFT + i * T / n, LEFT + (i + 1) * T / n
        tone.shape([pt(xa, Y1, FLOOR), pt(xb, Y1, FLOOR), pt(xb, FRONT, FLOOR), pt(xa, FRONT, FLOOR)],
                   wood[(i * 3) % 4] + (255,), line=False)
        tone.line(pt(xb, Y1, FLOOR), pt(xb, FRONT, FLOOR), 3, (138, 92, 58, 255))
    floor = small(tone.out)

    lo = bf.AWNING - 2.5
    gap = area([(pt(LEFT + 3.4, FRONT - 2)[0], pt(LEFT + 9, FRONT + 4, lo)[1]), (pt(RIGHT, FRONT - 2)[0], pt(RIGHT + 6, FRONT + 4, lo)[1]),
                pt(RIGHT, FRONT - 2, FLOOR), pt(LEFT + 3.4, FRONT - 2, FLOOR)])
    awning = Image.open(os.path.join(OUT, "farmhouse_rail.png")).convert("RGBA")
    new = Image.new("RGBA", old.size, (0, 0, 0, 0))
    new.alpha_composite(cut(floor, area([pt(LEFT - 9, Y1, FLOOR), pt(RIGHT, Y1, FLOOR), pt(RIGHT, FRONT, FLOOR), pt(LEFT - 9, FRONT, FLOOR)])))
    new.alpha_composite(back)
    out.alpha_composite(cut(new, gap))

    # 3. the porch's front board, without the old steps on it
    under = area([pt(LEFT - T, FRONT, 0), pt(RIGHT, FRONT, 0), pt(RIGHT, FRONT + 40, 0), pt(LEFT - T, FRONT + 40, 0)])
    out.putalpha(ImageChops.multiply(out.getchannel("A"), ImageChops.invert(under)))
    edge = bf.House(None, worn)
    edge.shape([pt(LEFT - 12, FRONT, FLOOR), pt(RIGHT, FRONT, FLOOR), pt(RIGHT, FRONT, 0), pt(LEFT - 12, FRONT, 0)], (150, 112, 74, 255), line=False)
    for up in (FLOOR, 0):
        edge.line(pt(LEFT - 12, FRONT, up), pt(RIGHT, FRONT, up), 4)
    out.alpha_composite(cut(small(edge.out), outline([(114, 0), (468, 0), (468, 524), (114, 524)], old.size)))

    # 4. the post, a tile further along, and the awning over its top
    out.alpha_composite(moved(post, *ALONG))
    # 5. the steps, a tile wider: the left part, a thin slice again and again, then the right end
    middle, wide = 138, 4
    parts = [(0, middle, 0, 0)]
    parts += [(middle, middle + wide, d, d // 2) for d in range(0, ALONG[0], wide)]
    parts += [(middle, old.width, *ALONG)]
    for x0, x1, dx, dy in parts:
        slice_ = Image.new("RGBA", old.size, (0, 0, 0, 0))
        slice_.paste(steps.crop((x0, 0, x1, old.height)), (x0, 0))
        out.alpha_composite(moved(slice_, dx, dy))
    out.alpha_composite(awning)
    out.save(os.path.join(OUT, name), optimize=True)
    print(name, out.size)


if __name__ == "__main__":
    rebuild("farmhouse.png", True)
    rebuild("farmhouse_mended.png", False)
