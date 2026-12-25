#!/usr/bin/env python3
"""Cuts the farm animals out of the contact sheet they were painted on (light grey
background, 150-pixel cells) into assets/sprites/painted/livestock.png:
python3 tools/pack_livestock.py /mnt/project-files/thea/lora/run2_sprites.jpg
Frames of 128 x 112 with the feet at (64, 106), all facing left. data/livestock.lua says
where each one lives. One picture each for now; a grazing or walking pose can go in a new row."""
import sys
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

CELL, W, H, FEET = 150, 128, 112, 106
# name: (column, row on the contact sheet, how wide to make it, painted facing right?)
ANIMALS = {"cow": (5, 1, 108, False), "sheep": (7, 4, 74, False), "goat": (0, 2, 66, False), "pig": (6, 3, 72, False),
           "horse": (6, 2, 122, False), "donkey": (9, 1, 92, False), "duck": (7, 2, 32, False), "turkey": (3, 6, 44, False)}
sheet = Image.new("RGBA", (W * 4, H * 2), (0, 0, 0, 0))
src = Image.open(sys.argv[1]).convert("RGB")
for i, (name, (c, r, wide, right)) in enumerate(ANIMALS.items()):
    im = np.asarray(src.crop((c * CELL + 3, r * CELL + 3, (c + 1) * CELL - 3, (r + 1) * CELL - 3))).astype(float)
    grey = np.median(np.concatenate([im[0], im[-1]]), axis=0)
    far = np.abs(im - grey).max(axis=2)
    # the background is the grey that can be reached from the edge (white wool inside the ink line stays)
    lab, _ = ndimage.label(far < 16)
    outside = np.isin(lab, np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) & (far < 16)
    lab, n = ndimage.label(~outside)
    big = np.argmax(ndimage.sum(~outside, lab, range(1, n + 1))) + 1
    body = lab == big
    # its rim is ink mixed with grey: how much ink = how solid, and take the grey back out
    rim = body & ndimage.binary_dilation(outside, iterations=2)
    alpha = np.where(body, 1.0, 0.0)
    alpha[rim] = np.clip(far[rim] / 110, 0, 1)
    rgb = im.copy()
    a = np.maximum(alpha, 0.05)[..., None]
    rgb = np.where(rim[..., None], np.clip((im - grey * (1 - a)) / a, 0, 255), rgb)
    cut = Image.fromarray(np.dstack([rgb, alpha * 255]).astype(np.uint8), "RGBA")
    cut = cut.crop(cut.getbbox())
    if right:
        cut = cut.transpose(Image.FLIP_LEFT_RIGHT)
    s = wide / cut.width
    if cut.height * s > FEET - 2:
        s = (FEET - 2) / cut.height
    cut = cut.convert("RGBa").resize((round(cut.width * s), round(cut.height * s)), Image.LANCZOS).convert("RGBA")
    sheet.paste(cut, (i % 4 * W + (W - cut.width) // 2, i // 4 * H + FEET - cut.height))
sheet.save("assets/sprites/painted/livestock.png")
