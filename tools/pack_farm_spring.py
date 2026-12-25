#!/usr/bin/env python3
"""Pack Gemini's farm sheets of 2026-12-24: early spring, the willow, sumac and dogwood
through the year, the farm dog, the greenhouse's walls and the farm's old things.

Use: python3 tools/pack_farm_spring.py <folder with the sheets>
(kept in /mnt/project-files/thea/gemini-art/farm-2026-12-24/)

The "_early", "_autumn" and "_winter" pictures are laid out exactly like the sheet whose
place they take for part of the year (data/painted.lua "looks"), so they cost no video memory.
Needs Python 3 and Pillow.
"""
import colorsys
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

import pack_game_art as art
import pack_painted as pp
from pack_gemini_pieces import biggest_shape, save, stack, windy

art.SHEETS.update({
    "early_trees": ("b10e7e5b", 3, 2), "early_meadow": ("775d486e", 4, 2), "early_shrubs": ("729150e5", 3, 2),
    "dog": ("3c710826", 3, 2), "puppy": ("a28610e1", 3, 2), "finds": ("51f2a153", 3, 2),
    "old": ("0fbbcc17", 3, 2), "small": ("93b20d98", 3, 2), "willow": ("36b8cdb5", 3, 2),
    "sumac": ("e57be6cc", 4, 2)})
LEAFY = {"early_trees", "early_shrubs", "willow", "sumac"}      # grey shows between the twigs


def piece(folder, sheet, row, col, thin=False):
    """One picture off a sheet at full size, its grey taken away."""
    tag, cols, rows = art.SHEETS[sheet]
    name = next(f for f in os.listdir(folder) if tag in f)
    with Image.open(os.path.join(folder, name)) as opened:
        im = opened.convert("RGBA")
    w, h = im.width / cols, im.height / rows
    im = im.crop((int((col - 1) * w) + 4, int((row - 1) * h) + 4, int(col * w) - 4, int(row * h) - 4))
    pp.remove_background(im, pp.background_colour(im), sheet not in LEAFY and not thin, pockets=True)
    im.putalpha(im.getchannel("A").point(lambda a: 0 if a <= pp.FAINT else a))
    return im.crop(im.getbbox())


def sized(im, high=None, wide=None):
    k = min(high / im.height if high else 9, wide / im.width if wide else 9)
    return im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.Resampling.LANCZOS)


def stand(im, frame, centre=pp.base_x):
    """In the middle of its frame by its foot, two pixels up from the bottom edge."""
    out = Image.new("RGBA", frame, (0, 0, 0, 0))
    x = max(1, min(frame[0] - 1 - im.width, round(frame[0] / 2 - centre(im))))
    if im.width > frame[0] - 2 or im.height > frame[1] - 2:
        sys.exit(f"{im.size} is too big for {frame}")
    out.alpha_composite(im, (x, frame[1] - 2 - im.height))
    return pp.bleed_edges(out)


def row_of(cells):
    out = Image.new("RGBA", (sum(c.width for c in cells), cells[0].height), (0, 0, 0, 0))
    x = 0
    for c in cells:
        out.paste(c, (x, 0))
        x += c.width
    return out


def packed(name):
    with Image.open(os.path.join(pp.OUTPUT_DIR, name + ".png")) as opened:
        return opened.convert("RGBA")


def greener(im):
    """The spring oak came out in autumn's colours: its young leaves go olive green."""
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if a and 0.04 < h < 0.16 and s > 0.3 and v > 0.38:
                h, v = h + (0.21 - h) * 0.72, min(1, v * 1.04)
                px[x, y] = tuple(round(c * 255) for c in colorsys.hsv_to_rgb(h, s * 0.78, v)) + (a,)
    return im


def trees(folder):
    frame, rows = (168, 252), []
    for i, high in enumerate((168, 160, 200)):
        im = piece(folder, "early_trees", 1, i + 1)
        im = sized(greener(im) if i == 1 else im, high, 158)
        rows.append(row_of([stand(im, frame), stand(windy(im, 5), frame)]))
    save(stack(rows), "trees_early")                      # in the place of trees_autumn
    nuts = packed("nut_trees")
    for i in (0, 1):
        nuts.paste(stand(sized(piece(folder, "early_trees", 2, i + 1), (176, 164)[i], 170), (176, 184)), (0, i * 184))
    save(nuts, "nut_trees_early")
    pawpaw = packed("pawpaw")
    cell = stand(sized(piece(folder, "early_trees", 2, 3), 96, 104), (112, 104))
    pawpaw.paste(cell, (0, 0))
    pawpaw.paste(cell, (112, 0))
    save(pawpaw, "pawpaw_early")
    for name, row, col in (("willow_early", 1, 1), ("willow", 1, 2), ("willow_autumn", 1, 3), ("willow_winter", 2, 1)):
        im = sized(piece(folder, "willow", row, col), 163, 150)
        save(stack([stand(im, (160, 200)), stand(windy(im, 6), (160, 200))]), name)


def shrubs(folder):
    """Six rows (serviceberry, hazelnut, prickly ash, sumac, dogwood, lilac), two pictures each."""
    f = (96, 96)
    old = packed("shrubs")

    def cell(sheet, row, col, high):
        return stand(sized(piece(folder, sheet, row, col), high, 92), f)

    def tinted(row, tint):          # no picture of its own for this season yet: a tint, as before
        im = old.crop((0, row * 96, 192, row * 96 + 96))
        r, g, b, a = im.split()
        return Image.merge("RGBA", [c.point(lambda v, t=t: round(v * t)) for c, t in zip((r, g, b), tint)] + [a])

    early = [cell("early_shrubs", i // 3 + 1, i % 3 + 1, high) for i, high in enumerate((81, 78, 76, 78, 74, 76))]
    save(stack([row_of([c, c]) for c in early]), "shrubs_early")
    sumac = [cell("sumac", 1, i, 78) for i in (1, 2, 3, 4)]
    dogwood = [cell("sumac", 2, i, 72) for i in (1, 2, 3, 4)]
    old.paste(row_of([sumac[0], sumac[1]]), (0, 3 * 96))
    old.paste(row_of([dogwood[0], dogwood[1]]), (0, 4 * 96))
    autumn, winter = (1, 0.8, 0.6), (0.8, 0.76, 0.74)
    save(stack([tinted(0, autumn), tinted(1, autumn), tinted(2, autumn), row_of([sumac[2]] * 2),
                row_of([dogwood[2]] * 2), tinted(5, autumn)]), "shrubs_autumn")
    save(stack([tinted(0, winter), row_of([early[1]] * 2), row_of([early[2]] * 2), row_of([sumac[3]] * 2),
                row_of([dogwood[3]] * 2), tinted(5, winter)]), "shrubs_winter")
    save(old, "shrubs")


def meadow(folder):
    """Old grass, new grass, dandelions, violets, marsh marigolds, trilliums, trout lilies, seed heads."""
    cells = []
    for i, (high, wide) in enumerate(((44, 40), (22, 30), (27, 32), (23, 30), (25, 32), (27, 32), (28, 30), (34, 30))):
        cells.append(stand(sized(piece(folder, "early_meadow", i // 4 + 1, i % 4 + 1, thin=i in (0, 7)), high, wide), (48, 48)))
    save(row_of(cells), "meadow_early")                   # in the place of winter_meadow


def dogs(folder):
    for sheet, name, k in (("dog", "farm_dog_grown", 1), ("puppy", "farm_dog_young", 0.74)):
        art_ = [piece(folder, sheet, r, c) for r in (1, 2) for c in (1, 2, 3)]
        scale = min(46 / max(a.width for a in art_), 44 / max(a.height for a in art_)) * k
        cells = [stand(sized(a, a.height * scale), (48, 48), pp.body_x) for a in art_]
        save(stack([row_of(cells[:3]), row_of(cells[3:])]), name)


# name: sheet, row, column, how wide in the game's sheet (a tile is 64 wide, Thea is 60 tall)
OLD = [("mirror", "finds", 1, 1, 24), ("seed_tin", "finds", 1, 2, 24), ("clothesline", "old", 1, 1, 84),
       ("trough", "old", 1, 2, 62), ("hay_rake", "old", 1, 3, 104), ("bench", "old", 2, 1, 62),
       ("kite", "old", 2, 2, 46), ("chopping_stump", "old", 2, 3, 46)]


def old_things(folder):
    cells = []
    for name, sheet, row, col, wide in OLD:
        im = piece(folder, sheet, row, col)
        if name == "trough":            # (its row's hay rake pokes into its corner)
            im = biggest_shape(im)
            im = im.crop(im.getbbox())
        cells.append(stand(sized(im, wide=wide), (128, 112), lambda im: im.width / 2))
    save(stack([row_of(cells[:4]), row_of(cells[4:])]), "farm_more")


def icons(folder):
    """The butter tart and the rye loaf, in the place of the code-drawn ones, and the garden trellis."""
    out = row_of([stand(sized(piece(folder, "small", 1, c), 56, 58), (64, 64), lambda im: im.width / 2) for c in (1, 2)])
    save(out, "bakery_icons")
    ribbon = stand(sized(piece(folder, "small", 1, 3), 13, 15), (48, 48), lambda im: im.width / 2)
    save(row_of([stand(sized(piece(folder, "small", 2, c, thin=True), 44, 42), (48, 48), lambda im: im.width / 2)
                 for c in (1,)] + [ribbon]), "garden_things")


# ------------------------------------------------ the greenhouse's glass walls
# The sheet was painted over shape_A33.jpg, so every corner is where that guide has it:
# the room's back corner at HOME, HALF pixels sideways for each tile, HIGH walls.
SCALE = 2301 / 2000
HOME, HALF, HIGH, LOW, THICK = (1070 * SCALE, 430 * SCALE), 150 * SCALE, 337.5 * SCALE, 84.4 * SCALE, 0.25
FRAME, ANCHOR = (64, 128), (32, 92)      # ANCHOR = where a strip's tile's back corner goes


def glass_room(folder):
    name = next(f for f in os.listdir(folder) if "8400d90c" in f)
    with Image.open(os.path.join(folder, name)) as opened:
        sheet = opened.convert("RGB")
    k = 32 / HALF
    small = sheet.resize((round(sheet.width * k * 4), round(sheet.height * k * 4)), Image.Resampling.LANCZOS)   # (4x the game's size)

    def point(x, y, z):
        return (HOME[0] + (x - y) * HALF) * k * 4, (HOME[1] + (x + y) / 2 * HALF - z) * k * 4

    def strip(x1, y1, x2, y2, z, game_x, game_y, pane=None):
        """The painted box from (x1, y1) to (x2, y2). game_x, game_y = where in its tile it starts in the game.
        pane = the middle of its glass, on the floor plan (x1, y1, x2, y2): all of it is see-through."""
        hull = [(x1, y2, 0), (x2, y2, 0), (x2, y1, 0), (x2, y1, z), (x1, y1, z), (x1, y2, z)]
        mask = Image.new("L", small.size, 0)
        ImageDraw.Draw(mask).polygon([point(*p) for p in hull], fill=255)
        mask = mask.filter(ImageFilter.MaxFilter(5))
        cut = small.convert("RGBA")
        cut.putalpha(mask)
        # where this box's own (x1, y1) corner is, and where that corner goes in the frame
        ox, oy = point(x1, y1, 0)
        gx, gy = ANCHOR[0] + (game_x - game_y) * 32, ANCHOR[1] + (game_x + game_y) * 16
        out = Image.new("RGBA", (FRAME[0] * 4, FRAME[1] * 4), (0, 0, 0, 0))
        out.paste(cut, (round(gx * 4 - ox), round(gy * 4 - oy)))
        # glass: the bluish parts, smoothed so a pane is one even see-through sheet
        glass = Image.new("L", out.size, 0)
        if z == HIGH:
            glass.putdata([255 if a and b > r + 1 and r + g + b > 430 else 0 for r, g, b, a in out.getdata()])
            glass = glass.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MinFilter(9)).filter(ImageFilter.MedianFilter(9))
            if pane:            # (the painted shine is white, like the frames, so it's found by its place)
                dx, dy = round(gx * 4 - ox), round(gy * 4 - oy)
                x3, y3, x4, y4 = pane
                corners = [point(x3, y3, z * 0.1), point(x4, y4, z * 0.1), point(x4, y4, z * 0.86), point(x3, y3, z * 0.86)]
                ImageDraw.Draw(glass).polygon([(x + dx, y + dy) for x, y in corners], fill=255)
        pane = glass.load()
        px = out.load()
        for y in range(out.height):
            for x in range(out.width):
                r, g, b, a = px[x, y]
                if not a:
                    continue
                if pane[x, y]:
                    px[x, y] = (r, g, b, round(a * 0.5))
                elif max(r, g, b) - min(r, g, b) < 5 and min(r, g, b) > 203:    # the sheet's grey
                    px[x, y] = (r, g, b, 0)
        return pp.bleed_edges(out.resize(FRAME, Image.Resampling.LANCZOS))

    t, q = THICK, 1 - THICK
    back = [strip(i, -t, i + 1, 0, HIGH, 0, q, (i + 0.13, 0, i + 0.87, 0)) for i in range(5)]
    left = [strip(-t, i, 0, i + 1, HIGH, q, 0, (0, i + 0.24, 0, i + 0.84)) for i in range(6)]
    post = strip(-t, -t, 0, 0, HIGH, q, q)
    front = [strip(i, 6, i + 1, 6 + t, LOW, 0, q) for i in (0, 1, 3, 4)]
    side = [strip(5, i, 5 + t, i + 1, LOW, 0, 0) for i in range(6)]
    end = strip(5, -t, 5 + t, 0, HIGH, 0, q)
    save(stack([row_of(back + [post]), row_of(left), row_of(front + [end, end]), row_of(side)]), "glass_walls")


def main():
    if len(sys.argv) < 2 or not os.path.isdir(sys.argv[1]):
        sys.exit(__doc__)
    folder = sys.argv[1]
    for job in (trees, shrubs, meadow, dogs, old_things, icons, glass_room):
        if len(sys.argv) < 3 or job.__name__ in sys.argv[2:]:
            job(folder)


if __name__ == "__main__":
    main()
