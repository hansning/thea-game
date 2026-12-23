#!/usr/bin/env python3
"""Packs Gemini's small wild animals (a sitting and a moving picture each) into
assets/sprites/painted/shy_animals.png:
python3 tools/pack_shy_animals.py /mnt/project-files/thea/gemini-art
Frames of 80 x 64 with the feet at (40, 60), all facing right. Rows: bat (hanging, flying), mink,
porcupine (walking, quills up), deer mouse. data/shy_animals.lua says where they live."""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

W, H = 80, 64
ANIMALS = [("cave_bat", (30, 50)), ("mink", (58, 62)), ("porcupine", (58, 60)), ("deer_mouse", (30, 46))]
sheet = Image.new("RGBA", (W * 2, H * len(ANIMALS)), (0, 0, 0, 0))
for row, (name, wide) in enumerate(ANIMALS):
    im = Image.open(f"{sys.argv[1]}/{name}.webp").convert("RGBA")
    alpha = np.asarray(im.getchannel("A"))
    # the two biggest separate shapes, left to right
    lab, n = ndimage.label(alpha > 24)
    size = ndimage.sum(alpha > 24, lab, range(1, n + 1))
    two = sorted(np.argsort(size)[-2:] + 1, key=lambda i: np.nonzero(lab == i)[1].min())
    for col in range(2):
        p = im.copy()
        p.putalpha(Image.fromarray(np.where(lab == two[col], alpha, 0).astype(np.uint8)))
        if name == "porcupine" and col == 0:
            p = p.transpose(Image.FLIP_LEFT_RIGHT)                # (painted facing left)
        p = p.crop(p.getbbox())
        s = wide[col] / p.width
        if p.height * s > H - 4:
            s = (H - 4) / p.height
        p = p.resize((round(p.width * s), round(p.height * s)), Image.LANCZOS)
        sheet.paste(p, (col * W + (W - p.width) // 2, row * H + 60 - p.height))
sheet.save("assets/sprites/painted/shy_animals.png")

