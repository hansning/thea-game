#!/usr/bin/env python3
"""tools/pack_farmhouse.py: put ComfyUI's farmhouse painting in the game
(the watercolour look, step 3; Hans 2026-12-14).

The painting was made from art_raw/guides/house/farmhouse_guide.png, which is
the game's own baked farmhouse (tools/farmhouse_guide.py), scaled up onto
cream. ComfyUI repainted it gently (img2img), so the house sits exactly where
the guide had it. That means we can:
  - cut the painted house out by its own outline (the painter shrinks and
    centres it a little), and stretch it over the guide house's outline,
  - shrink it to the baked picture's size (2 pixels per screen unit),
  - and use the baked picture's own outline as the cut-out mask, so the
    painted house has exactly the shape Thea bumps into (porch, walls).

Output: assets/sprites/painted/farmhouse.png (the same size as the baked
picture). The game draws it in place of the parts when its box matches
(data/farmhouse.lua outside.painted, src/world_draw.lua drawFarmhouse).

Run: python3 tools/pack_farmhouse.py [painting] [--own-outline]
     (default art_raw/building/farmhouse_s50.png; needs Pillow)
"""
import json
import os
import sys
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pack_structures  # noqa: E402  (its cream-background clearing)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HOUSE = os.path.join(ROOT, "art_raw", "guides", "house")
OUT = os.path.join(ROOT, "assets", "sprites", "painted", "farmhouse.png")


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    src = args[0] if args else os.path.join(ROOT, "art_raw", "building", "farmhouse_s50.png")
    with open(os.path.join(HOUSE, "farmhouse_guide.json")) as f:
        g = json.load(f)
    baked = Image.open(os.path.join(HOUSE, "farmhouse_baked.png")).convert("RGBA")
    painting = Image.open(src).convert("RGB")
    # The painter shrinks and centres the shape a little (as with the shed,
    # tools/pack_structures.py), so find the painted house's own outline:
    # clear the cream background from the corners, and take what's left.
    cleared = pack_structures.clear_background(painting)
    box = cleared.getchannel("A").point(lambda a: 255 if a > 128 else 0).getbbox()
    cut = painting.crop(box)
    own = "--own-outline" in sys.argv     # keep the painting's own outline, not the model's
    if own:
        cut_alpha = cleared.getchannel("A").crop(box)
    l, t, r, b = g["house_box"]
    cut = cut.resize((r - l, b - t), Image.Resampling.LANCZOS)
    out = Image.new("RGBA", baked.size, (0, 0, 0, 0))
    out.paste(cut, (l, t))
    # the baked house's own outline, softened by half a pixel (or, with
    # --own-outline, the painting's: for a freer repaint whose details have
    # wandered a little from the model)
    if own:
        mask = Image.new("L", baked.size, 0)
        mask.paste(cut_alpha.resize((r - l, b - t), Image.Resampling.LANCZOS), (l, t))
    else:
        mask = baked.getchannel("A").filter(ImageFilter.GaussianBlur(0.6))
    out.putalpha(mask)
    # colour the clear pixels like their neighbours (no dark rims when smoothed)
    rgb = out.convert("RGB").filter(ImageFilter.MaxFilter(3))
    final = Image.composite(out, Image.merge("RGBA", (*rgb.split(), Image.new("L", out.size, 0))),
                            mask.point(lambda a: 255 if a > 0 else 0))
    final.putalpha(mask)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    final.save(OUT)
    # The porch roof on its own (drawn over Thea when she's up on the porch):
    # the painting where the model's porch roof is, cut by the roof picture
    # the game baked (art_raw/guides/house/porch_roof_baked.png, same box).
    # Only the roof (Hans, 2026-12-14): the painting's railing doesn't sit
    # where the model's does, so cutting by the railing hid her legs behind
    # bits of wall and floor.
    rail_file = os.path.join(HOUSE, "porch_roof_baked.png")
    if os.path.exists(rail_file):
        rail_mask = Image.open(rail_file).convert("RGBA").getchannel("A").filter(ImageFilter.GaussianBlur(0.6))
        rail = final.copy()
        from PIL import ImageChops
        rail.putalpha(ImageChops.darker(final.getchannel("A"), rail_mask))
        rail.save(OUT.replace(".png", "_rail.png"))
        print("wrote", os.path.relpath(OUT.replace(".png", "_rail.png"), ROOT))
    print("wrote", os.path.relpath(OUT, ROOT), final.size, "from", os.path.relpath(src, ROOT))


if __name__ == "__main__":
    main()
