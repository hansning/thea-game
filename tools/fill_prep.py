#!/usr/bin/env python3
"""Get cut-outs with missing parts ready for ComfyUI to paint in.

    python3 tools/fill_prep.py

A building cut out from behind a tree comes out with a bite taken out of it.
For each piece in FILL, the missing part is taken to be whatever lies inside
the piece's convex outline (or inside a closed hole) but isn't kept. Writes,
into art_raw/fill/:
  <name>_in.png    the piece on cream, missing part left cream
  <name>_mask.png  white where ComfyUI should paint (the missing part, a bit
                   grown so the new paint blends into the old)
tools/comfy_inpaint.py (run on the Mac) paints them; fill_finish.py puts the
results back as see-through cut-outs.
"""
import os

import numpy as np
from PIL import Image
from scipy import ndimage
from skimage.morphology import convex_hull_image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art_raw", "town_seasons")
OUT = os.path.join(ROOT, "art_raw", "fill")
CREAM = (240, 232, 214)

# piece -> what it is (goes in the painting prompt); "hull" = fill the convex
# outline (a building with a bite out of it), "holes" = fill closed holes only
FILL = {
    "red_cottage_summer": ("a small red wooden cottage with a grey tin roof", "hull"),
    "porch_cottage_summer": ("a small yellow wooden cottage with a porch", "hull"),
    "yellow_house_spring": ("a two-storey yellow clapboard house", "hull"),
    "yellow_house_summer": ("a two-storey yellow clapboard house", "hull"),
    "yellow_house_autumn": ("a two-storey yellow clapboard house", "hull"),
    "yellow_house_winter": ("a two-storey yellow clapboard house with a snowy roof", "hull"),
    "w_rabbit_spring": ("a brown cottontail rabbit sitting", "holes"),
    "w_rabbit_summer": ("a brown cottontail rabbit sitting", "holes"),
    "w_rabbit_autumn": ("a brown cottontail rabbit sitting", "holes"),
}


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, (what, how) in FILL.items():
        im = np.array(Image.open(os.path.join(SRC, name + ".png")).convert("RGBA"))
        kept = im[..., 3] > 128
        if how == "hull":
            whole = convex_hull_image(kept)
        else:
            whole = ndimage.binary_fill_holes(kept)
        missing = whole & ~kept
        missing = ndimage.binary_opening(missing, iterations=3)   # skip thin slivers along edges
        grown = ndimage.binary_dilation(missing, iterations=10)
        base = np.zeros(im.shape[:2] + (3,), np.uint8)
        base[:] = CREAM
        a = im[..., 3:4] / 255.0
        base = (im[..., :3] * a + base * (1 - a)).astype(np.uint8)
        base[missing] = CREAM
        Image.fromarray(base).save(os.path.join(OUT, name + "_in.png"))
        Image.fromarray((grown * 255).astype(np.uint8)).save(os.path.join(OUT, name + "_mask.png"))
        print(name, int(missing.sum()), "pixels to fill")
    with open(os.path.join(OUT, "prompts.txt"), "w") as f:
        for name, (what, _) in FILL.items():
            f.write(f"{name}\t{what}\n")


if __name__ == "__main__":
    main()
