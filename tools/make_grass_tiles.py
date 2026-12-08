#!/usr/bin/env python3
"""Paint seamless grass ground textures in code (no image generator).

Use: python3 tools/make_grass_tiles.py

Image generators are bad at "seamless": their tiles almost always show a line
where one copy meets the next. Painting the grass in code fixes that for good:
everything is drawn on a square that wraps around (a blade that pokes off the
right edge comes back in on the left, and the same top to bottom), so any
number of copies sit side by side with no seam.

The look follows Gemini's art_raw/ground/ground_grass.png: soft watercolour
washes of meadow green with darker pooled edges, a paper grain, light from the
upper left, and blades drawn as thin tapered strokes, some in dark-brown ink.

Output (flat squares, 512x512, into art_raw/ground/ like Gemini's textures;
tools/make_painted_ground.py turns them into game diamonds):
  tall_grass_1..4.png   wild meadow grass, same colours, different blades
  short_grass_1..2.png  mown lawn, same colour family
  tall_grass_iso.png    the same tall grass painted for the iso view (see below);
                        this is the one the game uses
Each variant uses its own random seed, so the result is the same every run.
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "art_raw", "ground")
SIZE = 512

# Colours picked from Gemini's grass painting (light to dark)
WASH_LIGHT = (196, 204, 132)   # sunlit yellow-green
WASH_MID = (160, 180, 104)     # meadow green
WASH_DARK = (118, 146, 82)     # shade green
BLADE_DARK = (88, 116, 62)     # blades in shade
BLADE_LIGHT = (226, 222, 150)  # sunlit straw highlights
INK = (62, 58, 40)             # thin dark-brown ink


def wrap_noise(rng, cells, size=SIZE, rows=None):
    """Smooth random values that repeat at the edges (seamless).
    rows > cells makes the blotches wide and flat, like sideways brush strokes."""
    rows = rows or cells
    grid = rng.random((rows, cells))
    # repeat the grid three times each way, blow it up smoothly, keep the middle
    big = np.tile(grid, (3, 3))
    img = Image.fromarray((big * 255).astype("uint8"), "L")
    img = img.resize((size * 3, size * 3), Image.BICUBIC)
    img = img.filter(ImageFilter.GaussianBlur(size / rows / 2))
    return np.asarray(img, dtype=np.float32)[size:size * 2, size:size * 2] / 255


def wrap_blur(img, radius):
    """Blur that wraps around the edges, so blurring never makes a seam."""
    w, h = img.size
    big = Image.new(img.mode, (w * 3, h * 3))
    for dx in range(3):
        for dy in range(3):
            big.paste(img, (dx * w, dy * h))
    big = big.filter(ImageFilter.GaussianBlur(radius))
    return big.crop((w, h, w * 2, h * 2))


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def washes(rng, seed_shift, tall):
    """The base: soft watercolour washes in three greens, with pooled edges."""
    n1 = wrap_noise(rng, 3, rows=7)
    n2 = wrap_noise(rng, 6, rows=14)
    # washes stretched sideways, like Gemini's horizontal brush bands
    n = 0.65 * n1 + 0.35 * n2
    n = (n - n.min()) / (n.max() - n.min())
    light = np.array(WASH_LIGHT, np.float32)
    mid = np.array(WASH_MID, np.float32)
    dark = np.array(WASH_DARK, np.float32)
    if not tall:   # mown grass: lighter and more even
        dark = mid * 0.6 + dark * 0.4
    # step the noise into a few flat bands (flat watercolour, not a smooth gradient)
    bands = np.floor(n * 4) / 3
    t = 0.3 + 0.45 * (0.5 * bands + 0.5 * n)   # gentle contrast: no big bright patches
    rgb = np.where(t[..., None] < 0.5,
                   dark + (mid - dark) * (t[..., None] / 0.5),
                   mid + (light - mid) * ((t[..., None] - 0.5) / 0.5))
    # watercolour pools darker at the edge of each band
    edge = np.abs(np.roll(bands, 2, axis=0) - bands) + np.abs(np.roll(bands, 2, axis=1) - bands)
    edge = np.asarray(wrap_blur(Image.fromarray((np.clip(edge, 0, 1) * 255).astype("uint8")), 2),
                      np.float32) / 255
    rgb = rgb * (1 - 0.12 * edge[..., None])
    # paper grain: fine speckle, wraps because it's per pixel
    grain = rng.random((SIZE, SIZE)).astype(np.float32)
    grain = np.asarray(wrap_blur(Image.fromarray((grain * 255).astype("uint8")), 0.8), np.float32) / 255
    rgb = rgb * (0.95 + 0.1 * grain[..., None])
    return Image.fromarray(np.clip(rgb, 0, 255).astype("uint8"), "RGB")


def wrapped(draw_fn):
    """Call draw_fn(dx, dy) for the 9 copies around the tile, so shapes that
    cross an edge come back in on the other side."""
    for dx in (-SIZE, 0, SIZE):
        for dy in (-SIZE, 0, SIZE):
            draw_fn(dx, dy)


def blade(draw, x, y, length, lean, width, colour, dx, dy):
    """One tapered, gently curved grass blade growing up from (x, y)."""
    steps = 6
    pts = []
    for i in range(steps + 1):
        t = i / steps
        bx = x + lean * length * t * t        # curves more near the tip
        by = y - length * t
        pts.append((bx + dx, by + dy, width * (1 - t) + 0.6))
    for i in range(steps):
        x0, y0, w0 = pts[i]
        x1, y1, w1 = pts[i + 1]
        draw.line((x0, y0, x1, y1), fill=colour, width=max(1, int(round((w0 + w1) / 2))))


def clump(draw, rng, x, y, size, shade, ink):
    """A tuft of blades fanning out from one root."""
    count = rng.randint(5, 8)
    for _ in range(count):
        length = size * rng.uniform(0.55, 1.0)
        lean = rng.uniform(-0.5, 0.6)          # light from the upper left: lean a bit right
        colour = mix(BLADE_DARK, WASH_MID, rng.uniform(0, 0.5)) if shade else \
            mix(WASH_MID, BLADE_LIGHT, rng.uniform(0.3, 0.9))
        ox = rng.uniform(-size * 0.3, size * 0.3)
        wrapped(lambda dx, dy: blade(draw, x + ox, y, length, lean, size / 9, colour, dx, dy))
    if ink:
        for _ in range(rng.randint(2, 4)):
            length = size * rng.uniform(0.6, 1.05)
            lean = rng.uniform(-0.4, 0.5)
            ox = rng.uniform(-size * 0.1, size * 0.1)
            wrapped(lambda dx, dy: blade(draw, x + ox, y, length, lean, 4, INK + (200,), dx, dy))


def tall_grass(seed):
    rng_np = np.random.default_rng(seed)
    rng = random.Random(seed)
    img = washes(rng_np, seed, tall=True).convert("RGBA")
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    # back to front (top to bottom) so lower clumps overlap higher ones
    # The whole square shrinks into one 64x32 diamond in the game (8x smaller),
    # so blades must be big here to still read as grass there.
    spots = [(rng.uniform(0, SIZE), rng.uniform(0, SIZE)) for _ in range(30)]
    for x, y in sorted(spots, key=lambda p: p[1]):
        size = rng.uniform(120, 190)
        clump(draw, rng, x, y, size, shade=True, ink=rng.random() < 0.2)
        clump(draw, rng, x + rng.uniform(-6, 6), y + 3, size * 0.7, shade=False, ink=False)
    # a soft touch of blur so the blades sit in the paint, not on it
    layer = wrap_blur(layer, 1.5)
    img = Image.alpha_composite(img, layer)
    return img.convert("RGB")


def short_grass(seed):
    rng_np = np.random.default_rng(seed)
    rng = random.Random(seed)
    img = washes(rng_np, seed, tall=False).convert("RGBA")
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    # mown lawn: many tiny ticks of blades, a few ink flecks
    for _ in range(900):
        x, y = rng.uniform(0, SIZE), rng.uniform(0, SIZE)
        length = rng.uniform(4, 9)
        lean = rng.uniform(-0.6, 0.6)
        colour = mix(BLADE_DARK, BLADE_LIGHT, rng.uniform(0.2, 0.85)) + (170,)
        wrapped(lambda dx, dy: blade(draw, x, y, length, lean, 1.6, colour, dx, dy))
    for _ in range(60):
        x, y = rng.uniform(0, SIZE), rng.uniform(0, SIZE)
        wrapped(lambda dx, dy: blade(draw, x, y, rng.uniform(5, 9), rng.uniform(-0.5, 0.5), 1, INK + (150,), dx, dy))
    layer = wrap_blur(layer, 0.5)
    img = Image.alpha_composite(img, layer)
    return img.convert("RGB")


# ------------------------------------------------------------------ iso grass
# The flat squares above get laid flat and turned 45 degrees by
# make_painted_ground.py, so their blades end up lying down and shrunk 8x:
# they read as noise in the game. This version is painted straight in screen
# space, standing up, at the size the game shows it.
#
# It is painted 4x the game's 2x size (a tile's diamond is 128x64 here) on a
# 256x128 picture that repeats the way the tile grid does: every two tiles
# along either grid direction. So the picture repeats every 256 across and
# 128 down, and also every (128, 64). A tile's grid position (col % 2,
# row % 2) says which part of it the tile shows (4 parts, 4 ground cells), so
# neighbouring tiles always join exactly and the pattern only repeats every
# second tile.
ISO_W, ISO_H = 256, 128


def iso_wrapped(draw_fn):
    """Call draw_fn(dx, dy) for every copy of a shape that can touch the picture."""
    for sx, sy in ((0, 0), (128, 64)):
        for dx in (-ISO_W, 0, ISO_W):
            for dy in (-ISO_H, 0, ISO_H):
                draw_fn(sx + dx, sy + dy)


def iso_blur(img, radius):
    w, h = img.size
    big = Image.new(img.mode, (w * 3, h * 3))
    for i in range(3):
        for j in range(3):
            big.paste(img, (i * w, j * h))
    return big.filter(ImageFilter.GaussianBlur(radius)).crop((w, h, w * 2, h * 2))


def tall_grass_iso(seed=7):
    rng = random.Random(seed)
    img = Image.new("RGB", (ISO_W, ISO_H), WASH_MID)
    draw = ImageDraw.Draw(img)
    # soft watercolour washes: wide, flat blotches of three greens
    for _ in range(26):
        x, y = rng.uniform(0, ISO_W), rng.uniform(0, ISO_H)
        rx, ry = rng.uniform(25, 60), rng.uniform(8, 18)
        colour = mix(WASH_DARK, WASH_LIGHT, rng.choice((0.15, 0.4, 0.75)))
        iso_wrapped(lambda dx, dy: draw.ellipse((x + dx - rx, y + dy - ry, x + dx + rx, y + dy + ry), fill=colour))
    img = iso_blur(img, 6)
    # paper grain
    grain = np.asarray(img, np.float32) * (0.96 + 0.08 * np.random.default_rng(seed).random((ISO_H, ISO_W, 1)))
    img = Image.fromarray(np.clip(grain, 0, 255).astype("uint8"), "RGB").convert("RGBA")
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d2 = ImageDraw.Draw(layer)
    # standing tufts, back (top) to front (bottom), dark ones first then sunlit tips
    tufts = sorted(((rng.uniform(0, ISO_W), rng.uniform(0, ISO_H)) for _ in range(44)), key=lambda p: p[1])
    for x, y in tufts:
        size = rng.uniform(14, 26)
        for k in range(rng.randint(4, 7)):
            length = size * rng.uniform(0.6, 1.0)
            lean = rng.uniform(-0.6, 0.6)
            ox = rng.uniform(-size * 0.35, size * 0.35)
            shade = k < 3
            colour = mix(BLADE_DARK, WASH_MID, rng.uniform(0, 0.4)) if shade else \
                mix(WASH_MID, BLADE_LIGHT, rng.uniform(0.2, 0.55))
            iso_wrapped(lambda dx, dy: blade(d2, x + ox, y, length, lean, 3.2, colour + (255,), dx, dy))
        if rng.random() < 0.3:   # a thin ink blade now and then
            length, lean, ox = size * 1.05, rng.uniform(-0.4, 0.5), rng.uniform(-4, 4)
            iso_wrapped(lambda dx, dy: blade(d2, x + ox, y, length, lean, 1.3, INK + (190,), dx, dy))
    layer = iso_blur(layer, 0.5)
    return Image.alpha_composite(img, layer).convert("RGB")


def main():
    os.makedirs(OUT, exist_ok=True)
    for i in range(1, 5):
        tall_grass(100 + i).save(os.path.join(OUT, "tall_grass_%d.png" % i))
    for i in range(1, 3):
        short_grass(200 + i).save(os.path.join(OUT, "short_grass_%d.png" % i))
    tall_grass_iso().save(os.path.join(OUT, "tall_grass_iso.png"))
    print("wrote 4 tall and 2 short grass textures to", OUT)


if __name__ == "__main__":
    main()
