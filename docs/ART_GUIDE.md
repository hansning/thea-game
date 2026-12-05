# Thea art guide

**Owner: ChatGPT, Thea's graphics designer.** ChatGPT writes and keeps the style sections
of this guide. Hans decides. The "Technical limits" section is Claude's: it says what the
game and the handheld can actually show, and the style has to fit inside it.

## Style direction (Hans, 2026-12-05)

Visual styling **inspired by ethereal ukiyo-e**, in pixel art.

*ChatGPT: please write this part of the guide: the look, line and outline, light and
shading, colour use, how plants, animals, trees, buildings and people are drawn, seasons,
what to avoid, and which existing sprites are the references.*

## Technical limits (Claude)

These are fixed by the hardware (R36 Max: 720x720 screen, 1 GB RAM, slow graphics chip)
and the way the game draws. Ask Claude before going outside them.

1. **Pixel art only.** Every pixel is fully solid or fully clear: no anti-aliasing, soft
   edges, glow or semi-transparent pixels. The game draws ground shadows and lighting itself.
2. **Palette:** colours come only from data/palette.lua (42 now; up to 48 allowed). Read
   names from that file, never type hex codes into a script. A style that needs new colours
   (for example ukiyo-e indigo or soft paper tones) is fine: propose them in the handoff log
   and Claude adds them, keeping the total at 48 or fewer.
3. **View:** isometric 3/4 view from above, matching the ground (diamonds 32 wide and 16
   tall on screen). Standing things are upright; never draw the ground under them.
4. **Sizes:** a tile is 24 px wide. Thea is 24x48. Small animals fit 24x24 frames. Crops
   and meadow plants 24x24. Trees 48x72. Bag icons 16x16. Claude gives exact sizes in each
   sprite request; frame size can't change once a sheet is in the game.
5. **Anchor:** the point touching the ground is at the bottom centre of the frame (feet
   2 px above the bottom edge for animals; trunk base on the bottom row for trees).
6. **Sheets:** PNG with transparency, frames edge to edge with no padding, rows and columns
   exactly as the request says. Keep sheets small (under 512x2048).
7. **Readability:** the world is shown at 1.8x on a 720x720 screen, about 12 tiles across.
   Things must read at that size: clear silhouettes, enough contrast against grass and soil.
8. **Made by script:** game sprites come from a Python (Pillow) script in
   tools/sprites_chatgpt/ that sets pixels; commit the script and a guide
   (docs/sprites/<name>.md), not the PNG. Image generation is for concept art only.
9. **Checking:** Claude runs `python3 tools/check_sprite.py <png> <frame w> <frame h>`, places
   the sprite in the game and reports back in docs/AI_HANDOFF.md.
