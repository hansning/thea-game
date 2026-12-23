#!/usr/bin/env python3
"""Cut the beach's stones out of Hans's Gemini sheets (batch 13).

    python3 tools/cut_beach_stones.py /mnt/project-files/thea/gemini-art/batch13

Writes art_raw/ready/beach_stones.png, one stone per 128x128 square, standing on
the square's bottom edge. tools/paint_shore.py paints them into the shore, so
the game itself never loads this sheet.
"""
import glob, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# (sheet, box on the sheet, width in the painting: a tile is 64 wide)
STONES = [
    ("01", (1559, 694, 682, 394), 116),      # 0-3: flat slabs, for the fossils
    ("02", (100, 205, 430, 248), 88),
    ("02", (623, 664, 512, 352), 100),
    ("03", (1625, 324, 533, 312), 108),
    ("02", (1822, 195, 411, 265), 62),       # 4: loose stones
    ("01", (186, 1200, 581, 408), 84),       # 5-8: boulders, for the shallows
    ("01", (983, 1264, 482, 328), 80),
    ("01", (1714, 1309, 370, 256), 70),
    ("02", (670, 172, 428, 306), 78),
]
out = Image.new("RGBA", (128 * len(STONES), 128))
for n, (sheet, (x, y, w, h), wide) in enumerate(STONES):
    a = np.asarray(Image.open(glob.glob(os.path.join(sys.argv[1], sheet + "_*"))[0]).convert("RGB"), np.float32)
    paper = np.median(a[:40].reshape(-1, 3), 0)
    a = a[y - 12:y + h + 12, x - 12:x + w + 12]
    parts, _ = nd.label(np.abs(a - paper).max(-1) < 14)
    solid = nd.binary_opening(parts != parts[2, 2], iterations=3)       # (this drops the thin ripple lines)
    solid = nd.binary_erosion(solid, iterations=1)
    alpha = nd.gaussian_filter(solid.astype(np.float32), 1) * 255
    # (clear dots take the nearest stone's colour, so shrinking leaves no grey rim)
    near = nd.distance_transform_edt(~solid, return_indices=True)[1]
    im = Image.fromarray(np.dstack([a[near[0], near[1]], alpha]).astype(np.uint8), "RGBA")
    im = im.crop(im.getchannel("A").getbbox())
    im = im.resize((wide, round(im.height * wide / im.width)), Image.LANCZOS)
    out.paste(im, (128 * n + (128 - wide) // 2, 128 - im.height))
out.save(os.path.join(ROOT, "art_raw", "ready", "beach_stones.png"))
