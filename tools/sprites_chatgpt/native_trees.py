#!/usr/bin/env python3
"""Generate 20 native Ontario tree species in four seasonal states.

Run from the repository root:
    python3 tools/sprites_chatgpt/native_trees.py

Writes assets/sprites/native_trees.png: 4 columns x 20 rows of 48x72 frames.
Requires Pillow. Every visible pixel uses data/palette.lua.
"""
import os
import re
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "sprites", "native_trees.png")
SEASONS = ("spring", "summer", "autumn", "winter")

# name, crown form, width, height, leaf colour, autumn colour, bark, deciduous
# The 48x72 frame stays fixed; individual silhouettes vary substantially in size.
TREES = (
    ("sugar_maple", "round", 39, 63, "leaf", "maple", "bark", True),
    ("red_maple", "round", 36, 59, "grass_light", "maple", "bark", True),
    ("silver_maple", "open", 43, 62, "grass", "wheat", "driftwood", True),
    ("red_oak", "broad", 43, 61, "leaf_dark", "maple", "bark", True),
    ("white_oak", "broad", 42, 57, "grass", "wheat_dark", "driftwood", True),
    ("bur_oak", "spreading", 46, 58, "leaf_dark", "wheat", "bark", True),
    ("basswood", "round", 38, 58, "leaf", "wheat", "bark", True),
    ("american_beech", "dome", 42, 60, "grass_light", "wheat", "driftwood", True),
    ("paper_birch", "column", 30, 62, "grass_light", "wheat", "cream", True),
    ("yellow_birch", "oval", 34, 60, "leaf", "wheat", "wheat_dark", True),
    ("trembling_aspen", "column", 31, 58, "grass_light", "wheat_light", "cream", True),
    ("eastern_cottonwood", "open", 44, 67, "leaf", "wheat", "driftwood", True),
    ("black_cherry", "oval", 34, 60, "leaf_dark", "maple", "bark", True),
    ("shagbark_hickory", "irregular", 38, 64, "grass", "wheat", "bark", True),
    ("black_walnut", "round", 40, 61, "leaf_dark", "wheat_dark", "bark", True),
    ("white_ash", "oval", 35, 63, "leaf", "wheat", "driftwood", True),
    ("eastern_white_pine", "pine", 39, 68, "leaf_dark", "leaf_dark", "bark", False),
    ("eastern_hemlock", "drooping", 42, 66, "grass_dark", "grass_dark", "bark", False),
    ("eastern_white_cedar", "cedar", 31, 61, "leaf", "leaf_dark", "bark", False),
    ("tamarack", "pine", 35, 64, "leaf", "wheat", "bark", True),
)


def load_palette():
    source = open(os.path.join(ROOT, "data", "palette.lua"), encoding="utf-8").read()
    return {
        name: tuple(int(code[i:i + 2], 16) for i in (0, 2, 4))
        for name, code in re.findall(r'^\s*(\w+)\s*=\s*"([0-9a-fA-F]{6})"', source, re.M)
    }


PAL = load_palette()


class Frame:
    def __init__(self):
        self.pixels = [[None for _ in range(48)] for _ in range(72)]

    def p(self, x, y, colour):
        x, y = int(x), int(y)
        if 0 <= x < 48 and 0 <= y < 72:
            assert colour is None or colour in PAL, colour
            self.pixels[y][x] = colour

    def ellipse(self, cx, cy, rx, ry, colour):
        if rx <= 0 or ry <= 0:
            return
        for y in range(72):
            for x in range(48):
                if ((x + .5 - cx) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2 <= 1:
                    self.p(x, y, colour)

    def line(self, x0, y0, x1, y1, colour):
        x0, y0, x1, y1 = round(x0), round(y0), round(x1), round(y1)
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

    def polygon(self, points, colour):
        # Integer scanline fill; points are small, convex-ish crown polygons.
        min_y = max(0, int(min(y for _, y in points)))
        max_y = min(71, int(max(y for _, y in points)))
        for y in range(min_y, max_y + 1):
            xs = []
            for i, (x1, y1) in enumerate(points):
                x2, y2 = points[(i + 1) % len(points)]
                if y1 == y2:
                    continue
                if min(y1, y2) <= y < max(y1, y2):
                    xs.append(round(x1 + (y - y1) * (x2 - x1) / (y2 - y1)))
            if len(xs) >= 2:
                for x in range(min(xs), max(xs) + 1):
                    self.p(x, y, colour)

    def outline(self):
        edge = []
        for y in range(72):
            for x in range(48):
                if self.pixels[y][x] is None and any(
                    self.get(x + dx, y + dy) is not None
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
                ):
                    edge.append((x, y))
        for x, y in edge:
            self.p(x, y, "ink")

    def get(self, x, y):
        if 0 <= x < 48 and 0 <= y < 72:
            return self.pixels[y][x]
        return None

    def image(self):
        im = Image.new("RGBA", (48, 72), (0, 0, 0, 0))
        for y, row in enumerate(self.pixels):
            for x, name in enumerate(row):
                if name:
                    im.putpixel((x, y), PAL[name] + (255,))
        return im


def crown_points(form, cx, top, width, height):
    half = width / 2
    bottom = top + height
    if form == "column":
        return [(cx - half * .48, top + 5), (cx - half * .75, top + height * .35),
                (cx - half, bottom - 5), (cx - half * .68, bottom),
                (cx + half * .68, bottom), (cx + half, bottom - 5),
                (cx + half * .75, top + height * .35), (cx + half * .48, top + 5)]
    if form == "pine":
        return [(cx, top), (cx - half * .45, top + height * .22),
                (cx - half * .72, top + height * .34), (cx - half * .34, top + height * .37),
                (cx - half, top + height * .62), (cx - half * .48, top + height * .62),
                (cx - half * .85, bottom), (cx + half * .85, bottom),
                (cx + half * .48, top + height * .62), (cx + half, top + height * .62),
                (cx + half * .34, top + height * .37), (cx + half * .72, top + height * .34),
                (cx + half * .45, top + height * .22)]
    if form == "cedar":
        return [(cx, top), (cx - half * .45, top + height * .22),
                (cx - half * .52, top + height * .4), (cx - half, top + height * .62),
                (cx - half * .62, bottom), (cx + half * .62, bottom),
                (cx + half, top + height * .62), (cx + half * .52, top + height * .4),
                (cx + half * .45, top + height * .22)]
    if form == "drooping":
        return [(cx, top), (cx - half * .55, top + height * .2),
                (cx - half * .72, top + height * .48), (cx - half, bottom - 2),
                (cx - half * .52, bottom - 7), (cx, bottom),
                (cx + half * .52, bottom - 7), (cx + half, bottom - 2),
                (cx + half * .72, top + height * .48), (cx + half * .55, top + height * .2)]
    if form == "spreading":
        return [(cx - half * .5, top + 3), (cx - half, top + height * .22),
                (cx - half * .82, top + height * .48), (cx - half, bottom - 5),
                (cx - half * .4, bottom), (cx + half * .45, bottom - 1),
                (cx + half, bottom - 6), (cx + half * .78, top + height * .48),
                (cx + half, top + height * .2), (cx + half * .42, top + 2)]
    if form == "dome":
        return [(cx, top), (cx - half * .55, top + 3), (cx - half, top + height * .35),
                (cx - half * .85, bottom - 3), (cx - half * .45, bottom),
                (cx + half * .45, bottom), (cx + half * .85, bottom - 3),
                (cx + half, top + height * .35), (cx + half * .55, top + 3)]
    if form == "broad":
        return [(cx - half * .48, top), (cx - half, top + height * .24),
                (cx - half * .9, top + height * .6), (cx - half * .62, bottom),
                (cx + half * .62, bottom), (cx + half * .9, top + height * .6),
                (cx + half, top + height * .24), (cx + half * .48, top)]
    if form == "open":
        return [(cx, top), (cx - half * .6, top + height * .16),
                (cx - half, top + height * .45), (cx - half * .8, bottom - 2),
                (cx - half * .3, bottom), (cx + half * .3, bottom),
                (cx + half * .8, bottom - 2), (cx + half, top + height * .45),
                (cx + half * .6, top + height * .16)]
    if form == "irregular":
        return [(cx - half * .2, top), (cx - half * .65, top + 3),
                (cx - half, top + height * .3), (cx - half * .7, top + height * .52),
                (cx - half * .9, bottom - 5), (cx - half * .2, bottom),
                (cx + half * .55, bottom - 2), (cx + half, top + height * .58),
                (cx + half * .72, top + height * .28), (cx + half * .3, top + 4)]
    # round and oval: slightly different crown proportions
    ry = height * (0.47 if form == "round" else 0.5)
    return None


def draw_crown(frame, form, cx, top, width, height, colour, highlight):
    if form in ("round", "oval"):
        ry = height * (0.48 if form == "round" else 0.5)
        rx = width * (0.5 if form == "round" else 0.43)
        frame.ellipse(cx, top + ry, rx, ry, colour)
        frame.ellipse(cx - rx * .22, top + ry * .35, rx * .48, ry * .28, highlight)
        frame.ellipse(cx + rx * .52, top + ry * 1.2, rx * .36, ry * .4, colour)
    else:
        pts = crown_points(form, cx, top, width, height)
        frame.polygon(pts, colour)
        # A restrained upper-left highlight, kept inside the canopy.
        frame.polygon([(cx - width * .28, top + height * .18),
                       (cx - width * .08, top + height * .07),
                       (cx + width * .02, top + height * .36),
                       (cx - width * .28, top + height * .48)], highlight)


def branch_skeleton(frame, cx, top, width, height, bark):
    base = 69
    frame.line(cx, base, cx, top + height * .35, bark)
    branches = [
        (cx, top + height * .52, cx - width * .36, top + height * .22),
        (cx, top + height * .57, cx + width * .37, top + height * .28),
        (cx, top + height * .42, cx - width * .2, top + height * .06),
        (cx, top + height * .43, cx + width * .18, top + height * .08),
        (cx, top + height * .72, cx - width * .43, top + height * .48),
        (cx, top + height * .74, cx + width * .43, top + height * .49),
    ]
    for x1, y1, x2, y2 in branches:
        frame.line(round(x1), round(y1), round(x2), round(y2), bark)


def draw_tree(defn, season):
    name, form, width, total_h, leaf_colour, autumn_colour, bark, deciduous = defn
    frame = Frame()
    cx = 24
    crown_h = total_h * (0.69 if form in ("pine", "cedar", "drooping") else 0.64)
    top = 70 - total_h
    crown_bottom = top + crown_h
    trunk_top = top + crown_h * (0.56 if form not in ("pine", "cedar", "drooping") else 0.78)
    trunk_width = 3 if width < 38 else 4

    # Trunk and visible scaffold branches.
    frame.polygon([(cx - trunk_width, 70), (cx - trunk_width + 1, trunk_top),
                   (cx + trunk_width - 1, trunk_top), (cx + trunk_width, 70)], bark)
    frame.line(cx, 69, cx, round(trunk_top), "soil_light" if bark != "cream" else "limestone")

    evergreen = not deciduous
    bare = deciduous and season == "winter"
    if bare:
        branch_skeleton(frame, cx, top, width, crown_h, bark)
        # Fine branch tips make the silhouette legible without filling the crown.
        frame.line(cx - 2, round(top + crown_h * .3), round(cx - width * .38), round(top + 2), bark)
        frame.line(cx + 2, round(top + crown_h * .34), round(cx + width * .38), round(top + 4), bark)
    else:
        if evergreen and season != "winter":
            colour = leaf_colour
        elif evergreen:
            colour = leaf_colour
        elif season == "spring":
            colour = "sprout"
        elif season == "autumn":
            colour = autumn_colour
        else:
            colour = leaf_colour

        # Tamarack is the one conifer that loses its needles in autumn/winter.
        if name == "tamarack" and season in ("autumn", "winter"):
            bare = True
            branch_skeleton(frame, cx, top, width, crown_h, bark)
            if season == "autumn":
                for side in (-1, 1):
                    for i in range(5):
                        x = cx + side * (4 + i * 3)
                        y = round(top + crown_h * (.28 + (i % 3) * .12))
                        frame.p(x, y, "wheat")
        else:
            draw_crown(frame, form, cx, top, width, crown_h, colour,
                       "grass_light" if season in ("spring", "summer") else
                       ("wheat_light" if season == "autumn" else "leaf"))
            # Small foliage clusters give broadleaf crowns a natural, varied edge.
            if form not in ("pine", "cedar", "drooping"):
                for dx, dy in ((-width * .28, .35), (width * .28, .45), (-width * .12, .76)):
                    x = round(cx + dx)
                    y = round(top + crown_h * dy)
                    frame.ellipse(x, y, max(2, width * .08), max(2, crown_h * .07),
                                  "leaf_light" if "leaf_light" in PAL else "sprout")
            if name == "black_cherry" and season == "spring":
                for dx, dy in ((-7, 18), (4, 15), (9, 25), (-10, 30)):
                    frame.p(dx + cx, top + dy, "cream")
                    frame.p(dx + cx + 1, top + dy, "sand_light")

    # Species-specific bark texture; white birch/aspen show pale trunks.
    if bark == "cream":
        frame.line(cx - 1, round(trunk_top + 8), cx - 2, 67, "bark")
        frame.line(cx + 1, round(trunk_top + 18), cx + 1, 65, "driftwood")
    elif bark == "wheat_dark":
        for y in range(round(trunk_top + 8), 66, 8):
            frame.p(cx - 1, y, "wheat")
    frame.outline()
    return frame


def main():
    image = Image.new("RGBA", (48 * 4, 72 * len(TREES)), (0, 0, 0, 0))
    for row, tree in enumerate(TREES):
        for col, season in enumerate(SEASONS):
            image.alpha_composite(draw_tree(tree, season).image(), (col * 48, row * 72))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    image.save(OUT)
    print(f"Wrote assets/sprites/native_trees.png ({48 * 4}x{72 * len(TREES)}, 80 frames)")


if __name__ == "__main__":
    main()
