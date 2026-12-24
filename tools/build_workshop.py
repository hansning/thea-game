#!/usr/bin/env python3
"""Cut the open workshop out of Hans's Gemini farmhouse scenes (Hans, 2026-12-24:
an open space with a roof, for the tools and a workbench).

art_raw/workshop/shed_mended.png and shed_weathered.png are the same open shed from
two of those scenes. This cuts out the roof and the timber frame, shortens the
posts to suit the hero, tilts it all to the game's angle, and adds the painted
tool rack and workbench. Each layer is its own picture, so the roof can fade while
she stands under it.

Use: python3 tools/build_workshop.py   (from the repo folder; needs Pillow)
It writes assets/sprites/painted/structures/workshop_*.png and the posts' mask for
the paint tins, and prints the anchor for data/structure_art.lua.
"""
import os
import random

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(HERE, "..", "art_raw")
OUT = os.path.join(HERE, "..", "assets", "sprites", "painted")
W, D = 72, 96                    # the footprint in world pixels: 3 tiles across, 4 deep
BOX = (-82, -68, 150, 130)       # the picture: left, top, width, height in screen units
FINAL, BIG = 2, 8                # pixels to a screen unit in the game, and while drawing
INK = (52, 38, 30, 255)

# Where the posts stand in the painting (its own pixels): left, front, right.
# (The painted posts are taller than this: twice the hero's height.)
FRONT = 402
BASE = [(73, FRONT - 84), (292, FRONT), (576, FRONT - 84)]
STAND = [(3, D - 3), (W - 3, D - 3), (W - 3, 3)]     # the same three in the world

ROOF = [(14, 178), (52, 158), (92, 146), (150, 117), (197, 98), (258, 74), (294, 61), (330, 45), (408, 31), (441, 20),
        (461, 31), (462, 37), (494, 58), (494, 62), (531, 79), (532, 84), (576, 107), (576, 114), (620, 137), (618, 150),
        (576, 163), (533, 174), (531, 189), (505, 198), (497, 196), (430, 222), (428, 229), (394, 241), (345, 258),
        (305, 278), (300, 277), (262, 253), (230, 232), (195, 211), (165, 191), (128, 167), (118, 163), (75, 182),
        (23, 194), (14, 185)]
WEATHERED = [(13, 173), (45, 164), (90, 145), (130, 126), (190, 105), (250, 82), (310, 63), (350, 52), (390, 41),
             (420, 24), (433, 28), (434, 38), (430, 42), (520, 90), (620, 135), (619, 148), (577, 163), (572, 170),
             (530, 180), (505, 198), (500, 199), (430, 222), (395, 240), (353, 258), (305, 279), (300, 278), (262, 254),
             (225, 231), (195, 211), (165, 192), (130, 167), (118, 163), (80, 180), (22, 195), (14, 188)]
SLOPE = [(128, 150), (458, 33), (618, 137), (303, 266)]          # the near side of the roof
FAR_SLOPE = [(16, 178), (150, 118), (330, 46), (441, 21), (440, 30), (125, 148), (80, 166)]
# the end beam and three braces, cut from the painting
BEAMS = [
    [(54, 187), (66, 186), (85, 190), (100, 196), (130, 205), (170, 218), (205, 231), (240, 246), (255, 254), (264, 257), (280, 264),
     (280, 279), (268, 280), (240, 269), (180, 246), (100, 218), (85, 210), (62, 208), (54, 204)],
    [(250, 277), (262, 279), (276, 295), (276, 309), (264, 303)],
    [(309, 293), (328, 273), (344, 266), (340, 282), (309, 310)],
    [(520, 203), (533, 199), (546, 205), (546, 222), (535, 213)],
]
# the long side's beam is half hidden by the eaves in the painting, so it's drawn whole
LONG_BEAM = [(292, 273), (590, 157), (590, 174), (292, 291)]
# the boards up in the end of the roof: they fade away with it
GABLE = [
    [(85, 170), (118, 156), (165, 180), (168, 196), (125, 203), (95, 197)],
    [(168, 190), (192, 205), (192, 227), (170, 219)],
]
# each post: left edge, corner between its two faces, right edge, the clean rows
# to take it from, its top, and which of BASE it stands on
POSTS = [(75, 90, 97, 214, 340, 204, 0), (278, 291, 306, 285, 430, 264, 1), (547, 559, 573, 205, 340, 170, 2)]


def world(x, y, up=0):
    """A world point in the finished picture, in screen units from its top left."""
    return (x - y) * 2 / 3 - BOX[0], (x + y) / 3 - up - BOX[1]


def fit(three, where):
    """The a..f of Pillow's affine that puts painting points `three` on `where` (finished pixels)."""
    (x1, y1), (x2, y2), (x3, y3) = where
    det = (x2 - x1) * (y3 - y1) - (x3 - x1) * (y2 - y1)
    out = []
    for k in (0, 1):
        v1, v2, v3 = three[0][k], three[1][k], three[2][k]
        a = ((v2 - v1) * (y3 - y1) - (v3 - v1) * (y2 - y1)) / det
        b = ((v3 - v1) * (x2 - x1) - (v2 - v1) * (x3 - x1)) / det
        out += [a, b, v1 - a * x1 - b * y1]
    return out


def tilt(layer, three=BASE, stand=STAND):
    k = FINAL * 4
    where = [tuple(v * k for v in world(*p)) for p in stand]
    big = layer.transform((BOX[2] * k, BOX[3] * k), Image.AFFINE, fit(three, where), Image.BICUBIC)
    return shrink(big)


def shrink(big):
    """Down to game size, without dark or pale fringes round the edges."""
    return big.convert("RGBa").resize((BOX[2] * FINAL, BOX[3] * FINAL), Image.LANCZOS).convert("RGBA")


def cut(painting, shapes):
    k = 4
    mask = Image.new("L", (painting.width * k, painting.height * k))
    for s in shapes:
        ImageDraw.Draw(mask).polygon([(x * k, y * k) for x, y in s], fill=255)
    out = painting.convert("RGBA")
    out.putalpha(mask.resize(painting.size, Image.LANCZOS))
    return out


def frame(painting):
    """The posts and beams, the posts shortened."""
    out = Image.new("RGBA", painting.size)
    for left, corner, right, first, last, top, n in POSTS:
        foot = BASE[n][1]
        strip = painting.crop((left, first, right, last)).convert("RGBA").resize(
            (right - left + 2, foot - top), Image.LANCZOS)
        layer = Image.new("RGBA", painting.size)
        layer.paste(strip, (left - 1, top))
        l_up, r_up = round((corner - left) * 0.38), round((right - corner) * 0.3)
        shape = [(left - 1, top), (right + 1, top), (right + 1, foot - r_up), (corner, foot), (left - 1, foot - l_up)]
        layer = cut_alpha(layer, shape)
        ImageDraw.Draw(layer).line([(left, foot - l_up), (corner, foot - 1), (right, foot - r_up)], fill=INK, width=3)
        out.alpha_composite(layer)
    out.alpha_composite(long_beam(painting))
    out.alpha_composite(cut(painting, BEAMS))
    return out


def long_beam(painting):
    k = 4
    big = Image.new("RGBA", (painting.width * k, painting.height * k))
    d = ImageDraw.Draw(big)
    r, g, b = painting.getpixel((466, 217))                          # its own wood, where it shows
    shape = [(x * k, y * k) for x, y in LONG_BEAM]
    d.polygon(shape, fill=(r, g, b, 255))
    (x1, y1), (x2, y2) = LONG_BEAM[0], LONG_BEAM[1]
    rnd = random.Random(3)
    for _ in range(14):                                              # a little grain
        t, long, down = rnd.uniform(0, 0.8), rnd.uniform(0.06, 0.2), rnd.uniform(4, 14)
        a, z = [(k * (x1 + (x2 - x1) * u), k * (y1 + (y2 - y1) * u + down)) for u in (t, t + long)]
        d.line([a, z], fill=(int(r * 0.8), int(g * 0.76), int(b * 0.72), 255), width=k)
    d.line(shape + shape[:2], fill=INK, width=3 * k, joint="curve")
    return big.resize(painting.size, Image.LANCZOS)


def roof_of(painting, shape):
    """The roof, with the boards in its open end behind it."""
    out = cut(painting, GABLE)
    out.alpha_composite(cut(painting, [shape]))
    return out


def cut_alpha(layer, shape):
    mask = Image.new("L", layer.size)
    ImageDraw.Draw(mask).polygon(shape, fill=255)
    layer.putalpha(ImageChops.multiply(layer.getchannel("A"), mask))
    return layer


def snowy(roof, seed=4):
    """Snow lying on the roof, thinner toward the eaves."""
    rnd = random.Random(seed)
    mask = Image.new("L", roof.size)
    d = ImageDraw.Draw(mask)
    d.polygon(FAR_SLOPE, fill=235)
    d.polygon(SLOPE, fill=240)
    for i in range(26):                                            # bare patches along the eaves
        t = i / 25
        x, y = 303 + (618 - 303) * t, 266 + (137 - 266) * t
        r = rnd.uniform(3, 13)
        d.ellipse((x - r * 1.5, y - r, x + r * 1.5, y + r * 0.7), fill=0)
    mask = ImageChops.multiply(mask.filter(ImageFilter.GaussianBlur(2)), roof.getchannel("A"))
    shade = roof.convert("L").filter(ImageFilter.GaussianBlur(5)).point(lambda v: 205 + v // 5)
    snow = Image.merge("RGBA", (shade.point(lambda v: v - 6), shade, shade.point(lambda v: min(255, v + 5)), mask))
    out = roof.copy()
    out.alpha_composite(snow)
    return out


def drawn(draw):
    """A layer drawn by hand at a big size, in finished-picture units."""
    big = Image.new("RGBA", (BOX[2] * BIG, BOX[3] * BIG))
    draw(big, lambda x, y, up=0: tuple(v * BIG for v in world(x, y, up)))
    return shrink(big)


def floor(big, pt):
    """Packed earth, worn soft at the edges."""
    size = big.size
    noise = Image.effect_noise((size[0] // 10, size[1] // 10), 46).resize(size, Image.BICUBIC).filter(ImageFilter.GaussianBlur(6))
    mask = Image.new("L", size)
    ImageDraw.Draw(mask).polygon([pt(2, 2), pt(W, 2), pt(W, D), pt(2, D)], fill=255)
    mask = ImageChops.multiply(mask.filter(ImageFilter.GaussianBlur(22)), noise.point(lambda v: min(255, 150 + v)))
    tone = [noise.point(lambda v, c=c: max(0, min(255, int(c + (v - 128) * 0.25)))) for c in (166, 136, 98)]
    big.paste(Image.merge("RGBA", (*tone, mask)), (0, 0))


def plank(big, a, b, wide, colour, rnd):
    """A fallen board from a to b, with a little grain."""
    (x1, y1), (x2, y2) = a, b
    n = ((x2 - x1) ** 2 + (y2 - y1) ** 2) ** 0.5
    nx, ny = -(y2 - y1) / n * wide / 2, (x2 - x1) / n * wide / 2
    d = ImageDraw.Draw(big)
    shape = [(x1 + nx, y1 + ny), (x2 + nx, y2 + ny), (x2 - nx, y2 - ny), (x1 - nx, y1 - ny)]
    d.polygon(shape, fill=colour + (255,))
    for _ in range(4):
        t, u, off = rnd.uniform(0.05, 0.5), rnd.uniform(0.2, 0.45), rnd.uniform(-0.7, 0.7)
        d.line([(x1 + (x2 - x1) * t + nx * off, y1 + (y2 - y1) * t + ny * off),
                (x1 + (x2 - x1) * (t + u) + nx * off, y1 + (y2 - y1) * (t + u) + ny * off)],
               fill=tuple(int(c * 0.72) for c in colour) + (255,), width=4)
    d.line(shape + [shape[0], shape[1]], fill=INK, width=7, joint="curve")


def fallen(big, pt):
    """The boards that came down across both open sides."""
    rnd = random.Random(11)
    grey, brown, pale = (150, 134, 112), (126, 106, 82), (172, 154, 126)
    for a, b, wide, colour in [
            (pt(W + 2, 86, 0), pt(W - 2, 40, 27), 46, brown), (pt(W + 1, 14, 0), pt(W - 2, 62, 24), 44, grey),
            (pt(8, D + 1, 2), pt(56, D - 2, 26), 46, grey), (pt(62, D + 2, 1), pt(22, D - 1, 20), 42, brown),
            (pt(W + 6, 8, 1), pt(W + 7, 74, 1), 40, pale), (pt(4, D + 6, 1), pt(50, D + 7, 1), 38, pale)]:
        plank(big, a, b, wide, colour, rnd)


def inside_dark(big, pt):
    ImageDraw.Draw(big).polygon([pt(4, 4), pt(W - 2, 4), pt(W - 2, D - 2), pt(4, D - 2)], fill=(74, 58, 46, 255))


def hole(roof):
    """A few shakes gone, with the rafters showing."""
    k = 4
    big = Image.new("RGBA", (roof.width * k, roof.height * k))
    d = ImageDraw.Draw(big)
    edge = [(322, 118), (352, 104), (366, 109), (402, 95), (428, 112), (421, 121), (440, 134), (404, 150), (392, 146), (356, 160), (338, 143), (345, 137)]
    d.polygon([(x * k, y * k) for x, y in edge], fill=(58, 44, 36, 255))
    inner = Image.new("L", big.size)
    ImageDraw.Draw(inner).polygon([(x * k, y * k) for x, y in edge], fill=255)
    bars = Image.new("RGBA", big.size)
    b = ImageDraw.Draw(bars)
    for x in (338, 372, 406):
        b.line([(x * k, 96 * k), ((x + 62) * k, 140 * k)], fill=INK, width=11 * k)
        b.line([(x * k, 96 * k), ((x + 62) * k, 140 * k)], fill=(142, 108, 74, 255), width=7 * k)
    bars.putalpha(ImageChops.multiply(bars.getchannel("A"), inner))
    big.alpha_composite(bars)
    d.line([(x * k, y * k) for x, y in edge + edge[:2]], fill=INK, width=4 * k, joint="curve")
    out = roof.copy()
    out.alpha_composite(big.resize(roof.size, Image.LANCZOS))
    return out


def tool_rack():
    """Gemini's peg rail (batch 5), two tiles long, along the left side."""
    im = Image.open(os.path.join(RAW, "workshop", "tool_rack.png")).convert("RGB")
    bg = Image.new("RGB", im.size, im.getpixel((6, 6)))
    diff = ImageChops.difference(im, bg).convert("L").point(lambda v: 0 if v < 24 else min(255, (v - 24) * 9))
    out = im.convert("RGBA")
    out.putalpha(diff)
    w, h = im.size
    # its two feet, and straight up from the left one
    left, right = (0.225 * w, 0.765 * h), (0.715 * w, 0.612 * h)
    up = (left[0], left[1] - 0.45 * h)
    k = FINAL * 4
    a, b = world(5, D - 6), world(5, 54)
    where = [tuple(v * k for v in p) for p in (a, b, (a[0], a[1] - 27))]
    big = out.transform((BOX[2] * k, BOX[3] * k), Image.AFFINE, fit([left, right, up], where), Image.BICUBIC)
    return shrink(big)


def bench():
    """The painted workbench, two tiles long, along the back."""
    im = Image.open(os.path.join(OUT, "workbench.png")).convert("RGBA")
    s = 0.86
    w, h = round(im.width * s), round(im.height * s)
    out = Image.new("RGBA", (BOX[2] * FINAL, BOX[3] * FINAL))
    foot = world(67, 22)                              # its nearest leg
    out.alpha_composite(im.convert("RGBa").resize((w, h), Image.LANCZOS).convert("RGBA"),
                        (round(foot[0] * FINAL - 0.66 * w), round(foot[1] * FINAL - 0.97 * h)))
    return out


def save(im, name):
    im.save(os.path.join(OUT, "structures", name + ".png"))


def paint_mask(im, name):
    """The paint tins colour the timber: everything on the picture but its ink lines."""
    mask = Image.new("RGB", im.size)
    px, dots = im.load(), mask.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a >= 100 and max(r, g, b) >= 70:
                dots[x, y] = (255, 0, 0)
    mask.save(os.path.join(OUT, name + "_mask.png"))


def main():
    good = Image.open(os.path.join(RAW, "workshop", "shed_mended.png")).convert("RGB")
    old = Image.open(os.path.join(RAW, "workshop", "shed_weathered.png")).convert("RGB")
    roof, timber = roof_of(good, ROOF), frame(good)
    save(tilt(roof), "workshop_roof")
    save(tilt(snowy(roof)), "workshop_roof_winter")
    posts = tilt(timber)
    save(posts, "workshop_posts")
    save(drawn(floor), "workshop_floor")
    save(tool_rack(), "workshop_rack")
    save(bench(), "workshop_bench")
    # the back corner's post, seen between the others
    back = Image.new("RGBA", good.size)
    strip = good.crop((545, 182, 577, 345)).convert("RGBA").resize((32, 116), Image.LANCZOS)
    x, y = BASE[0][0] + BASE[2][0] - BASE[1][0], BASE[0][1] + BASE[2][1] - BASE[1][1]
    back.paste(strip, (x - 16, y - 116))
    save(tilt(back), "workshop_back")
    # as she finds it: grey, a hole in the roof, boards down across the open sides
    dull = lambda im: Image.merge("RGBA", (*ImageEnhance.Brightness(ImageEnhance.Color(im.convert("RGB")).enhance(0.55)).enhance(0.86).split(), im.getchannel("A")))
    worn = roof_of(old, WEATHERED)
    for name, top in (("workshop_broken", hole(worn)), ("workshop_broken_winter", hole(snowy(worn, 9)))):
        out = drawn(floor)
        out.alpha_composite(drawn(inside_dark))
        out.alpha_composite(tilt(dull(back)))
        out.alpha_composite(tilt(dull(frame(old))))
        out.alpha_composite(drawn(fallen))
        out.alpha_composite(tilt(top))
        save(out, name)
    paint_mask(posts, "workshop_posts")
    paint_mask(tilt(back), "workshop_back")
    print("anchor for all of them: { %g, %g }" % (-BOX[0] * FINAL, -BOX[1] * FINAL))


main()
