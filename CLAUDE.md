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

## Tech
- Engine: LÖVE 11.5 (Lua). Packaged for the handheld with PortMaster.
- Read buttons with love.joystick / gamepad, not the keyboard. Keyboard is for PC testing only.
- Window is 720x720. Draw at a small base size (e.g. 240x240) and scale up 3x.
- Test saving early: file writing has caused problems on ArkOS.

## Code rules
- Keep it simple and readable. Comment anything that isn't obvious. The owner is new to coding.
- Data lives in data/ (crops, animals, villagers) as Lua tables, not hard-coded in logic.
- Give everything a stable ID, like base.raccoon, so add-on packs can come later.
- Every farm change (till, plant, water, harvest) goes through one function as a small
  action message. This is what makes two-player networking possible later.
- Placeholder art (coloured shapes) until the game is fun.

## Folder layout
- main.lua, conf.lua — start here
- src/ — game code
- data/ — crops, animals, villagers
- assets/ — art and sound
- docs/ — vision and roadmap

## How we work
- One small step at a time. Each step must run on a PC first, then on the handheld.
- Suggest the smallest version that works. Flag scope creep and ask before adding features
  that are not in the current step.
- After each step: say how to test it, list what's left, and commit with a clear message.
- Canadian spelling in all text and comments.

## Current step
Step 1, prototype: Thea walks on one map, one crop grows, one raccoon raids it, and the
player can shoo it away.
