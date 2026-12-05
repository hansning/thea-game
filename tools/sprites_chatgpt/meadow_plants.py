#!/usr/bin/env python3
"""Draw seasonal native Ontario meadow plants for Thea.

Run from the repository root:
    python3 tools/sprites_chatgpt/meadow_plants.py

Writes assets/sprites/meadow_plants.png: six rows, four 24x24 seasonal frames.
Requires Pillow. Every visible pixel uses data/palette.lua.
"""
import os
import re
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "sprites", "meadow_plants.png")
PLANTS = ("milkweed", "black_eyed_susan", "wild_bergamot",
          "canada_goldenrod", "new_england_aster", "little_bluestem")
SEASONS = ("spring", "summer", "autumn", "winter")


def load_palette():
    source = open(os.path.join(ROOT, "data", "palette.lua"), encoding="utf-8").read()
    return {
        name: tuple(int(code[i:i + 2], 16) for i in (0, 2, 4))
        for name, code in re.findall(r'^\s*(\w+)\s*=\s*"([0-9a-fA-F]{6})"', source, re.M)
    }


PAL = load_palette()


class Spr:
    def __init__(self):
        self.w = self.h = 24
        self.px = [[None for _ in range(24)] for _ in range(24)]

    def p(self, x, y, colour):
        x, y = int(x), int(y)
        if 0 <= x < 24 and 0 <= y < 24:
            assert colour is None or colour in PAL, colour
            self.px[y][x] = colour

    def rect(self, x0, y0, x1, y1, colour):
        for y in range(int(y0), int(y1) + 1):
            for x in range(int(x0), int(x1) + 1):
                self.p(x, y, colour)

    def ellipse(self, cx, cy, rx, ry, colour):
        for y in range(24):
            for x in range(24):
                if rx and ry and ((x + .5 - cx) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2 <= 1:
                    self.p(x, y, colour)

    def line(self, x0, y0, x1, y1, colour):
        dx, dy = abs(x1 - x0), abs(y1 - y0)
        sx = 1 if x0 < x1 else -1
        sy = 1 if y0 < y1 else -1
        err = dx - dy
        while True:
            self.p(x0, y0, colour)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 > -dy:
                err -= dy
                x0 += sx
            if e2 < dx:
                err += dx
                y0 += sy

    def outline(self):
        edge = []
        for y in range(23):
            for x in range(24):
                if self.px[y][x] is None and any(
                    self.get(x + dx, y + dy) is not None
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
                ):
                    edge.append((x, y))
        for x, y in edge:
            self.p(x, y, "ink")

    def get(self, x, y):
        if 0 <= x < 24 and 0 <= y < 24:
            return self.px[y][x]
        return None

    def image(self):
        im = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
        for y, row in enumerate(self.px):
            for x, name in enumerate(row):
                if name:
                    im.putpixel((x, y), PAL[name] + (255,))
        return im


def leaf(s, x, y, direction=1, colour="leaf"):
    # Small pointed leaf, with a lighter upper edge.
    s.p(x, y, colour)
    s.p(x + direction, y - 1, "sprout")
    s.p(x + direction * 2, y - 1, "leaf_dark")


def stem(s, x, top, bottom=22, colour="leaf_dark"):
    s.line(x, bottom, x, top, colour)
    s.p(x - 1, bottom - 1, "leaf")


def flower(s, x, y, petal, centre="wheat"):
    # Compact five-petal flower; readable at native 24px scale.
    for dx, dy in ((0, -2), (-2, -1), (2, -1), (-1, 1), (1, 1)):
        s.p(x + dx, y + dy, petal)
    s.p(x, y, centre)
    s.p(x - 1, y - 1, "sand_light")


def dry_head(s, x, y, colour="wheat_dark"):
    s.p(x, y, colour)
    s.p(x - 1, y - 1, "wheat")
    s.p(x + 1, y - 1, "wheat")
    s.p(x, y - 2, "wheat_light")


def milkweed(season):
    s = Spr()
    if season == "spring":
        for x, y, d in ((7, 18, -1), (10, 16, 1), (14, 17, -1), (17, 19, 1)):
            leaf(s, x, y, d)
            leaf(s, x, y + 2, -d, "grass")
    else:
        stem(s, 12, 7 if season != "winter" else 5)
        for y, side in ((12, -1), (16, 1), (19, -1)):
            leaf(s, 12 + side * 2, y, side)
            leaf(s, 12 - side * 2, y + 1, -side, "grass")
        if season == "summer":
            for x, y in ((9, 6), (12, 4), (15, 6), (10, 8), (14, 8)):
                flower(s, x, y, "lavender", "grape")
        elif season == "autumn":
            for x, y in ((9, 7), (15, 10)):
                s.line(12, 12, x, y, "leaf_dark")
                s.ellipse(x, y, 1.5, 3, "wheat")
                s.p(x, y - 2, "wheat_light")
        else:
            for x, y in ((9, 7), (15, 10)):
                s.line(12, 15, x, y, "bark")
                s.ellipse(x, y, 1, 3, "wheat_dark")
                s.p(x, y - 3, "cream")
    return s


def black_eyed_susan(season):
    s = Spr()
    if season == "spring":
        for x, y, d in ((8, 18, -1), (11, 17, 1), (14, 18, -1), (17, 20, 1)):
            leaf(s, x, y, d, "grass")
            leaf(s, x + 1, y + 2, -d)
    else:
        tops = ((8, 8), (13, 5), (17, 9))
        for x, top in tops:
            stem(s, x, top)
            leaf(s, x, 15, -1)
            leaf(s, x, 18, 1, "grass")
            if season == "summer":
                flower(s, x, top, "wheat_light", "bark")
                s.p(x - 2, top, "wheat")
                s.p(x + 2, top, "wheat")
            elif season == "autumn":
                s.ellipse(x, top, 2, 2, "bark")
                s.p(x - 1, top - 1, "wheat_dark")
            else:
                dry_head(s, x, top, "bark")
    return s


def wild_bergamot(season):
    s = Spr()
    if season == "spring":
        for x, y, d in ((8, 18, -1), (11, 17, 1), (14, 18, -1), (17, 20, 1)):
            leaf(s, x, y, d)
            leaf(s, x, y + 2, -d, "grass")
    else:
        for x, top in ((9, 8), (13, 5), (17, 9)):
            stem(s, x, top)
            leaf(s, x, 15, -1)
            leaf(s, x, 18, 1)
            if season == "summer":
                s.ellipse(x, top, 3, 2, "grape")
                for dx, dy in ((-2, -1), (0, -2), (2, -1), (-1, 1), (1, 1)):
                    s.p(x + dx, top + dy, "lavender_light")
            elif season == "autumn":
                s.ellipse(x, top, 2, 2, "grape_dark")
                for dx in (-2, 2):
                    s.p(x + dx, top - 1, "wheat_dark")
            else:
                dry_head(s, x, top, "bark")
    return s


def canada_goldenrod(season):
    s = Spr()
    if season == "spring":
        for x, y, d in ((8, 19, -1), (11, 17, 1), (14, 18, -1), (17, 20, 1)):
            leaf(s, x, y, d, "grass")
            leaf(s, x, y + 2, -d)
    else:
        for x, top in ((9, 8), (12, 5), (15, 8)):
            stem(s, x, top)
            leaf(s, x, 15, -1)
            leaf(s, x, 18, 1)
            if season in ("summer", "autumn"):
                for dx, dy in ((-2, 0), (-1, -2), (0, -3), (1, -2), (2, 0), (0, 1)):
                    s.p(x + dx, top + dy, "wheat_light" if season == "autumn" else "wheat")
                    if dx % 2 == 0:
                        s.p(x + dx, top + dy + 1, "wheat_dark")
            else:
                for dx, dy in ((-2, 0), (-1, -2), (0, -3), (1, -2), (2, 0)):
                    dry_head(s, x + dx, top + dy, "wheat_dark")
    return s


def new_england_aster(season):
    s = Spr()
    if season == "spring":
        for x, y, d in ((8, 19, -1), (11, 17, 1), (14, 18, -1), (17, 20, 1)):
            leaf(s, x, y, d, "grass")
            leaf(s, x, y + 2, -d)
    else:
        for x, top in ((8, 9), (12, 5), (16, 8)):
            stem(s, x, top)
            leaf(s, x, 15, -1)
            leaf(s, x, 18, 1)
            if season == "summer":
                s.ellipse(x, top, 2, 2, "grape_dark")
                s.p(x, top - 1, "lavender")
            elif season == "autumn":
                flower(s, x, top, "lavender", "wheat")
                s.p(x - 2, top - 1, "lavender_light")
                s.p(x + 2, top - 1, "lavender_light")
            else:
                dry_head(s, x, top, "bark")
    return s


def little_bluestem(season):
    s = Spr()
    if season == "spring":
        for i, x in enumerate((7, 9, 11, 13, 15, 17)):
            s.line(12, 22, x, 15 - (i % 3), "grass")
            s.p(x, 15 - (i % 3), "sprout")
    else:
        for i, x in enumerate((6, 8, 10, 12, 14, 16, 18)):
            top = (5 + (i % 3) * 2) if season != "winter" else (4 + (i % 3) * 2)
            colour = "grass" if season == "summer" else ("maple" if season == "autumn" else "wheat_dark")
            s.line(12, 22, x, top, colour)
            s.line(12, 22, x + 1, top + 2, "grass_dark" if season != "winter" else "bark")
            if season == "summer":
                s.p(x, top - 1, "wheat_light")
            elif season == "autumn":
                s.p(x, top - 1, "maple")
                s.p(x + 1, top - 2, "wheat")
            else:
                dry_head(s, x, top - 1, "wheat_dark")
    return s


DRAW = {
    "milkweed": milkweed,
    "black_eyed_susan": black_eyed_susan,
    "wild_bergamot": wild_bergamot,
    "canada_goldenrod": canada_goldenrod,
    "new_england_aster": new_england_aster,
    "little_bluestem": little_bluestem,
}


def main():
    frames = []
    for plant in PLANTS:
        for season in SEASONS:
            frame = DRAW[plant](season)
            frame.outline()
            frames.append(frame)
    image = Image.new("RGBA", (24 * 4, 24 * len(PLANTS)), (0, 0, 0, 0))
    for i, frame in enumerate(frames):
        image.alpha_composite(frame.image(), ((i % 4) * 24, (i // 4) * 24))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    image.save(OUT)
    print("Wrote assets/sprites/meadow_plants.png (96x144, 24x24 frames)")


if __name__ == "__main__":
    main()
