#!/usr/bin/env python3
"""More fine-line homes for Bramblewick (2026-12-23), made from two of Hans's
Gemini buildings: the white clapboard post office and the farmhouse.

Hans didn't want the storybook half-timbered houses in town any more, and the
new homes (Gemini batch 7) aren't painted yet. So this repaints the clapboard
walls, the front door and the roof of what we have, the way a street of real
wooden houses differs mostly by its paint. The windows, trim and lines stay.

Run from the repo folder: python3 tools/make_town_homes.py
It writes assets/sprites/painted/buildings/h_*.png (summer and _winter). Their
lines in data/building_art.lua and data/building_base.lua copy the originals'.
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = "assets/sprites/painted/buildings/"

# Corners measured by eye on the post office picture, enlarged 1.6 times
ZOOM = 1.6
WALLS = [[(46, 268), (172, 190), (326, 392), (326, 600), (46, 487)],
         [(356, 416), (672, 266), (672, 462), (356, 602)]]
KEEP = [[(55, 310), (132, 340), (132, 480), (53, 443)],            # windows and the door, with their frames
        [(136, 350), (234, 390), (232, 580), (138, 542)],
        [(238, 385), (316, 422), (316, 558), (236, 522)],
        [(404, 394), (478, 366), (483, 502), (404, 536)],
        [(550, 324), (625, 298), (629, 434), (552, 468)]]
DOOR = [[(154, 374), (218, 400), (218, 560), (154, 532)]]
ROOF = [[(176, 168), (532, 0), (716, 224), (352, 394)]]

# name: wall colour, door colour, roof colour (None = leave it as painted)
CLAPBOARD = {
    "h_sage":   ((186, 200, 168), (122, 62, 48), None),
    "h_blue":   ((166, 188, 200), (214, 176, 92), (118, 122, 130)),
    "h_butter": ((240, 214, 150), (72, 98, 84), (118, 122, 130)),
    "h_rose":   ((190, 106, 88), (232, 222, 200), None),
    "h_white":  (None, (156, 58, 46), (118, 122, 130)),
}
FARMHOUSE = {"h_farm_white": (238, 238, 232), "h_farm_sage": (190, 204, 172)}


def load(name):
    return Image.open(HERE + name + ".png").convert("RGBA")


def mask(size, shapes, holes=()):
    m = Image.new("L", size, 0)
    d = ImageDraw.Draw(m)
    for fill, group in ((255, shapes), (0, holes)):
        for shape in group:
            d.polygon([(x / ZOOM, y / ZOOM) for x, y in shape], fill=fill)
    return np.asarray(m.filter(ImageFilter.GaussianBlur(0.6)), float) / 255


def tint(rgb, where, colour, white):
    """Paint: the picture's light and dark, in a new colour. white = how bright bare paint is."""
    light = rgb.mean(axis=2, keepdims=True) / white
    painted = np.clip(light * np.array(colour, float), 0, 255)
    w = where[..., None]
    return rgb * (1 - w) + painted * w


def save(name, rgb, alpha):
    out = np.dstack([np.clip(rgb + 0.5, 0, 255), alpha]).astype("uint8")
    Image.fromarray(out, "RGBA").save(HERE + name + ".png", optimize=True)
    print(HERE + name + ".png")


for season in ("", "_winter"):
    a = np.asarray(load("t_post_office" + season), float)
    base, alpha = a[..., :3], a[..., 3]
    size = (a.shape[1], a.shape[0])
    snow = (base[..., 2] > base[..., 0] + 4) & (base.mean(axis=2) > 130) if season else np.zeros(alpha.shape, bool)
    walls = mask(size, WALLS, KEEP) * ~snow
    door = mask(size, DOOR) * (base[..., 2] > base[..., 0] + 8)
    roof = mask(size, ROOF) * (base.mean(axis=2) < (150 if season else 256)) * ~snow
    for name, (wall, paint, slate) in CLAPBOARD.items():
        rgb = base
        if wall: rgb = tint(rgb, walls, wall, 218)
        rgb = tint(rgb, door, paint, 118)
        if slate: rgb = tint(rgb, roof, slate, 108)
        save(name + season, rgb, alpha)

    a = np.asarray(load("farmhouse" + season), float)
    base, alpha = a[..., :3], a[..., 3]
    # the farmhouse's cream boards, by their colour (paler than the porch wood, warmer than snow)
    high, low = base.max(axis=2), base.min(axis=2)
    colourful = (high - low) / np.maximum(high, 1)
    boards = ((high > 178) & (colourful > 0.13) & (colourful < 0.36) & (base[..., 0] >= base[..., 2])).astype("uint8") * 255
    boards = np.asarray(Image.fromarray(boards).filter(ImageFilter.GaussianBlur(0.6)), float) / 255
    for name, wall in FARMHOUSE.items():
        save(name + season, tint(base, boards, wall, 212), alpha)
