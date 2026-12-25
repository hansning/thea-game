#!/usr/bin/env python3
"""Thea and Leo in every outfit: Hans's Gemini paintings (2026-12-22) cut into game sheets.

    python3 tools/pack_hero_looks.py <folder of numbered sheets> [name ...]

Each outfit is two paintings, both with a front row (facing down-right) and a back
row (facing up-right): "walk" (step, step, run, run) and "work" (wind-up, stroke,
arms wide, crouch, a fist on each handle). LOOKS says which number is which. Out comes
<name>.png, nine pictures a row, in assets/sprites/painted/looks/ if it's worn whole
or art_raw/looks/ if tools/cut_clothes.py cuts it into pieces:

  stand, step, run, wind-up, stroke, arms, crouch, grip, grip_over

No painting has her standing with her arms down, so that one is put together: the
walk's head, body and arms on the legs of "arms wide". The two painted steps came out
the same, so one is used (step, stand, step, stand). grip_over is just the hands and
the front boot, drawn over a tool she holds with both hands.

It also writes data/hero_looks.lua: where the tool hand is in every picture. The points are
marked once, on the everyday clothes (HANDS), and found again in each outfit by
looking for the same hand nearby. Then run tools/make_hero_masks.py and tools/cut_clothes.py.
Needs Python 3, Pillow and numpy.
"""
import glob
import os
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image, ImageDraw, ImageOps

import pack_painted as pp

FRAME = (96, 100)
TALL = 90                  # how tall they stand, in sheet pixels
GAP = 40                   # the smallest patch of background inside a figure, in pixels
OUT = os.path.join(pp.OUTPUT_DIR, "looks")               # worn whole, just as painted
CUT = os.path.join(pp.ROOT, "art_raw", "looks")          # cut into pieces (tools/cut_clothes.py)
WHOLE = {"everyday", "hmong", "qipao", "changshan", "hanfu", "bikini", "swimsuit", "trunks", "towel", "underthings"}
NAMES = ["stand", "step", "run", "windup", "work", "arms", "reach", "grip", "grip_over"]

# name -> the numbers of its walk and work paintings
LOOKS = {
    "thea_everyday": (15, 16), "thea_tunic": (49, 50), "thea_tank": (21, 26), "thea_overalls": (22, 27),
    "thea_plaid": (23, 28), "thea_coveralls": (24, 29), "thea_dress": (25, 30), "thea_bikini": (31, 34),
    "thea_swimsuit": (32, 35), "thea_winter": (33, 37), "thea_towel": (38, 39), "thea_underthings": (53, 54),
    "thea_pyjamas": (67, 68), "thea_raincoat": (19, 116), "thea_summer_date": (71, 72),
    "thea_winter_date": (75, 76), "thea_spring_date": (79, 80), "thea_hmong": (83, 84),
    "thea_qipao": (90, 91), "thea_hanfu": (92, 93),
    "theo_everyday": (17, 18), "theo_tunic": (51, 52), "theo_tank": (40, 57), "theo_overalls": (41, 58),
    "theo_plaid": (42, 59), "theo_coveralls": (43, 60), "theo_dress": (44, 61), "theo_trunks": (46, 62),
    "theo_winter": (47, 63), "theo_towel": (48, 64), "theo_underthings": (55, 56), "theo_pyjamas": (69, 70),
    "theo_raincoat": (65, 66), "theo_summer_date": (73, 74), "theo_winter_date": (77, 78),
    "theo_spring_date": (81, 82), "theo_hmong": (85, 86), "theo_changshan": (88, 89), "theo_hanfu": (94, 95),
    "thea_hoodie": (117, 118), "theo_hoodie": (119, 120),
}
# The tool hand in each everyday picture (pixels in the frame). The grip has two: its
# middle is what's used.
HANDS = {
    "thea": {
        "front": {"stand": [(66, 60)], "step": [(66, 60)], "run": [(71, 43)], "windup": [(34, 31)], "work": [(55, 66)],
                  "arms": [(76, 52)], "reach": [(54, 90)], "grip": [(52, 51), (70, 46)]},
        "back": {"stand": [(65, 60)], "step": [(66, 60)], "run": [(70, 46)], "windup": [(62, 26)], "work": [(61, 66)],
                 "arms": [(75, 54)], "reach": [(68, 86)], "grip": [(59, 40), (70, 44)]},
    },
    "theo": {
        "front": {"stand": [(65, 59)], "step": [(66, 59)], "run": [(70, 39)], "windup": [(34, 27)], "work": [(56, 65)],
                  "arms": [(76, 50)], "reach": [(54, 90)], "grip": [(47, 50), (69, 46)]},
        "back": {"stand": [(66, 60)], "step": [(66, 59)], "run": [(70, 42)], "windup": [(62, 23)], "work": [(61, 66)],
                 "arms": [(76, 52)], "reach": [(69, 86)], "grip": [(71, 42)]},
    },
}
BOOT = (54, 80, 72, 93)    # round the raised front boot in the grip picture

# hands that look too different to be found (tucked against the coat, or behind the head)
FOUND_BY_EYE = {
    ("thea_raincoat", "front", "stand"): (63, 61), ("thea_raincoat", "back", "stand"): (61, 63),
    ("thea_qipao", "back", "windup"): (35, 25), ("theo_spring_date", "back", "windup"): (39, 24),
}

# facing_right gets these two wrong (they already face right)
PAINTED_RIGHT = {("theo_trunks", "work"), ("theo_trunks", "reach")}


def place_of(name):
    return os.path.join(OUT if name.split("_", 1)[1] in WHOLE else CUT, name + ".png")


def patches(mask):
    """Groups of touching True pixels, as (rows, columns) arrays."""
    left = mask.copy()
    for y, x in zip(*np.nonzero(mask)):
        if not left[y, x]:
            continue
        todo, group = [(y, x)], []
        left[y, x] = False
        while todo:
            b, a = todo.pop()
            group.append((b, a))
            for q in ((b - 1, a), (b + 1, a), (b, a - 1), (b, a + 1)):
                if 0 <= q[0] < mask.shape[0] and 0 <= q[1] < mask.shape[1] and left[q]:
                    left[q] = False
                    todo.append(q)
        yield tuple(np.array(group).T)


def outside(mask):
    """The True pixels joined to the edge of the picture: spread along rows, then columns."""
    seen = np.zeros(mask.shape, bool)
    seen[0], seen[-1], seen[:, 0], seen[:, -1] = mask[0], mask[-1], mask[:, 0], mask[:, -1]
    count = 0
    while seen.sum() != count:
        count = seen.sum()
        for _ in range(2):                       # (turned on its side the second time)
            mask, seen = mask.T, seen.T
            run = np.cumsum(~mask.ravel()) + np.repeat(np.arange(mask.shape[0]), mask.shape[1])
            seen = (np.bincount(run, seen.ravel())[run] > 0).reshape(mask.shape) & mask
    return seen


def clear_background(im):
    """Clear the grey round each figure, and between an arm and the body, but not the
    greyish folds of a towel or a white shirt."""
    bg = pp.background_colour(im)
    away = np.abs(np.asarray(im)[:, :, :3].astype(int) - bg[:3]).max(axis=2)
    near = away <= pp.CLEAR_UPTO
    keep = near & ~outside(near)
    colour = np.asarray(im)[:, :, :3].astype(int)
    colour = colour.max(axis=2) - colour.min(axis=2)
    for spot in patches(keep):                   # a real gap is plain grey; cream cloth isn't quite
        if len(spot[0]) >= GAP and colour[spot].mean() <= 9 and np.percentile(away[spot], 70) <= 12:
            keep[spot] = False
    whole = np.asarray(im)
    hidden = whole.copy()
    hidden[keep, :3] = 0                         # hide these from the background remover ...
    safe = Image.fromarray(hidden).copy()
    pp.remove_background(safe, bg, False)
    out = np.asarray(safe).copy()
    out[keep] = whole[keep]                      # ... and put them back as painted
    out[out[:, :, 3] <= pp.FAINT, 3] = 0
    im.paste(Image.fromarray(out))


def rows_of(folder, number, columns):
    """The painting's two rows of cut-out figures, at a quarter of the painted area."""
    path = glob.glob(os.path.join(folder, "%02d_*" % number))[0]
    with Image.open(path) as im:
        im.draft("RGB", (im.width // 2, im.height // 2))
        im = im.convert("RGBA")
    if im.height > 900:
        im = im.resize((im.width // 2, im.height // 2), Image.Resampling.LANCZOS)
    clear_background(im)
    alpha = np.asarray(im.getchannel("A")).sum(axis=1)
    mid = range(im.height * 2 // 5, im.height * 3 // 5)
    gap = min(mid, key=lambda y: (alpha[y], abs(y - im.height / 2)))
    return [pp.split_frames(im.crop((0, a, im.width, b)), columns) for a, b in ((0, gap), (gap, im.height))]


def head_centre(im):
    top = np.asarray(im.getchannel("A"))[: max(1, round(im.height * 0.2))] > 128
    return np.nonzero(top)[1].mean()


def upright_head(im, high):
    """The head, `high` pixels from the top of the figure, centred in a square."""
    box = Image.new("RGBA", (high, high), (211, 211, 211, 255))
    a = np.asarray(im.getchannel("A"))[: high // 2] > 128
    x = round(np.nonzero(a)[1].mean()) - high // 2
    box.alpha_composite(im.crop((x, 0, x + high, high)))
    return np.asarray(box.convert("RGB").resize((32, 32)), dtype=float)


def facing_right(im, model, high):
    """Mirror a figure Gemini painted facing the other way, judged by its head."""
    want = upright_head(model, high)
    other = ImageOps.mirror(im)
    same = np.abs(upright_head(im, high) - want).mean()
    turned = np.abs(upright_head(other, high) - want).mean()
    return (other, True) if turned < same * 0.92 else (im, False)


def standing(step, arms):
    """Head, body and hanging arms from the step; legs from the arms-wide picture."""
    s, a = np.asarray(step), np.asarray(arms)
    h = max(s.shape[0], a.shape[0])
    pad = 40
    w = max(s.shape[1], a.shape[1]) + 2 * pad
    out = np.zeros((h, w, 4), np.uint8)
    waist, wrist = round(h * 0.50), round(h * 0.67)
    out[: min(wrist, s.shape[0]), pad:pad + s.shape[1]] = s[:wrist]
    shift = pad + round(head_centre(step) - head_centre(arms))
    centre, near = round(head_centre(arms)), round(h * 0.1)
    for y in range(waist, a.shape[0]):
        solid = a[y, :, 3] > 40
        x0, x1 = 0, a.shape[1]
        if y < wrist:                      # only the hips: not her hands out at the sides
            touching = np.nonzero(solid[centre - near:centre + near])[0] + centre - near
            if not len(touching):
                continue
            x0, x1 = touching[0], touching[-1] + 1
            wide = round(h * 0.17)         # (a long sleeve can touch the skirt)
            while x0 > max(0, centre - wide) and solid[x0 - 1]:
                x0 -= 1
            while x1 < min(len(solid), centre + wide) and solid[x1]:
                x1 += 1
            out[y, x0 + shift + 2:x1 + shift - 2] = 0          # none of the step's thighs between the legs
        line = Image.fromarray(out[y:y + 1]).copy()
        line.alpha_composite(Image.fromarray(a[y:y + 1, x0:x1]).copy(), (x0 + shift, 0))
        out[y:y + 1] = np.asarray(line)
    for spot in patches(out[:, :, 3] > 0):               # stray specks
        if len(spot[0]) < 60:
            out[spot] = 0
    im = Image.fromarray(out)
    return im.crop(im.getchannel("A").getbbox())


def trousers(im):
    """Leo's dress was painted over trousers in one sheet and bare legs in the other: trousers for all."""
    px = np.asarray(im).copy()
    legs = px[round(px.shape[0] * 0.74):]
    r, g, b = (legs[:, :, i].astype(int) for i in range(3))
    skin = (r > 190) & (r - b > 40) & (g > 120) & (legs[:, :, 3] > 60)
    light = (r[skin] / 255)[:, None]
    legs[skin, :3] = np.array((74, 68, 64)) * light
    return Image.fromarray(px).copy()


def sweatpants_like(im, want):
    """The two hoodie sheets' sweatpants aren't quite the same colour: match them, or they flicker as she walks."""
    def cloth(px):                                # below the hem and not skin or boots (those are redder)
        c = px.astype(int)
        spot = (c[:, :, 3] > 200) & (c[:, :, 0] - c[:, :, 2] < 14) & (c[:, :, :3].max(axis=2) > 45)
        spot[: round(len(px) * 0.52)] = False
        return spot
    px, model = np.asarray(im).copy(), np.asarray(want)
    here = cloth(px)
    gain = model[cloth(model), :3].mean(axis=0) / px[here, :3].mean(axis=0)
    px[here, :3] = np.clip(px[here, :3] * gain, 0, 255)
    return Image.fromarray(px).copy()


def place(im, scale):
    scale = min(scale, (FRAME[1] - 3) / im.height)
    return pp.pack_row([im], *FRAME, scale=scale, centre=pp.body_x)


def matched(sheet, model, row, col, point, sizes=(6, 9)):
    """Where the hand at `point` in the everyday picture is in this outfit's picture. Looks
    nearby for the patch that is most alike (wind-ups painted the other way: mirrored)."""
    def cell(im, mirror=False):
        flat = Image.new("RGBA", FRAME, (111, 154, 72, 255))
        flat.alpha_composite(im.crop((col * FRAME[0], row * FRAME[1], (col + 1) * FRAME[0], (row + 1) * FRAME[1])))
        flat = ImageOps.mirror(flat) if mirror else flat
        return np.pad(np.asarray(flat.convert("RGB")).astype(float), ((20, 20), (20, 20), (0, 0)), mode="edge")
    r, reach = sizes
    x, y = round(point[0]) + 20, round(point[1]) + 20
    want = cell(model)[y - r:y + r + 1, x - r:x + r + 1]
    best = None
    for mirror in ((False, True) if NAMES[col] == "windup" else (False,)):
        here = cell(sheet, mirror)
        for dy in range(-reach, reach + 1):
            for dx in range(-reach, reach + 1):
                b, a = y + dy, x + dx
                score = np.abs(here[b - r:b + r + 1, a - r:a + r + 1] - want).mean() + 0.5 * (abs(dx) + abs(dy))
                if best is None or score < best[0]:
                    best = (score, point[0] + dx, point[1] + dy, mirror)
    _, x, y, mirror = best
    return (FRAME[0] - x if mirror else x), y


def find_hands(name):
    """The hands of one finished sheet, and its last picture: fists and boot over the fork."""
    hero = name.split("_")[0]
    sheet = Image.open(place_of(name)).convert("RGBA")
    model = Image.open(place_of(hero + "_everyday")).convert("RGBA")
    rows = []
    for r, side in enumerate(("front", "back")):
        line = []
        for col, pose in enumerate(NAMES[:-1]):
            box = (col * FRAME[0], r * FRAME[1], (col + 1) * FRAME[0], (r + 1) * FRAME[1])
            if sheet.crop(box).getbbox() is None:
                line.append(None)
                continue
            found = [matched(sheet, model, r, col, p) for p in HANDS[hero][side][pose]]
            line.append(FOUND_BY_EYE.get((name, side, pose)) or tuple(sum(v) / len(v) for v in zip(*found)))
            if pose == "grip" and side == "front":
                show = Image.new("L", FRAME, 0)
                d = ImageDraw.Draw(show)
                for x, y in found:
                    d.ellipse((x - 5, y - 4.5, x + 5, y + 4.5), fill=255)
                d.rectangle(BOOT, fill=255)
                cell = sheet.crop(box)
                cell.putalpha(Image.composite(cell.getchannel("A"), Image.new("L", FRAME, 0), show))
                sheet.paste(cell, ((len(NAMES) - 1) * FRAME[0], 0))
        rows.append(line)
    return name, rows, sheet


def write_lua(everyone):
    lines = ["-- data/hero_looks.lua: written by tools/pack_hero_looks.py. Don't edit by hand.",
             "-- For each outfit (assets/sprites/painted/looks/ or art_raw/looks/): where the tool hand is in each picture",
             "-- (pixels in the 96x100 frame), front row then back row; false = no such picture.",
             "-- The order is: " + ", ".join(NAMES[:-1]) + ".", "return {"]
    for name, rows in sorted(everyone.items()):
        text = ["{ " + ", ".join("false" if p is None else "{ %g, %g }" % (round(p[0], 1), round(p[1], 1)) for p in row) + " }"
                for row in rows]
        lines.append(f"  {name} = {{\n    {text[0]},\n    {text[1]},\n  }},")
    lines.append("}")
    with open(os.path.join(pp.ROOT, "data", "hero_looks.lua"), "w") as f:
        f.write("\n".join(lines) + "\n")


def build(job):
    folder, name = job
    walk, work = LOOKS[name]
    if name == "thea_raincoat":              # painted first: stand, step, step, stroke, crouch, grip, and later: run, wind-up, arms
        rows = rows_of(folder, walk, 6)
        sets = [{"stand": r[0], "step": r[1], "work": r[3], "reach": r[4], "grip": r[5]} for r in rows]
        for poses, late in zip(sets, rows_of(folder, work, 3)):
            size = poses["stand"].height / late[2].height
            for key, im in zip(("run", "windup", "arms"), late):
                poses[key] = im.resize((round(im.width * size), round(im.height * size)), Image.Resampling.LANCZOS)
    elif name.endswith("_hoodie"):           # the walking sheet has no front run: that one is with the work poses
        front, back = rows_of(folder, walk, 4)
        run, sample = rows_of(folder, work, 6)      # (the back row starts with the walking sheet's back step)
        size = back[0].height / sample[0].height
        run, sample = ([im.resize((round(im.width * size), round(im.height * size)), Image.Resampling.LANCZOS)
                        for im in row] for row in (run, sample))
        front[0], back[0], back[2] = (sweatpants_like(im, run[3]) for im in (front[0], back[0], back[2]))
        sets = [dict(zip(("step", "run", "windup", "work", "arms", "reach", "grip"), row))
                for row in ([front[0]] + run, [back[0], back[2]] + sample[1:])]
    else:
        sets = []
        for w, j in zip(rows_of(folder, walk, 4), rows_of(folder, work, 5)):
            sets.append({"step": w[0], "run": w[2], "windup": j[0], "work": j[1], "arms": j[2], "reach": j[3], "grip": j[4]})
    sheet = Image.new("RGBA", (FRAME[0] * len(NAMES), FRAME[1] * 2), (0, 0, 0, 0))
    turned = []
    for r, poses in enumerate(sets):
        high = round(poses["step"].height * 0.25)
        for key in poses:
            if (name, key) in PAINTED_RIGHT:
                continue
            poses[key], flipped = facing_right(poses[key], poses["step"], high)
            if flipped:
                turned.append(key + ("_front", "_back")[r])
            if name == "theo_dress" and key not in ("step", "run", "reach"):
                poses[key] = trousers(poses[key])
        if "stand" not in poses:
            poses["stand"] = standing(poses["step"], poses["arms"])
        scale = TALL / poses["stand"].height
        for key, im in poses.items():
            sheet.paste(place(im, scale), (NAMES.index(key) * FRAME[0], r * FRAME[1]))
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(CUT, exist_ok=True)
    sheet.save(place_of(name), optimize=True)
    return name, turned


def main():
    folder = sys.argv[1]
    names = [n for n in LOOKS if not sys.argv[2:] or n in sys.argv[2:]]      # ("hands" = only find the hands again)
    everyone = {}
    with ProcessPoolExecutor() as pool:
        for name, turned in pool.map(build, [(folder, n) for n in names]):
            print(name, "turned round:", " ".join(turned) or "none")
        for name, rows, sheet in list(pool.map(find_hands, LOOKS)):    # (all, so the Lua file is whole)
            everyone[name] = rows
            sheet.save(place_of(name), optimize=True)
    write_lua(everyone)


if __name__ == "__main__":
    main()
