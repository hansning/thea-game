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
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tiled

W, H = 60, 48
THEA = (26, 23)           # the tile she stands on in the painting
TX, TY, K = 628, 595, 0.4
OLD = os.path.join(tiled.OUT, "farm.tmx")

# round hills: column, row, reach, height. All out in the wild land: the yard,
# the beds and the pasture stay level like the painting.
# So does the open ground east of the lane, kept for greenhouses, tunnels and
# cold frames Thea will build later.
HILLS = [(7, 8, 6, 2.5), (8, 29, 7, 3), (15, 40, 5, 1.5), (55, 26, 5, 2), (50, 35, 6, 2.5)]


def at(x, y):
    gx, gy = (x - TX) * K, (y - TY) * K
    return round(THEA[0] + (gx / 16 + gy / 8) / 2), round(THEA[1] + (gy / 8 - gx / 16) / 2)


def shore_rows():
    """The lake, its beach, reeds, dock and river mouth stay as they were."""
    import re
    import xml.etree.ElementTree as ET
    root = ET.parse(OLD).getroot()
    grids = {l.get("name"): [int(n) for n in re.findall(r"\d+", l.find("data").text)] for l in root.findall("layer")}
    letters = [t[0] for t in tiled.LETTERS]
    rows = {}
    for r in range(41, H + 1):
        rows[r] = [letters[(grids["things"][(r - 1) * W + c] or grids["ground"][(r - 1) * W + c]) - 1] for c in range(W)]
    return rows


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
    rect("d", 27, 10, 27, 41)             # up to the pasture, down toward the dock
    rect("d", 10, 33, 39, 33)             # below the beds
    put("d", 26, 41)
    rect("d", 25, 41, 25, 43)
    # the beds: corn behind its fence, the open rows, the little trellis patch
    # (the corn bed is at the end of the row, past the greenhouse, which stands where it was painted)
    rect("h", 21, 35, 25, 39)
    ring(20, 34, 26, 40, gaps={(23, 34)})
    put("d", 23, 34)
    rect("h", 28, 26, 34, 32)
    rect("h", 28, 22, 31, 24)
    rect("f", 35, 27, 35, 29)
    rect("h", 33, 22, 36, 23)             # the cut-flower bed, by the farm stand (2026-12-22)
    # the barn in its fenced pen, where the painting has the hen house
    rect("d", 29, 17, 36, 18)
    ring(28, 10, 37, 19, gaps={(32, 19), (33, 19)})
    rect("d", 32, 19, 33, 20)
    rect("1", 29, 11, 35, 16)
    put("D", 32, 16)
    # farmhouse, greenhouse, garden shed
    rect("X", 21, 14, 26, 19)
    put("D", 24, 19)
    # (house, greenhouse and corn bed stand in one row, not as painted: Hans, 2026-12-22)
    rect("2", 21, 27, 25, 32)
    put("D", 23, 32)
    rect("3", 24, 23, 25, 24)           # (toward the lane, or the greenhouse hides it; any higher, it hides the porch steps: Hans, 2026-12-22)
    # well, mailbox, tool rack, farm stand
    put("w", 30, 34)
    put("Q", 26, 20)
    put("R", 25, 20)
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
    # the lake shore, as before
    for r, row in shore_rows().items():
        for c, ch in enumerate(row, 1):
            if ch not in "gmhdPMYO":
                put(ch, c, r)
    # the fence round the farm, with the lane's gap at the top
    for c in range(1, W + 1):
        if c not in (39, 40):
            put("f", c, 1)
    for r in range(1, 45):
        if g[r - 1][0] != "b":
            put("f", 1, r)
        if g[r - 1][W - 1] in "gm":
            put("f", W, r)
    return ["".join(r) for r in g]


if __name__ == "__main__":
    rows = layout()
    for i, row in enumerate(rows, 1):
        print(f"{i:3d} {row}")
    if "overwrite" in sys.argv[1:]:
        tiled.write_map("farm", rows, HILLS)
