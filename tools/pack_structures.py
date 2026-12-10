#!/usr/bin/env python3
"""Pack the painted farm structures (garden shed, fallen fence span, dock)
for the game.

The paintings (art_raw/guides_painted/<name>_v2.png, 768 px, ComfyUI) were
painted over our own shape guides (tools/make_guides.py), so we know exactly
where the world sits in each picture. For each one the script:
  - clears the cream background (flood fill from the corners);
  - finds where the world's corner (0, 0, 0) of its model lands in the picture;
  - trims it and shrinks it to the game's 2x art size (2 pixels per screen
    pixel at world scale);
  - writes assets/sprites/painted/structures/<name>.png, and data/structure_art.lua
    with each picture's anchor (where the world corner is, in its pixels).
The game draws a picture with its anchor on the structure's corner tile
(src/world_draw.lua drawStructure).

Run: python3 tools/pack_structures.py      (needs Python 3 and Pillow)
"""
import os
import sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import make_guides  # noqa: E402  (the same models the paintings started from)

SRC = os.path.join(ROOT, "art_raw", "guides_painted")
OUT = os.path.join(ROOT, "assets", "sprites", "painted", "structures")
DATA = os.path.join(ROOT, "data", "structure_art.lua")
PER_UNIT = 2          # picture pixels per screen pixel (art is made at 2x)
CLEAR = 40            # how far (summed over r, g, b) from the corner colour still counts as background
PALE = 130            # shadow paint is lighter than this in every channel
NAMES = [("shed", "garden_shed"), ("fence_span", "fence_span"), ("dock", "dock")]


def model_fit(kind, broken):
    """Build the guide's model without drawing it, and return its fit()."""
    got = {}
    real = make_guides.Scene.render
    make_guides.Scene.render = lambda self, name: got.setdefault("fit", self.fit())
    try:
        {"shed": make_guides.shed, "fence_span": make_guides.fence, "dock": make_guides.dock}[kind](broken)
    finally:
        make_guides.Scene.render = real
    return got["fit"]


def guide_box(name):
    """The outline (left, top, right, bottom) of the model in its colour guide."""
    g = Image.open(os.path.join(ROOT, "art_raw", "guides", "colour", name + ".png")).convert("RGB")
    diff = ImageChops.difference(g, Image.new("RGB", g.size, make_guides.CREAM)).convert("L")
    return diff.point(lambda v: 255 if v > 20 else 0).getbbox()


def clear_background(im):
    """Flood the cream background from the four corners and make it clear."""
    work = im.convert("RGB").copy()
    w, h = work.size
    key = (255, 0, 255)
    for p in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
        if work.getpixel(p) != key:
            ImageDraw.floodfill(work, p, key, thresh=CLEAR)
    mask = Image.new("L", (w, h), 0)
    mpx, wpx = mask.load(), work.load()
    for y in range(h):
        for x in range(w):
            c = wpx[x, y]
            if c != key:
                mpx[x, y] = 255
    mask = mask.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1))   # soft, tidy edge
    out = im.convert("RGBA")
    out.putalpha(mask)
    return out


def clear_shadow(im):
    """Clear a soft grey shadow the painter added under the broken dock (it
    would show as a cream patch on the water). Grows the clear background
    into touching pixels that are pale and grey (warm planks are left alone)."""
    px = im.load()
    w, h = im.size

    def shadowy(c):
        return min(c[:3]) > PALE and c[0] - c[1] <= 8 and c[0] - c[2] <= 36

    todo = [(x, y) for y in range(h) for x in range(w) if px[x, y][3] == 0]
    while todo:
        x, y = todo.pop()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h:
                c = px[nx, ny]
                if c[3] and shadowy(c):
                    px[nx, ny] = (c[0], c[1], c[2], 0)
                    todo.append((nx, ny))
    return im


def bleed(im):
    """Colour the clear pixels like their painted neighbours (no dark rims when smoothed)."""
    solid = im.getchannel("A").point(lambda a: 255 if a > 0 else 0)
    base = Image.new("RGBA", im.size, (0, 0, 0, 0))
    base.paste(im, mask=solid)
    filled = base
    for _ in range(4):
        grown = filled.filter(ImageFilter.MaxFilter(3))
        grown.paste(filled, mask=filled.getchannel("A").point(lambda a: 255 if a > 0 else 0))
        filled = grown
    r, g, b, _ = filled.split()
    return Image.merge("RGBA", (r, g, b, im.getchannel("A")))


def main():
    os.makedirs(OUT, exist_ok=True)
    lines = []
    for kind, game in NAMES:
        for broken in (True, False):
            state = "broken" if broken else "mended"
            src = os.path.join(SRC, "%s_%s_v2.png" % (kind, state))
            if not os.path.exists(src):
                print("missing", os.path.relpath(src, ROOT))
                continue
            im = clear_background(Image.open(src))
            if kind == "dock":
                im = clear_shadow(im)
            scale, ox, oy = model_fit(kind, broken)
            # The painter kept the guide's shape but drew it a little smaller
            # and centred. So line the painting's outline up with the guide's:
            # same middle, same bottom (where it meets the ground), sized by
            # the average of the width and height ratios.
            g = guide_box("%s_%s" % (kind, state))
            box = im.getchannel("A").getbbox()
            r = ((box[2] - box[0]) / (g[2] - g[0]) + (box[3] - box[1]) / (g[3] - g[1])) / 2
            # where the world corner (0, 0, 0) is in the painting, and its size per screen pixel
            ax = (box[0] + box[2]) / 2 + (ox - (g[0] + g[2]) / 2) * r
            ay = box[3] - (g[3] - oy) * r
            per = scale * r
            im = im.crop(box)
            ax, ay = ax - box[0], ay - box[1]
            s = PER_UNIT / per
            im = im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)
            im = bleed(im)
            name = "%s_%s" % (game, state)
            path = os.path.join(OUT, name + ".png")
            im.save(path, optimize=True)
            lines.append('  %s = { file = "structures/%s.png", anchor = { %.1f, %.1f } },   -- %dx%d'
                         % (name, name, ax * s, ay * s, im.width, im.height))
            print("saved", os.path.relpath(path, ROOT), im.size)
    with open(DATA, "w") as f:
        f.write("-- data/structure_art.lua: painted farm structures, made by\n"
                "-- tools/pack_structures.py (don't edit by hand: run the tool).\n"
                "-- anchor = where the structure's world corner (the top corner of its\n"
                "-- first tile, at ground level) is in the picture, in its pixels.\n"
                "-- Pictures are at 2x: 2 pixels per screen pixel.\n"
                "return {\n" + "\n".join(lines) + "\n}\n")
    print("wrote", os.path.relpath(DATA, ROOT))


if __name__ == "__main__":
    main()
