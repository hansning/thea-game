#!/usr/bin/env python3
"""Pack Hans's Gemini batches 10 and 12: buildings on a light grey background (2026-12-22).

Use: python3 tools/pack_batch10.py <folder>
(kept in /mnt/project-files/thea/gemini-art/batch10/)

  Batch 10, in the game: Cedar Crossing's six buildings, summer and winter
      assets/sprites/painted/buildings/c_<name>.png and c_<name>_winter.png
      + their lines in data/building_art.lua and data/building_base.lua
  Batch 12: six homes from around the world, w_<name>.png, summer only so far. Hans matched
      them to people and farms (2026-12-22). The Japanese one waits in art_raw/ready/ for
      Kaito's stables, which aren't on the map yet.

Every picture comes out at 2x the size it's drawn, so its ground corners
(left, front, right, read off the sheets by eye) are 32 pixels a tile apart.
Needs Python 3 and Pillow.
"""
import glob
import os
import re
import sys

from PIL import Image

import pack_painted as pp

PAINTED = os.path.join(pp.ROOT, "assets", "sprites", "painted", "buildings")
READY = os.path.join(pp.ROOT, "art_raw", "ready")

# name: (the piece of the sheet: left, top, right, bottom), (tiles wide, tiles deep),
#       (left corner, front corner, right corner of the walls on the ground)
CROSSING = {
    "c_pottery": ((0, 0, 907, 765), (5, 5), (167, 624, 463, 747, 810, 587)),
    "c_glassworks": ((907, 0, 1770, 765), (4, 5), (1033, 625, 1312, 745, 1657, 582)),
    "c_stonemason": ((1770, 0, 2720, 765), (4, 5), (1845, 621, 2132, 747, 2484, 581)),
    "c_wheelwright": ((0, 765, 907, 1530), (4, 5), (168, 1313, 453, 1438, 800, 1277)),
    "c_township_hall": ((907, 765, 1720, 1530), (4, 5), (995, 1300, 1310, 1439, 1645, 1277)),
    "c_feed_store": ((1720, 765, 2720, 1530), (7, 6), (1809, 1276, 2185, 1449, 2571, 1260)),
}
HOMES = {
    "w_chinese": ((0, 0, 840, 830), (6, 5), (116, 609, 464, 776, 770, 624)),
    "w_japanese": ((840, 0, 1690, 830), (5, 6), (963, 628, 1253, 771, 1591, 609)),
    "w_swedish": ((1690, 0, 2496, 830), (5, 5), (1782, 620, 2093, 768, 2390, 624)),
    "w_alpine": ((0, 830, 840, 1664), (6, 6), (147, 1400, 462, 1545, 744, 1408)),
    "w_basque": ((840, 830, 1710, 1664), (6, 6), (938, 1388, 1294, 1545, 1616, 1395)),
    "w_lebanese": ((1710, 830, 2496, 1664), (5, 5), (1781, 1398, 2080, 1545, 2380, 1400)),
}
WAITING = ("w_japanese",)


def sheet(folder, tag):
    with Image.open(glob.glob(os.path.join(folder, "*" + tag + ".*"))[0]) as opened:
        return opened.convert("RGBA")


def cut(page, box, tiles, corners):
    """The picture at game size, and its ground corners in that picture."""
    im = page.crop(tuple(b + d for b, d in zip(box, (4, 4, -4, -4))))
    pp.remove_background(im, pp.background_colour(im), True, pockets=True)
    im.putalpha(im.getchannel("A").point(lambda a: 0 if a <= pp.FAINT else a))
    left, top, right, bottom = im.getbbox()
    im = im.crop((left, top, right, bottom))
    scale = sum(tiles) * 32 / (corners[4] - corners[0])
    im = pp.bleed_edges(im.resize((round(im.width * scale), round(im.height * scale)), Image.Resampling.LANCZOS))
    ox, oy = box[0] + 4 + left, box[1] + 4 + top
    base = [round((c - (oy if i % 2 else ox)) * scale) for i, c in enumerate(corners)]
    return im, base


def put_line(file, name, line):
    """Swap name's line in a data file, or add it before the closing bracket."""
    path = os.path.join(pp.ROOT, "data", file)
    with open(path) as f:
        text = f.read()
    found = re.compile(r"^  %s +=.*$" % name, re.M)
    if found.search(text):
        text = found.sub(lambda _: line, text)
    else:
        end = text.rindex("}")
        text = text[:end] + line + "\n" + text[end:]
    with open(path, "w") as f:
        f.write(text)


def into_game(name, page, box, tiles, corners):
    im, base = cut(page, box, tiles, corners)
    im.save(os.path.join(PAINTED, name + ".png"), optimize=True)
    put_line("building_art.lua", name, '  %s = { file = "buildings/%s.png", front = { %d, %d }, left = 0, right = %d },'
             % (name, name, base[2], base[3], im.width - 1))
    put_line("building_base.lua", name, "  %-20s = { base = { %s } },   -- %d x %d (tools/pack_batch10.py)"
             % (name, ", ".join(map(str, base)), *tiles))
    print(name, im.size, base)


def main(folder):
    for tag, season in (("8875ea20", ""), ("29533c98", "_winter")):
        page = sheet(folder, tag)
        for name, (box, tiles, corners) in CROSSING.items():
            into_game(name + season, page, box, tiles, corners)
    page = sheet(folder, "38372fbf")
    for name, (box, tiles, corners) in HOMES.items():
        if name in WAITING:
            cut(page, box, tiles, corners)[0].save(os.path.join(READY, name + ".png"), optimize=True)
        else:
            into_game(name, page, box, tiles, corners)


if __name__ == "__main__":
    main(sys.argv[1])
