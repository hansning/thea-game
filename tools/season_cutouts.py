#!/usr/bin/env python3
"""Cut the farmstead's pieces out of Gemini's four season paintings.

Gemini repainted ChatGPT's farmstead target in summer, winter, spring and
autumn (Hans, 2026-12-15) with the exact same layout at 2048 px, so the
outlines in tools/target_cutouts.py (drawn on the 1254 px target) fit them
scaled up. Writes art_raw/seasons/<piece>_<season>.png.
Run: python3 tools/season_cutouts.py   (needs Pillow, numpy, scipy)
"""
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import target_cutouts as tc

ROOT = tc.ROOT
OUT = os.path.join(ROOT, "art_raw", "seasons")
SEASONS = ("spring", "summer", "autumn", "winter")


def main():
    os.makedirs(OUT, exist_ok=True)
    for season in SEASONS:
        with Image.open(os.path.join(ROOT, "art_raw", "refs", "seasons", f"farmstead_{season}.jpg")) as im:
            picture = im.convert("RGB")
        k = picture.width / 1254
        for name, (how, points, holes) in tc.PIECES.items():
            if not name.startswith("t_"):
                continue
            # tree colours change with the season: keep the whole outline then
            if how == "leaf" and season != "autumn":
                how = "cut"
            pts = [(x * k, y * k) for x, y in points]
            hs = [[(x * k, y * k) for x, y in hole] for hole in holes]
            piece = tc.cut(name, how, pts, hs, {"farmstead": picture})
            piece.save(os.path.join(OUT, f"{name[2:]}_{season}.png"))
        print(season, "done")


if __name__ == "__main__":
    main()
