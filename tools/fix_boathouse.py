#!/usr/bin/env python3
"""Tidy the boathouse painting so it matches the game (Hans's pins, 2026-12-24).

Works on Gemini's original paintings (read from git, commit 3a8a6c1), all four
seasons, and writes assets/sprites/painted/buildings/g_boathouse*.png:

  1. The painted boat in the doorway goes (the game draws the real canoe
     there when it's home), leaving dark water.
  2. The side door moves one tile along the wall, to where Thea really goes in
     (data/interiors.lua: boathouse door = 2). The window moves along a little
     to make room, and the wall where the door was is filled with plain planks
     copied from the same wall.
  3. Everything under the walls' bottom edge goes: the ragged painted water,
     the stone footing under the front corner and the bit of dock beside the
     doorway. A straight wooden sill runs along the bottom instead; the game
     draws stilts under it (src/boathouse_view.lua).

All positions are the painting's own pixels, before the game mirrors it.
Run: python3 tools/fix_boathouse.py
"""
import io
import subprocess

import numpy as np
from PIL import Image, ImageDraw

ORIGINAL = "3a8a6c1"
NAMES = ["g_boathouse", "g_boathouse_spring", "g_boathouse_autumn", "g_boathouse_winter"]
FOLDER = "assets/sprites/painted/buildings/"

SLOPE = 0.46                      # the side wall's bottom edge drops this much per pixel


def side_y(x):                    # bottom of the side wall (it runs down to the right)
    return 285 + (x - 136) * SLOPE


def front_y(x):                   # bottom of the front wall (it runs up to the right)
    return 295 + (392 - x) * 0.44


CORNER = 272                      # where the two meet (the front corner post)
# The side door with its frame, and the window (outlines: their tops lean
# like the eaves)
DOOR = [(159, 194), (223, 213), (223, 326), (159, 297)]
DOOR_MOVE = (-50, -22)            # one tile along the wall
WINDOW = [(67, 165), (123, 185), (123, 230), (67, 212)]
WINDOW_MOVE = (-20, -8)
PLAIN = (225, 244)                # columns of plain planks, between the door and the corner
DOORWAY = (290, 393)              # the big doorway's inside, left to right


def water_top(x):                 # the slip's water starts below this line (the walkway's edge)
    return 251 + (x - DOORWAY[0]) * 0.34


def load(name):
    data = subprocess.run(["git", "show", f"{ORIGINAL}:{FOLDER}{name}.png"],
                          capture_output=True, check=True).stdout
    return Image.open(io.BytesIO(data)).convert("RGBA")


def mask(shape, size):
    m = Image.new("L", size, 0)
    ImageDraw.Draw(m).polygon(shape, fill=255)
    return np.array(m) > 0


def plain_planks(src, o, hole):
    """Fill the hole with planks from the PLAIN columns. Moving along the wall,
    its lines drop by SLOPE per pixel, so the copy follows them; planks run
    straight up, so a copy that would land below the wall moves up 40 rows."""
    a = np.array(src)
    width = PLAIN[1] - PLAIN[0]
    for y, x in zip(*np.nonzero(hole)):
        if o[y, x, 3] < 10:
            continue
        sx = PLAIN[0] + (x - PLAIN[0]) % width
        sy = int(round(y + (sx - x) * SLOPE))
        while sy > side_y(sx) - 8:
            sy -= 40
        o[y, x, :3] = a[sy, sx, :3]


def fix(img):
    src = img.copy()
    size = img.size
    o = np.array(img)
    door, window = mask(DOOR, size), mask(WINDOW, size)
    # dark water in the doorway, over the painted boat, darker under the roof
    for x in range(*DOORWAY):
        top, bottom = int(water_top(x)), int(front_y(x)) + 1
        for y in range(top, bottom):
            t = (y - top) / max(1, bottom - top)
            o[y, x] = (int(22 + 22 * t), int(32 + 26 * t), int(35 + 26 * t), 255)
    # plain wall where the door and window were
    plain_planks(src, o, door | window)
    # the door and window in their new places
    a = np.array(src)
    for m, (dx, dy) in ((window, WINDOW_MOVE), (door, DOOR_MOVE)):
        for y, x in zip(*np.nonzero(m)):
            o[y + dy, x + dx] = a[y, x]
    # clear everything under the walls, and the dock beside the doorway
    h = o.shape[0]
    for x in range(o.shape[1]):
        if x >= 402:
            o[215:, x, 3] = 0
            continue
        if x < 128:
            continue
        edge = side_y(x) if x < CORNER else front_y(x)
        o[int(edge) + 1:h, x, 3] = 0
    out = Image.fromarray(o)
    d = ImageDraw.Draw(out)
    for x, y in ((300, 286), (330, 300), (360, 296), (310, 318), (378, 304)):   # ripples
        d.line([(x, y), (x + 14, y - 1)], fill=(72, 90, 90, 255), width=1)
    # a straight wooden sill along the bottom of both walls
    sill = [(128, side_y(128)), (CORNER, side_y(CORNER)), (397, front_y(397))]
    for (ax, ay), (bx, by) in zip(sill, sill[1:]):
        d.polygon([(ax, ay - 5), (bx, by - 5), (bx, by + 1), (ax, ay + 1)], fill=(110, 74, 46, 255))
        d.line([(ax, ay - 5), (bx, by - 5)], fill=(150, 112, 78, 255), width=1)
        d.line([(ax, ay + 1), (bx, by + 1)], fill=(52, 40, 34, 255), width=2)
    return out


def main():
    for name in NAMES:
        fix(load(name)).save(FOLDER + name + ".png")
        print("wrote", name)


if __name__ == "__main__":
    main()
