#!/usr/bin/env python3
"""Cut Gemini's repainted town buildings (batch 17, 2026-12-24) out of their sheets.

Each sheet holds four buildings, two across and two down, and its winter sheet is the
same picture with snow on it. Both seasons of a building are cropped and scaled
alike, so they share one measured base (data/building_base.lua). Writes the game's
pictures, assets/sprites/painted/buildings/r_<name>.png and r_<name>_winter.png, and
their lines in data/building_art.lua. (Don't run pack_buildings.py for these: it packs
every building again.) The big sheets stay out of the repo, in the project's files.

Run: cd tools; python3 -B pack_town_repaint.py <folder with the sheets>
"""
import os
import re
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

from pack_buildings import bleed, measure

# (summer sheet, winter sheet, the four buildings: top left, top right, bottom left, bottom right)
SHEETS = [
    ("88b6f6fc", "6f731c21", ["inn", "store", "hall", "church"]),
    ("a05c9c56", "7629982e", ["barn", "red_cottage", "stone_pair", "bait_shop"]),
    ("ad426296", "e62eeaab", ["green_inn", "winery", "cider_house", "boathouse"]),
    ("d045448c", "a391b7bc", ["blue_house", "limestone_house", "brick_house", "cream_cottage"]),
]
WIDTH = 448


def cut(im):
    """The building without its plain grey ground: everything the grey can be reached from the edge."""
    im = im.convert("RGB")
    grey = im.getpixel((6, 6))
    far = ImageChops.difference(im, Image.new("RGB", im.size, grey)).convert("L").point(lambda v: 255 if v > 14 else 0)
    far = far.filter(ImageFilter.MaxFilter(3))
    ImageDraw.floodfill(far, (0, 0), 128)
    solid = far.point(lambda v: 0 if v == 128 else 255).filter(ImageFilter.MinFilter(5))
    # the grey seen through a porch or round a hanging sign: bigger flat patches of exactly that grey
    flat = ImageChops.difference(im, Image.new("RGB", im.size, grey)).convert("L").point(lambda v: 255 if v <= 5 else 0)
    flat = flat.filter(ImageFilter.MinFilter(9)).filter(ImageFilter.MaxFilter(11))
    solid = ImageChops.subtract(solid, flat)
    out = im.convert("RGBA")
    out.putalpha(solid.filter(ImageFilter.GaussianBlur(0.8)))
    return out


def main():
    folder = sys.argv[1]
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
    out = os.path.join(root, "assets", "sprites", "painted", "buildings")
    lines = []
    for summer, winter, names in SHEETS:
        sheets = []
        for tag in (summer, winter):
            with Image.open(os.path.join(folder, next(f for f in os.listdir(folder) if tag in f))) as im:
                sheets.append(im.convert("RGB"))
        w, h = sheets[0].size
        for i, name in enumerate(names):
            cell = (i % 2 * w // 2, i // 2 * h // 2, (i % 2 + 1) * w // 2, (i // 2 + 1) * h // 2)
            cuts = [cut(s.crop(cell)) for s in sheets]
            boxes = [c.split()[3].point(lambda a: 255 if a > 128 else 0).getbbox() for c in cuts]
            box = (min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes))
            for c, season in zip(cuts, ("", "_winter")):
                c = c.crop(box)
                c = c.resize((WIDTH, round(c.height * WIDTH / c.width)), Image.LANCZOS)
                c = bleed(c)
                c.save(os.path.join(out, f"r_{name}{season}.png"), optimize=True)
                fx, fy, left, right = measure(c)
                lines.append(f'  r_{name}{season} = {{ file = "buildings/r_{name}{season}.png", '
                             f'front = {{ {fx}, {fy} }}, left = {left}, right = {right} }},')
    path = os.path.join(root, "data", "building_art.lua")
    with open(path) as f:
        text = re.sub(r"  r_\w+ = .*\n", "", f.read())
    end = text.rindex("}")
    with open(path, "w") as f:
        f.write(text[:end] + "\n".join(sorted(lines)) + "\n" + text[end:])


if __name__ == "__main__":
    main()
