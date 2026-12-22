"""tools/tiled.py: makes the files Hans opens in Tiled (the free map editor).

Claude runs this, not Hans. Run from the repo folder:

  python3 tools/tiled.py tileset
      Makes data/maps/thea_tiles.png and data/maps/thea_tiles.tsx: one picture
      per map letter, each tagged with its letter, so the game knows which
      tile is which (src/tiled.lua reads the letter, not the picture).

  python3 tools/tiled.py export farm FARM data/terrain.lua
      Writes data/maps/farm.tmx from the letter rows called FARM in
      src/map.lua (and the hills in data/terrain.lua). Only needed once per
      place, when it first moves into Tiled. After that, the .tmx file IS the
      map: Hans edits it in Tiled and the game reads it.

The map is isometric in Tiled, like the game (a tile's right-hand neighbour
is down-right on screen), so it looks the same way round as in the game.

Rule: the LETTERS list only ever grows at the end. A tile's number in Tiled is
its place in this list, so moving or removing one would scramble saved maps.
"""
import math
import os
import re
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "data", "maps")
CELL = 64              # each tile picture: 64 wide, 64 tall (the ground diamond is the bottom 32)
COLUMNS = 8

# (letter, name, "ground" or "thing", how to draw it)
# ground: a painted ground file (assets/sprites/painted/ground_world) or a palette colour
# thing: (shape, palette colour)
LETTERS = [
    ("g", "yard grass", "ground", "short_grass"),
    ("m", "tall grass", "ground", "tall_grass"),
    ("h", "old field", "ground", "packed_soil"),
    ("d", "dirt path", "ground", "dirt_path"),
    ("b", "sand", "ground", "#sand_light"),
    ("~", "water", "ground", "#lake"),
    ("f", "fence", "thing", ("fence", "fence")),
    ("X", "house", "thing", ("box", "cream")),
    ("D", "door", "thing", ("door", "fence_dark")),
    ("R", "tool rack", "thing", ("post", "fence_dark")),
    ("Q", "mailbox", "thing", ("post", "lake_dark")),
    ("S", "farm stand", "thing", ("box", "wheat")),
    ("w", "well", "thing", ("well", "limestone")),
    ("M", "sugar maple", "thing", ("tree", "maple")),
    ("P", "white pine", "thing", ("pine", "leaf_dark")),
    ("Y", "paper birch", "thing", ("birch", "grass_light")),
    ("O", "bur oak", "thing", ("tree", "leaf")),
    ("1", "barn", "thing", ("box", "barn_red")),
    ("2", "greenhouse", "thing", ("box", "sky")),
    ("3", "garden shed", "thing", ("box", "fence_light")),
    ("=", "dock", "thing", ("plank", "fence")),
    ("r", "reeds", "thing", ("reeds", "wheat_dark")),
    ("L", "driftwood", "thing", ("log", "driftwood")),
]


def palette():
    src = open(os.path.join(ROOT, "data", "palette.lua")).read()
    return {k: "#" + v for k, v in re.findall(r'^\s*([a-z_]+)\s*=\s*"([0-9a-f]{6})"', src, re.M)}


def font(size):
    for f in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "/Library/Fonts/Arial Bold.ttf"):
        if os.path.exists(f):
            return ImageFont.truetype(f, size)
    return ImageFont.load_default()


def diamond(top):
    """The ground diamond's corners, its top at y = top."""
    return [(CELL / 2, top), (CELL, top + 16), (CELL / 2, top + 32), (0, top + 16)]


def ground_picture(how, pal):
    """A 64x32 diamond of the ground (bottom half of the cell)."""
    tile = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    mask = Image.new("L", (CELL, CELL), 0)
    ImageDraw.Draw(mask).polygon(diamond(32), fill=255)
    if how.startswith("#"):
        fill = Image.new("RGBA", (CELL, CELL), pal[how[1:]])
    else:
        art = Image.open(os.path.join(ROOT, "assets", "sprites", "painted", "ground_world", how + ".png")).convert("RGBA")
        cx, cy = art.width // 2, art.height // 2
        fill = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
        fill.paste(art.crop((cx - 32, cy - 16, cx + 32, cy + 16)), (0, 32))
    tile.paste(fill, (0, 0), mask)
    ImageDraw.Draw(tile).polygon(diamond(32), outline=pal["ink"])
    return tile


def thing_picture(shape, colour, pal):
    """A small sign of the thing, standing on a faint diamond."""
    tile = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(tile)
    d.polygon(diamond(32), fill=(255, 255, 255, 40), outline=pal["ink"])
    c, ink, bark = pal[colour], pal["ink"], pal["bark"]
    if shape in ("tree", "birch"):
        d.rectangle((29, 36, 35, 52), fill=(pal["cream"] if shape == "birch" else bark), outline=ink)
        d.ellipse((12, 8, 52, 42), fill=c, outline=ink)
    elif shape == "pine":
        d.rectangle((29, 42, 35, 52), fill=bark, outline=ink)
        d.polygon([(32, 4), (52, 44), (12, 44)], fill=c, outline=ink)
    elif shape == "fence":
        for x in (18, 44):
            d.rectangle((x - 3, 24, x + 3, 52), fill=c, outline=ink)
        d.line((14, 32, 50, 30), fill=ink, width=3)
        d.line((14, 42, 50, 40), fill=ink, width=3)
    elif shape == "box":
        d.polygon([(32, 20), (58, 33), (58, 48), (32, 61), (6, 48), (6, 33)], fill=c, outline=ink)
        d.line((6, 33, 32, 46, 58, 33), fill=ink, width=1)
        d.line((32, 46, 32, 61), fill=ink, width=1)
    elif shape == "door":
        d.rectangle((22, 22, 42, 54), fill=c, outline=ink)
        d.ellipse((36, 38, 40, 42), fill=pal["wheat_light"])
    elif shape == "post":
        d.rectangle((29, 30, 35, 54), fill=bark, outline=ink)
        d.rectangle((18, 18, 46, 32), fill=c, outline=ink)
    elif shape == "well":
        d.ellipse((14, 34, 50, 56), fill=c, outline=ink)
        d.ellipse((20, 38, 44, 50), fill=pal["lake_dark"])
        d.line((16, 44, 16, 14, 48, 14, 48, 44), fill=bark, width=3)
    elif shape == "plank":
        d.polygon(diamond(32), fill=c, outline=ink)
        for i in range(1, 4):
            d.line((i * 16 - 8, 40 + i * 4 - 8, i * 16 + 8, 40 + i * 4), fill=ink)
    elif shape == "reeds":
        for x in (22, 30, 38, 44):
            d.line((x, 54, x + 2, 22), fill=pal["leaf"], width=2)
            d.ellipse((x - 1, 20, x + 5, 30), fill=c)
    elif shape == "log":
        d.rounded_rectangle((10, 38, 54, 50), radius=6, fill=c, outline=ink)
    return tile


# shorter words for the little pictures (the full name shows in Tiled's panel)
SHORT = {"yard grass": "grass", "tall grass": "tall", "old field": "field", "dirt path": "path",
         "tool rack": "rack", "farm stand": "stand", "sugar maple": "maple", "white pine": "pine",
         "paper birch": "birch", "bur oak": "oak", "greenhouse": "glass", "garden shed": "shed",
         "driftwood": "log"}


def label(tile, text, y, pal):
    d = ImageDraw.Draw(tile)
    f = font(11 if len(text) > 1 else 16)
    w = d.textlength(text, font=f)
    d.text(((CELL - w) / 2, y), text, font=f, fill=pal["cream"], stroke_width=2, stroke_fill=pal["ink"])


def make_tileset():
    pal = palette()
    rows = math.ceil(len(LETTERS) / COLUMNS)
    sheet = Image.new("RGBA", (COLUMNS * CELL, rows * CELL), (0, 0, 0, 0))
    for i, (letter, name, kind, how) in enumerate(LETTERS):
        tile = ground_picture(how, pal) if kind == "ground" else thing_picture(how[0], how[1], pal)
        # words only on things (a map full of "grass" is hard to read; the
        # ground shows its letter, and every tile's full name is in Tiled's panel)
        if kind == "ground":
            label(tile, letter, 38, pal)
        elif letter != "f":
            label(tile, SHORT.get(name, name), 2, pal)
        sheet.paste(tile, ((i % COLUMNS) * CELL, (i // COLUMNS) * CELL), tile)
    os.makedirs(OUT, exist_ok=True)
    sheet.save(os.path.join(OUT, "thea_tiles.png"), optimize=True)

    def esc(s):
        return s.replace("&", "&amp;").replace('"', "&quot;").replace("<", "&lt;").replace(">", "&gt;")
    lines = ['<?xml version="1.0" encoding="UTF-8"?>',
             f'<tileset version="1.10" tiledversion="1.11.0" name="thea_tiles" tilewidth="{CELL}" tileheight="{CELL}" '
             f'tilecount="{len(LETTERS)}" columns="{COLUMNS}" objectalignment="bottom">',
             '  <grid orientation="isometric" width="64" height="32"/>',
             f'  <image source="thea_tiles.png" width="{COLUMNS * CELL}" height="{rows * CELL}"/>']
    for i, (letter, name, kind, _) in enumerate(LETTERS):
        lines += [f'  <tile id="{i}" type="{esc(name)}">',
                  '    <properties>',
                  f'      <property name="letter" value="{esc(letter)}"/>',
                  f'      <property name="kind" value="{kind}"/>',
                  '    </properties>',
                  '  </tile>']
    lines.append('</tileset>')
    open(os.path.join(OUT, "thea_tiles.tsx"), "w").write("\n".join(lines) + "\n")
    print(f"tileset: {len(LETTERS)} tiles")


def rows_from_map_lua(name):
    src = open(os.path.join(ROOT, "src", "map.lua")).read()
    m = re.search(r"^local " + name + r" = \{\n(.*?)^\}", src, re.M | re.S)
    if not m:
        sys.exit(f"no table {name} in src/map.lua")
    return re.findall(r'"([^"]*)"', m.group(1))


def hills_from(lua_file):
    src = open(os.path.join(ROOT, lua_file)).read()
    m = re.search(r"hills = \{(.*?)\n  \}", src, re.S)
    if not m:
        return []
    return [tuple(float(v) for v in h) for h in
            re.findall(r"\{\s*([\d.]+),\s*([\d.]+),\s*([\d.]+),\s*([\d.]+)\s*\}", m.group(1))]


def export(place, table, hills_file=None):
    write_map(place, rows_from_map_lua(table), hills_from(hills_file) if hills_file else None)


def write_map(place, rows, hills=None):
    """Writes data/maps/<place>.tmx from letter rows and hills (column, row, reach, height)."""
    width, height = len(rows[0]), len(rows)
    index = {letter: i for i, (letter, *_ ) in enumerate(LETTERS)}
    kinds = {letter: kind for letter, _, kind, _ in LETTERS}
    ground, things = [], []
    for r, line in enumerate(rows):
        g_row, t_row = [], []
        for c, ch in enumerate(line):
            if ch not in index:
                sys.exit(f"letter {ch!r} at column {c + 1}, row {r + 1} isn't in LETTERS yet")
            if kinds[ch] == "ground":
                g_row.append(index[ch] + 1)
                t_row.append(0)
            else:
                # under a thing: the most common ground around it (the game ignores it)
                near = {}
                for dc, dr in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (-1, 1), (1, -1)):
                    rr, cc = r + dr, c + dc
                    if 0 <= rr < height and 0 <= cc < width and kinds.get(rows[rr][cc]) == "ground":
                        near[rows[rr][cc]] = near.get(rows[rr][cc], 0) + 1
                under = "~" if ch == "=" else (max(near, key=near.get) if near else "g")
                g_row.append(index[under] + 1)
                t_row.append(index[ch] + 1)
        ground.append(g_row)
        things.append(t_row)

    def csv(grid):
        return ",\n".join(",".join(str(v) for v in row) for row in grid)
    lines = ['<?xml version="1.0" encoding="UTF-8"?>',
             f'<map version="1.10" tiledversion="1.11.0" orientation="isometric" renderorder="right-down" '
             f'width="{width}" height="{height}" tilewidth="64" tileheight="32" infinite="0" '
             f'nextlayerid="4" nextobjectid="{len(hills or []) + 1}">',
             ' <tileset firstgid="1" source="thea_tiles.tsx"/>',
             f' <layer id="1" name="ground" width="{width}" height="{height}">',
             '  <data encoding="csv">', csv(ground), '</data>', ' </layer>',
             f' <layer id="2" name="things" width="{width}" height="{height}">',
             '  <data encoding="csv">', csv(things), '</data>', ' </layer>']
    if hills:
        lines.append(' <objectgroup id="3" name="hills" color="#b8893a">')
        for i, (col, row, reach, h) in enumerate(hills):
            # isometric maps measure objects in tile heights (32) both ways;
            # a hill's centre is the middle of its tile
            size = reach * 2 * 32
            x, y = (col - 0.5 - reach) * 32, (row - 0.5 - reach) * 32
            lines += [f'  <object id="{i + 1}" name="hill" x="{x:g}" y="{y:g}" width="{size:g}" height="{size:g}">',
                      '   <properties>', f'    <property name="height" type="float" value="{h:g}"/>',
                      '   </properties>', '   <ellipse/>', '  </object>']
        lines.append(' </objectgroup>')
    lines.append('</map>')
    path = os.path.join(OUT, place + ".tmx")
    open(path, "w").write("\n".join(lines) + "\n")
    print(f"wrote {path}: {width} x {height}")


if __name__ == "__main__":
    if len(sys.argv) >= 2 and sys.argv[1] == "tileset":
        make_tileset()
    elif len(sys.argv) >= 4 and sys.argv[1] == "export":
        export(sys.argv[2], sys.argv[3], sys.argv[4] if len(sys.argv) > 4 else None)
    else:
        print(__doc__)
