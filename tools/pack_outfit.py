#!/usr/bin/env python3
"""Make one outfit's sheet: ten pictures of Thea, two rows of five.

  front (facing down-right):  stand, step, other step, work, reach
  back  (facing up-right):    stand, step, other step, work, reach

    python3 tools/pack_outfit.py art_raw/outfits/raincoat_yellow.png thea_raincoat
    python3 tools/pack_outfit.py --standin thea_raincoat

The first packs a painting laid out like that on a plain background. The second
makes a yellow stand-in from Thea's own pictures (art_raw/heroes/), for trying an
outfit before it's painted. Each picture is shrunk so she keeps her usual height.

Afterwards: run tools/make_hero_masks.py (hair and skin colours), and check the
"hands" points of the sheet in data/painted.lua against build/preview/<name>.png.
Needs Python 3 and Pillow.
"""
import argparse
import colorsys
import os

from PIL import Image, ImageOps

import pack_painted as pp
import two_hands
from pack_gemini_pieces import save, stack

HEROES = os.path.join(pp.ROOT, "art_raw", "heroes")
FRAME = (96, 100)
COLUMNS = 5
STAND_HIGH = 90          # how tall she stands, in sheet pixels (as in thea_chibi_walk)


def yellow(im):
    """Shirt, apron and belt to raincoat yellow; hair, skin, trousers and boots stay."""
    px, w, h = im.load(), im.width, im.height
    for y in range(int(h * 0.36), int(h * 0.8)):
        for x in range(w):
            r, g, b, a = px[x, y]
            hue, sat, val = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            hue *= 360
            shirt = (80 <= hue <= 260 and val > 0.42) or (sat <= 0.3 and hue > 40 and 0.48 < val < 0.86)
            apron = 24 <= hue <= 60 and 0.12 <= sat <= 0.5 and 0.5 < val < 0.86     # (skin is lighter)
            belt = y > h * 0.5 and hue < 30 and sat > 0.4 and val < 0.68 and y < h * 0.66
            if a and (shirt or apron or belt):
                light = min(1.0, val * (1.55 if belt else 1.12))
                r, g, b = colorsys.hsv_to_rgb(46 / 360, 0.72, light)
                px[x, y] = (int(r * 255), int(g * 255), int(b * 255), a)
    return im


def standin():
    def art(name, mirror=False):
        im = yellow(Image.open(os.path.join(HEROES, f"thea_{name}.png")).convert("RGBA"))
        return ImageOps.mirror(im) if mirror else im
    return [
        ([art("stand_front"), art("walk_front_a"), art("walk_front_b"), art("walk_front_a"), art("kneel_a", True)],
         (92, 88, 89, 88, 62)),
        ([art("stand_back"), art("walk_back_a"), art("walk_back_b"), art("walk_back_a"), art("stand_back")],
         (89, 88, 89, 88, 84)),
    ]


def painted(source):
    """The painting's two rows, each cut into five. One scale per row keeps poses in proportion."""
    with Image.open(source) as opened:
        im = opened.convert("RGBA")
    bg = pp.background_colour(im)
    if bg is not None:
        pp.remove_background(im, bg, False)
    im.putalpha(im.getchannel("A").point(lambda a: 0 if a <= pp.FAINT else a))
    # the emptiest line near the middle is the gap between the rows
    alpha = im.getchannel("A")
    lines = range(im.height * 2 // 5, im.height * 3 // 5)
    gap = min(lines, key=lambda y: (sum(alpha.crop((0, y, im.width, y + 1)).tobytes()), abs(y - im.height / 2)))
    rows = []
    for top, bottom in ((0, gap), (gap, im.height)):
        arts = pp.split_frames(im.crop((0, top, im.width, bottom)), COLUMNS)
        scale = STAND_HIGH / arts[0].height
        rows.append((arts, [a.height * scale for a in arts]))
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("source", nargs="?")
    parser.add_argument("name")
    parser.add_argument("--standin", action="store_true")
    args = parser.parse_args()
    if not args.standin and not args.source:
        parser.error("give the painting, or --standin")
    fw, fh = FRAME
    rows = []
    figures = standin() if args.standin else painted(args.source)
    arts_front, high_front = figures[0]
    for arts, heights in figures:
        row = Image.new("RGBA", (fw * COLUMNS, fh), (0, 0, 0, 0))
        for i, (im, high) in enumerate(zip(arts, heights)):
            # never wider or taller than the frame
            scale = min(high / im.height, (fh - 4) / im.height, (fw - 4) / im.width)
            row.paste(pp.pack_row([im], fw, fh, scale=scale, centre=pp.body_x), (i * fw, 0))
        rows.append(row)
    if args.name in two_hands.SPECS and not args.standin:
        # two more pictures on the front row, for the broadfork, made from "work"
        wide = [Image.new("RGBA", (fw * (COLUMNS + 2), fh), (0, 0, 0, 0)) for _ in rows]
        for new, old in zip(wide, rows):
            new.paste(old, (0, 0))
        work = arts_front[3]
        for i, im in enumerate(two_hands.frames(work, args.name, high_front[3] / work.height, FRAME)):
            wide[0].paste(im, ((COLUMNS + i) * fw, 0))
        rows = wide
    sheet = stack(rows)
    save(sheet, args.name)
    os.makedirs(pp.PREVIEW_DIR, exist_ok=True)
    big = Image.new("RGBA", sheet.size, pp.GRASS)
    big.alpha_composite(sheet)
    big.resize((sheet.width * 3, sheet.height * 3), Image.Resampling.LANCZOS).save(
        os.path.join(pp.PREVIEW_DIR, args.name + ".png"))


if __name__ == "__main__":
    main()
