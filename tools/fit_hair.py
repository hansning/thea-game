#!/usr/bin/env python3
"""Fit the painted haircuts onto Thea and Leo, in every pose.

The heroes' heads are the same drawing in every outfit and pose, only moved and tilted.
So one painted head (from the front and from behind) can go over the old one everywhere.
Each painting shows the hero from the chest up: the shirt is cut away, and the head is
placed by the top and the right edge of its hair (SIZE and EDGE below).

Reads art_raw/hair/<hero>_<cut>.png and _back.png, and _run / _run_back for hair that
streams out behind (used in the running picture). Writes:
  assets/sprites/painted/hair/<hero>_<cut>.png       the new head, laid over the clothes
  assets/sprites/painted/hair/<hero>_<cut>_cut.png   see-through where the old head was
  assets/sprites/masks/hair/<hero>_<cut>.png         red = hair, green = skin (to recolour)
Then run tools/fit_hats.py, which fits the hats over every haircut.

    python3 tools/fit_hair.py [folder for a preview]      # needs Pillow, numpy, scipy
"""
import math
import os
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image
from scipy import ndimage as nd

import fit_hats as hats
import head_spots
from fit_hats import BROW, FH, FW, LOOKS, MASKS, OUTLINE, POSES, ROOT, frame

RAW = os.path.join(ROOT, "art_raw/hair")
OUT = os.path.join(ROOT, "assets/sprites/painted/hair")
OUT_MASKS = os.path.join(ROOT, "assets/sprites/masks/hair")
CHIN = (13.5, 12)          # skin further below the brow than this stays the outfit's own: front, back
# game pixels per painted pixel (found by matching each face with the standing picture)
SIZE = {"low_ponytail": 0.054, "low_ponytail_run": 0.063, "bob": 0.049, "braid": 0.069, "braid_run": 0.070,
        "pixie": 0.070, "side_part": 0.050, "curls": 0.050}
# where the hair's right edge and top go in the standing picture, from the front and from behind
EDGE = {"thea": ((59.3, 11.2), (58.4, 9.4)), "theo": ((57.6, 9.2), (58.2, 9.4))}
RUN, WINDUP = 2, 3                    # the running picture's column


def parts(im, who):
    """Which pixels of a painting are hair (with its outline) and which are skin."""
    a = np.asarray(im, float)
    top, low = a.max(-1), a.min(-1)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    skin = (r > 185) & (r - b > 45) & (r - b < 135) & (r - g > 18) & (g > 120) & (g - b < r - g + 22)
    if who == "theo":
        skin &= r - g < 72                                          # (not the light in his red hair)
    if who == "thea":
        hair = (top < 135) & (top - low < 62) & (b < r + 8)
    else:
        hair = (r > 60) & (r - b > 45) & (r - g > 30) & ~skin
    tie = (r > 110) & (g < 75) & (b < 80) & (who == "thea")
    core = nd.binary_opening(hair | tie, iterations=4)              # (outlines are thinner than this)
    lab, n = nd.label(nd.binary_dilation(core, iterations=3))
    size = nd.sum(core, lab, range(1, n + 1))
    keep = np.isin(lab, [i + 1 for i in range(n) if size[i] > 0.01 * size.max()]) & core
    near = nd.binary_dilation(keep, iterations=5)
    dark = top < 150 if who == "thea" else (top < 110) | hair
    hair = nd.binary_dilation(keep, iterations=2) & (hair | tie | dark) | near & (hair | dark) & (b < r + 12)
    lab, n = nd.label(nd.binary_opening(skin, iterations=2))
    size = nd.sum(skin, lab, range(1, n + 1))
    for i in range(1, n + 1):                                       # a bright spot in the hair isn't skin
        if size[i - 1] < 0.08 * size.max():
            spot = lab == i
            ring = nd.binary_dilation(spot, iterations=6) & ~nd.binary_dilation(spot, iterations=2)
            if hair[ring].mean() > 0.75:
                hair |= nd.binary_dilation(spot, iterations=3)
                size[i - 1] = 0
    face = np.isin(lab, [i + 1 for i in range(n) if size[i] > 0.02 * size.max()])
    face = nd.binary_closing(np.pad(nd.binary_dilation(face, iterations=3), 60), iterations=28)[60:-60, 60:-60]
    blue = (b > r + 6) & (top > 90)                                 # the shirt
    grey = (top - low < 9) & (top > 185)                            # the paper
    face &= ~blue & ~grey & ~hair
    # with the dark line round the chin and cheek
    face |= nd.binary_dilation(face, iterations=im.width // 45) & (top < 175) & ~blue & ~hair & (r > b - 4)
    return hair, face, tie


def all_outfits(who):
    """For each other outfit: [row, pose] -> where there is any paint, heads lined up."""
    out = []
    for name, spots in head_spots.read().items():
        path = os.path.join(LOOKS, name + ".png")
        if name.startswith(who):
            sheet = Image.open(path if os.path.exists(path) else os.path.join(ROOT, "art_raw/looks", name + ".png")).convert("RGBA")
            out.append(np.array([[nd.shift(np.array(frame(sheet, row, col))[..., 3], (-spots[row][col][1], -spots[row][col][0]), order=0) > 15
                                  for col in range(POSES)] for row in range(2)]))
    return out


def all_marks(who):
    """[hair or skin, row, pose] -> where that is in any of this hero's outfits, heads lined up."""
    every, spots = np.zeros((2, 2, POSES, FH, FW), bool), head_spots.read()
    for folder in (MASKS, os.path.join(ROOT, "art_raw/looks/masks")):
        for name in os.listdir(folder):
            if name.startswith(who + "_"):
                mask = Image.open(os.path.join(folder, name)).convert("RGB")
                for row in range(2):
                    for col in range(POSES):
                        dx, dy = spots[name[:-4]][row][col] if name[:-4] in spots else (0, 0)
                        a = nd.shift(np.array(frame(mask, row, col)), (-dy, -dx, 0), order=0) > 100
                        every[0, row, col] |= a[..., 0]
                        every[1, row, col] |= a[..., 1]
    return every


def fit(job):
    who, cut, moves = job
    sheet = Image.open(os.path.join(LOOKS, who + "_everyday.png")).convert("RGBA")
    mask = Image.open(os.path.join(MASKS, who + "_everyday.png")).convert("RGB")
    size = (sheet.width, 2 * FH)
    out, gone, marks = Image.new("RGBA", size), Image.new("RGBA", size, (255,) * 4), Image.new("RGB", size)
    ys, xs = np.mgrid[0:FH, 0:FW]
    painted = {}                                   # "" and "_run" -> front and back: picture, size, place, parts
    for run in ("", "_run"):
        paths = [os.path.join(RAW, f"{who}_{cut}{run}{end}.png") for end in ("", "_back")]
        if os.path.exists(paths[0]):
            pair = [Image.open(p).convert("RGB") for p in paths]
            painted[run] = []
            for row, im in enumerate(pair):
                hair, skin, tie = parts(im, who)
                k, (right, top) = SIZE[cut + run], EDGE[who][row]
                high = np.nonzero(hair.any(1))[0][0] + round(7 / k)  # no face starts this high: bright curls
                hair[:high] |= skin[:high]
                skin[:high] = False
                x0 = round(right - np.nonzero(hair.any(0))[0][-1] * k)
                y0 = round(top - np.nonzero(hair.any(1))[0][0] * k)
                skin &= ((np.arange(im.height) + 0.5) * k + y0 < BROW[who][row][1] + CHIN[row])[:, None]
                painted[run].append((im, k, x0, y0, hair, skin, tie))
    every, others = all_marks(who), all_outfits(who)
    for row in range(2):
        brow = BROW[who][row]
        for col, (dx, dy, turn) in enumerate(moves[row]):
            im, k, x0, y0, hair, skin, tie = painted["_run" if col == RUN and "_run" in painted else ""][row]
            spot, at = (brow[0] + dx, brow[1] + dy), (col * FW, row * FH)

            def place(layer, mode, big=4):
                """Shrink to `big` times the game's size, tilt round the brow, then shrink the rest."""
                x = layer.resize((round(im.width * k * big), round(im.height * k * big)), Image.LANCZOS)
                page = Image.new(mode, (FW * big * 3, FH * big * 3))
                cx, cy = page.width // 2, page.height // 2
                page.paste(x, (round(cx - (brow[0] - x0) * big), round(cy - (brow[1] - y0) * big)))
                page = page.rotate(turn, center=(cx, cy), resample=Image.BICUBIC)
                left, top = cx - spot[0] * big, cy - spot[1] * big
                return np.array(page.crop((left, top, left + FW * big, top + FH * big)).resize((FW, FH), Image.LANCZOS))

            solid = nd.gaussian_filter((hair | skin).astype(float), 1.0)
            # colours from inside the head reach a bit past its edge, so no paper shows
            i = nd.distance_transform_edt(~(hair | skin), return_distances=False, return_indices=True)
            rgb = np.asarray(im)[i[0], i[1]]
            new = place(Image.fromarray(np.dstack([rgb, (solid * 255).astype("uint8")])), "RGBA")
            is_hair = place(Image.fromarray(((hair & ~tie) * 255).astype("uint8")), "L") > 165
            is_skin = place(Image.fromarray((skin * 255).astype("uint8")), "L") > 90

            # what goes: the old hair and its outline, and the old face
            old, m = np.array(frame(sheet, row, col)), np.array(frame(mask, row, col))
            body, old_hair = old[..., 3] > 100, m[..., 0] > 100
            t = math.radians(turn)
            across = (xs - spot[0]) * math.cos(t) - (ys - spot[1]) * math.sin(t)
            down = (xs - spot[0]) * math.sin(t) + (ys - spot[1]) * math.cos(t)
            dim = old[..., :3].max(-1) < 160
            go = nd.binary_dilation(old_hair, iterations=2) & (dim | ~body) & (down < 24)
            face, _ = nd.label(m[..., 1] > 100)
            here = np.unique(face[(np.abs(across - 3) < 5) & (np.abs(down - 6) < 5)])
            go |= np.isin(face, here[here > 0]) & (down < CHIN[row] - 1) & (np.abs(across - 1) < 13)
            # the ends of the hair in the other outfits, but never their raised fists
            ends = nd.binary_dilation(every[0, row, col], iterations=3) & (down < 11) & (across < -8)
            go |= ends & (dim | ~body) & ~(nd.binary_dilation(every[1, row, col]) & (col == WINDUP))
            # anything at all above the eyes (except beside raised fists): hair differs a little between outfits
            go |= (down < 3) & ((across > -14) & (across < 11) if col == WINDUP else (across > -40))
            # and the line round the old face
            old_face = np.isin(face, here[here > 0])
            go |= nd.binary_dilation(old_face, iterations=2) & dim & (down < CHIN[row] - 2) & (across > 0) & (across < 13)
            # crumbs of the old side locks
            lab, n = nd.label(body & ~go, np.ones((3, 3)))
            small = nd.sum(body, lab, range(1, n + 1))
            go |= np.isin(lab, [i + 1 for i in range(n) if small[i] < 30])
            for other in others:                             # and any left in the other outfits
                there = other[row, col] & ~go
                lab, n = nd.label(there, np.ones((3, 3)))
                small = nd.sum(there, lab, range(1, n + 1))
                go |= np.isin(lab, [i + 1 for i in range(n) if small[i] < 14]) & (down < 14)
            # where the old hair lay on a shoulder, a new outline
            rim = go & body & (down > (11 if row else 16)) & (across < -6) & nd.binary_dilation(body & ~go)
            under = np.zeros_like(new)
            under[rim] = OUTLINE
            # where the new head leaves a gap at the neck, skin
            neck = go & body & (new[..., 3] < 200) & (down > 6) & (np.abs(across + 3) < 6)
            if (m[..., 1] > 100).any():
                under[neck] = [*np.median(old[(m[..., 1] > 100) & (down < 20) & (np.abs(across) < 14), :3], 0), 255]
            # pinholes left along the collar
            whole = (body & ~go) | (new[..., 3] > 100) | (under[..., 3] > 0)
            under[nd.binary_closing(whole, iterations=2) & ~whole & body & (down > 6) & (across < 3)] = OUTLINE
            out.paste(Image.alpha_composite(Image.fromarray(under), Image.fromarray(new)), at)
            gone.paste(Image.fromarray(np.dstack([np.where(go, 0, 255).astype("uint8")] * 4)), at)
            zero = np.zeros((FH, FW), "uint8")
            marks.paste(Image.fromarray(np.dstack([is_hair * np.uint8(255), (is_skin & ~is_hair) * np.uint8(255), zero])), at)
    return who, cut, out, gone, marks, sheet


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(OUT_MASKS, exist_ok=True)
    pictures = []
    with ProcessPoolExecutor() as pool:
        moves = dict(zip(BROW, pool.map(hats.all_moves, BROW)))
        for who, cut, out, gone, marks, sheet in pool.map(fit, [(w, c, moves[w]) for w in BROW for c in hats.STYLES[w]]):
            out.save(os.path.join(OUT, f"{who}_{cut}.png"), optimize=True)
            gone.save(os.path.join(OUT, f"{who}_{cut}_cut.png"), optimize=True)
            marks.save(os.path.join(OUT_MASKS, f"{who}_{cut}.png"), optimize=True)
            a = np.array(sheet)
            a[np.array(gone)[..., 3] == 0] = 0
            pictures.append(Image.alpha_composite(Image.fromarray(a), out))
    if len(sys.argv) > 1:
        page = Image.new("RGBA", (FW * POSES * 2, FH * len(pictures)), (218, 225, 205, 255))
        for i, im in enumerate(pictures):
            for r in range(2):
                page.alpha_composite(im.crop((0, r * FH, FW * POSES, (r + 1) * FH)), (r * FW * POSES, i * FH))
        page.convert("RGB").save(os.path.join(sys.argv[1], "hair.png"))


if __name__ == "__main__":
    main()
