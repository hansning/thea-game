#!/usr/bin/env python3
"""Paint the area map's two mountain grounds: grey limestone and white peaks.

  python3 tools/make_mountain_ground.py

Writes rock.png and peak.png (256 x 128, repeating without a seam) to
assets/sprites/painted/ground_world/. Soft washes with a few slanting
strokes, in the game's own palette greys. Needs numpy and Pillow.
"""
import numpy as np
from PIL import Image

W, H = 256, 128

def wash(rng, power, slant):
    """Smooth noise that repeats at the edges, stretched along a slant."""
    fx = np.fft.fftfreq(W)[None, :] * W
    fy = np.fft.fftfreq(H)[:, None] * W
    along, across = fx * 0.9 + fy * 0.45, fy * 0.9 - fx * 0.45
    size = np.sqrt((along * slant) ** 2 + across ** 2) + 1.5
    n = np.fft.ifft2(np.fft.fft2(rng.normal(size=(H, W))) / size ** power).real
    return np.clip((n - n.mean()) / (n.std() * 2.2), -1, 1)

def paint(name, dark, mid, light, seed):
    rng = np.random.default_rng(seed)
    v = 0.6 * wash(rng, 1.7, 2.2) + 0.4 * wash(rng, 1.1, 2.8)
    v = v[..., None]
    dark, mid, light = (np.array(c, float) for c in (dark, mid, light))
    rgb = np.where(v < 0, mid + (mid - dark) * v, mid + (light - mid) * v)
    # a few thin cracks, where another wash crosses zero
    crack = np.clip(1 - abs(wash(rng, 1.9, 2.5)) / 0.03, 0, 1)[..., None] * 0.35
    rgb = rgb * (1 - crack) + dark * crack
    Image.fromarray(np.clip(rgb, 0, 255).astype("uint8")).save("assets/sprites/painted/ground_world/%s.png" % name)

paint("rock", (112, 108, 104), (156, 151, 143), (190, 184, 172), 5)
paint("peak", (196, 200, 206), (228, 229, 228), (250, 249, 244), 9)
