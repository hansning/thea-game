#!/usr/bin/env python3
"""Make the painted ground sheet from Gemini's flat ground textures.

Use: python3 tools/make_painted_ground.py

Gemini painted the ground as flat rectangles (art_raw/ground/), several
panels side by side. The game's ground tiles are diamonds (src/world_draw.lua
draws them from a sheet laid out like scrabling's isometric_tiles.png: 11
cells to a row, the diamond's top point at (16, 8) of each 32x32 cell, with a
strip of earth below it).

This script:
  - finds each panel in a texture (the panels are cut into equal parts, and a
    little is trimmed off every side to lose borders and gutters);
  - takes a square from the middle of the panel and lays it into a diamond
    (turned 45 degrees and squashed to half height, like the game's ground);
  - starts from scrabling's sheet blown up 2x and pastes the painted diamonds
    over the cells listed in TILES, so the earth strips and any cell Gemini
    hasn't painted stay as they were.
Output: assets/sprites/painted/ground.png (704x704, 64x64 cells, 2x size).
"""
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "art_raw", "ground")
BASE_SHEET = os.path.join(ROOT, "assets", "thirdparty", "scrabling", "tiles", "isometric_tiles.png")
OUTPUT = os.path.join(ROOT, "assets", "sprites", "painted", "ground.png")
CELL = 64          # 2x scrabling's 32
TRIM = 0.08        # share of each panel trimmed off every side (borders, gutters)

# cell number in the sheet -> (texture file, how many panels it has, which panel)
# Cell numbers are the ISO_TILE numbers in src/world_draw.lua.
TILES = {
    22: ("ground_grass.png", 3, 1),          # short yard grass
    23: ("ground_grass.png", 3, 2),
    24: ("ground_grass.png", 3, 3),
    35: ("ground_grass.png", 3, 1),          # forest floor
    29: ("ground_grass.png", 3, 2),
    27: ("ground_grass_states.png", 2, 1),   # mowed
    33: ("ground_grass.png", 3, 2),          # tall wild grass (the tufts stand on it)
    34: ("ground_grass.png", 3, 3),
    30: ("ground_grass_states.png", 2, 2),   # weedy meadow, with clover flowers
    31: ("ground_grass_states.png", 2, 2),
    0: ("ground_dirt_paths.png", 3, 1),      # dry dirt path
    18: ("ground_dirt_paths.png", 3, 2),     # a dried-out neighbour's field
    11: ("ground_worked_soil.png", 4, 1),    # packed old field
    17: ("ground_worked_soil.png", 4, 2),    # loosened soil
    25: ("ground_worked_soil.png", 4, 3),    # raked bed, in rows
    61: ("ground_paved_paths.png", 3, 3),    # village cobbles
    63: ("ground_paved_paths.png", 3, 2),    # village square slabs
}


def panel(texture, count, index):
    """One panel of a texture, trimmed, as the biggest square in its middle."""
    w, h = texture.size
    pw = w / count
    left, right = (index - 1) * pw, index * pw
    left, right = left + pw * TRIM, right - pw * TRIM
    top, bottom = h * TRIM, h * (1 - TRIM)
    side = min(right - left, bottom - top)
    cx, cy = (left + right) / 2, (top + bottom) / 2
    box = tuple(round(v) for v in (cx - side / 2, cy - side / 2, cx + side / 2, cy + side / 2))
    return texture.crop(box).resize((256, 256), Image.Resampling.LANCZOS)


def diamond(square):
    """Lay a square texture into the 64x32 diamond at the top of a 64x64 cell.

    A ground point (x, y) from 0 to 1 sits on screen at
    u = 32 + (x - y) * 32, v = 16 + (x + y) * 16, so each screen pixel looks
    back at x = (u - 32) / 64 + (v - 16) / 32, y = (v - 16) / 32 - (u - 32) / 64."""
    full = square.width
    s = full * 0.94              # stay a little inside the square, so the
    m = full * 0.03              # one-pixel overlap never samples off its edge
    a, b = s / 64, s / 32
    data = (a, b, -s / 2 - b * 16 + m, -a, b, s / 2 - b * 16 + m)
    return square.transform((CELL, CELL), Image.Transform.AFFINE, data,
                            resample=Image.Resampling.BICUBIC)


def main():
    with Image.open(BASE_SHEET) as opened:
        base = opened.convert("RGBA")
    sheet = base.resize((base.width * 2, base.height * 2), Image.Resampling.NEAREST)
    textures = {}
    # the diamond, one pixel bigger all round so neighbours overlap a touch (no seams)
    mask = Image.new("L", (CELL, CELL), 0)
    ImageDraw.Draw(mask).polygon([(32, 15), (65, 32), (32, 50), (-1, 32)], fill=255)
    # above the diamond's sides: cleared, so no pixel-art grass blades poke out
    above = Image.new("L", (CELL, CELL), 0)
    ImageDraw.Draw(above).polygon([(0, 0), (64, 0), (64, 32), (32, 16), (0, 32)], fill=255)
    clear = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    for cell, (name, count, index) in sorted(TILES.items()):
        if name not in textures:
            with Image.open(os.path.join(RAW, name)) as opened:
                textures[name] = opened.convert("RGBA")
        tile = diamond(panel(textures[name], count, index))
        x, y = (cell % 11) * CELL, (cell // 11) * CELL
        sheet.paste(clear, (x, y), above)
        sheet.paste(tile, (x, y), mask)
    os.makedirs(os.path.dirname(OUTPUT), exist_ok=True)
    sheet.save(OUTPUT)
    print(f"Saved {os.path.relpath(OUTPUT, ROOT)} ({sheet.width}x{sheet.height}, "
          f"{len(TILES)} painted cells)")


if __name__ == "__main__":
    main()
