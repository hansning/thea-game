#!/usr/bin/env python3
"""Pack Gemini's painted buildings (art_raw/buildings/*.png) for the game.

Each painting is a building seen from the game's angle on a see-through
background. For each one the script:
  - trims it and shrinks it to WIDTH pixels wide (art is made at 2x);
  - finds its front corner (the lowest painted point: where the two walls
    that face us meet the ground) and its left and right edges;
  - gives the clear pixels the colour of the nearest painted edge, so no dark
    rim shows when the game smooths the picture (docs/ART_GUIDE.md 10.3);
  - writes assets/sprites/painted/buildings/<name>.png and the measurements
    to data/building_art.lua (the game uses them to fit each painting onto its
    building's footprint).

Run: python3 tools/pack_buildings.py      (needs Python 3 and Pillow)
"""
import os
from PIL import Image, ImageFilter

WIDTH = 448
SEASONS = ("spring", "autumn", "winter")
SRC = "art_raw/buildings"
OUT = "assets/sprites/painted/buildings"


def bleed(im):
    """Colour the clear pixels like their nearest painted neighbour."""
    rgb = Image.new("RGBA", im.size)
    rgb.paste(im)
    solid = im.split()[3].point(lambda a: 255 if a > 0 else 0)
    base = Image.new("RGBA", im.size, (0, 0, 0, 0))
    base.paste(im, mask=solid)
    filled = base
    for _ in range(4):
        grown = filled.filter(ImageFilter.MaxFilter(3))
        mask = filled.split()[3].point(lambda a: 255 if a > 0 else 0)
        grown.paste(filled, mask=mask)
        filled = grown
    out = Image.new("RGBA", im.size)
    r, g, b, _ = filled.split()
    out = Image.merge("RGBA", (r, g, b, im.split()[3]))
    return out


def measure(im):
    a = im.split()[3].load()
    w, h = im.size
    # the lowest rows with paint: their middle is the front corner
    bottom = max(y for y in range(h) for x in range(0, w, 2) if a[x, y] > 200)
    xs = [x for y in range(bottom - 3, bottom + 1) for x in range(w) if a[x, y] > 200]
    front = sum(xs) / len(xs)
    cols = [x for x in range(w) if any(a[x, y] > 200 for y in range(0, h, 2))]
    return round(front), bottom, min(cols), max(cols)


def main():
    os.makedirs(OUT, exist_ok=True)
    lines = []
    for f in sorted(os.listdir(SRC)):
        if not f.endswith(".png"):
            continue
        name = f[:-4]
        im = Image.open(os.path.join(SRC, f)).convert("RGBA")
        box = im.getbbox()
        # g_ pictures (Gemini's seasonal town, tools/town_season_cutouts.py)
        # come as a set cut from lined-up paintings: <name>.png (summer) and
        # <name>_spring/_autumn/_winter.png. Crop and scale every season like
        # its summer picture, so they line up and share one measured base.
        stem, _, season = name.rpartition("_")
        if name.startswith("g_") and season in SEASONS:
            box = Image.open(os.path.join(SRC, stem + ".png")).getbbox()
        im = im.crop(box)
        im = im.resize((WIDTH, round(im.height * WIDTH / im.width)), Image.LANCZOS)
        im = bleed(im)
        im.save(os.path.join(OUT, name + ".png"), optimize=True)
        fx, fy, left, right = measure(im)
        lines.append('  %s = { file = "buildings/%s.png", front = { %d, %d }, left = %d, right = %d },'
                     % (name, name, fx, fy, left, right))
        print(name, im.size, "front", fx, fy, "edges", left, right)
    with open("data/building_art.lua", "w") as out:
        out.write("""-- data/building_art.lua: Gemini's painted buildings, measured by
-- tools/pack_buildings.py (don't edit the numbers by hand: run the tool).
-- front = the front corner in the picture (where it meets the ground);
-- left, right = the picture's painted edges. The game fits each picture
-- onto its building's footprint (src/world_draw.lua drawBuildingArt).
-- Which building uses which picture: "art" in data/village.lua and
-- data/places.lua (art_flip = true mirrors it, for variety).
return {
""" + "\n".join(lines) + "\n}\n")


if __name__ == "__main__":
    main()
