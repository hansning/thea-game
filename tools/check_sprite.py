#!/usr/bin/env python3
"""Check a sprite sheet before it goes into the game.

Use:  python3 tools/check_sprite.py assets/sprites/barn_cat.png 24 24
      python3 tools/check_sprite.py drawing.png 24 24 --fix   (writes drawing_fixed.png)

It checks that:
  - the sheet is a whole number of frames (for example 24x24 each)
  - every pixel is either fully see-through or fully solid (no soft edges)
  - every solid pixel is one of the colours in data/palette.lua
With --fix it snaps stray colours to the nearest palette colour and makes
half see-through pixels either solid or clear, then saves a copy to review.
"""
import os
import re
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def load_palette():
    text = open(os.path.join(ROOT, "data", "palette.lua"), encoding="utf-8").read()
    colours = {}
    for name, hexcode in re.findall(r'(\w+)\s*=\s*"([0-9a-fA-F]{6})"', text):
        colours[tuple(int(hexcode[i:i + 2], 16) for i in (0, 2, 4))] = name
    return colours


def nearest(rgb, palette):
    return min(palette, key=lambda p: sum((a - b) ** 2 for a, b in zip(rgb, p)))


def main():
    if len(sys.argv) < 4:
        print(__doc__)
        sys.exit(1)
    path, fw, fh = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    fix = "--fix" in sys.argv
    palette = load_palette()
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    problems = []
    if w % fw or h % fh:
        problems.append(f"size {w}x{h} is not a whole number of {fw}x{fh} frames")
    soft, off, offColours = 0, 0, {}
    px = im.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if 0 < a < 255:
                soft += 1
                if fix:
                    a = 255 if a >= 128 else 0
            if a == 255 and (r, g, b) not in palette:
                off += 1
                offColours[(r, g, b)] = offColours.get((r, g, b), 0) + 1
                if fix:
                    r, g, b = nearest((r, g, b), palette)
            if fix:
                px[x, y] = (r, g, b, a) if a else (0, 0, 0, 0)
    if soft:
        problems.append(f"{soft} pixels are half see-through (should be fully solid or fully clear)")
    if off:
        top = sorted(offColours.items(), key=lambda kv: -kv[1])[:5]
        listed = ", ".join("#%02x%02x%02x (%d)" % (c + (n,)) for c, n in top)
        problems.append(f"{off} pixels use colours outside the palette, e.g. {listed}")
    print(f"{path}: {w}x{h}, {(w // fw) * (h // fh)} frames of {fw}x{fh}")
    if problems:
        for p in problems:
            print("  PROBLEM:", p)
    else:
        print("  OK: palette, transparency and frame size all fine")
    if fix:
        out = os.path.splitext(path)[0] + "_fixed.png"
        im.save(out)
        print("  Wrote", out, "(look at it before using it: snapping can blur details)")
    sys.exit(1 if problems and not fix else 0)


if __name__ == "__main__":
    main()
