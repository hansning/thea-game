#!/usr/bin/env python3
"""Stand-in shrub pictures until ComfyUI paints the real ones (2026-12-10).

OLD: shrubs.png now holds the real paintings (tools/pack_game_art.py, 2026-12-22).
Running this and packing its shrubs again would overwrite them.

Gemini painted a serviceberry, a staghorn sumac and a red osier dogwood
(/mnt/project-files/thea/gemini-art/handoff/). This copies them into
art_raw/shrubs/ at half size, and recolours them into stand-ins for the
shrubs nobody has painted yet:
  hazelnut     = the serviceberry's leafy frame, a little yellower, twice
  prickly_ash  = the serviceberry, leaves darker, berries turned to red husks
  lilac        = the dogwood: green where its flowers are (frame 1),
                 purple flower clusters (frame 2)
Then pack them with:
  python3 tools/pack_painted.py art_raw/shrubs/serviceberry.png art_raw/shrubs/hazelnut.png \\
      art_raw/shrubs/prickly_ash.png art_raw/shrubs/sumac.png art_raw/shrubs/dogwood.png \\
      art_raw/shrubs/lilac.png shrubs --frames 2 --size 96x96
The real paintings are rows in tools/local_art/sprite_matrix.csv (batch 10_shrubs).
Needs Pillow.
"""
import colorsys
import os
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = sys.argv[1] if len(sys.argv) > 1 else "/mnt/project-files/thea/gemini-art/handoff"
OUT = os.path.join(ROOT, "art_raw", "shrubs")


def load(name):
    im = Image.open(os.path.join(SRC, name + ".webp")).convert("RGBA")
    return im.resize((im.width // 2, im.height // 2), Image.LANCZOS)


def recolour(im, fn, box=None):
    """fn(h, s, v) -> (h, s, v) or None (keep) for every visible pixel"""
    out = im.copy()
    px = out.load()
    x0, y0, x1, y1 = box or (0, 0, im.width, im.height)
    for y in range(y0, y1):
        for x in range(x0, x1):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            new = fn(h, s, v)
            if new:
                r2, g2, b2 = colorsys.hsv_to_rgb(*new)
                px[x, y] = (int(r2 * 255), int(g2 * 255), int(b2 * 255), a)
    return out


def is_berry(h, s, v):
    return (h > 0.8 or h < 0.03) and s > 0.25


def is_flower(h, s, v):
    return s < 0.32 and v > 0.72 and 0.05 < h < 0.2


def main():
    os.makedirs(OUT, exist_ok=True)
    service, sumac, dogwood = load("serviceberry"), load("staghorn_sumac"), load("dogwood")
    service.save(os.path.join(OUT, "serviceberry.png"))
    sumac.save(os.path.join(OUT, "sumac.png"))
    dogwood.save(os.path.join(OUT, "dogwood.png"))
    w, h = service.size

    # hazelnut: the leafy right-hand frame, twice, a touch yellower
    leafy = service.crop((w // 2, 0, w, h))
    leafy = recolour(leafy, lambda hh, s, v: (max(0.0, hh - 0.03), s, min(1, v * 1.05)) if 0.15 < hh < 0.45 else None)
    hazel = Image.new("RGBA", (w, h))
    hazel.paste(leafy, (0, 0))
    hazel.paste(leafy, (w // 2, 0))
    hazel.save(os.path.join(OUT, "hazelnut.png"))

    # prickly ash: darker leaves, berries turned to bright red husks
    def prickly(hh, s, v):
        if is_berry(hh, s, v):
            return (0.0, min(1, s * 1.2), min(1, v * 1.1))
        if 0.15 < hh < 0.45:
            return (hh + 0.03, min(1, s * 1.1), v * 0.82)
        return None
    recolour(service, prickly).save(os.path.join(OUT, "prickly_ash.png"))

    # lilac: frame 1 without flowers (leaf green), frame 2 with purple clusters
    dw, dh = dogwood.size
    green = recolour(dogwood, lambda hh, s, v: (0.27, 0.35, v * 0.6) if is_flower(hh, s, v) else None, (0, 0, dw // 2, dh))
    lilac = recolour(green, lambda hh, s, v: (0.78, 0.38, v * 0.92) if is_flower(hh, s, v) else None, (dw // 2, 0, dw, dh))
    # red osier stems -> lilac's grey-brown stems
    lilac = recolour(lilac, lambda hh, s, v: (0.07, s * 0.45, v) if (hh > 0.9 or hh < 0.03) and s > 0.3 else None)
    lilac.save(os.path.join(OUT, "lilac.png"))
    print("Stand-ins written to", OUT)


if __name__ == "__main__":
    main()
