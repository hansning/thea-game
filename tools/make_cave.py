#!/usr/bin/env python3
"""Makes the rock pictures (crags, the sea cave's mouth and walls, and the small stones along the edges
of rocky ground):  python3 tools/make_cave.py /mnt/project-files/thea/gemini-art/batch13

The big pieces are cut from Hans's Gemini sheets (batch 13); the small stones from art_raw/rocks/ (cut by
tools/cut_rocks.py) and the painted boulder. All 2x, like all painted art.
cave.png, frames of 288 x 224 with the foot at (144, 212):
  row 1: wall1 faces down and right, wall2 and wall3 face down and left; dark at the top
  row 2: crag1 to crag3 = outcrops, each its own shape; row 3: the same in winter
cave_mouth.png, frames of 512 x 420, foot (246, 330) = the middle of the opening's floor: summer, winter
rocks.png, frames of 96 x 80 with the foot at (48, 72): ledge, pale, mossy, boulder, cairn, fern,
  then stone and splash (in the water) and foam (one soft white stroke).
cave_light.png: a soft round light, 128 x 128"""
import glob, os, random, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance
from scipy import ndimage as nd

SHEETS = sys.argv[1]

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


# The big pieces are Hans's Gemini paintings (batch 13), cut from the sheets' light grey paper.
def cut(sheet, box, width):
    x, y, w, h = box
    a = np.asarray(Image.open(glob.glob(os.path.join(SHEETS, sheet + "_*"))[0]).convert("RGB"), np.float32)
    paper = np.median(a[:40].reshape(-1, 3), 0)
    a = a[y - 12:y + h + 12, x - 12:x + w + 12]
    parts, _ = nd.label(np.abs(a - paper).max(-1) < 14)
    solid = nd.binary_erosion(nd.binary_opening(parts != parts[2, 2], iterations=2))
    parts, n = nd.label(solid)                       # (specks, and bits of the next picture, go)
    size = nd.sum(solid, parts, range(1, n + 1))
    edge = set(np.concatenate([parts[:5].ravel(), parts[-5:].ravel(), parts[:, :5].ravel(), parts[:, -5:].ravel()]))
    solid = np.isin(parts, [i + 1 for i in range(n) if size[i] > 150 and (i + 1 not in edge or size[i] == size.max())])
    alpha = nd.gaussian_filter(solid.astype(np.float32), 1) * 255
    near = nd.distance_transform_edt(~solid, return_indices=True)[1]     # (no grey rim when shrunk)
    im = Image.fromarray(np.dstack([a[near[0], near[1]], alpha]).astype(np.uint8), "RGBA")
    im = im.crop(im.getchannel("A").getbbox())
    return im.resize((width, round(im.height * width / im.width)), Image.LANCZOS)


def snowy(im, seed=3, deep=9):
    """A cap of snow along every top edge of the outline, for rocks painted only in summer."""
    a = np.asarray(im).astype(np.float32)
    top = np.argmax(a[..., 3] > 128, 0)
    wave = nd.gaussian_filter1d(np.random.RandomState(seed).rand(im.width) * 30, 4) - 15 + deep
    wave = np.where(np.abs(nd.gaussian_filter1d(np.gradient(top.astype(np.float32)), 2)) > 1.4, 0, np.clip(wave, 4, 20))   # (none on the sides)
    y = np.arange(im.height)[:, None]
    k = np.clip((top + nd.gaussian_filter1d(wave, 1.5) - y) / 2, 0, 1)[..., None]
    a[..., :3] = a[..., :3] * (1 - k) + np.array((240, 243, 246)) * k
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def flip(im):
    return im.transpose(Image.FLIP_LEFT_RIGHT)


sheet = Image.new("RGBA", (W * 3, H * 3), (0, 0, 0, 0))

# 1. the cave's walls: one that faces down and right, two that face down and left
for n, box in enumerate(((830, 841, 515, 602), (1452, 840, 519, 597), (2082, 845, 517, 595))):
    f = frame()
    im = cut("03", box, 172)
    a = np.asarray(im).astype(np.float32)            # the top melts into the dark, then away
    y = np.arange(im.height)[:, None]
    k = np.clip((y - 44) / 70, 0, 1)[..., None]
    a[..., :3] = a[..., :3] * k + np.array(INK) * (1 - k)
    a[..., 3] *= np.clip((y - 40) / 34, 0, 1)
    im = Image.fromarray(a.astype(np.uint8), "RGBA")
    # (slanted a little more, so its foot runs along the tiles and the pieces join up)
    slant = 0.26 if n else -0.26
    tall = im.height + 45
    im = im.transform((im.width, tall), Image.AFFINE, (1, 0, 0, -slant, 1, -45 if slant < 0 else 0), Image.BICUBIC)
    im = im.resize((im.width, round(tall * 0.86)), Image.LANCZOS)
    put(f, im, W / 2, FOOT)
    sheet.paste(f, (n * W, 0))

# 2. the crags, in summer and with snow
TALL, SNOWY = (66, 1149, 501, 515), (1711, 1140, 583, 541)
STEPS, ROW = (607, 1224, 549, 421), (1181, 1271, 561, 359)
crags = [cut("02", TALL, 206), cut("02", STEPS, 236), cut("02", ROW, 250)]
for n, im in enumerate(crags):
    f = frame()
    put(f, im, W / 2, FOOT)
    sheet.paste(f, (n * W, H))
    f = frame()
    put(f, cut("02", SNOWY, 236) if n == 0 else snowy(im, n), W / 2, FOOT + (6 if n == 0 else 0))
    sheet.paste(f, (n * W, 2 * H))
sheet.save(ART + "cave.png")

# 3. the mouth, summer and winter: the painted opening, with the bluff it's worn into behind it and
# fallen rocks round it. The foot is the middle of the opening's floor, where Thea steps in.
MW, MH, MX, MY = 512, 420, 246, 330
mouths = Image.new("RGBA", (MW * 2, MH), (0, 0, 0, 0))
slab, leaning = cut("03", (1625, 324, 533, 312), 96), cut("03", (2188, 233, 423, 416), 92)
loose, fern = cut("02", (1822, 195, 411, 265), 74), cut("02", (1246, 148, 422, 338), 92)
SAND = (((0.32, 0.74), (0.55, 0.70), (0.468, 0.83), (0.468, 1), (0.32, 1)),        # where the floor is, across and down
        ((0.30, 0.82), (0.36, 0.76), (0.50, 0.75), (0.45, 0.83), (0.38, 0.92), (0.30, 0.92)))
for n, box in enumerate(((65, 110, 748, 617), (818, 104, 780, 645))):
    f = Image.new("RGBA", (MW, MH), (0, 0, 0, 0))
    snow = (lambda im: snowy(im, im.width)) if n else (lambda im: im)
    tall = (lambda w: cut("02", SNOWY, w + 26)) if n else (lambda w: cut("02", TALL, w))
    for im, x, foot in ((snow(cut("02", STEPS, 250)), 330, 190), (flip(tall(190)), 128, 258),
                        (tall(176), 418, 268), (snow(flip(cut("02", ROW, 190))), 98, 300)):
        put(f, im, x, foot)
    mouth = cut("03", box, 374 if n == 0 else 390)
    # (the sand at the opening's foot fades out, so the ground outside runs on into it)
    a = np.asarray(mouth).copy()
    sand = Image.new("L", mouth.size, 0)
    ImageDraw.Draw(sand).polygon([(x * mouth.width, y * mouth.height) for x, y in SAND[n]], fill=255)
    fade = np.clip((0.84 - np.arange(mouth.height) / mouth.height) / 0.1, 0, 1)[:, None]
    a[..., 3] = np.where(np.asarray(sand) > 0, a[..., 3] * fade, a[..., 3])
    mouth = Image.fromarray(a, "RGBA")
    f.alpha_composite(mouth, (MX - round(mouth.width * 0.45), MY - round(mouth.height * 0.76)))
    for im, x, foot in ((leaning, 34, 330), (loose, 78, 348), (fern, 446, 352), (slab, 420, 388)):
        put(f, snow(im), x + 16, foot)
    mouths.paste(f, (n * MW, 0))
mouths.save(ART + "cave_mouth.png")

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
