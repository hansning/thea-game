#!/usr/bin/env python3
"""Pin the painted accessories onto Thea and Leo, in every pose.

Like tools/fit_hats.py: each is placed once on the standing picture, by hand, and goes with
the head as it moves and tilts. These take no hair away, so one picture per hero does for
every haircut. Reads art_raw/extras/, writes assets/sprites/painted/extras/<hero>_<name>.png
and shop.png (the little pictures, in the order of PINS).

    python3 tools/fit_extras.py [folder for a preview]      # needs Pillow, numpy
"""
import math
import os
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image, ImageOps

from fit_hats import BROW, FH, FW, LOOKS, POSES, ROOT, all_moves, frame, polygon

RAW = os.path.join(ROOT, "art_raw/extras")
OUT = os.path.join(ROOT, "assets/sprites/painted/extras")
# name -> front and back: picture, mirrored?, width in pixels, tilt (+ = anticlockwise), the spot in the
# picture (across, down), and where it goes, from the brow (right, down), for Thea and for Leo. None = not seen.
PINS = {
    "glasses":  (("glasses", True, 15, -4, 0.62, 0.55, (3, 4.5), (3, 4)), None),
    "necklace": (("necklace", True, 11, 0, 0.5, 0.0, (1, 13), (0.5, 14.5)), None),
    "scarf":    (("scarf", True, 17, 0, 0.55, 0.22, (1, 15.5), (0.5, 16.5)), ("scarf_back", False, 17, 0, 0.5, 0.4, (-1, 14), (-0.5, 15))),
    "earmuffs": (("earmuffs", True, 20, 0, 0.5, 0.02, (0, -8.5), (0, -8)), ("earmuffs", False, 20, 0, 0.5, 0.02, (-1, -9), (-1, -8.5))),
}
# the parts behind the head: the far earmuff (across, down the unmirrored picture)
BEHIND = {"earmuffs": [(0, .36), (.43, .36), (.43, 1), (0, 1)]}


def put(name, side, who, spot, turn):
    """The front layer and the part behind the head, for one picture."""
    pin = PINS[name][side]
    if not pin:
        return np.zeros((FH, FW, 4), "uint8"), np.zeros((FH, FW, 4), "uint8")
    file, mirror, width, tilt, ax, ay = pin[:6]
    right, down = pin[6 if who == "thea" else 7]
    a = np.array(Image.open(os.path.join(RAW, file + ".png")).convert("RGBA"))
    far = polygon((a.shape[1], a.shape[0]), BEHIND[name]) if name in BEHIND else np.zeros(a.shape[:2], bool)
    out, big = [], 4
    t = math.radians(turn)
    # the brow is in the middle of the page, so it all turns with the head
    for part in (~far, far):
        im = a.copy()
        im[~part] = 0
        im = Image.fromarray(im)
        im = ImageOps.mirror(im) if mirror else im
        im = im.resize((width * big, round(im.height * width * big / im.width)), Image.LANCZOS)
        page = Image.new("RGBA", (128 * big, 128 * big))
        c = 64 * big
        x, y = c + right * big, c + down * big
        page.paste(im, (round(x - ax * im.width), round(y - ay * im.height)))
        page = page.rotate(tilt, center=(x, y), resample=Image.BICUBIC).rotate(turn, center=(c, c), resample=Image.BICUBIC)
        whole = Image.new("RGBA", (FW, FH))
        whole.paste(page.resize((128, 128), Image.LANCZOS), (spot[0] - 64, spot[1] - 64))
        out.append(np.array(whole))
    return out


def fit(job):
    who, moves = job
    sheet = Image.open(os.path.join(LOOKS, who + "_everyday.png")).convert("RGBA")
    pictures = {}
    for name in PINS:
        page = Image.new("RGBA", (sheet.width, 2 * FH))
        for row in range(2):
            for col, (dx, dy, turn) in enumerate(moves[row]):
                front, far = put(name, row, who, (BROW[who][row][0] + dx, BROW[who][row][1] + dy), turn)
                far[np.array(frame(sheet, row, col))[..., 3] > 100] = 0
                page.paste(Image.alpha_composite(Image.fromarray(far), Image.fromarray(front)), (col * FW, row * FH))
        pictures[name] = page
    return who, pictures, sheet


def main():
    os.makedirs(OUT, exist_ok=True)
    shop = Image.new("RGBA", (48 * len(PINS), 50))
    for i, n in enumerate(PINS):
        im = Image.open(os.path.join(RAW, n + ".png")).convert("RGBA")
        im.thumbnail((40, 40), Image.LANCZOS)
        shop.paste(im, (i * 48 + (48 - im.width) // 2, 46 - im.height))
    shop.save(os.path.join(OUT, "shop.png"), optimize=True)
    rows = []
    with ProcessPoolExecutor() as pool:
        moves = dict(zip(BROW, pool.map(all_moves, BROW)))
        for who, pictures, sheet in pool.map(fit, moves.items()):
            for n, im in pictures.items():
                im.save(os.path.join(OUT, f"{who}_{n}.png"), optimize=True)
                rows.append(Image.alpha_composite(sheet, im))
    if len(sys.argv) > 1:
        page = Image.new("RGBA", (FW * POSES * 2, FH * len(rows)), (218, 225, 205, 255))
        for i, im in enumerate(rows):
            for r in range(2):
                page.alpha_composite(im.crop((0, r * FH, FW * POSES, (r + 1) * FH)), (r * FW * POSES, i * FH))
        page.convert("RGB").save(os.path.join(sys.argv[1], "extras.png"))


if __name__ == "__main__":
    main()
