#!/usr/bin/env python3
"""Where the head is in every outfit, compared with the everyday one.

Hair and hats are fitted to the everyday outfit (tools/fit_hair.py, tools/fit_hats.py).
In a few poses other outfits were painted with the head somewhere else: when the arms go
up, seen from behind, some raise them to the left. This finds how far each head is off, and
the game moves the hair and hat by that much (sprites.wear). Run it again after adding an
outfit (tools/pack_hero_looks.py). Writes data/head_spots.lua.

    python3 tools/head_spots.py      # needs Pillow, numpy, scipy
"""
import os
import re
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image

from fit_hats import BROW, LOOKS, POSES, ROOT, all_moves, frame, solid

RAW = os.path.join(ROOT, "art_raw/looks")


def spots(job):
    name, moves = job
    who = name[:4]
    first = Image.open(os.path.join(LOOKS, who + "_everyday.png")).convert("RGBA")
    folder = LOOKS if os.path.exists(os.path.join(LOOKS, name + ".png")) else RAW
    sheet = Image.open(os.path.join(folder, name + ".png")).convert("RGBA")
    rows = []
    for row in range(2):
        out = []
        for col in range(POSES):
            dx, dy, _ = moves[row][col]
            x, y = BROW[who][row][0] + dx, BROW[who][row][1] + dy
            pad = 40
            a = np.pad(solid(frame(first, row, col)), ((pad, pad), (pad, pad), (0, 0)), constant_values=128)
            b = np.pad(solid(frame(sheet, row, col)), ((pad, pad), (pad, pad), (0, 0)), constant_values=128)
            box = np.s_[y - 10 + pad:y + 12 + pad, x - 9 + pad:x + 12 + pad]
            best = None
            if np.array(frame(sheet, row, col))[..., 3].max() > 0:
                for sy in range(-14, 15):
                    for sx in range(-22, 23):
                        there = np.s_[box[0].start + sy:box[0].stop + sy, box[1].start + sx:box[1].stop + sx]
                        d = np.minimum(np.abs(a[box] - b[there]).mean(-1), 80).mean() + 0.05 * (abs(sx) + abs(sy))
                        if best is None or d < best[0]:
                            best = (d, sx, sy)
            out.append(best[1:] if best else (0, 0))
        rows.append(out)
    return name, rows


def read():
    """data/head_spots.lua again: name -> [front row, back row] of (right, down)."""
    found = {}
    for line in open(os.path.join(ROOT, "data/head_spots.lua")):
        name = re.match(r"  (\w+) = ", line)
        if name:
            pairs = [(int(x), int(y)) for x, y in re.findall(r"\{(-?\d+),(-?\d+)\}", line)]
            found[name[1]] = [pairs[:POSES], pairs[POSES:]]
    return found


def main():
    names = sorted({f[:-4] for d in (LOOKS, RAW) for f in os.listdir(d) if f[:5] in ("thea_", "theo_") and f.endswith(".png")})
    with ProcessPoolExecutor() as pool:
        moves = dict(zip(BROW, pool.map(all_moves, BROW)))
        found = list(pool.map(spots, [(n, moves[n[:4]]) for n in names]))
    with open(os.path.join(ROOT, "data/head_spots.lua"), "w") as f:
        f.write("-- data/head_spots.lua: made by tools/head_spots.py, don't edit by hand.\n"
                "-- How many pixels further right and down each outfit's head is than the everyday\n"
                "-- outfit's, for each pose: the front row, then the back row. Hair and hats move with it.\nreturn {\n")
        for name, rows in found:
            if any(p != (0, 0) for row in rows for p in row):
                f.write("  %s = { %s },\n" % (name, ", ".join("{ " + ", ".join("{%d,%d}" % p for p in row) + " }" for row in rows)))
        f.write("}\n")


if __name__ == "__main__":
    main()
