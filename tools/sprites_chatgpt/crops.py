#!/usr/bin/env python3
"""Draw Thea's original market-crop sprites using the fixed game palette.

Run from the repository root:
    python3 tools/sprites_chatgpt/crops.py

Writes:
    assets/sprites/crops.png       5 columns x 13 rows, 24x24 frames
    assets/sprites/crops_tall.png  4 corn stages, 24x48 frames
    assets/sprites/crops_vine.png  one 24x24 squash runner tile

All drawing is pixel-by-pixel. Requires Pillow.
"""
import os
import re
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "sprites")
FRAME = 24

CROP_ORDER = [
    "carrot", "bok_choy", "cauliflower", "gai_lan", "tomato",
    "green_bean", "snow_pea", "pepper", "onion", "green_onion",
    "cilantro", "corn", "squash",
]
STAGES = {
    "carrot": 3, "bok_choy": 3, "cauliflower": 4, "gai_lan": 3,
    "tomato": 4, "green_bean": 3, "snow_pea": 3, "pepper": 4,
    "onion": 3, "green_onion": 3, "cilantro": 3, "corn": 4, "squash": 4,
}
BOLTS = {"bok_choy", "cauliflower", "gai_lan", "cilantro"}


def load_palette():
    path = os.path.join(ROOT, "data", "palette.lua")
    source = open(path, encoding="utf-8").read()
    colours = {
        name: tuple(int(code[i:i + 2], 16) for i in (0, 2, 4))
        for name, code in re.findall(r'^\s*(\w+)\s*=\s*"([0-9a-fA-F]{6})"', source, re.M)
    }
    return colours


PAL = load_palette()


class Spr:
    def __init__(self, w=24, h=24):
        self.w, self.h = w, h
        self.px = [[None for _ in range(w)] for _ in range(h)]

    def p(self, x, y, colour):
        x, y = int(x), int(y)
        if 0 <= x < self.w and 0 <= y < self.h:
            assert colour is None or colour in PAL, colour
            self.px[y][x] = colour

    def rect(self, x0, y0, x1, y1, colour):
        for y in range(int(y0), int(y1) + 1):
            for x in range(int(x0), int(x1) + 1):
                self.p(x, y, colour)

    def ellipse(self, cx, cy, rx, ry, colour):
        for y in range(self.h):
            for x in range(self.w):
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

    def outline(self, colour="ink"):
        edge = []
        for y in range(self.h - 1):
            for x in range(self.w):
                if self.px[y][x] is None and any(
                    self.get(x + dx, y + dy) is not None
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
                ):
                    edge.append((x, y))
        for x, y in edge:
            self.p(x, y, colour)

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px[y][x]
        return None

    def image(self):
        im = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        for y, row in enumerate(self.px):
            for x, name in enumerate(row):
                if name:
                    im.putpixel((x, y), PAL[name] + (255,))
        return im


def sheet(frames, cols):
    fw, fh = frames[0].w, frames[0].h
    im = Image.new("RGBA", (fw * cols, fh * ((len(frames) + cols - 1) // cols)), (0, 0, 0, 0))
    for i, frame in enumerate(frames):
        im.alpha_composite(frame.image(), ((i % cols) * fw, (i // cols) * fh))
    return im


def mound(s, half=3):
    s.ellipse(12, 21, half + 1, 1.0, "soil_light")
    s.p(12, 20, "soil")


def sprout(s):
    mound(s, 2)
    s.p(11, 19, "leaf")
    s.p(12, 18, "sprout")
    s.p(13, 19, "leaf_dark")
    s.p(10, 18, "sprout")


def leaf(s, x, y, rx, ry, highlight=True):
    s.ellipse(x, y, rx, ry, "leaf")
    s.p(x - max(1, int(rx / 2)), y - max(1, int(ry / 2)), "sprout")
    s.p(x + max(1, int(rx / 2)), y + max(1, int(ry / 2)), "leaf_dark")
    if highlight:
        s.p(x - 1, y - 1, "grass_light")


def carrot(s, stage):
    if stage == 1:
        sprout(s)
    elif stage == 2:
        mound(s, 3)
        for x, top in ((9, 12), (11, 9), (13, 10), (15, 13)):
            s.line(x, 20, x, top, "leaf")
            s.p(x, top, "sprout")
        s.p(10, 14, "leaf_dark")
    else:
        mound(s, 4)
        for x, top in ((7, 9), (9, 6), (11, 4), (13, 5), (15, 7), (17, 10)):
            s.line(x, 19, x, top, "leaf")
            s.p(x, top, "sprout")
            s.p(x - 1, top + 1, "leaf_dark")
        s.rect(9, 17, 14, 20, "carrot")
        s.rect(12, 17, 14, 19, "carrot_dark")
        s.p(10, 17, "pumpkin")


def greens(s, kind, stage, last):
    mound(s, 4)
    scale = stage / last
    if kind == "bok_choy":
        for x in (8, 10, 12, 14, 16):
            h = int(2 + 5 * scale)
            s.rect(x, 21 - h, x + 1, 20, "cream")
            s.p(x, 20 - h, "sand_light")
        for x, y, rx, ry in ((8, 13, 4, 4), (12, 10, 4, 5), (16, 13, 4, 4), (11, 15, 5, 4)):
            leaf(s, x, y + (1 if stage == 1 else 0), rx, ry)
    elif kind == "cauliflower":
        for x, y, rx, ry in ((7, 15, 5, 5), (11, 12, 5, 6), (16, 15, 5, 5), (9, 18, 4, 3), (15, 18, 4, 3)):
            leaf(s, x, y, rx, ry)
        if stage == last:
            s.ellipse(12, 13, 4, 3.5, "cream")
            s.p(10, 12, "sand_light")
            s.p(13, 14, "sand_light")
    elif kind == "gai_lan":
        for x, top in ((8, 9), (11, 6), (14, 8), (17, 11)):
            s.line(x, 20, x, top + 5, "leaf_dark")
            leaf(s, x - 2, top + 3, 3, 2)
            leaf(s, x + 2, top + 1, 3, 2)
        if stage == last:
            s.line(12, 14, 12, 5, "leaf_dark")
            for x, y in ((10, 4), (12, 3), (14, 4)):
                s.p(x, y, "cream")
                s.p(x, y + 1, "wheat_light")


def flowering(s, kind):
    mound(s, 4)
    if kind == "bok_choy":
        greens(s, kind, 3, 3)
        s.line(12, 16, 12, 4, "leaf_dark")
        for x, y in ((10, 4), (12, 2), (14, 4), (11, 6), (13, 6)):
            s.p(x, y, "wheat_light")
    elif kind == "cauliflower":
        greens(s, kind, 4, 4)
        s.line(12, 11, 12, 3, "leaf_dark")
        for x, y in ((10, 3), (12, 2), (14, 3), (11, 5), (13, 5)):
            s.p(x, y, "wheat")
    elif kind == "gai_lan":
        greens(s, kind, 3, 3)
        s.line(12, 13, 12, 3, "leaf_dark")
        for x, y in ((10, 3), (12, 2), (14, 3), (11, 5), (13, 5)):
            s.p(x, y, "cream")
    elif kind == "cilantro":
        s.line(12, 20, 12, 7, "leaf_dark")
        for x, y in ((8, 8), (12, 5), (16, 8), (10, 11), (14, 11)):
            s.line(12, 9, x, y, "leaf")
            for dx, dy in ((0, 0), (1, 0), (0, 1)):
                s.p(x + dx, y + dy, "cream")
    s.outline()


def tomato_or_pea(s, kind, stage, last):
    mound(s, 3)
    # A simple stake and cross-ties, visible behind the climbing plant.
    s.line(17, 4, 17, 21, "fence")
    s.p(17, 4, "fence_light")
    for y in (9, 15):
        s.rect(15, y, 19, y, "fence_dark")
    height = 5 + int(10 * stage / last)
    for i in range(height):
        y = 20 - i
        x = 11 + (i % 3) - 1
        s.p(x, y, "leaf")
        if i % 2 == 0:
            s.p(x - 1, y - 1, "sprout")
        if i % 3 == 1:
            s.p(x + 1, y, "leaf_dark")
    for y in (12, 17):
        leaf(s, 10, y, 2, 2, False)
    if stage == last:
        if kind == "tomato":
            for x, y in ((8, 13), (12, 16), (14, 10), (10, 18)):
                s.ellipse(x, y, 2, 2, "apple")
                s.p(x - 1, y - 1, "maple")
                s.p(x, y + 2, "leaf_dark")
        else:
            for x, y in ((8, 13), (11, 17), (13, 10), (14, 15)):
                s.rect(x, y, x + 1, y + 3, "grass_light")
                s.p(x, y, "sprout")


def bush(s, kind, stage, last):
    mound(s, 4)
    size = 3 + int(4 * stage / last)
    for x, y, rx, ry in ((9, 17, size, size - 1), (14, 15, size, size), (12, 19, size, 2)):
        leaf(s, x, y, rx, ry)
    if stage == last and kind == "green_bean":
        for x, y in ((8, 16), (12, 17), (16, 15)):
            s.line(x, y, x + 1, 21, "grass_light")
            s.p(x + 1, 21, "sprout")
    if stage == last and kind == "pepper":
        for x, y, c in ((9, 17, "apple"), (14, 15, "maple"), (12, 19, "apple")):
            s.rect(x, y, x + 2, y + 3, c)
            s.p(x + 1, y - 1, "leaf_dark")


def alliums(s, kind, stage, last):
    mound(s, 3)
    h = 4 + int(10 * stage / last)
    stalks = (9, 12, 15) if kind != "green_onion" else (8, 10, 12, 14, 16)
    for i, x in enumerate(stalks):
        s.line(x, 20, x + (i % 2), 20 - h, "lake_light" if kind == "onion" else "leaf")
        s.p(x + (i % 2), 20 - h, "sprout")
    if kind == "cilantro":
        for x in (8, 11, 14, 16):
            leaf(s, x, 15 - (x % 3), 2, 2, False)
    if stage == last and kind == "onion":
        s.ellipse(12, 19, 3, 2.5, "sand_light")
        s.p(13, 19, "wheat")
    if stage == last and kind == "green_onion":
        s.rect(9, 19, 15, 20, "cream")


def corn_short(s, stage):
    # A compact base view for the standard 24x24 crop grid; the full plant is
    # drawn in crops_tall.png for the two-tile-high world representation.
    mound(s, 2)
    h = 4 + stage * 2
    s.line(12, 21, 12, 21 - h, "grass")
    for y in range(21 - h + 2, 21, 3):
        s.p(10, y, "leaf")
        s.p(11, y - 1, "leaf")
        s.p(13, y, "leaf_dark")
        s.p(14, y - 1, "leaf_dark")
    if stage == 4:
        s.rect(13, 13, 14, 17, "wheat")
        s.p(14, 12, "wheat_dark")


def squash(s, stage, last, fruit=True):
    # Two broad leaves and a runner. The vine-only tile uses the same language
    # without the fruit.
    s.line(12, 21, 20, 18, "leaf_dark")
    for x, y, rx, ry in ((8, 17, 5, 3), (14, 17, 5, 3), (18, 16, 3, 2)):
        leaf(s, x, y, rx, ry)
    if fruit and stage == last:
        s.ellipse(13, 19, 3.5, 2.5, "pumpkin")
        s.p(12, 18, "wheat_light")
        s.p(14, 16, "leaf_dark")
    mound(s, 3)


def crop_frame(kind, stage, last):
    s = Spr()
    if stage == 1 and kind != "carrot":
        sprout(s)
    elif kind == "carrot":
        carrot(s, stage)
    elif kind in ("bok_choy", "cauliflower", "gai_lan"):
        greens(s, kind, stage, last)
    elif kind in ("tomato", "snow_pea"):
        tomato_or_pea(s, kind, stage, last)
    elif kind in ("green_bean", "pepper"):
        bush(s, kind, stage, last)
    elif kind in ("onion", "green_onion", "cilantro"):
        alliums(s, kind, stage, last)
    elif kind == "corn":
        corn_short(s, stage)
    elif kind == "squash":
        squash(s, stage, last)
    s.outline()
    return s


def corn_tall(stage):
    s = Spr(24, 48)
    base = 46
    s.ellipse(12, 46, 4, 0.8, "soil_light")
    height = (12, 21, 31, 39)[stage - 1]
    top = base - height
    s.line(12, base, 12, top, "grass_dark")
    s.line(13, base, 13, top + 2, "grass")
    for y in range(base - 5, top + 3, -5):
        side = ((base - y) // 5) % 2
        if side == 0:
            s.line(12, y, 5, y - 5, "leaf")
            s.line(12, y + 1, 7, y - 4, "leaf_dark")
        else:
            s.line(13, y, 19, y - 5, "leaf")
            s.line(13, y + 1, 17, y - 4, "leaf_dark")
    if stage == 4:
        s.line(12, top + 2, 8, top - 3, "wheat")
        s.line(12, top + 2, 16, top - 3, "wheat")
        for x in (7, 9, 11, 13, 15, 17):
            s.p(x, top - 4 + (x % 2), "wheat_light")
        s.rect(14, 26, 16, 33, "wheat")
        s.p(16, 27, "wheat_dark")
    s.outline()
    return s


def squash_vine():
    s = Spr()
    squash(s, 3, 4, fruit=False)
    s.outline()
    return s


def main():
    os.makedirs(OUT, exist_ok=True)
    frames = []
    for kind in CROP_ORDER:
        last = STAGES[kind]
        for col in range(1, 5):
            stage = min(col, last)
            frames.append(crop_frame(kind, stage, last))
        frames.append(flower_frame(kind) if kind in BOLTS else Spr())
    sheet(frames, 5).save(os.path.join(OUT, "crops.png"))
    sheet([corn_tall(stage) for stage in range(1, 5)], 4).save(os.path.join(OUT, "crops_tall.png"))
    squash_vine().image().save(os.path.join(OUT, "crops_vine.png"))
    print("Wrote crops.png, crops_tall.png and crops_vine.png")


def flower_frame(kind):
    s = Spr()
    flowering(s, kind)
    return s


if __name__ == "__main__":
    main()
