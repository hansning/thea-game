#!/usr/bin/env python3
"""Bramblewick's barrels, crates and planters as things of their own (Hans,
2026-12-23: "individual elements dotted around town", with collision).

1. Cuts them out of Hans's Gemini shop pictures into one sheet,
   assets/sprites/painted/town_things.png (poses: data/painted.lua
   "base.town_things"; where each one stands: data/town_things.lua).
2. Cleans the same things off the front walls of the apothecary and the
   general store, in every season, so nobody walks through a painted barrel.
   Also trims a scrap of another roof off the town hall.
   (The originals stay in art_raw/buildings.)

Run from the repo folder: python3 tools/pack_town_things.py
"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = "assets/sprites/painted/"
RAW = "art_raw/buildings/"
FRAME = 96                 # each thing's frame; its lowest point sits 4 px above the bottom

BARREL = [(188, 408), (196, 402), (210, 401), (222, 404), (226, 412), (227, 430), (223, 447), (212, 453), (200, 453), (191, 447), (187, 430)]
PEARS = [(43, 366), (64, 340), (115, 366), (114, 397), (91, 411), (44, 389)]
GREENS = [(114, 398), (128, 382), (150, 385), (187, 410), (185, 436), (165, 446), (116, 421)]
CRATE = [(21, 298), (52, 285), (89, 302), (88, 339), (57, 353), (24, 337)]
BARRELS2 = [(91, 325), (97, 316), (118, 315), (130, 326), (148, 327), (160, 340), (158, 374), (147, 385), (128, 384), (117, 373), (97, 367), (91, 350)]
PLANTER = [(249, 436), (256, 420), (276, 406), (296, 398), (318, 390), (328, 412), (328, 440), (274, 466), (250, 452)]
TRAP = [(2, 281), (8, 262), (54, 236), (74, 240), (82, 254), (82, 277), (31, 303), (3, 291)]
BASKET = [(266, 298), (278, 285), (300, 282), (313, 296), (309, 319), (290, 327), (272, 321)]

# name, picture, outline, and a gentle scale so they suit each other's size
THINGS = [("barrel", "g_apothecary", BARREL, 1.0), ("pears", "g_apothecary", PEARS, 0.9), ("greens", "g_apothecary", GREENS, 0.9),
          ("crate", "g_general_store", CRATE, 0.9), ("planter", "g_yellow_house", PLANTER, 0.9), ("trap", "g_fish_shed", TRAP, 0.9),
          ("basket", "g_fish_shed", BASKET, 0.8)]


def outline(size, shapes, soft=0.7):
    m = Image.new("L", size, 0)
    for shape in shapes: ImageDraw.Draw(m).polygon(shape, fill=255)
    return np.asarray(m.filter(ImageFilter.GaussianBlur(soft)), float) / 255


def original(name):
    """The untouched picture at game size, cropped the way tools/pack_buildings.py does it."""
    summer = Image.open(RAW + name.rsplit("_winter", 1)[0].rsplit("_spring", 1)[0].rsplit("_autumn", 1)[0] + ".png").convert("RGBA")
    im = Image.open(RAW + name + ".png").convert("RGBA").crop(summer.getbbox())
    return im.resize((448, round(im.height * 448 / im.width)), Image.LANCZOS)


def cut_things():
    sheet = Image.new("RGBA", (FRAME * len(THINGS), FRAME))
    for i, (name, picture, shape, scale) in enumerate(THINGS):
        im = np.asarray(original(picture)).astype(float)
        im[..., 3] *= outline((im.shape[1], im.shape[0]), [grow(shape, -1.5) if name in ("barrel", "basket") else shape])
        if name == "planter":                 # the yellow boards showing between the flowers
            r, g, b = im[..., 0], im[..., 1], im[..., 2]
            ys, xs = np.mgrid[0:im.shape[0], 0:im.shape[1]]
            above = ys < np.where(xs < 274, 434 + (xs - 249) * 0.3, 442 - (xs - 274) * 0.5)
            boards = (r > 105) & (g > r * 0.58) & (g < r * 0.9) & (b < r * 0.5)
            dark = (r < 110) & (abs(r - g) < 30) & (ys < 412 - (xs - 290) * 0.3)
            im[..., 3] *= ~(above & (boards | dark))
        piece = Image.fromarray(im.astype("uint8"), "RGBA")
        piece = piece.crop(piece.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())
        piece = piece.resize((round(piece.width * scale), round(piece.height * scale)), Image.LANCZOS)
        sheet.alpha_composite(piece, (i * FRAME + (FRAME - piece.width) // 2, FRAME - 4 - piece.height))
        print("%-8s %s" % (name, piece.size))
    sheet.save(HERE + "town_things.png", optimize=True)


def clean(name, things, corner, rise, columns, foundation, wall, front=999):
    """Take the painted things off a front wall and finish the wall down to the ground.

    corner = a point on the line where the wall meets the ground, rise = its
    slope; columns = where the wall starts and ends; wall(a, x, y) = what was
    behind a thing at x, y, copied from a clear bit of the same wall; front =
    the building's front corner, where the ground line turns up the other wall."""
    def ground_at(x):
        return corner[1] + (min(x, front) - corner[0]) * rise - max(0, x - front) * rise
    a = np.asarray(original(name)).astype(float)
    out = a.copy()
    gone = outline((a.shape[1], a.shape[0]), things, 0) > 0.5
    for y, x in zip(*np.nonzero(gone)):
        ground = ground_at(x)
        if x < columns[0] or x > columns[1] or y > ground: out[y, x] = (0, 0, 0, 0); continue
        out[y, x] = wall(a, x, y)
        out[y, x, 3] = 255
    for x in range(columns[0], columns[1] + 1):              # a stone footing along the bottom
        ground = ground_at(x)
        for y in range(int(ground) - 6, int(ground) + 1):
            if 0 <= y < a.shape[0]:
                edge = y >= int(ground) - 1 or y == int(ground) - 6
                out[y, x] = (62, 52, 46, 255) if edge else (*foundation, 255)
    Image.fromarray(out.astype("uint8"), "RGBA").save(HERE + "buildings/" + name + ".png", optimize=True)
    print("cleaned", name)


def trim_hall(name):
    """The town hall was cut out with a scrap of the next building's roof on it: take that off."""
    a = np.asarray(original(name)).copy()
    ys, xs = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    a[((xs > 318) & (ys > 550 - (xs - 252) * 0.555)) | ((xs > 398) & (ys > 430))] = 0
    Image.fromarray(a, "RGBA").save(HERE + "buildings/" + name + ".png", optimize=True)


def grow(shape, by=4):
    """The same outline a few pixels bigger, to take its dark edge too."""
    cx, cy = sum(p[0] for p in shape) / len(shape), sum(p[1] for p in shape) / len(shape)
    return [(x + (by if x > cx else -by), y + (by if y > cy else -by)) for x, y in shape]


def store_wall(a, x, y):
    """Boards run along the wall, so slide along them to a clear column, then up."""
    cx = 76 + x % 24
    cy = y - (x - cx) * 0.47
    while cy > 262: cy -= 48
    return a[int(cy), int(cx)]


def shop_wall(a, x, y):
    """The apothecary's shop window and corner post carry straight on down."""
    return a[y - (12 if x < 186 else 34), x]


if __name__ == "__main__":
    cut_things()
    for season in ("", "_spring", "_autumn", "_winter"):
        trim_hall("g_town_hall" + season)
        clean("g_apothecary" + season, [grow(PEARS), grow(GREENS), grow(BARREL), [(180, 425), (232, 425), (232, 456), (180, 456)]]
              + ([] if season == "_winter" else [[(16, 328), (57, 342), (57, 372), (16, 345)]]),
              (58, 347), 0.46, (58, 234), (142, 132, 122), shop_wall, 224)
        clean("g_general_store" + season, [grow(CRATE), grow(BARRELS2, 5), [(10, 274), (36, 280), (36, 305), (10, 305)], [(18, 335), (60, 345), (60, 362), (18, 350)]],
              (14, 296), 0.44, (15, 164), (142, 132, 122), store_wall)
