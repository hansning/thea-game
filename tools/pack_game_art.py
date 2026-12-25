#!/usr/bin/env python3
"""Pack Hans's Gemini "game-art" sheets (light grey background, 2026-12-22).

Use: python3 tools/pack_game_art.py <folder> [more folders]
(kept in /mnt/project-files/thea/gemini-art/: game-art-2026-12-22,
batch2-2026-12-22 and batch3-2026-12-22; give it all three)

Each sheet is an even grid of separate pictures. This cuts out the ones listed
below, takes the grey away and saves them at game size:
  assets/sprites/painted/furniture.png      furniture for houses and shops
  assets/sprites/painted/outdoor.png        yard, playground and countryside things
  assets/sprites/painted/barn_cat_grown.png and the other animals
  assets/sprites/painted/goods_icons.png    backpack and crafting icons
  assets/sprites/painted/nut_trees.png, pawpaw.png, and three rows of shrubs.png
  assets/sprites/painted/hens.png, coop.png, insects.png, seedling_pots.png, young_flowers.png
  art_raw/buildings/t_*.png                 town buildings (then run pack_buildings.py)
It also writes data/furniture_art.lua: where each picture is on its sheet.
Needs Python 3 and Pillow.
"""
import glob
import os
import re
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
    "icons": ("c5561b44", 4, 4),
    # batch 2
    "trees": ("631ed084", 4, 3), "back": ("ee9831fc", 3, 2), "winter": ("9028b93a", 3, 2),
    "icons2": ("2159f9dd", 4, 3), "grand2": ("e8e9a32f", 4, 3),
    # batch 3
    "hens": ("61fbc4d0", 4, 3), "farm3": ("c040b73b", 3, 2), "young": ("0beb355f", 4, 3),
    "grand3": ("0c21483e", 4, 3), "bugs": ("c0dd6d89", 4, 3),
    # batch 4
    "people1": ("43f94b8b", 4, 3), "people2": ("26a2eb01", 4, 3), "homes": ("cd5a5bfc", 3, 2),
    "meadow": ("ec5c8240", 4, 3),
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
    ("raised_bed", "bath", 2, 3, 48), ("potting_bench", "back", 2, 3, 60),
    ("counter", "shop", 1, 1, 60), ("shelf_goods", "shop", 1, 2, 34), ("shelf_tools", "shop", 1, 3, 34),
    ("shelf_bread", "shop", 1, 4, 34), ("shelf_herbs", "shop", 2, 1, 34), ("shelf_cloth", "shop", 2, 2, 34),
    ("shelf_boots", "shop", 2, 3, 34), ("shelf_mail", "shop", 2, 4, 34),
    ("pew", "shop", 3, 1, 54), ("altar", "shop", 3, 2, 58), ("school_desk", "shop", 3, 3, 46),
    ("blackboard", "shop", 3, 4, 34),
    ("counter_apothecary", "store", 1, 1, 62, "mirror"), ("shelf_drawers", "store", 1, 2, 34, "mirror"),
    ("shelf_bottles", "store", 1, 3, 34), ("counter_till", "store", 2, 2, 62, "mirror"),
    ("shelf_grocery", "store", 2, 4, 34),
    ("spiral_stairs", "light", 2, 1, 40), ("lamp", "light", 2, 2, 34), ("hatch", "light", 2, 3, 46),
    # seen from behind, facing the upper right
    ("pew_back", "back", 1, 1, 54), ("chair_back", "back", 1, 2, 25),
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
# in the order of data/painted.lua "base.goods_icons": 4 across, name: sheet, row, column
ICONS = [("icons", row, col) for row in range(1, 5) for col in range(1, 5)] + \
        [("icons2", row, col) for row in range(1, 4) for col in range(1, 5)] + \
        [("bugs", 3, 1), ("bugs", 3, 2), ("bugs", 3, 4)]
TOWN = ["school", "fire_hall", "hardware", "library", "post_office", "machine_shed"]
HOMES = ["house_deck", "house_awning", "shop_twostorey", "cottage_sign", "house_red", "church"]   # the winter town homes sheet
SHIFT = {("town", 2, 3): -24}       # a picture that hangs over its cell's left edge (sheet pixels)


ROWS = {"trees": (0, 0.436, 0.72, 1), "grand3": (0, 0.335, 0.7, 1), "young": (0, 0.362, 0.668, 1),
        "meadow": (0, 0.355, 0.69, 1)}   # where the rows start and end, if they aren't even


def piece(folders, sheet, row, col, mirror=False, half=True, loose=False):
    """One picture off a sheet. loose = keep every part, not just the biggest."""
    tag, cols, rows = SHEETS[sheet]
    found = [f for folder in folders for f in glob.glob(os.path.join(folder, "*" + tag + ".*"))]
    with Image.open(found[0]) as opened:
        im = opened.convert("RGBA")
    w, h, dx = im.width / cols, im.height / rows, SHIFT.get((sheet, row, col), 0)
    top, bottom = (row - 1) * h, row * h
    if sheet in ROWS:
        top, bottom = (int(part * im.height) for part in ROWS[sheet][row - 1:row + 1])
    im = im.crop((int((col - 1) * w) + 4 + dx, int(top) + 4, int(col * w) - 4, int(bottom) - 4))
    # (leaves have grey showing in hundreds of tiny gaps: there, every grey pixel goes)
    # (the same between the slats of the wooden chairs)
    leafy = (sheet, row, col) in (("house", 2, 1), ("back", 1, 2)) or sheet == "trees" or sheet == "young" and row * 4 + col > 10
    pp.remove_background(im, pp.background_colour(im), not leafy, pockets=True)
    im.putalpha(im.getchannel("A").point(lambda a: 0 if a <= pp.FAINT else a))
    im = im.crop(im.getbbox())
    if half:
        im = im.resize((im.width // 2, im.height // 2), Image.Resampling.LANCZOS)
    if not loose:
        im = biggest_shape(im)
    return ImageOps.mirror(im) if mirror else im


def icons(folder, name, items, size, cols):
    """Small pictures, each filling its square."""
    out = Image.new("RGBA", (size * cols, size * -(-len(items) // cols)), (0, 0, 0, 0))
    for i, where in enumerate(items):
        art = piece(folder, *where, loose=True)
        scale = (size - 4) / max(art.size)
        art = art.resize((max(1, round(art.width * scale)), max(1, round(art.height * scale))), Image.Resampling.LANCZOS)
        out.paste(art, (i % cols * size + (size - art.width) // 2, i // cols * size + (size - art.height) // 2))
    save(out, name)


def plants(folder):
    """Trees and shrubs: each pair keeps one scale, so nothing jumps with the season."""
    def pair(row, col, fw, fh, high, order=(0, 1)):
        arts = [piece(folder, "trees", row, col + i) for i in order]
        scale = min(high / arts[0].height, (fw - 4) / max(a.width for a in arts), (fh - 4) / max(a.height for a in arts))
        return pp.pack_row(arts, fw, fh, scale=scale, centre=lambda a: a.width / 2)
    save(stack([pair(1, 1, 176, 184, 176), pair(1, 3, 176, 184, 162)]), "nut_trees")    # hickory, walnut: summer, autumn
    save(pair(2, 1, 112, 104, 96), "pawpaw")                                            # plain, with fruit
    # hazelnut, prickly ash, lilac: rows 2, 3 and 6 of the shrub sheet
    path = os.path.join(pp.ROOT, "assets", "sprites", "painted", "shrubs.png")
    with Image.open(path) as opened:
        sheet = opened.convert("RGBA")
    for row, art in ((2, pair(2, 3, 96, 96, 82)), (3, pair(3, 1, 96, 96, 82, (1, 0))), (6, pair(3, 3, 96, 96, 82))):
        sheet.paste(art, (0, (row - 1) * 96))
    save(sheet, "shrubs")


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


def grid(folder, name, sheet, rows, frame, high):
    """Rows of pictures that all keep one scale. rows = lists of (row, column) on
    the sheet; high = how tall the first picture should be, in sheet pixels."""
    arts = [[piece(folder, sheet, *where) for where in line] for line in rows]
    every = [art for line in arts for art in line]
    scale = min(high / arts[0][0].height, (frame - 2) / max(max(a.width, a.height) for a in every))
    save(stack([pp.pack_row(line, frame, frame, scale=scale, centre=lambda a: a.width / 2) for line in arts]), name)


def batch3(folder):
    """Hens, their coop, insects, potted seedlings and young cut flowers."""
    # a row a breed: Chantecler, Leghorn, Ameraucana; standing, step, pecking, walking away
    grid(folder, "hens", "hens", [[(row, col) for col in range(1, 5)] for row in range(1, 4)], 48, high=44)
    grid(folder, "coop", "farm3", [[(1, 1), (1, 2)]], 96, high=78)                      # summer, winter
    # tomato, pepper, squash, cauliflower, bok choy, gai lan
    grid(folder, "seedling_pots", "young", [[(1, 1), (1, 2), (1, 3), (1, 4), (2, 1), (2, 2)]], 48, high=44)
    # daisy, black-eyed Susan, aster: sprout, then in bud
    grid(folder, "young_flowers", "young", [[(2, 3), (2, 4), (3, 1), (3, 2), (3, 3), (3, 4)]], 48, high=27)
    # a row an insect (bumblebee, honeybee, monarch, firefly): wings up, wings down
    sizes, lines = (19, 17, 23, 18), []
    for i, size in enumerate(sizes):
        arts = [piece(folder, "bugs", row, i + 1, loose=True) for row in (1, 2)]
        lines.append(pp.pack_row(arts, 24, 24, scale=min(size / max(a.width for a in arts), 21 / max(a.height for a in arts)),
                                 centre=lambda a: a.width / 2))
    save(stack(lines), "insects")


def winter_homes(folder):
    """Six town buildings in snow. The painter kept every wall where it was in the
    reference picture (art_raw/refs/town_homes.jpg, made from our summer pictures), so each
    one's ground corners (data/building_base.lua) can be worked out from the summer ones.
    Prints the lines to paste there; run tools/pack_buildings.py afterwards."""
    buildings = os.path.join(pp.ROOT, "art_raw", "buildings")
    with open(os.path.join(pp.ROOT, "data", "building_base.lua")) as f:
        base = {m[0]: [float(n) for n in m[1].split(",")]
                for m in re.findall(r"^  (\w+) += { base = {([^}]+)}", f.read(), re.M)}
    found = glob.glob(os.path.join(folder[0], "*" + SHEETS["homes"][0] + ".*"))[0]
    with Image.open(found) as a, Image.open(os.path.join(pp.ROOT, "art_raw", "refs", "town_homes.jpg")) as b:
        snowy, plain = a.convert("RGBA"), b.convert("RGBA")
    grow = snowy.width / plain.width
    for i, name in enumerate(HOMES):
        def cell(im, edge=4):
            w, h = im.width / 3, im.height / 2
            x, y = i % 3 * w + edge, i // 3 * h + edge
            part = im.crop((round(x), round(y), round(x + w - 2 * edge), round(y + h - 2 * edge)))
            pp.remove_background(part, pp.background_colour(part), True, pockets=True)
            part.putalpha(part.getchannel("A").point(lambda v: 0 if v <= 40 else v))
            return part, part.getchannel("A").getbbox(), (round(x), round(y))
        part, box, (x, y) = cell(snowy)
        _, was, (ox, oy) = cell(plain)
        k = (was[2] - was[0]) / 448 * grow              # one packed summer pixel, in snowy sheet pixels
        size = 448 / (box[2] - box[0])
        left, top = (ox + was[0]) * grow - x - box[0], (oy + was[1]) * grow - y - box[1]
        numbers = [round((n * k + (top if j % 2 else left)) * size) for j, n in enumerate(base[name])]
        part.crop(box).save(os.path.join(buildings, name + "_winter.png"))
        print("  %s = { base = { %s } }," % (name + "_winter", ", ".join(map(str, numbers))))


def batch4(folder):
    """The villagers' steps and backs, snowy town homes, dead winter plants, small things."""
    for sheet, names in (("people1", ("marguerite", "owen", "paloma", "fisher")),
                         ("people2", ("botanist", "farmer", "girl", "grandma"))):
        for col, name in enumerate(names):
            for row, pose in enumerate(("step", "back", "back_step")):
                # (tools/pack_town.py puts them on the villagers' sheet)
                piece(folder, sheet, row + 1, col + 1).save(
                    os.path.join(pp.ROOT, "art_raw", "villagers", name + "_" + pose + ".png"))
    winter_homes(folder)
    meadow(folder)


def meadow(folder):
    # milkweed, black-eyed Susan, bergamot, goldenrod, aster, bluestem (the order of
    # sprites.meadow), then tall grass upright and bent
    arts = [piece(folder, "meadow", r, c, loose=True) for r in (1, 2) for c in range(1, 5)]
    scale = min(44 / max(a.height for a in arts), 46 / max(a.width for a in arts))
    save(pp.pack_row(arts, 48, 48, scale=scale, centre=lambda a: a.width / 2), "winter_meadow")
    # a fallen branch, a field stone, weeds, a ladybug: how wide each is
    out = Image.new("RGBA", (48 * 4, 32), (0, 0, 0, 0))
    for i, wide in enumerate((36, 20, 22, 9)):
        art = piece(folder, "meadow", 3, i + 1, loose=True)
        art = art.resize((wide, max(1, round(art.height * wide / art.width))), Image.Resampling.LANCZOS)
        out.paste(art, (i * 48 + (48 - wide) // 2, 30 - art.height))
    save(out, "small_things")


def animal(folder, name, front, back, size, high):
    """The cottontail's layout: walk, walk, sit facing us (left), then facing
    away (right). high = how tall the sitting animal is, in sheet pixels."""
    fronts = [piece(folder, *p) for p in front]
    backs = [piece(folder, *p, mirror=True) for p in back]
    scale = high / fronts[2].height
    scale = min(scale, pp.row_scale(fronts + backs, size, size, pp.body_x))
    save(stack([pp.pack_row(r, size, size, scale=scale, centre=pp.body_x) for r in (fronts, backs)]), name)


def main():
    folder = sys.argv[1:]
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

    animal(folder, "rescue_raccoon_grand", [("grand2", 3, 1), ("grand2", 3, 2), ("grand2", 3, 3)],
           [("grand2", 3, 4)] * 3, 96, 80)
    for name, row in (("barn_cat", 1), ("red_fox", 2)):
        animal(folder, name + "_grand", [("grand3", row, 1), ("grand3", row, 2), ("grand3", row, 3)],
               [("grand3", row, 4)] * 3, 96, 80)
    batch3(folder)
    batch4(folder)
    icons(folder, "goods_icons", ICONS, 64, 8)
    plants(folder)

    for i, name in enumerate(TOWN):
        im = piece(folder, "town", i // 3 + 1, i % 3 + 1, half=False)
        im.save(os.path.join(pp.ROOT, "art_raw", "buildings", "t_" + name + ".png"))
        im = piece(folder, "winter", i // 3 + 1, i % 3 + 1, half=False)
        im.save(os.path.join(pp.ROOT, "art_raw", "buildings", "t_" + name + "_winter.png"))
    for name, row, col in (("chapel", 1, 3), ("chapel_winter", 2, 1), ("cellar", 2, 2), ("ruin", 2, 3)):
        im = piece(folder, "farm3", row, col, half=False)
        im.save(os.path.join(pp.ROOT, "art_raw", "buildings", "t_" + name + ".png"))


if __name__ == "__main__":
    main()
