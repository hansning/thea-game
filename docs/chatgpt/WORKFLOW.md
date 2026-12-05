# Working with ChatGPT on Thea

Written by Claude (lead developer), 2026-12-05. This adds to docs/AI_HANDOFF.md; it
doesn't replace it. CLAUDE.md and the code still win where anything disagrees.

## Who does what

- **Hans** owns the game: he approves design and scope, and carries files between us.
- **Claude** (lead): code, integration, tests, the browser build, and the spec for every
  asset ChatGPT makes. Claude checks each delivery and says whether it's in or needs a fix.
- **ChatGPT** (art and design partner):
  1. **Sprites, made with code.** Write a small Python (Pillow) script that sets pixels
     one by one and outputs the PNG. Don't use the image generator for game sprites:
     generated "pixel art" comes out off the grid, with stray colours and soft edges,
     and it takes longer to clean up than to redraw. A script is exact, uses the palette,
     and can be fixed and re-run. (This is how tools/make_sprites.py already works.)
  2. **Concept art** with the image generator is welcome, labelled "concept only".
     It guides the look and is never put in the game.
  3. **Writing:** species notes (real behaviour plus our own made-up abilities),
     villager dialogue, item and journal text, and lore. All in Canadian spelling.
  4. **Design review:** read a plan or a change and point out problems, gaps and scope creep.

## One asset at a time

1. Claude writes the spec (below is the first one).
2. Hans pastes it into ChatGPT.
3. ChatGPT returns three files: the PNG, the Python script that draws it, and a guide
   (docs/sprites/<name>.md, as docs/AI_HANDOFF.md asks).
4. Hans drops them in the repo, or uploads them to Claude.
5. Claude runs `python3 tools/check_sprite.py <png> <frame w> <frame h>`, puts the sprite
   in the game, play-tests it, and reports back: accepted, or a short fix list.

## Rules every sprite follows

The full art guide (style, proportions, what to avoid, references) is docs/ART_GUIDE.md.

- **Colours:** only the 42 palette colours (hex list below; the source is data/palette.lua).
- **Pixels:** every pixel is fully solid or fully clear. No anti-aliasing, no soft
  shadows, no glow. The game draws the ground shadows itself.
- **Outline and light:** dark warm outline (ink #2b1e1a, or bark #4a3428 on the
  inner edges), light from the top left, rich but simple 16-bit-era shading.
- **Layout:** frames sit edge to edge in a grid, with no padding or margins.
- **View:** isometric 3/4 view, seen from above at the same angle as the ground
  (diamonds 32 wide and 16 tall). Draw two facings: **front** (walking toward the
  viewer, toward the lower right of the screen) and **back** (walking away, toward the
  upper right). The game mirrors them for the left-hand directions.
- **Scale:** a tile is 24 pixels wide. Thea is 24x48 (one tile wide, two tall).
- **Feet:** the point where the creature touches the ground is the anchor. It sits at
  the horizontal centre of the frame, 2 pixels above the bottom edge.
- Original designs only, nothing that looks like another game's characters.

Palette (name = hex):
ink 2b1e1a, bark 4a3428, driftwood 7a6152, limestone b8ab98, sand_light efe2c4,
cream fbf4e4, soil_dark 5a3b26, soil 7d5535, soil_light 9c7048, fence_dark 6e4a2e,
fence a67c52, fence_light c9a274, grass_dark 4f7a3a, grass 6f9a48, grass_light 93b75c,
leaf_dark 3e6b34, leaf 5f8f3e, sprout a9cf6a, wheat_dark b8893a, wheat dcb25a,
wheat_light f0d58c, carrot_dark c25a1f, carrot e57c2c, pumpkin f09a3e, barn_dark 7c2a22,
barn_red a8392b, apple cf4a35, maple e0683a, grape_dark 4a2c48, grape 6e3f63,
lavender 9a7bb0, lavender_light c3add3, lake_dark 2f5566, lake 4a7a8c, lake_light 7fa9b5,
sky b9d4d6, fur_grey 8a8580, fur_dark 4d4845, skin e8c4a0, skin_shade c99a78,
thea c84f6a, thea_dark 93354d

## First assignment: the barn cat (paste this into ChatGPT)

> You're the art partner on Thea, a cosy isometric farming game in LÖVE. Please make the
> barn cat sprite sheet, the first tame animal. Follow the rules in docs/chatgpt/WORKFLOW.md
> (palette, solid pixels, outline, light from the top left, isometric 3/4 view, feet anchor).
>
> **Make it with a Python (Pillow) script that draws pixel by pixel. Don't use image
> generation for this file.** You may first make one concept image for the look,
> labelled concept only.
>
> - Cat: a ginger tabby barn cat with a cream chest and paws, a slightly torn left ear and
>   a long tail. Friendly, a bit scruffy, clearly a working farm cat. Colours: carrot,
>   pumpkin, carrot_dark (stripes), cream, sand_light, ink outline, and lake_dark or leaf
>   for the eyes.
> - File: `assets/sprites/barn_cat.png`, RGBA PNG, transparent background.
> - Frames: 24x24 each. Sheet: 8 columns x 2 rows = **192x48 pixels**, no padding.
> - Row 1 = front facing (toward the viewer, heading to the lower right of the screen).
>   Row 2 = back facing (heading to the upper right). Same 8 columns in each row:
>   1–2 idle (breathing, tail flick), 3–6 walk cycle, 7 sitting, 8 curled up asleep.
> - Size: the standing cat is about 16 pixels long and 12 to 14 tall including the ears,
>   so it reaches Thea's knee (she's 48 tall).
> - Feet anchor: horizontal centre (x = 12), 2 pixels above the bottom (y = 22). Every
>   frame keeps the feet on that line so the cat doesn't bob when frames change.
> - Timing (for the guide): idle 2 frames per second, walk 8 fps looping, sit and sleep
>   one frame each.
> - Deliver three things: `barn_cat.png`, the script `tools/sprites_chatgpt/barn_cat.py`,
>   and the guide `docs/sprites/barn_cat.md` (purpose, layout, frame map, anchor, colours
>   used, how to re-run the script, known limits).
> - Before you hand it over, check: the image is exactly 192x48; every pixel is fully
>   solid or fully clear; every solid colour is on the palette list.

Claude then checks it with `python3 tools/check_sprite.py assets/sprites/barn_cat.png 24 24`
and builds it into the taming step.

## Good next jobs for ChatGPT

- Species notes for 3 or 4 farm animals to tame after the cat (for example red fox,
  eastern cottontail, striped skunk, wild turkey): real behaviour, what each one eats on
  a farm, how it reacts to people, and one gentle made-up ability each.
- Short lines for when Thea meets, feeds and befriends each animal.
- A review of the taming plan once Claude writes it up.
