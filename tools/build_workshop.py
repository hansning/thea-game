#!/usr/bin/env python3
"""Cut the open workshop out of Hans's Gemini farmhouse scenes (Hans, 2026-12-24:
an open space with a roof, for the tools and a workbench).

art_raw/workshop/shed_mended.png and shed_weathered.png are the same open shed from
two of those scenes. This cuts out the roof and the timber frame, shortens the
posts to suit the hero, pulls it all square to the game's grid, and adds the painted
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

# Everything is squared to the game's grid (Hans, 2026-12-24): each piece of the painting is
# pulled by its corners until its edges run along the tile lines. Heights are in screen units.
WIDE, TALL = 0.222, 0.327        # a post: screen units to a painting pixel, across and up
IN = 3                           # the posts stand this far in from the footprint's edge
BEAM = 39                        # the underside of the beams
EAVES, RIDGE, OVER = 52, 73, 8    # the roof's lower edge, its top, and how far it hangs over

ROOF = [(14, 178), (52, 161), (92, 149), (150, 121), (197, 102), (258, 78), (294, 65), (330, 49), (408, 31), (441, 20),
        (461, 31), (462, 37), (494, 58), (494, 62), (531, 79), (532, 84), (576, 107), (576, 114), (620, 137), (618, 150),
        (576, 163), (533, 174), (531, 189), (505, 198), (497, 196), (430, 222), (428, 229), (394, 241), (345, 258),
        (305, 278), (300, 277), (262, 253), (230, 232), (195, 211), (165, 191), (128, 167), (118, 163), (75, 182),
        (23, 194), (14, 185)]
WEATHERED = [(13, 173), (45, 168), (90, 150), (130, 132), (190, 111), (250, 88), (310, 68), (350, 56), (390, 44),
             (420, 24), (433, 28), (434, 38), (430, 42), (520, 90), (620, 135), (619, 148), (577, 163), (572, 170),
             (530, 180), (505, 198), (500, 199), (430, 222), (395, 240), (353, 258), (305, 279), (300, 278), (262, 254),
             (225, 231), (195, 211), (165, 192), (130, 167), (118, 163), (80, 180), (22, 195), (14, 188)]
SLOPE = [(128, 150), (458, 33), (618, 137), (303, 266)]          # the near side of the roof
FAR_SLOPE = [(16, 178), (150, 118), (330, 46), (441, 21), (440, 30), (125, 148), (80, 166)]
# the corners that get pulled into place: the ridge's near and far ends, the eaves'
# far and near ends, and two points along the eaves on the other side
MENDED_AT = [(128, 158), (455, 36), (619, 140), (303, 266), (18, 178), (330, 48)]
WEATHERED_AT = [(130, 155), (432, 38), (619, 137), (303, 265), (16, 175), (310, 68)]
# the end beam and three braces, cut from the painting
END_BEAM = [(54, 187), (66, 186), (85, 190), (100, 196), (130, 205), (170, 218), (205, 231), (240, 246), (255, 254), (264, 257),
            (280, 264), (280, 279), (268, 280), (240, 269), (180, 246), (100, 218), (85, 210), (62, 208), (54, 204)]
END_BRACE = [(250, 277), (262, 279), (276, 295), (276, 309), (264, 303)]
LONG_BRACES = [
    [(309, 293), (328, 273), (344, 266), (340, 282), (309, 310)],
    [(520, 203), (533, 199), (546, 205), (546, 222), (535, 213)],
]
# the long side's beam is half hidden by the eaves in the painting, so it's drawn whole
LONG_BEAM = [(292, 273), (590, 157), (590, 174), (292, 291)]
# each post: left edge, corner between its two faces, right edge, and the clean rows to take it from
LEFT_POST, FRONT_POST, RIGHT_POST = (75, 90, 97, 214, 318), (278, 291, 306, 285, 402), (547, 559, 573, 205, 318)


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


def pull(layer, three, places):
    """Pull a piece of the painting so its points `three` land on `places` (world x, y, height), at 4x."""
    return pull_to(layer, three, [world(*p) for p in places])


def pull_to(layer, three, places):
    """The same, with places in screen units in the finished picture."""
    k = FINAL * 4
    where = [tuple(v * k for v in p) for p in places]
    return layer.transform((BOX[2] * k, BOX[3] * k), Image.AFFINE, fit(three, where), Image.BICUBIC)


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


def stack(*layers):
    """Pieces on top of each other, down to game size."""
    big = Image.new("RGBA", (BOX[2] * FINAL * 4, BOX[3] * FINAL * 4))
    for layer in layers:
        big.alpha_composite(layer)
    return shrink(big)


def post(painting, which, x, y, foot=0, top=BEAM + 5):
    """A post standing at world (x, y), from one height to another."""
    left, corner, right, first, last = which
    tall = round((top - foot) / TALL)
    lean = 0.5 * WIDE / TALL                                    # its foot follows the tile lines
    l_up, r_up = round((corner - left) * lean), round((right - corner) * lean)
    layer = Image.new("RGBA", (right + 10, tall + 10))
    strip = painting.crop((left, first, right, last)).convert("RGBA")
    layer.paste(strip.resize((right - left + 2, tall), Image.LANCZOS), (left - 1, 0))
    layer = cut_alpha(layer, [(left - 1, 0), (right + 1, 0), (right + 1, tall - r_up), (corner, tall), (left - 1, tall - l_up)])
    ImageDraw.Draw(layer).line([(left, tall - l_up), (corner, tall - 1), (right, tall - r_up)], fill=INK, width=3)
    px, py = world(x, y, foot)
    return pull_to(layer, [(corner, tall), (corner + 10, tall), (corner, tall - 10)],
                   [(px, py), (px + 10 * WIDE, py), (px, py - 10 * TALL)])


def across(layer, y):
    """The painted end beam, squared up along the short side at world y."""
    return pull(layer, [(90, 213), (291, 284), (90, 203)], [(IN, y, BEAM), (W - IN, y, BEAM), (IN, y, BEAM + 10 * TALL)])


def along(layer, x):
    """The long beam, squared up along the long side at world x."""
    (x1, _), _, (x2, y2), (_, y1) = LONG_BEAM
    y3 = y1 + (y2 - y1) * (559 - x1) / (x2 - x1)
    return pull(layer, [(x1, y1), (559, y3), (x1, y1 - 10)], [(x, D - IN, BEAM), (x, IN, BEAM), (x, D - IN, BEAM + 10 * TALL)])


def back_beams(painting):
    """The two beams that meet on the back post, in one piece so the corner is clean (Hans):
    flush with the posts' faces, with their tops showing. Each face takes the painting's own wood."""
    k = FINAL * 4
    big = Image.new("RGBA", (BOX[2] * k, BOX[3] * k))
    d = ImageDraw.Draw(big)
    at = lambda x, y, up: tuple(v * k for v in world(x, y, up))
    light, dark = painting.getpixel((466, 217)), painting.getpixel((200, 238))
    pale = tuple(min(255, int(c * 1.14) + 8) for c in light)
    back, low, high = IN - 5, BEAM, BEAM + 7                     # (a beam is as thick as a post)
    left, right = D - IN, W - IN
    rnd = random.Random(5)

    def face(shape, colour, grain=None):
        d.polygon([at(*p) for p in shape], fill=colour + (255,))
        for _ in range(9 if grain else 0):                       # a little grain, along the beam
            t, long, up = rnd.uniform(0.04, 0.75), rnd.uniform(0.06, 0.2), rnd.uniform(low + 1.5, high - 1.5)
            d.line([at(*grain(t), up), at(*grain(t + long), up)], fill=tuple(int(c * 0.8) for c in colour) + (255,), width=4)
        ring = [at(*p) for p in shape + shape[:2]]
        d.line(ring, fill=INK, width=6, joint="curve")

    face([(IN, IN, low), (IN, left, low), (IN, left, high), (IN, IN, high)], light, lambda t: (IN, IN + (left - IN) * t))
    face([(IN, IN, low), (right, IN, low), (right, IN, high), (IN, IN, high)], dark, lambda t: (IN + (right - IN) * t, IN))
    face([(back, left, low), (IN, left, low), (IN, left, high), (back, left, high)], dark)          # their sawn ends
    face([(right, back, low), (right, IN, low), (right, IN, high), (right, back, high)], light)
    face([(back, back, high), (right, back, high), (right, IN, high), (IN, IN, high), (IN, left, high), (back, left, high)], pale)
    return big


def back_frame(painting):
    """The back corner's post, and the two beams resting on it."""
    return [post(painting, RIGHT_POST, IN, IN, 0, BEAM + 1), back_beams(painting)]


def side_posts(painting):
    return [post(painting, LEFT_POST, IN, D - IN, 0, BEAM + 1), post(painting, RIGHT_POST, W - IN, IN, 0, BEAM + 1)]


def front_frame(painting):
    """The near post, its two beams and their braces."""
    return [post(painting, FRONT_POST, W - IN, D - IN),
            along(long_beam(painting), W - IN), along(cut(painting, LONG_BRACES), W - IN),
            across(cut(painting, [END_BEAM, END_BRACE]), D - IN)]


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


def raise_roof(painting, roof, at):
    """The two slopes, each pulled onto the grid, and the short post under the ridge."""
    ridge = [(W / 2, D + OVER, RIDGE), (W / 2, -OVER, RIDGE)]
    k = 4
    (x1, y1), (x2, y2) = at[0], at[1]
    CAP = 13                                                      # the ridge cap goes with the near side
    over = lambda x: y1 + (y2 - y1) / (x2 - x1) * (x - x1) - CAP
    mask = Image.new("L", (roof.width * k, roof.height * k))
    ImageDraw.Draw(mask).polygon([(v * k, w * k) for v, w in [
        (x1 - 14, over(x1 - 14)), (roof.width, over(roof.width)), (roof.width, roof.height), (x1 - 14, roof.height)]], fill=255)
    mask = mask.resize(roof.size, Image.LANCZOS)
    near, far = roof.copy(), roof.copy()
    near.putalpha(ImageChops.multiply(roof.getchannel("A"), mask))
    ImageDraw.Draw(mask).polygon([(0, over(x1 - 14)), (x1 - 14, over(x1 - 14)), (x1 - 4, y1 + 6), (x1 - 14, 200), (0, 200)], fill=0)
    ImageDraw.Draw(mask).rectangle((at[5][0] + 20, 0, *roof.size), fill=255)      # (past there it's only the cap's end)
    far.putalpha(ImageChops.multiply(roof.getchannel("A"), ImageChops.invert(mask)))
    corners = [world(*p) for p in ridge + [(W + OVER, D + OVER, EAVES)]]
    a, b, c, d, e, f = fit(corners, [at[0], at[1], at[3]])          # painting to picture, for the near side
    seam = [(a * x + b * y + c, d * x + e * y + f) for x, y in ((x1, y1 - CAP + 3), (x2, y2 - CAP + 3))]
    # The far side is only a sliver in the painting, and it narrows. Its eaves are pulled parallel
    # to the ridge, and what that leaves open by the ridge is filled in its own colour.
    eaves = world(-OVER, D + OVER, EAVES), world(-OVER, -OVER, EAVES)
    t = 0.88
    along_it = tuple(p + (q - p) * t for p, q in zip(*eaves))
    k = FINAL * 4
    fill = Image.new("RGBA", (BOX[2] * k, BOX[3] * k))
    shape = [tuple(v * k for v in p) for p in (eaves[0], eaves[1], corners[1], corners[0])]
    patch = roof.crop((190, 112, 206, 118)).resize((1, 1), Image.BOX).getpixel((0, 0))
    ImageDraw.Draw(fill).polygon(shape, fill=patch[:3] + (255,))
    ImageDraw.Draw(fill).line(shape[:3], fill=INK, width=6, joint="curve")
    return [post(painting, LEFT_POST, W / 2, D - IN, BEAM + 6, RIDGE - 3), fill,
            pull_to(far, [at[4], at[5], (x1, y1 - CAP)], [eaves[0], along_it, seam[0]]),
            pull_to(near, [at[0], at[1], at[3]], corners)]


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
    w, h = round(im.width * s), round(im.height * s * 0.88)      # (a little flatter, so its top follows the tile lines)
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
    roof = cut(good, [ROOF])
    save(stack(*raise_roof(good, roof, MENDED_AT)), "workshop_roof")
    save(stack(*raise_roof(good, snowy(roof), MENDED_AT)), "workshop_roof_winter")
    for name, pieces in (("workshop_back", back_frame(good)), ("workshop_sides", side_posts(good)), ("workshop_posts", front_frame(good))):
        timber = stack(*pieces)
        save(timber, name)
        paint_mask(timber, name)
    save(drawn(floor), "workshop_floor")
    save(tool_rack(), "workshop_rack")
    save(bench(), "workshop_bench")
    # as she finds it: grey, a hole in the roof, boards down across the open sides
    dull = lambda im: Image.merge("RGBA", (*ImageEnhance.Brightness(ImageEnhance.Color(im.convert("RGB")).enhance(0.55)).enhance(0.86).split(), im.getchannel("A")))
    worn = cut(old, [WEATHERED])
    for name, top in (("workshop_broken", hole(worn)), ("workshop_broken_winter", hole(snowy(worn, 9)))):
        out = drawn(floor)
        out.alpha_composite(drawn(inside_dark))
        out.alpha_composite(dull(stack(*back_frame(old))))
        out.alpha_composite(dull(stack(*side_posts(old), *front_frame(old))))
        out.alpha_composite(drawn(fallen))
        out.alpha_composite(stack(*raise_roof(old, top, WEATHERED_AT)))
        save(out, name)
    print("anchor for all of them: { %g, %g }" % (-BOX[0] * FINAL, -BOX[1] * FINAL))


main()
