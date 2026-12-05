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


def crown_clumps(form, cx, top, width, height):
    """Return 5–9 overlapping crown blobs as normalised (x, y, rx, ry) values.

    The layouts deliberately vary the outline, not just the species colour.
    Each blob is an ellipse; together they make a leafy, irregular silhouette.
    """
    layouts = {
        "round": ((.50,.22,.23,.25),(.25,.38,.25,.28),(.75,.38,.25,.28),
                  (.18,.64,.20,.23),(.48,.62,.28,.29),(.82,.64,.18,.22),(.50,.84,.22,.16)),
        "oval": ((.50,.18,.22,.24),(.29,.37,.22,.28),(.70,.36,.22,.27),
                 (.35,.65,.22,.27),(.66,.65,.22,.27),(.50,.83,.20,.17)),
        "broad": ((.25,.28,.24,.25),(.50,.20,.25,.24),(.76,.29,.24,.25),
                  (.15,.56,.20,.25),(.40,.58,.25,.27),(.68,.58,.25,.27),(.88,.56,.15,.22)),
        "spreading": ((.18,.34,.22,.22),(.40,.25,.25,.23),(.67,.24,.25,.23),
                      (.86,.38,.17,.20),(.28,.62,.23,.24),(.57,.61,.28,.25),(.82,.66,.17,.20)),
        "dome": ((.50,.18,.23,.24),(.24,.38,.25,.26),(.76,.38,.25,.26),
                 (.18,.64,.19,.22),(.50,.63,.29,.29),(.82,.65,.18,.22)),
        "column": ((.50,.16,.20,.22),(.31,.34,.20,.22),(.68,.36,.20,.23),
                   (.42,.57,.23,.24),(.63,.70,.20,.21),(.40,.84,.18,.15)),
        "open": ((.50,.18,.20,.21),(.23,.37,.20,.23),(.77,.36,.20,.23),
                 (.35,.60,.22,.22),(.66,.62,.22,.22),(.50,.82,.18,.16)),
        "irregular": ((.39,.18,.21,.23),(.69,.26,.22,.24),(.20,.43,.20,.23),
                      (.50,.48,.27,.28),(.81,.55,.18,.21),(.30,.75,.21,.20),(.64,.80,.22,.17)),
    }
    blobs = layouts.get(form, layouts["round"])
    return [(cx + (x - .5) * width, top + y * height,
             max(2.5, rx * width), max(2.0, ry * height)) for x,y,rx,ry in blobs]


def draw_crown(frame, form, cx, top, width, height, colour, highlight):
    """Layer individual leafy clumps with shade, mid-tone and upper-left light."""
    blobs = crown_clumps(form, cx, top, width, height)
    dark = "leaf_dark" if colour not in ("maple", "pumpkin", "wheat", "wheat_dark") else "barn_dark"
    # Pine/hemlock/cedar use their own tiered silhouettes, not broadleaf blobs.
    if form in ("pine", "drooping", "cedar"):
        tiers = 5 if form == "pine" else (6 if form == "drooping" else 4)
        for i in range(tiers):
            y = top + height * (i + .55) / tiers
            half = width * (.16 + .34 * (i + 1) / tiers)
            sag = (i % 2) if form == "drooping" else 0
            frame.ellipse(cx, y, half * .82, max(2, height / (tiers * 1.55)), dark)
            frame.ellipse(cx - 1, y - 1, half * .78, max(2, height / (tiers * 1.7)), colour)
            # Ragged, slightly lifted left shelves; hemlock tips droop.
            frame.line(cx - half, round(y), cx - half * .52, round(y + sag + 1), highlight)
            frame.line(cx + half * .78, round(y + sag), cx + half * .45, round(y + 1), dark)
        if form == "drooping":
            for side in (-1, 1):
                for i in range(3):
                    x = cx + side * (width * (.30 + .09 * i))
                    frame.line(round(x), round(top + height * .48), round(x + side * 1.5),
                               round(top + height * (.72 + .07 * i)), dark)
        return

    # Draw dark lower/right lobes first, then the main overlapping leaf clumps.
    for bx, by, rx, ry in blobs:
        frame.ellipse(bx + 1.2, by + 2.0, rx, ry * .96, dark)
    for bx, by, rx, ry in blobs:
        frame.ellipse(bx, by, rx, ry, colour)
    # Light comes from the upper-left. Each clump gets a small highlight dab.
    for bx, by, rx, ry in blobs:
        frame.ellipse(bx - rx * .30, by - ry * .28, max(1.5, rx * .25),
                      max(1.5, ry * .19), highlight)
    # Irregular 2x2 leaf glints, not evenly spaced polka dots.
    for i, (bx, by, rx, ry) in enumerate(blobs):
        for ox, oy in ((-.42,-.18),(-.12,-.42),(.18,-.24)):
            x, y = round(bx + ox * rx), round(by + oy * ry)
            if (i + x + y) % 3:
                frame.p(x, y, highlight)
                frame.p(x + 1, y, highlight)
                frame.p(x, y + 1, highlight)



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
    evergreen = not deciduous
    bare = deciduous and season == "winter"
    if name == "tamarack" and season in ("autumn", "winter"):
        bare = True

    # Branches sit behind the foliage, then a few scaffold limbs are picked
    # back out over it so the crown has visible structure rather than a solid cap.
    if bare:
        branch_skeleton(frame, cx, top, width, crown_h, bark)
        for side in (-1, 1):
            for i in range(5):
                x0 = cx + side * (4 + i * 2)
                y0 = round(top + crown_h * (.34 + (i % 3) * .10))
                frame.line(x0, y0, round(cx + side * width * (.34 + i * .025)),
                           round(top + i * 2), bark)
        if name == "tamarack" and season == "autumn":
            # A few gold needles remain while the larch turns.
            for side in (-1, 1):
                for i in range(6):
                    frame.p(cx + side * (5 + i * 2), round(top + crown_h * (.35 + (i % 3) * .12)), "wheat")
    else:
        if evergreen:
            colour = leaf_colour
        elif season == "spring":
            colour = "sprout"
        elif season == "autumn":
            colour = autumn_colour
        else:
            colour = leaf_colour
        highlight = ("wheat_light" if season == "autumn" else
                     ("grass_light" if season in ("spring", "summer") else "leaf"))
        draw_crown(frame, form, cx, top, width, crown_h, colour, highlight)

        # Branches peek through lower gaps and connect the crown to the trunk.
        branch_skeleton(frame, cx, top, width, crown_h, bark)
        # Small species-specific detail: blossoms on black cherry in spring.
        if name == "black_cherry" and season == "spring":
            for dx, dy in ((-7, 18), (4, 15), (9, 25), (-10, 30)):
                frame.p(cx + dx, top + dy, "cream")
                frame.p(cx + dx + 1, top + dy, "sand_light")

    # Trunk is drawn over the canopy base: two bark tones, a lit left edge,
    # tapering upward and a subtle root flare at ground contact.
    frame.polygon([(cx - trunk_width - 2, 70), (cx - trunk_width, round(trunk_top)),
                   (cx + trunk_width - 1, round(trunk_top)), (cx + trunk_width + 2, 70)], bark)
    light_bark = "cream" if bark == "cream" else ("limestone" if bark == "driftwood" else "fence")
    shade_bark = "driftwood" if bark == "cream" else "fence_dark"
    frame.line(cx - trunk_width + 1, 69, cx - trunk_width, round(trunk_top), light_bark)
    frame.line(cx + trunk_width, 69, cx + trunk_width - 1, round(trunk_top), shade_bark)
    frame.line(cx - trunk_width - 2, 69, cx + trunk_width + 2, 69, bark)
    # Bark marks and distinctive texture.
    if bark == "cream":
        for y in range(round(trunk_top + 8), 66, 6):
            frame.p(cx - 1 + (y % 2), y, "ink")
            frame.p(cx + (y % 3), y + 2, "driftwood")
    elif name == "shagbark_hickory":
        for y in range(round(trunk_top + 5), 65, 7):
            frame.line(cx - 2, y, cx - 3, y + 3, "fence")
            frame.line(cx + 1, y + 2, cx + 2, y + 5, "driftwood")
    elif name in ("yellow_birch", "paper_birch"):
        for y in range(round(trunk_top + 6), 66, 7):
            frame.p(cx - 1, y, "fence_dark")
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
