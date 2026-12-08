#!/usr/bin/env python3
"""Turn a painting with a painted-in grey/white checkerboard (Gemini's fake
"transparent" background) into a real see-through PNG.

The checkerboard is found by flood fill from the picture's edges: any pixel
that is close to one of the two checker greys and touches the edge (through
other such pixels) becomes clear. A 1-pixel soft edge is left around the
figure. Pixels inside the figure are never touched, even if they are grey.

usage: python3 tools/clear_checker.py in.webp out.png
"""
import sys
from collections import deque
from PIL import Image, ImageFilter


def main(src, dst):
    im = Image.open(src).convert("RGB")
    w, h = im.size
    px = im.load()

    def is_bg(c):
        # low colour (r, g and b close together) and near a checker grey
        # (the checker is white and light grey, 185 to 255, plus blends of both)
        return max(c) - min(c) <= 12 and min(c) >= 185

    mask = Image.new("L", (w, h), 255)
    m = mask.load()
    q = deque()
    for x in range(w):
        q.append((x, 0)); q.append((x, h - 1))
    for y in range(h):
        q.append((0, y)); q.append((w - 1, y))
    seen = bytearray(w * h)
    while q:
        x, y = q.popleft()
        i = y * w + x
        if seen[i]:
            continue
        seen[i] = 1
        if not is_bg(px[x, y]):
            continue
        m[x, y] = 0
        if x > 0: q.append((x - 1, y))
        if x < w - 1: q.append((x + 1, y))
        if y > 0: q.append((x, y - 1))
        if y < h - 1: q.append((x, y + 1))
    # shave the light fringe left by the checker, then soften the edge
    mask = mask.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.7))
    out = im.convert("RGBA")
    out.putalpha(mask)
    out.save(dst)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
