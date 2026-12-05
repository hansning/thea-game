#!/usr/bin/env python3
"""tools/make_sprites.py: draws Thea's first pixel-art sprites, pixel by pixel.

Run from the repo folder:  python3 tools/make_sprites.py
It needs Python 3 and Pillow (pip3 install pillow).

Every colour comes from data/palette.lua, so the art always matches the game.
Outputs (all exact pixels, no blur):
  assets/sprites/tiles.png    ground tiles, 24x24 each
  assets/sprites/thea.png     Thea, 24x48 frames: rows = down, left, right, up;
                              columns = stand, step A, step B, crouch, reach
  assets/sprites/broom.png    a broom Thea swings (8x24)
  assets/sprites/well.png     the well (24x40, its base fills one tile)
  assets/sprites/tools.png    tool icons, 16x16: broadfork, rake, seeds, can, broom, scythe
  assets/sprites/house.png    the farmhouse outside (144x156), bed.png (24x48), table.png (24x24)
  assets/sprites/raccoon.png  raccoon, 24x24 frames facing left: walk A, walk B, eat
  assets/sprites/carrot.png   carrot growth stages 1-3, 24x24 each
  docs/sprites-contact-sheet.png  every sprite, 4x bigger, with labels

The style aims for rich 16-bit-era shading with a warm, cosy farm feel:
dark warm outlines, a light from the top left, soft two-tone shading.
All designs here are original.
"""
import os
import random
import re

from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")


# ---------------------------------------------------------------- palette
def load_palette():
    text = open(os.path.join(ROOT, "data", "palette.lua")).read()
    pal = {}
    for name, code in re.findall(r'^\s*(\w+)\s*=\s*"([0-9a-fA-F]{6})"', text, re.M):
        pal[name] = tuple(int(code[i:i + 2], 16) for i in (0, 2, 4))
    return pal


PAL = load_palette()


# ---------------------------------------------------------------- a tiny pixel canvas
class Spr:
    """A grid of colour names (None = see-through)."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = [[None] * w for _ in range(h)]

    def p(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            assert c is None or c in PAL, c
            self.px[y][x] = c

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px[y][x]
        return None

    def rect(self, x0, y0, x1, y1, c):  # inclusive corners
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.p(x, y, c)

    def ellipse(self, cx, cy, rx, ry, c):
        for y in range(self.h):
            for x in range(self.w):
                if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1:
                    self.p(x, y, c)

    def recolour_where(self, test, c):
        for y in range(self.h):
            for x in range(self.w):
                if self.px[y][x] is not None and test(x, y):
                    self.px[y][x] = c

    def outline(self, c="ink"):
        """Put a dark outline on every empty pixel that touches the sprite."""
        add = []
        for y in range(self.h):
            for x in range(self.w):
                if self.px[y][x] is None:
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        n = self.get(x + dx, y + dy)
                        if n is not None and n != c:
                            add.append((x, y))
                            break
        for x, y in add:
            self.px[y][x] = c

    def flipped(self):
        s = Spr(self.w, self.h)
        s.px = [row[::-1] for row in self.px]
        return s

    def paste(self, other, ox=0, oy=0):
        for y in range(other.h):
            for x in range(other.w):
                if other.px[y][x] is not None:
                    self.p(x + ox, y + oy, other.px[y][x])

    def image(self):
        img = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        for y in range(self.h):
            for x in range(self.w):
                c = self.px[y][x]
                if c:
                    img.putpixel((x, y), PAL[c] + (255,))
        return img


def sheet(frames, cols):
    w, h = frames[0].w, frames[0].h
    rows = (len(frames) + cols - 1) // cols
    img = Image.new("RGBA", (w * cols, h * rows), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        img.paste(f.image(), ((i % cols) * w, (i // cols) * h))
    return img


# ---------------------------------------------------------------- ground tiles
T = 24


def tile_grass(seed, flower=False):
    rng = random.Random(seed)
    s = Spr(T, T)
    s.rect(0, 0, T - 1, T - 1, "grass")
    # soft darker patches
    for _ in range(5):
        x, y = rng.randrange(T), rng.randrange(T)
        for dx in range(-2, 3):
            if rng.random() < 0.7:
                s.p((x + dx) % T, y, "grass_dark" if rng.random() < 0.3 else "grass")
    # little grass tufts: a dark "v" with a light tip
    for _ in range(6):
        x, y = rng.randrange(1, T - 2), rng.randrange(2, T)
        s.p(x, y, "grass_dark")
        s.p(x + 2, y, "grass_dark")
        s.p(x + 1, y - 1, "grass_dark")
        s.p(x, y - 1, "grass_light")
        s.p(x + 2, y - 2, "grass_light")
    for _ in range(8):
        s.p(rng.randrange(T), rng.randrange(T), "grass_light")
    if flower:
        # a small County wildflower
        fx, fy = rng.randrange(6, 17), rng.randrange(6, 17)
        petal = rng.choice(["lavender_light", "cream", "wheat_light"])
        for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
            s.p(fx + dx, fy + dy, petal)
        s.p(fx, fy, "wheat")
        s.p(fx, fy + 2, "leaf_dark")
    return s


def tile_path(seed):
    rng = random.Random(seed)
    s = Spr(T, T)
    s.rect(0, 0, T - 1, T - 1, "soil")
    for _ in range(26):
        s.p(rng.randrange(T), rng.randrange(T), rng.choice(["soil_light", "soil_dark", "soil_light"]))
    for _ in range(3):  # pebbles with a shadow under them
        x, y = rng.randrange(1, T - 3), rng.randrange(1, T - 2)
        s.p(x, y, "limestone")
        s.p(x + 1, y, "sand_light")
        s.p(x, y + 1, "driftwood")
        s.p(x + 1, y + 1, "soil_dark")
    return s


def tile_plot():
    s = Spr(T, T)
    s.rect(0, 0, T - 1, T - 1, "soil_dark")
    for y in (2, 8, 14, 20):  # tilled furrows: light ridge, dark trench
        s.rect(1, y, T - 2, y, "soil")
        s.rect(1, y + 1, T - 2, y + 1, "soil")
        s.rect(1, y + 3, T - 2, y + 3, "bark")
        for x in range(2, T - 2, 5):
            s.p(x, y, "soil_light")
    # a darker border so the plot reads as its own patch
    for i in range(T):
        s.p(i, 0, "bark"); s.p(i, T - 1, "bark"); s.p(0, i, "bark"); s.p(T - 1, i, "bark")
    return s


def fence_piece(left, right, up, down):
    """A split-rail fence post with rails going the given ways."""
    f = Spr(T, T)
    # horizontal rails
    for y0 in (7, 14):
        x0 = 0 if left else 10
        x1 = T - 1 if right else 13
        if left or right:
            f.rect(x0, y0, x1, y0 + 2, "fence")
            f.rect(x0, y0, x1, y0, "fence_light")
            f.rect(x0, y0 + 2, x1, y0 + 2, "fence_dark")
    # vertical rails (seen from above, they run up and down)
    for x0 in (8, 14):
        y0 = 0 if up else 6
        y1 = T - 1 if down else 18
        if up or down:
            f.rect(x0, y0, x0 + 1, y1, "fence")
            f.rect(x0, y0, x0, y1, "fence_light")
    # the post
    f.rect(10, 4, 13, 20, "fence")
    f.rect(10, 4, 10, 20, "fence_light")
    f.rect(13, 4, 13, 20, "fence_dark")
    f.rect(10, 4, 13, 5, "fence_light")    # sunlit top
    f.p(12, 10, "fence_dark"); f.p(11, 16, "fence_dark")  # wood grain
    f.outline()
    # cast shadow on the grass, down and to the right
    base = tile_grass(77)
    for y in range(T):
        for x in range(T):
            if f.get(x, y) is None and f.get(x - 1, y - 1) not in (None,):
                base.p(x, y, "grass_dark")
    base.paste(f)
    return base


def make_tiles():
    tiles = [
        ("grass_1", tile_grass(1)),
        ("grass_2", tile_grass(2)),
        ("grass_flower", tile_grass(3, flower=True)),
        ("path", tile_path(4)),
        ("plot", tile_plot()),
        ("fence_h", fence_piece(True, True, False, False)),
        ("fence_v", fence_piece(False, False, True, True)),
        ("fence_tl", fence_piece(False, True, False, True)),
        ("fence_tr", fence_piece(True, False, False, True)),
        ("fence_bl", fence_piece(False, True, True, False)),
        ("fence_br", fence_piece(True, False, True, False)),
        ("fence_end_up", fence_piece(False, False, True, False)),     # bottom of a gap
        ("fence_end_down", fence_piece(False, False, False, True)),   # top of a gap
        ("soil_hard", tile_soil_hard(5)),
        ("soil_loose", tile_soil_loose(6)),
        ("plot_wet", tile_plot_wet()),
        ("fallow", tile_fallow(7)),
        ("fallow_2", tile_fallow(8)),
        ("mowed", tile_mowed(9)),
        ("floor", tile_floor()),
        ("wall", tile_wall()),
    ]
    return tiles


def tile_soil_hard(seed):
    """Untouched field: packed earth with a few weeds. Needs the broadfork."""
    rng = random.Random(seed)
    s = Spr(T, T)
    s.rect(0, 0, T - 1, T - 1, "soil_light")
    for _ in range(18):
        s.p(rng.randrange(T), rng.randrange(T), rng.choice(["wheat_dark", "soil"]))
    for _ in range(4):  # little cracks in the dry crust
        x, y = rng.randrange(2, T - 6), rng.randrange(2, T - 3)
        for i in range(5):
            s.p(x + i, y + (i % 2), "soil_dark")
    for _ in range(2):  # weeds
        x, y = rng.randrange(2, T - 3), rng.randrange(3, T - 1)
        s.p(x, y, "grass_dark"); s.p(x + 1, y - 1, "grass"); s.p(x - 1, y - 1, "grass")
    return s


def tile_soil_loose(seed):
    """Loosened with the broadfork: crumbly, with clods and tine holes."""
    rng = random.Random(seed)
    s = Spr(T, T)
    s.rect(0, 0, T - 1, T - 1, "soil_dark")
    for _ in range(14):  # clods: light top, dark under
        x, y = rng.randrange(1, T - 3), rng.randrange(1, T - 3)
        s.rect(x, y, x + 1, y, "soil_light")
        s.rect(x, y + 1, x + 1, y + 1, "soil")
        s.p(x + 2, y + 1, "bark")
    for y in (6, 16):  # two rows of tine holes from the broadfork
        for x in range(3, T - 2, 4):
            s.p(x, y, "ink"); s.p(x, y + 1, "bark")
    return s


def tile_plot_wet():
    """A raked bed that has been watered: darker, with a wet shine."""
    s = tile_plot()
    swap = {"soil_dark": "bark", "soil": "soil_dark", "soil_light": "soil", "bark": "ink"}
    for y in range(T):
        for x in range(T):
            c = s.get(x, y)
            if c in swap:
                s.p(x, y, swap[c])
    for x, y in ((5, 3), (15, 9), (9, 15), (19, 21)):   # a few wet glints
        s.p(x, y, "lake_light")
    return s


def make_well():
    """A stone well with a little red roof: 24 wide, 40 tall. Its base fills one tile."""
    s = Spr(24, 40)
    # stone ring
    s.ellipse(12, 30, 11, 9, "limestone")
    s.rect(1, 30, 22, 38, "limestone")
    s.ellipse(12, 38.5, 11, 2, "limestone")
    for x in range(1, 23):          # mortar lines
        if x % 5 == 0:
            s.rect(x, 31, x, 33, "driftwood"); s.rect(x + 2, 35, x + 2, 37, "driftwood")
    s.rect(1, 34, 22, 34, "driftwood")
    s.rect(17, 30, 22, 38, "driftwood")    # shady side
    s.ellipse(12, 28.5, 8.5, 5, "lake_dark")     # water
    s.p(9, 27, "lake_light"); s.p(10, 27, "lake_light"); s.p(14, 29, "lake")
    # posts and roof
    s.rect(2, 8, 3, 28, "fence_dark"); s.rect(20, 8, 21, 28, "fence_dark")
    s.rect(2, 8, 2, 28, "fence")
    s.rect(4, 10, 19, 10, "fence")          # crank bar
    s.rect(11, 11, 11, 20, "driftwood")     # rope
    s.rect(9, 21, 13, 24, "fence")          # bucket
    s.rect(9, 21, 13, 21, "fence_light")
    for y in range(0, 8):                   # roof
        s.rect(11 - y - 2, y, 12 + y + 2, y, "barn_red")
    s.rect(0, 7, 23, 8, "barn_dark")
    for y in range(1, 7):
        s.p(12 + y + 1, y, "barn_dark")
    s.p(10, 2, "apple"); s.p(9, 3, "apple")
    s.outline()
    return s


def icon_broadfork():
    s = Spr(16, 16)
    s.rect(2, 0, 13, 1, "fence")             # T-handle across the top
    s.rect(2, 0, 13, 0, "fence_light")
    s.rect(4, 2, 4, 8, "fence"); s.rect(11, 2, 11, 8, "fence")
    s.rect(2, 9, 13, 10, "limestone")         # steel crossbar
    s.rect(2, 10, 13, 10, "driftwood")
    for x in (3, 5, 7, 9, 11, 13):
        s.rect(x - 1 if x == 13 else x, 11, x - 1 if x == 13 else x, 15, "limestone")
    s.outline()
    return s


def icon_rake():
    s = Spr(16, 16)
    s.rect(7, 0, 8, 9, "fence")
    s.rect(7, 0, 7, 9, "fence_light")
    s.rect(1, 10, 14, 11, "driftwood")
    s.rect(1, 10, 14, 10, "limestone")
    for x in range(1, 15, 2):
        s.rect(x, 12, x, 14, "limestone")
    s.outline()
    return s


def icon_seeds():
    s = Spr(16, 16)
    s.ellipse(8, 10, 6, 5.5, "wheat_light")
    s.recolour_where(lambda x, y: x >= 10, "wheat")
    s.rect(6, 2, 10, 4, "wheat_light")
    s.rect(5, 4, 11, 4, "thea")              # tie
    s.rect(7, 8, 8, 12, "carrot")             # carrot picture
    s.p(9, 8, "carrot_dark"); s.p(7, 7, "leaf"); s.p(8, 6, "leaf")
    s.outline()
    return s


def icon_can():
    s = Spr(16, 16)
    s.rect(2, 6, 9, 14, "limestone")
    s.rect(8, 6, 9, 14, "driftwood")
    s.rect(2, 6, 9, 6, "sand_light")
    s.rect(3, 3, 8, 3, "driftwood")           # handle
    s.p(3, 4, "driftwood"); s.p(8, 4, "driftwood"); s.p(3, 5, "driftwood"); s.p(8, 5, "driftwood")
    for i in range(5):                        # spout
        s.p(10 + i, 10 - i, "limestone")
    s.rect(13, 3, 15, 4, "driftwood")          # rose
    s.outline()
    return s


def icon_broom():
    s = Spr(16, 16)
    for i in range(9):
        s.p(13 - i, i, "fence")
    s.ellipse(4, 12, 4, 3.5, "wheat")
    s.p(3, 11, "wheat_light"); s.p(2, 12, "wheat_light"); s.p(6, 13, "wheat_dark")
    s.rect(5, 8, 6, 9, "thea")
    s.outline()
    return s


def tile_fallow(seed):
    """Fallow meadow: tall, golden-green grass gone to seed. Mow it first."""
    rng = random.Random(seed)
    s = Spr(T, T)
    s.rect(0, 0, T - 1, T - 1, "grass_dark")
    for _ in range(26):  # tall blades: dark base, green middle, golden seed tips
        x, y = rng.randrange(0, T), rng.randrange(6, T + 4)
        h = rng.randrange(5, 9)
        for i in range(h):
            s.p(x, y - i, "grass" if i < h - 2 else "wheat")
        s.p(x, y - h, "wheat_light")
        if rng.random() < 0.4:
            s.p(x + 1, y - h + 1, "wheat_dark")
    return s


def tile_mowed(seed):
    """Freshly mowed: short stubble with drying clippings."""
    rng = random.Random(seed)
    s = Spr(T, T)
    s.rect(0, 0, T - 1, T - 1, "grass")
    for _ in range(40):
        s.p(rng.randrange(T), rng.randrange(T), rng.choice(["grass_light", "grass_dark", "grass_light"]))
    for _ in range(6):  # clippings
        x, y = rng.randrange(1, T - 3), rng.randrange(1, T - 1)
        s.rect(x, y, x + 2, y, rng.choice(["wheat", "wheat_dark"]))
    return s


def tile_floor():
    """Wide pine floorboards inside the house."""
    s = Spr(T, T)
    s.rect(0, 0, T - 1, T - 1, "fence")
    for y in (0, 6, 12, 18):
        s.rect(0, y, T - 1, y, "fence_dark")          # gaps between boards
        s.rect(0, y + 1, T - 1, y + 1, "fence_light")
    for x, y in ((7, 3), (17, 9), (4, 15), (20, 21)):  # board ends and knots
        s.rect(x, y - 2, x, y + 2, "fence_dark")
    s.p(12, 3, "wheat_dark"); s.p(9, 15, "wheat_dark")
    return s


def tile_wall():
    """Inside face of the limestone walls."""
    s = Spr(T, T)
    s.rect(0, 0, T - 1, T - 1, "limestone")
    for y in (5, 11, 17):
        s.rect(0, y, T - 1, y, "driftwood")
    for row, y in enumerate((0, 6, 12, 18)):
        off = 0 if row % 2 else 6
        for x in range(off, T, 12):
            s.rect(x, y, x, y + 4, "driftwood")
    s.rect(0, 20, T - 1, T - 1, "bark")           # baseboard
    s.rect(0, 20, T - 1, 20, "fence_dark")
    return s


def make_house():
    """A County limestone farmhouse with a red roof. 144 wide, 156 tall.
    The bottom 120 pixels cover the house's 6x5 tiles; the roof pokes 36 above."""
    s = Spr(144, 156)
    # front wall of limestone blocks
    s.rect(4, 106, 139, 153, "limestone")
    for y in range(106, 154, 8):
        s.rect(4, y, 139, y, "driftwood")
        off = 0 if (y // 8) % 2 else 9
        for x in range(4 + off, 140, 18):
            s.rect(x, y, x, y + 7, "driftwood")
    s.rect(4, 106, 139, 108, "bark")              # shadow under the eaves
    # door (the house's 4th tile from the left: x 72-95)
    s.rect(76, 118, 91, 153, "barn_dark")
    s.rect(78, 120, 89, 153, "barn_red")
    s.rect(78, 120, 78, 153, "apple")
    s.p(87, 137, "wheat_light"); s.p(87, 138, "wheat")   # knob
    s.rect(74, 115, 93, 117, "cream")             # lintel
    # windows with cream frames and lake-blue glass
    for wx in (22, 108):
        s.rect(wx, 120, wx + 17, 139, "cream")
        s.rect(wx + 2, 122, wx + 15, 137, "lake")
        s.rect(wx + 2, 122, wx + 8, 128, "lake_light")
        s.rect(wx + 8, 122, wx + 9, 137, "cream"); s.rect(wx + 2, 129, wx + 15, 130, "cream")
        s.rect(wx - 1, 140, wx + 18, 142, "fence")    # flower box
        for fx in range(wx, wx + 18, 3):
            s.p(fx, 139, "lavender"); s.p(fx + 1, 139, "leaf")
    # roof: rows of shingles, darker toward the eaves
    for y in range(4, 106):
        inset = max(0, 10 - y // 2) if y < 20 else 0
        colour = "barn_red" if (y // 6) % 2 == 0 else "apple"
        if y > 92:
            colour = "barn_dark"
        s.rect(inset, y, 143 - inset, y, colour)
        if y % 6 == 0:
            s.rect(inset, y, 143 - inset, y, "barn_dark")
    for y in range(6, 92, 12):                      # staggered shingle edges
        for x in range(6 + (y // 12 % 2) * 6, 140, 12):
            s.rect(x, y, x, y + 5, "barn_dark")
    s.rect(8, 4, 135, 6, "barn_dark")               # ridge
    s.rect(8, 4, 135, 4, "maple")
    # chimney
    s.rect(104, 0, 117, 18, "limestone")
    s.rect(114, 0, 117, 18, "driftwood")
    s.rect(102, 0, 119, 2, "driftwood")
    s.outline()
    return s


def make_iso_house():
    """The farmhouse for the isometric view: limestone walls, red roof.
    Its plot is world x 48-192, y 24-144 (the X tiles). Each world point
    (x, y) lands on screen at ((x - y) * 2/3, (x + y) / 3), the same as
    src/iso.lua. HOUSE_ISO_ORIGIN is where world point (0, 0) sits in the
    picture, so the game knows where to draw it."""
    ox, oy = HOUSE_ISO_ORIGIN
    s = Spr(178, 162)
    WH, RH = 40, 34                 # wall height, roof height (screen pixels)
    x0, x1, y0, y1 = 48, 192, 24, 144
    ry = (y0 + y1) / 2              # the ridge runs east-west along the middle

    def scr(x, y, up=0):
        return ((x - y) * 2 / 3 + ox, (x + y) / 3 + oy - up)

    def face(pt, steps_u, steps_v, colour_at):
        # paint a surface: pt(u, v) gives a screen point for u, v in 0..1
        for i in range(steps_u * 2 + 1):
            for j in range(steps_v * 2 + 1):
                u, v = i / (steps_u * 2), j / (steps_v * 2)
                x, y = pt(u, v)
                c = colour_at(u, v)
                if c:
                    s.p(int(round(x)), int(round(y)), c)

    # north roof slope first (mostly hidden behind the south one)
    def roof(u, v, south):
        x = x0 + (x1 - x0) * u
        y = (y1 + (ry - y1) * v) if south else (y0 + (ry - y0) * v)
        return scr(x, y, WH + RH * v)
    def shingles(u, v, south):
        row = int(v * 9)
        if v > 0.97: return "maple"                       # ridge cap
        if v < 0.08: return "barn_dark"                   # eave shadow
        stagger = int(u * 24 + (row % 2) * 0.5) % 2
        base = "barn_red" if south else "barn_dark"
        if int(v * 9 * 4) % 4 == 0: return "barn_dark"
        return base if stagger == 0 or not south else "apple"
    face(lambda u, v: roof(u, v, False), 150, 60, lambda u, v: shingles(u, v, False))

    # east wall (in shade): limestone blocks
    def blocks(along, up, lit):
        stone = "limestone" if lit else "driftwood"
        line = "driftwood" if lit else "bark"
        if int(up) % 8 == 0: return line
        if int(along + (int(up) // 8 % 2) * 9) % 18 == 0: return line
        return stone
    face(lambda u, v: scr(x1, y0 + (y1 - y0) * u, WH * v), 120, 40,
         lambda u, v: blocks((y1 - y0) * u, WH * v, False))
    # the east gable: a triangle of wall under the roof
    face(lambda u, v: scr(x1, (y0 + (ry - y0) * u) if u <= 1 else 0, WH + RH * v), 60, 34,
         lambda u, v: blocks(u * 60, WH + RH * v, False) if v <= u else None)
    face(lambda u, v: scr(x1, (y1 + (ry - y1) * u), WH + RH * v), 60, 34,
         lambda u, v: blocks(u * 60, WH + RH * v, False) if v <= u else None)
    # east window
    face(lambda u, v: scr(x1, 70 + 20 * u, 12 + 16 * v), 20, 16,
         lambda u, v: "cream" if u < 0.12 or u > 0.88 or v < 0.12 or v > 0.88 or abs(u - 0.5) < 0.06
         else ("lake" if v < 0.55 else "lake_dark"))

    # south wall (lit, facing the viewer): blocks, door and windows
    face(lambda u, v: scr(x0 + (x1 - x0) * u, y1, WH * v), 150, 40,
         lambda u, v: blocks((x1 - x0) * u, WH * v, True) if v < 0.97 else "bark")
    def window(xa):
        face(lambda u, v: scr(xa + 20 * u, y1, 12 + 16 * v), 20, 16,
             lambda u, v: "cream" if u < 0.12 or u > 0.88 or v < 0.12 or v > 0.88 or abs(u - 0.5) < 0.06
             else ("lake_light" if v > 0.55 and u < 0.5 else "lake"))
        face(lambda u, v: scr(xa - 2 + 24 * u, y1, 9 + 3 * v), 24, 3,
             lambda u, v: "lavender" if v > 0.6 and int(u * 8) % 2 else "fence")
    window(66); window(158)
    # the door: the 4th tile from the left (world x 120-144)
    face(lambda u, v: scr(122 + 20 * u, y1, 28 * v), 20, 28,
         lambda u, v: "barn_dark" if u < 0.1 or u > 0.9 or v > 0.93 else
         ("wheat_light" if abs(u - 0.8) < 0.06 and abs(v - 0.45) < 0.05 else "barn_red"))
    face(lambda u, v: scr(119 + 26 * u, y1, 29 + 3 * v), 26, 3, lambda u, v: "cream")

    # south roof slope, over everything
    face(lambda u, v: roof(u, v, True), 150, 60, lambda u, v: shingles(u, v, True))
    # chimney on the ridge, toward the east end
    cx, cy = scr(160, ry, WH + RH)
    s.rect(int(cx) - 4, int(cy) - 16, int(cx) + 4, int(cy) + 2, "limestone")
    s.rect(int(cx) + 2, int(cy) - 16, int(cx) + 4, int(cy) + 2, "driftwood")
    s.rect(int(cx) - 5, int(cy) - 17, int(cx) + 5, int(cy) - 16, "driftwood")
    s.outline()
    return s


HOUSE_ISO_ORIGIN = (65, 50)   # keep in step with HOUSE_ISO_ORIGIN in src/world_draw.lua


def make_bed():
    """A bed with a quilt: 24 wide, 48 tall (two tiles)."""
    s = Spr(24, 48)
    s.rect(1, 2, 22, 45, "fence_dark")             # frame
    s.rect(1, 2, 22, 7, "fence")                   # headboard
    s.rect(1, 2, 22, 2, "fence_light")
    s.rect(3, 8, 20, 15, "cream")                  # pillow
    s.rect(3, 14, 20, 15, "sand_light")
    s.rect(2, 17, 21, 44, "lavender")              # quilt
    s.rect(2, 17, 21, 18, "lavender_light")
    for y in range(22, 44, 6):                     # quilt squares
        s.rect(2, y, 21, y, "grape")
    for x in (8, 15):
        s.rect(x, 19, x, 43, "grape")
    s.outline()
    return s


def make_table():
    """A small kitchen table with a jar of wildflowers: 24x24."""
    s = Spr(24, 24)
    s.rect(2, 8, 21, 16, "fence")
    s.rect(2, 8, 21, 9, "fence_light")
    s.rect(2, 16, 21, 17, "fence_dark")
    s.rect(3, 18, 4, 23, "fence_dark"); s.rect(19, 18, 20, 23, "fence_dark")
    s.rect(10, 4, 13, 10, "lake_light")            # jar
    s.p(10, 2, "lavender"); s.p(12, 1, "wheat_light"); s.p(13, 3, "lavender_light")
    s.p(11, 3, "leaf"); s.p(12, 3, "leaf")
    s.outline()
    return s


def icon_scythe():
    s = Spr(16, 16)
    for i in range(13):                             # long curved handle
        s.p(3 + i // 2, 15 - i, "fence")
    s.p(5, 9, "fence_dark"); s.p(6, 8, "fence_dark")  # grip
    for x in range(8, 16):                          # curved blade
        s.p(x, 2 + (x - 8) // 3, "limestone")
        s.p(x, 3 + (x - 8) // 3, "sand_light")
    s.outline()
    return s


def icon_mulch():
    s = Spr(16, 16)
    s.ellipse(8, 11, 7, 4, "wheat")
    for x, y in ((3, 10), (6, 8), (9, 9), (12, 10), (5, 12), (10, 12)):
        s.rect(x, y, x + 2, y, "wheat_light")
    s.p(13, 12, "wheat_dark"); s.p(7, 13, "wheat_dark")
    s.outline()
    return s


def icon_wood():
    s = Spr(16, 16)
    for i, y in enumerate((5, 9)):
        s.rect(1 + i, y, 14 - i, y + 3, "fence")
        s.rect(1 + i, y, 14 - i, y, "fence_light")
        s.ellipse(14 - i, y + 1.5, 1.5, 1.8, "wheat_light")   # cut end
        s.p(14 - i, y + 1, "fence")
    s.outline()
    return s


def icon_stone():
    s = Spr(16, 16)
    s.ellipse(8, 10, 6, 4.5, "limestone")
    s.recolour_where(lambda x, y: x >= 10 or y >= 13, "driftwood")
    s.p(5, 8, "cream"); s.p(6, 7, "cream")
    s.outline()
    return s


def icon_fibre():
    s = Spr(16, 16)
    for i in range(6):
        x = 4 + i * 2
        s.rect(x, 3 + (i % 2), x, 13, "grass_light" if i % 2 else "wheat")
    s.rect(3, 8, 14, 9, "thea")    # tied in a bundle
    s.outline()
    return s


def icon_bee_hotel():
    s = Spr(16, 16)
    s.rect(3, 4, 12, 14, "fence")
    s.rect(2, 2, 13, 4, "barn_red")
    s.rect(2, 2, 13, 2, "apple")
    for y in (6, 9, 12):
        for x in (5, 8, 11):
            s.p(x, y, "bark")
    s.outline()
    return s


def icon_big_can():
    s = icon_can()
    s.p(4, 9, "wheat_light"); s.p(5, 9, "wheat_light"); s.p(6, 9, "wheat_light")   # a gold band
    s.p(4, 10, "wheat"); s.p(5, 10, "wheat"); s.p(6, 10, "wheat")
    return s


def icon_roast():
    """Roasted carrots on a plate."""
    s = Spr(16, 16)
    s.ellipse(8, 11, 7, 3.5, "cream")
    s.ellipse(8, 11, 5, 2, "sand_light")
    for i, (x, y) in enumerate(((3, 9), (6, 8), (9, 10))):
        s.rect(x, y, x + 4, y + 1, "carrot")
        s.p(x + 4, y + 1, "carrot_dark")
        s.p(x + 1, y, "pumpkin")
    s.p(11, 7, "leaf"); s.p(12, 6, "sprout")     # a sprig of herbs
    s.outline()
    return s


def icon_soup():
    """A bowl of carrot soup, still steaming."""
    s = Spr(16, 16)
    s.ellipse(8, 10, 7, 4.5, "barn_red")
    s.rect(1, 6, 15, 9, None)
    s.ellipse(8, 8.5, 6.5, 2, "pumpkin")
    s.p(5, 8, "wheat_light"); s.p(9, 9, "carrot_dark")
    s.rect(3, 9, 13, 10, "barn_red")
    s.recolour_where(lambda x, y: y >= 12 and s.get(x, y) == "barn_red", "barn_dark")
    for x, y in ((5, 2), (6, 4), (9, 1), (10, 3)):   # steam
        s.p(x, y, "cream")
    s.outline()
    return s


def icon_shovel():
    s = Spr(16, 16)
    for i in range(9):                                   # wooden handle, on a slant
        s.p(2 + i, 2 + i, "fence"); s.p(3 + i, 2 + i, "fence_light")
    s.rect(1, 1, 4, 2, "fence_dark")                     # grip
    for y in range(10, 15):                              # the blade
        s.rect(9 + (y - 10) // 2, y - 1, 14, y, "limestone")
    s.rect(12, 9, 14, 13, "driftwood")
    s.outline()
    return s


def icon_earth():
    s = Spr(16, 16)
    s.ellipse(8, 10, 7, 4.5, "bark")
    s.ellipse(7, 8, 4, 3, "soil_light" if "soil_light" in PAL else "fence")
    s.p(5, 7, "wheat_dark"); s.p(10, 10, "fence_dark"); s.p(9, 7, "sprout")
    s.outline()
    return s


def icon_axe():
    s = Spr(16, 16)
    for i in range(11):                                  # handle, on a slant
        s.p(3 + i, 14 - i, "fence"); s.p(4 + i, 14 - i, "fence_light")
    s.rect(8, 2, 13, 6, "limestone")                     # the head
    s.rect(8, 2, 9, 7, "driftwood")
    s.rect(13, 1, 14, 7, "cream")                        # sharp edge
    s.outline()
    return s


def make_tool_icons():
    return [("broadfork", icon_broadfork()), ("rake", icon_rake()), ("seeds", icon_seeds()),
            ("can", icon_can()), ("broom", icon_broom()), ("scythe", icon_scythe()),
            ("mulch", icon_mulch()), ("wood", icon_wood()), ("stone", icon_stone()),
            ("fibre", icon_fibre()), ("bee hotel", icon_bee_hotel()), ("big can", icon_big_can()),
            ("roast carrots", icon_roast()), ("carrot soup", icon_soup()),
            ("shovel", icon_shovel()), ("earth", icon_earth()), ("axe", icon_axe())]


# ---------------------------------------------------------------- Thea (24x48)
def thea_frame(direction, step, pose=None):
    """direction: down, left, up. step: 0 stand, 1 step A, 2 step B.
    pose: None (walking), "crouch" (planting or picking) or "reach" (arms out:
    shooing or swinging the broom)."""
    s = Spr(24, 48)
    side = direction == "left"
    bob = 1 if (side and step) else 0  # body dips a pixel mid-stride
    if pose == "crouch":
        step, bob = 0, 3                # knees bend, whole body drops 3 pixels
    if pose == "reach":
        step = 0

    # --- legs and boots
    if not side:
        for i, lx in enumerate((8, 13)):
            lift = 1 if (step == 1 and i == 0) or (step == 2 and i == 1) else 0
            s.rect(lx, 36 + bob, lx + 2, 42 - lift, "lake")
            s.rect(lx + 2, 36 + bob, lx + 2, 42 - lift, "lake_dark")
            if pose == "crouch":   # knees poke out to the sides
                s.p(lx - 1 if i == 0 else lx + 3, 40, "lake")
            bx = lx - 1 if i == 0 else lx
            s.rect(bx, 43 - lift, bx + 3, 45 - lift, "bark")
            s.rect(bx, 43 - lift, bx + 3, 43 - lift, "driftwood")
    else:
        if step == 0:
            s.rect(11, 36 + bob, 13, 42, "lake_dark")       # back leg
            s.rect(9, 36 + bob, 11, 42, "lake")             # front leg
            if pose == "crouch":
                s.rect(7, 39, 9, 40, "lake")                # knee bent forward
            s.rect(10, 43, 14, 45, "bark")
            s.rect(7, 43, 11, 45, "bark")
            s.rect(7, 43, 10, 43, "driftwood")
        else:
            fwd, back = (7, 14) if step == 1 else (8, 13)
            s.rect(10, 36 + bob, 13, 38, "lake")
            s.rect(back, 39, back + 2, 42, "lake_dark")
            s.rect(back, 43, back + 3, 45, "bark")
            s.rect(fwd, 39, fwd + 2, 42, "lake")
            s.rect(fwd - 2, 43, fwd + 2, 45, "bark")
            s.rect(fwd - 2, 43, fwd + 1, 43, "driftwood")

    b = bob
    # --- body: raspberry jacket with denim overall straps
    if not side:
        s.rect(6, 25 + b, 17, 35 + b, "thea")
        s.p(6, 25 + b, None); s.p(17, 25 + b, None)
        s.rect(15, 26 + b, 17, 35 + b, "thea_dark")
        s.rect(6, 35 + b, 17, 35 + b, "thea_dark")
        if direction == "down":
            s.rect(9, 30 + b, 14, 35 + b, "lake")            # overall bib
            s.rect(9, 25 + b, 9, 29 + b, "lake")             # straps
            s.rect(14, 25 + b, 14, 29 + b, "lake")
            s.rect(13, 30 + b, 14, 35 + b, "lake_dark")
            s.p(9, 30 + b, "wheat_light"); s.p(14, 30 + b, "wheat")   # buttons
            s.rect(10, 25 + b, 13, 25 + b, "cream")          # collar
        else:
            s.rect(9, 25 + b, 9, 35 + b, "lake")             # straps cross at the back
            s.rect(14, 25 + b, 14, 35 + b, "lake_dark")
            s.rect(8, 33 + b, 15, 35 + b, "lake")
            s.rect(13, 33 + b, 15, 35 + b, "lake_dark")
        # arms (a gap of one pixel lets the outline separate them from the body)
        swing = {0: (0, 0), 1: (-1, 1), 2: (1, -1)}[step]
        if direction == "up":
            swing = (swing[1], swing[0])
        if pose == "reach":
            # both arms thrown up and out: "Shoo!"
            for ax, sh, hand, dx in ((3, "thea", "skin", -1), (19, "thea_dark", "skin_shade", 1)):
                s.rect(ax, 22, ax + 1, 27, sh)
                s.rect(ax + dx, 19, ax + 1 + dx, 21, sh)
                s.rect(ax + dx, 17, ax + 1 + dx, 18, hand)
        elif pose == "crouch" and direction == "down":
            # hands reach down to the soil in front of her
            for ax, sh, hand in ((4, "thea", "skin"), (18, "thea_dark", "skin_shade")):
                s.rect(ax, 26 + b, ax + 1, 32 + b, sh)
            s.rect(6, 36 + b, 8, 37 + b, "skin")
            s.rect(15, 36 + b, 17, 37 + b, "skin_shade")
        else:
            for ax, sh, hand, d in ((3, "thea", "skin", swing[0]), (19, "thea_dark", "skin_shade", swing[1])):
                s.rect(ax, 26 + b, ax + 1, 32 + b + d, sh)
                s.rect(ax, 33 + b + d, ax + 1, 34 + b + d, hand)
    else:
        s.rect(8, 25 + b, 16, 35 + b, "thea")
        s.p(8, 25 + b, None); s.p(16, 25 + b, None)
        s.rect(15, 26 + b, 16, 35 + b, "thea_dark")
        s.rect(8, 33 + b, 16, 35 + b, "lake")               # overalls at the hip
        s.rect(15, 33 + b, 16, 35 + b, "lake_dark")
        s.rect(13, 25 + b, 13, 32 + b, "lake")              # strap
        # one arm, swinging
        if pose == "reach":
            # arm stretched forward and up
            s.rect(5, 24, 9, 26, "thea")
            s.rect(5, 26, 9, 26, "thea_dark")
            s.rect(2, 22, 4, 24, "skin")
        elif pose == "crouch":
            # arm reaching down to the ground in front
            s.rect(7, 28 + b, 9, 33 + b, "thea")
            s.rect(4, 34 + b, 7, 36 + b, "thea")
            s.rect(2, 37 + b, 4, 38 + b, "skin")
        else:
            ax = {0: 10, 1: 8, 2: 12}[step]
            s.rect(ax, 27 + b, ax + 2, 32 + b, "thea_dark")
            s.rect(ax, 27 + b, ax, 32 + b, "thea")
            s.rect(ax, 33 + b, ax + 2, 34 + b, "skin")

    # --- head: big and round (cute proportions: about a third of her height)
    if not side:
        s.ellipse(12, 17.5 + b, 8.5, 8, "skin")
        s.recolour_where(lambda x, y: y <= 26 + b and x >= 17 and s.get(x, y) == "skin", "skin_shade")
        # hair
        s.ellipse(12, 14.5 + b, 9, 6.5, "bark")
        s.rect(3, 13 + b, 5, 23 + b, "bark")
        s.rect(18, 13 + b, 20, 23 + b, "bark")
        s.p(3, 23 + b, None); s.p(20, 23 + b, None)
        if direction == "down":
            # face shows under a soft, wavy fringe
            s.rect(6, 16 + b, 17, 24 + b, "skin")
            s.rect(16, 16 + b, 17, 24 + b, "skin_shade")
            for fx in (6, 7, 9, 10, 12, 13, 15, 16):
                s.p(fx, 16 + b, "bark")
            s.p(7, 17 + b, "bark"); s.p(13, 17 + b, "bark"); s.p(16, 17 + b, "bark")
            s.p(6, 14 + b, "driftwood"); s.p(8, 13 + b, "driftwood"); s.p(9, 13 + b, "driftwood")
            # big shiny eyes
            for ex in (8, 14):
                s.rect(ex, 18 + b, ex + 1, 21 + b, "ink")
                s.p(ex, 18 + b, "cream"); s.p(ex + 1, 20 + b, "lake")
            s.rect(6, 22 + b, 7, 22 + b, "maple"); s.rect(16, 22 + b, 17, 22 + b, "maple")  # rosy cheeks
            s.p(11, 23 + b, "skin_shade"); s.p(12, 23 + b, "skin_shade")   # small smile
            s.p(10, 22 + b, "skin_shade"); s.p(13, 22 + b, "skin_shade")
        else:
            # back of the head, with a braid
            s.ellipse(12, 18 + b, 8.5, 7.5, "bark")
            s.p(8, 14 + b, "driftwood"); s.p(9, 13 + b, "driftwood"); s.p(10, 15 + b, "driftwood")
            for y in range(24, 31):
                s.rect(11, y + b, 12, y + b, "bark" if y % 2 else "driftwood")
            s.rect(11, 31 + b, 12, 31 + b, "thea")             # hair tie
    else:
        s.ellipse(11, 17.5 + b, 7.5, 7.5, "skin")
        # hair: a cap over the back of the head, then the face is cleared again
        s.ellipse(14, 16 + b, 6.5, 6.5, "bark")
        s.recolour_where(lambda x, y: x <= 10 and y >= 15 + b and s.get(x, y) == "bark"
                         and ((x + 0.5 - 11) / 7.5) ** 2 + ((y + 0.5 - 17.5 - b) / 7.5) ** 2 <= 1, "skin")
        s.rect(4, 11 + b, 14, 14 + b, "bark")                  # hair on top, under the hat
        s.p(4, 15 + b, "bark"); s.p(5, 15 + b, "bark"); s.p(7, 15 + b, "bark")   # fringe
        s.rect(18, 17 + b, 20, 25 + b, "bark")                 # ponytail
        s.p(20, 25 + b, None)
        s.p(19, 20 + b, "driftwood"); s.p(19, 23 + b, "driftwood"); s.p(15, 13 + b, "driftwood")
        s.p(16, 15 + b, "driftwood")
        s.rect(18, 17 + b, 20, 17 + b, "thea")                 # hair tie
        s.rect(13, 18 + b, 13, 20 + b, "skin_shade")           # ear
        s.p(3, 20 + b, "skin")                                 # little nose
        s.rect(5, 18 + b, 6, 21 + b, "ink"); s.p(5, 18 + b, "cream")   # big eye
        s.rect(7, 22 + b, 8, 22 + b, "maple")                  # rosy cheek
        s.p(5, 23 + b, "skin_shade")                           # smile
        s.recolour_where(lambda x, y: y >= 22 + b and 9 <= x <= 12 and s.get(x, y) == "skin", "skin_shade")

    # --- straw hat (drawn last so it sits on top)
    if not side:
        s.rect(2, 11 + b, 21, 12 + b, "wheat")
        s.rect(2, 12 + b, 21, 12 + b, "wheat_dark")
        s.p(2, 11 + b, None); s.p(21, 11 + b, None)
        s.ellipse(12, 9 + b, 6, 4.5, "wheat")
        s.rect(6, 9 + b, 17, 10 + b, "thea")                   # hat band
        s.recolour_where(lambda x, y: y < 9 + b and x >= 15 and s.get(x, y) == "wheat", "wheat_dark")
        s.p(8, 6 + b, "wheat_light"); s.p(9, 5 + b, "wheat_light"); s.p(7, 7 + b, "wheat_light")
        s.rect(3, 11 + b, 8, 11 + b, "wheat_light")
    else:
        s.rect(1, 11 + b, 20, 12 + b, "wheat")
        s.rect(1, 12 + b, 20, 12 + b, "wheat_dark")
        s.p(1, 11 + b, None); s.p(20, 11 + b, None)
        s.ellipse(11.5, 9 + b, 5.5, 4.5, "wheat")
        s.rect(6, 9 + b, 17, 10 + b, "thea")
        s.recolour_where(lambda x, y: y < 9 + b and x >= 14 and s.get(x, y) == "wheat", "wheat_dark")
        s.p(8, 6 + b, "wheat_light"); s.p(9, 5 + b, "wheat_light")
        s.rect(2, 11 + b, 7, 11 + b, "wheat_light")

    s.outline()
    return s


THEA_COLUMNS = [(0, None), (1, None), (2, None), (0, "crouch"), (0, "reach")]


def make_thea():
    """5 columns: stand, step A, step B, crouch, reach. 4 rows: down, left, right, up."""
    rows = []
    for d in ("down", "left", "right", "up"):
        for step, pose in THEA_COLUMNS:
            if d == "right":
                rows.append(thea_frame("left", step, pose).flipped())
            else:
                rows.append(thea_frame(d, step, pose))
    return rows


def make_broom():
    """A straw broom, handle pointing up, 8x24. The game rotates it to swing."""
    s = Spr(8, 24)
    s.rect(3, 0, 4, 14, "fence")
    s.rect(4, 0, 4, 14, "fence_dark")
    s.rect(2, 13, 5, 14, "thea")                 # a red binding
    s.rect(1, 15, 6, 22, "wheat")
    s.rect(5, 15, 6, 22, "wheat_dark")
    s.rect(1, 15, 2, 22, "wheat_light")
    for x in (2, 4):
        s.p(x, 22, None)
    s.outline()
    return s


# ---------------------------------------------------------------- raccoon (24x24, faces left)
def raccoon_frame(pose):
    """pose: 0 walk A, 1 walk B, 2 eating (head down). Chubby, with a big
    round head and big eyes peeking out of the mask."""
    s = Spr(24, 24)
    # little legs
    legs = {0: (8, 11, 14, 17), 1: (9, 12, 13, 16), 2: (8, 11, 14, 17)}[pose]
    for lx in legs:
        s.rect(lx, 18, lx + 1, 20, "fur_dark")
    # fluffy ringed tail, curling up
    s.ellipse(20.5, 12, 3.5, 3, "fur_grey")
    s.ellipse(21.5, 8.5, 2.5, 2.8, "fur_grey")
    for y in range(4, 16):
        for x in range(17, 25):
            if s.get(x, y) == "fur_grey" and y in (7, 10, 13):
                s.p(x, y, "fur_dark")
    s.p(22, 6, "limestone")
    # round body: grey back, pale belly
    s.ellipse(13, 14.5, 6.5, 5, "fur_grey")
    s.recolour_where(lambda x, y: y >= 17 and s.get(x, y) == "fur_grey", "limestone")
    s.p(11, 10, "limestone"); s.p(12, 10, "limestone")      # sunlit back
    # big round head with a pale face, a dark mask and big shiny eyes
    hy = 13 if pose == 2 else 10
    s.rect(2, hy - 6, 3, hy - 3, "fur_grey"); s.p(2, hy - 6, None)      # pointy ears
    s.rect(10, hy - 6, 11, hy - 3, "fur_grey"); s.p(11, hy - 6, None)
    s.p(3, hy - 4, "fur_dark"); s.p(10, hy - 4, "fur_dark")
    s.ellipse(6.5, hy + 0.5, 6, 5, "fur_grey")
    s.rect(3, hy - 3, 10, hy - 2, "limestone")         # pale forehead
    s.p(6, hy - 3, "fur_grey"); s.p(7, hy - 3, "fur_grey")
    s.rect(1, hy - 1, 12, hy + 1, "fur_dark")         # the mask
    for ex in (3, 8):                                  # big eyes with a sparkle
        s.rect(ex, hy - 1, ex + 1, hy + 1, "ink")
        s.p(ex, hy - 1, "cream")
    s.ellipse(6.5, hy + 3, 3.5, 1.8, "limestone")     # pale muzzle
    s.p(6, hy + 2, "ink"); s.p(7, hy + 2, "ink")       # button nose
    s.p(5, hy + 4, "driftwood"); s.p(8, hy + 4, "driftwood")   # little smile
    if pose == 2:
        s.rect(5, hy + 5, 7, hy + 5, "carrot")         # nibbling!
        s.p(8, hy + 5, "carrot_dark")
    s.outline()
    return s


def make_raccoon():
    return [raccoon_frame(0), raccoon_frame(1), raccoon_frame(2)]


# ---------------------------------------------------------------- farm animals
# Simple stand-in sprites for the animals you can tame (24x24, facing left
# like the raccoon). Each has three frames: walk A, walk B, resting.
# ChatGPT may replace the barn cat with a better one later.
CRITTERS = {
    #            body       shade         belly         ears  tail
    "cat":       ("carrot", "carrot_dark", "cream",      "pointy", "long"),
    "cottontail": ("soil_light", "soil", "limestone",   "long",   "puff"),
    "fox":       ("maple", "carrot_dark", "cream",       "pointy", "bushy"),
}


def critter_frame(kind, pose):
    body, shade, belly, ears, tail = CRITTERS[kind]
    s = Spr(24, 24)
    rest = pose == 2
    by = 15 if rest else 14                      # body height (lower when resting)
    # legs (tucked under when resting)
    if not rest:
        legs = (8, 11, 14, 17) if pose == 0 else (9, 12, 13, 16)
        for lx in legs:
            s.rect(lx, by + 3, lx + 1, by + 6, shade)
    # tail
    if tail == "long":
        for i in range(7):
            s.p(18 + i // 2, by - 1 - i, body)
            s.p(19 + i // 2, by - 1 - i, shade if i % 2 else body)
    elif tail == "puff":
        s.ellipse(19.5, by - 1, 2.5, 2.5, "cream")
    else:  # bushy, with a white tip
        s.ellipse(20, by - 1, 3.5, 2.6, body)
        s.ellipse(22.5, by - 2, 1.5, 1.5, "cream")
    # body
    s.ellipse(13, by, 6.5, 4.5, body)
    s.recolour_where(lambda x, y: y >= by + 2 and s.get(x, y) == body, belly)
    if kind == "cat":
        for sx in (11, 14, 17):                   # tabby stripes
            s.p(sx, by - 3, shade); s.p(sx, by - 2, shade)
    # head
    hy = by - 4
    if ears == "long":
        s.rect(4, hy - 8, 5, hy - 2, body); s.rect(7, hy - 7, 8, hy - 2, body)
        s.p(4, hy - 6, "skin_shade"); s.p(7, hy - 5, "skin_shade")
    else:
        s.rect(2, hy - 5, 3, hy - 2, body); s.p(2, hy - 5, None)
        s.rect(8, hy - 5, 9, hy - 2, body); s.p(9, hy - 5, None)
        if kind == "cat":
            s.p(2, hy - 4, None)                 # a little notch in one ear
    s.ellipse(6, hy + 0.5, 5, 4, body)
    s.ellipse(5.5, hy + 2.5, 3, 1.6, belly)      # pale muzzle
    if kind == "fox":
        s.rect(0, hy + 2, 2, hy + 3, belly)       # a longer snout
        s.p(0, hy + 2, "ink")
    else:
        s.p(3, hy + 1, "ink")                     # nose
    eye = "leaf_dark" if kind == "cat" else "ink"
    if rest:
        s.p(4, hy, shade); s.p(5, hy, shade)      # eyes closed, dozing
    else:
        s.rect(4, hy - 1, 5, hy, eye); s.p(4, hy - 1, "cream")
    s.outline()
    return s


def make_critters():
    frames = []
    for kind in ("cat", "cottontail", "fox"):
        frames += [critter_frame(kind, 0), critter_frame(kind, 1), critter_frame(kind, 2)]
    return frames


# ---------------------------------------------------------------- carrot stages
def carrot_stage(n):
    s = Spr(24, 24)
    if n == 1:
        s.rect(10, 15, 13, 15, "soil_light")
        s.p(11, 14, "leaf"); s.p(12, 14, "leaf")
        s.p(10, 13, "sprout"); s.p(9, 12, "sprout")
        s.p(13, 13, "leaf"); s.p(14, 12, "sprout")
        s.p(11, 13, "leaf_dark")
    elif n == 2:
        s.rect(9, 16, 14, 16, "soil_light")
        for x, top in ((9, 10), (11, 8), (12, 7), (14, 9)):
            for y in range(top, 16):
                s.p(x, y, "leaf")
            s.p(x, top, "sprout")
        s.p(10, 12, "leaf_dark"); s.p(13, 11, "leaf_dark")
        s.p(8, 11, "leaf"); s.p(15, 10, "leaf")
        s.p(8, 10, "sprout"); s.p(15, 9, "sprout")
    else:
        # feathery fronds
        for x, top in ((7, 8), (9, 5), (11, 3), (12, 4), (14, 5), (16, 8)):
            for y in range(top, 15):
                s.p(x, y, "leaf")
            s.p(x, top, "sprout"); s.p(x - 1, top + 1, "sprout"); s.p(x + 1, top + 1, "leaf")
        for x in range(8, 16):
            s.p(x, 13, "leaf_dark"); s.p(x, 14, "leaf_dark")
        # carrot shoulders peeking from the soil
        s.rect(9, 15, 14, 18, "carrot")
        s.rect(13, 15, 14, 18, "carrot_dark")
        s.rect(10, 15, 11, 16, "pumpkin")
        s.p(9, 18, "carrot_dark")
        s.rect(8, 19, 15, 19, "soil_light")
    s.outline()
    return s


def make_carrot():
    return [carrot_stage(1), carrot_stage(2), carrot_stage(3)]


# ---------------------------------------------------------------- crops (24x24)
# Simple stand-ins for Hans's market crops until ChatGPT's pictures come
# (docs/AI_HANDOFF.md, Job E). One row per crop in CROP_ORDER (keep it the
# same as "order" in data/crops.lua), four columns: the growing stages, the
# last one ready to pick. Crops with three stages repeat the last one.
CROP_ORDER = ["carrot", "bok_choy", "cauliflower", "gai_lan", "tomato", "green_bean",
              "snow_pea", "pepper", "onion", "green_onion", "cilantro", "corn", "squash"]


def soil_mound(s, w=3):
    s.rect(12 - w, 21, 11 + w, 21, "soil_light")


def leaf_blob(s, cx, cy, rx, ry, dark, mid, light):
    s.ellipse(cx, cy, rx, ry, mid)
    s.recolour_where(lambda x, y: s.get(x, y) == mid and (x > cx + rx * 0.3 or y > cy + ry * 0.4), dark)
    s.p(int(cx - rx * 0.4), int(cy - ry * 0.4), light)


def sprout(s):
    soil_mound(s, 2)
    s.p(11, 19, "leaf"); s.p(12, 19, "leaf"); s.p(11, 20, "leaf_dark")
    s.p(10, 18, "sprout"); s.p(13, 18, "sprout")


def stake(s, top=3):
    s.rect(12, top, 12, 21, "fence")
    s.p(12, top, "fence_light")


def crop_frame(kind, stage, last):
    s = Spr(24, 24)
    ready = stage == last
    grow = stage / last          # 0.25 .. 1
    if stage == 1 and kind != "carrot":
        sprout(s); s.outline(); return s
    if kind in ("bok_choy", "cauliflower", "gai_lan"):
        soil_mound(s, 4)
        r = 3 + int(5 * grow)
        dark, mid, light = ("leaf_dark", "leaf", "sprout") if kind != "gai_lan" else ("grass_dark", "lake_light", "sky")
        if kind == "bok_choy":
            for x in range(12 - r // 2, 12 + r // 2 + 1, 2):
                s.rect(x, 20 - r, x, 20, "cream")          # white stems
        leaf_blob(s, 12, 19 - r // 2, r, r * 0.8, dark, mid, light)
        if kind == "cauliflower" and ready:
            s.ellipse(12, 14, 3.5, 2.5, "cream"); s.p(13, 15, "sand_light")
        if kind == "gai_lan" and ready:
            for x, y in ((10, 9), (12, 8), (14, 9)):
                s.p(x, y, "cream"); s.p(x, y + 1, "grass_dark")
    elif kind in ("tomato", "snow_pea"):
        stake(s, 4)
        h = 4 + int(12 * grow)
        for i in range(h):
            y = 20 - i
            s.p(11 - (i % 3 == 0), y, "leaf"); s.p(13 + (i % 4 == 0), y, "leaf_dark")
            if i % 3 == 1: s.p(10, y, "sprout")
        if ready:
            fruit = "apple" if kind == "tomato" else "sprout"
            for x, y in ((10, 12), (14, 15), (11, 17), (14, 9)):
                s.rect(x, y, x + 1, y + (kind == "snow_pea"), fruit)
                if kind == "tomato": s.p(x, y, "maple")
    elif kind in ("green_bean", "pepper"):
        soil_mound(s, 4)
        r = 2 + int(5 * grow)
        leaf_blob(s, 12, 20 - r, r + 1, r, "leaf_dark", "leaf", "sprout")
        if ready:
            if kind == "green_bean":
                for x in (9, 12, 15):
                    s.rect(x, 17, x, 21, "grass_light")
            else:
                for x, y, c in ((9, 15, "apple"), (14, 14, "grass_dark"), (12, 18, "apple")):
                    s.rect(x, y, x + 1, y + 2, c)
    elif kind in ("onion", "green_onion", "cilantro"):
        soil_mound(s, 3)
        h = 4 + int(10 * grow)
        stalks = (10, 12, 14) if kind != "green_onion" else (9, 11, 12, 14, 15)
        for x in stalks:
            for y in range(21 - h, 21):
                s.p(x, y, "lake_light" if kind == "onion" else ("grass_light" if kind == "green_onion" else "leaf"))
        if kind == "cilantro":
            for x in stalks:
                s.ellipse(x + 0.5, 21 - h, 1.6, 1.2, "sprout")
        if ready and kind == "onion":
            s.ellipse(12, 20, 3, 2.2, "sand_light"); s.p(13, 20, "wheat")
        if ready and kind == "green_onion":
            s.rect(9, 19, 15, 20, "cream")
    elif kind == "corn":
        soil_mound(s, 2)
        h = 5 + int(16 * grow)
        s.rect(12, 21 - h, 12, 21, "grass")
        for i in range(2, h, 4):
            s.p(11 - (i % 8 == 2), 21 - i, "leaf"); s.p(13 + (i % 8 == 6), 21 - i, "leaf_dark")
            s.p(10 - (i % 8 == 2), 20 - i, "leaf"); s.p(14 + (i % 8 == 6), 20 - i, "leaf_dark")
        if ready:
            s.rect(13, 11, 14, 15, "wheat"); s.p(14, 10, "wheat_dark")   # an ear
            s.p(12, 21 - h - 1, "wheat_light")                              # tassel
    elif kind == "squash":
        r = 3 + int(6 * grow)
        for cx in (12 - r // 2, 12 + r // 2):
            leaf_blob(s, cx, 19, r * 0.7, r * 0.45, "leaf_dark", "leaf", "sprout")
        if ready:
            s.ellipse(14, 19, 3.5, 2.5, "pumpkin"); s.p(13, 18, "wheat_light"); s.p(14, 16, "grass_dark")
    s.outline()
    return s


def make_crops():
    """All crops: CROP_ORDER rows x 4 stage columns. The carrot keeps its own
    drawing (carrot_stage) so it looks the same as before."""
    stages = {"carrot": 3, "bok_choy": 3, "cauliflower": 4, "gai_lan": 3, "tomato": 4,
              "green_bean": 3, "snow_pea": 3, "pepper": 4, "onion": 3, "green_onion": 3,
              "cilantro": 3, "corn": 4, "squash": 4}
    frames = []
    for kind in CROP_ORDER:
        last = stages[kind]
        for col in range(1, 5):
            stage = min(col, last)
            frames.append(carrot_stage(stage) if kind == "carrot" else crop_frame(kind, stage, last))
    return frames


# ---------------------------------------------------------------- contact sheet
# ---------------------------------------------------------------- things on the ground (24x24)
def item_branch():
    s = Spr(24, 24)
    for i in range(14):
        s.p(5 + i, 15 - i // 3, "fence")
        s.p(5 + i, 16 - i // 3, "fence_dark")
    s.p(10, 13, "fence"); s.p(9, 12, "fence"); s.p(8, 11, "leaf")   # a twig with a leaf
    s.p(15, 12, "leaf"); s.p(16, 11, "leaf_dark")
    s.outline()
    return s


def item_stone():
    s = Spr(24, 24)
    s.ellipse(12, 15, 5, 3.5, "limestone")
    s.recolour_where(lambda x, y: x >= 14 or y >= 17, "driftwood")
    s.p(9, 13, "cream"); s.p(10, 12, "cream")
    s.outline()
    return s


def item_mulch():
    """Straw over a plot (drawn on top of the soil tile)."""
    s = Spr(24, 24)
    for (x, y) in ((2, 3), (8, 2), (15, 4), (4, 9), (12, 8), (18, 10), (2, 15), (9, 14),
                   (16, 16), (5, 20), (13, 19), (19, 21)):
        s.rect(x, y, x + 3, y, "wheat_light")
        s.p(x + 1, y + 1, "wheat_dark")
    return s


def make_stove():
    """A cast-iron wood stove with a pot on top. 24x40, stands on one tile."""
    s = Spr(24, 40)
    s.rect(19, 0, 21, 14, "fur_dark")            # stovepipe
    s.rect(19, 0, 19, 14, "fur_grey")
    s.rect(2, 14, 21, 36, "fur_dark")            # body
    s.rect(2, 14, 21, 16, "fur_grey")            # top plate
    s.rect(3, 14, 6, 14, "limestone")
    s.rect(5, 21, 18, 31, "ink")                 # fire door
    s.rect(7, 24, 16, 30, "carrot_dark")         # glowing fire
    s.rect(9, 26, 14, 30, "pumpkin")
    s.rect(11, 28, 12, 30, "wheat_light")
    s.rect(4, 36, 5, 39, "fur_dark"); s.rect(18, 36, 19, 39, "fur_dark")   # legs
    s.rect(5, 8, 14, 13, "barn_red")             # the pot
    s.rect(4, 8, 15, 8, "barn_dark")
    s.rect(6, 9, 8, 12, "apple")
    s.p(9, 5, "cream"); s.p(10, 3, "cream"); s.p(12, 5, "cream")   # steam
    s.outline()
    return s


# ---------------------------------------------------------------- trees (48x72)
def tree_trunk(s, cx, top, bottom):
    s.rect(cx - 3, top, cx + 2, bottom, "bark")
    s.rect(cx - 3, top, cx - 2, bottom, "fence")          # lit side
    s.rect(cx + 2, top, cx + 2, bottom, "ink")
    s.rect(cx - 5, bottom - 1, cx + 4, bottom, "bark")    # roots flare out
    s.p(cx - 1, top + 6, "fence_dark"); s.p(cx, top + 12, "fence_dark")


def make_maple(season):
    """Sugar maple: green in spring and summer, red and orange in autumn,
    bare branches in winter."""
    s = Spr(48, 72)
    tree_trunk(s, 24, 34, 69)
    if season == "winter":
        # bare branches spreading up and out, with a little snow
        for i in range(14):
            s.p(24 - i, 34 - i, "bark"); s.p(24 + i, 34 - i, "bark")
            s.p(24 - i // 2, 30 - i, "bark"); s.p(24 + i // 2, 30 - i, "bark")
        for x, y in ((11, 21), (37, 21), (18, 17), (30, 17), (24, 16)):
            s.rect(x - 1, y - 1, x + 1, y - 1, "cream")
        s.outline()
        return s
    if season == "autumn":
        dark, mid, light = "barn_dark", "maple", "pumpkin"
    else:
        dark, mid, light = "leaf_dark", "leaf", "sprout"
    # a big round crown made of overlapping leafy clumps
    for cx, cy, r in ((24, 22, 17), (13, 28, 10), (35, 28, 10), (17, 13, 9), (31, 13, 9), (24, 8, 8)):
        s.ellipse(cx, cy, r, r * 0.85, mid)
    # shade underneath and on the right, light on the top left
    s.recolour_where(lambda x, y: s.get(x, y) == mid and (y > 30 or x > 36), dark)
    for cx, cy in ((14, 10), (20, 6), (10, 20), (17, 16), (26, 12), (12, 26)):
        s.ellipse(cx, cy, 2.5, 2, light)
    for x, y in ((30, 26), (22, 30), (36, 20), (28, 18)):
        s.p(x, y, dark); s.p(x + 1, y, dark)
    if season == "autumn":
        for x, y in ((9, 66), (31, 68), (38, 64), (14, 69)):   # fallen leaves
            s.p(x, y, "maple"); s.p(x + 1, y, "pumpkin")
    s.outline()
    return s


def make_pine():
    """Eastern white pine: tall, layered, soft blue-green, the same all year."""
    s = Spr(48, 72)
    tree_trunk(s, 24, 50, 69)
    for i, (cy, half) in enumerate(((12, 8), (21, 13), (30, 17), (39, 20), (48, 22))):
        for y in range(cy - 6, cy + 3):
            w = int(half * (y - (cy - 7)) / 9) + 2
            s.rect(24 - w, y, 24 + w, y, "grass_dark")
        s.rect(24 - half, cy + 2, 24 + half, cy + 2, "leaf_dark")
        s.p(24 - half // 2, cy - 2, "grass"); s.p(24 - half // 2 - 1, cy - 1, "grass")
        s.p(24 - half // 3, cy, "grass_light")
    s.rect(24, 3, 24, 6, "grass_dark")
    s.outline()
    return s


def make_birch(season):
    """Paper birch: a slim white trunk with dark marks and a light, airy
    crown; bright yellow in autumn, bare and pale in winter."""
    s = Spr(48, 72)
    cx = 24
    s.rect(cx - 2, 30, cx + 1, 69, "cream")                 # white papery bark
    s.rect(cx + 1, 30, cx + 1, 69, "limestone")             # shade side
    for y in (35, 41, 46, 52, 57, 63):                      # dark bark marks
        s.p(cx - 2 + (y % 3), y, "ink"); s.p(cx - 1 + (y % 3), y, "fur_dark")
    s.rect(cx - 4, 68, cx + 3, 69, "limestone")             # roots
    if season == "winter":
        for i in range(12):
            s.p(cx - i // 2, 30 - i, "limestone"); s.p(cx + i // 2, 30 - i, "limestone")
            s.p(cx - i, 34 - i // 2, "fur_grey"); s.p(cx + i, 34 - i // 2, "fur_grey")
        for x, y in ((14, 29), (34, 29), (20, 20), (28, 20)):
            s.rect(x - 1, y - 1, x + 1, y - 1, "cream")
        s.outline()
        return s
    if season == "autumn":
        dark, mid, light = "wheat_dark", "wheat", "wheat_light"
    else:
        dark, mid, light = "grass_dark", "grass_light", "sprout"
    # a narrow, loose crown: small clumps with gaps between them
    for x, y, r in ((24, 12, 8), (17, 20, 7), (31, 21, 7), (21, 28, 6), (29, 30, 6), (24, 22, 6)):
        s.ellipse(x, y, r, r * 0.9, mid)
    s.recolour_where(lambda x, y: s.get(x, y) == mid and (y > 27 or x > 31), dark)
    for x, y in ((20, 9), (15, 18), (25, 15), (19, 25)):
        s.ellipse(x, y, 2, 1.5, light)
    if season == "autumn":
        for x, y in ((12, 67), (33, 68), (37, 65)):
            s.p(x, y, "wheat"); s.p(x + 1, y, "wheat_light")
    s.outline()
    return s


def make_oak(season):
    """Bur oak: a short, thick trunk and a wide, dark, rugged crown;
    russet brown in autumn, gnarled bare branches in winter."""
    s = Spr(48, 72)
    cx = 24
    s.rect(cx - 4, 38, cx + 3, 69, "bark")
    s.rect(cx - 4, 38, cx - 3, 69, "driftwood")
    s.rect(cx + 3, 38, cx + 3, 69, "ink")
    for y in (44, 51, 58, 64):                               # rough ridged bark
        s.p(cx - 1, y, "fence_dark"); s.p(cx + 1, y + 3, "fence_dark")
    s.rect(cx - 7, 67, cx + 6, 69, "bark")
    if season == "winter":
        for i in range(16):                                  # crooked, spreading limbs
            s.p(cx - i, 38 - i // 2 - (i % 4 == 0), "bark"); s.p(cx + i, 38 - i // 2 - (i % 3 == 0), "bark")
            s.p(cx - i // 3, 34 - i, "bark"); s.p(cx + i // 3, 34 - i, "bark")
        for x, y in ((9, 29), (39, 29), (20, 19), (28, 19)):
            s.rect(x - 1, y - 1, x + 1, y - 1, "cream")
        s.outline()
        return s
    if season == "autumn":
        dark, mid, light = "fence_dark", "fence", "fence_light"
    else:
        dark, mid, light = "leaf_dark", "leaf", "grass_light"
    # wide and low: the crown is broader than it is tall
    for x, y, r in ((24, 26, 18), (9, 30, 9), (39, 30, 9), (15, 18, 10), (33, 18, 10), (24, 13, 9)):
        s.ellipse(x, y, r, r * 0.75, mid)
    s.recolour_where(lambda x, y: s.get(x, y) == mid and (y > 32 or x > 38), dark)
    for x, y in ((13, 15), (20, 10), (9, 25), (17, 22), (27, 14)):
        s.ellipse(x, y, 2.5, 1.8, light)
    for x, y in ((30, 30), (20, 34), (36, 24), (26, 22), (12, 32)):
        s.p(x, y, dark); s.p(x + 1, y, dark)
    s.outline()
    return s


def make_bee_hotel():
    """A little wooden house for wild solitary bees, on a post. 24x40."""
    s = Spr(24, 40)
    s.rect(11, 22, 12, 38, "fence")
    s.rect(12, 22, 12, 38, "fence_dark")
    s.rect(4, 8, 19, 22, "fence")
    s.rect(4, 8, 5, 22, "fence_light")
    s.rect(2, 4, 21, 8, "barn_red")
    s.rect(2, 4, 21, 5, "apple")
    for y in (11, 14, 17, 20):
        for x in (7, 10, 13, 16):
            s.rect(x, y, x + 1, y + 1, "bark")
            s.p(x, y, "ink")
    s.outline()
    return s


def make_insects():
    """8x8 frames: bee A/B, butterfly A/B, firefly glow on/off."""
    frames = []
    for wing in (0, 1):                        # bumblebee: fuzzy stripes
        s = Spr(8, 8)
        s.ellipse(4, 5, 3, 2, "wheat_light")
        s.rect(3, 3, 3, 7, "ink"); s.rect(5, 3, 5, 7, "ink")
        s.p(1, 5, "ink")
        if wing == 0:
            s.rect(3, 1, 5, 2, "cream")
        else:
            s.rect(2, 2, 3, 2, "cream"); s.rect(5, 2, 6, 2, "cream")
        frames.append(s)
    for wing in (0, 1):                        # monarch butterfly
        s = Spr(8, 8)
        s.rect(3, 2, 4, 6, "ink")
        if wing == 0:
            s.rect(0, 1, 2, 4, "pumpkin"); s.rect(5, 1, 7, 4, "pumpkin")
            s.rect(1, 5, 2, 6, "carrot"); s.rect(5, 5, 6, 6, "carrot")
            s.p(0, 1, "ink"); s.p(7, 1, "ink")
        else:
            s.rect(1, 2, 2, 5, "pumpkin"); s.rect(5, 2, 6, 5, "pumpkin")
        frames.append(s)
    for glow in (1, 0):                        # firefly: the light blinks
        s = Spr(8, 8)
        if glow:
            s.ellipse(4, 4, 3, 3, "wheat")
            s.ellipse(4, 4, 1.5, 1.5, "wheat_light")
            s.p(4, 4, "cream")
        else:
            s.rect(3, 3, 4, 4, "fur_dark")
        frames.append(s)
    return frames


def contact_sheet(groups, path):
    from PIL import ImageFont
    SC = 4
    font = ImageFont.load_default()
    pad = 16
    # lay out each group as a labelled row
    rows = []
    for title, items in groups:
        imgs = [(label, spr.image().resize((spr.w * SC, spr.h * SC), Image.NEAREST)) for label, spr in items]
        rows.append((title, imgs))
    width = max(sum(i.width + pad for _, i in imgs) + pad for _, imgs in rows)
    width = max(width, 600)
    height = sum(max(i.height for _, i in imgs) + 50 for _, imgs in rows) + pad
    sheet_img = Image.new("RGBA", (width, height), PAL["sand_light"] + (255,))
    d = ImageDraw.Draw(sheet_img)
    y = pad
    for title, imgs in rows:
        d.text((pad, y), title, fill=PAL["ink"], font=font)
        y += 16
        x = pad
        for label, im in imgs:
            sheet_img.alpha_composite(im, (x, y))
            d.text((x, y + im.height + 2), label, fill=PAL["bark"], font=font)
            x += im.width + pad
        y += max(i.height for _, i in imgs) + 34
    sheet_img.save(path)


def main():
    out = os.path.join(ROOT, "assets", "sprites")
    os.makedirs(out, exist_ok=True)
    tiles = make_tiles()
    thea = make_thea()
    raccoon = make_raccoon()
    carrot = make_carrot()

    sheet([t for _, t in tiles], len(tiles)).save(os.path.join(out, "tiles.png"))
    sheet(thea, 5).save(os.path.join(out, "thea.png"))
    broom = make_broom()
    broom.image().save(os.path.join(out, "broom.png"))
    well = make_well()
    well.image().save(os.path.join(out, "well.png"))
    make_house().image().save(os.path.join(out, "house.png"))
    make_bed().image().save(os.path.join(out, "bed.png"))
    make_table().image().save(os.path.join(out, "table.png"))
    icons = make_tool_icons()
    sheet([i for _, i in icons], len(icons)).save(os.path.join(out, "tools.png"))
    sheet(raccoon, 3).save(os.path.join(out, "raccoon.png"))
    critters = make_critters()
    sheet(critters, 3).save(os.path.join(out, "critters.png"))
    sheet(carrot, 3).save(os.path.join(out, "carrot.png"))
    crops = make_crops()
    sheet(crops, 4).save(os.path.join(out, "crops.png"))
    items = [item_branch(), item_stone(), item_mulch()]
    sheet(items, 3).save(os.path.join(out, "items.png"))
    make_stove().image().save(os.path.join(out, "stove.png"))
    seasons = ("spring", "summer", "autumn", "winter")
    trees = ([make_maple(x) for x in seasons] + [make_pine()]
             + [make_birch(x) for x in seasons] + [make_oak(x) for x in seasons])
    sheet(trees, 13).save(os.path.join(out, "trees.png"))
    sheet([make_iso_house()], 1).save(os.path.join(out, "house_iso.png"))
    hotel = make_bee_hotel()
    hotel.image().save(os.path.join(out, "bee_hotel.png"))
    insects = make_insects()
    sheet(insects, 6).save(os.path.join(out, "insects.png"))

    labels = ["stand", "step A", "step B", "crouch", "reach"]
    named = [(f"{d} {labels[i]}", thea[r * 5 + i])
             for r, d in enumerate(("down", "left", "right", "up")) for i in range(5)]
    contact_sheet([
        ("Thea (24x48): down, left, right, up", named[:10]),
        ("", named[10:]),
        ("Broom (8x24), well (24x40) and tool icons (16x16)", [("broom", broom), ("well", well)] + icons),
        ("House (144x156), bed, table and stove", [("house", make_house()), ("bed", make_bed()),
                                                   ("table", make_table()), ("stove", make_stove())]),
        ("Raccoon (24x24)", [("walk A", raccoon[0]), ("walk B", raccoon[1]), ("eating", raccoon[2])]),
        ("Barn cat, cottontail and red fox (24x24): walk A, walk B, resting",
         [(f"{k} {n}", critters[i * 3 + j]) for i, k in enumerate(("cat", "cottontail", "fox"))
          for j, n in enumerate(("A", "B", "rest"))]),
        ("Carrot stages (24x24)", [("sprout", carrot[0]), ("leafy", carrot[1]), ("ready", carrot[2])]),
        ("Crops, stand-ins (24x24): stages 1 to 4", [(CROP_ORDER[i // 4][:8] + str(i % 4 + 1), f) for i, f in enumerate(crops[:28])]),
        ("", [(CROP_ORDER[(i + 28) // 4][:8] + str(i % 4 + 1), f) for i, f in enumerate(crops[28:])]),
        ("Trees (48x72): sugar maple spring, summer, autumn, winter; white pine",
         [(n, t) for n, t in zip(("maple spring", "maple summer", "maple autumn", "maple winter", "white pine"), trees)]),
        ("Paper birch and bur oak (48x72): spring, summer, autumn, winter",
         [(f"{k} {x}", trees[5 + i * 4 + j]) for i, k in enumerate(("birch", "oak")) for j, x in enumerate(seasons)]),
        ("On the ground (24x24), bee hotel (24x40) and insects (8x8)",
         [("branch", items[0]), ("stone", items[1]), ("mulch", items[2]), ("bee hotel", hotel)]
         + [(n, f) for n, f in zip(("bee A", "bee B", "monarch A", "monarch B", "firefly on", "firefly off"), insects)]),
        ("Ground tiles (24x24)", tiles[:8]),
        ("", tiles[8:16]),
        ("", tiles[16:]),
    ], os.path.join(ROOT, "docs", "sprites-contact-sheet.png"))
    print("Sprites written to assets/sprites/ and docs/sprites-contact-sheet.png")


if __name__ == "__main__":
    main()
