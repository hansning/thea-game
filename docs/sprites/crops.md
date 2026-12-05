# Market crop sprite sheets

## Files and purpose

- `assets/sprites/crops.png` — main 24×24 crop sheet.
- `assets/sprites/crops_tall.png` — four 24×48 sweet-corn growth frames.
- `assets/sprites/crops_vine.png` — one 24×24 squash runner tile for neighbouring spread tiles.
- Generator: `tools/sprites_chatgpt/crops.py`.

The generator creates the PNGs from the fixed palette in `data/palette.lua`; the PNGs are generated outputs, not hand-edited source art.

## Main sheet layout

The main sheet is **120×312 pixels**: five columns by thirteen rows, with no padding or margins. Each frame is 24×24, transparent outside the plant.

Rows, top to bottom, match `CROP_ORDER` in `data/crops.lua`:

1. carrot
2. bok choy
3. cauliflower
4. gai lan
5. tomato
6. green bean
7. snow pea
8. pepper
9. onion
10. green onion
11. cilantro
12. corn
13. squash

Columns, left to right:

1. Growth stage 1
2. Growth stage 2
3. Growth stage 3 (or the last stage for three-stage crops)
4. Growth stage 4 (or the last stage for three-stage crops)
5. Flowering / bolting state for bok choy, cauliflower, gai lan and cilantro; transparent for crops that do not bolt

The last normal growth stage is the harvest-ready picture. The three-stage crops repeat their ready picture in column 4 so every row has a consistent four-stage grid. The main corn row is a compact 24×24 crop-grid representation; use the tall corn sheet for its full two-tile-high appearance.

## Tall corn

`crops_tall.png` is 96×48: four 24×48 frames arranged left to right, from young plant to mature plant. The stalk grows upward from the ground-contact line at y=46. Its leaves spread around the central stalk; the final frame has tassel and ear.

## Squash runner tile

`crops_vine.png` is a single 24×24 frame with leaves and a runner, without fruit. It is intended for the extra tiles occupied by a spreading squash vine. The ready-to-pick plant in the main sheet shows the squash fruit.

## Art conventions

- Pixel-by-pixel drawing; Pillow is the only non-standard dependency.
- Colours are read from `data/palette.lua`; no colours are hard-coded as RGB values.
- All visible pixels are fully opaque; all other pixels are fully transparent.
- Warm dark outline, restrained two-tone shading, light from the top left.
- Main crop bases sit at the bottom centre, with ground contact at y=22.
- Tall corn uses a 24×48 frame and ground contact at y=46.
- Tomato and snow pea grow against a simple stake/trellis.
- No cast shadows are baked in; the game renderer owns ground shadows.

## Regeneration and checking

From the repository root:

```sh
python3 tools/sprites_chatgpt/crops.py
python3 tools/check_sprite.py assets/sprites/crops.png 24 24
python3 tools/check_sprite.py assets/sprites/crops_tall.png 24 48
python3 tools/check_sprite.py assets/sprites/crops_vine.png 24 24
```

The script mirrors the current stage counts in `data/crops.lua`. If crop stage counts or row order change, update `STAGES` / `CROP_ORDER` here to match. Claude should confirm how the game loader will address the fifth flowering column and the two extra files before wiring them into gameplay.

## Known integration notes

- The fifth column is reserved for bolting and is not a normal growth stage. Existing crop code may currently assume four columns; integration must opt into column 5 only for the four bolting crops.
- Tall corn and squash spread tiles need game-side drawing/data support; this PR only supplies the art generator and guide.
- This delivery does not change crop growth rules, crop data, or rendering code.
