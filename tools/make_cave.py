#!/usr/bin/env python3
"""Makes the rock pictures (cliffs, crags, the sea cave's mouth and walls, and the small stones along
the edges of rocky ground) out of the painted pieces in art_raw/rocks/ (cut from Gemini's sheets by
tools/cut_rocks.py) and the painted boulder: python3 tools/make_cave.py

cave.png (2x, like all painted art), frames of 288 x 224 with the foot at (144, 212):
  row 1 and 2: wall1 to wall4 = the cave's walls, dark rock that melts into the dark at the top
  row 3 and 4: crag1 to crag4 = outcrops for a mountain top, each its own shape
  row 5: mouth = the cave's mouth from outside
rocks.png, frames of 96 x 80 with the foot at (48, 72): ledge, pale, mossy, boulder, cairn, fern,
  then stone and splash (in the water) and foam (one soft white stroke).
cave_light.png: a soft round light, 128 x 128"""
import random
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance

ART = "assets/sprites/painted/"
RAW = "art_raw/rocks/"
W, H, FOOT = 288, 224, 212
INK = (47, 42, 51)


def load(path):
    im = Image.open(path).convert("RGBA")
    return im.crop(im.getbbox())


KIT = {n: load(RAW + n + ".png") for n in ("ledge", "pale_rocks", "mossy_rocks", "mossy_boulder", "cairn", "fern",
                                           "stone_in_water", "rocks_in_water")}
KIT["boulder"] = load(ART + "boulder.png")


def piece(rng, name, width, bright=1.0, grey=0.0, flip=None):
    """One rock from the kit, `width` pixels wide, maybe mirrored, greyed and darkened."""
    im = KIT[name]
    if flip if flip is not None else rng.random() < 0.5:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    im = im.resize((round(width), max(1, round(im.height * width / im.width))), Image.LANCZOS)
    a = im.getchannel("A")
    im = ImageEnhance.Color(im.convert("RGB")).enhance(1 - grey)
    im = ImageEnhance.Brightness(im).enhance(bright)
    im.putalpha(a)
    return im


def put(sheet, im, x, foot):
    """Paste with the picture's foot at (x, foot), cut off cleanly at the frame's edges."""
    layer = Image.new("RGBA", sheet.size, (0, 0, 0, 0))
    layer.paste(im, (round(x - im.width / 2), round(foot - im.height)))
    sheet.alpha_composite(layer)


def frame():
    return Image.new("RGBA", (W, H), (0, 0, 0, 0))


# Limestone lies in flat beds, so a cliff is ledges stacked in courses, set back a little as they rise.
def cliff(f, rng, x, foot, wide, courses, step=26, lean=0, bright=1.0, grey=0.0):
    for c in range(courses - 1, -1, -1):                 # the top course first: lower ones stand in front
        w = wide * (1 - 0.13 * c)
        y = foot - c * step
        n = max(1, round(w / 84))
        for i in range(n):
            px = x + lean * c + (i - (n - 1) / 2) * (w / n) + rng.uniform(-7, 7)
            put(f, piece(rng, "ledge", w / n * rng.uniform(1.15, 1.4), bright * rng.uniform(0.94, 1.04) * (1 - 0.03 * c), grey), px, y + rng.uniform(-3, 3))


sheet = Image.new("RGBA", (W * 2, H * 5), (0, 0, 0, 0))

# 1. the cave's walls
for n in range(4):
    rng = random.Random(n * 7 + 3)
    f = frame()
    dim = dict(bright=0.62, grey=0.5)
    if n == 0:
        cliff(f, rng, W / 2, FOOT, 200, 6, **dim)
    elif n == 1:
        cliff(f, rng, W / 2 + 16, FOOT - 26, 180, 5, lean=-5, **dim)
        put(f, piece(rng, "mossy_rocks", 120, 0.72, 0.4), W / 2 - 34, FOOT)
        put(f, piece(rng, "pale_rocks", 74, 0.66, 0.45), W / 2 + 56, FOOT - 4)
    elif n == 2:
        cliff(f, rng, W / 2 - 14, FOOT - 30, 190, 5, lean=6, **dim)
        put(f, piece(rng, "pale_rocks", 124, 0.68, 0.5), W / 2 + 22, FOOT)
    else:
        cliff(f, rng, W / 2, FOOT - 16, 150, 6, step=24, lean=3, **dim)
        put(f, piece(rng, "boulder", 84, 0.7, 0.5), W / 2 - 58, FOOT - 6)
        put(f, piece(rng, "boulder", 66, 0.74, 0.5), W / 2 + 50, FOOT)
    # the top melts into the dark
    px = f.load()
    for y in range(H):
        k = min(1, max(0, (y - 44) / 84))
        for x in range(W):
            r, g, b, a = px[x, y]
            if a:
                px[x, y] = tuple(round(c * k + i * (1 - k)) for c, i in zip((r, g, b), INK)) + (a,)
    sheet.paste(f, (n % 2 * W, n // 2 * H))

# 2. the crags: a stepped cliff, a tilted fin, a broken pair, and a low mossy shelf
for n in range(4):
    rng = random.Random(n * 11 + 20)
    f = frame()
    if n == 0:
        cliff(f, rng, W / 2, FOOT - 12, 210, 6, step=25, lean=4)
        put(f, piece(rng, "pale_rocks", 80), W / 2 - 74, FOOT)
        put(f, piece(rng, "fern", 40), W / 2 + 60, FOOT - 6)
    elif n == 1:
        put(f, piece(rng, "pale_rocks", 170, 0.92, flip=False), W / 2 - 14, FOOT - 50)
        put(f, piece(rng, "pale_rocks", 150, flip=True), W / 2 + 34, FOOT - 14)
        put(f, piece(rng, "ledge", 116), W / 2 - 46, FOOT)
    elif n == 2:
        cliff(f, rng, W / 2 - 52, FOOT - 22, 116, 5, step=24, lean=-3)
        cliff(f, rng, W / 2 + 60, FOOT - 8, 120, 3, step=24)
        put(f, piece(rng, "mossy_rocks", 96), W / 2 + 4, FOOT)
    else:
        cliff(f, rng, W / 2, FOOT - 30, 230, 3, step=24)
        put(f, piece(rng, "mossy_boulder", 100), W / 2 + 44, FOOT - 8)
        put(f, piece(rng, "mossy_rocks", 90), W / 2 - 58, FOOT)
        put(f, piece(rng, "fern", 44), W / 2 - 4, FOOT - 2)
    sheet.paste(f, (n % 2 * W, (2 + n // 2) * H))

# 3. the mouth: a limestone bluff with a dark arch worn into its foot
rng = random.Random(8)
f = frame()
cliff(f, rng, W / 2, FOOT - 34, 262, 7, step=25)
hole = Image.new("L", (W * 2, H * 2), 0)
d = ImageDraw.Draw(hole)
arch = [(94, 214), (90, 176), (97, 142), (112, 118), (134, 104), (158, 106), (178, 121), (190, 148), (194, 180), (190, 214)]
d.polygon([(x * 2, y * 2) for x, y in arch], fill=255)
hole = hole.resize((W, H), Image.LANCZOS)
inside = Image.new("RGBA", (W, H))
px = inside.load()
for y in range(H):
    for x in range(W):
        # darkest up under the roof; a little daylight reaches the floor
        k = max(0, (y - 182) / 34)
        px[x, y] = tuple(round(i + (c - i) * 0.55 * k) for i, c in zip(INK, (196, 184, 160))) + (round(255 * min(1, max(0, (212 - y) / 20))),)
hole = Image.composite(hole, Image.new("L", (W, H), 0), inside.getchannel("A").point(lambda v: 255 if v else 0))
rim = hole.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(3))      # the shade round the opening
f2 = f.copy()
f2.paste(Image.new("RGBA", (W, H), INK + (255,)), (0, 0), rim.point(lambda v: v // 2))
f2.putalpha(f.getchannel("A"))
f = f2
# (the floor of the opening fades out, so the ground outside runs on into it)
clear = Image.composite(Image.new("RGBA", (W, H), (0, 0, 0, 0)), f, hole)
inside.putalpha(Image.composite(inside.getchannel("A"), Image.new("L", (W, H), 0), hole))
f = Image.alpha_composite(inside, clear)
# the sides and the roof of the arch, in broken ledges that overlap the dark
for x, foot, w in ((82, 150, 58), (78, 178, 64), (206, 154, 58), (210, 182, 64), (112, 116, 66), (176, 118, 66), (143, 104, 84)):
    put(f, piece(rng, "ledge", w, 1.03), x, foot)
for name, x, foot, w in (("pale_rocks", 50, 204, 92), ("mossy_rocks", 244, 204, 84), ("ledge", 84, 210, 60), ("pale_rocks", 208, 211, 52),
                         ("boulder", 24, 210, 44), ("fern", 268, 210, 36), ("fern", 72, 212, 30), ("fern", 226, 88, 34), ("cairn", 186, 212, 26)):
    put(f, piece(rng, name, w), x, foot)
sheet.paste(f, (0, H * 4))
sheet.save(ART + "cave.png")

# 4. the small stones
RW, RH = 96, 80
stones = Image.new("RGBA", (RW * 5, RH * 2), (0, 0, 0, 0))
rng = random.Random(1)
for i, (name, w) in enumerate((("ledge", 90), ("pale_rocks", 84), ("mossy_rocks", 90), ("mossy_boulder", 84), ("cairn", 70),
                               ("fern", 60), ("stone_in_water", 88), ("rocks_in_water", 92))):
    f = Image.new("RGBA", (RW, RH), (0, 0, 0, 0))
    put(f, piece(rng, name, w, flip=False), RW / 2, 74)
    stones.paste(f, (i % 5 * RW, i // 5 * RH))
f = Image.new("L", (RW * 4, RH * 4), 0)
d = ImageDraw.Draw(f)
d.arc((60, 240, 324, 360), 200, 340, fill=235, width=10)
d.arc((110, 262, 290, 350), 215, 320, fill=150, width=7)
f = f.resize((RW, RH), Image.LANCZOS).filter(ImageFilter.GaussianBlur(0.7))
foam = Image.new("RGBA", (RW, RH), (255, 255, 255, 0))
foam.putalpha(f)
stones.paste(foam, (3 * RW, RH))
stones.save(ART + "rocks.png")

light = Image.new("RGBA", (128, 128), (255, 255, 255, 0))
px = light.load()
for y in range(128):
    for x in range(128):
        r = min(1, (((x - 63.5) ** 2 + (y - 63.5) ** 2) ** 0.5) / 63.5)
        s = r * r * (3 - 2 * r)
        px[x, y] = (255, 255, 255, round(255 * (1 - s) ** 1.5))
light.save(ART + "cave_light.png")
