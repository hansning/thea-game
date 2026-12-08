#!/usr/bin/env python3
"""Cut one fence span (post, four rails, post) out of Gemini's farmyard fence
painting (art_raw/props/farmyard_fence_gate.png) and size it for the game.

The span runs up and to the right, like the game's tile grid. It's scaled so
its two post bases are one tile apart on screen (32 px across at 2x), and the
script prints where the two post bases are in the picture: copy them into
data/painted.lua (fenceSpan). The game paints the farm fence from this span
(src/world_draw.lua makeFenceAtlas).
Run: python3 tools/pack_fence.py      (needs Python 3 and Pillow)
"""
from PIL import Image

SRC = "art_raw/props/farmyard_fence_gate.png"
OUT = "assets/sprites/painted/fence_span.png"
CROP = (48, 590, 470, 1165)          # the span, without the gate
LEFT, RIGHT = (86.5, 1154), (426.5, 998)   # post bases in the painting

im = Image.open(SRC).convert("RGBA").crop(CROP)
s = 32 / (RIGHT[0] - LEFT[0])
im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
im.save(OUT, optimize=True)
def at(p):
    return round((p[0] - CROP[0]) * s, 1), round((p[1] - CROP[1]) * s, 1)
print("saved", OUT, im.size, "left base", at(LEFT), "right base", at(RIGHT))
