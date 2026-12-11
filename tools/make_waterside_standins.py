#!/usr/bin/env python3
"""Stand-in waterside pictures until ComfyUI paints the real ones (2026-12-11).

Hans asked for natural ponds with cattails, lily pads and willows. This makes
three source rows in art_raw/waterside/ (see-through background):
  cattails.png  Gemini's two cattail clumps (overworld_wetland_plants.webp)
  lilypad.png   Gemini's lily pads, squashed flat for the isometric view:
                with its pink flower, and a second patch without one
  willow.png    a drooping willow drawn by this script, and willow_wind.png
                the same in the wind (the strands swing sideways)
Then pack them with:
  python3 tools/pack_painted.py art_raw/waterside/cattails.png waterside_cattails --size 64x96
  python3 tools/pack_painted.py art_raw/waterside/lilypad.png waterside_lily --size 64x40
  python3 tools/pack_painted.py art_raw/waterside/willow.png art_raw/waterside/willow_wind.png willow --frames 1 --size 160x200
The real paintings are rows in tools/local_art/sprite_matrix.csv (batch 29_waterside).
Needs Pillow.
"""
import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = sys.argv[1] if len(sys.argv) > 1 else "/mnt/project-files/thea/gemini-art/buildings-world-ground"
OUT = os.path.join(ROOT, "art_raw", "waterside")


def row(frames, gap=40):
    """frames side by side on a clear background, bottoms lined up"""
    w = sum(f.width for f in frames) + gap * (len(frames) + 1)
    h = max(f.height for f in frames) + gap * 2
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    x = gap
    for f in frames:
        out.alpha_composite(f, (x, h - gap - f.height))
        x += f.width + gap
    return out


def gemini_parts():
    im = Image.open(os.path.join(SRC, "overworld_wetland_plants.webp")).convert("RGBA")
    # the sheet: two cattail clumps on the left, a lily patch on the right
    w = im.width
    tall = im.crop((0, 0, w * 2 // 6, im.height)), im.crop((w * 2 // 6, 0, w * 4 // 6, im.height))
    tall = [t.crop(t.getbbox()) for t in tall]
    lily = im.crop((w * 4 // 6, 0, w, im.height))
    lily = lily.crop(lily.getbbox())
    # seen from the isometric angle: about half as tall as it is wide
    flat = lily.resize((lily.width, int(lily.height * 0.55)), Image.LANCZOS)
    # a second patch without the flower: the left half mirrored onto the right
    half = flat.crop((0, 0, flat.width * 2 // 5, flat.height))
    plain = Image.new("RGBA", flat.size, (0, 0, 0, 0))
    plain.alpha_composite(half, (0, 0))
    plain.alpha_composite(half.transpose(Image.FLIP_LEFT_RIGHT), (flat.width - half.width, 0))
    return tall, (flat, plain)


# willow colours: soft sage greens, muted to sit with the painted trees
GREENS = [(150, 168, 104), (126, 148, 86), (98, 124, 70), (72, 98, 58), (172, 184, 120)]
BARK, BARK_DARK = (122, 97, 82), (74, 52, 40)


def willow(wind, seed=7):
    """A drooping willow, 768 x 960: a short leaning trunk, a rounded crown,
    and a curtain of thin leafy strands down to near the ground."""
    rnd = random.Random(seed)
    W, H = 768, 960
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    base = (W // 2, H - 10)
    # trunk and two main limbs
    top = (W // 2 - 20, H - 430)
    d.line([base, top], fill=BARK_DARK, width=56)
    d.line([(base[0] + 8, base[1]), (top[0] + 10, top[1])], fill=BARK, width=22)
    for end in ((W // 2 - 190, H - 640), (W // 2 + 170, H - 660), (W // 2 - 10, H - 720)):
        d.line([top, end], fill=BARK_DARK, width=18)
    # the crown: where the strands hang from (an arc of points)
    strands = []
    for i in range(170):
        a = rnd.uniform(math.pi * 1.05, math.pi * 1.95)            # across the top
        r = rnd.uniform(0.55, 1.0)
        x = W / 2 + math.cos(a) * 300 * r
        y = (H - 640) + math.sin(a) * 200 * r
        # longest at the sides, so the curtain makes a bell down to the ground
        length = rnd.uniform(360, 520) * (0.75 + 0.35 * abs(math.cos(a)))
        strands.append((x, y, length, rnd.choice(GREENS), rnd.uniform(-1, 1)))
    # a rounded dome of leaves over the top, darker underneath, so the crown
    # reads as one mass and not a fringe of lines
    for i in range(90):
        a = rnd.uniform(math.pi, 2 * math.pi)
        r = rnd.uniform(0, 1) ** 0.5
        x = W / 2 + math.cos(a) * 290 * r
        y = (H - 600) + math.sin(a) * 190 * r
        col = GREENS[3] if y > H - 640 else rnd.choice(GREENS[:3])
        s = rnd.uniform(30, 60)
        d.ellipse((x - s, y - s * 0.7, x + s, y + s * 0.7), fill=col + (255,))
    # back to front: darker strands behind, lighter in front
    strands.sort(key=lambda s: sum(s[3]))
    for x, y, length, col, bend in strands:
        pts = []
        for k in range(14):
            t = k / 13
            # strands arch out a little, then hang; the wind swings their tips
            sway = bend * 30 * t + (wind * 70 * t * t)
            spread = (x - W / 2) * 0.18 * t
            pts.append((x + spread + sway, y + length * t))
        d.line(pts, fill=col + (200,), width=rnd.choice((4, 5, 6)), joint="curve")
        # little leaves along the strand
        for (px, py) in pts[2::2]:
            d.ellipse((px - 7, py - 3, px + 7, py + 9), fill=col + (190,))
    # a soft, painted look rather than hard lines
    im = im.filter(ImageFilter.GaussianBlur(2.0))
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    tall, lilies = gemini_parts()
    row(list(tall)).save(os.path.join(OUT, "cattails.png"))
    row(list(lilies)).save(os.path.join(OUT, "lilypad.png"))
    # two files, one row each (calm, windy), so the sheet is one frame wide
    # and fits the shared tree picture's free column (data/painted.lua shared)
    row([willow(0)]).save(os.path.join(OUT, "willow.png"))
    row([willow(1)]).save(os.path.join(OUT, "willow_wind.png"))
    print("wrote", OUT)


if __name__ == "__main__":
    main()
