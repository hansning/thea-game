#!/usr/bin/env python3
"""Cut Hans's Gemini batch 14 (2026-12-23): Montreal townhouses and market stalls.

Use: python3 tools/pack_batch14.py <folder with the sheets> <folder for the cut pictures>
(sheets kept in /mnt/project-files/thea/gemini-art/batch14/)

  m_<name>.png and m_<name>_winter.png: nine townhouses, 6 tiles of front by 5 deep, plus
      townhouse_lines.txt, their lines for data/building_art.lua and data/building_base.lua
  market_stalls_new.png: six stalls across, four rows down: stocked, closed, closed in snow,
      boarded up in snow. The front corner of the 2 x 2 tiles is in the same spot of every frame.

Everything comes out at 2x the size it's drawn. Needs Python 3 and Pillow.
"""
import os
import sys

from PIL import Image

import pack_batch10 as b10
import pack_painted as pp

# every townhouse sheet has the same layout: summer on top, winter below
TOWN = {
    "1d430b18": ("limestone", "red_brick", "mansard"),
    "cad84b5b": ("dark_stone", "brown_brick", "mansard_brown"),
    "70a21977": ("yellow_brick", "grey_stone", "porch"),
}
COLUMNS = ((0, 790), (790, 1580), (1580, 2336))
HALVES = (("", 0, 880), ("_winter", 880, 1752))
# left, front, right corner of the walls on the ground, in the top row; the row below is DOWN lower
CORNERS = ((119, 697, 413, 839, 660, 713), (898, 697, 1193, 841, 1439, 713), (1678, 697, 1973, 837, 2217, 713))
DOWN = 875

STALLS = ("aea729fd", "9db39088", "b43de6a1", "f8027585")
STALL_X = (110, 889, 1668)              # left corner of each stall's 2 x 2 tiles
STALL_Y = (655, 1512)
STALL_WIDE = 550                        # from its left corner to its right one
FRAME, ANCHOR = (176, 208), (88, 200)   # ANCHOR = the front corner of the 2 x 2 tiles


def townhouses(folder, out):
    lines = []
    for tag, names in TOWN.items():
        page = b10.sheet(folder, tag)
        for (x0, x1), corners, name in zip(COLUMNS, CORNERS, names):
            for season, y0, y1 in HALVES:
                at = [c + (DOWN if i % 2 and season else 0) for i, c in enumerate(corners)]
                im, base = b10.cut(page, (x0, y0, x1, y1), (6, 5), at)
                full = "m_" + name + season
                im.save(os.path.join(out, full + ".png"), optimize=True)
                lines.append('art  %s = { file = "buildings/%s.png", front = { %d, %d }, left = 0, right = %d },'
                             % (full, full, base[2], base[3], im.width - 1))
                lines.append("base  %s = { base = { %s } }," % (full, ", ".join(map(str, base))))
    with open(os.path.join(out, "townhouse_lines.txt"), "w") as f:
        f.write("\n".join(lines) + "\n")


def stalls(folder, out):
    atlas = Image.new("RGBA", (FRAME[0] * 6, FRAME[1] * 4))
    for row, tag in enumerate(STALLS):
        page = b10.sheet(folder, tag)
        for i in range(6):
            col, half = i % 3, i // 3
            left, mid = STALL_X[col], STALL_Y[half]
            corners = (left, mid, left + STALL_WIDE // 2, mid + STALL_WIDE // 4, left + STALL_WIDE, mid)
            box = (col * 779, half * 876, min((col + 1) * 779, 2336), (half + 1) * 876)
            im, base = b10.cut(page, box, (2, 2), corners)
            at = (ANCHOR[0] - base[2], ANCHOR[1] - base[3])
            if min(at) < 0 or at[0] + im.width > FRAME[0] or at[1] + im.height > FRAME[1]:
                print("stall", row, i, "doesn't fit its frame", at, im.size)
            atlas.alpha_composite(im, (i * FRAME[0] + max(0, at[0]), row * FRAME[1] + max(0, at[1])))
    atlas.save(os.path.join(out, "market_stalls_new.png"), optimize=True)


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    os.makedirs(sys.argv[2], exist_ok=True)
    townhouses(*sys.argv[1:])
    stalls(*sys.argv[1:])
