# Thea — notes for Claude Code

Read this first, every session.

## The game
Thea is an original top-down 2D action game for two kids. Thea moves from the city to a
farm. She grows food the organic way, and wildlife eats her crops. The player can deter
animals organically (companion planting, fences, habitat strips, guardian animals),
befriend them, catch them, or fight them. A few villagers have small stories with 2 paths each.
Creatures are real Canadian animals with made-up abilities. Everything must be original:
no names, characters, art or moves from Pokémon, Stardew Valley or any other game.

## Pillars
- Organic farming over force.
- Wildlife is both problem and friend.
- Gentle and age-appropriate: animals faint and run home, never die. No harsh fail states.
- Two players on two handhelds, sharing one farm.

## Hardware (every change must run on this)
- R36 Max handheld, RK3326 chip, 1 GB RAM, 720x720 square screen, ArkOS firmware.
- Controls: D-pad, two sticks, A/B/X/Y, L1/L2/R1/R2, Start, Select.
- Small 2D pixel art only. Small textures, no heavy shaders. Aim for 60 fps.

## Art scale and palette (decided 2026-12-04)
- Tiles are 24x24 pixels. Characters are about 24x48 (one tile wide, two tall).
  Only their feet collide, so heads can overlap the row above.
- The world is drawn on a 400x400 canvas (about 16.7x16.7 tiles) and shown at 720x720
  (1.8x). To keep pixels even it's scaled 2x with nearest-neighbour onto an 800x800 canvas,
  then down to 720 with linear filtering (Hans asked to zoom out a little, 2026-12-04).
  Round positions to whole pixels when drawing.
- One fixed palette of 42 warm Prince Edward County colours lives in data/palette.lua.
  Always use palette.get("name"). Never type raw colour numbers into game code.
  New art must use only palette colours. Add a colour only if truly needed, and stay under 48.
- On-screen text is drawn at full 720x720 size after scaling, so it stays sharp.

## Tech
- Engine: LÖVE 11.5 (Lua). Packaged for the handheld with PortMaster.
- Read buttons with love.joystick / gamepad, not the keyboard. Keyboard is for PC testing only.
- Window is 720x720. Draw the world at 400x400 and scale up (see Art scale above).
- Test saving early: file writing has caused problems on ArkOS.

## Code rules
- Keep it simple and readable. Comment anything that isn't obvious. The owner is new to coding.
- Data lives in data/ (crops, animals, villagers) as Lua tables, not hard-coded in logic.
- Give everything a stable ID, like base.raccoon, so add-on packs can come later.
- Every farm change (till, plant, water, harvest) goes through one function as a small
  action message. This is what makes two-player networking possible later.
- Sprites live in assets/sprites/ and are drawn by tools/make_sprites.py
  (run: python3 tools/make_sprites.py). Style: rich 16-bit-era shading with a warm,
  cosy farm feel, dark warm outlines, light from the top left. Original designs only.
  New sprites can stay simple until the game is fun.

## Browser version
- `bash tools/make-web.sh` builds build/web/ with love.js 11.4.1 (compatibility mode).
  The game must keep working in LÖVE 11.4 (conf.lua says 11.4) and keep the audio modules on.
- It's published as the private artifact "Thea", slug bf7cc220-3cd8-4e56-abe8-04f891fd5040
  (https://claude.ai/artifact/QeT3W1c3rvWpMDtBXX1YnK). After each merged change, rebuild and
  republish the five files in build/web/ to that slug (publish_files, patch mode).

## Folder layout
- main.lua, conf.lua — start here
- src/ — game code
- data/ — crops, animals, villagers
- assets/ — art and sound
- docs/ — vision and roadmap

## How we work
- One small step at a time. Each step must run on a PC first, then on the handheld.
- Play-test like a player (walk, face, press buttons), not only with tests/sim.lua.
- Suggest the smallest version that works. Flag scope creep and ask before adding features
  that are not in the current step.
- After each step: say how to test it, list what's left, and commit with a clear message.
- Canadian spelling in all text and comments.

## Current step
Step 2, farm basics (in progress). Done so far: a 30x24 map with a camera, mostly fallow
grass to mow; fallow -> mowed (scythe) -> loosened (broadfork) -> raked bed (rake). Plant
into any ground; better soil grows faster and yields more (data/farming.lua). Watering can
and well; crops grow only while wet. Energy, a day clock with a speed toggle (Y: 0.5x to
3x), sleep in the bed, a walk-in house: the front door zooms into a bigger room below the farm
rows in the map (src/map.lua), with a stove for cooking (data/meals.lua) and eating from
the bag (X) for energy. Art: small upgrades along the way (lighting, shadows, frames). Seasons and a calendar (Start;
data/calendar.lua): weather, daylight and growth follow the season; winter is frozen.
Weather per day (data/weather.lua), including windy days. Trees (M sugar maple, changes
with the seasons; P white pine) drop branches: two each on windy days, one on calm days.
Crafting (X; data/recipes.lua): wood from branches,
stone from the broadfork, fibre from mowing; mulch, a bigger can, a bee hotel that the
player sets down anywhere (A) and can move later (face it, A). The door zooms and
dissolves into the room (no black fade), and Thea eases into doorways. Insects
(data/insects.lua) and the raccoon follow real daily and seasonal cycles.
Approved next, in order, one small PR each: saving, selling and buying (one or two new
crops), organic raccoon deterrents that wear off as pests get used to them (a scarecrow
can be a crafting recipe then).
