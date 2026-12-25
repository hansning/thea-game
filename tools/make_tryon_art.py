#!/usr/bin/env python3
"""Make the sharp pictures for the mirror and New Game's "Who is coming home?" page.

The game's clothes, hair and hats are small (a hero stands 90 pixels tall), and those two
pages show them several times bigger. The original paintings are bigger still. So this makes
every piece again at twice the size, only standing (front above, back below), as src/tryon.lua
wants them:
  assets/sprites/painted/tryon/<clothes|looks|hair|hats>/<piece>.png
  assets/sprites/masks/tryon/<clothes|looks|hair>/<piece>.png     (hair red, skin green)
  data/tryon_art.lua      where each cropped piece goes, and where its hair and skin are
and, for the game's own small pictures, so that dressing the hero only looks where something is:
  data/hero_art.lua       where each pose is, and where its hair and skin are

Each piece is the game's own small picture, enlarged, plus the fine detail of the painting it
was cut from, wherever the two agree. So the shapes and colours always match the game's.

    python3 tools/make_tryon_art.py <folder of numbered sheets>     # needs Pillow, numpy, scipy

The folder is the one tools/pack_hero_looks.py uses. Run this last, after pack_hero_looks.py,
make_hero_masks.py, cut_clothes.py, fit_hair.py and fit_hats.py.
"""
import glob
import os
import re
import sys
import tempfile
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image
from scipy import ndimage as nd

import fit_hair
import fit_hats
import pack_hero_looks as looks

BIG = 2                                    # (BIG in src/tryon.lua)
FW, FH = looks.FRAME
TALL = fit_hats.TALL
PAINTED = os.path.join(looks.pp.ROOT, "assets/sprites/painted")
MASKS = os.path.join(looks.pp.ROOT, "assets/sprites/masks")


def standing(path, high=FH):
    """The two standing pictures of a game sheet: front, back."""
    im = Image.open(path).convert("RGBA")
    return [im.crop((0, r * high, FW, (r + 1) * high)) for r in range(2)]


def enlarge(a, order=3):
    """An array of numbers, `BIG` times the size, smoothly."""
    return nd.zoom(a, (BIG, BIG) + (1,) * (a.ndim - 2), order=order, mode="nearest", grid_mode=True)


def shrink(a):
    h, w = a.shape[0] // BIG, a.shape[1] // BIG
    return a.reshape(h, BIG, w, BIG, *a.shape[2:]).mean((1, 3))


def filled(im):
    """Colours, spread out past the picture's edge, and how solid each pixel is (0 to 1)."""
    a = np.asarray(im.convert("RGBA"), float)
    solid = a[..., 3] > 127
    if not solid.any():
        return a[..., :3], a[..., 3] / 255
    i = nd.distance_transform_edt(~solid, return_distances=False, return_indices=True)
    return a[..., :3][i[0], i[1]], a[..., 3] / 255


def sharpen(small, paintings):
    """One small picture at twice the size, with the detail of whichever paintings it came from."""
    rgb, alpha = filled(small)
    here = alpha > 0.5
    if not here.any():
        return Image.new("RGBA", (small.width * BIG, small.height * BIG))
    found = []
    for big_rgb, big_alpha in paintings:
        less = shrink(big_rgb)
        off = np.abs(less - rgb).max(-1) + 255 * np.clip(alpha - shrink(big_alpha), 0, 1)
        found.append((np.median(off[here]) + off[here].mean(), off, big_rgb, big_alpha, less))
    found.sort(key=lambda f: f[0])
    out, solid = enlarge(rgb), np.clip(enlarge(alpha, 1), 0, 1)
    left = np.ones_like(solid)                         # (how much of each pixel has no detail yet)
    sure = np.clip((solid - 0.5) * 3 + 0.7, 0, 1)      # a crisper edge; a touch over half, so pieces still meet
    edge = sure
    for _, off, big_rgb, big_alpha, less in found[:3]:
        same = np.clip((34 - nd.uniform_filter(off, 3)) / 16, 0, 1) * (off < 60)
        gate = np.clip(enlarge(same, 1), 0, 1) * left
        out += gate[..., None] * (big_rgb - enlarge(less))
        edge = edge * (1 - gate) + np.minimum(sure, np.clip(big_alpha * 1.1, 0, 1)) * gate
        left = left * (1 - gate)
    page = np.dstack([np.clip(out, 0, 255), edge * 255])
    page[edge < 0.04] = 0
    return Image.fromarray(page.round().astype("uint8"))


def stacked(pair):
    page = Image.new("RGBA", (pair[0].width, pair[0].height * 2))
    for r, im in enumerate(pair):
        page.paste(im, (0, r * im.height))
    return page


def save(im, *path):
    path = os.path.join(*path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path, optimize=True)


def richer(im):
    """A little richer than the muted world, as src/sprites.lua wear does (heroRichness in data/look.lua)."""
    with open(os.path.join(looks.pp.ROOT, "data/look.lua")) as f:
        rich = float(re.search(r"heroRichness = ([\d.]+)", f.read()).group(1))
    a = np.asarray(im, float).copy()
    grey = a[..., :3] @ [0.3, 0.59, 0.11]
    a[..., :3] = grey[..., None] + (a[..., :3] - grey[..., None]) * rich
    return Image.fromarray(np.clip(a, 0, 255).round().astype("uint8"))


def crop_box(pair, empty=0):
    """The smallest box that holds both pictures: x, y, width, height."""
    seen = np.maximum(*[np.abs(np.asarray(im)[..., 3].astype(int) - empty) for im in pair]) > 0
    ys, xs = np.nonzero(seen)
    if not len(ys):
        return 0, 0, 1, 1
    return int(xs.min()), int(ys.min()), int(np.ptp(xs)) + 1, int(np.ptp(ys)) + 1


def cropped(pair, box):
    x, y, w, h = box
    return stacked([im.crop((x, y, x + w, y + h)) for im in pair])


def marks_of(picture, mask, columns=1):
    """Where the hair and the skin are (small boxes), and their average colour in each pose."""
    a, m, lines = np.asarray(picture, float), np.asarray(mask), []
    high, wide = picture.height // 2, picture.width // columns
    for part, name in enumerate(("hair", "skin")):
        for cell in range(2 * columns):
            y, x = cell // columns * high, cell % columns * wide
            here, colours = m[y:y + high, x:x + wide, part] > 127, a[y:y + high, x:x + wide]
            here = here & (colours[..., 3] > 0)
            if not here.any():
                continue
            mean = np.average(colours[here, :3], axis=0, weights=colours[here, 3]) / 255
            blobs, _ = nd.label(nd.binary_dilation(here, iterations=5))
            boxes = ["{ %d, %d, %d, %d }" % (x + b.start, y + t.start, b.stop - b.start, t.stop - t.start)
                     for t, b in filter(None, nd.find_objects(blobs * here))]
            lines.append('{ part = "%s", average = { %.4f, %.4f, %.4f, 1 }, %s }' % (name, *mean, ", ".join(boxes)))
    return lines


def poses_of(path, high):
    """One line of data/hero_art.lua: the box round each pose, front row then back row, then the marks."""
    im = Image.open(path).convert("RGBA")
    seen, cells = np.asarray(im)[..., 3] > 0, []
    for row in range(2):
        for col in range(im.width // FW):
            ys, xs = np.nonzero(seen[row * high:(row + 1) * high, col * FW:(col + 1) * FW])
            cells.append("{ %d, %d, %d, %d }" % (xs.min(), ys.min(), np.ptp(xs) + 1, np.ptp(ys) + 1) if len(ys) else "false")
    mask, marks = path.replace(PAINTED, MASKS), []
    if os.path.exists(mask):
        marks = marks_of(im, Image.open(mask).convert("RGB"), im.width // FW)
    return "cells = { %s }%s" % (", ".join(cells), "".join(",\n    " + m for m in marks))


def big_mask(path, high=FH):
    pair = [np.asarray(im.convert("RGB"), float) for im in standing(path, high)]
    return [Image.fromarray(((enlarge(a, 1) > 127) * np.uint8(255))).convert("RGBA") for a in pair]


def painting_of(job):
    """An outfit's two standing pictures at the bigger size, placed exactly like the game's."""
    folder, name = job
    made, place = [], looks.place

    def placed(im, scale):
        small = place(im, scale)
        scale = min(scale, (FRAME_H - 3) / im.height)
        w, h = max(1, round(im.width * scale)), max(1, round(im.height * scale))
        margin = looks.pp.MARGIN
        x = max(margin, min(FW - margin - w, round(FW / 2 - looks.pp.body_x(im) * scale)))
        big = Image.new("RGBA", (FW * BIG, FH * BIG))
        big.paste(im.resize((w * BIG, h * BIG), Image.Resampling.LANCZOS), (x * BIG, (FH - margin - h) * BIG))
        made.append((np.asarray(small, float), big))
        return small

    FRAME_H = FH
    with tempfile.TemporaryDirectory() as tmp:        # (don't touch the game's own sheets)
        looks.place, looks.OUT, looks.CUT = placed, tmp, tmp
        looks.place_of = lambda n: os.path.join(tmp, n + ".png")
        looks.build((folder, name))
        cells = standing(os.path.join(tmp, name + ".png"))
        looks.place = place
    pair = []
    for cell in cells:
        c = np.asarray(cell, float)
        pair.append(filled(min(made, key=lambda m: np.abs(m[0] - c).sum())[1]))
    return name, pair


def hair_painting(who, cut, row):
    """The painted head, at the bigger size, where tools/fit_hair.py puts it."""
    im = Image.open(os.path.join(fit_hair.RAW, f"{who}_{cut}{'_back' if row else ''}.png")).convert("RGB")
    hair, skin, _ = fit_hair.parts(im, who)
    k, (right, top) = fit_hair.SIZE[cut], fit_hair.EDGE[who][row]
    x0 = round(right - np.nonzero(hair.any(0))[0][-1] * k)
    y0 = round(top - np.nonzero(hair.any(1))[0][0] * k)
    big = Image.new("RGBA", (FW * BIG, FH * BIG))
    a = np.dstack([np.asarray(im), ((hair | skin) * 255).astype("uint8")])
    big.paste(Image.fromarray(a).resize((round(im.width * k * BIG), round(im.height * k * BIG)), Image.LANCZOS), (x0 * BIG, y0 * BIG))
    return filled(big)


def hat_painting(who, hat, row):
    layers, width, tilt, ax, ay = fit_hats.hat_picture(hat, row == 1)
    im = Image.alpha_composite(*[x.rotate(tilt, expand=True, resample=Image.BICUBIC) for x in layers][::-1])
    im = im.crop(im.getbbox())
    im = im.resize((width * BIG, round(im.height * width * BIG / im.width)), Image.LANCZOS)
    brow, back = fit_hats.BROW[who][row], fit_hats.BACK[who][row]
    x, y = brow[0] - round(back), brow[1] + fit_hats.LOWER[who] + TALL
    big = Image.new("RGBA", (FW * BIG, (FH + TALL) * BIG))
    big.paste(im, (round(x * BIG - ax * im.width), round(y * BIG - ay * im.height)))
    return filled(big)


def main():
    folder, out, masks = sys.argv[1], os.path.join(PAINTED, "tryon"), os.path.join(MASKS, "tryon")
    with ProcessPoolExecutor() as pool:
        paintings = dict(pool.map(painting_of, [(folder, n) for n in looks.LOOKS]))
        jobs, lines, small_ones = [], [], []
        for kind in ("clothes", "looks", "hair", "hats"):
            high = FH + TALL if kind == "hats" else FH
            for path in sorted(glob.glob(os.path.join(PAINTED, kind, "the[ao]_*.png"))):
                name = os.path.basename(path)[:-4]
                who = name.split("_")[0]
                if name.endswith("_cut"):          # (white, see-through where something goes away)
                    pair = [im.resize((im.width * BIG, im.height * BIG), Image.BILINEAR).getchannel("A") for im in standing(path, high)]
                    pair = [Image.merge("RGBA", (a, a, a, a)) for a in pair]
                    box = crop_box(pair, 255)
                    save(cropped(pair, box), out, kind, name + ".png")
                    lines.append((f"{kind}/{name}", box, []))
                    continue
                small_ones.append((f"{kind}/{name}", poses_of(path, high)))
                pair = []
                for row, small in enumerate(standing(path, high)):
                    if kind == "hair":
                        found = [hair_painting(who, name[5:], row)]
                    elif kind == "hats":
                        found = [hat_painting(who, name.split("_")[-1], row)]
                    else:
                        found = [p[row] for n, p in paintings.items() if n.startswith(who)]
                    pair.append(pool.submit(sharpen, small, found))
                jobs.append((kind, name, pair))
        for kind, name, pair in jobs:
            pair = [richer(half.result()) for half in pair]
            box = crop_box(pair)
            picture, marks = cropped(pair, box), []
            save(picture, out, kind, name + ".png")
            if os.path.exists(os.path.join(MASKS, kind, name + ".png")):
                mask = cropped(big_mask(os.path.join(MASKS, kind, name + ".png")), box).convert("RGB")
                marks = marks_of(picture, mask)
                if marks:
                    save(mask, masks, kind, name + ".png")
            lines.append((f"{kind}/{name}", box, marks))
    with open(os.path.join(looks.pp.ROOT, "data", "tryon_art.lua"), "w") as f:
        f.write("-- data/tryon_art.lua: written by tools/make_tryon_art.py. Don't edit by hand.\n"
                "-- The big pieces in assets/sprites/painted/tryon/ (front above, back below): where each one\n"
                "-- goes and its size (x, y, width, height of one picture), then where its hair and skin are\n"
                "-- (boxes in the file) with their average colour.\nreturn {\n")
        for name, box, marks in sorted(lines):
            f.write('  ["%s.png"] = { %d, %d, %d, %d%s },\n' % (name, *box, "".join(",\n    " + m for m in marks)))
        f.write("}\n")
    with open(os.path.join(looks.pp.ROOT, "data", "hero_art.lua"), "w") as f:
        f.write("-- data/hero_art.lua: written by tools/make_tryon_art.py. Don't edit by hand.\n"
                "-- For each sheet of clothes, hair and hats: the box round every pose (x, y, width, height inside\n"
                "-- its picture; front row, then back row), then where hair and skin are (boxes in the sheet)\n"
                "-- with their average colour in that pose. So src/sprites.lua only looks where something is.\nreturn {\n")
        for name, text in sorted(small_ones):
            f.write('  ["%s.png"] = { %s },\n' % (name, text))
        f.write("}\n")
    print(len(lines), "pieces")


if __name__ == "__main__":
    main()
