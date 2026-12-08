# Brief 04: phone port, first step (screen fit, safe areas, touch)

Branch: `copilot/mobile`. Read `docs/copilot/README.md` (rules) and `CLAUDE.md` first
(especially "Portability rules"). Do this one **after** the menus (01) and training (02)
pull requests are merged, and start the branch from the newest `main`.

## The one rule above all
**The R36 Max build must behave exactly as it does today.** No touch, no new drawing, no new
per-frame work when touch is off. On the handheld (and on a PC with a gamepad or keyboard)
nobody should be able to tell this change happened. `luajit tests/sim.lua` must pass, and run
`bash tools/r36/estimate.sh` before and after: the estimate must not get worse.

## Background (already decided)
- `src/screen.lua` already fits the logical 720x720 picture into any window with dark bars
  ("letterboxing"). The game stays square. We **use the spare bars for touch controls**
  instead of squashing or stretching the game.
- Hans decided (docs/design.md 9b): on phones, **tap a spot to walk there, tap a thing to
  use it**. No on-screen D-pad over the game.
- `web/index.html` has HTML touch buttons that fake key presses. They were a stop-gap for
  browser play-testing; this step replaces them with touch handled in Lua.

## Goal (smallest version that works)

### 1. Touch mode switch (`src/touch.lua`, new)
- `touch.on` is false at start. It turns on when `love.system.getOS()` is `"Android"` or
  `"iOS"`, or the first time `love.touchpressed` fires (this covers phone browsers, where
  the OS says `"Web"`). It never turns on from a mouse.
- Everything else in this brief only runs when `touch.on` is true.

### 2. Screen fit and safe areas (`src/screen.lua`)
- On phones, call `love.window.getSafeArea()` (LÖVE 11) and fit the 720x720 picture inside the
  safe area (away from the notch, rounded corners and the home bar), not the whole window.
  Off phones, keep today's code path exactly.
- Work out the bar space: in portrait the free space is above and below the square, in
  landscape left and right. Store it as `screen.bars` (rectangles in real window pixels) for
  the touch buttons.
- Add `screen.toLogical(x, y)`: real window pixels -> logical 720x720 (nil if outside).
- `love.resize` already calls `screen.fit`; make sure turning the phone also re-fits.
- `conf.lua`: on phones LÖVE ignores the 720 width and height and goes full screen; set
  `t.window.highdpi = true` only if it doesn't change the R36 or PC window (check
  `love.graphics.getDPIScale()` stays 1 there). Keep `t.version = "11.4"`.

### 3. Touch controls (all through jobs, never keys)
Add one function to `src/input.lua`: `input.press(job)` makes `input.wasPressed(job)` true
for the next frame, as if the button were pressed. Touch only ever calls this, so all
gameplay and menus keep working unchanged.
- **Tap the game square** (outside menus): convert the tap to a world tile (the same maths
  the drawing uses: `iso.toWorld` in src/iso.lua, plus the camera offset from main.lua). Thea walks
  there in a straight line on the grid (one step at a time, like holding the D-pad: feed
  `up/down/left/right` as if held), and stops when she arrives or is blocked. No pathfinding.
- **Tap next to Thea on the thing she faces** (or tap the target the cursor shows): `use`
  (the A job). If the tapped tile is one step away, turn to face it first, then use.
- **Buttons in the bars** (big, at least 64 real pixels, drawn in palette colours with the
  existing HUD fonts, only when `touch.on`): Bag (`menu`), Journal (`journal`), Pause
  (`pause`), Tool < and > (`prevTool` / `nextTool`), B (`sweep`, the wildlife button), Speed (`speed`).
  Read the job names from data/controls.lua,
  don't guess. Put the button list in `data/touch.lua` (label, job), not in logic.
- **In menus**: tap a row to choose it, tap again to confirm; the bar shows A (`confirm`),
  B (`back`), L / R (`prevPage` / `nextPage`) and the arrows (`up/down/left/right`). Smallest version:
  arrows and A/B in the bar work everywhere; tapping rows is a bonus only if it's easy for
  the menu you're in. List what's left under "Not done".
- Handle `love.touchpressed/moved/released` in main.lua and pass them to `src/touch.lua`.
  LÖVE also sends a fake mouse click for each touch: ignore `love.mousepressed` when its
  `istouch` argument is true, so a tap doesn't count twice.

### 4. Browser build for phone testing
- `web/index.html`: remove the HTML touch pad (the Lua touch controls replace it) and let
  the game canvas fill the phone screen (100vw x 100vh, no page scrolling, no pinch zoom:
  `touch-action: none` on the canvas). Desktop browsers should look the same as today.
- `bash tools/make-web.sh` must still build; say in the PR whether you tried it.

## How Hans tests it on his phone
Write these steps into the PR description and into a short `docs/phone_testing.md`:
1. **Any phone (iPhone or Android), easiest:** after the PR is merged, Claude rebuilds and
   republishes the browser version (the private "Thea" artifact). Open that link on the
   phone, tap to start, turn the phone both ways.
2. **Android, the real LÖVE app:** run `bash tools/make-love.sh` (new, tiny: zip `main.lua
   conf.lua src data assets` into `build/thea.love`, the same file list as make-web.sh).
   Install the LÖVE 11.5 app for Android from https://love2d.org, copy `thea.love` to the
   phone (Files, AirDrop to Mac then USB, or Google Drive) and open it with LÖVE.
3. **iPhone as a real app** needs Xcode and an Apple developer setup: not in this step.
   Write it under "Not done".
4. **On a Mac without a phone:** `love .` then turn on a fake touch test: add a keyboard-only
   job `touchTest` (`F2`) in data/controls.lua that sets `touch.on = true` and lets mouse
   clicks act as taps (only while that test is on), and resize the window tall and wide to
   check the bars and button placement.

## Files to touch
New `src/touch.lua`, `data/touch.lua`, `tools/make-love.sh`, `docs/phone_testing.md`.
Changes: `src/screen.lua`, `src/input.lua` (`input.press`), `src/iso.lua` (only if
`iso.toWorld` needs help), `main.lua` (touch callbacks, draw the bar buttons after `screen.finish()`
only when `touch.on`), `data/controls.lua` (`touchTest`), `conf.lua` (only if needed),
`web/index.html`, `CHANGELOG.md`.

## Limits
LÖVE 11.4. No new images (buttons are rounded rectangles plus text), no shaders, no
libraries. Images still load only in `src/sprites.lua`. Text on buttons drawn at real size
so it stays sharp. Two-player and saving are untouched.

## How to test (write results in the PR)
1. R36 unchanged: `luajit tests/sim.lua` passes; `bash tools/r36/estimate.sh` same as before;
   `love .` with keyboard or gamepad plays exactly as before (no buttons, no bars change).
2. Mac fake touch (F2): tall window shows buttons under the game, wide window beside it;
   clicking a spot walks Thea there; clicking next to her uses the tool; menus work from the
   bar buttons.
3. Browser build on a phone if you can; Android `.love` if you can. Say plainly which you
   did not try. Never claim a handheld or phone test you didn't do.

## Not in this job (scope creep)
Pathfinding around obstacles, gestures (pinch zoom, swipe), vibration, an iOS Xcode project,
an Android APK of our own, app store anything, changing the art or the camera for phones,
two-player on phones, mid-day save on suspend.
