#!/usr/bin/env python3
"""Cut buildings and props out of Gemini's town paintings, in every season.

    python3 tools/town_season_cutouts.py [piece ...]

Gemini painted two town scenes (the square, the harbour), each in several
seasons with the same layout (art_raw/refs/town_seasons/<scene>_<season>.jpg,
2048 px, checked to line up exactly). Each piece below is a box in those
pictures; rembg (a free local background remover, model isnet-general-use)
finds the thing in the box, we keep its biggest patch and fill small holes,
and write art_raw/town_seasons/<piece>_<season>.png with a see-through
background. Pieces partly hidden by trees or neighbours come out with that
part missing or attached: check the contact sheet before packing.
Needs: pip install rembg onnxruntime scipy pillow numpy.
"""
import os
import sys

import numpy as np
from PIL import Image
from rembg import new_session, remove
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REFS = os.path.join(ROOT, "art_raw", "refs", "town_seasons")
OUT = os.path.join(ROOT, "art_raw", "town_seasons")

SEASONS = {
    "square": ["spring", "summer", "autumn", "winter"],
    "harbour": ["spring", "summer", "lateSummer", "autumn", "winter"],
    "woods": ["spring", "summer", "autumn", "winter"],   # the creek woods (wild areas)
}

# piece -> (scene, box left, top, right, bottom) in the 2048 px pictures
PIECES = {
    # the square (the harbour picture shares its top-left corner)
    "town_hall": ("square", 1020, 110, 1532, 790),
    "inn_balcony": ("square", 1390, 575, 1800, 1005),
    "apothecary": ("square", 1380, 1230, 1960, 1820),
    "yellow_house": ("square", 270, 1300, 830, 1880),
    "general_store": ("square", 30, 730, 560, 1240),
    "shop_row": ("square", 380, 570, 1010, 1010),
    "green_house": ("square", 5, 480, 355, 780),
    "red_cottage": ("square", 240, 160, 480, 425),
    "porch_cottage": ("square", 640, 215, 960, 530),
    "well_pavilion": ("square", 945, 990, 1280, 1330),
    "fountain": ("square", 800, 1200, 1040, 1440),
    "cart": ("square", 1319, 1099, 1480, 1210),
    "notice_board": ("square", 1334, 1204, 1464, 1374),
    "bench": ("square", 1134, 1389, 1249, 1494),
    "lamp_post": ("square", 625, 1144, 690, 1354),
    # the harbour
    "stone_houses": ("harbour", 1065, 310, 1810, 810),
    "stone_well": ("harbour", 1165, 740, 1300, 930),
    "boathouse": ("harbour", 1400, 780, 1780, 1140),
    "fish_shed": ("harbour", 550, 1130, 1045, 1545),
    "sailboat": ("harbour", 1679, 1119, 1974, 1474),
    "rowboat": ("harbour", 1464, 1444, 1679, 1589),
    "rowboat_2": ("harbour", 1124, 1559, 1354, 1714),
    "hand_cart": ("harbour", 1285, 915, 1415, 1032),
    # the creek woods (its trees, rocks and waterfall are too crowded to cut)
    "w_bridge": ("woods", 345, 1135, 805, 1345),
    "w_fox": ("woods", 155, 1470, 400, 1630),
    "w_deer": ("woods", 1495, 525, 1700, 740),
    "w_rabbit": ("woods", 1475, 1325, 1605, 1450),
    "w_log": ("woods", 1380, 865, 1680, 1030),
    "w_pine_front": ("woods", 900, 1240, 1340, 1920),
}

# rembg misses some pieces in some seasons; the layout is identical, so those
# borrow the outline found in a season where it worked (winter also keeps its
# own outline, for the snow on top)
MASK_FROM = {"green_house": "autumn", "general_store": "summer", "boathouse": "summer",
             "w_bridge": "winter", "w_log": "summer", "w_pine_front": "spring"}


def clean(alpha):
    """Keep the biggest solid patch of the mask and fill holes inside it."""
    solid = alpha > 128
    labels, n = ndimage.label(solid)
    if n == 0:
        return alpha
    sizes = ndimage.sum(solid, labels, range(1, n + 1))
    keep = labels == (int(np.argmax(sizes)) + 1)
    # fill only small holes (specks inside a wall), not the real gaps
    # between a sail and its mast, which rembg leaves black and see-through
    holes, nh = ndimage.label(ndimage.binary_fill_holes(keep) & ~keep)
    if nh:
        hsizes = ndimage.sum(holes > 0, holes, range(1, nh + 1))
        small = np.isin(holes, 1 + np.flatnonzero(hsizes < 300))
        keep = keep | small
    # soft edge: keep rembg's own edge values just around the patch
    near = ndimage.binary_dilation(keep, iterations=2)
    out = np.where(keep, 255, np.where(near, alpha, 0))
    return out.astype(np.uint8)


def main():
    wanted = sys.argv[1:] or list(PIECES)
    os.makedirs(OUT, exist_ok=True)
    session = new_session("isnet-general-use")
    pictures = {}
    for name in wanted:
        scene, *box = PIECES[name]
        borrowed = None
        seasons = SEASONS[scene]
        if name in MASK_FROM:   # do the season with the good outline first
            seasons = [MASK_FROM[name]] + [s for s in seasons if s != MASK_FROM[name]]
        for season in seasons:
            key = (scene, season)
            if key not in pictures:
                pictures[key] = Image.open(os.path.join(REFS, f"{scene}_{season}.jpg")).convert("RGB")
            crop = pictures[key].crop(tuple(box))
            cut = np.array(remove(crop, session=session))
            cut[..., 3] = clean(cut[..., 3])
            if name in MASK_FROM:
                if borrowed is None:
                    borrowed = cut[..., 3].copy()
                else:
                    own = cut[..., 3] if season == "winter" else 0
                    cut[..., 3] = np.maximum(borrowed, own)
                    cut[..., :3] = np.array(crop)   # rembg blanks what it dropped
            Image.fromarray(cut).save(os.path.join(OUT, f"{name}_{season}.png"))
        print(name, "done")


if __name__ == "__main__":
    main()
