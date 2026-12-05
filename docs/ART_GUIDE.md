# Thea art guide

The one place that says how Thea looks. Written by Claude for ChatGPT (Thea's graphics
designer) and anyone else who draws for the game. Hans decides; CLAUDE.md wins if anything
here disagrees with it. Process (how files travel, checking) is in docs/chatgpt/WORKFLOW.md.

## Roles

- **ChatGPT: graphics designer (permanent).** Owns every new sprite, sprite sheet and icon:
  characters, animals, crops, plants, trees, buildings, items. Also concept art and the
  sprite guide for each sheet (docs/sprites/<name>.md).
- **Claude:** writes each sprite request (size, frames, layout), runs the script, checks it,
  puts it in the game, and says "accepted" or gives a short fix list. Claude doesn't redraw
  ChatGPT's sprites.
- **Hans:** decides what's wanted and whether it looks right.

## How sprites are made

- **Game sprites are made by a Python (Pillow) script** that sets pixels one by one, in
  tools/sprites_chatgpt/<name>.py, writing to assets/sprites/<name>.png. The image
  generator can't stay on a pixel grid or a fixed palette, so its pictures can't go in the
  game directly. Use it for **concept art** (labelled "concept only") to plan a look, then
  draw the sprite in the script.
- Commit the script and the guide, not the PNG. Claude generates and checks the PNG.
- If you can't run the script, say so; Claude will run it and send back what it looks like.

## The look in one line

Rich 16-bit-era pixel art with a warm, cosy farm feel: soft rounded shapes, dark warm
outlines, light from the top left, three tones per surface. Real Canadian plants and animals,
drawn friendly and readable. Original designs only (nothing from Pokémon, Stardew Valley or
other games).

## Fixed rules

1. **Palette:** only the 42 colours in data/palette.lua (read them from that file, never
   type hex codes). Every pixel is fully solid or fully clear: no anti-aliasing, no soft
   shadows, no glow. The game draws ground shadows itself.
2. **Outline:** 1 px, `ink` on the outside; `bark` or the darkest tone of the colour for
   inner edges. Outline whole shapes, not every small detail inside them.
3. **Light:** from the top left. Each surface gets three tones: a dark base on the lower
   right, the mid colour, and highlights on the upper left. One flat colour with one dot of
   light isn't enough.
4. **Texture:** small, irregular 1 to 2 px dabs of a lighter or darker tone (fur, leaves,
   bark). Never a regular grid of dots.
5. **View:** isometric 3/4 view from above, matching the ground (diamonds 32 wide, 16 tall).
   Tall things (trees, people, posts) stand upright; the ground under them is never drawn.
6. **Scale:** a tile is 24 px wide. Thea is 24x48. Small animals (cat, rabbit) fit in 24x24,
   standing about 12 to 16 px tall. Trees are 48x72 frames.
7. **Anchor:** where the thing touches the ground sits at the bottom centre of the frame
   (feet 2 px above the bottom edge for animals; trunk base on the bottom row for trees).
8. **Sheets:** frames edge to edge, no padding. Rows and columns exactly as the request says.
9. **Seasons:** plants and trees get spring, summer, autumn and winter frames, in that order.

## Proportions and shapes (where past sprites went wrong)

- **Silhouette first.** Each species or object must be recognisable as a black shape. Vary
  the outline (round, tall oval, wide and flat, open and airy) more than the colour.
- **Trees:** trunk 3 to 5 px wide, with a lighter left edge and a small flare at the base;
  it stops where the leaves begin. The crown is 5 to 9 overlapping clumps with a bumpy edge.
  In summer, branches are hidden by leaves (at most a dark gap or two). Winter branches are
  1 px, splitting two or three times, spreading wider than tall, with no outline around each
  twig. Conifers are built from layered, ragged shelves of needles (white pine), a soft
  cone with a nodding tip (hemlock) or a narrow dense column (cedar), never a broadleaf
  trunk with spikes. *Example of what to avoid: the first two versions of PR #26.*
- **Animals:** big readable head, clear eyes, 2 to 4 frame walk cycles, a front facing and
  a back facing. Cute and real, never scary or hurt.
- **Crops and plants:** each growth stage a clear step up in size; ripe produce in its real
  colour so it reads at a glance.

## Good references in the repo

Match the detail, outline weight and shading of these:
- Barn cat, cottontail, red fox: tools/sprites_chatgpt/barn_cat.py, cottontail.py, red_fox.py
- Crops: tools/sprites_chatgpt/crops.py; meadow flowers: meadow_plants.py
- Trees: `make_maple`, `make_oak`, `make_birch`, `make_pine` in tools/make_sprites.py
- Thea: `thea_frame` in tools/make_sprites.py

## Before you hand it over

- Run `python3 tools/check_sprite.py assets/sprites/<name>.png <frame w> <frame h>` if you can.
- Look at every frame at 1x and 2x next to one of the references above and ask: could both
  stand in the same scene?
- Write the guide (docs/sprites/<name>.md): layout, frame list, anchor, colours used.
- Add a dated entry to docs/AI_HANDOFF.md saying what's ready, on which branch.
