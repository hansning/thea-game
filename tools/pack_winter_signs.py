#!/usr/bin/env python3
"""Pack Gemini's winter trees, notice board, woods gateway and driftwood (batch 17, 2026-12-24).

trees_bare.png   the six farm trees without their leaves, each the size of its other seasons
town_signs.png   the notice board and the gateway into the North Woods, each with and
                 without snow, a driftwood log and a tangle of driftwood
Their places are listed in data/painted.lua ("base.trees_bare", "base.town_signs").

Run: cd tools; python3 -B pack_winter_signs.py <folder with the sheets>
"""
import sys

import pack_game_art as art
from pack_farm_spring import LEAFY, piece, row_of, sized, stand
from pack_gemini_pieces import save

art.SHEETS.update({"bare": ("9d6c46a2", 3, 2), "signs": ("7995da02", 3, 2)})
LEAFY.add("bare")

# maple, oak, birch, hickory, walnut, pawpaw: how tall and at most how wide (2x pixels)
TREES = [(168, 166), (160, 166), (200, 166), (170, 166), (164, 166), (96, 104)]
SIGNS = [(64, 94), (64, 94), (60, 94), (60, 94), (60, 60), (60, 56)]


def main():
    folder = sys.argv[1]
    save(row_of([stand(sized(piece(folder, "bare", i // 3 + 1, i % 3 + 1), *size), (168, 252))
                 for i, size in enumerate(TREES)]), "trees_bare")
    save(row_of([stand(sized(piece(folder, "signs", i // 3 + 1, i % 3 + 1), *size), (96, 72), lambda im: im.width / 2)
                 for i, size in enumerate(SIGNS)]), "town_signs")


if __name__ == "__main__":
    main()
