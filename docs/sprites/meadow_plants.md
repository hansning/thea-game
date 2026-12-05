# Seasonal native meadow plants

## Asset

- Output: `assets/sprites/meadow_plants.png`
- Generator: `tools/sprites_chatgpt/meadow_plants.py`
- Canvas: 96×144 pixels.
- Frames: 24×24, edge-to-edge, no padding or margins.
- Layout: six rows (one plant per row), four columns (spring, summer, autumn, winter).
- Background: transparent; visible pixels fully opaque.
- Anchor: plant bases meet the ground at x=12, y=22.

## Frame map

| Row | Plant | Column 1 | Column 2 | Column 3 | Column 4 |
|---:|---|---|---|---|---|
| 1 | Common milkweed | Spring leaves | Summer flower umbels | Autumn seed pods | Winter dry stalks and pods |
| 2 | Black-eyed Susan | Spring basal leaves | Summer yellow flowers | Autumn seed heads | Winter dry stems and heads |
| 3 | Wild bergamot | Spring leaves | Summer lavender flower heads | Autumn spent heads | Winter dry stems and heads |
| 4 | Canada goldenrod | Spring shoots | Summer yellow plume | Autumn golden plume | Winter dry seed clusters |
| 5 | New England aster | Spring leaves | Summer buds | Autumn purple flowers | Winter dry stems and heads |
| 6 | Little bluestem | Spring shoots | Summer green bunchgrass | Autumn copper-red blades and seed heads | Winter straw-coloured stems and seed heads |

All six species are native to Ontario. The grass is little bluestem (*Schizachyrium scoparium*), chosen as a compact, clump-forming native meadow grass.

## Art conventions

- Pixel-by-pixel Pillow generator; colours are read from `data/palette.lua`.
- Warm dark outline, simple highlights from the top left, restrained shading.
- No antialiasing, gradients, partial alpha or baked ground shadows.
- Winter frames retain dry stalks and seed heads rather than disappearing.
- Small flower clusters are simplified for readability at native 24×24 scale.

## Regeneration and validation

From the repository root:

```sh
python3 tools/sprites_chatgpt/meadow_plants.py
python3 tools/check_sprite.py assets/sprites/meadow_plants.png 24 24
```

The resulting sheet should be 96×144 (24 frames). Inspect at native scale to ensure each row is distinguishable and every plant's ground contact remains at y=22.

## Integration notes

This is a seasonal vegetation sheet, not a ground tile sheet. Draw it as a standing plant at the meadow tile's centre and depth-sort it with other standing objects. The game should choose the seasonal column from the current season and the row from the meadow plant species. The generator does not change meadow growth, wildflower distribution or gameplay.
