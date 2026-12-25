#!/usr/bin/env python3
"""Pack Gemini's loose ground pieces of 2026-12-24 (batch 18, jobs 18-3 to 18-6): plants for the
foot of a wall, ragged edges, shore stones and small things lying about. Also the clean and rusty
scythe, rake and axe (18-1) and the weather pictures (18-2).

Use: python3 tools/pack_ground_dress.py <folder with the sheets>
(kept in /mnt/project-files/thea/gemini-art/round-2026-12-24c/)

Written: ground_strips.png, ground_bits.png, dad_tools.png, weather_icons.png. How the ground
pieces are laid: src/ground_dress.lua. Needs Python 3 and Pillow.
"""
import os
import sys

from PIL import Image

import pack_game_art as art
import pack_painted as pp
from pack_farm_spring import piece, row_of, sized
from pack_gemini_pieces import save, stack

art.SHEETS.update({"tools": ("8d87c806", 3, 2), "weather": ("00cee103", 4, 2), "wall": ("cbcd973a", 2, 3),
                   "edges": ("34baa556", 2, 3), "shore": ("2813472e", 4, 2), "lying": ("25822f97", 4, 3)})
STRIP = (128, 96)          # a strip three tiles long, its line through the middle of the frame, 12 px down
LINE = 680 / 2400          # how much of the sheet's width each guide line took


def strip(folder, sheet, row, col):
    """One slanted strip, still lined up with the guide line it was painted on."""
    tag, cols, rows = art.SHEETS[sheet]
    with Image.open(os.path.join(folder, next(f for f in os.listdir(folder) if tag in f))) as opened:
        im = opened.convert("RGBA")
    w, h = im.width / cols, im.height / rows
    im = im.crop((int((col - 1) * w), int((row - 1) * h), int(col * w), int(row * h)))
    pp.remove_background(im, pp.background_colour(im), False, pockets=True)
    im.putalpha(im.getchannel("A").point(lambda a: 0 if a <= pp.FAINT else a))
    k = 96 / (LINE * w * cols)
    small = im.resize((round(im.width * k), round(im.height * k)), Image.Resampling.LANCZOS)
    middle = small.width / 2, small.height * (290 + 533 * (row - 1) - 1600 / 3 * (row - 1)) / (1600 / 3)
    out = Image.new("RGBA", STRIP, (0, 0, 0, 0))
    left, top = round(middle[0] - STRIP[0] / 2), round(middle[1] - STRIP[1] / 2 - 12)
    out.paste(small.crop((left, top, left + STRIP[0], top + STRIP[1])), (0, 0))
    return pp.bleed_edges(out)


def middled(im, frame):
    out = Image.new("RGBA", frame, (0, 0, 0, 0))
    if im.width > frame[0] or im.height > frame[1]:
        sys.exit(f"{im.size} is too big for {frame}")
    out.alpha_composite(im, ((frame[0] - im.width) // 2, (frame[1] - im.height) // 2))
    return pp.bleed_edges(out)


def main():
    folder = sys.argv[1]
    save(stack([row_of([strip(folder, s, r, c) for r in (1, 2, 3) for c in (1, 2)]) for s in ("wall", "edges")]),
         "ground_strips")
    # how wide each piece lies, in painted pixels (a tile is 64 across)
    shore = (44, 56, 50, 62, 42, 58, 34, 46)
    lying = (38, 40, 32, 40, 58, 50, 60, 60, 34, 38, 34, 30)
    cells = [middled(sized(piece(folder, "shore", i // 4 + 1, i % 4 + 1), wide=w), (68, 48)) for i, w in enumerate(shore)]
    cells += [middled(sized(piece(folder, "lying", i // 4 + 1, i % 4 + 1), wide=w), (68, 48)) for i, w in enumerate(lying)]
    save(stack([row_of(cells[i:i + 4]) for i in range(0, 20, 4)]), "ground_bits")
    save(stack([row_of([middled(sized(piece(folder, "tools", r, c), 60, 60), (64, 64)) for c in (1, 2, 3)]) for r in (1, 2)]),
         "dad_tools")
    save(stack([row_of([middled(sized(piece(folder, "weather", r, c), 60, 60), (64, 64)) for c in (1, 2, 3, 4)]) for r in (1, 2)]),
         "weather_icons")


if __name__ == "__main__":
    main()
