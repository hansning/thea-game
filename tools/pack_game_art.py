#!/usr/bin/env python3
"""Pack Hans's Gemini "game-art" sheets (light grey background, 2026-12-22).

Use: python3 tools/pack_game_art.py <folder with the sheets>
(kept in /mnt/project-files/thea/gemini-art/game-art-2026-12-22/)

Each sheet is an even grid of separate pictures. This cuts out the ones listed
below, takes the grey away and saves them at game size:
  assets/sprites/painted/furniture.png      furniture for houses and shops
  assets/sprites/painted/outdoor.png        yard, playground and countryside things
  assets/sprites/painted/barn_cat_grown.png and the other animals
  art_raw/buildings/t_*.png                 town buildings (then run pack_buildings.py)
It also writes data/furniture_art.lua: where each picture is on its sheet.
Needs Python 3 and Pillow.
"""
import glob
import os
import sys

from PIL import Image, ImageOps

import pack_painted as pp
from pack_gemini_pieces import biggest_shape, save, stack

# sheet: part of its file name, columns, rows
SHEETS = {
    "house": ("72950d2a", 3, 3), "bath": ("79e9ddb7", 4, 2), "shop": ("49936fd5", 4, 3),
    "store": ("d86e3fc2", 4, 3), "farm": ("f7e1b1f9", 4, 3), "play": ("509684e4", 3, 3),
    "light": ("b61ecb4c", 3, 2), "town": ("75194e1f", 3, 2), "cats": ("6f389eba", 4, 3),
    "babies": ("df64a9ae", 4, 3), "grand": ("e14beeb1", 2, 2),
}

# name: sheet, row, column, footprint (its two ground sides added up, in world
# pixels: a tile is 24, so a one-tile box is 48). The game stands the picture's
# lowest point on the front corner of that footprint. All face the lower left.
# "mirror" flips a piece that was painted the other way.
FURNITURE = [
    ("counter_sink", "house", 1, 1, 38), ("fridge", "house", 1, 2, 34), ("table", "house", 1, 3, 42),
    ("chair", "house", 2, 1, 25), ("armchair", "house", 2, 2, 42), ("dresser", "house", 2, 3, 34),
    ("bookshelf", "house", 3, 1, 30), ("box", "house", 3, 2, 32), ("boxes", "house", 3, 3, 34),
    ("tub", "bath", 1, 1, 64, "mirror"), ("toilet", "bath", 1, 2, 27), ("sink", "bath", 1, 3, 26),
    ("shower", "bath", 1, 4, 42), ("bed", "bath", 2, 1, 64), ("stove", "bath", 2, 2, 38),
    ("raised_bed", "bath", 2, 3, 48), ("potting_bench", "bath", 2, 4, 60),
    ("counter", "shop", 1, 1, 60), ("shelf_goods", "shop", 1, 2, 34), ("shelf_tools", "shop", 1, 3, 34),
    ("shelf_bread", "shop", 1, 4, 34), ("shelf_herbs", "shop", 2, 1, 34), ("shelf_cloth", "shop", 2, 2, 34),
    ("shelf_boots", "shop", 2, 3, 34), ("shelf_mail", "shop", 2, 4, 34),
    ("pew", "shop", 3, 1, 54), ("altar", "shop", 3, 2, 58), ("school_desk", "shop", 3, 3, 46),
    ("blackboard", "shop", 3, 4, 34),
    ("counter_apothecary", "store", 1, 1, 62, "mirror"), ("shelf_drawers", "store", 1, 2, 34, "mirror"),
    ("shelf_bottles", "store", 1, 3, 34), ("counter_till", "store", 2, 2, 62, "mirror"),
    ("shelf_grocery", "store", 2, 4, 34),
    ("spiral_stairs", "light", 2, 1, 40), ("lamp", "light", 2, 2, 34), ("hatch", "light", 2, 3, 46),
]
OUTDOOR = [
    ("pump_broken", "farm", 1, 2, 22), ("pump_mended", "farm", 1, 3, 28), ("mailbox", "farm", 1, 4, 24),
    ("cold_frame_broken", "farm", 2, 1, 58), ("cold_frame_mended", "farm", 2, 2, 48),
    ("farm_stand", "farm", 2, 3, 48), ("beehive", "farm", 2, 4, 30),
    ("board", "farm", 3, 1, 36), ("tin", "farm", 3, 2, 11), ("rubble", "farm", 3, 3, 42),
    ("sap_pail", "farm", 3, 4, 13),
    ("swings", "play", 1, 1, 60), ("slide", "play", 1, 2, 60), ("climbing", "play", 1, 3, 52),
    ("sandbox", "play", 2, 1, 72), ("tractor", "play", 2, 2, 84), ("grain_bin", "play", 2, 3, 60),
    ("fox_den", "play", 3, 1, 60), ("beaver_lodge", "play", 3, 2, 56), ("snag", "play", 3, 3, 44),
]
TOWN = ["school", "fire_hall", "hardware", "library", "post_office", "machine_shed"]
SHIFT = {("town", 2, 3): -24}       # a picture that hangs over its cell's left edge (sheet pixels)


def piece(folder, sheet, row, col, mirror=False, half=True):
    tag, cols, rows = SHEETS[sheet]
    with Image.open(glob.glob(os.path.join(folder, "*" + tag + ".*"))[0]) as opened:
        im = opened.convert("RGBA")
    w, h, dx = im.width / cols, im.height / rows, SHIFT.get((sheet, row, col), 0)
    im = im.crop((int((col - 1) * w) + 4 + dx, int((row - 1) * h) + 4, int(col * w) - 4, int(row * h) - 4))
    pp.remove_background(im, pp.background_colour(im), True, pockets=True)
    im.putalpha(im.getchannel("A").point(lambda a: 0 if a <= pp.FAINT else a))
    im = im.crop(im.getbbox())
    if half:
        im = im.resize((im.width // 2, im.height // 2), Image.Resampling.LANCZOS)
    im = biggest_shape(im)
    return ImageOps.mirror(im) if mirror else im


def atlas(folder, name, items, frame, cols):
    """One sheet of standing things, each as wide as its footprint."""
    fw, fh = frame
    rows = -(-len(items) // cols)
    out = Image.new("RGBA", (fw * cols, fh * rows), (0, 0, 0, 0))
    lines = []
    for i, (key, sheet, row, col, sides, *mirror) in enumerate(items):
        art = piece(folder, sheet, row, col, mirror=bool(mirror))
        # a footprint side of 24 world pixels is 16 screen units, 32 sheet pixels
        want = sides * 32 / 24 / art.width
        scale = min(want, (fw - 4) / art.width, (fh - 4) / art.height)
        if scale < want:
            print("  (made smaller to fit its frame:", key, round(scale / want, 2), ")")
        cell = pp.pack_row([art], fw, fh, scale=scale, centre=lambda a: a.width / 2)
        out.paste(cell, (i % cols * fw, i // cols * fh))
        lines.append(f"    {key} = {{ row = {i // cols + 1}, frames = {{ {i % cols + 1} }}, sides = {sides} }},")
    save(out, name)
    return lines


def animal(folder, name, front, back, size, high):
    """The cottontail's layout: walk, walk, sit facing us (left), then facing
    away (right). high = how tall the sitting animal is, in sheet pixels."""
    fronts = [piece(folder, *p) for p in front]
    backs = [piece(folder, *p, mirror=True) for p in back]
    scale = high / fronts[2].height
    scale = min(scale, pp.row_scale(fronts + backs, size, size, pp.body_x))
    save(stack([pp.pack_row(r, size, size, scale=scale, centre=pp.body_x) for r in (fronts, backs)]), name)


def main():
    folder = sys.argv[1]
    lines = ["-- data/furniture_art.lua: where each piece is on its painted sheet, written by",
             "-- tools/pack_game_art.py (don't edit by hand: run the tool). sides = its two",
             "-- ground sides added up, in world pixels (a one-tile box is 24 + 24 = 48).", "return {", "  furniture = {"]
    lines += atlas(folder, "furniture", FURNITURE, (96, 112), 10)
    lines += ["  },", "  outdoor = {"]
    lines += atlas(folder, "outdoor", OUTDOOR, (128, 128), 7)
    lines += ["  },", "}"]
    with open(os.path.join(pp.ROOT, "data", "furniture_art.lua"), "w") as f:
        f.write("\n".join(lines) + "\n")

    animal(folder, "barn_cat_grown", [("cats", 1, 2), ("cats", 1, 1), ("cats", 1, 4)],
           [("cats", 2, 2), ("cats", 2, 3), ("cats", 2, 4)], 48, 38)
    for name, row in (("barn_cat", 1), ("cottontail", 2), ("red_fox", 3)):
        # (one picture walking away: it's used for both steps, and for sitting)
        animal(folder, name + "_young", [("babies", row, 1), ("babies", row, 2), ("babies", row, 3)],
               [("babies", row, 4)] * 3, 48, 28)
    animal(folder, "cottontail_grand", [("grand", 1, 1), ("grand", 1, 2), ("grand", 2, 1)],
           [("grand", 2, 2)] * 3, 96, 84)

    for i, name in enumerate(TOWN):
        im = piece(folder, "town", i // 3 + 1, i % 3 + 1, half=False)
        im.save(os.path.join(pp.ROOT, "art_raw", "buildings", "t_" + name + ".png"))


if __name__ == "__main__":
    main()
