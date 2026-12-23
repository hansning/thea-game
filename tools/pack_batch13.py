#!/usr/bin/env python3
"""Pack Hans's Gemini batch 13 (2026-12-23): snowy homes, apple trees and two villagers.

Use: python3 tools/pack_batch13.py <folder with the sheets>
(kept in /mnt/project-files/thea/gemini-art/batch13/)

  2ec100fd  batch 12's six homes in winter -> buildings/w_<name>_winter.png, with their
            lines in data/building_art.lua and data/building_base.lua (the Japanese one
            waits in art_raw/ready/, like its summer picture)
  62bda820  two apple trees, spring to winter -> apple_trees.png
  58b2ffb7  Ambrose and Farida -> baker.png and farida.png, five frames each: standing,
            talking, a step, from behind, a step from behind
The cave and rock sheets in the same folder aren't packed here.
Everything comes out at 2x the size it's drawn. Needs Python 3 and Pillow.
"""
import os
import sys

from PIL import Image

import pack_batch10 as b10
import pack_painted as pp

PAINTED = os.path.join(pp.ROOT, "assets", "sprites", "painted")

# The winter sheet is the summer one painted again a little smaller, each row moved down
WINTER = 2336 / 2496
DOWN = (26, 77)

SMALL_GAPS = (3, 9, 5)      # between twigs and under arms (pack_painted.fill_pockets)


def winter_homes(folder):
    page = b10.sheet(folder, "2ec100fd")
    for name, (box, tiles, corners) in b10.HOMES.items():
        down = DOWN[box[1] > 0]
        move = lambda points: tuple(round(p * WINTER) + (down if i % 2 else 0) for i, p in enumerate(points))
        left, top, right, bottom = move(box)
        spot = (left, 0 if box[1] == 0 else top, right, min(bottom, page.height)), tiles, move(corners)
        if name in b10.WAITING:
            b10.cut(page, *spot)[0].save(os.path.join(b10.READY, name + "_winter.png"), optimize=True)
        else:
            b10.into_game(name + "_winter", page, *spot)


def pieces(folder, tag, cols, rows):
    """Every picture on an even grid, background cleared: [row][column]."""
    page = b10.sheet(folder, tag)
    w, h = page.width / cols, page.height / rows
    out = []
    for r in range(rows):
        out.append([])
        for c in range(cols):
            im = page.crop((int(c * w) + 4, int(r * h) + 4, int((c + 1) * w) - 4, int((r + 1) * h) - 4))
            pp.remove_background(im, pp.background_colour(im), True, pockets=SMALL_GAPS)
            im.putalpha(im.getchannel("A").point(lambda a: 0 if a <= pp.FAINT else a))
            out[r].append(im.crop(im.getbbox()))
    return out


def strip(name, rows, frame, tall, centre):
    """A sheet of frames standing on one ground line. tall = how high each row's first picture is."""
    fw, fh = frame
    out = Image.new("RGBA", (fw * len(rows[0]), fh * len(rows)), (0, 0, 0, 0))
    for r, row in enumerate(rows):
        scale = tall / row[0].height
        for c, art in enumerate(row):
            art = art.resize((round(art.width * scale), round(art.height * scale)), Image.Resampling.LANCZOS)
            cell = Image.new("RGBA", frame, (0, 0, 0, 0))
            cell.paste(art, (round(fw / 2 - centre(art)), fh - 2 - art.height))
            out.paste(pp.bleed_edges(cell), (c * fw, r * fh))
    out.save(os.path.join(PAINTED, name + ".png"), optimize=True)
    print(name, out.size)


def main(folder):
    winter_homes(folder)
    strip("apple_trees", pieces(folder, "62bda820", 4, 2), (176, 160), 150, pp.base_x)
    top, below = pieces(folder, "58b2ffb7", 6, 2)
    strip("farida", [[top[0], top[0], below[0], top[2], below[2]]], (80, 112), 100, pp.body_x)
    strip("baker", [[top[3], top[4], below[3], top[5], below[5]]], (80, 112), 104, pp.body_x)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
