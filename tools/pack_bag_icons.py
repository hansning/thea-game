#!/usr/bin/env python3
"""Pack bag and shop icons that used to be drawn by code or borrowed (2026-12-23).

Use: python3 tools/pack_bag_icons.py <gemini-art folder>
(kept in /mnt/project-files/thea/gemini-art/)

  bag_icons.png  64x64 each, in the order of ICONS; data/painted.lua "base.bag_icons" names them
  crops.png      its low vegetables again (LOW_CROPS), sized to stand beside Thea
  straw.png      straw mulch lying on a bed: one flat 64x64 tile, in the hay bale's own colours
All cut from Hans's Gemini sheets, or made from pictures already in the game.
Needs Python 3 and Pillow.
"""
import colorsys
import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFilter

import pack_game_art as art
import pack_painted as pp
from pack_gemini_pieces import save

art.SHEETS.update({"food": ("40aae091", 5, 2), "garden": ("4f3ea27d", 3, 3), "cellar": ("f1ea0835", 2, 2)})
art.SHIFT[("food", 1, 1)] = 50          # the pie hangs over its cell's right edge
SIZE, COLUMNS = 64, 8
# Low vegetables: row in crops.png, and how tall the ripe plant is. Thea is 90 tall on her
# sheet, her knee about 25 (Hans, 2026-12-23: the bok choy was "a bit too big"). Corn and
# the staked crops (tomato, beans, peas) stay 44. data/painted.lua cropLower goes with this.
LOW_CROPS = {"carrot": (1, 27), "bok_choy": (2, 24), "cauliflower": (3, 21), "gai_lan": (4, 30), "pepper": (8, 34),
             "onion": (9, 28), "green_onion": (10, 27), "cilantro": (11, 25), "squash": (13, 28)}
SPROUT = 10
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


def three_plants(page):
    """The sprout, the growing and the ripe plant on a page, cut whole (leaves reach past even thirds)."""
    step = 6
    small = page.getchannel("A").resize((page.width // step, page.height // step), Image.Resampling.BOX)
    dots = small.load()
    ink = {(x, y) for x in range(small.width) for y in range(small.height) if dots[x, y] > 24}
    shapes = []
    while ink:
        edge = [ink.pop()]
        shape = set(edge)
        while edge:
            x, y = edge.pop()
            for near in ((x + dx, y + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1)):
                if near in ink:
                    ink.remove(near)
                    edge.append(near)
                    shape.add(near)
        shapes.append(shape)
    shapes = sorted(sorted(shapes, key=len)[-3:], key=lambda shape: min(x for x, _ in shape))
    plants = []
    for shape in shapes:
        mask = Image.new("L", small.size, 0)
        for dot in shape:
            mask.putpixel(dot, 255)
        mask = mask.filter(ImageFilter.MaxFilter(3)).resize(page.size)
        plant = Image.new("RGBA", page.size, (0, 0, 0, 0))
        plant.paste(page, (0, 0), mask)
        plants.append(plant.crop(plant.getbbox()))
    return plants


def crops(root):
    """The low vegetables in crops.png again (48x48 each), at a size that suits Thea."""
    with Image.open(os.path.join(pp.OUTPUT_DIR, "crops.png")) as opened:
        sheet = opened.convert("RGBA")
    for name, (row, high) in LOW_CROPS.items():
        with Image.open(os.path.join(root, "crops_" + name + ".webp")) as opened:
            plants = three_plants(opened.convert("RGBA"))
        scale = high / plants[2].height
        for i, im in enumerate(plants):
            s = max(scale, SPROUT / im.height, 3.5 / im.width)                # (a sprout can still be seen)
            s = min(s, 46 / im.width)
            im = im.resize((round(im.width * s), round(im.height * s)), Image.Resampling.LANCZOS)
            cell = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
            cell.paste(im, ((48 - im.width) // 2, 46 - im.height))
            sheet.paste(pp.bleed_edges(cell), (i * 48, (row - 1) * 48))
            print(name, i + 1, im.size)
    save(sheet, "crops")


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
    crops(root)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
