#!/usr/bin/env python3
"""Make the winter ground: snow laid over each painted ground picture.

    python3 tools/make_snow_ground.py

The snow is Hans's Gemini painting (art_raw/ground/snow.png, cut from the
2026-12-22 ground sheet). Grass disappears under it, with straw poking
through where it was long; earth, paths and stone keep their own painting and
only get drifts, so beds, paths and streets still read at a glance.
Reads and writes assets/sprites/painted/ground_world/ (run tools/make_painted_ground.py
and tools/make_mountain_ground.py first if those grounds changed). Which cell
uses which picture in winter: data/painted.lua groundWinter.
"""
import os

import numpy as np
from PIL import Image

import make_painted_ground as gp

TILES = 8            # the plain snow repeats every 8 tiles, so its drifts don't look stamped

# ground -> how much of it the snow covers (0 to 1), and whether its dark
# strokes (stalks, twigs) poke through
DRIFTS = {
    "tall_grass": (0.86, True), "meadow": (0.88, True), "dry_field": (0.72, True), "forest_floor": (0.74, True),
    "dirt_path": (0.30, False), "packed_soil": (0.40, False), "loose_soil": (0.22, False), "raked_bed": (0.20, False),
    "cobbles": (0.26, False), "slabs": (0.24, False),
    "limestone": (0.42, False), "rock": (0.42, False), "sand": (0.60, False),
}
# Paths and paving repeat every TILES tiles here, or the same puddle of snow
# would show at every second stone.
WIDE = ("dirt_path", "packed_soil", "cobbles", "slabs")


def snow_square(size):
    with Image.open(os.path.join(gp.RAW, "snow.png")) as im:
        a = np.asarray(gp.tileable_soft(im.convert("RGB").resize((size, size), Image.Resampling.LANCZOS)), np.float32)
    # a little off white, so hills lit by the sun still have room to be brighter
    return a * 0.93


def noise(w, h, seed):
    """Seamless blobs for the drifts, squashed flat like the ground."""
    n = gp.smooth_noise(w, max(3, w // 32), seed) + 0.45 * gp.smooth_noise(w, max(6, w // 12), seed + 1)
    tall = Image.fromarray(n.astype(np.float32), "F")
    big = Image.new("F", (w, w * 3))
    for i in range(3):
        big.paste(tall, (0, i * w))
    return np.asarray(big.resize((w, h * 3), Image.Resampling.LANCZOS), np.float32)[h:2 * h]


def save(a, name):
    Image.fromarray(np.clip(a + 0.5, 0, 255).astype(np.uint8), "RGB").save(os.path.join(gp.WORLD_DIR, name + ".png"))


def main():
    square = Image.fromarray(np.clip(snow_square(512), 0, 255).astype(np.uint8), "RGB")
    save(np.asarray(gp.world_texture(square, TILES), np.float32), "snow")
    for i, (name, (cover, stalks)) in enumerate(sorted(DRIFTS.items())):
        with Image.open(os.path.join(gp.WORLD_DIR, name + ".png")) as im:
            ground = np.asarray(im.convert("RGB"), np.float32)
        if name in WIDE:                                               # lay the ground out again until it's TILES wide
            k = TILES * 64 // ground.shape[1]
            ground = np.tile(ground, (k, k, 1))
        h, w = ground.shape[:2]
        snow = np.asarray(gp.wrap_resize(square, (w, h)), np.float32)
        n = noise(w, h, 20 + i * 3)
        edge = np.quantile(n, 1 - cover)
        k = np.clip((n - edge) / 0.16 + 0.5, 0, 1)[..., None]         # 1 = under snow
        grey = ground.mean(-1, keepdims=True)
        ground = grey + (ground - grey) * 0.7                          # winter earth: duller and a touch cooler
        if stalks:                                                      # green goes to straw
            ground = grey * np.array((1.12, 1.0, 0.80), np.float32) * 0.95
            dark = np.clip((np.quantile(grey, 0.12) - grey) / 10, 0, 1)
            k = k * (1 - 0.55 * dark)
        rim = np.clip(1 - np.abs(k - 0.5) * 2, 0, 1) * 0.10            # a soft shade where a drift ends
        save((ground * (1 - k) + snow * k) * (1 - rim), name + "_snow")


main()
