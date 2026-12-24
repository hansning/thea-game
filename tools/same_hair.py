#!/usr/bin/env python3
"""Give Thea's hoodie the same ponytail in every pose.

Gemini painted her walking and running hoodie pictures with a low ponytail and the working
ones with her usual high one, so her hair would jump whenever she picked up a tool. This
takes the low one away and puts the everyday outfit's hair there. Run it once, after
tools/pack_hero_looks.py has made the sheet, tools/make_hero_masks.py and tools/head_spots.py;
then run those two again.

    python3 tools/same_hair.py      # needs Pillow, numpy, scipy
"""
import os

import numpy as np
from PIL import Image
from scipy import ndimage as nd

import head_spots
from fit_hats import FH, FW, LOOKS, MASKS, ROOT

NAME, RAW = "thea_hoodie", os.path.join(ROOT, "art_raw/looks")
POSES = [(0, 0), (0, 1), (1, 0), (1, 1), (1, 2)]    # row, column: standing and stepping, and running from behind
CHIN = (30, 26)                        # her face is taken too, down to here (front, back)


def main():
    path = os.path.join(RAW, NAME + ".png")
    sheet = np.array(Image.open(path).convert("RGBA"))
    marks = np.array(Image.open(os.path.join(RAW, "masks", NAME + ".png")).convert("RGB"))
    usual = np.array(Image.open(os.path.join(LOOKS, "thea_everyday.png")).convert("RGBA"))
    usual_marks = np.array(Image.open(os.path.join(MASKS, "thea_everyday.png")).convert("RGB"))
    spots = head_spots.read().get(NAME, [[(0, 0)] * 8] * 2)
    for row, col in POSES:
        at = np.s_[row * FH:(row + 1) * FH, col * FW:(col + 1) * FW]
        a, skin = sheet[at].copy(), marks[at][..., 1] > 100
        old = marks[at][..., 0] > 100
        dark = (a[..., :3].max(-1) < 95) & (a[..., 0].astype(int) >= a[..., 2] - 6)      # hair and its outline aren't blue
        high = np.arange(FH)[:, None] < 52
        old |= nd.binary_dilation(old, iterations=3) & (dark | (a[..., 3] < 200)) & ~skin & high
        # where the ponytail hung over the hoodie, the cloth beside it goes on underneath
        cloth = (a[..., 3] > 200) & ~old & ~skin & (a[..., 2] > a[..., 0]) & (a[..., :3].max(-1) > 90)
        body = nd.binary_closing(np.pad(cloth, 20), iterations=9)[20:-20, 20:-20]
        near = nd.distance_transform_edt(~cloth, return_distances=False, return_indices=True)
        hole = old & body
        a[old] = 0
        a[hole] = sheet[at][near[0], near[1]][hole]
        edge = hole & nd.binary_dilation(~(body | (a[..., 3] > 200)), np.ones((3, 3)))        # with a dark line round it
        a[edge] = (62, 66, 80, 255)
        lab, n = nd.label(a[..., 3] > 0)                                 # no crumbs of the old hair's outline
        size = nd.sum(a[..., 3] > 0, lab, range(1, n + 1))
        a[np.isin(lab, [i + 1 for i in range(n) if size[i] < 30])] = 0
        dx, dy = spots[row][col]
        hair, on = (nd.shift(p[at], (dy, dx, 0), order=0) for p in (usual, usual_marks))
        put = (on[..., 0] > 100) & (hair[..., 3] > 0)
        put |= (on[..., 1] > 100) & (np.arange(FH)[:, None] < CHIN[row] + dy)
        put = nd.binary_closing(put, iterations=3) & (hair[..., 3] > 0)
        put |= nd.binary_dilation(put, iterations=1) & (hair[..., 3] > 0) & (hair[..., :3].max(-1) < 80)
        alpha = np.where(put, hair[..., 3], 0)
        layer = np.dstack([hair[..., :3], alpha]).astype(np.uint8)
        sheet[at] = np.array(Image.alpha_composite(Image.fromarray(a), Image.fromarray(layer)))
    Image.fromarray(sheet).save(path, optimize=True)


if __name__ == "__main__":
    main()
