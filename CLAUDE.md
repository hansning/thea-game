# Thea — notes for Claude Code

Read this first, every session.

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
TECHNICAL_ARCHITECTURE.md. Stage 1 is done: the rules still work on a flat grid of
24x24 world pixels; src/iso.lua turns world points into screen points (32x16 diamonds),
and src/world_draw.lua draws the ground (scrabling's tiles), flat things (iso.flat) and
standing things (iso.standAt, sorted by x + y). The D-pad moves along the grid
(Up looks up-right on screen). The house is drawn for the angle (house_iso.png);
fences, walls, the well and furniture are simple 3D boxes (box() in world_draw.lua).
Thea and the raccoon still use top-down pictures. The farmhouse is built from parts (data/farmhouse.lua, Hans 2026-12-09): one plan of floors, rooms, doorways, things, outside (walls, windows, porch, roof) and wear (what starts broken); src/house_plan.lua turns floors into map rows, world_draw drawFarmhouse draws the outside, map.lua partShapes makes the porch railing solid. Stairs: "<" downstairs pairs with ">" upstairs (region house_up). Roof lift-off (Hans 2026-12-15): buildings in data/liftoff.lua show their rooms in place instead of zooming (src/liftoff.lua lines E up with the farm D; main.lua drawLifted: farm, paper haze, rooms, fading house; an upper floor is drawn one storey up and the one below dims). Their rooms must be the same size as the footprint (farmhouse, Hans 2026-12-15: 6x6 at the town houses' scale, two storeys with lower walls (storey 32); ground = one great room: kitchen, fireplace, sofa, table; upstairs = den, bedroom, four-piece bath, all open; the stairs are a walkable flight, map.stairRise). Hans wants the house renovatable later: rooms added to the plan grow the house outside too. Lift-off buildings need layered paintings (floor and back walls, front walls, roof). A forest ring beyond the fence is
decoration only. Ground has heights (data/terrain.lua; -1 = pond, up to 2). The rules use one
height per tile, but the ground is drawn through its corners (average of the four tiles
meeting there, 6 screen pixels per level), so heights show as gentle slopes and wedges;
ponds dip softly from the bank. Thea steps one level at a time and can't enter water.
Water (2026-12-11): all ponds, creeks and the river use rounded pools + a mud band, cattails and lily pads
on sheltered water (world_draw "waterside", baked into ground squares); the farm river runs outside the east
fence (data/terrain.lua "river"), its mouth is in farm.tmx; willows are data/plants.lua base.black_willow.
Keep grid, world and screen positions separate; only drawing code converts to screen.
Maps in Tiled (Hans, 2026-12-10): the farm's letters and hills live in data/maps/farm.tmx
(read by src/tiled.lua; guide docs/tiled.md; check with luajit tests/tiled.lua). Hans edits it in
Tiled on his Mac; "pull my map edits" = copy it from his local clone, run the checks, rebuild.

## Art scale and palette (decided 2026-12-04)
- Tiles are 24x24 world pixels, drawn as 32x16 diamonds on screen. Characters are about 24x48 (one tile wide, two tall).
  Only their feet collide, so heads can overlap the row above.
- The world is drawn on a 400x400 canvas (about 16.7x16.7 tiles) and shown at 720x720
  (1.8x), about 12 diamonds across. To keep pixels even it's scaled 2x with nearest-neighbour onto an 800x800 canvas,
  then down to 720 with linear filtering (Hans asked to zoom out a little, 2026-12-04).
  Round positions to whole pixels when drawing.
- Painted world (Hans, 2026-12-07): new art is painted, not pixel art, made at 2x
  (Thea 48x96, ground diamond 64x32) and smoothed. The world is drawn on an 800x800
  canvas (main.lua RES = 2, since 2026-12-08), straight down to 720 with smoothing. Spec:
  docs/ART_GUIDE.md section 10. Handheld speed check: tools/art_stress.
  Loader: data/painted.lua (on = true since 2026-12-08; per sheet: file, frame size, anchor,
  poses with row, frames, fps; missing files are skipped) and sprites.drawPainted / hasPainted.
  In (2026-12-08): crops, ground (tools/make_painted_ground.py), trees by season, Thea walk
  + water, cottontail (data/animals.lua "painted"), raccoon, meadow flowers, grass clumps,
  reeds, log, well. Animation is chunky: 2 frames at 1-2 fps (wind flips trees and tufts).
  The swaying tall-grass tufts are off for speed (painted.grassTufts = false, Hans); tall
  grass is seamless ground plus 1-2 clumps per tile (world_draw addClumps). Ground fades into
  neighbours (ground_soft.png, GROW 1.3). Most ground (data/painted.lua groundWorld, 2026-12-09) is one big
  seamless painting per type that each tile shows its slice of (world_draw drawWorldTile), with a multiplied
  watercolour wash on top (ground_wash.png, drawWash). Tiles fade out with ragged edges where the ground
  changes (src/soft_ground.lua; also the area map's land, data/overworld.lua paintedGround). Watercolour paper finish over the world (Hans 2026-12-14): src/paper.lua, strengths in data/look.lua (edge mist halved by Hans), pictures from tools/make_paper.py. Minimap top-left: src/minimap.lua (off by default; R3 / N toggles). Screen shows 320 world units (main.lua BASE).
  Thea: chibi work poses (thea_tools) but batch 1 walk/water until the new ComfyUI walk is packed.
  Buildings: Gemini's paintings (tools/pack_buildings.py, data/building_art.lua, world_draw
  drawBuildingArt stretches one onto a footprint by its measured wall corners in
  data/building_base.lua; measure each new painting, and give it a footprint of the same shape; buildings pick one with "art"/"art_flip").
  R36 speed guess without the handheld: bash tools/r36/estimate.sh [commit] (tools/r36/calibration.txt;
  refit with each new real reading). Anything built from many shapes (boxes, polygons) is baked once into a picture (world_draw drawBaked / bakeArea, redrawn on farm.version), never drawn shape by shape each frame (2026-12-10). Speed (R36, 2026-12-08): the farm ground is cached in 128-unit squares painted one a frame ahead of Thea (world_draw drawGroundCached, farm.changes; 2026-12-09),
  the area map rebuilds only on a new square (overworld built); F1 / Tab cycles
  data/perf.lua tests on a keyboard.
  Farm structures (shed, fallen fence span, dock; broken and mended) are painted over shape guides
  (tools/make_guides.py, colour versions) and packed by tools/pack_structures.py into data/structure_art.lua
  (anchor = the world corner of the first tile); world_draw drawStructure; places.lua "structure".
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
- Window is 720x720 on the handheld. Draw the world at 400x400 and scale up (see Art scale above).
- Test saving early: file writing has caused problems on ArkOS.
- Saves must survive updates: bump save.VERSION and write a migration when the save
  shape changes; give new fields safe defaults. Never use list positions as saved IDs.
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
  On a phone held sideways screen.W grows and the world fills the width; the HUD,
  menus and title panels draw in the middle square (screen.beginSquare / endSquare).
- Files only through src/save.lua (love.filesystem); no operating-system paths in game code.
- Images load once, in src/sprites.lua.
- World time stops while the game is in the background (love.focus / love.visible).
- ENet two-player works on PC and phones; consoles would need their own network services.

## Code rules
- Keep it simple and readable. Comment anything that isn't obvious. The owner is new to coding.
- Data lives in data/ (crops, animals, villagers) as Lua tables, not hard-coded in logic.
- Give everything a stable ID, like base.raccoon, so add-on packs can come later.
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
  republish the five files in build/web/ to that slug (publish_files, patch mode).

## Folder layout
- main.lua, conf.lua — start here
- src/ — game code
- data/ — crops, animals, villagers
- assets/ — art and sound
- docs/ — design.md (the long vision) and screenshots
- assets/thirdparty/ — free art packs (licences in CREDITS.md)

## How we work
- ChatGPT wrote the style in docs/ART_GUIDE.md (Hans, 2026-12-05; direction: inspired by
  ethereal ukiyo-e; Claude keeps only its technical-limits section). Sprites are painted by
  ComfyUI on Hans's Mac (see Painter above), run by Claude through the Mac; Claude checks them,
  packs them and puts them in the game. Gemini by hand is optional.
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
- Hints and help text are Thea talking to herself (Hans, 2026-12-10): first person, gentle,
  memories of Mum and Dad ("I remember Dad saying..."); controls go in brackets at the end
  ("(face an empty spot, A)"). Button labels stay short actions ("Pick", "Chop (3)").

## Testing mode
data/testing.lua has on = true while Hans tests (fast growth, free energy, lots of money;
a new game also gets every tool, every seed and a big garden of raked beds). Since 2026-12-16 (Hans) it also
starts a fresh farm every launch (freshStart), skips the intro and letters (skipStory), plants the 29x15 garden,
starts Thea in it (startAt) and fills the farm stand.
The real values stay in data/; turn testing off before real play. tests/sim.lua switches it off.

## Current step
Step 2, farm basics (in progress). Done so far: a 60x48 farm (4x the first 30x24; the old farm is its top-left corner) with a camera, mostly fallow
grass to mow; fallow -> mowed (scythe) -> loosened (broadfork) -> raked bed (rake). Plant
into any ground; better soil grows faster and yields more (data/farming.lua). Watering can
and well; crops grow only while wet. Energy, a day clock with a speed toggle (Y: 0.5x to
3x), sleep in the bed, a walk-in house: the front door zooms into a farmhouse below the farm
rows in the map (src/map.lua HOUSE: three bedrooms, kitchen, living room, inner walls with doorways,
camera follows Thea; boxes of junk "A" sorted with A, src/house.lua + data/house.lua, saved as "boxes"), with a stove for cooking (data/meals.lua) and eating from
the bag (X) for energy. Art: small upgrades along the way (lighting, shadows, frames). Seasons and a calendar (Start;
data/calendar.lua): weather, daylight and growth follow the season; winter is frozen.
Weather per day (data/weather.lua), including windy days. Trees (data/trees.lua: M sugar maple, P white pine, Y paper birch, O bur oak; seasonal
pictures; ChatGPT's 20 native species in native_trees.png, chosen in data/tree_art.lua) drop branches: two each on windy days, one on calm days.
Crafting (X; data/recipes.lua): wood from branches,
stone from the broadfork, fibre from mowing; mulch, a bigger can, a bee hotel that the
player sets down anywhere (A) and can move later (face it, A). The door zooms and
dissolves into the room (no black fade), and Thea eases into doorways. Insects
(data/insects.lua) and the raccoon follow real daily and seasonal cycles. Shovel (dig,
gives earth) and earth (pile) reshape the ground; ponds fill the can. Axe fells trees
(farm.trees: chops, stumps regrow). Thea carries 2 big tools (data/tools.lua size) plus
the can; the tool rack (R) swaps them, and the right tool is picked automatically.
Sun shadows move left to right (world_draw sunlight()). Solid things block only their
shape (map.lua SHAPES, boxes in pixels that may spill into the next tile); walls are thin.
Grass grows back (farm.growWild, data/farming.lua wild): mowed -> tall
after 4 days -> weedy wildflower meadow after 10; meadow flowers change with the season.
The cursor is thin and glides; animals are targeted only in front of Thea, and pets follow
data/animals.lua "pet" (home = wander the farm, combat = come to Thea's side after a sweep at a
wild animal, outside = follow; the open world isn't built yet). Face the cat to pet her. Taming (src/critters.lua, data/animals.lua): barn cat (tame, follows), cottontail (day),
red fox (dusk). A = offer a carrot (trust) or pet; B = a gentle sweep that tires a wild
animal; a resting one trusts food 3x. Nobody gets hurt. Saves v3 store trust by animal ID.
Tame animals have farm jobs (data/animals.lua "job", critters.morningJobs / nightGuard):
the cottontail nibbles tall grass each morning, the fox guards against the raccoon some nights.
Catching (data/catching.lua, src/catching.lua; sizes in data/animals.lua and data/insects.lua):
craft a bug net and a crate. B = wildlife button: net a bug (look, let go), crate a resting
animal or the nibbling raccoon. A at the gate lets it go (away 3 nights); A on the farm makes
it a resident (wild, stays). Lasso (large animals) and birds aren't built yet.
Outside world (Hans, 2026-12-05): places are bands of rows in one grid (src/map.lua
map.regions, built by addBand from the FARM, HOUSE and VILLAGE tables, with "n" gaps; never type
row numbers, use map.regions[...].first; village spots in data/villagers.lua count from its top row).
The gap in the farm's top fence (map.farmExit, Hans 2026-12-07; moved beside the house, cols 11-12, 2026-12-08; the farm's south edge is a sandy bank on
the lake, regions.farm.shore) and the village road (Z) zoom out to the area map (src/overworld.lua,
data/overworld.lua, drawn at half size); stepping on F or V zooms in (main.lua "travel",
state.scene). The village, Bramblewick ("the Wick"; data/village.lua, 131x92 tiles since 2026-12-15, grown to Thea's scale by tools/grow_town.py) is a harbour
town, dense downtown thinning to the edges: named buildings are digits (0 = the tenth), other buildings "&" (data/village.lua "more", found by top-left
tile); each building is one connected patch (map.buildingAt). Village hills are data ("hills", "lift"); buildings
stand on levelled ground (b.height). Villagers walk by flow fields (src/villagers.lua fieldTo, one new field a frame);
"townsfolk" just say hello. Gemini's townspeople and town props: tools/pack_town.py. Lore names: peninsula Harrowmere, city Port Aldery; no real place names.
The barn cat uses ChatGPT's two-way sheet (barn_cat.png, made by
tools/sprites_chatgpt/barn_cat.py; data/animals.lua "sheet"); the cottontail and fox use
ChatGPT's sheets too. Crops: Hans's market list is data in data/crops.lua (real data and
the conversion in docs/crops.md); the backpack (X, src/backpack.lua: Bag, Seeds, Craft pockets in a grid;
L / R change pocket) picks the seed, and the seed pouch plants any crop (stand-in pictures in crops.png). Crop habits
(src/farm.lua): frost kills tender crops (farm.apply "frost" in wakeUp); seasonFit slows warm
crops in spring/autumn and cool ones in summer; "repeat" crops regrow after picking (plot.picks);
squash spreads vines into empty neighbours (plot.vineOf/vines, crops_vine.png). Not built yet:
bolting, trellises, tall corn, blocks, bees, companion planting.
Selling and buying (src/market.lua, data/market.lua): S = farm stand (honour box, sells
overnight), Q = mailbox (seed catalogue, packets arrive next morning). Seeds are bag items
("base.tomato_seeds") and run out. Saves v4 add money, stand, orders and mail.
Raccoon deterrents (data/deterrents.lua, src/deterrents.lua): a craftable scarecrow (kind
"sight") guards crops within 3 tiles, a wind chime ("sound", as good as new on windy days) 2.
Each wears off in its spot (full for a few nights, gone after about a week) unless it's moved,
and each pest (data/animals.lua "pest": learn nights per kind, forget per night) gets used to
a whole kind after many nights, so the player swaps kinds. Saved as a list with the day each
was set down, plus "usedTo" by animal ID and kind (no version bump needed).
Villagers (data/villagers.lua, src/villagers.lua): three people with daily routines (walk in
by the road, work spot, square, home at night), A = talk; the first chat of the day adds
friendship (3 = friendly, 8 = friends), saved by ID. The general store (building 1) sells
seeds at once (market.buy) while its keeper is in. Villagers: Marguerite, Owen, Paloma (was Mei;
"was" in data/villagers.lua keeps old saves). Gemini's painted townspeople (data/villagers.lua "painted"). The hardware store (building 0,
data/hardware.lua, market.buyStock) sells materials and ready-made crafts dearly, set hours, no keeper yet.
Playtest rework (Hans, 2026-12-06): 40 s a game hour at 1x. Shy animals (data/animals.lua
"shy": the cottontail) bolt when Thea walks close and creep up when she stands still.
New games start with only the shovel and can (Hans 2026-12-09): the broken garden shed (farm building 3,
ruin "broken") holds the scythe, rake and axe; the broadfork is a later skill (data/tools.lua from, state.learned);
the shovel digs farmland over. Fence gaps and the old dock start broken (data/repairs.lua, map.brokenAt;
mended = farm.rebuilt). Farmland (plot.field): broadfork and rake work only on fields; the neighbour's horses
plough a new field overnight (Thea stakes two opposite corners, priced per tile: data/farming.lua plough) (hired at the mailbox, farm.apply "plough"; saved as
"plough" in the save, older saves treat worked soil as farmland). The journal (Start,
src/journal.lua: Calendar, Wildlife, People + farm numbers, Notes) replaced the calendar
menu. Tall-grass tufts (sprites.makeGrassTufts, stand-ins) sway, bend away from walkers
and cover Thea's feet (world_draw addGrassTufts). The farm is 60x48 (Hans): drawing loops only
look at tiles on screen (world_draw findVisible / eachVisiblePlot) to keep the handheld fast.
Neighbouring farms and wild areas (data/places.lua): Willowbend Farm, Greystone Acres, Heron
Marsh and Sandbar Point are more bands of rows below the village (map.regions via addBand;
each has a road out "Z" on its left, map.entryOf). A = look at props (places.looks) or
knock on their buildings (4-7). Names are suggestions; stand-in boxes; nobody lives there yet.
Big area map (Hans, 2026-12-06): 512x512 squares shaped like Prince Edward County turned
180 degrees (data/overworld.lua "sketch", 8 squares per letter; whole lake shore around it).
Farm near the centre (236,236), main town Bramblewick (8x5 squares, drawn as a tiny copy of
the real town) just south-east of it, neighbour farms 100+ squares away, two more towns
(Gull Harbour A, Cedar Crossing C) and the wild woods Cedar Hollow O, all enterable regions
in data/places.lua; roads follow the County's main roads (data/overworld.lua roads). Made in
16x16 chunks (src/chunks.lua: only 5x5 around Thea kept, two new a frame). Heights 0-6 per
square (chunks.height; a ridge line adds 3), drawn 8 px per level through the square corners
(overworld cornerLift: smooth slopes, no steps; all ground in one mesh, one draw call). Fog of war (new games know only home and the town, data/overworld.lua known; land fades into it per corner): chunks.seen,
saved as "explored" (hex per chunk); deep fog is the ink background, so it costs nothing to draw.
Drifting mist puffs (sprites.makeMist, overworld drawMist: one sprite batch) over the fog.
Bays and rivers (data/overworld.lua waters: lines of {col,row,width}) cut into the sketch; the farm's
south side and Bramblewick (at the bay's head, like a small Picton) are on the bay. Water is its own
untextured mesh in palette blues. Thea comes out of a place on the middle of its north side if a road is there.
Buildings are numbered within their own region (map.buildingAt; building.def).
Tasks (Hans, 2026-12-08): the first spring as 12 tasks (data/quests.lua, src/quests.lua):
main.lua reports what Thea does with quests.event(kind, what, n, where); letters and asks show
as a page (src/letter.lua, state.menu "letter"); the journal's first page is "To do". Saved by
task ID ("quests"). Test: luajit tests/quests.lua.
North Woods (Hans, 2026-12-08, grown to 72x56 with hills up to 12 levels 2026-12-09; data/places.lua base.north_woods): the first wild area with real
height, on the area map (N, a lane north from home's gate; chunks.lua draws woods round it). Its road
out (Z) is on the west side between gateposts, with a signpost (places "sign"). Hills are data
({col,row,reach,height}, map.groundHeight; smooth mounds, flatten near water); "lift" draws them
taller, "ring" deepens the woods drawn around it. Wild hills shade per corner (no facets). Creeks
and ponds get rounded banks (water pools under each tile, drawGroundLayer). Wildlife spots are
looks (places.looks; a table can vary by morning/evening/night/winter). No animals walk there yet.
Farm reshape (Hans, 2026-12-08): wavy lake shore; farm hills are data (data/terrain.lua "hills",
"lift", "shade"; map.addHills like the woods); a plot's height is digging/piling on top of
them (farm.heightAt; ponds only where the ground is low). Forest ring trees have sizes
(forestTrees "scale"; smaller on the right and bottom, which stand in front). Indoor places are
regions with indoors = true (house, barn, greenhouse); each farm "D" pairs with its room's "E"
(map.doors, map.doorAt; buildings say inside = "barn"); map.rooms per room. Farm buildings can
start as ruins (places.lua "ruin"; farm.isRuined, farm.apply "rebuild", saved "rebuilt"): the barn
starts burnt, a stand-in foundation drawn by drawRuin until there's a painting.
Saturday farmers market (Hans, 2026-12-09; docs/design.md 5a): days have weekday names
(day.weekday; day 1 is a Monday). src/freshness.lua keeps the day each picked crop was
picked beside the bag (synced, oldest used first; data/crops.lua "keeps"); spoiled
produce becomes base.compost each morning. src/farmers_market.lua + data/farmers_market.lua:
wheelbarrow (recipe, loaded at the farm stand), Thea's stall at the green's table (44,24),
customers who line up (drawn like townsfolk), reputation; vendors follow data/villagers.lua
"marketDay". Saved as "freshness" and "farmersMarket". Test: luajit tests/market.lua.
The market already runs without Thea (Hans, 2026-12-14): five townsfolk vendors with "wares" (data/villagers.lua,
drawn on their tables by world_draw). Joining is the midyear task base.q_market (quests "needs" a running total:
market.sold bunches from the stand, 30); Thea's table is locked until it starts (main.lua marketInvited).
Beekeeping (Hans, 2026-12-11; src/bees.lua, data/bees.lua): one crafted hive (recipe base.beehive, placed like
the bee hotel), a colony ordered at the mailbox in spring/early summer, honey from flowers in reach each morning,
A takes jars above the bees' winter share (+ beeswax). Honey and wax are "goods" (data/market.lua goods join
market.crops, so the stand and market sell them; sprites.drawProduce draws crops or item icons). Bees near a
needsBees crop add yield (farm.pollinated, set by main.lua). Saved "bees". Test: luajit tests/bees.lua.
Trees and shrubs that give food (Hans, 2026-12-10): data/plants.lua lists kinds (nut trees,
pawpaw, shrubs: what they give and when, in { season, day } windows) and where they stand
per region (not map letters: map.plantAt; the trees join map.trees). src/plants.lua: picking
(saved "plants": picked day by "col,row") and sap taps on sugar maples and paper birches
(base.sap_tap; sap boils into syrup at the stove, data/meals.lua "needs"). Nut trees drop
nuts as pickups on the farm. Foraged items use icons 101+ (assets/sprites/forage_icons.png).
Freshness covers items with "keeps" too. The journal's field guide pages (Garden, Trees and
shrubs, Tools; src/field_guide.lua, saved "guide") show "? ? ?" until found. Testing mode:
allSeasons. Test: luajit tests/plants.lua.
Intro cutscene (Hans, 2026-12-14): a new farm plays data/cutscenes.lua "intro" through src/cutscene.lua
(steps: card, look, pan, follow, place, walk, face, say, wait, fades; go = true runs the next step alongside), in the
real game with black bars; B skips, pause menu "Watch the intro" replays it. Stand-in words until ChatGPT's script.
