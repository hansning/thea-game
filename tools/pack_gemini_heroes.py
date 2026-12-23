#!/usr/bin/env python3
"""Make Thea's and the red fox's game sheets from the cut-outs in art_raw/heroes/.

Use: python3 tools/pack_gemini_heroes.py
The cut-outs come from Hans's Gemini scenes (tools/cut_from_scene.py). Her tool and
watering pictures are still the Canva ones; this darkens their red hair to match.
Needs Python 3 and Pillow.
"""
import os

from PIL import Image, ImageOps

import pack_painted as pp
from pack_gemini_pieces import save, stack

HEROES = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art_raw", "heroes")
CANVA = os.path.join(HEROES, "canva")        # the red-haired sheets, as they were


def art(name, mirror=False):
    im = Image.open(os.path.join(HEROES, name + ".png")).convert("RGBA")
    return ImageOps.mirror(im) if mirror else im


def main():
    # the fox, facing right, all shrunk by the same amount
    fox = [art("fox_stand", True), art("fox_walk_b"), art("fox_walk_d", True), art("fox_walk_a"),
           art("fox_run_a", True), art("fox_sit_b"), art("fox_curl_a")]
    save(pp.pack_row(fox, 80, 56, scale=0.31, centre=lambda im: im.width / 2), "red_fox")


if __name__ == "__main__":
    main()
