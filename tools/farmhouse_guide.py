#!/usr/bin/env python3
"""tools/farmhouse_guide.py: the painting guide for the farmhouse (Hans,
2026-12-14: the watercolour look, step 3).

The game builds the farmhouse from parts (data/farmhouse.lua) and bakes it
into one picture (src/world_draw.lua drawBaked). That picture, saved from the
game as art_raw/guides/house/farmhouse_baked.png (442 x 514 at 2x, see the
note below), is the perfect shape guide: ComfyUI repaints it in the target
style, and because the painting keeps the guide's exact outline, it can sit
in the game in the same spot, with the porch, door and walls where Thea
bumps into them.

This script puts it on a cream background, as big as fits in 1024 x 1024,
and writes art_raw/guides/house/farmhouse_guide.png plus the scale and
offset (farmhouse_guide.json), so tools/pack_farmhouse.py can map the
painting back.

How the baked picture was saved: a copy of main.lua with a few lines added
that, after 100 frames on the farm, saves world_draw.baked.farmhouse's canvas
(world.baked in src/world_draw.lua) and prints its box: x0 -95, y0 -125
(screen units) at 2 pixels a unit.
Run: python3 tools/farmhouse_guide.py   (needs Pillow)
"""
import json
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HOUSE = os.path.join(ROOT, "art_raw", "guides", "house")
CREAM = (238, 230, 214)
SIZE = 1024
MARGIN = 40


def main():
    baked = Image.open(os.path.join(HOUSE, "farmhouse_baked.png")).convert("RGBA")
    box = baked.getbbox()                       # the house itself, without empty canvas
    house = baked.crop(box)
    scale = min((SIZE - 2 * MARGIN) / house.width, (SIZE - 2 * MARGIN) / house.height)
    big = house.resize((round(house.width * scale), round(house.height * scale)), Image.Resampling.LANCZOS)
    guide = Image.new("RGB", (SIZE, SIZE), CREAM)
    ox, oy = (SIZE - big.width) // 2, (SIZE - big.height) // 2
    guide.paste(big, (ox, oy), big)
    guide.save(os.path.join(HOUSE, "farmhouse_guide.png"))
    with open(os.path.join(HOUSE, "farmhouse_guide.json"), "w") as f:
        json.dump({"baked_size": baked.size, "house_box": box, "scale": scale,
                   "offset": [ox, oy], "big_size": big.size}, f, indent=1)
    print("wrote art_raw/guides/house/farmhouse_guide.png", box, round(scale, 3))


if __name__ == "__main__":
    main()
