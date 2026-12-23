#!/usr/bin/env python3
"""Pack Hans's see-through Gemini sheets (glass, plastic; 2026-12-22).

Use: python3 tools/pack_see_through.py <folder>
(the sheets are kept in /mnt/project-files/thea/gemini-art/batch5-7/)

The sheets are painted on light grey. Where the grey shows through a pane, the
picture has to be see-through in the game too, so this works out how clear each
pixel is from how far it is from the grey (clear_glass). It makes:
  assets/sprites/painted/covers.png   cold frame and low tunnel, then insect netting (each a
                                      row for summer, a row for winter; data/painted.lua)
  assets/sprites/painted/farm_things.png   bee hotel, wind chime, signposts, gatepost,
                                      corner stake and the canoe
  art_raw/buildings/greenhouse.png, poly_tunnel.png, their _winter pictures and
  poly_tunnel_frame.png (then run tools/pack_buildings.py). It prints their base
  corners for data/building_base.lua.
Needs Python 3, Pillow and numpy.
"""
import glob
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import pack_game_art as pga
import pack_painted as pp
from pack_gemini_pieces import biggest_shape, save

BUILDING_WIDTH = 448      # (tools/pack_buildings.py WIDTH)

# name: sheet, the box to cut out, then the left, front and right corners of
# its base on the sheet, measured by eye.
BUILDINGS = {
    "greenhouse": ("620b4baa", (130, 40, 1060, 860), (158, 670, 555, 835, 1032, 619)),
    "greenhouse_winter": ("620b4baa", (130, 905, 1060, 1730), (158, 1537, 556, 1697, 1034, 1479)),
    "poly_tunnel": ("0cabc5e0", (100, 100, 860, 750), (117, 518, 520, 732, 840, 570)),
    "poly_tunnel_frame": ("0cabc5e0", (985, 100, 1740, 750), (1000, 518, 1402, 732, 1722, 570)),
    "poly_tunnel_winter": ("0cabc5e0", (1810, 90, 2670, 790), (1881, 518, 2284, 727, 2604, 565)),
}
TUNNEL = [("1f4cfe85", (60, 835, 930, 1440), (145, 1262, 415, 1378, 832, 1190)),
          ("1f4cfe85", (1810, 835, 2680, 1440), (1905, 1257, 2166, 1375, 2590, 1190))]
# the insect netting is painted 715 higher on the same sheet, in the same shape
NET = [(sheet, (x1, y1 - 715, x2, y2 - 715), (lx, ly - 715, fx, fy - 715, rx, ry - 715))
       for sheet, (x1, y1, x2, y2), (lx, ly, fx, fy, rx, ry) in TUNNEL]
FRAME = [("620b4baa", (1300, 190, 2200, 840), (1348, 602, 1822, 812, 2155, 652)),
         ("620b4baa", (1290, 1040, 2200, 1715), (1346, 1459, 1821, 1670, 2155, 1509))]
# the cold frame's four panes: the boards painted behind them are faded, so
# the bed and what grows in it show through
PANES = [((1395, 448), (1660, 250), (1745, 278), (1465, 483)), ((1500, 490), (1770, 290), (1860, 318), (1585, 530)),
         ((1632, 545), (1912, 338), (1985, 362), (1710, 575)), ((1745, 590), (2020, 385), (2110, 412), (1835, 640))]
# where the snow lies on the greenhouse (its panes have white streaks as big as snow)
GREENHOUSE_SNOW = [((130, 1340), (130, 1140), (340, 1060), (800, 905), (890, 950), (855, 990), (600, 1070), (420, 1145),
                    (330, 1130), (175, 1250), (170, 1340)),
                   ((495, 1295), (765, 1295), (650, 1375), (590, 1470), (540, 1405)),
                   ((830, 1275), (955, 1105), (1060, 1180), (1050, 1275), (960, 1295))]
PANE_SHIFT = [(0, 0), (3, 857)]       # where they are on the winter picture

CELL, ANCHOR = (92, 108), (46, 86)    # covers.png: a cell, and where the tile's middle is in it

THING = (112, 96)                     # farm_things.png: a cell (things stand 4 above its bottom)
CANOE = (1250, 1030, 1780, 1600)
# along the inside of its near edge: what's below this is drawn in front of Thea's legs
CANOE_NEAR = ((40, 412), (78, 412), (165, 393), (250, 362), (320, 322), (385, 272), (440, 208), (475, 140), (495, 70), (530, 40))


def outside(im):
    """255 where the plain grey round the picture is (joined to its edge)."""
    flat = im.convert("RGB").filter(ImageFilter.MedianFilter(3))
    marked = Image.new("RGB", (im.width + 2, im.height + 2), flat.getpixel((0, 0)))
    marked.paste(flat, (1, 1))
    ImageDraw.floodfill(marked, (0, 0), (255, 0, 255), thresh=24)
    a = np.asarray(marked)[1:-1, 1:-1]
    return (a[..., 0] == 255) & (a[..., 1] == 0) & (a[..., 2] == 255)


def clear_glass(im, snowy=False, flake=9, fade=None, glass=None, mesh=False):
    """The grey background becomes clear, and so does the grey behind glass."""
    im = im.convert("RGB")
    grey = np.array(pp.background_colour(im.convert("RGBA"))[:3], np.float32)
    c = np.asarray(im).astype(np.float32)
    dark = np.clip((grey - c) / grey, 0, 1).max(axis=2)              # wood, metal, stone, ink
    light = np.clip((c - grey) / (255 - grey), 0, 1).max(axis=2)     # shine, white plastic, snow
    solid = np.clip((dark - 0.17) / 0.10, 0, 1)
    if not mesh:                    # (closing gaps would fill in the netting's holes)
        # close the pale shine along a hoop or a post, so it isn't a hole in it
        closed = Image.fromarray((solid * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MinFilter(9))
        solid = np.maximum(solid, np.asarray(closed) / 255)
    shine = light * 0.5
    if snowy is not False:
        # snow is solid, with its blue shading: start in the big white patches and
        # spread as far as the dark outline (flakes and streaks on the plastic are smaller than flake)
        white = Image.fromarray(((c.min(axis=2) > 236) * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(flake))
        room = (light > 0.1) & (dark < 0.28) & ~outside(im)
        if snowy is not True:
            room &= snowy
        snow = (np.asarray(white) > 0) & room
        size = 0
        while snow.sum() > size:
            size = snow.sum()
            for _ in range(8):
                grown = Image.fromarray((snow * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))
                snow = (np.asarray(grown) > 0) & room
        shine = np.maximum(shine, snow * 1.0)
    alpha = np.maximum(np.maximum(dark, shine), solid)
    if mesh:
        alpha = np.minimum(1, alpha * 1.8)      # (so fine threads still show at the game's size)
    alpha[outside(im)] = 0
    if fade is not None:
        alpha = alpha * fade
    if glass is not None:           # stones seen through the glass: nearly gone (the real room is behind it)
        alpha = np.where((c[..., 0] - c[..., 2] > 10) & glass, alpha * 0.2, alpha)
    # take the grey out of the half-clear pixels' own colour
    a = np.maximum(alpha, np.maximum(dark, light))[..., None]
    own = np.clip(grey + (c - grey) / np.maximum(a, 0.02), 0, 255)
    alpha[alpha < 0.03] = 0
    return Image.fromarray(np.dstack([own, alpha * 255]).astype(np.uint8), "RGBA")


def cut(folder, sheet, box, **how):
    with Image.open(glob.glob(os.path.join(folder, "*" + sheet + ".*"))[0]) as opened:
        return clear_glass(opened.crop(box), **how)


def fitted(im, box, base, sides):
    """Stand a picture on the game's ground: its front corner at (300, 400) of
    a 700 x 500 picture, both bases rising 1 in 2 (as src/world_draw.lua
    placeBuildingArt does). sides = how wide its two walls are together."""
    lx, ly, fx, fy, rx, ry = base
    sl, sr = (fy - ly) / (fx - lx), (fy - ry) / (rx - fx)
    sx = sides / (rx - lx)
    sy = sx / (sl + sr)
    k = 0.5 * sx - sl * sy
    # Pillow wants the way back: from the new picture to the old one
    big = 4                                       # (made bigger, then shrunk, so it stays smooth)
    px = im.convert("RGBa")
    ox, oy = fx - box[0], fy - box[1]
    way = (1 / (sx * big), 0, ox - 300 / sx,
           -k / (sx * sy * big), 1 / (sy * big), oy - 400 / sy + k * 300 / (sx * sy))
    out = px.transform((700 * big, 500 * big), Image.Transform.AFFINE, way, Image.Resampling.BICUBIC)
    return out.resize((700, 500), Image.Resampling.BOX).convert("RGBA")


def tunnel_tiles(full):
    """One tile of tunnel each: alone, the front end, the middle, the back end.
    A tile has two hoops. The painting is three hoops long, and every hoop looks
    like the next, so one hoop's strip can be repeated: 16 pixels right, 8 up."""
    def strip(x1, x2, back=0):
        layer = Image.new("RGBA", full.size, (0, 0, 0, 0))
        layer.paste(full.crop((300 + x1, 0, 300 + x2, 500)), (300 + x1 - back, back // 2))
        return layer
    front, middle, end = (-300, 7), (7, 23), (23, 400)
    made = []
    for parts in ([strip(*front), strip(*end, 16)], [strip(*front), strip(*middle)],
                  [strip(*middle, 16), strip(*middle)], [strip(*middle, 16), strip(*end, 16)]):
        made.append(Image.alpha_composite(*parts))
    return made


def farm_things(folder):
    """Five across: the bee hotel, the chime still and blowing, the two
    signposts; then a gatepost, a stake, the canoe, and its near side alone."""
    pga.SHEETS["things"] = ("666c80bb", 5, 2)
    out = Image.new("RGBA", (THING[0] * 5, THING[1] * 2), (0, 0, 0, 0))

    def put(i, art, x, y):
        out.paste(art, (i % 5 * THING[0] + x, i // 5 * THING[1] + y))

    def shrink(art, s):
        return art.resize((round(art.width * s), round(art.height * s)), Image.Resampling.LANCZOS)
    # sheet row and column, how tall it is, and where its post stands (part of its width)
    for i, (name, row, col, tall, foot) in enumerate((
            ("bee_hotel", 1, 1, 74, 0.5), ("chime", 1, 2, 78, 0.2), ("chime_blown", 1, 3, 78, 0.17), ("sign", 1, 4, 72, 0.41),
            ("signs", 1, 5, 74, 0.56), ("gatepost", 2, 2, 52, 0.5), ("stake", 2, 3, 32, 0.3))):
        if "chime" in name:
            # (grey shows between its tubes and strings: treated like glass)
            art = cut(folder, "666c80bb", (467 * (col - 1) + 8, 0, 467 * col - 8, 876))
            art = art.crop(art.getbbox())
        else:
            art = pga.piece([folder], "things", row, col, loose=False)
        art = shrink(art, tall / art.height)
        put(i, art, round(THING[0] / 2 - art.width * foot), THING[1] - 4 - art.height)
    # The canoe runs off its even cell, so it's cut by hand. It was painted
    # steeper than the game's 1 in 2, so it's tilted to match.
    with Image.open(glob.glob(os.path.join(folder, "*666c80bb.*"))[0]) as opened:
        im = opened.crop(CANOE).convert("RGBA")
    pp.remove_background(im, pp.background_colour(im), True)
    im = biggest_shape(im)               # (without the end of the stake's ribbon)
    near = Image.new("L", im.size, 0)
    ImageDraw.Draw(near).polygon(list(CANOE_NEAR) + [(im.width, im.height), (0, im.height)], fill=255)
    front = im.copy()
    front.putalpha(Image.fromarray(np.minimum(np.asarray(near), np.asarray(im.getchannel("A")))))
    for i, art in ((7, im), (8, front)):
        # tilt round the middle between its two tips (280, 235)
        art = art.convert("RGBa").transform(im.size, Image.Transform.AFFINE, (1, 0, 0, -0.32, 1, 0.32 * 280), Image.Resampling.BICUBIC)
        art = shrink(art, 0.218).convert("RGBA")
        put(i, art, THING[0] // 2 - 61, THING[1] // 2 - 62)
    save(out, "farm_things")


# Gemini painted the poly tunnel's door three times as tall as Thea (Hans,
# 2026-12-22), and the greenhouse's nearly twice. This keeps the footprint and brings everything above the ground
# line down, so she fits the door.
TUNNEL_HEIGHT = 0.6
GREENHOUSE_HEIGHT = 0.72     # its walls only
GREENHOUSE_EAVE = 285        # how high its walls are on the sheet


def hoop_shape(im, base):
    """How high the end hoop stands above its ground line, 0 to 1 across it,
    read from the outline of its back half (the left end of the picture)."""
    lx, ly, fx, fy, rx, ry = base
    solid = np.asarray(im)[..., 3] > 60
    across = np.linspace(0.02, 0.5, 40)
    high = []
    for t in across:
        column = solid[:, int(round(lx + (rx - fx) * t))]
        high.append(ly + (ry - fy) * t - np.argmax(column))
    curve = np.poly1d(np.polyfit(across, high, 5))       # (smooth out bolts and pipe edges)
    return lambda t: np.maximum(0, curve(np.minimum(t, 1 - t).clip(0.02, 0.5)))


def lower(im, base, scale, hoop=None, eave=0):
    """Bring a tunnel down: every point drops by its height above the ground,
    so the ridge stays straight and the ground lines stay put. Tunnel:
    the ridge runs left to front, hoop = hoop_shape. Greenhouse: only the upright
    walls, eave high, get shorter, and the whole roof moves down as painted."""
    lx, ly, fx, fy, rx, ry = base
    a = np.asarray(im).astype(np.float32)
    a[..., :3] *= a[..., 3:] / 255                       # (so clear pixels don't bleed colour)
    h, w = a.shape[:2]
    top = eave or float(hoop(np.array(0.5)))
    rows = np.arange(-0.5 + 1 / 6, h, 1 / 3)             # three samples a pixel keep thin hoops smooth
    out = np.zeros_like(a)
    for x in range(w):
        ground = np.interp(x, [lx, fx, rx], [ly, fy, ry])
        marks = [(ground, 0.0)]                          # (row, height there), going up the picture
        back, front = (x - lx) / (rx - fx), (x - fx) / (rx - fx)
        if eave:
            marks.append((ground - eave, eave))
        elif back < 0.5:                               # the far end's hoop is the outline here
            high = float(hoop(np.array(back)))
            marks.append((ly + (ry - fy) * max(back, 0) - high, high))
        else:
            if front > 0:                            # the near end, with the door
                high = float(hoop(np.array(front)))
                marks.append((ground - high, high))
            if back >= 0.5 and front <= 0.5:             # the ridge
                along = (back - 0.5) * (rx - fx) / (fx - lx)
                marks.append((ly + (ry - fy) / 2 + (fy - ly) * along - top, top))
        ys, highs = [h + 1.0, marks[0][0]], [0.0, 0.0]
        for y, high in marks[1:]:
            if y < ys[-1] - 1:
                ys.append(y)
                highs.append(high)
        ys.append(-2.0 * h)
        highs.append(highs[-1])
        ys, highs = np.array(ys[::-1]), np.array(highs[::-1])
        src = np.interp(rows, ys + highs * (1 - scale), ys, left=-1, right=h)
        low = np.floor(src).astype(int)
        f = (src - low)[:, None]
        column = np.pad(a[:, x], ((1, 2), (0, 0)))
        got = column[(low + 1).clip(0, h + 1)] * (1 - f) + column[(low + 2).clip(0, h + 1)] * f
        out[:, x] = got[:h * 3].reshape(h, 3, 4).mean(axis=1)
    alpha = np.maximum(out[..., 3:], 1e-3)
    out[..., :3] = np.where(out[..., 3:] > 0.5, out[..., :3] * 255 / alpha, 0)
    return Image.fromarray(out.clip(0, 255).round().astype(np.uint8), "RGBA")


def main():
    folder = sys.argv[1]
    farm_things(folder)
    out = Image.new("RGBA", (CELL[0] * 5, CELL[1] * 4), (0, 0, 0, 0))

    def put(cells, column, row):
        for i, cell in enumerate(cells):
            # (300, 400) is the tile's front corner: 16 below its middle
            x, y = 300 - ANCHOR[0], 400 - 16 - ANCHOR[1]
            out.paste(cell.crop((x, y, x + CELL[0], y + CELL[1])), ((column + i) * CELL[0], row * CELL[1]))

    def tunnel(painting, snowy, mesh=False):
        sheet, box, base = painting
        return tunnel_tiles(fitted(cut(folder, sheet, box, snowy=snowy, flake=25, mesh=mesh), box, base, 80))

    for row in range(2):
        sheet, box, base = FRAME[row]
        fade = Image.new("L", (box[2] - box[0], box[3] - box[1]), 255)
        dx, dy = PANE_SHIFT[row]
        for pane in PANES:
            ImageDraw.Draw(fade).polygon([(x + dx - box[0], y + dy - box[1]) for x, y in pane], fill=80)
        art = cut(folder, sheet, box, snowy=row == 1, fade=np.asarray(fade) / 255)
        put([fitted(art, box, base, 60)], 0, row)
        put(tunnel(TUNNEL[row], row == 1), 1, row)
        put(tunnel(NET[row], row == 1, mesh=True), 1, row + 2)
    save(out, "covers")

    # the apple cellar in snow, from the winter farm sheet
    pga.SHEETS["farm_winter"] = ("a707fa47", 3, 2)
    pga.piece([folder], "farm_winter", 1, 3, half=False).save(
        os.path.join(pp.ROOT, "art_raw", "buildings", "t_cellar_winter.png"))

    hoop = None
    for name, (sheet, box, base) in BUILDINGS.items():
        glass = None
        if name.startswith("greenhouse"):
            # everything above the stones along the front
            mask = Image.new("L", (box[2] - box[0], box[3] - box[1]), 0)
            line = [(base[0] - 40, base[1] - 88), (base[2], base[3] - 72), (base[4] + 40, base[5] - 88)]
            ImageDraw.Draw(mask).polygon([(x - box[0], y - box[1]) for x, y in line] +
                                         [(box[2] - box[0], 0), (0, 0)], fill=255)
            glass = np.asarray(mask) > 0
        snowy = name.endswith("winter")
        if name == "greenhouse_winter":
            mask = Image.new("L", (box[2] - box[0], box[3] - box[1]), 0)
            for patch in GREENHOUSE_SNOW:
                ImageDraw.Draw(mask).polygon([(x - box[0], y - box[1]) for x, y in patch], fill=255)
            snowy = np.asarray(mask) > 0
        im = cut(folder, sheet, box, snowy=snowy, glass=glass, flake=9 if glass is not None else 21)
        if name.startswith("greenhouse"):
            im = lower(im, [v - box[i % 2] for i, v in enumerate(base)], GREENHOUSE_HEIGHT, eave=GREENHOUSE_EAVE)
        if name.startswith("poly_tunnel"):
            corners = [v - box[i % 2] for i, v in enumerate(base)]
            hoop = hoop or hoop_shape(im, corners)      # (from the summer one: snow hides the winter one's)
            im = lower(im, corners, TUNNEL_HEIGHT, hoop)
        im.save(os.path.join(pp.ROOT, "art_raw", "buildings", name + ".png"))
        x0, y0, x1, _ = im.getbbox()
        s = BUILDING_WIDTH / (x1 - x0)
        at = [round((v - box[i % 2] - (x0, y0)[i % 2]) * s) for i, v in enumerate(base)]
        print("  %s = { base = { %s } }," % (name, ", ".join(map(str, at))))


if __name__ == "__main__":
    main()
