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


def row(arts, heights, fw, fh):
    """One row, each picture shrunk to its own height, standing on the ground line."""
    out = Image.new("RGBA", (fw * len(arts), fh), (0, 0, 0, 0))
    for i, (im, high) in enumerate(zip(arts, heights)):
        out.paste(pp.pack_row([im], fw, fh, scale=high / im.height, centre=pp.body_x), (i * fw, 0))
    return out


def warm_hair(im):
    """The standing picture's hair is blue-black; the others are brown-black."""
    px = im.load()
    for y in range(im.height * 2 // 5):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if max(r, g, b) < 175 and b >= r - 6:
                px[x, y] = (min(255, int(r * 0.98) + 6), int(g * 0.82), int(b * 0.7), a)
    return im


def dark_hair(name, fh):
    """Red-brown hair to brown-black, in the head part of each frame only."""
    im = Image.open(os.path.join(CANVA, name + ".png")).convert("RGBA")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            light = (r * 3 + g * 6 + b) / 10
            if a and y % fh < fh * 0.62 and r > g * 1.45 and r > b * 1.6 and light < 128:
                v = light * 0.55
                px[x, y] = (int(v * 1.22), int(v * 0.96), int(v * 0.86), a)
    save(im, name)


def main():
    # standing, step, step: front, then back. She faces right; the game mirrors her.
    front = [warm_hair(art("thea_stand_front")), art("thea_walk_front_a"), art("thea_walk_front_b")]
    back = [art("thea_stand_back"), art("thea_walk_back_a"), art("thea_walk_back_b")]
    save(stack([row(front, (92, 88, 89), 64, 96), row(back, (89, 88, 89), 64, 96)]), "thea_chibi_walk")
    dark_hair("thea_work", 100)
    dark_hair("thea_chibi_water", 100)
    # the fox, facing right, all shrunk by the same amount
    fox = [art("fox_stand", True), art("fox_walk_b"), art("fox_walk_d", True), art("fox_walk_a"),
           art("fox_run_a", True), art("fox_sit_b"), art("fox_curl_a")]
    save(pp.pack_row(fox, 80, 56, scale=0.31, centre=lambda im: im.width / 2), "red_fox")


if __name__ == "__main__":
    main()
