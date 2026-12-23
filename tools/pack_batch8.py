#!/usr/bin/env python3
"""Pack Hans's Gemini batches 8 and 9 (light grey background, 2026-12-22).

Use: python3 tools/pack_batch8.py <folder>
(kept in /mnt/project-files/thea/gemini-art/batch8/)

In the game now:
  assets/sprites/painted/farm_rows.png   vines, lavender, raspberries, driftwood, fossils
  assets/sprites/painted/structures/garden_shed_*.png   the lean-to, broken and mended, summer and winter
  assets/sprites/painted/garden_shed_mended_mask.png    its door, for the paint tins
Cut out and waiting in art_raw/ready/ (not shipped with the game):
  hot_spring.png    summer pool, winter pool
  hot_spring_things.png   bench with towels, bucket with ladle
  soaking.png       Thea front, back, Leo front, back; second row with a towel on the head.
                    Head and shoulders only: the game draws the water over the cut edge.
  partners_step.png    Paloma, Kesta, Mateo, Kwabena in mid-step: front row, back row
  partners_new.png     Odalie, Xiaoyue, Thandiwe, Bao, Ravi, Tavita: front row, back row
Needs Python 3 and Pillow.
"""
import glob
import os
import sys

from PIL import Image, ImageDraw, ImageOps

import pack_painted as pp
from pack_gemini_pieces import biggest_shape, save, stack

READY = os.path.join(pp.ROOT, "art_raw", "ready")
# part of each file's name, columns, rows
SHEETS = {"plants": ("434bc700", 5, 2), "spring": ("693a5876", 2, 2), "soak": ("99cdc8bf", 2, 2),
          "towel": ("34c8fa5e", 2, 2), "step": ("b3a3b7fb", 4, 2), "shed": ("d42d75cc", 2, 2),
          "new": ("2c034fc4", 0, 2)}
# the six new partners (the sheet with Hans's own body types, not 54c56a85) aren't evenly spaced: the column edges, as parts of the width
NEW_EDGES = (0.02, 0.137, 0.28, 0.5, 0.7, 0.858, 0.99)


def piece(folder, sheet, row, col, thin=False, mirror=False):
    """One picture, grey taken away, trimmed. thin = clear the grey between twigs too."""
    tag, cols, rows = SHEETS[sheet]
    with Image.open(glob.glob(os.path.join(folder, "*" + tag + ".*"))[0]) as opened:
        im = opened.convert("RGBA")
    if cols:
        left, right = (col - 1) * im.width / cols, col * im.width / cols
    else:
        left, right = NEW_EDGES[col - 1] * im.width, NEW_EDGES[col] * im.width
    im = im.crop((int(left) + 4, int((row - 1) * im.height / rows) + 4,
                  int(right) - 4, int(row * im.height / rows) - 4))
    pp.remove_background(im, pp.background_colour(im), not thin, pockets=True)
    im.putalpha(im.getchannel("A").point(lambda a: 0 if a <= pp.FAINT else a))
    if thin:   # (leaves a shade like the grey came out half see-through)
        im.putalpha(im.getchannel("A").point(lambda a: min(255, a * 2)))
    im = im.crop(im.getbbox())
    if not thin:
        im = biggest_shape(im)
    return ImageOps.mirror(im) if mirror else im


def by_width(art, wide, fw, fh):
    """Stand one picture in its frame, `wide` sheet pixels across."""
    return pp.pack_row([art], fw, fh, scale=min(wide / art.width, (fh - 4) / art.height), centre=lambda a: a.width / 2)


def beside(cells):
    out = Image.new("RGBA", (sum(c.width for c in cells), cells[0].height), (0, 0, 0, 0))
    x = 0
    for cell in cells:
        out.paste(cell, (x, 0))
        x += cell.width
    return out


def ready(im, name):
    os.makedirs(READY, exist_ok=True)
    pp.bleed_edges(im).save(os.path.join(READY, name + ".png"))
    print("ready", name, im.size)


def farm_rows(folder):
    """Ten pictures in frames of 96 x 96. One tile is 32 sheet pixels across, and a
    vine spans two tiles, so its posts meet the next one's."""
    def cell(row, col, wide, **more):
        return by_width(piece(folder, "plants", row, col, **more), wide, 96, 96)
    top = [cell(1, c, 92, thin=True, mirror=True) for c in (1, 2, 3)] + [cell(1, 4, 46, thin=True), cell(1, 5, 46)]
    low = [cell(2, c, 50, thin=True) for c in (1, 2)] + [cell(2, 3, 56), cell(2, 4, 58), cell(2, 5, 58)]
    save(stack([beside(top), beside(low)]), "farm_rows")


def door_mask(picture):
    """Pure red wherever the shed's red door is: the part the paint tins colour."""
    inside = Image.new("1", picture.size)
    ImageDraw.Draw(inside).polygon(DOOR, fill=1)
    mask = Image.new("RGB", picture.size)
    for y in range(picture.height):
        for x in range(picture.width):
            r, g, b, a = picture.getpixel((x, y))
            if inside.getpixel((x, y)) and a and r > g * 1.5:
                mask.putpixel((x, y), (255, 0, 0))
    return mask


def shed(folder):
    """The lean-to, laid exactly over the 160 x 156 frame of tools/build_leanto.py's
    stand-in (anchor 80, 72), so data/structure_art.lua doesn't change. The front
    corner of its walls stands on (80, 136); the walls are 130 pixels across."""
    with Image.open(glob.glob(os.path.join(folder, "*" + SHEETS["shed"][0] + ".*"))[0]) as opened:
        sheet = opened.convert("RGBA")
    corners = {"broken": (SHED["broken"], 0), "mended": (SHED["mended"], 0),
               "broken_winter": (SHED["broken"], 1), "mended_winter": (SHED["mended"], 1)}
    half_w, half_h = sheet.width // 2, sheet.height // 2
    for name, ((cx, cy), row) in corners.items():
        left = half_w if name.startswith("mended") else 0
        im = sheet.crop((left + 4, row * half_h + 4, left + half_w - 4, (row + 1) * half_h - 4))
        pp.remove_background(im, pp.background_colour(im), True, pockets=True)
        im.putalpha(im.getchannel("A").point(lambda a: 0 if a <= pp.FAINT else a))
        im = im.resize((round(im.width * SHED_SCALE), round(im.height * SHED_SCALE)), Image.Resampling.LANCZOS)
        out = Image.new("RGBA", (160, 156), (0, 0, 0, 0))
        out.paste(im, (round(80 - (cx - left - 4) * SHED_SCALE), round(136 - (cy - 4) * SHED_SCALE)))
        save(out, "structures/garden_shed_" + name)
        if name == "mended":
            door_mask(out).save(os.path.join(pp.ROOT, "assets", "sprites", "painted", "garden_shed_mended_mask.png"))


DOOR = [(18, 46), (43, 59), (43, 119), (18, 106)]      # round the red door, in the game picture

# where the walls' front corner is on the sheet (top row; the bottom row is the same, half a sheet lower)
SHED, SHED_SCALE = {"broken": (632, 759), "mended": (1874, 759)}, 130 / 715


def hot_spring(folder):
    """The pool covers about 4 x 4 tiles (256 sheet pixels across)."""
    ready(beside([by_width(piece(folder, "spring", 1, c), 256, 264, 176) for c in (1, 2)]), "hot_spring")
    ready(beside([by_width(piece(folder, "spring", 2, 1), 64, 72, 64), by_width(piece(folder, "spring", 2, 2), 24, 72, 64)]),
          "hot_spring_things")


def soaking(folder):
    """Heads and shoulders at the heroes' own size, cut just under the neck."""
    rows = []
    for sheet, keep in (("soak", {1: 0.66, 2: 0.62}), ("towel", {1: 0.70, 2: 0.65})):
        line = []
        for row, col in ((1, 1), (1, 2), (2, 1), (2, 2)):
            art = piece(folder, sheet, row, col)
            art = art.crop((0, 0, art.width, round(art.height * keep[row])))
            line.append(art.crop(art.getbbox()))
        cells = [by_width(art, round(art.width * HEAD_SCALE), 64, 64) for art in line]
        rows.append(beside(cells))
    ready(stack(rows), "soaking")


HEAD_SCALE = 0.068   # brings the painted heads down to the heroes' head size


def people(folder):
    def rows(sheet, count, fw, fh):
        arts = [[piece(folder, sheet, r, c) for c in range(1, count + 1)] for r in (1, 2)]
        scale = (fh - 8) / max(a.height for line in arts for a in line)
        return stack([pp.pack_row(line, fw, fh, scale=scale, centre=pp.body_x) for line in arts])
    ready(rows("step", 4, 80, 112), "partners_step")
    ready(rows("new", 6, 80, 112), "partners_new")


if __name__ == "__main__":
    farm_rows(sys.argv[1])
    shed(sys.argv[1])
    hot_spring(sys.argv[1])
    soaking(sys.argv[1])
    people(sys.argv[1])
