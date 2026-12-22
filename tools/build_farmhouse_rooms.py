#!/usr/bin/env python3
"""The farmhouse's rooms from Hans's flat Gemini panels (2026-12-22).

Use: python3 tools/build_farmhouse_rooms.py <folder with the three sheets>
Makes two repeating floor pictures (boards and kitchen lino) and one sheet of
parts, each one tile wide: inside walls, the low front walls, the stairs and the
fireplace. The game puts the parts together from the house plan
(data/farmhouse.lua), so rooms can be moved or added without painting again.
Needs Python 3 and Pillow. Uses the same tilting as tools/build_farmhouse.py.
"""
import os
import sys

from PIL import Image, ImageChops, ImageDraw

import build_farmhouse as bf
import pack_gemini_pieces as gp

T, STOREY, WALL, LOW, THICK = 24, 32, 36, 6, 6   # world units; WALL and LOW match src/world_draw.lua
CELL, COLS = (48, 64), 8                         # one part's box in screen units, and parts to a row
ORIGIN = (24, 46)                                # where the tile's back corner sits in it
BIG, FINAL = bf.BIG, 2
LAP = 0.8      # each wall piece reaches a little over the one before it, so no pale line shows at the join
CAP, CAP_DARK = (150, 110, 72, 255), (112, 80, 52, 255)
GROUND = os.path.join(gp.pp.OUTPUT_DIR, "ground_world")


def pt(x, y, up=0):
    return ((x - y) * 2 / 3 + ORIGIN[0]) * BIG, ((x + y) / 3 - up + ORIGIN[1]) * BIG


class Parts(bf.House):
    def __init__(self, folder):
        super().__init__(folder, True)
        self.cells = []

    def new(self):
        self.out = Image.new("RGBA", (CELL[0] * BIG, CELL[1] * BIG), (0, 0, 0, 0))

    def keep(self):
        self.cells.append(self.out.resize((CELL[0] * FINAL, CELL[1] * FINAL), Image.LANCZOS))

    def stand(self, im, x, y, up, width):
        w = round(width * BIG)
        im = im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)
        px, py = pt(x, y, up)
        self.out.alpha_composite(im, (round(px - w / 2), max(0, round(py - im.height))))

    def back(self, im, corner=False):
        """A tall wall along the back: its face looks down-left."""
        self.new()
        a = THICK if corner else 0
        im = im.crop((int(im.width * a / T), 0, im.width, im.height))
        b = a if corner else -LAP
        self.tilt(im, pt(b, THICK, WALL), pt(T, THICK, WALL), pt(b, THICK, 0))
        self.shape([pt(T, 0, WALL), pt(T, THICK, WALL), pt(T, THICK, 0), pt(T, 0, 0)], CAP_DARK, False)
        self.shape([pt(min(0, b), 0, WALL), pt(T, 0, WALL), pt(T, THICK, WALL), pt(min(0, b), THICK, WALL)], CAP, False)
        self.line(pt(b, THICK, WALL), pt(T, THICK, WALL), 4)
        self.line(pt(0, 0, WALL), pt(T, 0, WALL), 4)
        self.keep()

    def left(self, im, corner=False):
        """A tall wall down the left: its face looks down-right, in the shade."""
        self.new()
        a = THICK if corner else 0
        im = im.crop((0, 0, int(im.width * (1 - a / T)), im.height))    # seen from inside, y runs right to left
        b = a if corner else -LAP
        self.tilt(im, pt(THICK, T, WALL), pt(THICK, b, WALL), pt(THICK, T, 0), 0.84)
        self.shape([pt(0, T, WALL), pt(THICK, T, WALL), pt(THICK, T, 0), pt(0, T, 0)], CAP, False)
        self.shape([pt(0, min(0, b), WALL), pt(THICK, min(0, b), WALL), pt(THICK, T, WALL), pt(0, T, WALL)], CAP, False)
        self.line(pt(THICK, b, WALL), pt(THICK, T, WALL), 4)
        self.line(pt(0, 0, WALL), pt(0, T, WALL), 4)
        self.keep()

    def low(self, x0, y0, x1, y1):
        """The cut-down front walls: the outside siding with a wooden top."""
        self.new()
        im = self.panel(bf.WALLS, 1, 1)
        strip = im.crop((0, 0, im.width, im.height * LOW // STOREY))
        self.tilt(strip.crop((0, 0, strip.width * (x1 - x0) // T, strip.height)),
                  pt(x0, y1, LOW), pt(x1, y1, LOW), pt(x0, y1, 0))
        self.tilt(strip.crop((0, 0, strip.width * (y1 - y0) // T, strip.height)),
                  pt(x1, y1, LOW), pt(x1, y0, LOW), pt(x1, y1, 0), 0.86)
        self.shape([pt(x0, y0, LOW), pt(x1, y0, LOW), pt(x1, y1, LOW), pt(x0, y1, LOW)], CAP, False)
        self.line(pt(x0, y1, LOW), pt(x1, y1, LOW), 3)
        self.line(pt(x1, y0, LOW), pt(x1, y1, LOW), 3)
        self.line(pt(x0, y0, LOW), pt(x1, y0, LOW), 3)
        self.line(pt(x0, y0, LOW), pt(x0, y1, LOW), 3)
        self.keep()

    def stairs(self):
        """Gemini's flight of stairs, pulled to the game's steepness by three of its corners."""
        self.new()
        im = self.solid(2, 3)
        w, h = im.size
        # in the drawing: the foot of the near corner post, the far foot, and the top of the near side
        near, far, top = (0.365 * w, h), (0, 0.85 * h), (w, 0.36 * h)
        n, f, t = pt(21, T, 0), pt(3, T, 0), pt(21, 0, STOREY - 3)
        ax, ay, bx, by = far[0] - near[0], far[1] - near[1], top[0] - near[0], top[1] - near[1]
        det = ax * by - ay * bx

        def place(x, y):
            a, b = ((x - near[0]) * by - (y - near[1]) * bx) / det, (ax * (y - near[1]) - ay * (x - near[0])) / det
            return n[0] + a * (f[0] - n[0]) + b * (t[0] - n[0]), n[1] + a * (f[1] - n[1]) + b * (t[1] - n[1])
        self.tilt(im, place(0, 0), place(w, 0), place(0, h))
        self.keep()

    def landing(self):
        """The top step at the height of the floor above, on a post."""
        self.new()
        top, under = STOREY, STOREY - 3
        self.shape([pt(19, T, under), pt(21, T, under), pt(21, T, 0), pt(19, T, 0)], CAP)
        self.shape([pt(21, T, under), pt(21, T - 2, under), pt(21, T - 2, 0), pt(21, T, 0)], CAP_DARK)
        im = self.panel(bf.FLATS, 1, 3)
        self.tilt(im.crop((0, 0, im.width, im.height * 3 // 4)), pt(3, 2, top), pt(21, 2, top), pt(3, T, top))
        self.shape([pt(3, T, top), pt(21, T, top), pt(21, T, under), pt(3, T, under)], CAP)
        self.shape([pt(21, T, top), pt(21, 2, top), pt(21, 2, under), pt(21, T, under)], CAP_DARK)
        self.keep()

    def well(self, stairs):
        """The opening upstairs, right over the flight: the same flight seen through it, one storey down."""
        self.new()
        x0, x1, y1 = 3, 21, T - 1
        hole = [pt(x0, 0), pt(x1, 0), pt(x1, y1), pt(x0, y1)]
        inside = Image.new("L", self.out.size, 0)
        ImageDraw.Draw(inside).polygon(hole, fill=255)
        below = Image.new("RGBA", self.out.size, (58, 44, 36, 255))
        below.alpha_composite(ImageChops.offset(stairs, 0, STOREY * BIG))
        # darker the further down it goes
        shade = Image.new("L", (1, self.out.height), 0)
        top, foot = pt(x1, 0)[1], pt(x0, y1)[1]
        for y in range(self.out.height):
            shade.putpixel((0, y), round(110 * max(0, min(1, (y - top) / (foot - top)))))
        dark = Image.new("RGBA", self.out.size, (40, 30, 26, 255))
        dark.putalpha(shade.resize(self.out.size))
        below.alpha_composite(dark)
        self.out.paste(below, (0, 0), inside)
        # the cut edge of the floor, along the left side
        self.shape([pt(x0, 0), pt(x0, y1), pt(x0 + 2, y1), pt(x0 + 2, 0)], CAP_DARK, False)
        self.shape([pt(x0, -1), pt(x1, -1), pt(x1, 1), pt(x0, 1)], CAP)              # the top step's edge
        # a railing down the left side (none in front: it would hide the steps)
        def rail(ax, ay, bx, by, posts):
            for i in range(posts + 1):
                x, y = ax + (bx - ax) * i / posts, ay + (by - ay) * i / posts
                self.shape([pt(x - 0.7, y + 0.7, 13), pt(x + 0.7, y - 0.7, 13), pt(x + 0.7, y - 0.7), pt(x - 0.7, y + 0.7)],
                           CAP if i in (0, posts) else CAP_DARK)
            self.shape([pt(ax, ay, 14.5), pt(bx, by, 14.5), pt(bx, by, 12.5), pt(ax, ay, 12.5)], CAP)
        rail(x0 - 1, 1, x0 - 1, y1, 4)
        self.keep()

    def fireplace(self):
        self.new()
        im = self.solid(2, 4, mirror=True)
        im = im.crop((0, int(im.height * 0.07), im.width, im.height))   # its faded top edge
        self.stand(im, 13, T, -1, 27)
        self.keep()


def boards(im):
    """Floorboards that repeat: two panels side by side, one slid along so the joints don't line up."""
    im = im.convert("RGB").resize((128, 256), Image.LANCZOS)
    out = Image.new("RGB", (256, 256))
    out.paste(im, (0, 0))
    out.paste(im, (128, 110))
    out.paste(im, (128, 110 - 256))
    out.save(os.path.join(GROUND, "house_boards.png"), optimize=True)


def lino(im):
    """Kitchen lino that repeats: four by four whole squares from the middle of the panel."""
    w, h = im.size
    im = im.convert("RGB").crop((round(w / 6), round(h * 2 / 8), round(w * 5 / 6), round(h * 6 / 8)))
    im = im.resize((128, 128), Image.LANCZOS)
    out = Image.new("RGB", (256, 256))
    for x in (0, 128):
        for y in (0, 128):
            out.paste(im, (x, y))
    out.save(os.path.join(GROUND, "house_lino.png"), optimize=True)


def main():
    parts = Parts(sys.argv[1])
    plain, window, door, cracked = (parts.panel(bf.FLATS, 2, c) for c in (1, 2, 3, 4))
    # (a sliver off each side, where the grey paper shows)
    plain, window, door, cracked = (im.crop((im.width // 25, 0, im.width - im.width // 25, im.height))
                                    for im in (plain, window, door, cracked))
    # eight parts to a row, in the order of data/painted.lua
    parts.back(plain, corner=True)
    for im in (plain, window, cracked, door):
        parts.back(im)
    parts.low(0, 18, T, T)
    parts.low(18, 0, T, T)
    parts.left(plain, corner=True)
    for im in (plain, window, cracked):
        parts.left(im)
    parts.stairs()
    flight = parts.out
    parts.landing()
    parts.fireplace()
    parts.well(flight)
    w, h = CELL[0] * FINAL, CELL[1] * FINAL
    sheet = Image.new("RGBA", (w * COLS, h * 2), (0, 0, 0, 0))
    for i, cell in enumerate(parts.cells):
        sheet.paste(cell, (i % COLS * w, i // COLS * h))
    gp.save(sheet, "house_rooms")
    boards(parts.panel(bf.FLATS, 1, 3))
    lino(parts.panel(bf.FLATS, 1, 4))
    print("house_rooms", sheet.size, len(parts.cells), "parts")


if __name__ == "__main__":
    main()
