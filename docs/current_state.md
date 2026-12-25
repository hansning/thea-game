# Thea: current state

What's built so far and how it works: the detailed project history that used to live in
CLAUDE.md, moved here on 2026-12-16. Not needed every session. Read the section that
covers the system you're about to change.

- CLAUDE.md holds the permanent rules and a short summary, and wins if the two disagree on a rule.
- The code and data/ win on what is actually built. CHANGELOG.md has the newest changes.
- docs/design.md holds decisions (confirmed, proposed, open). docs/AI_HANDOFF.md is the
  dated log of messages; don't copy it here.
- When a step changes a system, update its section here, with the date and who decided it.

## Known to be out of date
The notes below keep their original wording. Checked against the code on 2026-12-16:
- **World canvas:** main.lua now has BASE = 320 and RES = 2 (it can change with the screen),
  so the canvas is normally 640x640. The 400x400 and 800x800 figures below are history.
- **Hills:** natural hills no longer stop Thea (CHANGELOG.md, 2026-12-16). "One level at a
  time" below is the older rule.
- **Bees** are built (see Beekeeping), though the crop notes still list them as not built.
- **Newer than these notes:** CHANGELOG.md lists later work not described here, such as the
  title and pause menus, animal training, touch controls, choosing Thea or Leo, and shirts.

## Drawing the world
### Isometric view (2026-12-05)
- Stage 1 is done: the rules still work on a flat grid of 24x24 world pixels; src/iso.lua
  turns world points into screen points (32x16 diamonds), and src/world_draw.lua draws the
  ground (scrabling's tiles), flat things (iso.flat) and standing things (iso.standAt,
  sorted by x + y).
- The house is drawn for the angle (house_iso.png); fences, walls, the well and furniture
  are simple 3D boxes (box() in world_draw.lua).
- Thea and the raccoon still use top-down pictures.
- The farmhouse is built from parts (data/farmhouse.lua, Hans 2026-12-09): one plan of
  floors, rooms, doorways, things, outside (walls, windows, porch, roof) and wear (what
  starts broken); src/house_plan.lua turns floors into map rows, world_draw drawFarmhouse
  draws the outside, map.lua partShapes makes the porch railing solid. Stairs: "<"
  downstairs pairs with ">" upstairs (region house_up).
- The farmhouse's outside picture is built by tools/build_farmhouse.py from flat panels (one tile
  wide, one storey tall) tilted to the game's angle. For a bigger house, change its numbers, run it
  again and update outside.painted in data/farmhouse.lua.
  After it, tools/open_farmhouse_door.py paints the front door red and widens the steps and the gap between
  the posts to two tiles (cols 24-25, porch.steps to stepsTo; its originals are in art_raw/farmhouse_door/).
  The rooms use the same panels: tools/build_farmhouse_rooms.py makes parts one tile wide and
  src/house_rooms.lua places them from the plan, so moved or added rooms need no new painting. A
  wall panel with a doorway (back_door) is ready for inner rooms but not used yet.
  The stairs stand in column 1, on the left wall's own tiles (map.onWall): the wall is drawn behind
  them, and the rail keeps Thea from stepping on from the side (tests/walking.lua).
- Roof lift-off (Hans 2026-12-15): buildings in data/liftoff.lua show their rooms in place
  instead of zooming (src/liftoff.lua lines E up with the farm D; main.lua drawLifted: farm,
  paper haze, rooms, fading house; an upper floor is drawn one storey up and the one below
  dims). Their rooms must be the same size as the footprint (farmhouse, Hans 2026-12-15: 6x6
  at the town houses' scale, two storeys with lower walls (storey 32); ground = one great
  room: kitchen, fireplace, armchair, table; upstairs = den, bedroom, four-piece bath, all open;
  the stairs are a walkable flight, map.stairRise).
- Hans wants the house renovatable later: rooms added to the plan grow the house outside
  too. Lift-off buildings need layered paintings (floor and back walls, front walls, roof).
- Walk-in buildings everywhere (Hans 2026-12-22): the barn, the greenhouse and the town's
  shops and public places are listed in data/interiors.lua. src/map.lua makes each one's room
  from its footprint (back and side walls just outside it, the front wall with E on its front
  row, floor = footprint minus that row), adds the room as a band at the end of the grid, and
  sets the door (D) in the front row (or keeps the farm's D from Tiled). Rows are written out
  per room (letters: ( counter, ) shelves, z bookshelf, T, C, : beds, ; bench, % hay ...).
  map.regions[room] has liftoff = true, look (walls, windows, glass), outside, and building
  (the town building; building.inside = the room). drawLifted draws the outside region with
  hideBuilding, the haze round the footprint, the room, then world.drawBuildingOver fading.
  A town shop's counter "(" works like knocking at its front did (the shop while open).
  Speed: a room's floor is baked into one picture ("room:<name>:floor"), counters, shelves,
  bookshelves, beds, benches and hay too; they're let go 5 s after Thea leaves the room.
  Homes (2026-12-22): every data/village.lua "more" building whose name starts with "A ",
  "Two " or "The old Pell" gets a room named home_<col>_<row>, furnished from its size by
  interiors.homeRows (bed y, kitchen u/i, dresser q, bookshelf z, table T, chair C, fireplace @;
  the middle column stays clear from the door). interiors.homes.skip closes a home. Town rooms
  sit 3 rows apart at the end of the grid (55 walk-in rooms in all).
  A room can have its door in its right-hand side instead (side = "right", door = the row:
  the boathouse, whose front is on the water): then the footprint's last column is the right
  wall with E, the floor is one column narrower, and the door's in/out spots are left/right
  (map.doors side). Every town building now has a room.
  Lighthouse (Hans 2026-12-22): wholeFloor = the whole footprint is floor, walls outside it all
  round, E a floor tile over the door; round = world_draw drawRoundRoom bakes a round flagstone
  floor and round walls (tall at the back, low at the front) instead of square walls. upstairs =
  a floor above (in_lighthouse_up, lamp room, glass walls): map.lua copies the wall shape, its
  region has above = the floor below, and liftoff.raise / offset put it storey (120) higher.
  The spiral stairs "?" pair with the hatch "'" upstairs like a door (map.doors stairs). "\\" is
  the great lamp.
  Boathouse and rowboat (Hans 2026-12-22): slip = which floor column is water ("~"); map.lua
  opens that column's front wall and adds a boat door (map.doors boat = true) pairing the gap
  with the bay tile outside, which only a rowboat can reach. src/boat.lua: one canoe, home bow-in in
  the slip (Hans: she sits near the back and backs out; the D-pad straight away from the bow
  reverses, any other way turns the bow; she always faces the bow); A beside it gets in, A facing dry land steps out (main.lua findTarget kind "boat");
  aboard, player.lua fits() only allows "~" tiles. The parked boat is drawn on the water in
  world.draw; aboard, player.draw draws the hull under her and its near side over her legs.
  Walls of these rooms (regions with look) hug the floor: map.wallStrips puts the ring tiles'
  strips on their inner side (front wall / side-door right wall stay on the footprint's edge),
  with small posts at corners, and nothing is drawn beyond them (2026-12-22, Hans: boathouse).
  Locked doors (Hans 2026-12-22): data/doors.lua hours (by room), homes (room -> villager id,
  open at friendship level 2) and neverLocked; src/town_doors.lua lockedWhy(region) and
  map.doorLocked (a locked "D" is FULL in map SHAPES, so she bumps it; findTarget kind
  "locked" = Knock, says why). Only village rooms; leaving never locks; testing.on = all open.
  Where it floats isn't saved (back home on load). For now it stays in Bramblewick's bay.
- Roofs over farm ground (2026-12-22, for greenhouses Thea builds): src/liftoff.lua roofs =
  a list of { col, row, w, h }; the owner draws each roof with liftoff.roofAlpha(roof); while
  Thea stands under one it fades and liftoff.drawHaze rings it (main.lua). No room band.
- A forest ring beyond the fence is decoration only.
- Ground has heights (data/terrain.lua; -1 = pond, up to 2). The rules use one height per
  tile, but the ground is drawn through its corners (average of the four tiles meeting
  there, 6 screen pixels per level), so heights show as gentle slopes and wedges; ponds dip
  softly from the bank.
- Thea steps one level at a time and can't enter water.
- Water (2026-12-11): all ponds, creeks and the river use rounded pools + a mud band,
  cattails and lily pads on sheltered water (world_draw "waterside", baked into ground
  squares); the farm river runs outside the east fence (data/terrain.lua "river"), its mouth
  is in farm.tmx; willows are data/plants.lua base.black_willow.
  Willow, white pine, boulder, scarecrow, raccoon and goose are cut from Hans's Gemini sheets by
  tools/pack_gemini_pieces.py (2026-12-21). In winter the pine uses the snowy conifer.
- Thea's walk and the red fox are cut from Hans's Gemini scenes (art_raw/heroes/, tools/pack_gemini_heroes.py).
  Her work and watering sheets are still Canva's, hair darkened to match (originals in art_raw/heroes/canva/).

### Canvas and zoom (2026-12-04, replaced by the painted world below)
- The world is drawn on a 400x400 canvas (about 16.7x16.7 tiles) and shown at 720x720
  (1.8x), about 12 diamonds across. To keep pixels even it's scaled 2x with
  nearest-neighbour onto an 800x800 canvas, then down to 720 with linear filtering (Hans
  asked to zoom out a little, 2026-12-04).
- Window is 720x720 on the handheld. Draw the world at 400x400 and scale up (see Art scale
  above).

### Painted world (2026-12-07 and 2026-12-08)
- Painted world (Hans, 2026-12-07): new art is painted, not pixel art, made at 2x (Thea
  48x96, ground diamond 64x32) and smoothed. The world is drawn on an 800x800 canvas
  (main.lua RES = 2, since 2026-12-08), straight down to 720 with smoothing. Spec:
  docs/ART_GUIDE.md section 10. Handheld speed check: tools/art_stress.
- Loader: data/painted.lua (on = true since 2026-12-08; per sheet: file, frame size, anchor,
  poses with row, frames, fps; missing files are skipped) and sprites.drawPainted /
  hasPainted.
- In (2026-12-08): crops, ground (tools/make_painted_ground.py), trees by season, Thea walk
  + water, cottontail (data/animals.lua "painted"), raccoon, meadow flowers, grass clumps,
  reeds, log, well.
- Animation is chunky: 2 frames at 1-2 fps (wind flips trees and tufts).
- The swaying tall-grass tufts are off for speed (painted.grassTufts = false, Hans); tall
  grass is seamless ground plus 1-2 clumps per tile (world_draw addClumps).
- Ground fades into neighbours (ground_soft.png, GROW 1.3).
- Most ground (data/painted.lua groundWorld, 2026-12-09) is one big seamless painting per
  type that each tile shows its slice of (world_draw drawWorldTile), with a multiplied
  watercolour wash on top (ground_wash.png, drawWash). Tiles fade out with ragged edges
  where the ground changes (src/soft_ground.lua; also the area map's land,
  data/overworld.lua paintedGround).
- Watercolour paper finish over the world (Hans 2026-12-14): src/paper.lua, strengths in
  data/look.lua (edge mist halved by Hans), pictures from tools/make_paper.py.
- Parchment frames (Hans, 2026-12-22; no portrait, no hearts): src/frame.lua (page, chip,
  slots, bubble), picture from tools/make_frames.py. A frame is one drawing call, kept by
  size. Words on parchment are ink or bark; good/bad prices are leaf_dark/barn_red. Set the
  colour to white before printf with coloured text, or the colours multiply to black.
- Wider view (Hans, 2026-12-22): src/wide_view.lua, the "zoom" job (L2 / O / phone "Zoom"),
  0.7 of normal size, outdoors only. It eases back to close when a roof lifts off. 0.7 is
  the most the ground pictures' 49 slots can cover on a wide phone. main.lua sets iso.res
  to the zoomed pixel size so Thea doesn't judder. Test: luajit tests/wide_view.lua.
- Wide screens (Hans, 2026-12-22): any screen wider than tall fills with the world, not only
  phones; 720x720 is unchanged. src/screen.lua fit, up to 20:9 (MAX_WIDE), then thin bars.
- L2 and R2 are squeezes, not presses: input.gamepadaxis turns them into one press.
- main.lua is close to Lua's 200 top-level locals: put new things in their own file.
- Minimap top-left: src/minimap.lua (off by default; R3 / N toggles).
- Screen shows 320 world units (main.lua BASE).
- Thea: chibi work poses (thea_tools) but batch 1 walk/water until the new ComfyUI walk is
  packed.
- Buildings: Gemini's paintings (tools/pack_buildings.py, data/building_art.lua, world_draw
  drawBuildingArt stretches one onto a footprint by its measured wall corners in
  data/building_base.lua; measure each new painting, and give it a footprint of the same
  shape; buildings pick one with "art"/"art_flip").
- R36 speed guess without the handheld: bash tools/r36/estimate.sh [commit]
  (tools/r36/calibration.txt; refit with each new real reading).
- Anything built from many shapes (boxes, polygons) is baked once into a picture (world_draw
  drawBaked / bakeArea, redrawn on farm.version), never drawn shape by shape each frame
  (2026-12-10).
- Speed (R36, 2026-12-08): the farm ground is cached in 128-unit squares painted one a frame
  ahead of Thea (world_draw drawGroundCached, farm.changes; 2026-12-09), the area map
  rebuilds only on a new square (overworld built); F1 / Tab cycles data/perf.lua tests on a
  keyboard.
- Farm structures (shed, fallen fence span, dock; broken and mended) are painted over shape
  guides (tools/make_guides.py, colour versions) and packed by tools/pack_structures.py into
  data/structure_art.lua (anchor = the world corner of the first tile); world_draw
  drawStructure; places.lua "structure".
- Painter (Hans, 2026-12-09): ComfyUI, local on Hans's Mac (~/ComfyUI via comfy-cli; SDXL
  base + Ghibli and Ukiyo-e LoRAs + IP-Adapter Plus; python3 tools/draw_batch.py --backend
  comfy, models named in tools/local_art/comfy_models.json; tools/local_art/README.md). Draw
  Things (--backend drawthings) is the fall-back. Gemini stays an optional by-hand route;
  tools/clear_checker.py clears its painted-in checkerboards, and its earlier images are in
  /mnt/project-files/thea/gemini-art/ (not the repo).
- Snow on the ground (2026-12-23): in winter every outdoor place swaps its ground pictures for snowy ones
  (data/painted.lua groundWinter, the same cell numbers as groundWorld; pile.painting in src/world_draw.lua picks).
  tools/make_snow_ground.py makes them from art_raw/ground/snow.png (Hans's Gemini square) and the summer pictures: DRIFTS
  says how much snow covers each. Run it again after changing a summer ground. Paths and paving repeat every 8 tiles so
  the drifts don't look stamped. On snow the ochre and sage glaze is left out (it turned snow green) and hills are shaded
  half as strongly. The painted squares are thrown away when the season changes. Baked, so no cost per frame.
  Shores painted whole (Ironwood Bluffs, Whistling Dunes) keep their own winter pictures. The area map has no snow yet.

## Step 2, farm basics: what's done
### Farm basics
- Step 2, farm basics (in progress). Done so far: a 120x96 farm (60x48 until 2026-12-22;
  laid out like the farm painting since 2026-12-22, see "The farm's layout") with a camera, mostly fallow grass to mow; fallow -> mowed
  (scythe) -> loosened (broadfork) -> raked bed (rake). Plant into any ground; better soil
  grows faster and yields more (data/farming.lua). Watering can and well; crops grow only
  while wet.

### Still things drawn in groups (speed, 2026-12-22)
- src/stills.lua keeps the pictures of things that stay put (crops, fences, trees, shrubs,
  the well, junk) in SpriteBatches: each one's drawing function runs once while
  stills.listening is true, then whole runs of neighbours are one drawing call. Tall things
  Thea is behind are still drawn alone, see-through (stills.near).
- world_draw standingThings keeps one list for outdoors and one per room. It's made again
  when the view nears its edge, on farm.version, a crop's next picture (statics.checkGrowth),
  a new day, wind, or after 10 s (rooms 1 s); 50 things a frame, so no frame is late.
- To add a still thing: put it in stills.addThings (or use keepable) and draw it only with
  sprites.drawPainted or stills.sprite. box, baked pictures and wind refuse by themselves;
  any other drawing must call stills.refuse() and return while stills.listening. Things that
  change every frame (animals, previews, the poly tunnels) go through plain add.
- Crops, yard things, house walls, the well and fences share the trees' picture, now
  2048 x 1024 (data/painted.lua "shared"), so mixed neighbours stay in one group.
- The 18 painted cover poses share the same picture. src/sprites.lua copies the visible
  rectangles at load time and adjusts their origins, leaving the depth sort alone.
  When replacing covers.png, check the transparent margins in data/painted.lua
  (shared.covers). Run tests/cover_atlas.lua to check the slots and pose list.
- Straw mulch is painted into the ground squares. Buildings off screen aren't drawn.
- Tests: luajit tests/stills.lua. Guesses before and after (tools/r36/estimate.sh): farm 31 to
  51 fps, farmhouse 26 to 51, store 40 to 58, town 50 to 58, area map unchanged at 52.

### Slow spots (Hans, 2026-12-24: "random spots that drop to 10 fps" on the R36)
- Cause on the farm: painting one 128-unit ground square takes the handheld about a tenth of a
  second (a guess from the cloud), and one was painted per frame whenever some were due (walking, every 20 s).
  Now world_draw pile.job paints one a bit at a time (pile.TIME seconds a frame) on a spare
  picture, as a coroutine, and copies it over when done. pile.pause puts vis and pile's things aside:
  if the painting starts using another shared value, save it there too. Only rest where no push is open.
- Cause on the map: every slide or lifted bit of fog handed all triangles over again, and each
  tree, stone and crop was its own drawing call. Now every square has its own place in the meshes
  (overworld place / unplace), and what stands still is grouped (stills.group). The next picture is
  worked out a few milliseconds a frame (assemble, a coroutine; built.coming) while the old one shows.
  New ground was slowest the first time through (Hans), because lifting fog remakes squares.
- Hitches in the R36's log of 2026-12-25 (v8, 36 fps on the farm on average). Over half the slow lines had
  the rules at almost exactly 120 or 180 ms, more than half the rest were ground painting:
  - Villagers wander, and each little wander worked out a whole way through town (villagers.buildField), 600 tiles
    a frame for 15 frames, even while Thea was on the farm. Now nobody walks while she's away (villagers.update
    "away", main.lua game.inTown), wanders go in a straight line, and a way is worked out 3 ms a frame.
  - Each order to the sound card can wait for it (a guess from how the R36's sound works, not proven): now
    src/sound_player.lua does that in a thread. A SOUND line in the log says how long it waited.
  - src/ground_dress.lua looked at every tile around a square, most too far off to matter, in one go. Now only near ones.
  - Ground squares ahead of Thea get as much time a frame as it takes to be ready when she arrives
    (pile.framesUntil, pile.cost), and a half-painted one is finished rather than begun again.
- The R36 behaves as if LuaJIT's compiler is off (the log's LUA line will say): NOJIT=1 bash tools/r36/walk.sh farm.
- LuaJIT's store for machine code was too small and kept being thrown away: conf.lua makes it bigger.
- The game writes SLOW and SPEED lines (src/slow_log.lua; ALWAYS = false there: only in testing mode) to ports/thea/log.txt on the SD card.
- Bench: bash tools/r36/walk.sh farm (or map) walks everywhere and lists the worst stretches
  (LAPS=2 walks the same ground twice: new land, then known land).

### Painted furniture and outdoor things (2026-12-22)
Hans's Gemini sheets (originals in /mnt/project-files/thea/gemini-art/, game-art-2026-12-22/,
batch2-2026-12-22/ and batch3-2026-12-22/).
- tools/pack_game_art.py <folder> <folder> <folder> (give it all three) cuts them into furniture.png, outdoor.png and the companions'
  sheets, writes data/furniture_art.lua, and puts the town buildings in art_raw/buildings/t_*.png
  (then run tools/pack_buildings.py; their bases are in data/building_base.lua, by eye).
- src/furniture.lua draws them. world_draw asks it first for each furniture letter and falls back to
  its boxes. Each piece's "sides" (its two ground sides added up) sets its size, and its lowest
  point stands on the footprint's front corner. Pieces two tiles long are drawn as one strip per
  tile, so Thea is sorted properly at both ends.
- All pieces face the lower left; against a left wall they're mirrored. The pews and chairs
  also have back views (pew_back, chair_back): pews face the altar, and a chair turns to its table.
- Second batch: goods_icons.png (backpack icons 101 and up, numbers in data/painted.lua toolIcons),
  nut_trees.png and pawpaw.png (data/tree_art.lua "own": plain, in fruit and autumn; in winter they
  use the shared bare tree), painted shrubs, the Grand raccoon, and winter pictures of six town
  buildings (t_*_winter).
- A shop's shelves and counter: "shelves" and "counter" in data/interiors.lua.
- Third batch: hens.png (a row a breed, data/breeds.lua row; src/hen_draw.lua), coop.png (summer, winter),
  insects.png (data/insects.lua row; src/insects.lua), seedling_pots.png and produce.png, the picked vegetables (sprites.drawProduce; tools/pack_produce.py),
  bag_icons.png and straw.png (icons for things to set down, paint tins and two foods, and the mulch on a bed; tools/pack_bag_icons.py, which also repacks the squash),
  young_flowers.png (data/crops.lua flower), egg baskets in goods_icons.png, the Grand cat and fox, and
  buildings t_chapel, t_cellar and t_ruin (the burnt barn, drawRuin). Goods without an icon number go
  by ID in data/painted.lua toolIcons.
- Fourth batch (`batch4` in the tool): villagers.png has five columns (standing, talking, step, back, step
  from behind; tools/pack_town.py puts it together, data/painted.lua adds the _walk, _back and _walk_back poses,
  and v.facingUp in src/villagers.lua picks front or back). winter_meadow.png (addWildPlants), small_things.png
  (src/pickups.lua, src/garden_marks.lua). Winter pictures for house_deck, house_awning, shop_twostorey,
  cottage_sign, house_red and church: the painter kept our reference picture's layout, so `winter_homes` works
  out their lines for data/building_base.lua. After cutting, run pack_buildings.py and pack_town.py.
- Batch 16 (tools/pack_batch16.py): yard_things.png (puddles, leaf heaps, stepping stones, edging, birdhouse, toad
  and toad house, compost bin, cold cellar; ON_TILE in src/yard_draw.lua). Stepping stones, edging and birdhouses still
  go through the one baked decoration sheet; paint lays the birdhouse_walls picture over the birdhouse.
  outdoor_winter.png has eleven of the outdoor things in snow, picked by furniture.outdoor in winter. Things Thea has
  painted keep their plain picture in winter, because the paint masks only fit that one.
  shoppers.png (base.shoppers): six people for the market line and the Fivesday crowd (data/farmers_market.lua
  and data/town_crowd.lua "looks"). Not used: the snowy ruin foundation and the armchair sheets.
- On the sheets but not used yet: the raccoon kit, the sofa seen from the front and back, the armchair's back, creek and marsh pieces, ground textures, Thea at work, the fox's
  back view, the canoe and the extra general store pieces.
- Test: tests/furniture.lua.

### Farmhouse furniture and warm fires (Hans, 2026-12-22)
- The farmhouse's walls are thin strips on the far edge of row 1 and column 1, so furniture that
  belongs against a wall is placed ON those tiles in data/farmhouse.lua ({ 2, 1 } = the fridge).
  map.backTo(col, row) says which wall is behind a piece, and whether it stands on the wall's tile.
  WALL_DEPTH in src/map.lua = how far each piece reaches out (what blocks Thea). Town rooms' walls
  hug the floor instead, so there furniture stays on the floor's first row or column.
- src/fires.lua: every fireplace (@) and stove (K) indoors has moving flames and a pool of warm light
  that climbs the walls, soft by day and bright at night. One 256 x 128 picture, painted by code
  once, holds it all. Only a look: no temperature. A new fire letter goes in firesIn there.
- The indoor night wash is one shape, floor and tall walls together (no line across the furniture).
- Test: tests/house_layout.lua walks both floors and checks that every piece is in reach.

### Day clock, energy and the house
- Energy, a day clock with a speed toggle (R2: 0.5x to 3x), sleep in the bed, a walk-in
  house: the front door zooms into a farmhouse below the farm rows in the map (src/map.lua
  HOUSE: three bedrooms, kitchen, living room, inner walls with doorways, camera follows
  Thea; boxes of junk "A" sorted with A, src/house.lua + data/house.lua, saved as "boxes"),
  with a stove for cooking (data/meals.lua) and eating from the bag (X) for energy.

### Resting in Dad's armchair (2026-12-23)
- Playtests found 12 to 15 idle hours a day. src/rest.lua: A at the farmhouse armchair runs the
  world's clock at farming.restSpeed (20x, so 8 hours in 16 seconds) until half of the watered plants
  dry out, the raccoon sets out, farming.restUntil (8 PM), or a button or step. Nothing is skipped:
  main.lua's normal update runs, only with a quicker clock. It gives no energy.
- Villagers walk in real time, so rest.stop() puts them where their routine says (villagers.settle).
- Picking the fastest time speed (R2) mentions the armchair once each time the game is opened.
- Sitting has no painting of its own (Hans, 2026-12-23: a better way than one per outfit). rest.draw
  stacks the chair, the usual standing picture from the chest up (set lower), and lap_quilt.png: the
  bed's quilt bent over a lap by tools/make_lap_quilt.py. Any outfit, hair, hat or skin works. A quilt
  picture fits one chair's shape and mirror image; for another chair, change LAP in that tool and SIT here.
- **Sitting (src/sit.lua, 2026-12-24):** A on a chair or pew sits Thea or Leo down; a step or a button
  gets them up. No sitting paintings: a small mesh bends the standing picture at the hips and knees, so every
  outfit, hair and hat works. data/seats.lua is a map of each seat's painting, like the shape a 3D game would
  have: where the hips rest, where the knees go over the front edge, where the floor is, and which part (backrest, canoe's near side)
  is drawn again in front of the sitter. A new seat needs only its lines there; tests/sit.lua fails without them.
  The hero is drawn in parts (body, thighs, shins, hands), so from behind the shins go behind the seat.
  furniture.chairAt says which tiles are seats (not school desks); street chairs come from
  data/town_things.lua, the canoe from boat.drawRower. Time runs as usual.
- Test: luajit tests/rest.lua.

### Calendar (2026-12-22)
- data/calendar.lua holds it all: daysPerMonth (15), the month names, the five
  weekdays, weekend, startMonth (a farm starts in month 3, spring) and the seasons, which
  start with winter. Windows in data files (berries, insects, buying bees) count a season as
  ten parts, so they stretch with it (calendar.partStart / partEnd).
- Day numbers only count up from 1. Ask src/day.lua for any date (seasonOf, dayOfYear,
  monthName, weekday, isWeekend, farmDay); never work one out from the day number, because an
  older farm's date is day.shift ahead. Saves (version 18) keep the season length and the shift;
  a save with another season length carries on at the same point of the same season.
- Crops: 70 real days = 120 damp hours (data/crops.lua). farm.loadData keeps crops from before
  version 18 as far along as they were. market.formula.pace keeps prices where they were.
  Companion levels are still paced for a 40-day year (tests/growth.lua).
- The weekend's visitors: src/town_crowd.lua and data/town_crowd.lua, ten on Fivesday (six in
  winter), only while Thea is in the village. Test: luajit tests/calendar.lua.
- Villagers' ways through town are worked out a slice per frame (villagers.lua workOnField), so
  setting off somewhere new doesn't make the handheld stutter.

### Early spring and the farm's old things (2026-12-24)
Gemini's farm sheets (jobs A30 to A37, A01, A15, A17) are cut by `tools/pack_farm_spring.py`.
- **Looks:** `day.look()` is the season, but "early" in Mudpril. data/painted.lua `looks` lists the sheets
  with another picture for a look. `sprites.seasonLook` copies it over the sheet it replaces (same layout), so it
  takes no extra video memory and costs nothing until the look changes. The early trees borrow the autumn
  trees' place and the early meadow the winter one's. White pine, spruce and cedar stay the same.
- **Old things:** data/keepsakes.lua says what stands where; src/keepsakes.lua blocks walking and digging.
  They're scenery for the farm memories. One isn't there if its tiles are already worked, so old saves keep their beds.
- **Greenhouse walls:** `world.glassWall` draws one painted piece a tile; without the sheet it's the old boxes.
- **Ready, not used yet:** `base.farm_dog_grown` and `base.farm_dog_young` (the cat's poses), for the pet choice.

### Ground details, Dad's tools and the repainted town (2026-12-24)
Gemini's batches 17 and 18. The big sheets are in the project's files (gemini-art/round-2026-12-24c), not the repo.
- **Ground:** src/ground_dress.lua, cut by `tools/pack_ground_dress.py`. `dress.add` runs while a ground square is
  being painted (world_draw `paintSquare`, beside the rock edges) and picks strips and bits by each tile's position.
  `EDGE` says which strip covers which pair of grounds, per season; `LAWN` how often things lie about. Farm only.
  `dress.addWeeds` stands weeds against the two walls that face us; they're still things, drawn in groups.
- **Tools:** "base.dad_tools" has a clean and a rusty picture; `finds.look(name)` picks one. The points where her hand
  holds them are in data/held_tools.lua.
- **Weather icons:** `hud.weatherIcon` draws "base.weather_icons", or the old shapes without it.
- **Buildings:** the `r_` pictures (`tools/pack_town_repaint.py`; don't run pack_buildings.py for them). Their bases in
  data/building_base.lua note the plot each fits best. A plot of another shape makes the picture stick out past it.
  `r_winery` (3 x 6) isn't used: no winery plot is that narrow. The general store (3 x 6) keeps its old picture, since
  the new one is as wide as it's deep; it stands in as the cobbler's.
- **Winter trees and signs:** `tools/pack_winter_signs.py`. The notice board is painted, but no map has one ("N") now.

### Seasons, weather and trees
- Art: small upgrades along the way (lighting, shadows, frames).
- Seasons and a calendar (Start; data/calendar.lua): weather, daylight and growth follow the
  season; winter is frozen.
- Weather per day (data/weather.lua), including windy days.
- Trees (data/trees.lua: M sugar maple, P white pine, Y paper birch, O bur oak; seasonal
  pictures; ChatGPT's 20 native species in native_trees.png, chosen in data/tree_art.lua)
  drop branches: two each on windy days, one on calm days.

### Crafting, tools and shaping the land
- Crafting (X; data/recipes.lua): wood from branches, stone from the broadfork, fibre from
  mowing; mulch, a bigger can, a bee hotel that the player sets down anywhere (A) and can
  move later (face it, A).
- The door zooms and dissolves into the room (no black fade), and Thea eases into doorways.
- Insects (data/insects.lua) and the raccoon follow real daily and seasonal cycles.
- Shovel (dig, gives earth) and earth (pile) reshape the ground; ponds fill the can.
- Axe fells trees (farm.trees: chops, stumps regrow).
- Thea carries 3 big tools (data/tools.lua size) plus the can; the tool rack (under the shed's roof) swaps them,
  and the right tool is picked automatically.

### Walking and facing (2026-12-22)
- The D-pad and stick go by the screen. input.getMove gives a screen direction, main.lua turns
  it into a grid one with iso.walkDirection. Everything after that (player.update, fights, the
  area map) works in grid directions. Diagonals on the D-pad walk along rows of tiles.
- Thea faces eight ways (player.aim) but has four pictures (player.facing). Setting
  player.facing by hand still works: an aim only counts for the facing it was made with.
- player.facingTile: straight up on screen is the tile across the corner. Pressed up against
  something (tree, wall, water), it's that thing instead.
- A new way must last 0.07 s before she turns, so letting go of a diagonal keeps her aim.
- player.lua towardDoor: with a door on the very next tile, she goes in instead of
  sliding along the wall.
- Running has no button on the stick (Hans, 2026-12-22): input.getRun gives 0 (walk) to 1 (flat
  out) from how far it's pushed (STICK_WALK, STICK_RUN in src/input.lua). Y or Shift is still a full
  run for the D-pad and keyboard. A held finger uses touch.runFor: distance from Thea times
  how long it's held (numbers in data/touch.lua). player.update takes that 0 to 1; a jog costs
  less energy, and she looks (and scares rabbits) like a runner from about half.
- Tapped walks (src/touch.lua) set touch.walkX, walkY in grid directions and skip the D-pad.

### Light, collisions and regrowth
- Sun shadows move left to right (world_draw sunlight()).
- Solid things block only their shape (map.lua SHAPES, boxes in pixels that may spill into
  the next tile); walls are thin.
- Grass grows back (farm.growWild, data/farming.lua wild): mowed -> tall after 4 days ->
  weedy wildflower meadow after 10; meadow flowers change with the season.

### Outdoor combat
- Companions reach level 30 through completed encounters and daily care. Wild levels belong to habitat patches. Cedar Hollow can host a level 30 veteran every third day. See tests/growth.lua for the three-year pace check.
- In North Woods, Heron Marsh or Cedar Hollow, approach a roaming raccoon with
  a tame companion following. B (X) engages when the path is clear. Once engaged,
  B dodges in the movement direction or backsteps at rest. A (Z) recalls the
  companion. The bell sends it home. Walking eight tiles away ends combat.
- The red ring marks the raccoon's aim. A rush can cost one of three footing
  points. Losing all three ends the encounter. Companions spend stamina even on misses.
  A tired raccoon gives Thea eight seconds to catch it. Quick raccoons rush more often.
  Bold ones have an extra stamina point and rest longer after a long rush.
- R (E) calls the companion's special move. L (Q) guards from three hearts.
  See docs/companion_skills.md for the four roles, combat levels and bond bonuses.
- Move within three tiles with a clear path and tap A (Z) to throw the reusable lasso.
  Stay in range until it lands. Walk away or wait to let the raccoon escape.
  Press B (X) twice within two seconds for a knock-out. B does nothing until it has been
  left alone for a second after the fight (settle), since it was the dodge button. It rests until the area unloads.
  Resolved patches stay empty on re-entry until the next day.
- One wilderness raccoon can live near the farmhouse. Offer one carrot on each
  of three days for two hearts, a scarf and bell access. This resident is independent
  of the nightly crop raider. Its leaf toss interrupts wild rushes.
- Tune data/encounter.lua. Run tests/encounter.lua from the game root.
  Farm raids, farm tools and the older pause-menu trial remain separate.

### The hero: look and name
- New Game opens one page (src/hero_page.lua): Thea or Leo, skin, hair, cut, top and
  name. The cursor starts on the last row, so one A keeps the usual hero.
- They come home in city clothes (Hans, 2026-12-24): hoodie, jeans and boots, no apron (wardrobe.newGame; `arrive`
  and outfits.cityTops in data/outfits.lua; the top can be the jacket, T-shirt or wool coat). A new game owns only
  those marked `city`: hoodie, jacket, T-shirt, jeans, sweatpants, boots. No farm clothes, so finding or buying work
  clothes means something; the store sells the farm shirt and trousers. Mum's apron (`found`) isn't sold: the first look in the dresser upstairs finds it
  (wardrobe.search), and wearing it is optional. Until then a save lists it in wardrobe.toFind (with any farm clothes not owned); saves without that
  list own it already, so older saves keep what they wear. mirror.onWorn(id) is called, once the mirror has
  closed, for each thing newly put on (for a memory to play).
- Testing mode skips New Game, so the pause menu has "Change hero" (same farm, new look).
- Colours are in data/looks.lua. src/wardrobe.lua (dress) recolours the sheet being
  worn once, when they're done picking. Hair and skin come from small masks in
  assets/sprites/masks/, made by tools/make_hero_masks.py. Run that again if a hero sheet changes.
- Saved as wardrobe.look (IDs) and heroName. Both are optional, so older saves load as the
  painted hero with the usual name and save.VERSION didn't need to change.
- Leo's ID and sheets are still "theo". Test: luajit tests/hero.lua.

### Outfits with their own pictures (2026-12-22), worn in pieces (Hans, 2026-12-23)
- Hans and Gemini painted Thea and Leo in the new adult look (about 4 heads tall), in everyday
  clothes and in 19 (Thea) and 18 (Leo) outfits, all in the same poses and the same layout: stand, step,
  run, wind-up, stroke, arms wide, crouch, a fist on each of two handles, and those fists and the boot
  again (drawn over a tool); front row, back row.
- Hans wants tops, bottoms, shoes and accessories (the apron is one). So tools/cut_clothes.py cuts the
  outfits into 22 pieces per hero (assets/sprites/painted/clothes/), which fit each other because the poses
  do. It sorts pixels by colour, near where the tank-top-and-jeans look has the same part. Clothes
  that can't be split are one-piece (overalls, dresses: shoes still change) or worn whole, just as
  painted (hmong, qipao, changshan, hanfu, swimwear, towel, underthings: assets/sprites/painted/looks/).
- data/outfits.lua: each item has a `slot` (top, bottom, full, shoes, extra) and per hero a `piece` or a
  whole `sheet`; `hands` = the painted outfit whose hand points and poses it uses (data/hero_looks.lua).
- src/wardrobe.lua: `worn` is a table, slot to id. `with(worn, id)` gives what's worn after putting one
  thing on: one-piece hides the top and bottom, which come back when it comes off; an accessory
  toggles. `dressedIn` lists the layers, with something this hero has for anything that doesn't fit.
- sprites.wear lays the layers over each other once, when something is put on, into the sheet
  "base.worn", recolouring shirts, skin and hair on the way. Drawing the hero costs what it did
  before. It only looks at the pixels where something is (data/hero_art.lua).
- **While choosing, never call wardrobe.dress** (2026-12-25). Hans's R36 took about 3 s for each shirt: all
  18 poses were made again for the two that show. The mirror and "Who is coming home?" use src/tryon.lua instead:
  just the two standing pictures, at twice the size (so they're sharp), with finished pieces kept until the page closes.
  Without LuaJIT's compiler on a PC, a change went from 250 to 480 ms to under 15 ms, and dressing all the poses from about
  590 to 130 ms. The mirror does that last part a little each frame after A (wardrobe.applySlowly and
  wardrobe.work), finishing under "Getting dressed..." if they leave early. The room behind the mirror isn't redrawn (game.drawStill).
- The sharp pieces (assets/sprites/painted/tryon/), data/tryon_art.lua and data/hero_art.lua come from
  tools/make_tryon_art.py. **Run it last, after any change to clothes, hair, hats or their masks**:
  `python3 tools/make_tryon_art.py /mnt/project-files/thea/gemini-art/outfits-2026-12-22` (about 45 s; tests/mirror.lua fails if a piece is missing).
- Old saves (version 25 and before) had one outfit: `outfits.retired` says which pieces it became.
- tools/pack_hero_looks.py <folder> cuts the paintings (kept in
  /mnt/project-files/thea/gemini-art/outfits-2026-12-22/, numbered; LOOKS says which is which) into sheets:
  worn whole ones into assets, the rest into art_raw/looks/. It turns round figures painted facing the
  wrong way, builds the standing picture (the walk's top half on the legs of "arms wide", because none
  was painted) and finds the tool hand in each outfit by matching it to the everyday one.
- To add an outfit: its two paintings in the same poses, a line in LOOKS, then pack_hero_looks.py,
  make_hero_masks.py (hair and skin), a line in cut_clothes.py, that tool, lines in data/outfits.lua, and make_tryon_art.py.
- Hoodie and sweatpants (Hans, 2026-12-24): painted by Gemini. Thea's walking pictures had a low ponytail and her
  working ones the usual high one, so tools/same_hair.py puts the usual hair on them (run it after packing that sheet
  again). The sage and rust hoodies are the same painting, recoloured: `dye` in data/outfits.lua.
- The other steps (Hans, 2026-12-24): both painted steps came out the same, so src/second_step.lua makes the missing
  ones each time something is put on (a few ms on a PC): the painted step's top half, unmoved, on the wind-up's
  open legs, and the painted run's top half on the legs of "grip". The steps go in a third row of "base.worn" only, and
  are found as pictures 10 and 11 of the front and back rows (`second.quads`). A fourth row (`second.swing`, pictures 12
  to 15) is the walk itself, because Hans couldn't see left, right in it (2026-12-25): step with the arms apart, back
  foot lifted through, other step with the arms crossing over, other foot lifted. The arms and the lifted leg are
  bent out of the same pictures, and what she holds moves with her hand. The run is run, step, other run, other step. Works for every outfit, haircut and hat with no new
  paintings. `closeAnkles` there also draws the boots up to the cuffs of overalls and dresses, where a crack
  showed. Test: tests/second_step.lua.
- Leo is about 8% taller than Thea (`size` in data/heroes.lua); pages that show them big multiply by the same difference.
- Known gap: zoomed far in, some edges between pieces are a little dotted.
- Hats (Hans, 2026-12-23): six of Hans's Gemini hats (art_raw/hats/), fitted by tools/fit_hats.py. Each was placed by
  hand on the standing picture; the tool finds how the head moved and tilted in every other pose and moves the hat
  with it, so one painting does all 16 pictures per hero. `<hero>_<hat>_cut.png` takes away the hair that is under
  the hat (all of Thea's ponytail for the trapper hat). The inside of a brim only shows beside the head, never over it
  (Hans; INSIDE in the tool says where it starts). With a hat on, "base.worn" has 16 more pixels at the top of each picture (withHatRoom in src/sprites.lua).
  Any hat goes with any clothes, also ones worn whole. All six have painted backs too
  (art_raw/hats/<hat>_back.png, facing up-right, level; their size and spot are in BACKS in the tool).
  Hans's rules: hats small, low, eyes clear; Thea's ponytail is tucked up inside every hat;
  only the fringe and the hair by the neck show. (That's for the high ponytail; see haircuts below.)
- Haircuts (Hans, 2026-12-23): Thea has high ponytail (as painted), low ponytail, braid, bob and pixie; Leo short,
  side part and curls. Free in the mirror's Hair tab and on the New Game page ("Cut"). List: data/looks.lua `style`; saved as
  look.style (optional, so save.VERSION stayed the same).
  The heroes' heads are one drawing in every outfit, so tools/fit_hair.py cuts the head out of each chest-up painting
  (art_raw/hair/) and lays it over every pose: assets/sprites/painted/hair/<hero>_<cut>.png, a `_cut.png` that takes the old
  head away, and a colour mask in assets/sprites/masks/hair/. The low ponytail and braid have `_run` paintings that stream
  out in the running picture. SIZE and EDGE in the tool say how big and where.
  Then tools/fit_hats.py makes hats/<hero>_<cut>_<hat>.png for every haircut: low hair hangs out under the hat.
  data/head_spots.lua (tools/head_spots.py) says how far each outfit's head is from the everyday one's in each pose (up to
  11 pixels with arms raised, from behind); sprites.wear moves hair and hats by that. Clothes with `ownHair` (Hmong
  clothes, headband painted on) keep the painted hair.
  After changing an outfit: head_spots.py, fit_hair.py, fit_hats.py, in that order.
- Not built: jewellery (Hans: later).
- Buy at the general store: a heading per kind, L / R jumps between them. Test: luajit tests/hero.lua, tests/mirror.lua.

### The mirror at home (Hans, 2026-12-23)
- Upstairs, the dresser beside the bed (q in the house_up region, with an oval looking glass drawn over
  it by src/furniture.lua) opens src/mirror.lua: the clothes the hero owns and that fit, beside a big
  mirror, one kind at a time (L / R). Moving tries them on, A wears one or takes an accessory off, B
  closes and keeps what's on, Left / Right turns around. Buying is still only at the general store.
- Test: luajit tests/mirror.lua.

### Holding tools, and push tools (2026-12-22)
- Tools are drawn just before the hero (src/player.lua drawHeld), at her hand in each picture
  (`hands` in data/painted.lua), so she grips the handle and the tool is beside her, not across
  her front (Hans). data/held_tools.lua has the grip, size and angles, for carrying and working.
  Both heroes' pictures are empty-handed in every outfit (above); one without a pose uses its "work" one. The garden fork
  is painted (tools/make_push_tools.py --fork); the bigger can has its own icon but the usual can in her hand.
- Push tools: push mower, wheel hoe, push seeder (data/tools.lua `row = 3`). One push does the tile
  she faces and the next two straight ahead (farm.rowFrom), each its own farm.apply message; each
  extra tile costs half the energy (farming.rowEffort). They stop at anything they can't do. The
  mower can't cut meadows; the seeder needs loose soil or a bed. Craft them, or buy them at the
  hardware store; they wait on the tool rack. If she carries one, it's picked before the hand tool.
  Pictures: Hans's Gemini painting, packed by tools/make_push_tools.py; the garden fork is still a stand-in.
  The broadfork is carried upright, tines just off the ground (Hans, 2026-12-22). The broadfork has its own pictures
  (tools/make_broadfork.py: carried, half in, all in; front and back). From the front she has a `grip` picture,
  a fist round each handle and a boot on the crossbar, with a second picture (`grip_front_over`) drawn on top of
  the fork (tools/pack_hero_looks.py cuts it from the painted grip). She tips back `lean` degrees with it, and `flip` turns a picture over so its blade cuts downward (the axe).
- Garden fork (Dad's, from the shed): lifting ripe carrots and onions (`root = true` in
  data/crops.lua) with it gives farming.forkBonus more. It doesn't work the soil: that's the broadfork.
- The tool bar shows at most 8 tools and slides along. Test: tests/sim.lua, tests/hero.lua.

### Companion trial (testing only)
- Pause menu (Select, or Escape on a keyboard), then Companion trial.
  Left rings the bell to summon or recall a scarf-wearing fox. It pounces automatically.
  Right guards against one rush, B dodges. When the raccoon tires, A throws the lasso,
  Right knocks it out and Down scares it off. Before battle, A offers berries.
- The trial lives in src/companion_trial.lua. Leaving goes back to the pause menu
  and discards the encounter. The fox is still the old pixel one: there is no painted fox yet.
  Farm wildlife, crates and saves are unchanged. Run tests/companion_trial.lua with Lua.

### Roaming wildlife
- North Woods has cottontails and raccoons. Heron Marsh has a territorial Canada goose
  and a raccoon. Cedar Hollow has a cottontail and sometimes a raccoon (75%).
  Sandbar Point has a goose and sometimes a cottontail (60%). These are trial rates.
  Enter by road or use Pause > Test scenes (stops three through six, in that order).
  Pause > Change season (testing) moves the date on a season (day.skipSeason; the day number stays).
  Daily placement uses local terrain and shoreline rules. Re-entry restores the same
  home tiles with fresh behaviour. No extra save data or global random rolls.
- data/wildlife.lua sets habitat patches, warning times and ranges. src/wildlife.lua builds
  short connected routes on arrival, sleeps distant visitors and drops them on exit.
  src/wildlife_draw.lua submits them to the normal depth sort.
- In winter the marsh goose joins the sandbar flock. Geese rest after dusk,
  raccoons around midday and cottontails on hot afternoons. Rain quiets land
  animals and snow quiets everyone. Autumn feeding takes three seconds.
- src/shiny.lua rolls once per patch and day (1 in 48). A clear view within
  four tiles adds the colour to Out and about via the field guide. No fight
  needed. Only the raccoon can come home. Save v6 keeps its coat as well
  as its nickname. Run tests/ecology.lua for seasonal and collection checks.
- src/wildlife_senses.lua checks tree cover outside each animal's hearing radius.
  Fleeing and pursuing animals look up to four steps ahead around obstacles.
  The goose shows a shrinking warning bar, then pursues the last known position
  for up to 0.65 seconds after losing sight inside its territory.
- Move close to startle a rabbit or raccoon. Back off during the goose warning to
  avoid pursuit. Leave its territory and it walks home. The goose cannot be captured.
  Farm raids and training still use src/raccoon.lua and src/critters.lua.
- Run tests/wildlife_senses.lua, tests/habitats.lua, tests/wildlife.lua and tests/wildlife_draw.lua with Lua 5.1.

### Companion bell and bond
- Pet a companion at level 5 to see it grow up. Rescued raccoons start Grown.
  At level 20 and five hearts, pet again to unlock Grand. Pause > Companion
  bell > L (Q) switches looks outside combat. Journal > Animals shows the hint.
  These are cosmetic changes only (src/stages.lua, data/companion_skills.lua).
- Save v10 stores stage and look by animal ID. Older saves keep their earned
  stage with Grand waiting for the player to choose. A new save remembers a
  pending pet even if a fight just raised the animal's level.
- Optional sheets in assets/sprites/painted/ use the cottontail pose order.
  Use barn_cat, cottontail, red_fox or rescue_raccoon followed by _young.png
  (except raccoon), _grown.png (cat and fox only) or _grand.png. Pack three
  columns and two rows on 48 px squares, up to 96 px for Grand. Feet are centred
  two pixels above the bottom. Missing sheets fall back to the current art.
- The bell shows personality. Journal > Animals explains its effect, natural
  talent and occasional gift. A tired raccoon reveals its personality at lasso
  range. Its home patch and day determine the profile independently of colour.
  New farms roll their starters once. Save v9 stores named keys on each animal.
  Older saves use species defaults without a rare gift (data/personalities.lua).
- Strength, agility and resilience feed the existing growth formulas. The
  stamina talent adds one from level two. Rare gifts occur on 1 in 8 rolls.
  Keen nose extends clear sightings from four to six tiles. Second wind gives
  back two stamina once per encounter at half stamina or less. See tests/personalities.lua.
- Select a tame animal and press R (E on a keyboard) to name it. Pick letters with the direction pad and A, erase with L, finish with R or cancel with B. On a keyboard, type and press Enter. Clear then Done restores the species label. The usual farm save keeps up to 12 characters per animal. Older saves start with no nicknames.
- Pause > Companion bell. Choose a pet with Up/Down and press A to call or send home.
  The barn cat starts at two hearts. The cottontail and fox qualify through existing
  farm trust. A red scarf marks a bonded animal. The test build now includes all three.
- One travelling companion. The cat retains its old automatic routine until the first
  bell choice. A recall keeps everyone home. On the county map the companion follows
  Thea's recent steps. Indoors it waits off screen. Bond never decays.
- Twenty points per heart. Existing tame animals start at 40. A daily pet, lesson
  and 20 tiles walked together each add five (six for playful companions), up to 100. Farm skills stay separate.
  Animal saves store daily credit, bond and bell choice. 
- Run tests/companions.lua. Future moves are proposed in docs/companion_skills.md.

### Animals: pets, taming, jobs and catching
- The cursor is thin and glides; animals are targeted only in front of Thea, and pets follow
  data/animals.lua "pet" (home = wander the farm, combat = come to Thea's side after a sweep
  at a wild animal, outside = follow; the open world isn't built yet). Face the cat to pet
  her.
- Taming (src/critters.lua, data/animals.lua): barn cat (tame, follows), cottontail (day),
  red fox (dusk). A = offer a carrot (trust) or pet; B = a gentle sweep that tires a wild
  animal; a resting one trusts food 3x. Nobody gets hurt. Saves v3 store trust by animal ID.
- Tame animals have farm jobs (data/animals.lua "job", critters.morningJobs / nightGuard):
  the cottontail nibbles tall grass each morning, the fox guards against the raccoon some
  nights.
- Catching (data/catching.lua, src/catching.lua; sizes in data/animals.lua and
  data/insects.lua): craft a bug net and a crate. B = wildlife button: net a bug (look, let
  go), crate a resting animal or the nibbling raccoon. A at the gate lets it go (away 3
  nights); A on the farm makes it a resident (wild, stays). Lasso (large animals) and birds
  aren't built yet.

### Places, the village and travel
- Outside world (Hans, 2026-12-05): places are bands of rows in one grid (src/map.lua
  map.regions, built by addBand from the FARM, HOUSE and VILLAGE tables, with "n" gaps;
  never type row numbers, use map.regions[...].first; village spots in data/villagers.lua
  count from its top row).
- The gap in the farm's top fence (map.farmExit, Hans 2026-12-07; moved beside the house,
  cols 11-12, 2026-12-08; the farm's south edge is a sandy bank on the lake,
  regions.farm.shore) and the village road (Z) zoom out to the area map (src/overworld.lua,
  data/overworld.lua, drawn at half size); stepping on F or V zooms in (main.lua "travel",
  state.scene).
- The village, Bramblewick ("the Wick"; data/village.lua, 131x92 tiles since 2026-12-15,
  grown to Thea's scale by tools/grow_town.py) is a harbour town, dense downtown thinning to
  the edges: named buildings are digits (0 = the tenth), other buildings "&"
  (data/village.lua "more", found by top-left tile); each building is one connected patch
  (map.buildingAt). Village hills are data ("hills", "lift"); buildings stand on levelled
  ground (b.height).
- Villagers walk by flow fields (src/villagers.lua fieldTo, one new field a frame);
  "townsfolk" just say hello.
- Gemini's townspeople and town props: tools/pack_town.py. Lore names: peninsula Harrowmere,
  city Port Aldery; no real place names.

### Animal sheets
- The barn cat uses ChatGPT's two-way sheet (barn_cat.png, made by
  tools/sprites_chatgpt/barn_cat.py; data/animals.lua "sheet"); the cottontail and fox use
  ChatGPT's sheets too.

### Crops and the backpack
- Crops: Hans's market list is data in data/crops.lua (real data and the conversion in
  docs/crops.md); the backpack (X, src/backpack.lua: Bag, Seeds, Craft pockets in a grid; L
  / R change pocket) picks the seed, and the seed pouch plants any crop (stand-in pictures
  in crops.png).
- Crop habits (src/farm.lua): frost kills tender crops (farm.apply "frost" in wakeUp);
  seasonFit slows warm crops in spring/autumn and cool ones in summer; "repeat" crops regrow
  after picking (plot.picks); squash spreads vines into empty neighbours (plot.vineOf/vines,
  crops_vine.png; since 2026-12-23 drawn with the painted squash in flower). Not built yet: bolting, tall corn or blocks.
- Good Neighbours needs Observation 2 and Intelligence 2. Testing mode grants it.
  Each morning after frost, crops check the four shared edges for the helper in
  data/good_neighbours.lua. A ladybug means one extra per pick until the crop
  is removed. The Garden page explains a pairing once both crops are known.
- Each morning outside winter a rotating third of unmulched, still-growing
  crops on packed or grassy soil can get weeds. Growth runs at 75% until B
  pulls them. Pulling costs no energy. Mulch prevents new weeds. Loose soil
  and raked beds stay clear. Tune the interval and multiplier in data/farming.lua.
- Save v20 keeps each crop’s pest and the first ladybug rescue. From day six, up to two
  growing crops get pests each morning outside winter. A picks caterpillars. The can
  washes off aphids, rain does not. A flowering cut flower within three tiles brings
  ladybugs the following morning. A future net cover can set blocksCaterpillars.
  Weed-only marks share one frame so both pest marks fit the original atlas.
- Save v19 records the family at the first food, flower or seed harvest. Repeating
  it slows growth by 15% with no yield loss. Finished compost replaces the penalty
  with its usual 25% boost. Changing family or resting over winter clears fatigue.
  Lively beds sometimes show a worm during digging or raking. See tests/soil_memory.lua.
- Save v16 remembers trellises. Craft with two wood and one fibre. Place
  from the bag on empty ground or sprouts, then B lifts an empty support.
  Tomatoes and snow peas give one extra per pick. The trellis uses the
  spare fourth-row frame in garden.marks and stays after a crop is gone.
- Save v15 keeps a single compost bin and composted plots. Craft with six wood,
  A adds available scraps and fibre up to four and two. B moves an empty bin.
  Five non-winter mornings give four portions. Spread from the bag for 25%
  faster growth through all picks of one crop. Pulled weeds give one scrap.
- Save v14 adds ribbon (mornings left, zero when ready, absent on older farms).
  Seed Saver lets B mark ripe beans, peas, tomatoes and peppers after wildlife
  and weeds. A picks food early or gathers six seeds after three mornings,
  ending the plant. The picked-food recipe still gives two seeds.
- Save v13 remembers helped and weeds per plot. Older farms start clear until
  the next morning. The ladybug and weeds are one small sheet made when the
  game starts (src/garden_marks.lua), kept in the shared picture beside the crops, so
  marked crops are still drawn in groups (src/stills.lua). Shooing an animal comes before
  weeding when both are in reach.

### Cut flowers (2026-12-22)
- First version (Hans): one 4x2 bed by the farm stand (data/testing.lua flowerBed, "h" tiles in
  farm.tmx and tools/farm_layout.py), and three crops: base.shasta_daisy, base.black_eyed_susan,
  base.new_england_aster. They're ordinary crops with a "flower" field (data/crops.lua): it names
  their painted pictures and keeps the raccoon away (farm.cropPlots). They also grow in any bed.
- Pictures: the blooms are the meadow's base.wildflowers; the sprout and leaves borrow the carrot's
  and cilantro's until they're painted. sprites.drawProduce draws any crop's ripe icon: use it
  instead of cropsImage. Test: luajit tests/flowers.lua. Not built: more flower beds, bouquets, seed farming.

### Selling and buying
- Selling and buying (src/market.lua, data/market.lua): S = farm stand (honour box, sells
  overnight), Q = mailbox (seed catalogue, packets arrive next morning). Seeds are bag items
  ("base.tomato_seeds") and run out. Saves v4 add money, stand, orders and mail.

### Seedlings and customer memories (2026-12-22)
- data/seedlings.lua (numbers and words), src/seedlings.lua (rules). Hans: at his real market he and
  his customers ask each other how a seedling is doing.
- The potting bench (";" in the greenhouse) holds 2 trays: 6 seeds, 3 nights, 6 seedlings. Six crops
  that growers really transplant. A seedling is a bag item, "base.tomato_seedling", and one of
  data/market.lua's goods, so the stand, the wheelbarrow and the market treat it like honey.
- The seed pouch plants seedlings of the chosen crop before seeds; they start 35% grown.
- They only sell in their planting seasons (seedlings.wanted); otherwise they wait on the stand.
  The stand puts out one pot per press, so some can be kept for planting.
- seedlings.bought = the memory, one per villager ID. At the stand up to two of the named villagers
  buy each night (a note in the honour box says who). At the market it's the townsperson the
  customer is drawn as. After 2, 5 and 9 days "Talk to" becomes "Ask about the tomato"
  (villagers.talk's news). If winter comes before the harvest, the frost gets it. Then they can buy again.
- Saved as "seedlings"; older saves start with an empty bench (no version bump).
- Testing mode: one night a tray, news every day, a ready tray on the bench and pots on the stand.
- Marguerite, Owen and Paloma mail one vegetable the morning after their harvest conversation.
  Optional seedlings.gifts records survive later purchases and reloads. Arrival sets the picking
  day. A late gift can become scraps. The next chat includes one answer from the player.
  See tests/seedling_gifts.lua. No gifts for frost losses or unnamed market customers.
- Not built: watering or losing trays, flower seedlings. Pictures are the old young-plant sprites.
  Test: tests/seedlings.lua.

### Raccoon deterrents
- Raccoon deterrents (data/deterrents.lua, src/deterrents.lua): a craftable scarecrow (kind
  "sight") guards crops within 3 tiles, a wind chime ("sound", as good as new on windy days)
  2. Each wears off in its spot (full for a few nights, gone after about a week) unless it's
  moved, and each pest (data/animals.lua "pest": learn nights per kind, forget per night)
  gets used to a whole kind after many nights, so the player swaps kinds. Saved as a list
  with the day each was set down, plus "usedTo" by animal ID and kind (no version bump
  needed).

### Things around town (2026-12-23)
- Hans: no storybook ("painterly") buildings in town, and the details should be solid things of their own.
- data/town_things.lua lists the loose barrels, crates, planters, café tables and fish traps ("list"), how
  much ground each kind covers ("kinds"), the market stalls' real size ("stall"), and what sticks out of the
  building pictures ("painted": porches, lean-tos, shop displays; village only). src/map.lua turns them all
  into walls with map.addSolid; src/town_things.lua draws the loose ones. To add one: a line in "list", then
  luajit tests/town_things.lua (every villager's spot, the market line and every door must stay clear).
- Market stalls (Gemini batch 14): 2 x 2 tiles, "!" on the map is the front corner. data/farmers_market.lua
  "tables" says which picture stands where; fm.stallPose picks stocked (Fivesday mornings), closed or snowy.
  A seller walks to their "stall" spot behind it, then steps in by "stepIn" (src/villagers.lua stepIn),
  because the whole stall is solid.
- The Harbour Street row and the square (Hans: Montreal duplexes and triplexes; attached townhouses on the
  square's northeast and northwest sides, 2026-12-23): data/village.lua "more" with size = { 6, 5 } lets "&"
  buildings touch without counting as one. Homes in them get a room (door = 2 is the tile along the front);
  shops' rooms are in data/interiors.lua. On the square's west side the paintings are mirrored (art_flip, 5 x 6),
  so the fronts face the stalls and the room's door is side = "right". All nine of batch 14's paintings are used.
- tools/make-web.sh leaves out building paintings nothing uses, because the private page has a size limit
  (64 MB for one upload, 32 MB a file).
- The pictures: tools/pack_town_things.py cuts the things out of the shop paintings, takes the ones blocking
  the doors off the apothecary and general store, and trims the town hall. tools/pack_buildings.py would undo
  that cleaning: run pack_town_things.py after it.
- Homes named h_*: tools/make_town_homes.py repaints the post office and the farmhouse. They stand in until
  the new homes (Gemini batch 7) are painted. The old storybook pictures are only in art_raw/buildings now
  (pack_buildings.py would bring them back: don't use them in town).
- Kerb stones (src/kerbs.lua) line every street, sidewalk and square, painted once into the ground picture.

### Villagers and shops
- Shopkeepers stay at their work spots from arrival until the shift ends. They can
  still wander off duty. Owen meets people just east of the market tables.
  tests/schedules.lua follows the five keepers on weekdays and Fivesdays.
- Villagers (data/villagers.lua, src/villagers.lua): four people with daily routines (walk
  in by the road, work spot, square, home at night), A = talk; the first chat of the day
  adds friendship (3 = friendly, 8 = friends), saved by ID. The general store (building 1)
  sells seeds at once (market.buy) while its keeper is in. Villagers: Marguerite, Owen,
  Paloma (was Mei; "was" in data/villagers.lua keeps old saves). Gemini's painted
  townspeople (data/villagers.lua "painted"). They're drawn at `size` on the sheet in data/painted.lua (0.6), so grown-ups
  match Thea and the doors; at the market they stand a step right of their stall.
- The bakery (building 4, 2026-12-22; data/bakery.lua, src/bakery.lua, menu "bakery"): open
  7 to 15, while Ambrose is at work. Sells food (data/meals.lua "baked": never cooked at home)
  and buys carrots, onions, green onions and squash at 1.25 x the stand's price, three bunches a
  day in all (saved as "bakery" = day and bought; missing in older saves, so no new save version).
  His picture (villager "sheet") is Gemini's (tools/pack_batch13.py, which also packs Farida,
  Applewood's apple trees and the new homes' snow); the food icons are stand-ins from
  tools/make_bakery_standins.py.
- The apothecary (village "more", id base.apothecary, 2026-12-23; data/apothecary.lua,
  src/apothecary.lua, menu "apothecary"): open 9 to 17, while Farida is at work. Buys four
  foraged plants, eight a day in all, saved like the bakery's ("apothecary", missing in older
  saves). A keeper's "building" can be a building's id, not only its number. Farida comes in by
  the road from Sweetroot Farm (not on the map yet).
- The hardware store (building 0, data/hardware.lua, market.buyStock) sells materials and
  ready-made crafts dearly, set hours, no keeper yet.

### The Wick's hooligans (2026-12-25)
- Dez and Pim (data/villagers.lua, "townsfolk"): on the green 10 to 1, on the beach by the dock 1 to 8 PM. `later` =
  the lines a townsperson says once a task is done.
- Their task is base.q_hooligans, "Stones in the glass" (data/quests_year.lua): a letter in the third spring (Hans: they've
  grown up, seen the hard work and own up). It works whether or not the frames are mended by then. `reward.mend` mends every
  broken repair of a kind, through farm.apply; two new frames come with it. Before that, the only hint is what Thea says
  when she looks at a broken frame.
- New step fields any task can use: `says` (a person's words on a "talk" step), `early` and `thanks` (for "give").
- Low tunnels and cold frames start in the second year and the poly tunnel in the third (Hans: more advanced
  techniques): `year` in data/recipes.lua (crafting and the
  hardware store) and data/repairs.lua (mending, Dad's list), checked with day.reached. Testing mode doesn't wait.
- Story rule: they broke the glass over the winter and nothing else. They never aim at animals, and they have nothing to
  do with the fire or Thea's parents.
- Pictures: base.hooligans, stand-ins from tools/make_hooligans.sh (Thea and Leo's clothes, other colours).
- Tests: tests/hooligans.lua.

### Playtest rework (2026-12-06)
- Playtest rework (Hans, 2026-12-06): 40 s a game hour at 1x. Shy animals (data/animals.lua
  "shy": the cottontail) bolt when Thea walks close and creep up when she stands still.
- New games start with only the shovel and can (Hans 2026-12-09): the broken garden shed
  (farm building 3, ruin "broken") holds the scythe, rake and axe; the broadfork is a later
  skill (data/tools.lua from, state.learned); the shovel digs farmland over. Fence gaps and
  the old dock start broken (data/repairs.lua, map.brokenAt; mended = farm.rebuilt).
- Farmland (plot.field): broadfork and rake work only on fields; the neighbour's horses
  plough a new field overnight (Thea stakes two opposite corners, priced per tile:
  data/farming.lua plough) (hired at the mailbox, farm.apply "plough"; saved as "plough" in
  the save, older saves treat worked soil as farmland).
- The journal (Start, src/journal.lua: Calendar, Wildlife, People + farm numbers, Notes)
  replaced the calendar menu.
- Tall-grass tufts (sprites.makeGrassTufts, stand-ins) sway, bend away from walkers and
  cover Thea's feet (world_draw addGrassTufts).
- The farm is 120x96 (Hans): drawing loops only look at tiles on screen (world_draw
  findVisible / eachVisiblePlot) to keep the handheld fast.

### Neighbouring farms and wild areas
- Neighbouring farms and wild areas (data/places.lua): Willowbend Farm, Greystone Acres,
  Heron Marsh and Sandbar Point are more bands of rows below the village (map.regions via
  addBand; each has a road out "Z" on its left, map.entryOf). A = look at props
  (places.looks) or knock on their buildings (4-7). Names are suggestions; stand-in boxes;
  nobody lives there yet.

- Four more farms and a rocky shore (2026-12-22, names from the lore doc): Frostgate Vineyard,
  Clover Hill Dairy, Purple Rise Farm (lavender), Bramble Corners (pumpkins and berries) and
  Ironwood Bluffs. A farm's "rows" (data/places.lua) say what its "v" tiles show; painted by
  Gemini (next section). "rocky" = a limestone shore: "." is
  flat rock (ground picture limestone.png, tools/make_mountain_ground.py), stone banks, no cattails.
  A place can have its own words for a letter ("looks"). "f" is now a drawn fence in every place (it
  used to block Thea without showing at Saltwind and Cedar Crossing).
- On the area map each farm and small town shows up to three of its own buildings, painted into the
  town's picture (overworld paintTown, SPOTS, drawSmall). "crop" (data/overworld.lua) puts little
  plants on the fields round a farm; rockyShores turns a stretch of shore to bare rock.
- Test: luajit tests/far_places.lua (walks round every place, and along the roads from home).
- The sea cave (2026-12-23), a place with `cave = true` and no road: Ironwood's `mouth = { col, row, into }` makes a door
  (src/map.lua, `cave = true` on it) and the view zooms through like a room's door. "X" is rock: round a mouth it's
  invisible under the one mouth picture; inside, src/cave.lua draws tall rock behind the floor and low boulders in front.
  A cave has no woods, weather, bugs or night, just a steady dark with `lights` (data/places.lua; day = daylight
  that fades in the evening). Pictures: tools/make_cave.py, from Hans's Gemini paintings (batch 13; the small stones
  from art_raw/rocks/). The mouth is one picture of a whole bluff, with a snowy one for winter; its X tiles in
  data/places.lua follow the rocks' feet, so move both together. Wall pieces are slanted to run along the tiles and
  stand every fourth tile; one with more floor behind it uses the low "_low" picture with a rocky crest. Changing Ironwood's letters means running tools/paint_shore.py again. Checks: tests/cave.lua.
- Rock edges (Hans, 2026-12-23): src/rock_edges.lua lines bare limestone with low ledges, on places with `rocky` or `spring`.
  They're painted into the ground squares (no cost per frame) and only for looks: nobody bumps into them. Only the
  shore's foam moves (none in winter). Stones: rocks.png, "base.rocks" in data/painted.lua, cut from the same Gemini
  sheets as the crags so they match; a long ledge stands along every second tile's edge. An "e" boulder outside a
  fossil shore is one of five rocks, and crags near each other differ (src/cave.lua "shape").
- Climbing (Hans, 2026-12-23): src/climb.lua. A in front of a stepped crag or a broken row (cave.crag shapes 2 and 3)
  takes Thea up in two hops; player.perch holds where she is on it (across, lift) and where she started (home). A push
  hops to the nearest crag that way, or down to open ground; A or B climbs down. SPOTS says where feet stand on each
  picture. Tall crags stay too steep. Behind a crag a faint Thea shows (cave.hidesPlayer). Check: tests/climb.lua.
- Farm tools stay on the farm (Hans, 2026-12-23): map.onFarm(row) is her land and its buildings. Elsewhere
  game.currentTool() has no action, so the bar, planting, chopping and setting things down all go; in towns and on
  neighbours' farms it's "base.hands". In wild places (`wild` in data/places.lua) she holds a tool with `defence`
  (data/tools.lua: shovel, axe, garden fork, broadfork) if she carries one; L / R change it. state.toolIndex is
  kept for home. The net, lasso and crate (B) still travel.
- Shy animals (2026-12-23): data/shy_animals.lua (where, when, what Thea thinks), src/shy_animals.lua. Not catchable, not
  saved: they're back at their first spot each visit. Pictures: tools/pack_shy_animals.py from Gemini's animals. Their
  tasks are in data/quests.lua with `from = "arrive", at = place` (quests.arrive). Checks: tests/shy_animals.lua.
- Painted shores (2026-12-23, Ironwood and Whistling Dunes; what differs is in BEACHES at the top of the tool): tools/paint_shore.py <place> reads the place's map letters and paints
  the whole shore (slim steps, a sand slope with no drop at the water (Hans, 2026-12-23), wet edge, shallows, boulders, tufts) into shore_<place>_<n>.png plus data/shore_<place>.lua.
  Rerun it (about a minute; then again with `winter` for the snowy one) after changing those letters: tests/shore_painting.lua says when. `shorePainting`, `shoreWinter` and `haze` in data/places.lua switch it on;
  Fossil slabs (map letter e) are part of the painting, half buried; stones come from art_raw/ready/beach_stones.png
  (tools/cut_beach_stones.py, Gemini batch 13). No ledge under the water (Hans).
  src/shore_painting.lua lays it into the cached ground squares. About 7 MB of picture memory (the dunes 11), one place at a time.
  The tool works out the place's hills itself, with the same sums as src/map.lua addHills: change both together.
  Mockups to match: /mnt/project-files/thea/references/shore/.
- Swinging (Hans, 2026-12-23: no broom out of nowhere): game.swing() swings whatever she holds (its "_swing" in
  data/held_tools.lua) or waves her arms, for shooing (A, B). In a scuffle X swings at a rushing animal: it stops and
  tires by `defence.tire`; with empty hands it's a clap, which only stops it. src/encounter.lua, tests/encounter.lua.
  Checks: tests/farm_tools.lua.
- Lookout Ridge (2026-12-23), the mountain trail, with the hot spring Hans asked for between the summits. Hills up to 14
  levels ("maxHeight"; src/world_draw.lua tallReach looks further below the view for such tall ground), flat shelves
  cut into them ("levels"), and trails drawn point to point (a plan step's "line", src/place_plan.lua). "X" there is a
  crag (src/cave.lua) or the pool's rim. src/hot_spring.lua: player.soaking while in the water, `rest` = energy per
  second of world time (40 an hour), steam, bench. Only head and shoulders show above cloudy water, always.
  The soaking pictures are Thea's and Leo's own colours: a chosen hair or skin colour isn't applied to them yet.
  Hold X ("sink" in data/controls.lua) to go under to the nose: soaking.png has nine depths across for each view.
  Checks: tests/hot_spring.lua.
- Whistling Dunes (2026-12-22): "dunes = true" makes "r" dune grass on sand that Thea can walk
  through. Sand is now one big painting (ground_world/sand.png, tools/make_mountain_ground.py), here,
  on the beaches and on the area map. The hills are kept gentle.
- Two lighthouses (Hans, 2026-12-22: out on the points, not in town): Lighthouse Point at the far west and
  The East Light past Sandbar Point. Both rooms are in data/interiors.lua; "place" + "number" there puts
  a room in any place, not just the village. A fisherman's cottage took its spot in Bramblewick. Water on
  a place's first row carries on behind it; "wild = true" (data/overworld.lua) keeps fields away.
- Gull Harbour moved to the north shore, west of the dunes (Hans, 2026-12-22). "northShore" = the lake is
  behind its top edge.
- **Big farms (Hans, 2026-12-23: about as big as Thea's, 6 acres):** a tile is about 5 ft, so 6 acres is about
  10,500 tiles. All eight neighbours' farms are this size. A big place has a `plan` in data/places.lua (a size
  and a list of rectangles to paint) instead of `ground`; src/place_plan.lua turns it into rows. Keep places at
  most 131 wide (the village), or the whole grid gets wider. Growing one moves the rows of everything after it
  in PLACE_ORDER. Saved shrubs and sap taps follow by themselves, since saves say where each place started
  (src/plants.lua "starts", version 22); anything new saved by row outside the farm must do the same.
- Next (Hans, 2026-12-22): three towns, each with its own architecture. Cedar Crossing is the second
  (stone and brick, craft workshops: Hans's pick; laid out 2026-12-22 with borrowed pictures, nobody lives
  there yet and its doors only knock), Gull Harbour the third (not grown yet).
  The mountain trail and its hot spring are at square 193, 138 (Lookout Ridge, below).
  Picture: project files, thea/overworld-plan/.

### Farm animals on the neighbours' farms (2026-12-24)
- data/livestock.lua: kinds (picture, speed, what Thea says) and herds (place, count, the field they keep to);
  src/livestock.lua: put out afresh on arrival, amble and stand, only move or draw near Thea; A = say hello.
  They aren't solid and nothing is saved. One painting each (tools/pack_livestock.py), so walking is a small bob.

### Big area map (2026-12-06)
- Shape (Hans, 2026-12-21): 512x384 squares traced from his topographical picture (Prince
  Edward County turned 180 degrees, with made-up mountains). tools/make_area_map.py reads the
  picture's colours into data/area_land.lua (one letter per 2x2 squares: water, dunes, or a
  height in half levels) and prints road routes that keep to gentle ground. The picture is in
  the project files, thea/area-map/. Its labels are wrong and are not used.
- Farm at (170,214) on the bay at the foot of the biggest mountain, Bramblewick at (203,210)
  across the gorge at the bay's head; ten more places in data/overworld.lua, all on roads.
- Made in 16x16 chunks (src/chunks.lua: only 5x5 around Thea kept, two new a frame). Heights
  0 to about 15 per square, drawn 8 px per level through the square corners (overworld
  cornerLift: smooth slopes, no steps). The camera rises with Thea. Up the mountains it goes
  woods, bare rock (k), white tops (w); their ground pictures come from tools/make_mountain_ground.py.
- Gorges (data/overworld.lua gorges): river at the bottom, rock rim beside it. Roads cross on
  bridges at the rim's height (chunks.deck). She can climb every mountain; only water stops her.
- Fog of war (new games know only home and the town, data/overworld.lua known):
  chunks.seen, saved as "explored" (hex per chunk). It's white cloud (Hans, 2026-12-24), src/fog.lua: a
  128x128 picture, one pixel a square, stretched over the land; a square's pixel fades out over 1.4 s
  once the land under it is drawn. Never remake squares for the fade. Drifting puffs (sprites.makeMist,
  overworld drawMist: one sprite batch) on top.
- Rounded outlines (Hans, 2026-12-24: "very square"), src/coast.lua: a mask per kind of thing (land,
  ploughed, hay) is blurred over the squares and drawn where it passes a half. addShore = sand (rock
  beside k squares) with a wet edge, and foam; grass, woods and fields thin out before the water
  (awayFromShore). addFields = the lots, which bend with the land (chunks lotAt). Lone trees: loneTrees;
  boulders and crags: rockOn, painted into one small picture (paintStones). Road bends are curved when
  drawn (roundCorners); the rules still use the straight squares.
- Roads: the squares beside one are always land (chunks besideRoad), so only rivers and gorges get bridges.
- The clock runs data/overworld.lua "clock" (2) times faster there. Running is player.runWith, shared with the farm.
- The peninsula only (Hans, 2026-12-21): the mainland is traced as lake (make_area_map.py
  peninsula_only). The highway ends at a broken bridge nobody can cross (data/overworld.lua
  brokenBridge), just south of Cedar Crossing.
- Rivers with soft banks can be added in data/overworld.lua waters (lines of {col,row,width}; none now). Water is its own
  untextured mesh in palette blues. Thea comes out of a place on the middle of its north side
  if a road is there.
- Saves from before version 5 lose their explored fog (it belonged to the old shape).
- Buildings are numbered within their own region (map.buildingAt; building.def).

- Speed (Hans, 2026-12-22): each square's triangles, water and trees are made once (overworld
  makeSquare) and kept in "squares"; moving the view only gathers them into the meshes again.
  chunks.lifted lists the squares that came out of the fog, so only those, and deep fog
  beside them, are made again. Road ribbons are kept per step the same way. If something new changes how a square
  looks (not season or fog), drop it from "squares". The little town's buildings are painted into
  one 1024x1024 picture (paintTown), again each season.
- The farm's ground (src/world_draw.lua "pile"): tiles are piled up and drawn many at a time. Call
  pile.flush() before drawing anything else inside drawGround or drawGroundLayer, or it lands
  underneath. eachVisiblePlot gives only plots really on screen (vis.x0..y1), not the whole diamond.

### Tasks (2026-12-08)
- Tasks (Hans, 2026-12-08): the first spring as 12 tasks (data/quests.lua, src/quests.lua):
  main.lua reports what Thea does with quests.event(kind, what, n, where); letters and asks
  show as a page (src/letter.lua, state.menu "letter"); the journal's first page is "To do".
  Saved by task ID ("quests"). Test: luajit tests/quests.lua.
- The rest of the year (Hans, 2026-12-23; written by Gemini): 39 tasks in data/quests_year.lua, which
  data/quests.lua adds to its list. season + seasonDay (and year = 2 for the second spring) say when one
  may come along; the date comes from quests.hooks.date. They come at least 3 days apart (SEASON_GAP in
  src/quests.lua, saved as each task's "day"), and a missed one waits for next year.
- A step with last = true ("tell Paloma") only counts when the others are done. At most one "give" step
  in a task. quests.talk hands over whatever is ready first, then new asks, then reminders.
- Testing mode skips the story, so season tasks don't wait for the Spring Supper there, and their pages
  do pop up: Change season in the pause menu, then sleep.
- Thoughts about things in one place: data/place_looks.lua, added to each place's "looks" by data/places.lua.
- Notice board (data/requests.lua, src/requests.lua): the first spring's notes are picked by hand; after
  that they take turns down the list, except in winter.
- Written but not in the game: season, weather and market-day lines, friendship tasks, Thea's own
  thoughts, and lines for five new neighbours. They need code first.

### Cold frames and tunnels to build (2026-12-22)
- data/covers.lua lists them; recipes and the hardware store use the same IDs (base.cold_frame,
  base.tunnel). One tile each, saved on the plot as plot.cover. farm.apply does "cover" and
  "uncover". farm.underCover(plot) is true for these and for Mum's mended frames (plot.glass).
- Under cover: no frost, and spring and autumn count as summer. Winter still stops growth.
- Cold frame (bed = true): any open ground, brings a raked bed. On unploughed ground the bed
  goes away with the frame (plot.frameBed). It can't be lifted while something grows in it.
- Low tunnel (base.tunnel, dry = true; first called caterpillar tunnel): over mown ground or crops. Rain can't get in. Neighbouring sections join
  up, along a row or down a column (yard.tunnelShape in src/yard_draw.lua). Thea walks through.
- With more in the bag she carries on to the next tile; B stops. The shovel lifts them.
- Painted, see-through (Gemini, 2026-12-22): base.covers. yard.tunnelPiece picks a low tunnel's
  piece (alone, front, middle, back), mirrored when it runs down a column. They're sorted in
  front of their tile, so the crops show through. The icons are still stand-ins.
- Insect netting (base.insect_net, mesh = true; 2026-12-23): keeps new cabbage caterpillars off. Rain and
  frost get in (warmCover in src/farm.lua). Painted; it joins up like the low tunnel (net_ pieces).
- Poly tunnel (base.poly_tunnel; Hans: "unheated poly tunnels"): walk-in, 7x5 tiles (w, h in
  data/covers.lua). Every plot under it has plot.cover; its back corner also has
  plot.coverCorner, and farm.polyTunnels lists them. The plots inside are ordinary farm plots.
  Ground that was never farmland comes dug over, and goes back to grass when it's taken down.
  farm.polyTunnelProblem says why a spot won't do. Walls are map.setPart strips with a doorway
  in the middle of each end. It always runs the same way (along a row).
- In winter, cool-season crops inside grow at "winter" speed (0.3) and the ground doesn't freeze.
- Drawn in slices (yard.draw putPoly) so things sort properly inside; liftoff.roofs = farm.polyTunnels
  fades the plastic. Shovel: digs over when she's inside, takes the tunnel down from outside.
  putPoly cuts strips out of one painting (poly_tunnel, _winter); inside, only the bare hoops show
  (poly_tunnel_frame).
- Not built: turning a poly tunnel the other way, other sizes, heated greenhouses. Test: tests/covers.lua.

### Gemini batches 8 and 9: vines, lavender, berries and the shore (2026-12-22)
- tools/pack_batch8.py <folder of sheets> (kept in /mnt/project-files/thea/gemini-art/batch8/) makes
  base.farm_rows: grapevines, lavender, raspberries, driftwood and two fossil slabs. "rows" in
  data/places.lua may name a pose for each season; every = 2 is for a picture two tiles long (a vine).
- "fossils = true" on a place turns its "e" boulders into fossil slabs. Only Ironwood Bluffs has it:
  the same letter is a plain boulder at Lookout Hill, the North Woods and Cedar Crossing.
- Cut out but not in the game yet, in art_raw/ready/ (not shipped): the hot spring (summer and winter,
  about 4x4 tiles), its bench and bucket, Thea and Leo soaking, and ten partners
  (standing and mid-step; the last six are partners_new.png and partners_new_step.png). In the soaking
  pictures the water covers the chest (Hans, 2026-12-22). That water is painted into the picture
  (in_water in the script). soaking.png has a row for each view (Thea front, back, Leo front, back, then
  the same with a towel) and nine columns, from shoulders showing down to the nose; front and back sit
  equally high and the water's surface is always at row 54, so the game sinks a hero by picking a frame.
- (The lean-to shed cut by the same script was replaced by the open workshop on 2026-12-24, see
  "The open workshop".) drawStructure in src/world_draw.lua uses a structure's "_winter" picture in
  winter if data/structure_art.lua has one.

### Gemini batches 10 and 12: buildings (2026-12-22)
- tools/pack_batch10.py cuts both. Batch 10 is Cedar Crossing's six buildings ("c_" names in
  data/building_art.lua and building_base.lua), summer and winter; spring and autumn use the summer one.
  Only the inn still borrows Bramblewick's general store.
- Batch 12 is six homes in other building styles (Chinese, Japanese, Swedish, Alpine, Basque, Lebanese),
  summer only until batch 13 is painted (its winter sheet). Names start with "w_". Places (Hans, 2026-12-22):
  Chinese = the noodle house on Mill Lane in Bramblewick (data/village.lua "more"), Alpine = Willowbend,
  Lebanese = Applewood, Basque = Clover Hill, Swedish = Saltwind (data/places.lua, in place of the
  borrowed main houses). The Japanese one waits in art_raw/ready/w_japanese.png for Kaito's stables;
  take it out of WAITING in the script to use it. All five are closed: nobody lives there yet.

### See-through greenhouses and Gemini's small farm things (2026-12-22)
- src/glass_rooms.lua: a greenhouse with look.glass shows its real room behind the glass, so when
  the roof lifts off only the glass fades. The room is painted once into a picture and again only
  after a change indoors (farm.roomVersion), a new day or season, or a visit by Thea. Mum's and
  the community greenhouse use the same painting, so both are 5x6 tiles with the door on the front.
  world.aroundGlass draws the painting 6 px outside the footprint, so the room's walls sit inside.
- Evening light: main.lua drawLifted shares the dark wash between the outside and the room, so
  nothing jumps at night when a roof lifts.
- tools/pack_see_through.py <folder of sheets> cuts the sheets and works out how clear the glass is
  from its distance to the grey background; then run tools/pack_buildings.py.
  It also brings the poly tunnel and greenhouses down (lower, TUNNEL_HEIGHT, GREENHOUSE_HEIGHT), since
  Gemini painted their doors two to three times Thea's height. Copy the corners it prints into
  data/building_base.lua.
- base.farm_things: bee hotel, wind chime, signposts, gatepost, stake and canoe, drawn with
  world.farmThing. The plain boxes are the fall-back when a picture is missing.
- tools/r36/estimate.sh can't judge the room picture: this kind of machine has no graphics chip, so
  its one big canvas looks slow there.

### Skills and the run-down farm (2026-12-22)
- Numbers in data/stats.lua, rules in src/stats.lua. Seven stats, 0 to 10. New Game asks for
  the hero's old city job after the hero page (src/job_page.lua): 5 starting points, plus 3
  free (30 in testing mode, which skips the title and so has no job).
- Every quests.event also calls stats.event through quests.hooks.did; main.lua adds "chop",
  "chat", "feed", "train", "crate", "forage", "clear" and "repair". Experience per kind is in
  data.xp (default 1, 0 for things that could be repeated for free).
- Skills are never saved: ask stats.has("base.tinkerer"). Thea's levels have no number on
  screen, so they can't be mixed up with companion levels (src/growth.lua).
- Helpers to use instead of the raw numbers: stats.energyMax(), stats.energyCost(n),
  stats.wakeHour(), stats.shopPrice(price) (town shops only, not the mail).
- Clutter (data/clutter.lua, src/clutter.lua): boards, tins and rubble in the same spots on
  every new farm; farm.apply "clear", saved as farm.cleared. Older saves start tidy.
- Repairs (data/repairs.lua, src/repairs.lua): repairs.target says what A does;
  farm.apply "rebuild" mends. The pump fills the can. A cold frame is a bed safe from frost
  (plot.glass, worked out from farm.rebuilt). Each mended fence gap keeps the raccoon away 6%
  of nights (repairs.fenceHolds). farm.standingOn(plot) = something is in the way.
- Journal pages Skills and Fix-it list (the list is found in the first box sorted).
- Hardware store paint tins include a brush. Choose Hold in the bag, face
  the mended pump and press A. B puts the tin away. Save v11 keeps colours
  by object ID. The pump defaults to green and caches each colour separately.
- Stand-in boxes drawn by src/yard_draw.lua, one baked picture per kind.
- Not built: porch steps, barn and greenhouse repairs, running, the skills at stat 6.
- Test: luajit tests/stats.lua.

### North Woods (2026-12-08)
- North Woods (Hans, 2026-12-08, grown to 72x56 with hills up to 12 levels 2026-12-09;
  data/places.lua base.north_woods): the first wild area with real height, on the area map
  (N, a lane north from home's gate; chunks.lua draws woods round it). Its road out (Z) is
  on the west side between gateposts, with a signpost (places "sign").
- Hills are data ({col,row,reach,height}, map.groundHeight; smooth mounds, flatten near
  water); "lift" draws them taller, "ring" deepens the woods drawn around it. Wild hills
  shade per corner (no facets).
- Creeks and ponds get rounded banks (water pools under each tile, drawGroundLayer).
- Wildlife spots are looks (places.looks; a table can vary by morning/evening/night/winter).
  No animals walk there yet.

### Farm reshape, indoor places and ruins (2026-12-08)
- Farm reshape (Hans, 2026-12-08): wavy lake shore; farm hills are data (data/terrain.lua
  "hills", "lift", "shade"; map.addHills like the woods); a plot's height is digging/piling
  on top of them (farm.heightAt; ponds only where the ground is low).
- Forest ring trees have sizes (forestTrees "scale"; smaller on the right and bottom, which
  stand in front).
- Indoor places are regions with indoors = true (house, barn, greenhouse); each farm "D"
  pairs with its room's "E" (map.doors, map.doorAt; buildings say inside = "barn");
  map.rooms per room.
- Farm buildings can start as ruins (places.lua "ruin"; farm.isRuined, farm.apply "rebuild",
  saved "rebuilt"): the barn starts burnt, a stand-in foundation drawn by drawRuin until
  there's a painting.

### The farm's layout (2026-12-22)
- Hans: the farm should match the painting used for training (art_raw/refs/farmstead_target.png),
  scale included. Thea is 86 px tall there and about 34 in the game, so 1 painting pixel = 0.4
  game pixels. tools/farm_layout.py turns painting points into tiles and wrote
  data/maps/farm.tmx; "overwrite" throws away later Tiled edits.
- The house (6x6), barn (7x6) and greenhouse (5x6) are bigger than the painted ones, so each
  has a usable room at Thea's size when its roof lifts off. They grow up the screen, away from the yard. The barn's pen stands where the
  painting has the hen house. There is no hen house, sheep or pond dock yet.
- Columns 43-53, rows 8-19 (east of the lane) are level, open grass, kept for the greenhouses,
  tunnels and cold frames Thea will build (Hans, 2026-12-21).
- Places that must follow the map: data/repairs.lua, data/farmhouse.lua outside (door, porch,
  chimney), data/terrain.lua start (ponds), data/plants.lua places.farm, data/cutscenes.lua
  intro, data/testing.lua startAt, BEE_YARD in main.lua.
- Not where it was painted (Hans drew the line, 2026-12-22): the house, garden shed (cols 24-26, rows
  26-29) and greenhouse (cols 22-26, rows 34-39, door 24,39) have their right-hand walls on one line,
  the right edge of column 26 (six tiles from house to shed, four from shed to greenhouse since the shed grew,
  2026-12-24). Keep that line and those gaps when anything moves.
  The tool rack is under the shed's roof.
- Moved 2026-12-25 (Hans's opening play, save version 32; src/farm_move.lua MOVED_32 makes room in old saves):
  the barn and its pen are in the field east of the gate, beyond the open ground (pen cols 55-64, rows 8-16;
  barn 56-62 x 9-14, door 59,14; pen gate 59-60,16), with a path down cols 59-60 and along row 20 to the lane.
  Farm stand 38,2 and mailbox 41,2, either side of the gate (letters S and Q). Mum and Dad's stones 6-7,6 in the
  far top corner. Mum's cellar 16-17 x 16-17 (door tile 17,17), up and left of the house; a
  cellar already found on the old mound moves with its tiles (moveFamilyCellar). Mum's fenced garden is
  straight down the screen from the front door: fence cols 29-35, rows 25-31, beds 30-34 x 26-30, way in at
  32,25 with a path up col 32 to the house path (data/farm_finds.lua garden). The open rows that stood there
  are now unfenced beds at 14-18 x 27-31, where her garden was; swapGarden swaps the two in old saves.
  A new farm has Mum's walking onions (30,27-29) and Dad's sunchokes (41-42 x 23-24), two crops with no
  seeds to buy, painted like green onions and black-eyed Susans for now (data/crops.lua "looks"). Bees fly over the wildflowers
  east of the lane (BEE_YARD 45,22). The garden shed is open from the start (no ruin in data/places.lua;
  farm.rebuilt["base.garden_shed"] is always true until the opening's own "has tools" flag replaces it).
- The garden shed is an open workshop since 2026-12-24: see "The open workshop".
- 120 x 96 tiles since 2026-12-22 (Hans: "much much bigger"), four times the land. The yard kept its
  tile numbers in the top left part; the new land is to the east and south: grassed-over fields, cart
  tracks (columns 27, 62, 98; rows 24-25, 58), groves (add_woods), two thick forests (FORESTS, add_forest: no two trunks touch), cattail beds (data/terrain.lua "cattails"), a second pond and the shore
  (add_shore, around row 90, dock at column 27). All made by tools/farm_layout.py.
- To keep it quick: farm.update only looks at worked ground (farm.worked, made again after each
  farm.apply), rain only wets worked ground, and a save leaves out wild plots nothing happened to
  (untouched(); farm.grown counts the mornings the grass has grown, so they come back the same).
  On the area map only every fourth farm tree is drawn, twice as big. Junk stays round the old yard.
- Saves from versions 7 to 20: farmMove moves the fenced bed with its crops; anything else of Thea's
  on a tile that's now a building, path or fence goes to the nearest free ground (version 21).
- Older saves: src/farm_move.lua changes the save table before it loads. Crops go to the new
  beds first, then raked and loosened ground, then open grass. Scarecrows, the hive and the
  bee hotel settle near the crops they stood by; taps return to the bag; a booked field is
  paid back. Digging, mounds and chopped trees start fresh.
- Test: luajit tests/farm_move.lua (also floods the farm to check everything can be reached).

### Farmers market (2026-12-09)
- Save v17 adds a single outdoor cold cellar (8 wood, 6 stone). A moves one vegetable at a time, oldest first. B moves the empty cellar. Only bag contents count for sales, tasks and cooking. Each cold night uses 1/keeps of a batch, each warm night 1/keepsOut. The market keeps mixed batches separate inside a sale unit. See tests/cellar.lua.
- Fivesday farmers market (Hans, 2026-12-09; docs/design.md 5a): days have weekday names
  (day.weekday; see "Calendar"). src/freshness.lua keeps the day each picked crop was
  picked beside the bag (synced, oldest used first; data/crops.lua "keeps"); spoiled produce
  becomes base.compost each morning. src/farmers_market.lua + data/farmers_market.lua:
  wheelbarrow (recipe, loaded at the farm stand), Thea's stall at the green's table (44,24),
  customers who line up (drawn like townsfolk), reputation; vendors follow
  data/villagers.lua "marketDay". Saved as "freshness" and "farmersMarket". Test: luajit
  tests/market.lua.
- The market already runs without Thea (Hans, 2026-12-14): five townsfolk vendors with
  "wares" (data/villagers.lua, drawn on their tables by world_draw). Joining is the midyear
  task base.q_market (quests "needs" a running total: market.sold bunches from the stand,
  30); Thea's table is locked until it starts (main.lua marketInvited).

### Hens (2026-12-22)
- Craft one hen coop with eight wood, four fibre and two stone. Set it on
  open ground. At the mailbox, order up to four hens including pending orders.
  They arrive next morning and start laying on subsequent mornings.
- The hens forage near the coop and roost at sunset. Press A to gather
  eggs, then A again to move the coop. B puts it in the bag. While packed,
  the hens and orders wait. Eggs in the nest keep until collected.
- The stand pays $5 for ordinary eggs and $6 for blue eggs. See data/breeds.lua
  for traits and rates, and Journal > Animals for the breeds on this farm.
  Save v12 keeps the coop, breed and individual IDs, laying progress, orders
  and eggs. Older saves start without a coop. Pump colours carry over.
- src/recolour.lua shares the hero's per-frame mask shading. One cached
  picture per breed. The breeds are painted (assets/sprites/painted/hens.png, coop.png); the palette
  stand-ins show only if those files are missing. 

### Beekeeping (2026-12-11)
- Beekeeping (Hans, 2026-12-11; src/bees.lua, data/bees.lua): one crafted hive (recipe
  base.beehive, placed like the bee hotel), a colony ordered at the mailbox in spring/early
  summer, honey from flowers in reach each morning, A takes jars above the bees' winter
  share (+ beeswax). Honey and wax are "goods" (data/market.lua goods join market.crops, so
  the stand and market sell them; sprites.drawProduce draws crops or item icons). Bees near
  a needsBees crop add yield (farm.pollinated, set by main.lua). Saved "bees". Test: luajit
  tests/bees.lua.

### Plants that give food, and the field guide (2026-12-10)
- Trees and shrubs that give food (Hans, 2026-12-10): data/plants.lua lists kinds (nut
  trees, pawpaw, shrubs: what they give and when, in { season, day } windows) and where they
  stand per region (not map letters: map.plantAt; the trees join map.trees). src/plants.lua:
  picking (saved "plants": picked day by "col,row") and sap taps on sugar maples and paper
  birches (base.sap_tap; sap boils into syrup at the stove, data/meals.lua "needs"). Nut
  trees drop nuts as pickups on the farm. Foraged items use icons 101+
  (assets/sprites/forage_icons.png). Freshness covers items with "keeps" too.
- The journal's field guide pages (Garden, Trees and shrubs, Tools; src/field_guide.lua,
  saved "guide") show "? ? ?" until found. Testing mode: allSeasons. Test: luajit
  tests/plants.lua.

### The guided opening (Hans, 2026-12-24)
Changed after Hans's play-test (2026-12-25); where the notes below differ, this wins:
- Empty hands at the start. All hand tools, the can and the seed pouch are `from = "shed"`; the first A at the
  shed's rack (held_tools_context.lua takeShedTools) sets state.learned["base.shed_tools"] and hands over the
  rake, can and seed pouch; the other tools hang there. farm.rebuilt["base.garden_shed"] is always true now (open shed); older saves
  that had cleared it have the tools. Earth and mulch show in the tool bar only while there's some in the bag.
- Nothing picks a tool for the player. game.noteTool only works out which tool the ground needs, for the note.
- Order: q_home (boxes), q_tidy (kind "clear", 5 pieces of clutter; its page leads to spring), q_shed (kinds
  "shed" and "scrub"), q_bed (kinds "pull", "rake", "plant", "water").
- Mum's garden: data/farm_finds.lua `garden` is the box of columns and rows that starts as weeds
  (plot.overgrown, farm_finds.lua overgrow, once per farm: finds.garden). Action "pull" needs no tool and
  leaves loose soil. Saves from before get it only if the first bed wasn't planted.
- Broadfork: `from = "quest"` in data/tools.lua: owned once base.q_broadfork (first summer, data/quests_year.lua)
  has come along, or state.learned["base.broadfork"] (farms that had the shed's tools before this).
- Aiming: held_tools_context.lua `aim`: if the held tool can't do anything on the faced tile, the closest of the
  tiles round her where it can. Never for dig, pile or chop.
- Holes: plot.dry = a hole without water, farm.isSunk = hole or pond, farm.isWater = pond only. plot.under = the
  farmland that comes back when it's filled. "pour" (a full can) or a pond next to it makes it a pond. Bare earth
  off the farmland (farm.isBare) is drawn as a shrinking round patch and is grass after farming.wild.healAfter days.
- Energy: data/farming.lua energyCost; running, planting and fillIn are 0.
- data/opening.lua: bread (kitchen counter, opening.breadOut), lessons (notebook, catalogue; flags in
  farm.finds.thought), catalogue (the page at the kitchen table; menu "catalogue" only shows, mail orders).

- Words and numbers: data/opening.lua. Rules: src/opening.lua. Test: luajit tests/opening.lua.
- Order: q_home (boxes) -> q_shed -> q_bed -> q_wick. The barn cat (q_cat) waits for day 2.
- Thoughts: one entry per task step. She thinks it 2 seconds after the step begins, then after 35, 60 and
  90 seconds with nothing done (gaps). Too tired, tool in the shed, empty can and no seeds have their own words.
  They use think() in main.lua, so they don't fill the journal's Notes.
- The gate: updatePlace in main.lua asks opening.holding(day) at the gap in the top fence and puts her back a
  step. It opens when the "wick" scene plays (opening.scene), or on day openDay whatever is left.
- opening.on is set only by newFarm in a real game and saved as "opening" (nil in older saves: never held).
  The clock runs at opening.clock while it holds.
- A task can have scene = "name" (data/cutscenes.lua): it plays instead of its page, out on the farm, once
  nothing else is being said. indoors = true keeps a page until she's inside. Pages waiting aren't saved, so
  loading part way shows the task's page again (quests.remind).
- After 4 PM the "wick_late" scene plays instead: she'll go in the morning.

### Supper and the first night (Hans, 2026-12-24)
- Task base.q_first_night (data/quests.lua) sits between the first bed and "Meet the Wick". quiet = no page; unless =
  "base.q_wick", so older games already past it never get it.
- While its supper step is open, the farmhouse stove offers "Have supper" (find_target kind "supper"). The screen fades
  (game.fade), game.passHours moves the clock to 7 PM and grows the crops, and she gets 40 energy. Words and numbers:
  data/opening.lua "supper". Waking up reports "supper" and "sleep", so going to bed hungry counts too.

- While the opening holds, the shovel only digs soil over (src/find_target.lua, words in data/opening.lua `dig`): a second
  press on the first bed used to dig a pond in it.
- Lunch: the first time energy drops below 40 during the opening, she finds two pieces of rye bread in her bag
  (data/opening.lua "lunch", given like the spare seeds; remembered as farm.finds.thought.lunch).

### Fish shadows (Hans, 2026-12-24)
- src/fish_shadows.lua, places and numbers in data/fish.lua: eight simple shapes in the farm's lake, five of them seen from the
  dock's one good plank. For looks only; hidden in winter. A hint at fishing, which isn't built.

### Farm finds and memories (Hans, 2026-12-24)
- src/farm_finds.lua, words and places in data/farm_finds.lua. Two fieldstones (A: look, then leave wildflowers once a
  day; they show for 5 days) and brambles over Mum's cellar (need Dad's scythe in hand; 3 energy). Cutting them sets
  farm.cellar with family = true (can't be moved) and bag.built["base.cellar"], so the recipe isn't needed. If the
  player already built a cellar, only Mum's shelf is found. Never say how Mum and Dad died.
- finds.newFarm (called by main.lua resetFarm, never in testing mode) adds the first day's extras: farm.finds.rusty (a
  rusty tool works but swings 1.5 times as long, finds.rustSlow and player.startAction's "slow"; A at the workbench scrubs them one at a time, see "The open workshop"),
  farm.finds.tins (four seed tins, 4 seeds each) and three ripe green onions in the fenced garden (finds.onions keeps
  them out of the "plant 4 seeds" count). A scripted player used all its energy on the first bed and two beds from tins.
- data/farm_memories.lua: 16 areas, each with one thought, the first time she walks in while nothing else is said.
- Saved as farm.finds (optional, no new save version). A farm saved before this has none, and gets neither the finds nor
  the memories, because its player may have built on those tiles.
- opening.explore: new ground (8x8 tiles) holds back the tutorial's reminders, but not the first thought of a new step.
- Kitten or puppy (Hans, 2026-12-24): src/pet_page.lua is New Game's last page (hero, job, then "I've always been
  a cat person / dog person": Hans wants it to read as personality, so nothing there gives the animal away). It sets critters.starter,
  "base.barn_cat" or "base.farm_dog"; only that one is on the farm. No save change: critters.loadData sees which of the two
  was saved (neither = the cat). Story text says {pet}; steps that need petting name both animals and need "starter".
  opening.meet says hello the first time she's close. The dog does the cat's things, except its job is the fox's (keeping the
  raccoon away) at the cat's odds. No "grand" painting of the dog yet: the grown one is drawn bigger. Testing mode has the cat.
- Tree shadows are painted into the ground squares, each up to 40 seconds apart, so anything that changes fast shows as
  squares: sunlight() in src/world_draw.lua fades over 2.5 hours, long shadows are fainter, and the woods' are at 0.4.
- The ground in the woods round every outdoor place (src/world_draw.lua pile.woods, 2026-12-24) is the forest floor painting,
  shared across tiles like the ground inside. It runs 8 tiles further north and east than the trees, so no dark corner shows.
- Mum's apron: require("src.mirror").onWorn (set in main.lua) leads to opening.worn, words in data/opening.lua.
- Dad's old overalls (Hans, 2026-12-24; data/opening.lua `clothes`): two tiles into digging the first bed, still in
  her city clothes, she wishes for work clothes, once. Any box sorted after the first three has base.plaid_overalls under its
  usual contents (opening.clothesIn; found early, she never wishes). The shop still sells them to farms without the
  opening. Looks only. Don't give them a `found` line in data/outfits.lua: that would put them in the dresser.
- Mum's cellar covers 2 x 2 tiles (data/farm_finds.lua cellar.spot and also) on the south side of the mound "cellar mound"
  in data/maps/farm.tmx (Hans, 2026-12-24). finds.dugIn tells it from a one-tile cellar in a farm opened before that.
- Something she hasn't the skill for shows only "Look"; the skill's name and numbers are on Dad's list and the skills
  page in the journal (src/repairs.lua, Hans 2026-12-24).
- Paintings: the brambles, Mum's cellar, the posy and the two headstones are in farm_finds.png
  (tools/pack_farm_finds.py, from art_raw/farm_finds/).

### Start screen, save spots and testing mode (2026-12-24)
- src/title.lua lists rows for each page (rowsFor) and says what A does (choose) and where B goes (BACK).
  Play -> three spots -> an empty one goes to the hero and job pages, a used one offers Continue or Start over (asks first).
  Testing mode -> a fresh testing farm, or carry on the saved one.
- save.use(spot) picks the files (src/save.lua SPOT_FILES): 1 to 3 = thea-game1-a.sav and -b; "testing" = the
  old thea-slot1.sav and thea-slot2.sav. save.peek(spot) reads one for the list. Each save carries a small
  "summary" (name, date, year, money) for it.
- useSpot in main.lua is the only place that turns testing.on on or off, so ask testing.on when it's
  needed, never once while a file loads.
- continueGame puts everything back to day 1 (resetFarm) before loading, so nothing leaks from one spot
  to the next. New farm state needs a line in resetFarm as well as in game_save.lua.
- data/testing.lua quickStart = true skips the start screen (tools/r36/estimate.lua sets it).

### Intro cutscene (2026-12-14)
- Intro cutscene (Hans, 2026-12-14): a new farm plays data/cutscenes.lua "intro" through
  src/cutscene.lua (steps: card, look, pan, follow, place, walk, face, say, wait, fades; go
  = true runs the next step alongside), in the real game with black bars; B skips, pause
  menu "Watch the intro" replays it. Words by ChatGPT.
- It now opens with "Going home" (ChatGPT's script, docs/writing/opening_cinematic.md, 2026-12-24): five
  paintings in assets/scenes/going_home/ (768x768 JPEG, under 400 KB) with Thea's words over them, then a short look at the
  farm; the player starts just inside the gap in the top fence (map.gateX, gateY), skipped or not. Steps
  "picture", "tell", "pictureOff"; one painting in memory at a time, loaded while the screen is dark,
  and the farm isn't drawn behind it (cutscene.coversWorld). "chapter" is where B skips to: the first B
  goes to the farm, the second starts the game. The hero is never in a painting (the player may be Leo).
  Check scenes with luajit tests/cutscenes.lua.
- Scenes can have their own animals (steps "animal", "run", "gone": a fox and a raccoon so far); the farm's
  real ones take no part (Hans, 2026-12-24).

## Sound (2026-12-24)
- src/sound.lua only watches: main.lua calls sound.update once a frame, and it plays what fits what Thea is doing
  (player.action); walking is silent on purpose (Hans, 2026-12-25), except two knocks coming indoors, where she is (indoors, path, bed, grass) and the hour and season. Which file, how loud
  and when: data/sounds.lua. No sound code belongs anywhere else.
- Files: assets/sounds/, mono .ogg, made by tools/make_sounds.py (needs numpy and ffmpeg). To use a real recording, save
  it under the same name and list it in CREDITS.md. Running the script again would overwrite it.
- Long loops (src/sound.lua "loop"): a breath of wind, or gusts when data/weather.lua says wind; the dawn chorus and the crickets,
  timed in hours from the season's own sunrise and sunset (data/sounds.lua "choruses"). The dawn chorus runs from when Thea
  gets up till 2 hours after sunrise; no other birds call later in the day (Hans, 2026-12-25). Spring peepers (little frogs) take the evenings from the start of spring until
  near its end, before any crickets.
- Rain on the roof: indoors on the farm on a rainy morning, 40 seconds a day (data/sounds.lua roofRain). Rain makes no sound outdoors.
- Music (Hans: soft, sparse piano, like Minecraft's mood but never its melodies): notes are written out in tools/make_music.py, which
  plays them on a sampled piano (CC BY 3.0, credit in CREDITS.md). Streamed from the file. A scene's { "music", "name" } step
  plays one and fades it 4 seconds after the scene ends; on the farm data/sounds.lua music.farm plays one, then 4 to 8
  minutes of quiet. Volumes come from Options (music and sound, 0 to 10). In the background everything pauses.
- Nothing in src/sound.lua touches the sound card: it sends orders (tables) to src/sound_player.lua, which runs in a
  thread (src/sound_thread.lua) so the game never waits for the card; in the browser, which has no threads, straight away.
  A loop's volume is only sent when it changes. love.quit in main.lua ends the thread.
- Test: luajit tests/sound.lua.

## The open workshop (2026-12-24)
Hans: "an open space with a roof rather than a space like a room", for the tools and a
crafting and maintenance table. It's the garden shed once its boards are cleared (same ID,
base.garden_shed, same task), now 3 x 4 tiles.
- data/workshop.lua says which tiles are the bench and the rack, what's solid (the rest is
  floor), and how each tool hangs. data/places.lua farmBuildings[3] points at it ("open").
- The bench scrubs a rusty tool if there is one (one press each); otherwise A opens the
  backpack on Craft. Crafting from the backpack still works anywhere. The rack swaps big tools,
  and shows the ones she owns but isn't carrying. The outdoor rack by the lane is gone.
- src/workshop.lua draws it in layers, all the same size with one anchor: floor, back (the back post
  and its two beams), bench, rack, sides (left and right posts), posts (the near post, its two beams and
  braces) and roof. They're cut into tile-wide strips so Thea sorts between them. While she's under it
  the roof and the near post's layer both fade away (Hans); the back and the sides stay. It uses the
  poly tunnels' roof hook (src/liftoff.lua).
- The pictures are Hans's own Gemini painting: the open shed in the farmhouse scenes of
  2026-12-15. tools/build_workshop.py cuts them from art_raw/workshop/ and pulls each piece by its
  corners until its edges run along the tile lines (Hans; the painting's own angles are off the grid).
  The long beams, floor, fallen boards, part of the far slope and the hole in the broken roof are drawn
  by the script; the two back beams are drawn as one piece, flush with the posts, so their corner is clean. The paint tins colour all the timber.
- Saves: version 31. src/farm_move.lua makeRoomForWorkshop moves crops, covers and things off the
  new footprint to the nearest open grass.
- Winter sharpening (Hans picked it, 2026-12-24): optional, no wear. In winter the bench offers
  to sharpen the scythe, axe and shovel, one press each, no energy; each then swings in 0.8 of the
  time until the next winter (data/workshop.lua "sharpen", workshop.toSharpen and workshop.swing).
  farm.edges saves the year each was done. Skipping it costs nothing, and X still opens the
  backpack to craft. She thinks of it on the first morning of winter.
- Tests: tests/workshop.lua.
