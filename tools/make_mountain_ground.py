#!/usr/bin/env python3
"""Paint the area map's mountain grounds, the limestone shore and the sand.

  python3 tools/make_mountain_ground.py

Writes rock.png, peak.png, limestone.png and sand.png (256 x 128, repeating without a seam) to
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
# the flat shelves of the rocky shore: paler and warmer than the mountains
def slabs(name, count, seed):
    """Break a painting into flat slabs: dark joints, and each slab its own tone."""
    path = "assets/sprites/painted/ground_world/%s.png" % name
    rgb = np.array(Image.open(path), float)
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:H, 0:W]
    warp = 5 * wash(rng, 1.9, 1.2)                      # so the joints wander
    best, second, which = np.full((H, W), 1e9), np.full((H, W), 1e9), np.zeros((H, W), int)
    for n in range(count):
        cx, cy = rng.uniform(0, W), rng.uniform(0, H)
        dx = (xx - cx + warp + W / 2) % W - W / 2       # (measured round the edges: it repeats)
        dy = ((yy - cy + warp + H / 2) % H - H / 2) * 2.4
        d = np.hypot(dx, dy)
        second = np.where(d < best, best, np.minimum(second, d))
        which = np.where(d < best, n, which)
        best = np.minimum(best, d)
    tone = rng.uniform(-9, 9, count)[which][..., None]
    joint = np.clip(1 - (second - best) / 5, 0, 1)[..., None] * 0.42
    rgb = (rgb + tone) * (1 - joint) + np.array((104, 98, 90)) * joint
    Image.fromarray(np.clip(rgb, 0, 255).astype("uint8")).save(path)

paint("limestone", (150, 143, 130), (190, 182, 166), (214, 207, 191), 12)
slabs("limestone", 17, 3)

def sand(name, seed):
    """Pale sand: broad soft washes, faint wavy wind ripples and a few specks."""
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:H, 0:W]
    v = wash(rng, 1.8, 1.4)[..., None]
    mid, dark, light = (np.array(c, float) for c in ((230, 213, 176), (213, 191, 150), (241, 229, 199)))
    rgb = np.where(v < 0, mid + (mid - dark) * v, mid + (light - mid) * v)
    # ripples: whole numbers of waves across and down, so the picture repeats
    bend = 1.6 * wash(rng, 2.2, 1.0)
    ripple = np.sin(2 * np.pi * (11 * yy / H + 3 * xx / W) + bend * 2.4)
    where = np.clip(wash(rng, 2.0, 1.2) + 0.25, 0, 1)       # (only in patches)
    rgb += (ripple * where * 6)[..., None]
    rgb -= (rng.random((H, W)) > 0.994)[..., None] * 16
    Image.fromarray(np.clip(rgb, 0, 255).astype("uint8")).save("assets/sprites/painted/ground_world/%s.png" % name)

sand("sand", 21)
