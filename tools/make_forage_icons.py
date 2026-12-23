#!/usr/bin/env python3
"""Stand-in icons for foraged food, sap and syrup (2026-12-10).

Simple shapes, drawn big and shrunk so they're smooth, until ComfyUI paints
real ones (batch 10_shrubs in tools/local_art/sprite_matrix.csv). Output:
assets/sprites/forage_icons.png, a row of 32x32 icons. The game numbers them
from 101 (data/items.lua icon = 101 is the first; src/sprites.lua toolIcon).
Colours are picked from data/palette.lua's warm County tones. Needs Pillow.
"""
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "sprites", "forage_icons.png")
BIG, SMALL = 128, 32
INK = (58, 44, 36, 255)


def nuts(d, fill, husk=None, spots=((40, 70), (78, 62), (60, 92))):
    for x, y in spots:
        if husk:
            d.ellipse((x - 24, y - 22, x + 24, y + 24), fill=husk, outline=INK, width=4)
        d.ellipse((x - 17, y - 16, x + 17, y + 18), fill=fill, outline=INK, width=4)
        d.line((x, y - 14, x, y + 14), fill=(255, 255, 255, 70), width=3)


def berries(d, fill, light, at=((44, 60), (64, 52), (84, 62), (54, 80), (74, 80), (64, 100))):
    d.line((64, 18, 64, 52), fill=INK, width=5)
    d.polygon([(64, 30), (92, 14), (100, 30), (70, 40)], fill=(112, 140, 74, 255), outline=INK)
    for x, y in at:
        d.ellipse((x - 13, y - 13, x + 13, y + 13), fill=fill, outline=INK, width=3)
        d.ellipse((x - 6, y - 8, x, y - 2), fill=light)


def pail(d, liquid):
    d.polygon([(30, 40), (98, 40), (88, 112), (40, 112)], fill=(150, 156, 160, 255), outline=INK)
    d.ellipse((30, 30, 98, 50), fill=liquid, outline=INK, width=4)
    d.arc((26, 4, 102, 70), 200, 340, fill=INK, width=5)


def bottle(d, syrup):
    d.rectangle((54, 10, 74, 34), fill=(200, 170, 120, 255), outline=INK, width=4)
    d.rounded_rectangle((34, 32, 94, 116), 18, fill=syrup, outline=INK, width=4)
    d.rectangle((42, 60, 86, 88), fill=(240, 226, 196, 255), outline=INK, width=3)
    d.line((50, 74, 78, 74), fill=INK, width=3)


def icon(draw_fn):
    im = Image.new("RGBA", (BIG, BIG), (0, 0, 0, 0))
    draw_fn(ImageDraw.Draw(im))
    return im.resize((SMALL, SMALL), Image.LANCZOS)


ICONS = [
    # 101 hickory nuts: pale husked nuts
    lambda d: nuts(d, (214, 196, 160, 255)),
    # 102 black walnuts: round green husks
    lambda d: nuts(d, (120, 140, 70, 255)),
    # 103 hazelnuts: small brown nuts in leafy husks
    lambda d: nuts(d, (150, 100, 56, 255), husk=(130, 160, 90, 255)),
    # 104 pawpaw: a green potato-shaped fruit
    lambda d: (d.ellipse((24, 30, 104, 112), fill=(150, 178, 82, 255), outline=INK, width=4),
               d.line((64, 30, 70, 12), fill=INK, width=6),
               d.ellipse((44, 46, 60, 70), fill=(200, 216, 140, 255))),
    # 105 serviceberries: purple
    lambda d: berries(d, (110, 52, 96, 255), (190, 150, 200, 255)),
    # 106 prickly ash: red husks with black seeds
    lambda d: berries(d, (178, 52, 40, 255), (30, 24, 24, 255)),
    # 107 sumac heads: a red cone
    lambda d: (d.line((64, 100, 64, 120), fill=INK, width=6),
               d.polygon([(64, 8), (96, 70), (84, 104), (44, 104), (32, 70)], fill=(176, 50, 44, 255), outline=INK)),
    # 108 lilac sprig: purple cone of flowers
    lambda d: (d.line((64, 88, 70, 124), fill=INK, width=6),
               d.polygon([(70, 90), (100, 100), (76, 112)], fill=(112, 140, 74, 255), outline=INK),
               [d.ellipse((x - 10, y - 10, x + 10, y + 10), fill=(168, 128, 196, 255), outline=INK, width=2)
                for x, y in ((64, 18), (54, 36), (74, 36), (46, 54), (64, 54), (82, 54), (52, 72), (76, 72), (64, 86))]),
    # 109 maple sap: a pail of clear sap
    lambda d: pail(d, (220, 230, 236, 255)),
    # 110 birch sap: a pail of clear sap, a birch-bark band
    lambda d: (pail(d, (226, 232, 220, 255)), d.rectangle((38, 70, 90, 82), fill=(240, 236, 226, 255), outline=INK)),
    # 111 maple syrup: amber bottle
    lambda d: bottle(d, (184, 112, 40, 255)),
    # 112 birch syrup: dark bottle
    lambda d: bottle(d, (110, 58, 34, 255)),
    # 113 a sap tap: a spile and hook
    lambda d: (d.rectangle((20, 50, 100, 66), fill=(160, 120, 80, 255), outline=INK, width=4),
               d.polygon([(100, 50), (118, 58), (100, 66)], fill=(140, 100, 64, 255), outline=INK),
               d.line((40, 66, 40, 100), fill=INK, width=5), d.arc((26, 90, 54, 118), 0, 180, fill=INK, width=5)),
    # 114 sumac-ade: a pink glass
    lambda d: (d.polygon([(36, 24), (92, 24), (84, 116), (44, 116)], fill=(226, 150, 150, 255), outline=INK),
               d.rectangle((40, 24, 88, 40), fill=(244, 220, 214, 255))),
    # 115 peppery carrots: a dish of orange
    lambda d: (d.ellipse((14, 60, 114, 112), fill=(220, 210, 190, 255), outline=INK, width=4),
               [d.polygon([(x, 66), (x + 34, 76), (x + 4, 84)], fill=(226, 120, 40, 255), outline=INK)
                for x in (28, 44, 60)],
               [d.ellipse((x - 4, y - 4, x + 4, y + 4), fill=(178, 52, 40, 255)) for x, y in ((40, 92), (70, 94), (88, 84))]),
    # 116 honey: a squat jar of gold with a cloth lid (beekeeping, 2026-12-11)
    lambda d: (d.rounded_rectangle((28, 36, 100, 116), 16, fill=(222, 160, 44, 255), outline=INK, width=4),
               d.ellipse((24, 20, 104, 44), fill=(196, 72, 56, 255), outline=INK, width=4),
               d.rectangle((40, 66, 88, 92), fill=(240, 226, 196, 255), outline=INK, width=3),
               d.ellipse((38, 48, 52, 80), fill=(250, 214, 120, 255))),
    # 117 beeswax: a pale yellow block with a honeycomb mark
    lambda d: (d.polygon([(20, 56), (64, 36), (108, 56), (108, 92), (64, 112), (20, 92)],
                         fill=(236, 210, 120, 255), outline=INK),
               d.line((20, 56, 64, 76, 108, 56), fill=INK, width=4), d.line((64, 76, 64, 112), fill=INK, width=4),
               d.regular_polygon((64, 56, 10), 6, fill=(250, 232, 160, 255), outline=INK)),
    # 118 beehive: white stacked boxes with a lid, on a stand
    lambda d: (d.rectangle((30, 104, 98, 112), fill=(140, 100, 64, 255), outline=INK, width=3),
               d.rectangle((34, 64, 94, 104), fill=(236, 232, 220, 255), outline=INK, width=4),
               d.rectangle((34, 32, 94, 64), fill=(244, 240, 228, 255), outline=INK, width=4),
               d.rectangle((28, 20, 100, 34), fill=(150, 156, 160, 255), outline=INK, width=4),
               d.rectangle((54, 96, 74, 104), fill=INK)),
    # 119 honey-glazed carrots: a dish of shiny orange
    lambda d: (d.ellipse((14, 60, 114, 112), fill=(220, 210, 190, 255), outline=INK, width=4),
               [d.polygon([(x, 66), (x + 34, 76), (x + 4, 84)], fill=(232, 138, 40, 255), outline=INK)
                for x in (28, 44, 60)],
               d.arc((30, 70, 100, 104), 20, 160, fill=(250, 210, 100, 255), width=5)),
    # 120-123: what the other vendors sell at the Fivesday market (2026-12-14;
    # only drawn on their tables, nothing Thea carries)
    # 120 rhubarb pie: a golden crust with a lattice and a pink glint
    lambda d: (d.ellipse((14, 52, 114, 112), fill=(212, 160, 92, 255), outline=INK, width=4),
               d.ellipse((24, 58, 104, 100), fill=(226, 180, 110, 255)),
               [d.line((x, 60, x + 20, 100), fill=(190, 130, 70, 255), width=6) for x in (34, 56, 78)],
               [d.line((x + 20, 60, x, 100), fill=(190, 130, 70, 255), width=6) for x in (34, 56, 78)],
               d.ellipse((58, 74, 70, 84), fill=(200, 80, 90, 255))),
    # 121 jam: a jar of red berry jam with a checked cloth lid
    lambda d: (d.rounded_rectangle((32, 40, 96, 116), 14, fill=(170, 40, 56, 255), outline=INK, width=4),
               d.polygon([(22, 40), (64, 22), (106, 40), (64, 50)], fill=(240, 226, 196, 255), outline=INK),
               d.line((40, 33, 88, 46), fill=(196, 72, 56, 255), width=4),
               d.rectangle((42, 70, 86, 94), fill=(240, 226, 196, 255), outline=INK, width=3),
               d.ellipse((40, 50, 52, 76), fill=(220, 100, 110, 255))),
    # 122 eggs: brown and blue eggs in a small basket
    lambda d: (d.ellipse((24, 40, 58, 84), fill=(196, 140, 96, 255), outline=INK, width=4),
               d.ellipse((50, 34, 84, 80), fill=(180, 210, 204, 255), outline=INK, width=4),
               d.ellipse((74, 42, 106, 84), fill=(214, 166, 120, 255), outline=INK, width=4),
               d.chord((14, 40, 114, 118), 0, 180, fill=(170, 120, 70, 255), outline=INK, width=4),
               [d.line((x, 84, x + 6, 112), fill=(130, 90, 50, 255), width=3) for x in (36, 56, 76, 92)]),
    # 123 perch: a green-gold fish with dark bars, on a bed of ice
    lambda d: (d.rounded_rectangle((10, 86, 118, 112), 10, fill=(214, 232, 236, 255), outline=INK, width=3),
               d.ellipse((22, 48, 96, 90), fill=(170, 170, 80, 255), outline=INK, width=4),
               d.polygon([(92, 69), (118, 50), (114, 88)], fill=(200, 110, 60, 255), outline=INK),
               [d.line((x, 52, x - 4, 86), fill=(80, 90, 50, 255), width=6) for x in (46, 60, 74)],
               d.ellipse((30, 60, 38, 68), fill=INK)),
]


def main():
    sheet = Image.new("RGBA", (SMALL * len(ICONS), SMALL), (0, 0, 0, 0))
    for i, fn in enumerate(ICONS):
        sheet.paste(icon(fn), (i * SMALL, 0))
    sheet.save(OUT)
    print("Saved", OUT, sheet.size)


if __name__ == "__main__":
    main()
