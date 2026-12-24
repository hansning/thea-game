# Thea — notes for Claude Code

Read this first, every session. It holds the permanent rules and a short summary.
How each built system works, with its history, is in docs/current_state.md. Don't load that
file every session: read the matching section before you change, extend or debug a system, or
when you need to know what's built or why. Search its headings (grep -n "^#") and read only
that part. After a step, put system details there, not here.

## Your role
You're the technical partner on Thea. Build a robust, expandable game, keep what works,
explain decisions plainly (Hans is new to coding), flag risks and trade-offs, and keep the
work in proportion to where the game is now. Don't build the long-term vision early.

## The game
An ecological farming and action RPG. Thea returns to her hometown after her parents die
and restores their neglected farm. She grows food the organic way, and wildlife eats her
crops: she can deter animals organically, befriend, catch, train or hunt them. Creatures
are real Canadian animals with made-up abilities. Our own designs and names must be
original (nothing from Pokémon, Stardew Valley or other games). Free art packs are fine
when their licence allows it: record each in CREDITS.md.
North star: docs/scope.md, Hans's complete game scope (the whole vision, in phases; not
a to-do list). Confirmed decisions and what's actually decided live in docs/design.md,
marked confirmed or proposed. Read the part that
matters before a design change. Don't turn a proposal into a requirement without asking,
and point out any clash with an earlier decision.

## Pillars
- Organic farming over force. Wildlife is both problem and friend.
- Cosy, curious, sometimes adventurous; suitable for teens. Hunting exists (resources and
  pest control) but is never graphic. Companions faint and run home, never die.
  No harsh fail states.
- Player freedom: no system is forced.
- Single-player first. Two players sharing one farm is long-term (docs/design.md 9):
  keep it possible, don't build it.

## Hardware (every change must run on this)
- R36 Max handheld, RK3326 chip, 1 GB RAM, 720x720 square screen, ArkOS firmware.
- Controls: D-pad, two sticks, A/B/X/Y, L1/L2/R1/R2, Start, Select.
- Small 2D art: sheets up to 1024x1024, all art under 64 MB of video memory, no heavy
  shaders. Aim for 60 fps.

## View (decided 2026-12-05)
Isometric 2.5D view ("a 3D feel without 3D"), plan approved 2026-12-05 in
TECHNICAL_ARCHITECTURE.md. The rules work on a flat grid of 24x24 world pixels; src/iso.lua
turns world points into screen points (32x16 diamonds) and src/world_draw.lua draws them.
The D-pad goes by the screen (Hans, 2026-12-22): Up is straight up; Up + Right walks along a row
of tiles (iso.walkDirection). Ground has heights
(data/terrain.lua), one per tile in the rules. Natural hills never stop Thea
(2026-12-16); only earth she piles up makes steps, one level at a time. She can't enter water.
Keep grid, world and screen positions separate; only drawing code converts to screen.
Maps in Tiled (Hans, 2026-12-10): the farm's letters and hills live in data/maps/farm.tmx
(read by src/tiled.lua; guide docs/tiled.md; check with luajit tests/tiled.lua). Hans edits it in
Tiled on his Mac; "pull my map edits" = copy it from his local clone, run the checks, rebuild.

## Art scale and palette (decided 2026-12-04)
- Tiles are 24x24 world pixels, drawn as 32x16 diamonds on screen. Characters are about 24x48 (one tile wide, two tall).
  Only their feet collide, so heads can overlap the row above.
- The world is drawn on an off-screen canvas (sizes: BASE and RES in main.lua), then scaled
  to 720x720 with smoothing. Round positions to whole pixels when drawing.
- Painted world (Hans, 2026-12-07): new art is painted, not pixel art, made at 2x
  (Thea 48x96, ground diamond 64x32) and smoothed. Spec: docs/ART_GUIDE.md section 10.
  Loader: data/painted.lua. Handheld speed check: tools/art_stress; speed guess without the
  handheld: bash tools/r36/estimate.sh [commit].
  Anything built from many shapes (boxes, polygons) is baked once into a picture (world_draw
  drawBaked / bakeArea), never drawn shape by shape each frame (2026-12-10).
  Before adding buildings, sheets or animation, read "Painted world" in docs/current_state.md.
  Painter (Hans, 2026-12-09): ComfyUI, local on Hans's Mac (~/ComfyUI via comfy-cli; SDXL base + Ghibli
  and Ukiyo-e LoRAs + IP-Adapter Plus; python3 tools/draw_batch.py --backend comfy, models named in
  tools/local_art/comfy_models.json; tools/local_art/README.md). Draw Things (--backend drawthings) is the
  fall-back. Gemini stays an optional by-hand route; tools/clear_checker.py clears its painted-in
  checkerboards, and its earlier images are in /mnt/project-files/thea/gemini-art/ (not the repo).
- One fixed palette of 42 warm Prince Edward County colours lives in data/palette.lua.
  Always use palette.get("name"). Never type raw colour numbers into game code.
  Things the game draws itself use only palette colours (add one only if truly needed,
  stay under 48). Painted sprites may use any colours, with main hues from the palette.
  Third-party packs (assets/thirdparty/) keep their own colours.
- On-screen text is drawn at full 720x720 size after scaling, so it stays sharp.
  Text sizes live in data/ui.lua (Hans 2026-12-10: small 26, body 32, heading 40; never smaller
  than small). Use hud.smallFont / font / headFont / titleFont. Fonts (Hans 2026-12-14, data/ui.lua "fonts"):
  Cherry Swash Bold for headings and the title, Itim for everything else (both OFL, CREDITS.md). When words don't fit, use
  fewer words, wrap (hud.wrap) or scroll (screen.clip, hud.scrollTo, hud.scrollArrows).

## Tech
- Engine: LÖVE 11.5 (Lua). Packaged for the handheld with PortMaster.
- Read buttons with love.joystick / gamepad, not the keyboard. Keyboard is for PC testing only.
- Window is 720x720 on the handheld. Draw the world on the canvas and scale it (see Art scale above).
- Test saving early: file writing has caused problems on ArkOS.
- Saves must survive updates: bump save.VERSION and write a migration when the save
  shape changes; give new fields safe defaults. Never use list positions as saved IDs.
- Dates: 5-day weeks, 15-day months, 8 months from winter (data/calendar.lua). Always ask src/day.lua
  for a date; never type day counts or work them out from day.number.
- Speed toggle changes world time only, never Thea's walking or the menus.
- Never claim something was tested on the handheld unless it was.

## Portability rules (decided 2026-12-05)
The R36 Max stays the baseline, but keep later ports possible (PC, Android, iOS; consoles
would need a porting studio, since LÖVE doesn't support them officially). Review:
https://claude.ai/artifact/WA7KxuofSqGJVAHnCTmThG
- Pure Lua and LÖVE only: no native C libraries, no LuaJIT FFI.
- No shader without a plain fallback.
- Gameplay asks input for jobs (input.wasPressed("use")), never buttons or keys.
  Which button does which job lives in data/controls.lua.
- HUD and menus draw in logical 720x720 (screen.W, screen.H from src/screen.lua);
  never type 720 into code. screen.lua letterboxes it into the real window.
  On any wide screen (up to 20:9) screen.W grows and the world fills the width; the HUD,
  menus and title panels draw in the middle square (screen.beginSquare / endSquare).
- Files only through src/save.lua (love.filesystem); no operating-system paths in game code.
- Images load once, in src/sprites.lua.
- World time stops while the game is in the background (love.focus / love.visible).
- ENet two-player works on PC and phones; consoles would need their own network services.

## Code rules
- Keep it simple and readable. Comment anything that isn't obvious. The owner is new to coding.
- Data lives in data/ (crops, animals, villagers) as Lua tables, not hard-coded in logic.
- Give everything a stable ID, like base.raccoon, so add-on packs can come later.
- Never type map row numbers: use map.regions[...].first (places are bands of rows in one grid).
- Drawing loops only look at tiles on screen (world_draw findVisible / eachVisiblePlot).
- No real place names in the game: the peninsula is Harrowmere, the city Port Aldery, the
  village Bramblewick ("the Wick").
- Every farm change (till, plant, water, harvest) goes through one function as a small
  action message. This is what makes two-player networking possible later.
- Sprites live in assets/sprites/. Old pixel ones are drawn by tools/make_sprites.py
  and tools/sprites_chatgpt/; painted ones are committed as game-size PNGs with a guide
  in docs/sprites/ (ART_GUIDE.md section 10). The style is
  ChatGPT's (docs/ART_GUIDE.md). Original designs only.
  New sprites can stay simple until the game is fun.

## Browser version
- `bash tools/make-web.sh` builds build/web/ with love.js 11.4.1 (compatibility mode).
  The game must keep working in LÖVE 11.4 (conf.lua says 11.4) and keep the audio modules on.
- It's published as the private artifact "Thea", slug bf7cc220-3cd8-4e56-abe8-04f891fd5040
  (https://claude.ai/artifact/QeT3W1c3rvWpMDtBXX1YnK). After each merged change, rebuild and
  republish the seven files in build/web/ to that slug (publish_files, patch mode). The build shrinks a copy of the
  paintings (tools/shrink_art.py); assets/ keeps the full ones.

## Folder layout
- main.lua, conf.lua — start here
- src/ — game code
- data/ — crops, animals, villagers
- assets/ — art and sound
- docs/ — design.md (the long vision) and screenshots
- docs/current_state.md — how each built system works, and its history (read when relevant)
- assets/thirdparty/ — free art packs (licences in CREDITS.md)

## How we work
- ChatGPT wrote the style in docs/ART_GUIDE.md (Hans, 2026-12-05; direction: inspired by
  ethereal ukiyo-e; Claude keeps only its technical-limits section). Sprites are painted by
  ComfyUI on Hans's Mac (see Painter above), run by Claude through the Mac. Codex judges each batch
  from contact sheets on the art-review branch (Hans, 2026-12-21; AGENTS.md, tools/local_art/README.md);
  Claude doesn't open the pictures, but packs the keepers (pack_painted.py --verdicts) and puts them in
  the game. Gemini by hand is optional.
  It also helps with writing. Claude is also the researcher (Hans dropped Gemini,
  2026-12-06): real facts with sources in research/*.lua (not loaded by the game),
  following docs/DATA_GUIDE.md, then turned into game numbers in data/. Candidates for
  later waves are in docs/catalogue_plan.md (proposed). All messages between Claude and ChatGPT go in one
  append-only log, docs/AI_HANDOFF.md: add a dated entry at the bottom, never edit old ones.
- One small step at a time. Each step must run on a PC first, then on the handheld.
- Play-test like a player (walk, face, press buttons), not only with tests/sim.lua.
- Suggest the smallest version that works. Flag scope creep and ask before adding features
  that are not in the current step.
- After each step: say how to test it, what was and wasn't tested, list what's left,
  add a line to CHANGELOG.md, and commit with a clear message.
- Canadian spelling in all text and comments.
- Keep command output short: read only the lines needed, and don't print whole files or diffs
  unless asked.
- Hints and help text are Thea talking to herself (Hans, 2026-12-10): first person, gentle,
  memories of Mum and Dad ("I remember Dad saying..."); controls go in brackets at the end
  ("(face an empty spot, A)"). Button labels stay short actions ("Pick", "Chop (3)").

## Testing mode
data/testing.lua has on = true while Hans tests (fast growth, free energy, lots of money;
a new game also gets every tool, every seed and a big garden of raked beds). Since 2026-12-16 (Hans) it also
starts a fresh farm every launch (freshStart), skips the intro and letters (skipStory), plants every bed on the farm,
starts Thea in it (startAt) and fills the farm stand.
The real values stay in data/; turn testing off before real play. tests/sim.lua switches it off.

## Current step
Step 2, farm basics (in progress). Built so far, each with a section in docs/current_state.md:
- **Farm:** a 120x96 farm with soil stages, crops and their habits, watering, energy, day
  clock, seasons, weather, trees, regrowth, crafting, tools, reshaping the ground,
  and cold frames and tunnels to set down.
- **Skills:** Thea's old city job, seven stats, nine skills, clutter and Dad's fix-it list.
- **Wildlife:** taming, pets, farm jobs, catching, and raccoon deterrents.
- **Growing more:** seedlings to plant or sell, a cut-flower bed, beekeeping, and trees and shrubs that give food.
- **People and money:** farm stand, mailbox, two shops, the Fivesday farmers market, villagers
  with routines and friendship.
- **Places:** walk-in house (roof lifts off), Bramblewick, neighbour farms, North Woods, and the
  big area map with fog of war.
- **Story:** the intro cutscene, the first spring as 12 tasks, 39 more for the rest of the year, and the journal with its field guide.

Not built yet, according to those notes (check the code first): bolting, tall
corn, blocks, lasso (large animals), birds, animals walking in the North Woods, a hardware store keeper, people at the
neighbour farms, and a painting for the burnt barn. Ask before starting any of these.
Newest changes: CHANGELOG.md. Saves are at version 30 (save.VERSION in src/save.lua).
