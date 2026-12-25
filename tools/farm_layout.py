"""tools/farm_layout.py: lays the real farm out like the farm painting
(art_raw/refs/farmstead_target.png, Hans, 2026-12-22).

Claude ran this once to write data/maps/farm.tmx. Running it again throws away
anything changed in Tiled since, so it asks for the word "overwrite":

  python3 tools/farm_layout.py overwrite

The painting's own Thea sets the scale: she is 86 pixels tall there and about
34 in the game, so 1 painting pixel = 0.4 game pixels. at(x, y) turns a point in
the painting into a farm tile. The farmhouse the barn and the greenhouse are bigger than the
painted ones (Thea walks around inside them at her own size), so they grow
up the screen, away from the yard, and the yard keeps the painting's distances.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tiled

W, H = 120, 96          # twice as long each way (Hans, 2026-12-22: "much much bigger")
DOCK = 27                 # the column the old dock is in, at the end of the path
THEA = (26, 23)           # the tile she stands on in the painting
TX, TY, K = 628, 595, 0.4

# round hills: column, row, reach, height. All out in the wild land: the yard,
# the beds and the pasture stay level like the painting.
# So does the open ground east of the lane, kept for greenhouses, tunnels and
# cold frames Thea will build later.
HILLS = [(7, 8, 6, 2.5), (5, 29, 7, 3), (15, 40, 5, 1.5), (55, 26, 5, 2), (50, 35, 6, 2.5),
         # the new land to the east and south
         (76, 12, 8, 3), (104, 14, 11, 5), (90, 34, 7, 2.5), (110, 42, 8, 3.5), (14, 66, 11, 4.5),
         (50, 74, 9, 3), (104, 68, 10, 4), (78, 78, 8, 2.5), (34, 58, 5, 1.5),
         (30, 14.5, 3, 2.1)]   # the mound over Mum's cellar, behind the house (Hans, 2026-12-24)


def at(x, y):
    gx, gy = (x - TX) * K, (y - TY) * K
    return round(THEA[0] + (gx / 16 + gy / 8) / 2), round(THEA[1] + (gy / 8 - gx / 16) / 2)


def noise(c, r):
    """A number that looks random but is the same every time, 0 to 996."""
    return (c * 73 + r * 179 + c * r * 31) % 997


def add_shore(g, put):
    """The lake along the bottom: a wavy beach, reeds, driftwood, the dock
    Thea can mend, and the marshy river mouth in the bottom right corner."""
    for c in range(1, W + 1):
        edge = 90 + 1.6 * math.sin(c / 6.5) + 1.1 * math.sin(c / 2.9 + 1)     # where the water starts
        if c > 104:
            edge -= ((c - 104) / 16) ** 2 * 5                                  # the river mouth's bay
        edge = round(edge)
        for r in range(edge, H + 1):
            put("~", c, r)
        deep = 1 + (noise(c, 3) % 3 == 0)                                      # one or two tiles of sand
        for r in range(edge - deep, edge):
            put("b", c, r)
        n = noise(c, 7)
        if n % 6 == 0 or (c > 106 and n % 2 == 0):
            put("r", c, edge - deep - 1, only="gm")
        if n % 29 == 5:
            put("L", c, edge - 1)
    top = next(r for r in range(1, H + 1) if g[r - 1][DOCK - 1] == "~")
    for r in range(top - 1, top + 2):
        put("=", DOCK, r)
    return top


# Thick forest (Hans, 2026-12-23, pinned on a picture of the farm): the middle
# tile of each, then how far it reaches across and down.
FORESTS = [(4, 73, 17, 13), (112, 10, 14, 12)]


def add_forest(g, put):
    """The thick forests. No two trunks touch, even at the corners, so Thea can
    always walk between them."""
    for c0, r0, across, down in FORESTS:
        for r in range(3, H - 9):
            for c in range(3, W - 1):
                away = math.hypot((c - c0) / across, (r - r0) / down)
                if away > 1 or g[r - 1][c - 1] != "m" or noise(c, r) >= 520 * min(1, 1.6 - away * 1.3):
                    continue
                near = [g[rr - 1][cc - 1] for rr in range(r - 1, r + 2) for cc in range(c - 1, c + 2)]
                if any(ch in "dfPMYO" for ch in near):
                    continue
                put("PMPYO"[noise(r, c) % 5], c, r)


def add_woods(g, put, yard):
    """Loose groves over the new wild land: never on the old yard, beside a
    path, or right next to another tree."""
    for r in range(4, H - 9):
        for c in range(4, W - 3):
            if yard(c, r) or g[r - 1][c - 1] != "m":
                continue
            # thicker woods in the south-west and the north-east, open meadow between
            thick = max(0, 1 - math.hypot(c - 14, r - 66) / 24, 1 - math.hypot(c - 106, r - 14) / 20,
                        1 - math.hypot(c - 104, r - 66) / 18)
            if noise(c, r) >= 22 + 110 * thick:
                continue
            near = [g[rr - 1][cc - 1] for rr in range(r - 2, r + 3) for cc in range(c - 2, c + 3)]
            if any(ch in "dfPMYO" for ch in near):
                continue
            put("PPMYO"[noise(r, c) % 5], c, r)


def layout():
    g = [["m"] * W for _ in range(H)]

    def put(ch, c, r, only=None):
        if 1 <= c <= W and 1 <= r <= H and (only is None or g[r - 1][c - 1] in only):
            g[r - 1][c - 1] = ch

    def rect(ch, c1, r1, c2, r2, only=None):
        for r in range(r1, r2 + 1):
            for c in range(c1, c2 + 1):
                put(ch, c, r, only)

    def ring(c1, r1, c2, r2, gaps=()):
        for r in range(r1, r2 + 1):
            for c in range(c1, c2 + 1):
                if (c in (c1, c2) or r in (r1, r2)) and (c, r) not in gaps:
                    put("f", c, r)

    # short grass: the yard, and the sheep pasture behind the house
    for r in range(1, H + 1):
        for c in range(1, W + 1):
            if ((c - 27) / 14) ** 2 + ((r - 24) / 12) ** 2 <= 1 or ((c - 29) / 10) ** 2 + ((r - 6) / 4) ** 2 <= 1 or (43 <= c <= 53 and 8 <= r <= 19):
                put("g", c, r)
    # dirt paths
    rect("d", 39, 1, 40, 25)              # the lane in from the road
    rect("d", 24, 21, 40, 21)             # the house to the lane
    rect("d", 24, 20, 24, 21)             # the porch steps
    rect("d", 12, 25, 40, 25)             # across the yard, past Thea
    rect("d", 27, 10, 27, 90)             # up to the pasture, down to the dock
    rect("d", 10, 33, 39, 33)             # below the beds
    # the land Mum and Dad used to work, gone back to grass: two big south fields,
    # an east field and a hay meadow, joined by cart tracks
    rect("g", 30, 44, 58, 56)
    rect("g", 30, 60, 46, 72)
    rect("g", 66, 28, 84, 44)
    rect("g", 64, 52, 92, 64)
    rect("d", 40, 25, 62, 25)             # the east track, past the pond...
    rect("d", 62, 25, 62, 58)
    rect("d", 27, 58, 98, 58)             # ...and the south track
    rect("d", 98, 24, 98, 58)
    rect("d", 62, 24, 98, 24)
    # the beds: corn behind its fence, the open rows, the little trellis patch
    # (the corn bed is west of the building line, off the yard path: Hans, 2026-12-22, more room)
    rect("h", 14, 27, 18, 31)
    ring(13, 26, 19, 32, gaps={(16, 26)})
    put("d", 16, 26)
    rect("h", 28, 26, 34, 32)
    rect("h", 28, 22, 31, 24)
    rect("f", 35, 27, 35, 29)
    rect("h", 33, 22, 36, 23)             # the cut-flower bed, by the farm stand (2026-12-22)
    # the barn in its fenced pen, well up the lane from the house
    rect("d", 29, 11, 36, 11)
    ring(28, 4, 37, 12, gaps={(32, 12), (33, 12)})
    # (the lane bends round the mound over Mum's cellar: Hans, 2026-12-24)
    rect("d", 32, 19, 33, 20)
    rect("d", 33, 13, 34, 18)
    rect("1", 29, 5, 35, 10)
    put("D", 32, 10)
    # farmhouse, greenhouse, garden shed
    rect("X", 21, 14, 26, 19)
    put("D", 24, 19)
    # (house, lean-to and greenhouse have their right-hand walls on one line, the
    # right edge of column 26, six tiles apart: Hans drew it, 2026-12-22)
    rect("3", 24, 26, 26, 29)            # (the open workshop, 2026-12-24: the tool rack is under its roof)
    rect("2", 22, 34, 26, 39)
    put("D", 24, 39)
    rect("d", 24, 40, 26, 40)
    # well, mailbox, tool rack, farm stand
    put("w", 30, 34)
    put("Q", 26, 22)
    put("S", 38, 23)
    # the trees that stand in the painting...
    for ch, x, y in [
            ("M", 350, 190), ("M", 1190, 880), ("M", 265, 1090), ("Y", 660, 270), ("Y", 840, 80),
            ("Y", 1140, 1000), ("P", 570, 110), ("P", 110, 390), ("P", 230, 290),
            ("P", 1130, 270), ("P", 740, 340), ("P", 40, 450), ("P", 1210, 560),
            ("O", 120, 300), ("O", 790, 150), ("O", 1000, 150), ("P", 30, 230),
            ("P", 1240, 1150), ("O", 760, 1180)]:
        put(ch, *at(x, y), only="gm")
    # these three stand further east than painted: the game's trees are taller,
    # and would hide the beds and the fenced corn bed
    put("P", 43, 33, only="gm")
    put("P", 38, 40, only="gm")
    put("M", 36, 42, only="gm")
    # ...and more of the same out in the wild land round it
    for ch, c, r in [
            ("P", 4, 5), ("O", 9, 4), ("Y", 14, 7), ("M", 5, 14), ("P", 10, 11), ("P", 5, 25), ("M", 10, 21),
            ("O", 4, 34), ("P", 9, 37), ("Y", 15, 36), ("P", 44, 5), ("M", 49, 4), ("O", 56, 9), ("Y", 55, 13),
            ("P", 56, 18), ("O", 45, 22), ("M", 56, 29), ("P", 50, 28), ("Y", 47, 40), ("P", 56, 38), ("O", 17, 38)]:
        put(ch, c, r, only="gm")
    add_forest(g, put)
    add_woods(g, put, lambda c, r: c <= 58 and r <= 42)
    add_shore(g, put)
    # the fence round the farm, with the lane's gap at the top
    for c in range(1, W + 1):
        if c not in (39, 40):
            put("f", c, 1)
    for r in range(1, H + 1):
        for c in (1, W):
            if g[r - 1][c - 1] not in "br~L":
                put("f", c, r)
    return ["".join(r) for r in g]


if __name__ == "__main__":
    rows = layout()
    for i, row in enumerate(rows, 1):
        print(f"{i:3d} {row}")
    if "overwrite" in sys.argv[1:]:
        tiled.write_map("farm", rows, HILLS)
