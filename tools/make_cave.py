#!/usr/bin/env python3
"""Makes the sea cave's pictures from the painted boulder (assets/sprites/painted/boulder.png),
so they match the rest of the shore: python3 tools/make_cave.py

cave.png (2x, like all painted art), frames of 224 x 176 with the foot at (112, 168):
  1 to 3 = the cave's walls, a heap of dark rock that melts into the dark at the top
  4 = the cave's mouth seen from outside, rocks round a dark opening
  5 and 6 = crags for a mountain top, in daylight
cave_light.png: a soft round light, 128 x 128
Stand-ins until the rocks and the mouth are painted."""
import random
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance

ART = "assets/sprites/painted/"
W, H, FOOT = 224, 176, 168
INK = (47, 42, 51)
boulder = Image.open(ART + "boulder.png").convert("RGBA")
boulder = boulder.crop(boulder.getbbox())


def rock(rng, scale, bright, grey=0.75):
    im = boulder
    if rng.random() < 0.5:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    im = im.resize((round(im.width * scale), round(im.height * scale * rng.uniform(0.95, 1.2))), Image.LANCZOS)
    a = im.getchannel("A")
    im = ImageEnhance.Color(im.convert("RGB")).enhance(1 - grey)      # less moss: it's dark in there
    im = ImageEnhance.Brightness(im).enhance(bright)
    im.putalpha(a)
    return im


def put(sheet, im, x, foot):
    sheet.alpha_composite(im, (round(x - im.width / 2), round(foot - im.height)))


sheet = Image.new("RGBA", (W * 2, H * 3), (0, 0, 0, 0))
for n in range(3):
    rng = random.Random(n * 7 + 3)
    f = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for foot, bright, wide in ((FOOT - 74, 0.42, 22), (FOOT - 40, 0.6, 26), (FOOT, 0.82, 14)):   # back (top) to front
        for side in (-1, 1):
            put(f, rock(rng, rng.uniform(0.85, 1.1), bright), W / 2 + side * wide + rng.uniform(-6, 6), foot + rng.uniform(-4, 0))
    # the top melts into the dark
    px = f.load()
    for y in range(H):
        k = min(1, max(0, (y - 24) / 70))
        for x in range(W):
            r, g, b, a = px[x, y]
            if a:
                px[x, y] = tuple(round(c * k + i * (1 - k)) for c, i in zip((r, g, b), INK)) + (a,)
    sheet.paste(f, (n % 2 * W, n // 2 * H))

# the mouth
rng = random.Random(5)
f = Image.new("RGBA", (W, H), (0, 0, 0, 0))
for x, foot, s in ((112, 78, 0.85), (80, 92, 0.95), (146, 92, 0.95), (112, 104, 1.05), (48, 126, 1.05), (178, 126, 1.05)):
    put(f, rock(rng, s, 1.0, 0.3), x, foot)
hole = Image.new("L", (W, H), 0)
d = ImageDraw.Draw(hole)
d.ellipse((78, 74, 146, 190), fill=255)
d.rectangle((0, FOOT - 4, W, H), fill=0)
hole = hole.filter(ImageFilter.GaussianBlur(2))
f.paste(Image.new("RGBA", (W, H), INK + (255,)), (0, 0), hole)
for x, foot, s in ((52, 152, 0.85), (174, 152, 0.85), (62, 168, 0.55), (164, 168, 0.55)):
    put(f, rock(rng, s, 1.03, 0.3), x, foot)
sheet.paste(f, (W, H))

# the crags: tall heaps of bare rock
for n in range(2):
    rng = random.Random(n * 11 + 20)
    f = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for x, foot, s in ((112, 88, 0.9), (86, 116, 1.05), (138, 122, 1.0), (104, 146, 1.1), (150, 158, 0.7), (70, 162, 0.7), (112, FOOT, 0.8)):
        put(f, rock(rng, s * rng.uniform(0.92, 1.05), 1.0, 0.45), x + rng.uniform(-8, 8), foot)
    sheet.paste(f, (n * W, H * 2))
sheet.save(ART + "cave.png")

light = Image.new("RGBA", (128, 128), (255, 255, 255, 0))
px = light.load()
for y in range(128):
    for x in range(128):
        r = min(1, (((x - 63.5) ** 2 + (y - 63.5) ** 2) ** 0.5) / 63.5)
        s = r * r * (3 - 2 * r)
        px[x, y] = (255, 255, 255, round(255 * (1 - s) ** 1.5))
light.save(ART + "cave_light.png")
