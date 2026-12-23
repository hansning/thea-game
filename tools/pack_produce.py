#!/usr/bin/env python3
"""Cut the picked vegetables off Hans's Gemini sheets (2026-12-23) into produce.png.

Use: python3 tools/pack_produce.py <folder with the sheets>
(sheets kept in /mnt/project-files/thea/gemini-art/batch14/)

Each picture fills a 64x64 square, in the order of PRODUCE; data/painted.lua
"base.produce" names them. The sheets hold more vegetables than the game grows:
to use another, add it to the end of PRODUCE and to data/painted.lua.
There's no cauliflower on the sheets: it's the ripe plant from the older
crops_cauliflower.webp, one folder up.
"""
import os
import sys

from PIL import Image

import pack_game_art as art

art.SHEETS.update({"asian": ("044d4e4a", 5, 3), "common": ("c735e866", 5, 3)})
PRODUCE = [
    ("common", 2, 4),   # carrot
    ("asian", 1, 1),    # bok choy
    ("asian", 3, 2),    # gai lan
    ("common", 3, 2),   # tomato
    ("common", 1, 4),   # green bean
    ("common", 1, 3),   # snow pea
    ("common", 2, 1),   # pepper
    ("common", 1, 1),   # onion
    ("common", 1, 2),   # green onion
    ("common", 3, 1),   # cilantro
    ("common", 1, 5),   # corn
    ("common", 2, 3),   # squash
    "cauliflower",
]
SIZE, COLUMNS = 64, 7


def picture(folder, where):
    if where == "cauliflower":
        with Image.open(os.path.join(folder, "..", "crops_cauliflower.webp")) as opened:
            im = opened.convert("RGBA")
        im = im.crop((im.width * 2 // 3, 0, im.width, im.height))
        return art.biggest_shape(im)
    return art.piece([folder], *where)      # (keeps the one big shape, so no stray specks)


def main(folder):
    out = Image.new("RGBA", (SIZE * COLUMNS, SIZE * -(-len(PRODUCE) // COLUMNS)), (0, 0, 0, 0))
    for i, where in enumerate(PRODUCE):
        im = picture(folder, where)
        im = im.crop(im.getbbox())
        scale = (SIZE - 4) / max(im.size)
        im = im.resize((round(im.width * scale), round(im.height * scale)), Image.Resampling.LANCZOS)
        out.paste(im, (i % COLUMNS * SIZE + (SIZE - im.width) // 2, i // COLUMNS * SIZE + (SIZE - im.height) // 2))
    art.save(out, "produce")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
