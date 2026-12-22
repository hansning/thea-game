#!/usr/bin/env python3
"""Put the farmhouse together from Hans's flat Gemini panels (2026-12-21).

Use: python3 tools/build_farmhouse.py <folder with the three sheets>
The sheets hold flat, straight-on panels one tile wide and one storey tall, plus
solid parts (chimney, posts, railing, steps). This tilts each panel onto its wall
or roof in the game's isometric view and saves one finished picture, so the game
itself does no extra work. Change the numbers below to make a bigger house.
Positions: x runs down-right, y runs down-left (24 to a tile, from the house's
back corner), up is height in screen units, the same as src/iso.lua.
Needs Python 3 and Pillow.
"""
import glob
import os
import sys

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageOps

import pack_gemini_pieces as gp

WALLS, FLATS, SOLIDS = "79700118", "fe119ae7", "5589fa7a"
T, STOREY = 24, 32
W, D, STOREYS = 6, 6, 2          # tiles wide, tiles deep, floors
RISE, OVER = 52, 5               # the roof's height, and how far it sticks out
PORCH, FLOOR, AWNING = 16, 5, 35 # the porch's depth, its floor's height, its roof's height
DOOR = 4                         # the front door's tile
BOX = (-124, -140, 234, 262)     # the picture: left, top, width, height in screen units
BIG, FINAL = 6, 2                # pixels to a screen unit while building, and in the game
INK = (74, 54, 40, 255)
X1, Y1, H = W * T, D * T, STOREY * STOREYS


def pt(x, y, up=0):
    return ((x - y) * 2 / 3 - BOX[0]) * BIG, ((x + y) / 3 - up - BOX[1]) * BIG


class House:
    def __init__(self, folder, worn):
        self.folder, self.worn = folder, worn
        self.out = Image.new("RGBA", (BOX[2] * BIG, BOX[3] * BIG), (0, 0, 0, 0))
        self.sheets = {}
        gp.SHEETS["solids"] = (SOLIDS, 4, 2)

    def panel(self, tag, row, col):
        """One flat panel, trimmed to its own edges."""
        if tag not in self.sheets:
            self.sheets[tag] = Image.open(glob.glob(os.path.join(self.folder, "*" + tag + ".*"))[0]).convert("RGB")
        im = self.sheets[tag]
        w, h = im.width / 4, im.height / 2
        cell = im.crop((int((col - 1) * w), int((row - 1) * h), int(col * w), int(row * h)))
        ground = cell.getpixel((8, 8))
        # panels are warmer than the blue-grey paper
        warm = Image.new("L", cell.size)
        warm.putdata([255 if abs(r - ground[0]) + abs(g - ground[1]) + abs(b - ground[2]) > 45 else 0
                      for r, g, b in cell.getdata()])
        # an edge is where most of the row or column is panel
        cols = [x for x, v in enumerate(warm.resize((cell.width, 1), Image.BOX).getdata()) if v > 90]
        rows = [y for y, v in enumerate(warm.resize((1, cell.height), Image.BOX).getdata()) if v > 90]
        return cell.crop((cols[0] + 5, rows[0] + 4, cols[-1] - 4, rows[-1] - 3)).convert("RGBA")

    def tilt(self, im, a, b, c, light=1.0, mask=None):
        """Lay a flat picture down with its top-left at a, top-right at b, bottom-left at c."""
        if light != 1.0:
            alpha = im.getchannel("A")
            im = ImageEnhance.Brightness(im.convert("RGB")).enhance(light).convert("RGBA")
            im.putalpha(alpha)
        ux, uy, vx, vy = b[0] - a[0], b[1] - a[1], c[0] - a[0], c[1] - a[1]
        det = ux * vy - uy * vx
        w, h = im.size
        k = (vy / det * w, -vx / det * w, -uy / det * h, ux / det * h)
        box = [f(p[i] for p in (a, b, c, (b[0] + c[0] - a[0], b[1] + c[1] - a[1]))) for i in (0, 1) for f in (min, max)]
        x0, x1, y0, y1 = int(box[0]) - 2, int(box[1]) + 3, int(box[2]) - 2, int(box[3]) + 3
        # drawn a hair bigger so neighbouring panels meet without a gap
        cx, cy = (b[0] + c[0]) / 2, (b[1] + c[1]) / 2
        g = 0.985
        m = (k[0] * g, k[1] * g, w / 2 + k[0] * g * (x0 - cx) + k[1] * g * (y0 - cy),
             k[2] * g, k[3] * g, h / 2 + k[2] * g * (x0 - cx) + k[3] * g * (y0 - cy))
        laid = Image.new("RGBA", self.out.size, (0, 0, 0, 0))
        laid.paste(im.transform((x1 - x0, y1 - y0), Image.AFFINE, m, Image.BICUBIC), (x0, y0))
        if mask:
            keep = Image.new("L", self.out.size, 0)
            ImageDraw.Draw(keep).polygon(mask, fill=255)
            laid.putalpha(Image.composite(laid.getchannel("A"), Image.new("L", self.out.size, 0), keep))
        self.out.alpha_composite(laid)

    def soft(self, im):
        """Peeling paint that fades out at the edges, so it doesn't look like a square."""
        w, h = im.size
        blob = Image.new("L", (w, h), 0)
        ImageDraw.Draw(blob).ellipse((w * 0.08, h * 0.08, w * 0.92, h * 0.92), fill=255)
        im = im.copy()
        im.putalpha(blob.filter(ImageFilter.GaussianBlur(w / 9)))
        return im

    def shape(self, points, fill, line=True):
        d = ImageDraw.Draw(self.out)
        d.polygon(points, fill=fill)
        if line:
            d.line(points + points[:1], fill=INK, width=4, joint="curve")

    def line(self, a, b, width=5, fill=INK):
        ImageDraw.Draw(self.out).line([a, b], fill=fill, width=width)

    def south(self, im, tile, base, y=Y1, light=1.0, height=STOREY):
        x = (tile - 1) * T
        self.tilt(im, pt(x, y, base + height), pt(x + T, y, base + height), pt(x, y, base), light)

    def east(self, im, tile, base, light=0.86, mask=None):
        y = tile * T                       # seen from outside, y runs right to left
        self.tilt(im, pt(X1, y, base + STOREY), pt(X1, y - T, base + STOREY), pt(X1, y, base), light, mask)

    def slope(self, x0, x1, ya, ua, yb, ub, light=1.0, rows=1.0, patch=None, across=3):
        """Shingles from the low edge (ya, ua) up to the high edge (yb, ub)."""
        im = self.panel(FLATS, 1, 1)
        step = (x1 - x0) / across
        for i in range(across):
            part = self.panel(FLATS, 1, 2) if i == patch else im
            part = part.crop((0, 0, part.width, int(part.height * rows)))
            if i % 2 and i != patch:
                part = ImageOps.mirror(part)
            a = x0 + i * step
            self.tilt(part, pt(a, yb, ub), pt(a + step, yb, ub), pt(a, ya, ua), light)

    def build(self):
        worn = self.worn
        plain, window, door = (self.panel(WALLS, 1, c) for c in (1, 2, 3))
        peel, boarded, cracked, old_door = (self.panel(WALLS, 2, c) for c in (1, 2, 3, 4))
        if not worn:
            peel, boarded, cracked, old_door = plain, window, window, door
        else:
            peel = self.soft(peel)
        # walls: the two sides we see
        for floor in range(STOREYS):
            for tile in range(1, W + 1):
                im = window if tile in (2, 6) or (floor == 1 and tile == DOOR) else plain
                if (tile, floor) in ((5, 1), (1, 0), (3, 0)):
                    im = peel
                if (tile, floor) == (2, 0):
                    im = cracked
                if not (floor == 0 and tile == DOOR):
                    self.south(plain, tile, floor * STOREY)
                    self.south(im, tile, floor * STOREY)
            for tile in range(1, D + 1):
                im = window if tile in (2, 5) else plain
                if (tile, floor) in ((3, 0), (6, 1), (4, 1)):
                    im = peel
                if (tile, floor) == (2, 1):
                    im = boarded
                self.east(plain, tile, floor * STOREY)
                self.east(im, tile, floor * STOREY)
        # the gable end, cut to the roof's slope
        mid = Y1 / 2
        gable = [pt(X1, Y1, H), pt(X1, mid, H + RISE), pt(X1, 0, H)]
        for up in (H, H + STOREY):
            for tile in range(1, D + 1):
                self.east(plain, tile, up, mask=gable)
        self.east(window, D / 2 + 0.5, H + 3, mask=gable)
        # corner boards and the stone footing
        self.tilt(plain.crop((0, 4, 30, 24)), pt(X1 - 2.5, Y1, H), pt(X1, Y1, H), pt(X1 - 2.5, Y1, 0), 1.03)
        self.tilt(plain.crop((0, 4, 30, 24)), pt(X1, Y1, H), pt(X1, Y1 - 2.5, H), pt(X1, Y1, 0), 0.9)
        self.line(pt(X1, Y1, H), pt(X1, Y1, 0), 4)
        self.shape([pt(X1, Y1, 3), pt(X1, 0, 3), pt(X1, 0, 0), pt(X1, Y1, 0)], (128, 122, 112, 255))
        # the door stands on the porch floor (two siding boards up, so the boards still line up)
        self.south(old_door, DOOR, STOREY * 2 / 15)
        self.south(window, DOOR, STOREY)
        self.porch()
        self.roof()
        self.out.putalpha(self.out.getchannel("A").point(lambda a: 0 if a < 12 else a))
        return self.out.resize((BOX[2] * FINAL, BOX[3] * FINAL), Image.LANCZOS)

    def solid(self, row, col, mirror=False):
        return gp.piece(self.folder, "solids", row, col, mirror=mirror)

    def stand(self, im, x, y, up, width):
        """A solid part, its bottom corner standing on a point."""
        w = round(width * BIG)
        im = im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)
        px, py = pt(x, y, up)
        self.out.alpha_composite(im, (round(px - w / 2), round(py - im.height)))

    def porch(self):
        boards = self.panel(FLATS, 1, 3)
        front = Y1 + PORCH
        self.shape([pt(0, front, FLOOR), pt(X1, front, FLOOR), pt(X1, front, 0), pt(0, front, 0)], (150, 112, 74, 255))
        self.shape([pt(X1, front, FLOOR), pt(X1, Y1, FLOOR), pt(X1, Y1, 0), pt(X1, front, 0)], (122, 90, 60, 255))
        for i in range(W):
            part = boards.crop((0, 0, boards.width, boards.height // 2))
            self.tilt(part, pt(i * T, Y1, FLOOR), pt(i * T + T, Y1, FLOOR), pt(i * T, front, FLOOR), 1.02)
        self.line(pt(0, front, FLOOR), pt(X1, front, FLOOR), 4)
        # the steps come down in front of the door
        self.stand(self.solid(2, 1, mirror=True), DOOR * T - T / 2 + 5, front + 11, -1, 24)
        self.rail()
        self.awning()

    def rail(self):
        front = Y1 + PORCH - 2
        good, broken = self.solid(1, 3), self.solid(1, 4)
        post = self.solid(1, 2)

        def section(im, x0, x1):
            # the drawing runs down-right already: pull its slope to the game's
            w, h = im.size
            drop = 0.475 * w                       # how far its top rail falls across the picture
            tall = h - drop
            a, b = pt(x0, front, FLOOR + 12), pt(x1, front, FLOOR + 12)
            c = pt(x0, front, FLOOR)
            flat = im.transform((w, int(tall)), Image.AFFINE, (1, 0, 0, drop / w, 1, 0), Image.BICUBIC)
            self.tilt(flat, a, b, c)
        spans = [(0, T, good), (T, 2 * T, broken if self.worn else good), (2 * T, 3 * T, good), (4 * T, 6 * T, good)]
        for x0, x1, im in spans:
            if x1 - x0 == T:
                im = im.crop((0, 0, im.width // 2, im.height)) if im is good else im
                if im.width < good.width:          # half the drawing for a one-tile gap
                    w, h = im.size
                    drop = 0.475 * w
                    im = im.crop((0, 0, w, int(h - drop)))
            section(im, x0, x1)
        for x in (1.5, 3 * T, 4 * T, X1 - 1.5):
            tall = (AWNING - FLOOR) * BIG
            im = post.resize((round(4.2 * BIG), round(tall + 8)), Image.LANCZOS)
            px, py = pt(x, front, FLOOR)
            self.out.alpha_composite(im, (round(px - im.width / 2), round(py - im.height + 6)))

    def awning(self):
        lo, hi = (Y1 + PORCH + 4, AWNING), (Y1, AWNING + 6)
        self.shape([pt(X1 + 4, lo[0], lo[1]), pt(X1 + 4, hi[0], hi[1]), pt(X1 + 4, hi[0], hi[1] - 3),
                    pt(X1 + 4, lo[0], lo[1] - 2)], (122, 90, 60, 255))
        self.slope(-4, X1 + 4, *lo, *hi, rows=0.38, across=4)
        self.shape([pt(-4, *lo), pt(X1 + 4, *lo), pt(X1 + 4, lo[0], lo[1] - 2.5), pt(-4, lo[0], lo[1] - 2.5)],
                   (158, 120, 80, 255))

    def roof(self):
        mid, low = Y1 / 2, H - OVER * RISE / (Y1 / 2)
        self.slope(-OVER, X1 + OVER, -OVER, low, mid, H + RISE, 0.8)         # the far side
        chimney = self.solid(1, 1)
        chimney = chimney.crop((0, 0, chimney.width, int(chimney.height * 0.62)))
        self.stand(chimney.crop(chimney.getbbox()), 1.5 * T, mid + 4, H + RISE - 6, 20)
        # the edge of the roof over the gable end
        e = X1 + OVER
        for ya, sign in ((-OVER, 0.8), (Y1 + OVER, 1)):
            wood = tuple(int(v * sign) for v in (158, 120, 80)) + (255,)
            self.shape([pt(e, ya, low), pt(e, mid, H + RISE), pt(e, mid, H + RISE - 4), pt(e, ya, low - 4)], wood)
        self.slope(-OVER, e, Y1 + OVER, low, mid, H + RISE, 1.04, patch=1 if self.worn else None)
        self.shape([pt(-OVER, Y1 + OVER, low), pt(e, Y1 + OVER, low), pt(e, Y1 + OVER, low - 3),
                    pt(-OVER, Y1 + OVER, low - 3)], (158, 120, 80, 255))
        self.line(pt(-OVER, mid, H + RISE), pt(e, mid, H + RISE), 8)
        self.line(pt(-OVER, Y1 + OVER, low), pt(-OVER, mid, H + RISE), 5)


def main():
    folder = sys.argv[1]
    for worn, name in ((True, "farmhouse"), (False, "farmhouse_mended")):
        house = House(folder, worn).build()
        house.save(os.path.join(gp.pp.OUTPUT_DIR, name + ".png"), optimize=True)
        print(name, house.size)
    # the awning on its own, drawn over Thea while she's on the porch
    top = House(folder, True)
    top.awning()
    top.out.resize((BOX[2] * FINAL, BOX[3] * FINAL), Image.LANCZOS).save(
        os.path.join(gp.pp.OUTPUT_DIR, "farmhouse_rail.png"), optimize=True)


if __name__ == "__main__":
    main()
