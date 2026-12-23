#!/usr/bin/env python3
"""Draw Dad's lean-to (the garden shed) as a stand-in until it's painted.

Hans, 2026-12-22: "it should look more like a leanto than a shed". One roof
sloping down to the back; the front is half a plank door, half open with
the tools showing. Two pictures, broken (as Thea finds it) and mended, plus the
door's mask for the paint tins.

Use: python3 tools/build_leanto.py   (from the repo folder; needs Pillow)
It writes assets/sprites/painted/structures/garden_shed_*.png and the mask, and
prints the anchor to put in data/structure_art.lua.
Positions are world pixels from the footprint's back corner: x runs down-right,
y runs down-left (48 x 48 = 2 x 2 tiles), up = height in screen units.
"""
import os
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter

BIG, FINAL = 8, 2                   # pixels to a screen unit while drawing, and in the game
BOX = (-40, -36, 80, 78)            # left, top, width, height in screen units
S, FRONT, BACK = 48, 35, 24         # the footprint, and the roof's height at the front and back
INK = (66, 48, 36, 255)
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sprites", "painted")


def pt(x, y, up=0):
    return ((x - y) * 2 / 3 - BOX[0]) * BIG, ((x + y) / 3 - up - BOX[1]) * BIG


def roof_at(y):
    return BACK + (FRONT - BACK) * y / S


class Picture:
    def __init__(self, seed):
        self.size = (BOX[2] * BIG, BOX[3] * BIG)
        self.out = Image.new("RGBA", self.size, (0, 0, 0, 0))
        self.rnd = random.Random(seed)
        noise = Image.effect_noise((self.size[0] // 6, self.size[1] // 6), 40).resize(self.size, Image.BICUBIC)
        self.wash = noise.filter(ImageFilter.GaussianBlur(5))

    def shape(self, points, colour, outline=True, wash=0.35):
        """A flat shape with a watercolour mottle and a soft ink edge."""
        mask = Image.new("L", self.size)
        ImageDraw.Draw(mask).polygon([tuple(p) for p in points], fill=255)
        flat = Image.new("RGB", self.size, colour)
        tone = self.wash.point(lambda v: max(0, min(255, int(255 - 40 * wash + (v - 128) * wash))))
        flat = ImageChops.multiply(flat, Image.merge("RGB", (tone,) * 3)).convert("RGBA")
        self.out.paste(flat, (0, 0), mask)
        if outline:
            ImageDraw.Draw(self.out).line([tuple(p) for p in points] + [tuple(points[0])], fill=INK, width=4, joint="curve")

    def vary(self, colour, by=9):
        d = self.rnd.randint(-by, by)
        return tuple(max(0, min(255, c + d)) for c in colour)

    def planks(self, corner, a0, a1, n, low, high, colour, gaps=()):
        """Upright planks along a wall. corner(a, up) = a point on it."""
        for i in range(n):
            if i in gaps:
                continue
            p, q = a0 + (a1 - a0) * i / n, a0 + (a1 - a0) * (i + 1) / n
            self.shape([corner(p, low(p)), corner(q, low(q)), corner(q, high(q)), corner(p, high(p))], self.vary(colour))
            for _ in range(2):                                      # the grain
                g = p + (q - p) * self.rnd.uniform(0.25, 0.8)
                u0 = self.rnd.uniform(0.05, 0.4)
                h = high(g) - low(g)
                ImageDraw.Draw(self.out).line([corner(g, low(g) + h * u0), corner(g, low(g) + h * (u0 + 0.45))],
                                              fill=tuple(int(c * 0.78) for c in colour) + (255,), width=2)

    def stick(self, a, b, colour, width):
        d = ImageDraw.Draw(self.out)
        d.line([a, b], fill=INK, width=width + 5)
        d.line([a, b], fill=colour + (255,), width=width)

    def finish(self, name):
        small = self.out.resize((BOX[2] * FINAL, BOX[3] * FINAL), Image.LANCZOS)
        small.save(os.path.join(ROOT, "structures", name + ".png"))
        return small


def leanto(broken):
    p = Picture(7 if broken else 3)
    front = lambda x, up: pt(x, S, up)
    side = lambda y, up: pt(S, y, up)
    wood = (150, 124, 84) if broken else (196, 160, 106)
    shade = (112, 98, 70) if broken else (152, 124, 84)
    roof = (122, 66, 52) if broken else (160, 72, 50)
    zero = lambda _: 0
    # inside: an earth floor, the back wall and the left wall in shadow
    p.shape([pt(0, 0), pt(S, 0), pt(S, S), pt(0, S)], (120, 98, 72))
    p.planks(lambda x, up: pt(x, 1, up), 0, S, 9, zero, lambda x: BACK, (92, 72, 52), (6,) if broken else ())
    p.planks(lambda y, up: pt(1, y, up), 0, S, 8, zero, roof_at, (80, 62, 46))
    # Dad's tools: standing in a rack just inside the open half
    steel, ash = (164, 170, 170), (200, 162, 106)
    p.stick(pt(15, 38, 14), pt(37, 38, 14), (124, 96, 62), 10)      # the rail they lean on
    p.stick(pt(19, 40, 2), pt(18, 37, 21), ash, 9)                  # the rake, teeth up
    a, b = pt(14, 37, 21), pt(22, 37, 21)
    p.stick(a, b, steel, 7)
    for i in range(4):
        x = a[0] + (b[0] - a[0]) * i / 3
        y = a[1] + (b[1] - a[1]) * i / 3
        p.stick((x, y), (x, y - 14), steel, 4)
    p.stick(pt(26, 41, 2), pt(25, 38, 21), ash, 9)                  # the axe
    a = pt(25, 38, 20)
    p.shape([(a[0] - 6, a[1] - 12), (a[0] + 24, a[1] - 14), (a[0] + 28, a[1] + 16), (a[0] - 6, a[1] + 8)], steel)
    p.stick(pt(33, 41, 2), pt(32, 38, 19), ash, 9)                  # the scythe, blade hanging down
    a = pt(32, 38, 19)
    p.stick(a, (a[0] + 34, a[1] + 34), steel, 8)
    # the right side
    p.planks(side, 0, S, 8, zero, roof_at, shade, (5,) if broken else ())
    # the front: a plank door on the left, open on the right, a post at each side
    p.planks(front, 1, 21, 4, lambda _: 1, lambda _: 29, wood if broken else (150, 62, 44))
    door = [front(1, 1), front(21, 1), front(21, 29), front(1, 29)]
    for up in (7, 23):
        p.stick(front(2, up), front(20, up), (100, 78, 54) if broken else (128, 52, 38), 10)
    handle = front(18, 15)
    ImageDraw.Draw(p.out).ellipse((handle[0] - 7, handle[1] - 9, handle[0] + 7, handle[1] + 9), fill=INK)
    beam = (122, 98, 66) if broken else (150, 116, 74)
    for x in (1, 22, 47):
        p.stick(front(x, 0), front(x, 32), beam, 18)
    p.stick(front(0, 31), front(S, 31 - (3 if broken else 0)), beam, 18)
    # the roof: sheets running from the high front down to the back, over the edges
    o, n = 4, 7
    for i in range(n):
        x0, x1 = -o + (S + 2 * o) * i / n, -o + (S + 2 * o) * (i + 1) / n
        sag = (lambda x: 3 * max(0, x - 20) / 28) if broken else (lambda x: 0)
        ys, ye = -o, S + o
        if broken and i == 3:
            ys = 20                                                 # a sheet torn off at the back
            p.shape([pt(x0, -o, roof_at(-o) + 1), pt(x1, -o, roof_at(-o) + 1), pt(x1, ys, roof_at(ys)), pt(x0, ys, roof_at(ys))],
                    (70, 54, 42))
            for y in (0, 10):
                p.stick(pt(x0, y, roof_at(y)), pt(x1, y, roof_at(y)), beam, 10)
        p.shape([pt(x0, ys, roof_at(ys) + 2 - sag(x0)), pt(x1, ys, roof_at(ys) + 2 - sag(x1)),
                 pt(x1, ye, roof_at(ye) + 2 - sag(x1)), pt(x0, ye, roof_at(ye) + 2 - sag(x0))], p.vary(roof, 8))
    drop = 3 if broken else 0
    p.shape([pt(-o, S + o, roof_at(S + o) + 2), pt(S + o, S + o, roof_at(S + o) + 2 - drop),
             pt(S + o, S + o, roof_at(S + o) - drop), pt(-o, S + o, roof_at(S + o))], (96, 48, 38))
    p.shape([pt(S + o, -o, roof_at(-o) + 2 - drop), pt(S + o, S + o, roof_at(S + o) + 2 - drop),
             pt(S + o, S + o, roof_at(S + o) - drop), pt(S + o, -o, roof_at(-o) - drop)], (84, 42, 34))
    if broken:                                                      # fallen boards across the front
        grey = (160, 138, 104)
        p.stick(pt(4, S + 3, 2), pt(30, S + 2, 24), grey, 26)
        p.stick(pt(22, S + 3, 2), pt(44, S + 2, 19), (146, 124, 92), 26)
        p.stick(pt(2, S + 6, 1), pt(40, S + 7, 1), grey, 24)
    return p, door


for broken in (True, False):
    picture, door = leanto(broken)
    small = picture.finish("garden_shed_" + ("broken" if broken else "mended"))
    if not broken:                                                  # what the paint tins colour
        mask = Image.new("RGB", picture.size)
        d = ImageDraw.Draw(mask)
        d.polygon(door, fill="red")
        for x in (1, 22):
            d.line([pt(x, S, 0), pt(x, S, 32)], fill="black", width=24)
        mask = mask.resize(small.size, Image.LANCZOS)
        for i, (r, g, b, a) in enumerate(small.getdata() if not hasattr(small, 'get_flattened_data') else small.get_flattened_data()):
            m = mask.getpixel((i % small.width, i // small.width))[0]
            if a < 100 or max(r, g, b) < 48 or m < 128:
                mask.putpixel((i % small.width, i // small.width), (0, 0, 0))
            else:
                mask.putpixel((i % small.width, i // small.width), (255, 0, 0))
        mask.save(os.path.join(ROOT, "garden_shed_mended_mask.png"))
print("anchor for both: { %g, %g }" % (-BOX[0] * FINAL, -BOX[1] * FINAL))
