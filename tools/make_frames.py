#!/usr/bin/env python3
"""tools/make_frames.py: paints the parchment frames behind the menus and the
on-screen display (src/frame.lua draws them).

  assets/sprites/frames.png   256x192, two frames side by side:
      page  (0, 0)    160x160   menus and pages: a brown ink edge, a thin
                                inner line with notched corners, and an old-
                                paper stain that is darker toward the edge
      chip  (176, 0)  64x64     small labels, tool slots: one ink edge

Each is cut in nine (corners, edges, middle): the corners keep their size
and the rest stretches, so one little picture frames a box of any size.

Run:  python3 tools/make_frames.py   (needs numpy and Pillow)
"""
import os
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sprites", "frames.png")
rng = np.random.default_rng(11)   # fixed seed: the same paper every time

# from data/palette.lua
CREAM, SAND, STAIN, BARK, LINE = [np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255.0
                                  for h in ("fbf4e4", "efe2c4", "c9a274", "4a3428", "a67c52")]


def noise(size, cells):
    """Smooth random blotches, 0 to 1."""
    small = Image.fromarray((rng.random((cells, cells)) * 255).astype(np.uint8))
    return np.asarray(small.resize((size, size), Image.BICUBIC)) / 255.0


def inside(size, inset, radius):
    """How far each pixel is inside a rounded box (negative = outside)."""
    p = np.arange(size) + 0.5 - size / 2
    half = size / 2 - inset - radius
    qx, qy = np.abs(p)[None, :] - half, np.abs(p)[:, None] - half
    outside = np.hypot(np.maximum(qx, 0), np.maximum(qy, 0))
    return radius - outside - np.minimum(np.maximum(qx, qy), 0)


def mix(a, b, t):
    return a * (1 - t[..., None]) + b * t[..., None]


def frame(size, radius, ink, stain, inner=None):
    wobble = (noise(size, max(4, size // 14)) - 0.5) * 1.3      # a hand-drawn edge, not a ruler's
    d = inside(size, 1.5, radius) + wobble
    rgb = mix(CREAM, SAND, 0.25 + 0.35 * noise(size, 5))
    edge = np.clip(1 - d / stain, 0, 1) ** 2                    # the stain, strongest at the edge
    rgb = mix(rgb, STAIN, edge * (0.45 + 0.4 * noise(size, 9)))
    if inner:
        # a thin second line; its corners are notched, like an old ticket
        inset, notch = inner
        p = np.arange(size) + 0.5
        near = np.minimum(p, size - p) - inset
        cut = np.hypot(near[None, :], near[:, None]) - notch
        line = np.minimum(np.minimum(near[None, :], near[:, None]), cut) + wobble * 0.5
        rgb = mix(rgb, LINE, np.clip(1.4 - np.abs(line - 0.7), 0, 1) * 0.75)
        # a dot of ink in each corner
        dot = np.hypot(near[None, :] - 1, near[:, None] - 1)
        rgb = mix(rgb, LINE, np.clip(3 - dot, 0, 1) * 0.85)
    rgb = mix(rgb, BARK, np.clip(ink + 0.5 - d, 0, 1))
    alpha = np.clip(d + 0.5, 0, 1)
    return np.dstack([rgb, alpha])


sheet = np.zeros((192, 256, 4))
sheet[..., :3] = BARK        # (see-through pixels keep the ink's colour, so smoothing shows no pale rim)
sheet[0:160, 0:160] = frame(160, 14, 2.6, 26, inner=(10, 11))
sheet[0:64, 176:240] = frame(64, 11, 2.0, 9)
Image.fromarray((sheet.clip(0, 1) * 255).round().astype(np.uint8), "RGBA").save(OUT)
