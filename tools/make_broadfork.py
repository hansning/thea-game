#!/usr/bin/env python3
"""The broadfork as she holds it: assets/sprites/painted/broadfork.png.

    python3 tools/make_broadfork.py        # needs Pillow

Six 64x80 pictures: front row (she faces down-right), back row (up-right). Each row is
out of the ground, half in, all the way in. The crossbar slopes with the ground (she faces
along a tile edge, so it runs across one) and is always at the same height in the picture:
BAR. (The tool bar keeps the painted icon in tool_icons.png.)
"""
import os

from PIL import Image, ImageDraw

import pack_painted as pp

W, H = 64, 80
K = 8                       # drawn this much bigger, then shrunk
BAR = 56                    # the middle of the crossbar
APART = (18, 11)            # between the two handles, seen from the front and from behind (her fists)
SLOPE = 0.35                # how much the crossbar climbs per pixel across
TALL = 47                   # handles, above the crossbar
TINES = 17
INK, WOOD, WOOD_LIT = (58, 38, 30), (190, 130, 78), (224, 172, 114)
STEEL, STEEL_LIT = (92, 92, 98), (152, 152, 156)
SOIL, SOIL_LIT = (92, 64, 46), (126, 90, 64)


def picture(back, sunk):
    im = Image.new("RGBA", (W * K, H * K), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    apart = APART[1 if back else 0]
    climb = SLOPE if back else -SLOPE          # y change per pixel to the right

    def at(x, y):                              # x from the middle, y from the crossbar there
        return ((W / 2 + x) * K, (BAR + x * climb + y) * K)

    def stroke(points, colour, light, wide):
        for tint, w, off in ((INK, wide + 1.3, 0), (colour, wide, 0), (light, wide * 0.4, -wide * 0.2)):
            pts = [(x + off * K, y) for x, y in points]
            d.line(pts, fill=tint + (255,), width=round(w * K), joint="curve")
            for x, y in (pts[0], pts[-1]):
                r = w * K / 2 - 1
                d.ellipse((x - r, y - r, x + r, y + r), fill=tint + (255,))

    show = TINES - sunk
    reach = apart / 2 + 3.5
    if show > 2:
        for i in range(5):
            x = -reach + 0.5 + i * (2 * reach - 1) / 4
            # each tine curves away from her, more toward the tip
            pts = [at(x + 3.5 * (y / TINES) ** 2, y - (3.5 * (y / TINES) ** 2) * climb + (-1 if back else 1) * (y / TINES) ** 2)
                   for y in [show * n / 8 for n in range(9)]]
            stroke(pts, STEEL, STEEL_LIT, 1.3)
    stroke([at(-reach, 0), at(reach, 0)], STEEL, STEEL_LIT, 2.2)
    for x in (-apart / 2, apart / 2):
        stroke([at(x, -TALL), at(x, -7)], WOOD, WOOD_LIT, 2.0)
        stroke([at(x, -8), at(x, 0)], STEEL, STEEL_LIT, 2.0)
    if sunk:                                   # loosened soil where the tines go in
        for i in range(7):
            x = -reach + i * 2 * reach / 6
            cx, cy = at(x, show + (0.6 if i % 2 else 1.4))
            r = (1.5 + (i * 5 % 3) * 0.4) * K
            d.ellipse((cx - r, cy - r * 0.7, cx + r, cy + r * 0.7), fill=SOIL + (255,))
            d.ellipse((cx - r * 0.6, cy - r * 0.55, cx + r * 0.3, cy), fill=SOIL_LIT + (255,))
    return pp.bleed_edges(im.resize((W, H), Image.Resampling.LANCZOS))


if __name__ == "__main__":
    out = Image.new("RGBA", (W * 3, H * 2), (0, 0, 0, 0))
    for row in (0, 1):
        for col, sunk in enumerate((0, 12, 15)):
            out.paste(picture(row == 1, sunk), (col * W, row * H))
    out.save(os.path.join(pp.OUTPUT_DIR, "broadfork.png"), optimize=True)
    print("broadfork", out.size)
