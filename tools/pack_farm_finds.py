#!/usr/bin/env python3
"""Pack the paintings for the first day's finds (data/farm_finds.lua) into farm_finds.png.

Use: python3 tools/pack_farm_finds.py
Reads art_raw/farm_finds/ (painted by ComfyUI with the Thea LoRA, 2026-12-24).
Everything comes out at 2x the size it's drawn. Needs Python 3 and Pillow.
"""
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageOps

import pack_painted as pp

SOURCE = os.path.join(pp.ROOT, "art_raw", "farm_finds")
FRAME = (128, 112)
# painting: width in the game's sheet (a tile is 64 wide), in the sheet's order.
# (then, optional, an oval to keep: left, top, right, bottom, for one with too much round it)
SPRITES = [("bramble_thicket", 104, None, True), ("cellar_doors_v2", 116, (40, 200, 850, 880), True), ("posy_v2", 20),
           ("headstone_a", 58), ("headstone_b", 58)]

# The headstones were painted nearly face-on, which looks crooked on the game's grid
# (Hans, 2026-12-24). Each face is slid up away from the stone's front edge until its
# foot runs along the tiles: left end, front edge, right end, slide left, slide right.
SQUARE = {"headstone_a": (285, 605, 770, 0.32, 0.25), "headstone_b": (270, 705, 805, 0.32, 0.27)}
# Then the top is drawn again with its real depth: the front face's top edge in the
# painting, how deep the stone is, and a clean patch of its front to use as its surface.
TOP = {
    "headstone_a": ([(280, 232), (285, 182), (340, 168), (400, 165), (500, 190), (560, 215), (605, 245)], (158, -79), (300, 250, 590, 540)),
    "headstone_b": ([(298, 285), (303, 258), (335, 203), (375, 172), (450, 150), (520, 158), (600, 195), (660, 250), (692, 305), (705, 340)],
                    (90, -45), (320, 330, 690, 600)),
}
ROOM = 140      # space above the painting to slide into


def slide(name, x):
    left, edge, right, slide_left, slide_right = SQUARE[name]
    at = min(max(x, left), right)
    return (edge - at) * slide_left if at < edge else (at - edge) * slide_right


def curve(points, steps=8):
    """The same edge, rounded between its points (a Catmull-Rom curve)."""
    p, out = [points[0]] + points + [points[-1]], []
    for a, b, c, d in zip(p, p[1:], p[2:], p[3:]):
        for i in range(steps):
            t = i / steps
            out.append(tuple(0.5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t
                                    + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * t ** 3) for k in (0, 1)))
    return out + [points[-1]]


def square_up(name, art):
    out = Image.new("RGBA", (art.width, art.height + ROOM), (0, 0, 0, 0))
    for x in range(art.width):
        out.paste(art.crop((x, 0, x + 1, art.height)), (x, ROOM - round(slide(name, x))))
    # the top: the front's top edge, pulled back by the stone's depth
    edge, (dx, dy), patch = TOP[name]
    front = [(x, y + ROOM - slide(name, x)) for x, y in curve(edge)]
    # (rub out the old top first)
    out.paste((0, 0, 0, 0), (0, 0), polygon(out.size, front + [(front[-1][0] + 200, front[-1][1] + 200 * dy / dx), (front[-1][0] + 200, 0), (front[0][0] - 9, 0), (front[0][0] - 9, front[0][1])]))
    # it shows from where the edge turns away from us
    start = next(i for i in range(len(front) - 1)
                 if (front[i + 1][1] - front[i][1]) / max(0.1, front[i + 1][0] - front[i][0]) > dy / dx)
    seen = front[start:]
    back = [(x + dx, y + dy) for x, y in seen]
    stone = art.crop(patch).resize(out.size).convert("RGB")
    for i in range(len(seen) - 1):
        (x0, y0), (x1, y1) = seen[i], seen[i + 1]
        fall = (y1 - y0) / max(0.1, x1 - x0)                # how steeply it drops to the right
        light = 1.12 - 0.64 * min(1, max(0, (fall - 0.8) / 2.6))    # flat tops catch the light
        out.paste(ImageEnhance.Brightness(stone).enhance(light), (0, 0), polygon(out.size, [seen[i], seen[i + 1], back[i + 1], back[i]]))
    pen = ImageDraw.Draw(out)
    pen.line(seen, fill=(120, 114, 106, 255), width=4, joint="curve")
    pen.line(front[:start + 1] + back, fill=(42, 40, 38, 255), width=7, joint="curve")
    return out


def polygon(size, points):
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).polygon(points, fill=255)
    return mask


def main():
    out = Image.new("RGBA", (FRAME[0] * len(SPRITES), FRAME[1]), (0, 0, 0, 0))
    for i, (name, wide, *more) in enumerate(SPRITES):
        with Image.open(os.path.join(SOURCE, name + ".png")) as opened:
            art = opened.convert("RGBA")
        whole = art.copy()
        pp.remove_background(art, art.getpixel((3, 3))[:3], True, pockets=(3, 9, 5))
        if name in SQUARE:                      # as pale as its background: put back any holes in the stone
            stone = (SQUARE[name][0] + 40, 280, SQUARE[name][2] - 8, 800)
            art.paste(whole.crop(stone), stone[:2])
        art.putalpha(art.getchannel("A").point(lambda a: 0 if a <= pp.FAINT else a))
        if name in SQUARE:
            art = square_up(name, art)
        oval, turned = (more + [None, False])[:2]
        if turned:                              # mirrored, so the door faces down-left on screen
            art = ImageOps.mirror(art)
        if oval:                                # a soft edge, so the grass fades into the lawn
            mask = Image.new("L", art.size, 0)
            ImageDraw.Draw(mask).ellipse(oval, fill=255)
            art.putalpha(ImageChops.multiply(art.getchannel("A"), mask.filter(ImageFilter.GaussianBlur(24))))
        art = art.crop(art.getbbox())
        art = art.resize((wide, round(art.height * wide / art.width)), Image.Resampling.LANCZOS)
        if art.width > FRAME[0] or art.height > FRAME[1] - 2:
            sys.exit(f"{name}: {art.size} is too big for its frame")
        cell = Image.new("RGBA", FRAME, (0, 0, 0, 0))
        cell.paste(art, ((FRAME[0] - art.width) // 2, FRAME[1] - 2 - art.height))
        out.paste(pp.bleed_edges(cell), (i * FRAME[0], 0))
    out.save(os.path.join(pp.ROOT, "assets", "sprites", "painted", "farm_finds.png"), optimize=True)
    print("farm_finds", out.size)


if __name__ == "__main__":
    main()
