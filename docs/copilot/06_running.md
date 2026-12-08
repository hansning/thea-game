# Brief 06: hold Y to run

Branch: `copilot/running`. Read `docs/copilot/README.md` (rules) and `CLAUDE.md` first.
Asked by Hans, 2026-12-08: "Holding Y should make you run, and use the appropriate sprites."
Running uses energy, and the world time speed moves to the secondary shoulder buttons (Hans).
Small and separate from brief 05; either can go first.

## Paste this into Copilot (agent mode)
> Read CLAUDE.md, docs/copilot/README.md and docs/copilot/06_running.md. Build brief 06
> exactly as written, on a new branch copilot/running from the latest main. Follow every rule
> in the README. When done, run luajit tests/sim.lua, play-test it with love ., add a
> CHANGELOG.md line, push the branch and open a pull request into main that says what you
> tested and what you didn't.

## What exists
- `data/controls.lua`: Y is `speed` (world time 0.5x to 3x) on the farm, and `newFarm` on
  the journal's calendar page.
- `src/input.lua`: `input.isDown(job)` and `input.wasPressed(job)`, buttons and keys only.
  The triggers (L2 / R2) are not read yet: in LÖVE they are axes (`triggerleft`,
  `triggerright`), not buttons.
- `src/player.lua`: `player.speed = 90` pixels per second, walking poses.
- `data/painted.lua`: Thea's painted sheets and poses (`base.thea_walk`, chibi walk).

## Build this
1. **Controls.** In `data/controls.lua`: `run = { pad = { "y" }, keys = { "lshift", "rshift" } }`.
   Replace the one `speed` job with two: `slower = { pad = { "triggerleft" }, keys = { "r" } }`
   and `faster = { pad = { "triggerright" }, keys = { "t" } }`. L2 steps the world time speed
   down and R2 steps it up through the same list of speeds as today (0.5x to 3x), stopping at
   each end instead of wrapping round. In
   `src/input.lua`, treat `"triggerleft"` / `"triggerright"` as buttons: down when the axis is
   above 0.5, and "pressed" on the frame it crosses 0.5. Also accept them if a controller
   reports them as plain buttons (some ArkOS mappings do), so both ways work.
   Update the button hints and the title screen's Options/help text that mention Y for speed.
2. **Running.** While `input.isDown("run")` and Thea is moving, she moves at
   `player.runSpeed` (data: 1.6 x walk, so 144). Running uses energy: `runEnergyPerSecond`
   (data/farming.lua, 1 a second to start; tune by play). If brief 05's `stats.energyCost` exists,
   pass it through that so Strength helps. When energy is too low to run, Thea just walks and
   the hint says "Too tired to run" (no fainting, no other penalty). Not indoors in the house (walls are close; walk speed there), and not while
   carrying out a tool action. Running is Thea's speed only: the world-time speed toggle never
   changes it, and running never changes world time.
3. **Shy animals notice.** A running Thea scares shy animals from further away: in
   `src/critters.lua`, multiply the flee range by `shy.runFlee` (data/animals.lua, 1.5 for
   the cottontail). Nice and simple: sneak by walking, run to shoo.
4. **Sprites.** In `data/painted.lua`, add optional run poses (`run_bottomleft`, ...) to Thea's
   sheet entries. If a sheet has no run pose, play the walk pose at double fps as the stand-in.
   No new image files in this PR; the real run frames come later from the painters (add a line
   to docs/AI_HANDOFF.md asking for a 2-frame run per direction, same sheet layout as the walk).
   The old pixel Thea (non-painted) does the same: walk frames at double speed.
5. Dust puffs, footstep sounds and run animations for animals are not part of this brief.

## Files to touch
`data/controls.lua`, `src/input.lua`, `src/player.lua`, `data/painted.lua`,
`src/critters.lua`, `data/animals.lua`, the HUD/help text that names Y, `tests/sim.lua`,
`CHANGELOG.md`, `docs/AI_HANDOFF.md`.

## tests/sim.lua: add a scenario
Hold run for 1 second: Thea moves about 144 px (walk about 90) and loses about 1 energy. With 0 energy: she walks. Change the time speed to 3x
and run again: still about 144 px. Inside the house: still 90.

## How to test (by playing)
1. Keyboard: hold Shift while walking; Thea runs and her legs move faster. R slows and T speeds up
   world time.
2. Gamepad or R36: hold Y to run; L2 slows world time, R2 speeds it up. If L2 or R2 does nothing on the R36,
   say so in the PR (its trigger mapping may differ) rather than guessing.
3. Walk slowly up to the cottontail, then run at it: it should bolt from further away.
4. `luajit tests/sim.lua` passes. Say what you tested and what you didn't.
