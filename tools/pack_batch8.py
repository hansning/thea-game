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
                    The water that covers them from the chest down is part of the picture.
  partners_step.png    Paloma, Kesta, Mateo, Kwabena in mid-step: front row, back row
  partners_new.png     Odalie, Xiaoyue, Thandiwe, Bao, Ravi, Tavita: front row, back row
  partners_new_step.png   the same six in mid-step (batch 11)
Needs Python 3 and Pillow.
"""
import glob
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageOps

import pack_painted as pp
from pack_gemini_pieces import biggest_shape, save, stack

READY = os.path.join(pp.ROOT, "art_raw", "ready")
# part of each file's name, columns, rows
SHEETS = {"plants": ("434bc700", 5, 2), "spring": ("693a5876", 2, 2), "soak": ("99cdc8bf", 2, 2),
          "towel": ("34c8fa5e", 2, 2), "step": ("b3a3b7fb", 4, 2), "shed": ("d42d75cc", 2, 2),
          "new": ("2c034fc4", 0, 2),
          "new_step": ("40485bf1", 0, 2)}     # batch 11, kept in gemini-art/batch11/
# the six new partners (the sheet with Hans's own body types, not 54c56a85) aren't evenly spaced: the column edges, as parts of the width
NEW_EDGES = {"new": (0.02, 0.137, 0.28, 0.5, 0.7, 0.858, 0.99),
             "new_step": (0.02, 0.17, 0.335, 0.5, 0.67, 0.83, 0.99)}


def piece(folder, sheet, row, col, thin=False, mirror=False, gaps=False):
    """One picture, grey taken away, trimmed. thin = clear the grey between twigs too;
    gaps = clear the narrow slits of it between arms, legs and body."""
    tag, cols, rows = SHEETS[sheet]
    with Image.open(glob.glob(os.path.join(folder, "*" + tag + ".*"))[0]) as opened:
        im = opened.convert("RGBA")
    if cols:
        left, right = (col - 1) * im.width / cols, col * im.width / cols
    else:
        left, right = NEW_EDGES[sheet][col - 1] * im.width, NEW_EDGES[sheet][col] * im.width
    im = im.crop((int(left) + 4, int((row - 1) * im.height / rows) + 4,
                  int(right) - 4, int(row * im.height / rows) - 4))
    bg = pp.background_colour(im)
    whole = im.convert("RGB")
    pp.remove_background(im, bg, not thin, pockets=True)
    if gaps:
        r, g, b = ImageChops.difference(whole, Image.new("RGB", whole.size, bg)).split()
        off = ImageChops.lighter(ImageChops.lighter(r, g), b)
        slit = off.point(lambda d: 255 if d <= 14 else 0).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(7))
        slit = ImageChops.darker(slit, off.point(lambda d: 255 if d <= 90 else 0))
        im.putalpha(ImageChops.subtract(im.getchannel("A"), slit))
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


DEPTHS = 9           # pictures of each view, from shoulders showing to the nose at the water
SURFACE = 54         # where the water's surface is in every frame, so only the hero moves


def soaking(folder):
    """The heroes in the water, at their own size. Each row is one view (Thea front, Thea back,
    Leo front, Leo back, then the same four with a towel), each column a little deeper: neck and
    shoulders show in the first, only nose and up in the last (Hans, 2026-12-23: hold X to sink).
    Front and back sit equally high. The water is part of the picture and always covers the
    chest (Hans, 2026-12-22), whatever the game draws round it."""
    rows = []
    # how far up from the bottom of Gemini's picture the water comes, as a share of the sheet's
    # height: (highest, deepest). Measured from the bottom, because front and back end level there.
    water = {1: (0.113, 0.252), 2: (0.131, 0.262)}
    for sheet in ("soak", "towel"):
        for row, col in ((1, 1), (1, 2), (2, 1), (2, 2)):
            art, tall = piece(folder, sheet, row, col), 1664
            high, deep = water[row]
            cells = []
            for i in range(DEPTHS):
                up = high + (deep - high) * i / (DEPTHS - 1)
                line = round(art.height - up * tall)
                shown = in_water(art, line)
                small = shown.resize((round(shown.width * HEAD_SCALE), round(shown.height * HEAD_SCALE)), Image.LANCZOS)
                cell = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
                cell.alpha_composite(small, (32 - small.width // 2, SURFACE - round(line * HEAD_SCALE)))
                cells.append(cell)
            rows.append(beside(cells))
    ready(stack(rows), "soaking")


WATER, RIPPLE = (150, 190, 186), (222, 238, 232)     # the painted pool's own colours


def in_water(art, line):
    """art cut off at height `line`, with an oval of cloudy water and two ripples round it."""
    band = art.crop((0, max(0, line - 40), art.width, line)).getbbox()   # as wide as the body is there
    wide = band[2] - band[0]
    rx, ry = round(art.width * 0.62), round(wide * 0.17)
    out = Image.new("RGBA", (rx * 2, line + ry + 4), (0, 0, 0, 0))
    cx = rx
    left = cx - art.width // 2
    middle = (band[0] + band[2]) / 2                   # the body's middle at the water, across the picture
    pool = Image.new("RGBA", out.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(pool)
    for step in range(12):                             # fades out toward its edge
        k = 1 - step / 24
        draw.ellipse((left + middle - wide * 0.62 * k, line - ry * k, left + middle + wide * 0.62 * k, line + ry * k), fill=WATER + (20 + step * 21,))
    out.alpha_composite(pool)
    body = art.crop((0, 0, art.width, line))
    # the water's near edge curves: hide the body below the front half of a smaller oval
    bx, by = wide * 0.5, ry * 0.55
    curve = Image.new("L", body.size, 255)
    px = curve.load()
    for x in range(body.width):
        t = max(0.0, 1 - ((x - middle) / bx) ** 2) ** 0.5
        for y in range(max(0, round(line - by + by * t)), body.height):
            px[x, y] = 0
    body.putalpha(Image.composite(body.getchannel("A"), Image.new("L", body.size, 0), curve))
    out.alpha_composite(body, (left, 0))
    draw = ImageDraw.Draw(out)
    for k, thick in ((1.0, 9), (1.16, 6)):              # ripples round the arms
        draw.arc((left + middle - bx * k, line - by - by * k, left + middle + bx * k, line - by + by * k), 8, 172, fill=RIPPLE + (255,), width=thick)
    return out


HEAD_SCALE = 0.068   # brings the painted heads down to the heroes' head size


def people(folder):
    def rows(sheet, count, fw, fh):
        arts = [[piece(folder, sheet, r, c, gaps=True) for c in range(1, count + 1)] for r in (1, 2)]
        scale = (fh - 8) / max(a.height for line in arts for a in line)
        return stack([pp.pack_row(line, fw, fh, scale=scale, centre=pp.body_x) for line in arts])
    ready(rows("step", 4, 80, 112), "partners_step")
    ready(rows("new", 6, 80, 112), "partners_new")
    ready(rows("new_step", 6, 80, 112), "partners_new_step")


if __name__ == "__main__":
    farm_rows(sys.argv[1])
    # (shed(): the closed lean-to, replaced by tools/build_workshop.py on 2026-12-24)
    hot_spring(sys.argv[1])
    soaking(sys.argv[1])
    people(sys.argv[1])
