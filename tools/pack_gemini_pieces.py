#!/usr/bin/env python3
"""Pack single pieces from Hans's Gemini sheets (light grey background, 2026-12-21).

Use: python3 tools/pack_gemini_pieces.py <folder with the four sheets>
Each sheet is an even grid of separate pictures. This cuts out the ones listed in
main(), takes the grey away and saves them at game size in assets/sprites/painted/.
Needs Python 3 and Pillow.
"""
import glob
import os
import sys

from PIL import Image, ImageOps

import pack_painted as pp

SHEETS = {"trees": ("a62a22723", 3, 3), "wild": ("bc5337d0", 4, 4), "props": ("e2885b62", 4, 3)}


def biggest_shape(im):
    """Keep only the biggest connected shape (drops crumbs on the ground)."""
    w, h = im.size
    a = im.getchannel("A").load()
    seen, best = set(), []
    for y in range(h):
        for x in range(w):
            if (x, y) in seen or a[x, y] <= pp.FAINT:
                continue
            seen.add((x, y))
            shape, stack = [], [(x, y)]
            while stack:
                p = stack.pop()
                shape.append(p)
                for q in ((p[0] + 1, p[1]), (p[0] - 1, p[1]), (p[0], p[1] + 1), (p[0], p[1] - 1)):
                    if 0 <= q[0] < w and 0 <= q[1] < h and q not in seen and a[q] > pp.FAINT:
                        seen.add(q)
                        stack.append(q)
            if len(shape) > len(best):
                best = shape
    keep = Image.new("L", im.size, 0)
    k = keep.load()
    for p in best:
        k[p] = a[p]
    im.putalpha(keep)
    return im.crop(im.getbbox())


def piece(folder, sheet, row, col, edges_only=True, mirror=False):
    tag, cols, rows = SHEETS[sheet]
    im = Image.open(glob.glob(os.path.join(folder, "*" + tag + ".*"))[0]).convert("RGBA")
    w, h = im.width / cols, im.height / rows
    im = im.crop((int((col - 1) * w) + 4, int((row - 1) * h) + 4, int(col * w) - 4, int(row * h) - 4))
    pp.remove_background(im, pp.background_colour(im), edges_only, pockets=edges_only)
    im.putalpha(im.getchannel("A").point(lambda a: 0 if a <= pp.FAINT else a))
    im = im.crop(im.getbbox())
    im = im.resize((im.width // 2, im.height // 2), Image.LANCZOS)
    im = biggest_shape(im)
    return ImageOps.mirror(im) if mirror else im


def windy(im, lean):
    """The same tree with its crown pushed sideways, more the higher up it is."""
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    for y in range(im.height):
        up = 1 - y / im.height
        out.paste(im.crop((0, y, im.width, y + 1)), (round(lean * up * up), y))
    return out


def stack(rows):
    out = Image.new("RGBA", (rows[0].width, sum(r.height for r in rows)), (0, 0, 0, 0))
    y = 0
    for r in rows:
        out.paste(r, (0, y))
        y += r.height
    return out


def save(im, name):
    im.save(os.path.join(pp.OUTPUT_DIR, name + ".png"), optimize=True)
    print(name, im.size)


def main():
    folder = sys.argv[1]
    for name, row, col in (("willow", 3, 3), ("white_pine", 2, 3)):
        tree = pp.pack_row([piece(folder, "trees", row, col, edges_only=False)], 160, 200)
        save(stack([tree, windy(tree, 5)]), name)
    # animals: standing, walking, eating, resting. The game mirrors them.
    raccoon = [piece(folder, "wild", 2, c, mirror=c == 4) for c in (1, 2, 3, 4)]   # facing right
    save(pp.pack_row(raccoon, 64, 48, centre=pp.body_x), "raccoon")
    goose = [piece(folder, "wild", 4, c, mirror=c != 4) for c in (1, 2, 3, 4)]     # facing left
    # (50 art pixels tall standing, so she stays shorter than Thea)
    save(pp.pack_row(goose, 64, 64, scale=50 / goose[0].height, centre=pp.body_x), "canada_goose")
    save(pp.pack_row([piece(folder, "props", 2, 1)], 96, 80, centre=pp.body_x), "boulder")
    save(pp.pack_row([piece(folder, "props", 2, 4)], 96, 112), "scarecrow")


if __name__ == "__main__":
    main()
