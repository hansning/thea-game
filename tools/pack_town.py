#!/usr/bin/env python3
"""Pack Gemini's townspeople and town props for the game.

Gemini painted each person facing us, usually in two poses. Claude cut them
out into art_raw/villagers/ (one file per pose, 512 px tall) and the town
props into art_raw/props/. This script:
  - shrinks each person to their height in the game (art is made at 2x:
    a grown-up is about 104 px tall here, so 52 world pixels, a bit taller
    than Thea);
  - puts them in one sheet, assets/sprites/painted/villagers.png: one row per
    person, frame 1 = standing (and walking), frame 2 = talking;
  - does the same for the props (assets/sprites/painted/town_props.png);
  - colours the clear pixels like their painted edge so no dark rim shows
    when the game smooths the pictures (docs/ART_GUIDE.md 10.3).
The rows and poses are listed in data/painted.lua ("base.villagers",
"base.town_props"); keep them in the same order as PEOPLE and PROPS below.

Run: python3 tools/pack_town.py      (needs Python 3 and Pillow)
"""
import os
import sys
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from pack_buildings import bleed  # noqa: E402
from pack_painted import body_x  # noqa: E402

FRAME_W, FRAME_H = 80, 112          # villagers: each frame (2x size)
# (row) person: the two pose files, and how tall they stand (2x pixels)
PEOPLE = [
    ("marguerite", ["elder_stand", "elder_wave"], 96),
    ("owen", ["shopkeeper_notes", "shopkeeper_wave"], 104),
    ("paloma", ["crowd_woman", "crowd_woman"], 100),
    ("fisher", ["fisherman_stand", "fisherman_rope"], 100),
    ("botanist", ["botanist_look", "botanist_books"], 98),
    ("farmer", ["crowd_farmer", "crowd_farmer"], 108),
    ("girl", ["crowd_girl", "crowd_girl"], 70),
    ("grandma", ["crowd_grandma", "crowd_grandma"], 92),
]
WALKS = ("step", "back", "back_step")    # after the two above: a step, seen from behind, a step from behind
PROP_W, PROP_H = 128, 112          # props: each frame (2x size)
# prop name, file, how wide it is in the game (2x pixels)
PROPS = [
    ("table", "town_table", 100),
    ("bench", "town_sign_bench", 84),
    # the barn's insides (Gemini's barn_interior_props, cut out by Claude)
    ("hay", "barn_hay", 76),
    ("trough", "barn_trough", 88),
    ("nests", "barn_nests", 72),
]


def fit(path, height=None, width=None):
    im = Image.open(path).convert("RGBA")
    im = im.crop(im.getbbox())
    if height:
        size = (max(1, round(im.width * height / im.height)), height)
    else:
        size = (width, max(1, round(im.height * width / im.width)))
    return im.resize(size, Image.LANCZOS)


def main():
    sheet = Image.new("RGBA", (FRAME_W * (2 + len(WALKS)), FRAME_H * len(PEOPLE)))
    for row, (name, poses, tall) in enumerate(PEOPLE):
        for i, pose in enumerate(poses):
            im = fit("art_raw/villagers/%s.png" % pose, height=tall)
            if im.width > FRAME_W - 4:   # a wide pose (a wave): shrink to fit the frame
                im = im.resize((FRAME_W - 4, round(im.height * (FRAME_W - 4) / im.width)), Image.LANCZOS)
            x = i * FRAME_W + (FRAME_W - im.width) // 2
            y = row * FRAME_H + FRAME_H - 2 - im.height       # feet 2 px above the frame's bottom
            sheet.paste(im, (x, y), im)
        # Hans's Gemini paintings of them walking (tools/pack_game_art.py cuts them out).
        # They share one scale, set by the picture where they stand still.
        still = Image.open("art_raw/villagers/%s_back.png" % name)
        scale = tall / still.height
        for i, pose in enumerate(WALKS):
            im = Image.open("art_raw/villagers/%s_%s.png" % (name, pose)).convert("RGBA")
            im = im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)
            x = (2 + i) * FRAME_W + round(FRAME_W / 2 - body_x(im))
            sheet.paste(im, (x, row * FRAME_H + FRAME_H - 2 - im.height), im)
        print(name, "ok")
    bleed(sheet).save("assets/sprites/painted/villagers.png", optimize=True)

    props = Image.new("RGBA", (PROP_W * len(PROPS), PROP_H))
    for i, (name, f, wide) in enumerate(PROPS):
        im = fit("art_raw/props/%s.png" % f, width=wide)
        x = i * PROP_W + (PROP_W - im.width) // 2
        props.paste(im, (x, PROP_H - 2 - im.height), im)
        print(name, im.size)
    bleed(props).save("assets/sprites/painted/town_props.png", optimize=True)


if __name__ == "__main__":
    main()
