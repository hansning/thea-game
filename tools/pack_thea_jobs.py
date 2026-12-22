#!/usr/bin/env python3
"""Thea at work in her usual clothes, hands empty: assets/sprites/painted/thea_jobs.png.

    python3 tools/pack_thea_jobs.py <Thea at work sheet> <Thea's missing poses sheet>

Two of Hans's Gemini paintings (2026-12-22, /mnt/project-files/thea/gemini-art/):
game-art-2026-12-22/..._69fd8d26.jpeg and batch2-2026-12-22/..._03479e14.jpeg.
The game puts the tool in her hands (data/held_tools.lua).

Seven columns, two rows (front, back), all facing right:
  wind-up, stroke, arms out, crouch, then hands out (front) or standing (back),
  then (front only) a fist round each broadfork handle: her, and what's in front of the fork

Afterwards run tools/make_hero_masks.py. Needs Python 3 and Pillow.
"""
import os
import sys

from PIL import Image, ImageOps

import pack_painted as pp
import two_hands
from pack_gemini_pieces import save, stack
from pack_outfit import FRAME, STAND_HIGH


def cut(source, rows, columns):
    """The figures of a sheet, row by row, and how much to shrink them."""
    with Image.open(source) as opened:
        im = opened.convert("RGBA")
    bg = pp.background_colour(im)
    if bg is not None:
        pp.remove_background(im, bg, False)
    im.putalpha(im.getchannel("A").point(lambda a: 0 if a <= pp.FAINT else a))
    high = im.height // rows
    out = [pp.split_frames(im.crop((0, i * high, im.width, (i + 1) * high)), columns) for i in range(rows)]
    return out, STAND_HIGH / out[0][0].height          # the first figure stands


def main():
    (front, back), small = cut(sys.argv[1], 2, 4)
    (more,), small2 = cut(sys.argv[2], 1, 4)
    flip = ImageOps.mirror
    rows = [
        [(front[1], small), (front[2], small), (flip(front[3]), small), (flip(more[1]), small2), (flip(more[3]), small2)],
        [(flip(back[1]), small), (flip(back[2]), small), (flip(back[3]), small), (flip(more[2]), small2), (more[0], small2)],
    ]
    fw, fh = FRAME
    sheets = []
    for arts in rows:
        row = Image.new("RGBA", (fw * 7, fh), (0, 0, 0, 0))
        for i, (im, scale) in enumerate(arts):
            row.paste(pp.pack_row([im], fw, fh, scale=scale, centre=pp.body_x), (i * fw, 0))
        sheets.append(row)
    for i, im in enumerate(two_hands.frames(flip(more[3]), "usual", small2, FRAME)):
        sheets[0].paste(im, ((5 + i) * fw, 0))
    save(stack(sheets), "thea_jobs")


if __name__ == "__main__":
    main()
