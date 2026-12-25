#!/usr/bin/env python3
"""Thin and lighten the dark ink outlines in a painting (Hans, 2026-12-25:
the tool shed's lines and the burnt barn's foundation were too thick and dark).

A pixel much darker than the paint around it (a median of the nearby
pixels) is part of a line: it's moved part of the way toward that
surrounding paint. Wide dark areas (a charred post, a shadow) are their own
surroundings, so they stay dark; only the thin lines fade.

Run once per picture (it changes the file in place; git keeps the old one):
  python3 tools/soften_lines.py [--amount 0.55] [--size 7] picture.png ...
"""
import argparse
import numpy as np
from PIL import Image, ImageFilter


def soften(path, amount, size, gap):
    img = Image.open(path).convert("RGBA")
    rgb = img.convert("RGB")
    around = np.asarray(rgb.filter(ImageFilter.MedianFilter(size)), dtype=np.int16)
    px = np.asarray(rgb, dtype=np.int16)
    luma = lambda a: a[..., 0] * 0.3 + a[..., 1] * 0.59 + a[..., 2] * 0.11
    dark = luma(around) - luma(px)                      # how much darker than around it
    # 0 below the gap, rising to the full amount 40 levels past it
    w = np.clip((dark - gap) / 40.0, 0, 1) * amount
    out = px + (around - px) * w[..., None]
    alpha = np.asarray(img)[..., 3:4]
    Image.fromarray(np.concatenate([np.clip(out, 0, 255).astype(np.uint8), alpha], axis=2), "RGBA").save(path)
    print("softened", path)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("files", nargs="+")
    ap.add_argument("--amount", type=float, default=0.55)
    ap.add_argument("--size", type=int, default=7)
    ap.add_argument("--gap", type=float, default=18)
    a = ap.parse_args()
    for f in a.files:
        soften(f, a.amount, a.size, a.gap)


if __name__ == "__main__":
    main()
