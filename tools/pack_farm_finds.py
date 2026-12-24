#!/usr/bin/env python3
"""Pack the paintings for the first day's finds (data/farm_finds.lua) into farm_finds.png.

Use: python3 tools/pack_farm_finds.py
Reads art_raw/farm_finds/ (painted by ComfyUI with the Thea LoRA, 2026-12-24).
Everything comes out at 2x the size it's drawn. Needs Python 3 and Pillow.
"""
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageOps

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
SQUARE = {"headstone_a": (285, 605, 770, 0.32, 0.25), "headstone_b": (270, 705, 805, 0.24, 0.27)}


def square_up(art, left, edge, right, slide_left, slide_right):
    out = Image.new("RGBA", art.size, (0, 0, 0, 0))
    for x in range(art.width):
        at = min(max(x, left), right)
        up = (edge - at) * slide_left if at < edge else (at - edge) * slide_right
        out.paste(art.crop((x, 0, x + 1, art.height)), (x, 100 - round(up)))   # (100: room to slide)
    return out


def main():
    out = Image.new("RGBA", (FRAME[0] * len(SPRITES), FRAME[1]), (0, 0, 0, 0))
    for i, (name, wide, *more) in enumerate(SPRITES):
        with Image.open(os.path.join(SOURCE, name + ".png")) as opened:
            art = opened.convert("RGBA")
        grey = name.startswith("headstone")     # as pale as its background: leave its middle alone
        pp.remove_background(art, art.getpixel((3, 3))[:3], True, pockets=None if grey else (3, 9, 5))
        art.putalpha(art.getchannel("A").point(lambda a: 0 if a <= pp.FAINT else a))
        if name in SQUARE:
            tall = Image.new("RGBA", (art.width, art.height + 100), (0, 0, 0, 0))
            tall.paste(art, (0, 0))
            art = square_up(tall, *SQUARE[name])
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
