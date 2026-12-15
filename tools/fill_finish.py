#!/usr/bin/env python3
"""Turn ComfyUI's painted-in pictures back into see-through cut-outs.

    python3 tools/fill_finish.py

For each art_raw/fill/<name>_out.png: keep the original painting outside the
mask, ComfyUI's paint inside it, cut the whole piece again with rembg, and
write art_raw/town_seasons/<name>_filled.png (the original stays as is).
"""
import os
import sys

import numpy as np
from PIL import Image
from rembg import new_session, remove

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from town_season_cutouts import clean  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FILL = os.path.join(ROOT, "art_raw", "fill")
OUT = os.path.join(ROOT, "art_raw", "town_seasons")


def main():
    session = new_session("isnet-general-use")
    for f in sorted(os.listdir(FILL)):
        if not f.endswith("_out.png"):
            continue
        name = f[:-8]
        before = np.array(Image.open(os.path.join(FILL, name + "_in.png")).convert("RGB"))
        mask = np.array(Image.open(os.path.join(FILL, name + "_mask.png")).convert("L")) > 128
        after = Image.open(os.path.join(FILL, f)).convert("RGB").resize(before.shape[1::-1])
        mixed = np.where(mask[..., None], np.array(after), before).astype(np.uint8)
        cut = np.array(remove(Image.fromarray(mixed), session=session))
        cut[..., 3] = clean(cut[..., 3])
        cut[..., :3] = mixed
        Image.fromarray(cut).save(os.path.join(OUT, name + "_filled.png"))
        print(name)


if __name__ == "__main__":
    main()
