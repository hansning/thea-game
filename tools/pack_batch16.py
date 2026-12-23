#!/usr/bin/env python3
"""Pack Hans's Gemini batch 16 (2026-12-23): shoppers, garden things and snowy yard things.

Use: python3 tools/pack_batch16.py <folder with the sheets>
(kept in /mnt/project-files/thea/gemini-art/batch16/)

  419bb31c, 97793c55  six shoppers, standing and walking -> shoppers.png: a row each;
                      standing, a step, from behind, a step from behind
  4f3ea27d, f1ea0835  puddles, leaves, edging, birdhouse, toad, compost bin, cellar
                      -> yard_things.png, plus the birdhouse's walls alone (for paint)
  459515e8            yard things in snow -> outdoor_winter.png, in outdoor.png's order
The haircut, raincoat and accessory sheets in that folder are packed elsewhere.
Everything comes out at 2x the size it's drawn. Needs Python 3 and Pillow.
"""
import glob
import os
import sys

from PIL import Image

import pack_painted as pp

PAINTED = os.path.join(pp.ROOT, "assets", "sprites", "painted")
STEP = 8                    # pictures are found on a copy this many times smaller
SMALL_GAPS = (3, 9, 5)      # between fingers and under handles (pack_painted.fill_pockets)

# name: width in the game's sheet (a tile is 64 wide), in the order they're painted
GARDEN = [("puddle3", 56), ("puddle2", 44), ("puddle1", 30), ("leaves", 50), ("stoneStep", 50), ("edge", 40),
          ("birdhouse", 34), ("toadHouse", 50), ("toad", 26)]
CELLAR = [("bin_empty", 60), ("bin_full", 60), ("bin_ready", 60), ("cellar", 64)]
FRAME = (72, 80)
# name: width, like "sides" in data/furniture_art.lua but with the snow round it. None = not used
SNOW = [(None, 0), ("pump_broken", 22), ("pump_mended", 30), ("mailbox", 25), ("cold_frame_broken", 62),
        ("cold_frame_mended", 48), ("farm_stand", 48), ("beehive", 30), ("board", 36), ("tin", 11), ("rubble", 44),
        ("sap_pail", 14)]
SNOW_FRAME = (96, 112)


def cut(folder, tag, rows, whole=()):
    """Every picture on a sheet, background cleared, as rows from left to right.
    whole = the ones (counted from 0) whose greys inside are paint, like water and glass."""
    with Image.open(glob.glob(os.path.join(folder, "*" + tag + ".*"))[0]) as opened:
        page = opened.convert("RGBA")
    grey = pp.background_colour(page)
    small = page.convert("RGB").resize((page.width // STEP, page.height // STEP), Image.Resampling.BOX)
    pixels = small.load()
    ink = {(x, y) for x in range(small.width) for y in range(small.height)
           if max(abs(pixels[x, y][i] - grey[i]) for i in range(3)) > 14}
    boxes = []
    while ink:                                  # one picture = all the ink that touches
        edge = [ink.pop()]
        group = list(edge)
        while edge:
            x, y = edge.pop()
            for near in [(x + dx, y + dy) for dx in (-2, -1, 0, 1, 2) for dy in (-2, -1, 0, 1, 2)]:
                if near in ink:
                    ink.remove(near)
                    edge.append(near)
                    group.append(near)
        if len(group) > 60:
            xs, ys = [p[0] for p in group], [p[1] for p in group]
            boxes.append((min(xs), min(ys), max(xs) + 1, max(ys) + 1))
    out = [[] for _ in range(rows)]
    boxes.sort(key=lambda b: (int((b[1] + b[3]) / 2 / small.height * rows), b[0]))
    for i, box in enumerate(boxes):
        art = page.crop(tuple(v * STEP + (-12 if side < 2 else 12) for side, v in enumerate(box)))
        pp.remove_background(art, grey, True, pockets=i not in whole and SMALL_GAPS)
        art.putalpha(art.getchannel("A").point(lambda a: 0 if a <= pp.FAINT else a))
        out[int((box[1] + box[3]) / 2 / small.height * rows)].append(art.crop(art.getbbox()))
    return out


def resized(art, scale):
    return art.resize((max(1, round(art.width * scale)), max(1, round(art.height * scale))), Image.Resampling.LANCZOS)


def sheet(name, arts, frame, cols, below=2):
    """Pictures in a grid, each standing in the middle of its frame, `below` pixels off its bottom."""
    fw, fh = frame
    out = Image.new("RGBA", (fw * cols, fh * -(-len(arts) // cols)), (0, 0, 0, 0))
    for i, (art, middle) in enumerate(arts):
        cell = Image.new("RGBA", frame, (0, 0, 0, 0))
        cell.paste(art, (round(fw / 2 - middle), fh - below - art.height))
        if art.width > fw or art.height > fh - below:
            sys.exit(f"{name} {i}: {art.size} is too big for its frame")
        out.paste(pp.bleed_edges(cell), (i % cols * fw, i // cols * fh))
    out.save(os.path.join(PAINTED, name + ".png"), optimize=True)
    print(name, out.size)


def walls(birdhouse):
    """The birdhouse's cream walls alone, so paint tints them and not the roof or the post."""
    out = birdhouse.copy()
    px = out.load()
    low = out.height * 0.8                      # below this it's the post
    for x in range(out.width):
        for y in range(out.height):
            r, g, b, a = px[x, y]
            if y > low or y < out.height * 0.3 and x < out.width * 0.5 or min(r, g, b) < 120 or r - b > 75:
                px[x, y] = (0, 0, 0, 0)
            else:
                light = min(255, round((r + g + b) / 3 * 1.12))
                px[x, y] = (light, light, light, a)
    return out


def main(folder):
    standing, walking = cut(folder, "419bb31c", 2), cut(folder, "97793c55", 2)
    people = []
    for i in range(6):
        scale = 102 / max(row[0][i].height for row in (standing, walking))
        for art in (standing[0][i], walking[0][i], standing[1][i], walking[1][i]):
            art = resized(art, scale)
            people.append((art, pp.body_x(art)))
    sheet("shoppers", people, (80, 112), 4)

    things = []
    pictures = sum(cut(folder, "4f3ea27d", 3, whole=(0, 1, 2)), []) + sum(cut(folder, "f1ea0835", 2), [])
    if len(pictures) != len(GARDEN + CELLAR):
        sys.exit(f"found {len(pictures)} garden things")
    for (name, wide), art in zip(GARDEN + CELLAR, pictures):
        art = resized(art, wide / art.width)
        things.append((art, art.width / 2))
        if name == "birdhouse":
            birdhouse = art
    things.append((walls(birdhouse), birdhouse.width / 2))
    sheet("yard_things", things, FRAME, 7)

    snow = []
    for (name, sides), art in zip(SNOW, sum(cut(folder, "459515e8", 3, whole=(4, 5)), [])):
        if name:
            art = resized(art, sides * 32 / 24 / art.width)
            snow.append((art, art.width / 2))
    sheet("outdoor_winter", snow, SNOW_FRAME, 6)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
