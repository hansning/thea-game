# Painted farm set (Gemini, 2026-12-08)

Game-size sheets in assets/sprites/painted/, made from the raw paintings in art_raw/
with tools/pack_painted.py. Poses and speeds are in data/painted.lua.

| Sheet | Frame | Rows / frames | Made with |
|---|---|---|---|
| ground.png | 64x32 diamonds on the old tile grid | grass, mowed, meadow, dirt, worked soil, paving | tools/make_painted_ground.py (art_raw/ground/) |
| trees_summer.png | 168x252 | maple, oak, birch, cedar; still, wind | pack_painted.py --frames 2 --size 168x252 --same-scale |
| trees_autumn.png | 168x252 | maple, oak, birch; still, wind | pack_painted.py --frames 2 --size 168x252 --same-scale |
| trees_winter.png | 168x252 | bare, snowy conifer | pack_painted.py --frames 2 --size 168x252 |
| thea_walk.png | 64x96 | bottom-left, top-left, bottom-right, top-right; stand, step | clear_checker.py, then pack --same-scale |
| thea_water.png | 80x96 | same rows; can up, pouring | clear_checker.py, then pack --same-scale |
| cottontail.png | 48x48 | toward us, away; leap, crouch, sit | pack --frames 3 --solid 2 |
| raccoon.png | 64x48 | sitting up, on all fours | pack --solid 2 |
| wildflowers.png | 48x48 | daisy, black-eyed Susan, aster | pack --frames 3 |
| tufts.png | 48x48 | three tufts, each upright then bent | pack --frames 6 |
| scenery.png | 48x48 | rock, boulder, log, cattails, reeds, milkweed | pack --frames 6 |
| well.png | 64x96 | one picture | pack --frames 1 |

Thea's four batch 1 paintings had a painted-in checkerboard instead of a clear background;
tools/clear_checker.py removes it by flood fill from the edges. Each Thea painting was
cropped and scaled to the same height before packing, so she stays one size.
