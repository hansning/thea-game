#!/usr/bin/env python3
"""tools/make_paper.py: paints the two small pictures behind the game's
"watercolour paper" look (src/paper.lua, data/look.lua).

  assets/sprites/paper.png   256x256, tiles seamlessly. A warm brown, mostly
                             see-through, with soft blotches and fine grain:
                             drawn over the world so it looks painted on paper.
  assets/sprites/paper_edge.png  128x128 white, see-through in the middle and
                             misty at the rim: the edges of the view fade
                             into the paper like the target paintings.

Run:  python3 tools/make_paper.py   (needs numpy and Pillow)
Both are tiny, so the handheld pays almost nothing to draw them.
"""
import os
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "assets", "sprites")
rng = np.random.default_rng(7)   # fixed seed: the same paper every time


def tileable_noise(size, cells):
    """Smooth value noise that wraps at the edges (so the picture tiles)."""
    grid = rng.random((cells, cells))
    xs = np.arange(size) / size * cells
    i0 = np.floor(xs).astype(int)
    t = xs - i0
    t = t * t * (3 - 2 * t)                       # smooth steps
    i1 = (i0 + 1) % cells
    i0 = i0 % cells
    # blend along x, then along y
    rows0 = grid[:, i0] * (1 - t) + grid[:, i1] * t          # (cells, size)
    out = rows0[i0, :] * (1 - t)[:, None] + rows0[i1, :] * t[:, None]
    return out


def paper():
    size = 256
    n = (tileable_noise(size, 4) * 0.45 + tileable_noise(size, 8) * 0.3
         + tileable_noise(size, 32) * 0.15 + tileable_noise(size, 64) * 0.1)
    n = (n - n.min()) / (n.max() - n.min())       # 0..1
    grain = rng.random((size, size))
    # A warm brown that is mostly see-through: drawn normally over the world
    # it darkens a little where the paper has blotches and grain. (Drawn the
    # plain way, not "multiplied", so the graphics chip never has to switch
    # how it blends: on phones each switch costs a batch.)
    a = 0.03 + 0.10 * n + 0.05 * grain
    img = np.zeros((size, size, 4))
    img[..., 0] = 0.42
    img[..., 1] = 0.33
    img[..., 2] = 0.22
    img[..., 3] = a
    Image.fromarray((img.clip(0, 1) * 255).round().astype(np.uint8), "RGBA").save(os.path.join(OUT, "paper.png"))


def edge():
    size = 128
    y, x = np.mgrid[0:size, 0:size]
    dx = (x + 0.5) / size * 2 - 1
    dy = (y + 0.5) / size * 2 - 1
    # a circle: clear in the middle, misty only toward the corners. (Hans,
    # 2026-12-14: the sides and top were still too strong, the corners fine,
    # so the mist now starts where only the corners reach.)
    d = np.sqrt(dx * dx + dy * dy)
    wobble = (tileable_noise(size, 6) - 0.5) * 0.12
    a = np.clip((d + wobble - 1.0) / 0.4, 0, 1)
    a = a * a * (3 - 2 * a)
    img = np.zeros((size, size, 4))
    img[..., :3] = 1.0
    img[..., 3] = a
    Image.fromarray((img * 255).round().astype(np.uint8), "RGBA").save(os.path.join(OUT, "paper_edge.png"))


if __name__ == "__main__":
    paper()
    edge()
    print("wrote assets/sprites/paper.png and paper_edge.png")
