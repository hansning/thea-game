# Native Ontario tree sprites

## Asset and layout

- Generator: `tools/sprites_chatgpt/native_trees.py`
- Output: `assets/sprites/native_trees.png`
- Sheet: 192×1440 pixels, transparent RGBA.
- Frames: 48×72 pixels.
- Layout: four columns (spring, summer, autumn, winter), twenty rows (one species per row).
- Foot anchor: x=24, y=71.
- Pixel art uses only colours from `data/palette.lua`; no antialiasing, gradients or partial alpha.
- Each tree is drawn to a shared frame size, but canopy width, crown form and overall height vary by species. The shortest silhouettes are roughly 58 pixels; the tallest reach about 68 pixels.
- Broadleaf crowns are built from 5–9 overlapping ellipse clumps, with a dark lower/right tone, a mid-tone leaf mass and small upper-left highlight dabs. Irregular 2×2 glints add texture without a regular dot pattern.
- Conifers use layered foliage tiers: white pine has broad, slightly ragged shelves; hemlock has drooping branch tips; cedar is a narrow, soft column.
- Trunks have a lighter left edge, darker right edge, subtle root flare and species-specific bark marks. Branch scaffolds connect into the crown and remain visible through selected gaps.

## Species and row order

| Row | Species | Crown / identifying form | Seasonal behaviour |
|---:|---|---|---|
| 1 | Sugar maple | Broad rounded crown | Green spring/summer, orange-red autumn, bare winter |
| 2 | Red maple | Compact rounded crown | Bright spring growth, red autumn, bare winter |
| 3 | Silver maple | Open, spreading crown | Green foliage, yellow autumn, bare winter |
| 4 | Red oak | Broad, sturdy crown | Deep green, russet-red autumn, bare winter |
| 5 | White oak | Broad rounded crown | Green, muted gold autumn, bare winter |
| 6 | Bur oak | Wide, irregular spreading crown | Green, golden autumn, bare winter |
| 7 | Basswood | Rounded crown | Green, yellow autumn, bare winter |
| 8 | American beech | Dense domed crown | Green, bronze-gold autumn, bare winter |
| 9 | Paper birch | Narrow upright crown, pale bark | Green, yellow autumn, bare winter |
| 10 | Yellow birch | Upright oval crown, golden bark | Green, golden autumn, bare winter |
| 11 | Trembling aspen | Slim upright crown, pale bark | Green, yellow autumn, bare winter |
| 12 | Eastern cottonwood | Tall, open crown | Green, yellow autumn, bare winter |
| 13 | Black cherry | Oval crown, spring blossom flecks | Green, red-orange autumn, bare winter |
| 14 | Shagbark hickory | Uneven, rugged crown | Green, golden autumn, bare winter |
| 15 | Black walnut | Full rounded crown | Green, muted gold autumn, bare winter |
| 16 | White ash | Upright oval crown | Green, yellow autumn, bare winter |
| 17 | Eastern white pine | Tall layered evergreen | Evergreen in all seasons |
| 18 | Eastern hemlock | Dense, drooping evergreen | Evergreen in all seasons |
| 19 | Eastern white cedar | Narrow, tapered evergreen | Evergreen in all seasons |
| 20 | Tamarack | Layered conifer | Soft green needles, golden autumn, bare winter |

These are native Ontario species chosen to represent common southern/eastern Ontario woodland trees and a range of habitats: upland hardwoods, wet-ground trees and conifers. White ash is included as a historically common native tree, though emerald ash borer has greatly reduced it in many places.

## Seasonal art direction

- **Spring:** fresh, lighter foliage; black cherry has a small suggestion of blossom.
- **Summer:** fullest mature green canopy.
- **Autumn:** species-appropriate gold, amber, russet and red tones, using the limited game palette.
- **Winter:** deciduous trees lose their leaves and show branching structure, including fine twigs at the outer crown. White pine, hemlock and cedar keep their foliage. Tamarack is deciduous and loses its needles; a few gold needles remain in autumn.

The seasonal frames are intended as visual states, not a botanical claim that every individual tree changes colour identically each year.

## Integration notes

The current game tree renderer uses 48×72 frames and anchors each image at its bottom centre. The current `data/trees.lua` has four species and indexes frames from the first row of `sprites.trees`. This new sheet is arranged differently: row = species, column = season. Claude will need to update the loader/data mapping when integrating; this PR deliberately does not alter game code or map letters.

A future map can use these species as a weighted woodland mix. Keep collision at the trunk, not the crown, so large canopies can overlap neighbouring tiles and other standing objects depth-sort naturally.

## Regenerate and validate

From the repository root:

```sh
python3 tools/sprites_chatgpt/native_trees.py
python3 tools/check_sprite.py assets/sprites/native_trees.png 48 72
```

Inspect at native scale and at 2× nearest-neighbour. Compare the detail and outline weight against `make_maple`, `make_oak` and `make_pine` in `tools/make_sprites.py`. Check that broadleaf crowns read as overlapping leaf clumps rather than single blobs or polygons; each crown has three readable tones and irregular 2×2 texture dabs; trunks show two tones, root flare and branches entering the crown; pine has ragged horizontal tiers; hemlock tips droop; cedar stays narrow; winter deciduous silhouettes read as branching trees; evergreen silhouettes retain their needles; and every trunk meets the bottom-centre anchor.
