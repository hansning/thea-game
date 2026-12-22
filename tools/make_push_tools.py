#!/usr/bin/env python3
"""Draw stand-in pictures of the mower, wheel hoe, seeder and garden fork.

    python3 tools/make_push_tools.py
    python3 tools/make_push_tools.py <painting>    the first three from Hans's painting instead

Writes assets/sprites/painted/push_tools.png: four 64x64 pictures side by side,
each seen from the side facing right, handle at the top left, wheels at the bottom
right. They are drawn eight times bigger and shrunk so the edges are soft. Painted
ones can replace them in the same places (docs/prompts/push_tools.txt). Needs Pillow.
"""
import os
import sys

from PIL import Image, ImageDraw

import pack_painted as pp

K, SIZE = 8, 64
INK, WOOD, WOOD_LIGHT = (62, 42, 32, 255), (150, 100, 58, 255), (190, 138, 84, 255)
IRON, IRON_LIGHT, RED = (96, 98, 102, 255), (168, 172, 174, 255), (158, 66, 48, 255)
LEAF, CREAM = (92, 122, 78, 255), (214, 190, 146, 255)


class Pen:
    def __init__(self):
        self.im = Image.new("RGBA", (SIZE * K, SIZE * K), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def bar(self, a, b, colour, wide):
        """A rounded bar with an ink edge."""
        for c, w in ((INK, wide + 1.6), (colour, wide)):
            pts = [(p[0] * K, p[1] * K) for p in (a, b)]
            self.d.line(pts, fill=c, width=round(w * K))
            for x, y in pts:
                r = w * K / 2
                self.d.ellipse((x - r, y - r, x + r, y + r), fill=c)

    def wheel(self, x, y, r, rim=IRON, spokes=6):
        import math
        for c, w in ((INK, 3.4), (rim, 1.9)):
            o = (r + (w - 1.9) / 2) * K
            self.d.ellipse((x * K - o, y * K - o, x * K + o, y * K + o), outline=c, width=round(w * K))
        for i in range(spokes):
            a = math.pi * 2 * i / spokes + 0.3
            end = ((x + math.cos(a) * (r - 1.5)) * K, (y + math.sin(a) * (r - 1.5)) * K)
            self.d.line([(x * K, y * K), end], fill=INK, width=round(0.9 * K))
        self.d.ellipse(((x - 1.6) * K, (y - 1.6) * K, (x + 1.6) * K, (y + 1.6) * K), fill=IRON_LIGHT, outline=INK, width=K // 2)

    def shape(self, points, colour):
        pts = [(x * K, y * K) for x, y in points]
        self.d.polygon(pts, fill=colour)
        self.d.line(pts + pts[:2], fill=INK, width=K, joint="curve")

    def handle(self, to):
        self.bar((6, 8), to, WOOD, 2.2)
        self.bar((4.5, 6.5), (11, 12.5), WOOD_LIGHT, 3)       # the grip

    def done(self):
        return self.im.resize((SIZE, SIZE), Image.Resampling.LANCZOS)


def mower():
    p = Pen()
    p.handle((44, 47))
    p.bar((36, 55), (52, 55), RED, 3)                         # the frame
    for i in range(4):                                        # the curved blades of the reel
        p.bar((40 + i * 4, 44 + i), (36 + i * 4, 56), IRON_LIGHT, 1)
    p.wheel(47, 50, 9.5)
    return p.done()


def wheel_hoe():
    p = Pen()
    p.handle((44, 46))
    p.bar((30, 32), (30, 52), IRON, 1.8)                      # the shank
    p.shape([(25, 53), (37, 53), (40, 58), (22, 58)], IRON_LIGHT)
    p.wheel(47, 49, 10.5, spokes=8)
    return p.done()


def garden_fork():
    p = Pen()
    p.bar((7, 4), (3, 9), WOOD_LIGHT, 2.6)                    # the short crosspiece of the handle
    p.bar((5, 6), (34, 39), WOOD, 2.4)
    p.bar((27, 43), (39, 32), IRON, 2.2)
    for x, y in ((27, 43), (31, 39.3), (35, 35.7), (39, 32)):
        p.bar((x, y), (x + 15, y + 17), IRON_LIGHT, 1.3)
    return p.done()


def seeder():
    p = Pen()
    p.handle((40, 48))
    p.bar((26, 53), (50, 53), WOOD, 2.6)
    p.shape([(26, 29), (43, 29), (39, 45), (31, 45)], LEAF)     # the seed hopper
    p.shape([(25, 26), (44, 26), (44, 30), (25, 30)], CREAM)
    p.bar((35, 45), (35, 57), IRON, 1.8)                      # the tube that drops the seed
    p.wheel(50, 53, 6.5)
    p.wheel(25, 54, 5.5)
    return p.done()


def painted(source):
    """The mower, wheel hoe and seeder cut from one painting, all at one scale."""
    arts = pp.cut_source(source, 3, False)
    scale = min((SIZE - 4) / max(a.width for a in arts), (SIZE - 4) / max(a.height for a in arts))
    out = []
    for a in arts:
        small = a.resize((round(a.width * scale), round(a.height * scale)), Image.Resampling.LANCZOS)
        frame = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
        frame.paste(small, (2, SIZE - 2 - small.height))
        out.append(pp.bleed_edges(frame))
    return out


def painted_fork(sheet):
    """Hans's garden fork, from Gemini batch 3's insects sheet: third row, third of four."""
    with Image.open(sheet) as im:
        w, h = im.size
        cell = im.convert("RGB").crop((w // 2, h * 2 // 3, w * 3 // 4, h))
    os.makedirs(pp.PREVIEW_DIR, exist_ok=True)
    source = os.path.join(pp.PREVIEW_DIR, "garden_fork_cell.png")
    cell.save(source)
    art = pp.cut_source(source, 1, False)[0]
    scale = (SIZE - 4) / max(art.size)
    small = art.resize((round(art.width * scale), round(art.height * scale)), Image.Resampling.LANCZOS)
    frame = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    frame.paste(small, (2, SIZE - 2 - small.height))
    return pp.bleed_edges(frame)


if __name__ == "__main__" and sys.argv[1:2] == ["--fork"]:
    # python3 tools/make_push_tools.py --fork <insects sheet>: changes only the fork
    path = os.path.join(pp.OUTPUT_DIR, "push_tools.png")
    out = Image.open(path).convert("RGBA")
    out.paste(painted_fork(sys.argv[2]), (3 * SIZE, 0))
    out.save(path, optimize=True)
elif __name__ == "__main__":
    pictures = painted(sys.argv[1]) if len(sys.argv) > 1 else [mower(), wheel_hoe(), seeder()]
    out = Image.new("RGBA", (SIZE * 4, SIZE), (0, 0, 0, 0))
    for i, picture in enumerate(pictures + [garden_fork()]):
        out.paste(picture, (i * SIZE, 0))
    out.save(os.path.join(pp.OUTPUT_DIR, "push_tools.png"), optimize=True)
    print("push_tools", out.size)
