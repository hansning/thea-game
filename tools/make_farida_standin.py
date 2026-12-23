#!/usr/bin/env python3
"""Farida the apothecary's stand-in picture (2026-12-23), until she's painted.

Paloma's row of the townspeople sheet with a green dress instead of pink and
darker hair, so the two don't look the same. Run from the repo folder; needs
Pillow. Output: assets/sprites/painted/farida.png (data/painted.lua base.farida).
"""
import colorsys
import os

from PIL import Image

ART = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "sprites", "painted")
W, H = 80, 112          # one frame of villagers.png
CHIN = 42               # the dress is only looked for below this line of a frame

row = Image.open(os.path.join(ART, "villagers.png")).convert("RGBA").crop((0, H * 2, W * 5, H * 3))
px = row.load()
for y in range(row.height):
    for x in range(row.width):
        r, g, b, a = px[x, y]
        if not a:
            continue
        h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
        if y > CHIN and (h < 0.035 or h > 0.93) and s > 0.22 and v > 0.45:    # the pink dress: green
            h, s, v = 0.36, s * 0.75, v * 0.78
        elif y < CHIN + 22 and v < 0.45:                                      # brown hair: nearly black
            s, v = s * 0.7, v * 0.72
        else:
            continue
        r, g, b = colorsys.hsv_to_rgb(h, s, v)
        px[x, y] = (int(r * 255), int(g * 255), int(b * 255), a)
row.save(os.path.join(ART, "farida.png"))
print("Saved farida.png")
