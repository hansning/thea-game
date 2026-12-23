#!/usr/bin/env python3
"""Lay the painted quilt from the bed over a lap, for resting in the armchair.

Use: python3 tools/make_lap_quilt.py <folder with the "bath" sheet, 79e9ddb7>
(/mnt/project-files/thea/gemini-art/game-art-2026-12-22)

Nothing here is newly painted: the patchwork and its cream fold are lifted off
Hans's Gemini bed and bent over a chest, a lap and two knees. The game stacks
chair, hero, quilt (src/rest.lua), so one picture does for every hero, outfit,
haircut and hat. Saves assets/sprites/painted/lap_quilt.png, in the same frame
as the armchair's (96x112), so the two line up.
Needs Python 3, Pillow and numpy.
"""
import glob
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W, H, UP = 96, 112, 8           # the frame, and how much bigger it's worked at

# The quilt on the bed (pixels in the bed's quarter of the sheet), from the pillow
# end down: left edge, right edge. The first two rows are the cream fold.
BED = [((402, 262), (558, 352)), ((362, 282), (532, 388)),
       ((352, 290), (522, 384)), ((206, 360), (353, 427))]
BED_AT = [0, 0.13, 0.135, 1]
# The same rows on the sitter, in the armchair's frame, and how light each part
# is: chest, the hollow of the lap, the knees, and the hem hanging near the floor.
LAP = [((37.5, 65), (60, 71.5)), ((36, 69), (60.5, 76.5)), ((34.5, 73.5), (58, 82)),
       ((25, 77.5), (47, 89.5)), ((23, 81), (45.5, 93)), ((22.5, 98), (45, 107.5))]
LAP_AT = [0, 0.13, 0.32, 0.66, 0.72, 1]
LIGHT = [1.0, 0.97, 0.88, 1.06, 0.95, 0.76]


def along(rows, at, v):
    """The left and right points of the row at v (0 to 1), smoothly between rows."""
    rows = np.array(rows, float)
    return [np.stack([np.interp(v, at, rows[:, side, k]) for k in (0, 1)], -1) for side in (0, 1)]


def main():
    sheet = Image.open(glob.glob(os.path.join(sys.argv[1], "*79e9ddb7*"))[0]).convert("RGB")
    w, h = sheet.size
    bed = np.array(sheet.crop((0, h // 2, w // 4, h)))
    n = 1500
    v, u = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, n), indexing="ij")
    a, b = along(BED, BED_AT, v)
    src = a + (b - a) * u[..., None]
    a, b = along(LAP, LAP_AT, v)
    dst = a + (b - a) * u[..., None]
    # round over the body: the middle stands up a little, and the hem waves
    dst[..., 1] -= 2.4 * np.sin(np.pi * u) * np.clip(1.25 - v, 0.25, 1)
    dst[..., 1] += np.clip((v - 0.72) / 0.28, 0, 1) * 0.9 * np.sin(u * 9.5)
    light = np.interp(v, LAP_AT, LIGHT)
    light *= 1.04 - 0.26 * np.clip((u - 0.62) / 0.38, 0, 1) ** 1.5       # turning away from the window
    light *= 1 + 0.07 * np.sin(u * 9.5 + 0.6) * np.clip((v - 0.6) / 0.2, 0, 1)   # soft folds down the front
    x, y = (dst[..., 0] * UP).astype(int), (dst[..., 1] * UP).astype(int)
    out = np.zeros((H * UP, W * UP, 4), np.uint8)
    colour = bed[src[..., 1].astype(int), src[..., 0].astype(int)] * light[..., None]
    out[y, x, :3] = np.clip(colour, 0, 255)
    out[y, x, 3] = 255
    pic = Image.fromarray(out)
    # the same thin dark line round it as the rest of the furniture
    mask = pic.getchannel("A").filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.MinFilter(3))
    inner = mask.filter(ImageFilter.MinFilter(9))
    line = Image.new("RGBA", pic.size, (74, 50, 40, 255))
    line.putalpha(mask)
    line.paste(pic, (0, 0), Image.composite(inner, Image.new("L", pic.size), pic.getchannel("A")))
    small = line.convert("RGBa").resize((W, H), Image.LANCZOS).convert("RGBA")
    small.save(os.path.join(ROOT, "assets/sprites/painted/lap_quilt.png"), optimize=True)


main()
