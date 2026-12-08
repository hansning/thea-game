# Brief 01: title screen and pause menu

Branch: `copilot/menus`. Read `docs/copilot/README.md` (rules) and `CLAUDE.md` first.

## Goal (smallest version that works)
Right now `love.load()` in `main.lua` jumps straight into the farm (it loads a save if
there is one). Add a plain title screen first, and a pause menu during play.

**Title screen** (new `state.scene = "title"`, shown when the game starts):
- The word "Thea" and a soft background (palette colours; no new art needed).
- **Continue**: only shown when `save.load()` finds a save. Does what `love.load()` does today
  when a save exists (`applySave`, wake beside the bed, welcome message).
- **New Game**: asks "Start a new farm? Your saved farm will be replaced." (Yes / No) when
  a save exists, then starts fresh the way `love.load()` does today without a save
  (see also `newFarm()` in main.lua, which the journal already uses).
- **Options**: opens the options page (below).
- Up / Down moves, `confirm` picks, `back` steps back.

**Pause menu** (during play): Start already opens the journal, so the pause menu gets its
own button. Use a new job
`pause` on the pad's **Select** button ("back") and the keyboard's **Escape**. Today
Select cycles speed tests (`fps` job, data/perf.lua); move that job to keyboard only
(`f1`, `tab`) and leave a comment. The pause menu shows: Resume, Options, Save and quit to
title. World time stops while it's open (same as other menus).

**Options page** (shared by both): Music volume and Sound volume (0 to 10, Left / Right),
and "Show button hints" (on / off) if `src/hud.lua` has hints to hide; skip that row if not.
Save options in their own small file through `src/save.lua` (for example
`save.writeOptions(t)` / `save.loadOptions()` writing `options.lua`), so they survive a new
game. Defaults: music 7, sound 7.

## Hook for the hero choice (don't build it)
A girl-or-boy choice at New Game is planned (Thea or Theo; another thread owns it). Leave a
clearly marked spot: New Game calls a function `startNewGame(choices)` where `choices` is a
table, for now always `{ hero = "thea" }`, and `gatherSave()` writes `hero = state.hero or
"thea"` (old saves default to "thea"; no version bump). Do **not** add the choice screen,
Theo art or any clothes.

## Files to touch
- `main.lua`: the title scene, calling the existing load and new-farm code; the pause job.
- New `src/title.lua` (title screen + options page: `update(state, input, ctx)` and
  `draw(state, ctx)`, same shape as `src/journal.lua` and `src/backpack.lua`).
- `src/menus.lua` or a new `src/pause.lua` for the pause menu (follow how existing menus draw).
- `data/controls.lua`: `pause`; `fps` becomes keyboard only.
- `src/save.lua`: options file helpers.
- `CHANGELOG.md`: one line.

## Limits
LÖVE 11.4. Text drawn at full 720x720 size (like the journal). No new fonts, images or
shaders. If there's no music yet, the volume rows still save their value for later.

## How to test
1. Delete your save (in LÖVE's save folder, or call `save.clear()`), run `love .`: title shows
   New Game and Options only. New Game starts the farm as before.
2. Play a minute, pause (Select / Escape), Save and quit to title: Continue now shows and
   brings the farm back.
3. New Game with a save asks first; No goes back.
4. Change the volumes, quit LÖVE, start again: values kept.
5. `luajit tests/sim.lua` still passes. Try the browser build if you can
   (`bash tools/make-web.sh`); say if you didn't.

## Not in this job (scope creep)
Hero choice screen, save slots, key remapping, a painted title picture, music itself.
