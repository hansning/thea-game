# Copilot task briefs

Short, self-contained jobs for GitHub Copilot (VS Code agent mode on Hans's Mac).
Claude wrote them on 2026-12-08 and will review the pull requests.

| Brief | What it builds |
|---|---|
| [01_menus.md](01_menus.md) | Title screen (New Game, Continue, Options) and a pause menu |
| [02_training.md](02_training.md) | Training tame animals: daily lessons make their farm jobs better |
| [03_local_art.md](03_local_art.md) | A script that asks a local image generator on the Mac for raw paintings |

Do them one at a time, in this order. Each one is a separate branch and a separate PR.

## Rules for every brief (paste these with the brief)

1. Read `CLAUDE.md` first. It wins over this brief if they disagree.
2. **Never push to `main`.** Make a branch named `copilot/<short-name>`, commit there,
   push it, and open a pull request into `main`. Hans or Claude merges it.
3. Pure Lua and LÖVE only. The game must run in **LÖVE 11.4** (the browser build) and on
   the **R36 Max** (1 GB RAM, 720x720, slow graphics chip). No new libraries, no shaders,
   no LuaJIT FFI. Load images only in `src/sprites.lua`.
4. Gameplay asks for jobs, not buttons: `input.wasPressed("confirm")`, never a key name.
   New jobs go in `data/controls.lua` with both a `pad` and a `keys` entry.
5. Menus draw in the logical 720x720 space (`screen.W`, `screen.H`); never type 720.
   Colours only through `palette.get("name")` (`data/palette.lua`).
6. Numbers and text that a designer might change go in `data/`, not in logic.
7. Saves: new saved fields get safe defaults so old saves still load. Only bump
   `save.VERSION` (src/save.lua) if a field changes shape, and then write a migration.
   Files only through `src/save.lua`.
8. Keep it small. If something feels needed that the brief doesn't list, write it under
   "Not done / ideas" in the PR description instead of building it.
9. Comment anything that isn't obvious (Hans is new to coding). Canadian spelling.
10. Before opening the PR: run `luajit tests/sim.lua` (it must still pass), run the game
    with `love .` and try the feature by playing, add one line to `CHANGELOG.md`, and say
    in the PR what you tested and what you didn't. Never claim a handheld test you didn't do.

Added 2026-12-08: [04_mobile_port.md](04_mobile_port.md), the first phone step (screen fit,
safe areas, tap to walk, touch buttons in the spare bars, phone testing). Start it after
01 and 02 are merged.

Added 2026-12-08: [05_stats_and_repairs.md](05_stats_and_repairs.md): six stats, an old-job
choice at New Game, skills that unlock at stat numbers, and the run-down farm (clutter, Dad's
fix-it list, fence gaps, the old pump, cold frames, porch steps). The barn and greenhouse
repairs are a later brief.

Added 2026-12-08: [06_running.md](06_running.md): hold Y to run (uses energy; time speed moves to L2 / R2).
Small; can be done before or after 05.
