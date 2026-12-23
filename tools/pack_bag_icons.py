#!/usr/bin/env python3
"""Pack bag and shop icons that used to be drawn by code or borrowed (2026-12-23).

Use: python3 tools/pack_bag_icons.py <gemini-art folder>
(kept in /mnt/project-files/thea/gemini-art/)

  bag_icons.png  64x64 each, in the order of ICONS; data/painted.lua "base.bag_icons" names them
  crops.png      its squash row again, bigger: it had come out half the size of the other crops
  straw.png      straw mulch lying on a bed: one flat 64x64 tile, in the hay bale's own colours
All cut from Hans's Gemini sheets, or made from pictures already in the game.
Needs Python 3 and Pillow.
"""
import colorsys
import math
import os
import random
import sys

from PIL import Image, ImageDraw

import pack_game_art as art
import pack_painted as pp
from pack_gemini_pieces import save

art.SHEETS.update({"food": ("40aae091", 5, 2), "garden": ("4f3ea27d", 3, 3), "cellar": ("f1ea0835", 2, 2)})
art.SHIFT[("food", 1, 1)] = 50          # the pie hangs over its cell's right edge
SIZE, COLUMNS = 64, 8
# hue (0 to 1), how strong the colour is, and how light, next to the red paint in the picture
PAINTS = {"red": None, "green": (0.29, 0.62, 0.80), "blue": (0.56, 0.62, 0.95), "yellow": (0.125, 0.85, 1.12)}


def packed(name, box):
    """A picture already in the game."""
    with Image.open(os.path.join(pp.OUTPUT_DIR, name + ".png")) as opened:
        im = opened.convert("RGBA").crop(box)
    return im.crop(im.getbbox())


def goods(row, col):
    return packed("goods_icons", ((col - 1) * 64, (row - 1) * 64, col * 64, row * 64))


def tin(colour):
    """The painted tin of red paint, with its paint in another colour (the brush too)."""
    im = goods(4, 4)
    if not PAINTS[colour]:
        return im
    hue, strong, light = PAINTS[colour]
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if a and s > (0.45 if h < 0.045 else 0.1) and (h < 0.045 or h > 0.88):       # red paint, not the brown handle
                r, g, b = colorsys.hsv_to_rgb(hue, s * strong, min(1, v * light))
                px[x, y] = (round(r * 255), round(g * 255), round(b * 255), a)
    return im


def peppery():
    """Roasted carrots with a few prickly ash berries on top."""
    bowl, sprig = goods(2, 5), goods(1, 6)
    berries = sprig.crop((0, sprig.height // 2, sprig.width, sprig.height)).resize((26, 13), Image.Resampling.LANCZOS)
    bowl.alpha_composite(berries, (bowl.width // 2 - 10, 5))
    return bowl


def square(im):
    im = im.crop(im.getbbox())
    scale = (SIZE - 4) / max(im.size)
    if abs(scale - 1) > 0.05:
        im = im.resize((round(im.width * scale), round(im.height * scale)), Image.Resampling.LANCZOS)
    out = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    out.paste(im, ((SIZE - im.width) // 2, (SIZE - im.height) // 2))
    return out


def straw():
    """Loose stalks scattered over a tile. Stalks that cross an edge come back in on the
    other side, so a mulched bed has no seams."""
    bale = packed("town_props", (256, 0, 384, 112))
    colours = [p[:3] for _, p in sorted(bale.getcolors(20000)) if p[3] > 250 and p[0] > 150]
    dice, big = random.Random(7), 4
    n = SIZE * big
    out = Image.new("RGBA", (n, n), (*colours[0], 0))
    pen = ImageDraw.Draw(out)
    for i in range(210):
        x, y, turn = dice.randrange(n), dice.randrange(n), dice.uniform(0, math.pi)
        long, bend = dice.uniform(8, 17) * big / 2, dice.uniform(-5, 5)
        dx, dy = math.cos(turn) * long, math.sin(turn) * long
        shade = 0.72 if i < 80 else 1                             # the ones underneath are darker
        colour = tuple(round(c * shade) for c in dice.choice(colours)) + (255,)
        for ox in (-n, 0, n):
            for oy in (-n, 0, n):
                pen.line([(x + ox - dx, y + oy - dy), (x + ox + bend, y + oy - bend), (x + ox + dx, y + oy + dy)],
                         fill=colour, width=dice.choice((4, 5, 6)), joint="curve")
    return out.resize((SIZE, SIZE), Image.Resampling.BOX)


def squash(root):
    """Sprout, growing and ripe squash, standing in crops.png's last row (48x48 each)."""
    with Image.open(os.path.join(root, "crops_squash.webp")) as opened:
        page = opened.convert("RGBA")
    with Image.open(os.path.join(pp.OUTPUT_DIR, "crops.png")) as opened:
        crops = opened.convert("RGBA")
    third = page.width / 3
    for i, wide in enumerate((16, 40, 46)):
        im = art.biggest_shape(page.crop((int(i * third), 0, int((i + 1) * third), page.height)))
        im = im.crop(im.getbbox())
        im = im.resize((wide, round(im.height * wide / im.width)), Image.Resampling.LANCZOS)
        cell = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
        cell.paste(im, ((48 - wide) // 2, 46 - im.height))
        crops.paste(pp.bleed_edges(cell), (i * 48, 12 * 48))
    save(crops, "crops")


def main(root):
    folders = [os.path.join(root, "batch14"), os.path.join(root, "batch16")]
    icons = [art.piece(folders, "food", 1, 1), peppery()] + [tin(c) for c in PAINTS]
    icons += [art.piece(folders, "garden", 3, 1), art.piece(folders, "garden", 2, 3), art.piece(folders, "garden", 2, 2),
              art.piece(folders, "garden", 3, 2), art.piece(folders, "cellar", 2, 2), art.piece(folders, "cellar", 1, 2),
              art.piece(folders, "cellar", 2, 1), packed("covers", (92, 216, 184, 324))]
    out = Image.new("RGBA", (SIZE * COLUMNS, SIZE * -(-len(icons) // COLUMNS)), (0, 0, 0, 0))
    for i, im in enumerate(icons):
        out.paste(square(im), (i % COLUMNS * SIZE, i // COLUMNS * SIZE))
    save(out, "bag_icons")
    save(straw(), "straw")
    squash(root)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
