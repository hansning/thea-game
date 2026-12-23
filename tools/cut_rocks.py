#!/usr/bin/env python3
"""Cuts the rocks and creek pieces out of Gemini's sheets into art_raw/rocks/ (run once per new
sheet): python3 tools/cut_rocks.py <creek sheet.jpeg> <rocks_logs.webp> <shoreline_props.webp>
Light grey or see-through behind them; each piece keeps its own size. tools/make_cave.py and
tools/make_rocks.py build the game's pictures from these."""
import sys
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

OUT = "art_raw/rocks/"
CREEK = ["waterfall", "rocks_in_water", "stone_in_water", "log", "cattails_1", "cattails_2", "lily_flower",
         "lily_pads", "ledge", "mossy_rocks", "fern", "stump"]


def clear_grey(im):
    """The plain grey behind a piece goes see-through, from the outside in (grey inside a rock stays)."""
    a = np.asarray(im.convert("RGB")).astype(np.int16)
    back = np.median(np.concatenate([a[:8].reshape(-1, 3), a[-8:].reshape(-1, 3)]), axis=0)
    like = np.abs(a - back).max(axis=2) < 16
    lab, _ = ndimage.label(like)
    edge = set(lab[0]) | set(lab[-1]) | set(lab[:, 0]) | set(lab[:, -1])
    edge.discard(0)
    solid = ~np.isin(lab, list(edge))
    solid = ndimage.binary_erosion(solid, iterations=1)
    alpha = Image.fromarray((solid * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8))
    im = im.convert("RGBA")
    im.putalpha(alpha)
    return im


def pieces(im, gap):
    """The separate things on a sheet, in reading order."""
    solid = np.asarray(im.getchannel("A")) > 60
    lab, n = ndimage.label(ndimage.binary_dilation(solid, iterations=gap))
    boxes = [(s[1].start, s[0].start, s[1].stop, s[0].stop) for s in ndimage.find_objects(lab)]
    boxes = [b for b in boxes if (b[2] - b[0]) * (b[3] - b[1]) > 8000]
    boxes.sort(key=lambda b: ((b[1] + b[3]) // 2 // (im.height // 3), b[0]))
    out = []
    for b in boxes:
        c = im.crop(b)
        out.append(c.crop(c.getbbox()))
    return out


creek = pieces(clear_grey(Image.open(sys.argv[1])), 6)
print(len(creek), "creek pieces")
for name, p in zip(CREEK, creek):
    if name in ("waterfall", "rocks_in_water", "stone_in_water", "ledge", "mossy_rocks", "fern"):
        p.thumbnail((320, 320), Image.LANCZOS)
        p.save(OUT + name + ".png")
for sheet, names in ((sys.argv[2], ["pale_rocks", "mossy_boulder"]), (sys.argv[3], [None, "cairn"])):
    for name, p in zip(names, pieces(Image.open(sheet).convert("RGBA"), 6)):
        if name:
            p.thumbnail((320, 320), Image.LANCZOS)
            p.save(OUT + name + ".png")
