# Thea: technical architecture for the isometric switch

Status: **approved by Hans 2026-12-05**. The D-pad was grid-aligned (option a)
until 2026-12-22, when Hans chose option (b): Up walks straight up the screen.
Stage 1 done (src/iso.lua, src/world_draw.lua).
Each point is marked **[Confirmed]** (Hans decided), **[Recommended]** (my advice) or
**[Open]** (still to decide).

## 1. What exists today (assessment)

The prototype is a working game of about 3,000 lines of Lua. It has movement,
farming, weather, seasons, crafting, cooking, saving, insects, trees and the raccoon.
None of it needs replacing. Its shape:

| Part | Where | How it works now | For isometric |
|---|---|---|---|
| Map and grid | src/map.lua | Letters per tile; 24 world pixels per tile | **Keep** |
| Farm rules | src/farm.lua (`farm.apply`) | Plots by column and row; one function changes them | **Keep** |
| Collision | map.isSolid, player foot box | Flat world pixels | **Keep** |
| Interaction | player.facingTile, findTarget | The tile in front of Thea's feet | **Keep** |
| Weather, seasons, clock, crafting, cooking, bag, menus, HUD | src/ and data/ | Don't draw the world | **Keep** |
| Raccoon and insects | src/raccoon.lua, src/insects.lua | Move in world pixels | **Keep logic**, adapt drawing |
| Saving | src/save.lua | Stores the grid state, not screen positions | **Keep** (fixed, see 4) |
| World drawing | love.draw in main.lua, plus a draw function in map, farm, player, raccoon, pickups, effects, insects | Draws straight at world positions; camera is a simple shift | **Adapt**: this is the real work |
| Depth sorting | love.draw | Sorted by world y (lower = in front) | **Adapt**: sort by x + y |
| Camera | src/camera.lua, steadyView | Follows Thea, clamped to the map's rectangle | **Adapt** |
| Sprites | tools/make_sprites.py | Drawn for a top-down view | **Redraw gradually** |

Limits worth knowing (not reasons to rewrite):
- main.lua is large (about 800 lines) and holds most of the drawing. Moving the
  world drawing out into src/world_draw.lua during stage 1 is a natural cut.
- There is no terrain height yet, and no single "game clock" module (day.lua acts as one).

## 2. Recommended approach [Recommended]

**The game stays flat underneath; only the picture turns isometric.**
Every rule keeps using the same flat grid and world pixels. One small module,
`src/iso.lua`, turns a world point into a screen point:

    screen x = (world x - world y) * 16/24
    screen y = (world x + world y) *  8/24

So a 24x24 tile becomes a 32x16 diamond, which matches scrabling's tiles.

Three kinds of position, kept apart **[Confirmed]**:
- **grid**: column and row (rules, saves)
- **world**: flat pixels (movement, collision, distances)
- **screen**: only the drawing code ever uses this

How each kind of thing is drawn:
- **Ground tiles**: an isometric tile per grid square, drawn back to front.
- **Flat things on the ground** (wet patches, mulch, the cursor): the existing code,
  drawn through a squash-and-turn transform (`iso.flat`). No rewrite needed.
- **Standing things** (Thea, animals, trees, well, house, crops): drawn at the screen
  point of their feet (`iso.standAt`), sorted by depth = world x + world y.

Why this way: farming, saving, collision and the raccoon don't change, so they can't
break. It also keeps future multiplayer simple, because the shared state stays a plain grid.

## 3. The eight concerns

1. **World vs screen:** separated as above. Only iso.lua and the draw code convert.
2. **Projection and placement:** a 2:1 diamond (32x16), the common pixel-art standard.
   Objects are placed by the world point of their feet.
3. **Depth sorting:** one sorted list of standing things per frame, by x + y. Big
   objects (the house) get a depth from their front corner. Ground and flat things are
   always drawn first.
4. **Height** [Recommended, later]: an optional height number per tile in the map data
   (0 = flat). Drawing lifts a tile and anything on it by 8 pixels per level; walking
   rules decide which steps are allowed. Saves would add a height layer with 0 as the
   default, so old saves still load. Not built until a stage needs it.
5. **Camera and zoom:** follow Thea's screen position, eased. The inside-the-house zoom
   and the door zoom keep working by converting their centre points. Zoom that changes
   with the area is **[Open]**, for later.
6. **Collision and interaction:** unchanged (flat world). One choice for stage 1 is
   **[Open]**: how the D-pad maps to the diamond grid.
   - (a) **Up moves along the grid, which looks up-right on screen.** Keeps targeting
     exact and fits four diagonal character poses. Common in isometric games.
     **[Recommended]**
   - (b) Up moves straight up the screen. Feels natural at first, but every press is a
     diagonal across tiles, so "the tile in front of Thea" gets fuzzy.
7. **Existing systems:** untouched in logic. Their draw functions get a screen
   position instead of a world one.
8. **Saves:** the switch doesn't change what's saved, so no migration is needed for it.
   While checking this, I found and fixed a real risk (part of PR 5): plots were saved by
   their place in a list, so adding trees would have shifted an old farm's soil onto
   the wrong tiles. Saves are now version 2 and store each plot's column and row. Version
   1 saves are converted on load, and a backup copy (`thea-backup-v1.sav`) is written
   first. Tested in tests/sim.lua.

## 4. Stages

Each stage ends playable, with tests passing, and its own small PR.

1. **Isometric ground and camera.** Add iso.lua. Draw the ground with scrabling's
   tiles (tall grass, mowed grass, dirt, worked soil, beds), flat things through
   `iso.flat`, standing things with the current sprites at their feet, sorted by x + y.
   Move the world drawing out of main.lua. Camera, door zoom and the room work in the
   new view. *Result:* the same game on an isometric farm; Thea and objects still look
   flat (top-down pictures) for now.
2. **Thea and the objects in the new view.** Thea in four diagonal poses; the house,
   well, fences, trees, bee hotel, bed, table and stove redrawn for the angle (sprite
   script). Room walls cut away at the front so you can see inside.
3. **Wildlife and light.** The raccoon in four diagonal poses; shadows that follow the
   sun from east to west (cheap 2D shadow shapes). Try the stag and badger as visitors
   (no new rules).
4. **Height (only when wanted).** The height layer from 3.4, with one small hill or
   pond to prove it. The save gains a height layer that defaults to 0.

Not in these stages: multiplayer, new farming rules, companions, the open world.

## 5. Risks and trade-offs

- **Speed on the handheld** [Open, needs testing]: about 700 ground tiles per frame,
  plus sorting. It's probably fine, but it hasn't been tested on the R36 Max yet. If it's
  slow, draw only the tiles on screen, or pre-draw the ground into a SpriteBatch.
- **Mixed art styles:** scrabling's tiles are richer than our sprites. Stage 2 narrows
  the gap; until then it will look a bit mismatched.
- **The 400x400 canvas** shows about 12 tiles across in isometric, a little closer
  than now. Adjust the zoom after play-testing.
- **The interior** is a separate room below the farm on the map; it works the same in
  isometric, with front walls drawn low.

## 6. Project structure changes

- New: `src/iso.lua` (projection), `src/world_draw.lua` (world drawing moved out of
  main.lua), `assets/thirdparty/` (already added).
- Changed: each module's draw function takes screen positions; no logic files change.
