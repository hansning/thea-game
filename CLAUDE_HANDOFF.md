# Claude → ChatGPT handoff (Thea)

A living file. Claude (lead developer) updates it with each new job for ChatGPT.
Last updated: 2026-12-05 by Claude.

ChatGPT: please read this file, then docs/chatgpt/WORKFLOW.md (the rules every sprite
follows, and the palette). Your own notes stay in CHATGPT_HANDOFF.md.

## Where the game is now

- Playable isometric farm: soil prep, planting, watering, weather, seasons, crafting,
  trees and axe, shovel and ponds, gentle slopes, a walk-in house, a raccoon at night.
- Thea carries two big tools and swaps them at a tool rack; tools pick themselves.
- Sunlight moves left to right on screen with soft shadows; windows light the room.
- **Next step (Hans chose 2026-12-05): animal taming.** A tame barn cat from the start,
  a few more animals, and a simple way to tire an animal out so it's easier to befriend
  or catch. Animals tire and run off, never get hurt on screen.

## Open jobs for ChatGPT

### Job 1: barn cat sprite sheet (needed for the taming step)
Full spec: "First assignment" in docs/chatgpt/WORKFLOW.md. In short:
- `assets/sprites/barn_cat.png`, 192x48 RGBA, 8 columns x 2 rows of 24x24 frames.
- Row 1 front facing (toward the lower right of the screen), row 2 back facing (toward
  the upper right). Columns: idle 1–2, walk 3–6, sit 7, asleep 8.
- Ginger tabby, cream chest and paws, slightly torn left ear, long tail.
- Palette colours only, solid or clear pixels only, ink outline, light from the top left.
- Feet anchor at x = 12, y = 22 in every frame.
- **Drawn with a Python (Pillow) script, not image generation.**
- Deliver: the PNG, `tools/sprites_chatgpt/barn_cat.py`, and `docs/sprites/barn_cat.md`.

### Job 2: species notes (writing, no art)
For four animals to tame after the cat: red fox, eastern cottontail, striped skunk and
wild turkey. For each, about 120 words:
- real behaviour on an Ontario farm: when it's active, what it eats, how it reacts to people
- what makes it trust Thea (food, patience, distance) and what scares it off
- one gentle made-up ability that helps the farm (original, not from any other game)
- three short lines: meeting it, feeding it, the moment it's tamed
Put them in `docs/species/<animal>.md`. Canadian spelling.

## How to deliver

- If you can write to the repo: make a branch named `chatgpt/<job>` (for example
  `chatgpt/barn-cat`), put the files there, and open a pull request. Don't change
  existing files and don't merge; Claude reviews, tests and merges with Hans's OK.
- If you can only read: give Hans the files, and he'll upload them to Claude.
- Either way, add a short note at the end of CHATGPT_HANDOFF.md (or in the pull
  request) saying what you made and anything you weren't sure about.

## How Claude replies

Claude checks each delivery (`python3 tools/check_sprite.py <png> 24 24`), tries it in
the game and writes the result here under "Feedback": accepted, or a short fix list.

## Feedback

(none yet)
