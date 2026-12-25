-- src/map.lua: the farm map, made of 24x24 tiles.
-- Each letter in the layout below is one tile:
--   f = fence          d = dirt path        w = the well
--   g = yard grass     m = tall fallow grass (mow it first)
--   h = an old field of packed soil
--   X = the house seen from outside (solid; the house picture covers it)
--   D = the front door: step on it to go inside
--   R = a tool rack standing outdoors: Thea swaps her big tools here (the farm's is in the shed now)
--   Q = the mailbox (seed orders)   S = the farm stand (selling)
--   M = a sugar maple   P = an eastern white pine   Y = a paper birch
--   O = a bur oak (data/trees.lua). The trunk is solid; the leaves are drawn
--       over the tiles above. On windy days they drop
--       branches nearby (see src/pickups.lua).
-- The farm is the top 48 rows: 60 tiles wide, 48 tall (1440x1152 game pixels),
-- bigger than the screen, so a camera follows Thea around (see src/camera.lua).
--
-- Below the farm, out of sight, is the inside of the house. It's bigger
-- than the house looks from outside (like in a storybook), so Thea has room
-- to move. Walking through the front door zooms into it. It's an ordinary,
-- lived-in farmhouse (Hans, 2026-12-06): three bedrooms along the back, a
-- dated kitchen and a living room, and boxes of her parents' things everywhere.
--   W = wall (outer, or a thin inner wall)   H = wooden floor   j = kitchen lino
--   E = the way out    B = Thea's bed (sleep here)    y = another bed
--   K = the wood stove (cook)   u = kitchen counter and sink   i = the old fridge
--   T = a table    C = a chair    o = the sofa    z = a bookshelf    q = a dresser
--   A = a box of junk (sort through it: src/house.lua, data/house.lua)
--   n = nothing (never seen)
-- Thea can plant into g, m and h tiles (see src/farm.lua).

local sprites = require("src.sprites")

local map = {}

map.TILE = 24

-- The map is built from bands of rows, one per place, stacked top to
-- bottom with rows of nothing ("n") between them so they never see each
-- other. Each band's first and last row are worked out below as it's added,
-- so a place can grow without the others' numbers changing by hand.

-- The farm (Hans, 2026-12-22: "much much bigger", 120 x 96, four times the 60 x 48
-- it was; the yard is in the top left part, new land lies east and south, much of
-- it tall grass). Laid out like the farm painting (Hans, 2026-12-22; the points are
-- worked out in tools/farm_layout.py): the house above the yard, beds in the
-- middle, the barn in its pen, a pond. Saves remember plots by column and row,
-- so src/farm_move.lua carries older farms over. A lane runs north
-- to the gap in the top fence (Hans, 2026-12-07): the road out, and the
-- raccoon's way in. The south edge is a sandy beach on the lake (b, ~),
-- wavy with bays and points (Hans, 2026-12-08: "not perfectly straight"),
-- with reeds (r) and driftwood (L) here and there. Beside the burnt barn (1)
-- stands the greenhouse (2); each has a door (D) on its front row.
-- Since 2026-12-10 the farm is drawn in Tiled (the free map editor):
-- data/maps/farm.tmx, read by src/tiled.lua into the same letter rows as
-- before. How to edit it: docs/tiled.md. It must stay 120 x 96 (saves
-- remember plots by column and row).
local farmMap = require("src.tiled").load("data/maps/farm.tmx")
assert(farmMap.width == 120 and farmMap.height == 96,
  "data/maps/farm.tmx must stay 120 x 96 tiles (see docs/tiled.md)")
local FARM = farmMap.rows

-- Inside the house: built from its plan of parts (data/farmhouse.lua, Hans
-- 2026-12-09) by src/house_plan.lua. Along the back: Thea's room (left), her
-- parents' room, the spare room and the bathroom; in front: the kitchen (on old
-- lino), the living room and the stair hall. The way out is at the front.
-- Upstairs (HOUSE_UP): the attic room, a sewing room and the landing.
local housePlan = require("src.house_plan")
local farmhouse = require("data.farmhouse")
local HOUSE = housePlan.rows(farmhouse.floors.ground)
local HOUSE_UP = housePlan.rows(farmhouse.floors.upstairs)

-- Inside the barn and the greenhouse (Hans, 2026-12-08: both can be walked
-- into, like the house). Their doors are a "D" on their front row in the
-- farm above; the way out is "E". Walls (W) are thin, like the house's.
-- The barn: an earth floor (x) with a plank aisle (H), three empty stalls
-- along the back waiting for animals, hay, a feed trough and nesting boxes.
--   % = hay bales   _ = a feed trough   # = nesting boxes
local BARN = {
  "WWWWWWWWWWWWWWWW",
  "W#xxWxxxxWxxx%xW",
  "WxxxWxx_xWxxxxxW",
  "WxxxWxxxxWxxxxxW",
  "WWxWWWWxWWWWxWWW",
  "WHHHHHHHHHHHHHHW",
  "WHHHHHHHHHHHHHHW",
  "W%xxxxxHHxxxx%xW",
  "WxxxxxxHHxxxxxxW",
  "W%xxxxxHHxxxx_xW",
  "WWWWWWWEWWWWWWWW",
}
-- The greenhouse: glass walls, a stone floor (s), empty raised beds (:)
-- and a potting bench (;). Growing in here comes in a later step.
local GREENHOUSE = {
  "WWWWWWWWWWWW",
  "W::ss::ss::W",
  "W::ss::ss::W",
  "W::ss::ss::W",
  "WssssssssssW",
  "W;sssssss::W",
  "W;sssssss::W",
  "WssssssssssW",
  "WWWWWEWWWWWW",
}

-- The village, Bramblewick ("the Wick"; 131 x 92 tiles since 2026-12-15, grown to Thea's scale by tools/grow_town.py): a
-- small harbour town at the head of the bay, dense in the middle and
-- thinning out toward the edges. Thea comes in along the road on the left (Z).
-- Downtown: Main Street and Water Street lined with shops shoulder to
-- shoulder, crossed by Market Street, with the town square where Main and
-- Market meet. Around it, homes with yards along Mill Lane and between Water
-- and Harbour Streets; at the edges an old farm and hayfield, meadows, the
-- Lookout park and pond (west), Church Hill (north-east), the greenhouse and
-- garden, and the harbour: beach, dock, boathouse and the fisherman's point.
-- Made by a small generator (each building's footprint matches its
-- painting's shape, data/building_base.lua). Hills: data/village.lua "hills".
--   l = lawn   c = cobbled street   s = the stone square   N = notice board
--   1 to 9, 0 = named buildings (data/village.lua)   & = other buildings: shops,
--       homes, the greenhouse, the boathouse (data/village.lua "more")
--   * = a shade tree   ! = a market table   - = a bench with a signpost
--   a = meadow and hayfield   ~ = water (the bay and the pond)   b = sand
--   = = the wooden dock   r = reeds   L = driftwood   e = a boulder
--   v = the community garden   k = a beehive
--   Z = the road out   G = stone gateposts either side of the road
--   Main Street (Hans, 2026-12-09: "a wider avenue") is three lanes of
--   cobbles with a stone sidewalk (s) on each side.
--   the playground (north of Main Street, by Church Hill): ^ swings, / a slide, [ a climbing frame,
--   ] a sandbox (two tiles), on sand (b)
local VILLAGE = {
  "llll*lll*ll*ll*llllllllllllll*lllllllllllllllllllllllllllllllllllllllllllllllllllll*llllllllllllllllll*llllllllll*lll*l*lllllll*lll",
  "lllllllllllllllllllllllllllllllllllllllllllllllllll&&&&llllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllll",
  "lllllllllllllllllaaaaaaaaaaaaaaaa*aaaaaaallllllllll&&&&lllllllllllllllllll*llll*l*llll*lllllllllllllll*l*llllllllllllllllll*llllll*",
  "lllll&&&&&&&&llllaaaaaaaaaaaaaaaaaaaaaaaalllllll**l&&&&llllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllll",
  "lllll&&&&&&&&llllaaaaaaaaa*aaaaaaaaaaaaaallllllllll&&&&llllllllllllllllllllllllllllllll&&&&&lllll*lll*lllllllllllllllllllllllll*lll",
  "lllll&&&&&&&&llllaaaaaaaaaaaaaaaaaaaaaaaallll&&&lll&&&&ll&&&llllll&&&&&lllllllllll&&&&l&&&&&lllllllllllllllllllllllllllllllllllllll",
  "lllll&&&&&&&&llllaaaaaaaaaaaaaaaaaaaaaaa&&&&l&&&lllllllll&&&ll&&&l&&&&&llll&&&&&ll&&&&l&&&&&lllllllllllll*llllllllllllll*llllllllll",
  "lllll&&&&&&&&llllllllllll&&&lllll&&&&lll&&&&l&&&ll&&&&ccl&&&ll&&&l&&&&&llll&&&&&ll&&&&l&&&&&*lll*&&&&*llllllllll777llll*ll*llllllll",
  "lllll&&&&&&&&llllllllllll&&&lllll&&&&lll&&&&l&&&ll&&&&ccl&&&ll&&&l&&&&&llll&&&&&ll&&&&l&&&&&ll*ll&&&&lll*lllllll777llll*lllllllllll",
  "lllllllllllllllllllllllll&&&lllll&&&&lll&&&&llllll&&&&ccl&&&llllll&&&&&llll&&&&&lllllllllllllllll&&&&lllllllllll777llllllllllllllll",
  "ll*llllllllllllll*lllcccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccllllllllllllllllllll777lllllllllll*l*ll",
  "lllllllllllllllllllllccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccllllllllllllllllllll*ll*llll",
  "*llllllllllllllllllllcccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccclllllllllllllllll*lllllll*ll",
  "llllllllllllllllllllllllllllllllllllllllllllllllllllllccllllllllllllllllllllllllllllllllllllcccccccccccllllllllllllllllaaaaaaaaaall",
  "*lllllllllllll**llllllllllllllllllllllllllllllllllllllccllllllllllllllllllllll*lllllllllllllcccllllllllllllllllllllllllaaa*aaaaaaa*",
  "*lllllllllllllllllllllllllllll*lllllllllllllllllllllllccllllllllll*llllllllllllllllllll*llllcccllbbbbbbbbbbblllll*l*lllaaaaaaaaaaal",
  "llllllllllllllllllllllllllllllllllllllllllllllllllllllccllllllllllllllllllllllllllllllllllllcccllbbbbbbbbbbblllllllllllaaaaaaaaaaal",
  "llllllllllllllllll*lllllllllllllllllllllllllllllllllllccllllllllllllllllllllllllllllllllllllcccllb^bbb/bbbbblllllllllllaaaaaaaa**al",
  "llllll&&&&&llll*llllllllllllllllllllllllllllllllllllllccllllllllllllllllllllllllllllllllllllcccllbbbbbbbbbbblllll*l*lllaaaa*aaaaaal",
  "llllll&&&&&llllllll*llllllllllllllllllllllllllllllllllcclllllllllllllllllllll00000llllllllllcccllb]b]bbb[bbblllllllllllaaaaaaaaaaal",
  "llllll&&&&&llllllll&&&&ll111llllllllllllllllllllllllllcclllllllllllllllllllll00000llllllllllcccllbbbbbbbbbbblllllllllllaaaaaaaaaaal",
  "llllll&&&&&l&&&&lll&&&&ll111llllllllllllll&&&&&&444444cc&&&&&&&&&&&&lllllllll00000llllllllllcccllbbbbbbbbbb-lllllll*lllaaaa*aaaaaal",
  "ll&&&l&&&&&l&&&&lll&&&&ll111llll5555llllll&&&&&&444444cc&&&&&&&&&&&&l22222lll00000llllllllllccc&&&&l&&&&l&&&&&l*&&&llllaaaaaaaaa*al",
  "ll&&&l&&&&&l&&&&ll*&&&&ll111llll5555llllll&&&&&&444444cc&&&&&&&&&&&&l22222lll00000lll&&&llllccc&&&&l&&&&l&&&&&ll&&&lllla*aaaaa**aal",
  "ll&&&lllllll&&&&lll&&&&ll111llll5555llllll&&&&&&444444cc&&&&&&&&&&&&l22222lll00000lll&&&llllccc&&&&l&&&&l&&&&&ll&&&llllaaaaaaaaaaal",
  "lllllllllllllllllllllllll111llll5555llllll&&&&&&444444cc&&&&&&&&&&&&l22222lll00000lll&&&llllccc&&&&l&&&&l&&&&&lllllllllaaaaaaaaaaal",
  "Gsssssssssssssssssssssssssssssssssssssssssssssssssssssccsssssssssssssssssssssssssssssssssssscccsssssssssssssssssssssssssssssssll*l*",
  "ssssssssssssssssssssssssssssssssssssssssssssssssssssssccsssssssssssssssssssssssssssssssssssscccssssssssssssssssssssssssssssssslllll",
  "cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccclllll",
  "Zccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccclllll",
  "cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccclllll",
  "cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccclllll",
  "Gssssssssssssssssscccssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssscccssssssssssssssssssssssssssssssslllll",
  "llllllllllllllllllcccllllllllllllllllll&&&&&lsssssssssssssssssssslllllllllllllllllllllllllllcccllllllllllllllllllllllllllllllllllll",
  "llllllllllllllllllcccllllllllllllllllll&&&&&lsssssssssssssssssssslllllllllllllllllllllllllllccclllllllllllllllll*llllllllllllll*lll",
  "llllllllllllllllllcccllllllllllllllllll&&&&&lsssssssssssssssssssslllllllllllllllllllllllllllcccllll8888llllllllllllllllllllllllllll",
  "aaaaaaa*llllllllllcccllllllllllllllllll&&&&&lsss!ssss!sssss!sssssllllllllllllllllllll*llllllcccllll8888llllllllllllll*llllllllll*ll",
  "aaaaaaaaal*lllllllcccllllllllllllllllll&&&&&lsssssssssssssssssssslllllllllllllllllllllllllllcccllll8888llllllllllllllllllll*lllllll",
  "aaaaaaa*alllllllllcccllllllllllllllllll&&&&&lssssssssssssssssssssllllllllll99999llllllllllllcccllll8888llllllllllllllllllllllllllll",
  "aaaaaaaaalllllllllcccllllllllllllllllll&&&&&lssssssssssssssssssssllllllllll99999llllllllllllcccllll8888llllllllllllllllllllllllllll",
  "aaaaaaaaalllll*lllccc66666lllllllllllll&&&&&lsss!ssss!sssss!ss-ss&&&&&lllll99999ll&&&&&&llllccclllllllllllllllllllll&&&lllllll*llll",
  "aaaaaaaaalllllllllccc66666lllllllllllll&&&&&lssssssssssssssssssss&&&&&lllll99999ll&&&&&&llllccclllllllllllllllllllll&&&llllllll*lll",
  "aaaaaaa*el*lllllllccc66666llllll333llll&&&&&lssssssssssssssssssss&&&&&lllll99999ll&&&&&&llllcccllllllllllll**ll*llll&&&llllllllllll",
  "aaaaaaaaalllllllllccc66666llllll333llll&&&&&l-llllllllcclllllllll&&&&&lllll99999ll&&&&&&llllcccllllllllllllllllllllllllllllllllllll",
  "aaaaaaaaalll*lllllccc66666llllll333llll&&&&&llllllllllcclllllllll&&&&&lllll99999ll&&&&&&llllcccllllllllll*lllll*l*lllllllllllllllll",
  "aaaaaaa*llll*lllllccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccclllllllll*l&&&&&llllllllllllllllllll",
  "aaaaaaalllllllllllccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccclllllllllll&&&&&llllllllllllllllllll",
  "lll*llllllllllllllccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccclllllllllll&&&&&llllllllllllllllllll",
  "lllllll*ll*-llllllccclllllllllllllllllllllllllllllllllccllllllllllllllllllllllllllllllllllllcccll**lllllll&&&&&llllll*llllllll*llll",
  "*lll*lllllllllllllccclllllllllllllllllllllllllllllllllccllllllllllllllllllllllllllllllllllllccclllll*lllll&&&&&lllllllllllll*lll*ll",
  "llllllllllllllllllcccl&&&&llllllllllllllllllllllllllllccllllllllllllllllllllllllllllllllllllccclllllllllll&&&&&llllllllllllllllllll",
  "lll*llllllllllllllcccl&&&&llll&&&lllllll&&&&llllllllllccl&&&&&lllllll&&&&lllllll&&&&llllllllccclllllllllllllllllllll*llllllllllllll",
  "llllllllllllllllllcccl&&&&llll&&&lllllll&&&&llllllllllccl&&&&&lllllll&&&&lllllll&&&&llllllllcccllllllllllllllllllllll*ll*llllllllll",
  "*lll*lllllllllllllcccl&&&&llll&&&lllllll&&&&llllllllllccl&&&&&lllllll&&&&lllllll&&&&llllllllcccllllllllllllllllllllll*lllllllllllll",
  "llllllllllllllllllcccl&&&&llllllllllllll&&&&llllllllllccl&&&&&lllllll&&&&lllllllllllllllllllcccllllllllllllllllllllllllllllllllllll",
  "lllrrll~~~~lllllllccclllllllllllllllllllllllllllllllllccl&&&&&lllllll&&&&lllllllllllllllllllccclllllllllllllllll*lll*llllllllllllll",
  "lllll~~~~~~~~~llllccclllllllllllllllllllllllllllllllllccllllllllllllllllllllllllllllllllllllcccllllll*lllvvvvvvvvvlklllllllllll*lll",
  "lllll~~~~~~~~~l*llcccllllllllllllllllllllllll*llllllllccllllllllllllllllllllllllllllllllllllcccllllllllllvvvvvvvvvlllllllllllllllll",
  "lllll~~~~~~~~~llllccclllllllllllllllllllllllllllllllllccllllllllllllllllllllllllllllllllllllcccllllllllllvvvvvvvvvlllllllllllllllll",
  "lllll~~~~~~~~~rlllccclllllllllllllllllllllllllllllllllcclllllllllll&&&&&llllllllllllll*lllllcccllllllllllvvvvvvvvvlkllll*lll*llllll",
  "llllll*~~~~lllllllccclllllllllllllllllllllllllllllllllcclllllllllll&&&&&llllllllllllllllllllccclll&&&&lllvvvvvvvvvllllllll*llll*ll*",
  "llllll~~~~~lllllllccclllllllllllllllllllllllllllllllllccll&&&&&llll&&&&&llllllllllllllllllllccclll&&&&lllvvvvvvvvvlllllllllllllllll",
  "lllllllrrlllllllllccclllllllllllllllllllllllllllllllllccll&&&&&llll&&&&&llllllllllllllllllllccclll&&&&lllllllll*l*l*llllll*llllllll",
  "*lllll**llllllllllcccllllllll*&&&&&&&&&&&&&&&&&&&&&&&&ccll&&&&&lllllllllllllllll&&&&llllllllccclll&&&&lll*l*lll*llaaaaa*aaaaaaaaaal",
  "lllllllllll*llllllcccl&&&lllll&&&&&&&&&&&&&&&&&&&&&&&&ccll&&&&&lllllllllllllllll&&&&ll*lllllccclll&&&&lllllllllll*aaaaaaaaaaaaaaaal",
  "llllllllllllllllllcccl&&&lllll&&&&&&&&&&&&&&&&&&&&&&&&ccll&&&&&lllllllllllllllll&&&&llllllllccclll&&&&llllllllllllaaaaaaaaaaaaaaaal",
  "lll**lllllll*lllllcccl&&&lllll&&&&&&&&&&&&&&&&&&&&&&&&ccllllllllllllll**llllllllllllllllllllccclllllllllllll*lll**aaaaaaaa*aaa*aaal",
  "llllllllllllllllllccclllllllll&&&&&&&&&&&&&&&&&&&&&&&&ccllllllllllllllllllllllllllllllllllllccclllllllllllllllllllaaaaaaaa*aaaaaaa*",
  "llllllllllllllllllccclllllllllllllllllllllllllllllllllccllllllllllllllllllllllllllllllllllllcccllllllllllllllllllla*aaaaaaaaaa*aaal",
  "lllllllcccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccaaaaaaaaaaaaaaaal",
  "lllllllcccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccaa*aaa*aaaaaaaaal",
  "*lllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllll*llllll",
  "llllllllllllll*ll*lllllllllllllllllll*llll*lllll*llllllllll&&&llllllllllllllllllllllllllll*lllll*lllllll*llllllllllllll*lllllllllll",
  "lllllllllllllllllllllllllllllllllllllllllllllllllllllllllll&&&lllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllll",
  "llll*lllllllll*llll*lll*lllll*lllllllbbbblll*llllllllllllll&&&lllllllllllllllllllllllllllllllllll*lllllllllll*lll*lllllbbbblllllll*",
  "lllllllllllllllllllllllllllllllllllbbbbbbbbbbbbllllllllllll&&&llllllllllllllllllllbbbbbbbblll*lllllllbbbbbbllllll*llllbbbbbb*lllll*",
  "lllllllllllllllllllllllllllllllllllbbbbbbbbbbbbllllllllllll&&&llllllllllllllllllllbbbbbbbblllllllllllbbbbbblllllllllllb&&&bbbllllll",
  "lllllllllllllllllllllllllll*llbbbbbbbbbbbbbbbbbbbbbbbblllllllllllllllllllllllllllb&&&bbbbbbbbbbbbbbbbbbbbbbbbblbllllbbb&&&bbbblllll",
  "bbbbbrbbbbbbbbbbblllllllllllbbbbbbb~~~~~~bbbLbbbbbbbbbbbbbb===bllllllllllllbbbbbbb&&&bbbbbbbbbbbbbbbb~~~~rrbbbbbbbbbbbb&&&bbbbbllbb",
  "bbbbbrbbbbbbbbbLblllllllllllbbbbbbb~~~~~~bbbbbbbbbbbbbbbbbb===bllll**llllllbbbbbbb&&&bbbbbbbbbbbLbbbb~~~~rrbbbbbbbbbbbb&&&bbbbbllbb",
  "bbbbbbrbbbbbbbbbbbbbbbbbbbbbbb~~~~~r~~~~~~~~~~~bbbbbbbbbbbb===bbbbllllllllbbbbbbbb&&&~~~~~~~~~~~~~~~~~~~~~~~~~bbbbbbbbb&&&bbbbbbbbb",
  "bbbbbbbbbbbbbbbbbbbbbbbbbbbb~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~===~bbbbbbbbbbbbbbb~~~~&&&~~~~~~~~~~~~~~~~~~~~~~~~~~~bbbbbbbbbbbbbbbbb~~",
  "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~===~~~~bbbbbbbbb~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~bbbbbbbbbbbb~~~~",
  "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~===~~~~bbbbbbbbb~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~bbbbbbbbbbbb~~~~",
  "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~===~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~bbbbbbbbbb~~~~~",
  "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~===~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~bbbbbbbbbb~~~~~",
  "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~===~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~bbbbbbb~~~~~~",
  "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~===~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~bbbbbbb~~~~~~",
  "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~===~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~bbbb~~~~~~~~",
  "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
  "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
  "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
}

-- Town buildings Thea can walk into (data/interiors.lua, Hans 2026-12-22).
-- Each room is the building's own footprint on the town map, with walls
-- round its back and sides just outside it and the front wall on its front
-- row, so the roof can lift off and show the room right where the building
-- stands (src/liftoff.lua). Here each building's footprint is found, its
-- room's rows are made, and its door ("D") is set into its front row.
local townRooms = {}
local farmRooms = {}      -- region -> its rows (the barn, the greenhouse)
do
  local villageData = require("data.village")
  local interiors = require("data.interiors")
  -- the building's first tile: on the farm (its number), or in the village
  -- (its top-left tile, or its number from its id in data/village.lua)
  local function startOf(entry)
    if entry.farm then
      local digit = tostring(entry.farm)
      for r, line in ipairs(FARM) do
        local c = line:find(digit, 1, true)
        if c then return FARM, c, r end
      end
      return FARM
    end
    if entry.place then                    -- in a farm, wild place or smaller town (data/places.lua)
      local ground, digit = require("data.places").places[entry.place].ground, tostring(entry.number)
      for r, line in ipairs(ground) do
        local c = line:find(digit, 1, true)
        if c then return ground, c, r end
      end
      return ground
    end
    if entry.at then return VILLAGE, entry.at[1], entry.at[2] end
    for n, def in pairs(villageData.buildings) do
      if def.id == entry.building then
        local digit = tostring(n)
        for r, line in ipairs(VILLAGE) do
          local c = line:find(digit, 1, true)
          if c then return VILLAGE, c, r end
        end
      end
    end
    return VILLAGE
  end
  -- the rooms written out, then every home (laid out from its size)
  local list = {}
  for _, entry in ipairs(interiors.rooms) do list[#list + 1] = entry end
  local skip = {}
  for _, at in ipairs(interiors.homes.skip) do skip[at[1] .. "," .. at[2]] = true end
  for _, m in ipairs(villageData.more) do
    local isHome = false
    for _, start in ipairs(interiors.homes.names) do
      if m.name:sub(1, #start) == start then isHome = true end
    end
    if isHome and not skip[m.at[1] .. "," .. m.at[2]] then
      list[#list + 1] = { at = m.at, region = "home_" .. m.at[1] .. "_" .. m.at[2], home = true,
                          walls = interiors.homes.walls, door = m.door }
    end
  end
  -- a building that touches its neighbours gives its size (data/village.lua "more")
  for _, entry in ipairs(list) do
    for _, m in ipairs(entry.at and not entry.place and villageData.more or {}) do
      if m.size and m.at[1] == entry.at[1] and m.at[2] == entry.at[2] then entry.size = m.size end
    end
  end
  for _, entry in ipairs(list) do
    local place, c0, r0 = startOf(entry)
    assert(c0, "data/interiors.lua: can't find " .. tostring(entry.building or entry.region) .. " on its map")
    -- its footprint: the patch of the same letter around that tile
    local ch = place[r0]:sub(c0, c0)
    local c1, r1, c2, r2 = c0, r0, c0, r0
    local seen, todo = { [r0 * 4096 + c0] = true }, { { c0, r0 } }
    if entry.size then c2, r2, todo = c0 + entry.size[1] - 1, r0 + entry.size[2] - 1, {} end   -- (in a row, wall to wall)
    while #todo > 0 do
      local c, r = todo[#todo][1], todo[#todo][2]
      todo[#todo] = nil
      c1, r1, c2, r2 = math.min(c1, c), math.min(r1, r), math.max(c2, c), math.max(r2, r)
      for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
        local nc, nr = c + d[1], r + d[2]
        if place[nr] and place[nr]:sub(nc, nc) == ch and not seen[nr * 4096 + nc] then
          seen[nr * 4096 + nc] = true
          todo[#todo + 1] = { nc, nr }
        end
      end
    end
    local w, h = c2 - c1 + 1, r2 - r1 + 1
    local rows
    if entry.side == "right" then
      -- a door in the right-hand side (the boathouse: its front is on the
      -- water). Then the right wall is the footprint's last column, and the
      -- back, left and front walls run just outside it: the floor is one
      -- column narrower than the building, and as deep.
      local doorRow = r1 + (entry.door or math.ceil(h / 2)) - 1
      place[doorRow] = place[doorRow]:sub(1, c2 - 1) .. "D" .. place[doorRow]:sub(c2 + 1)
      rows = { string.rep("W", w + 1) }
      for i = 1, h do
        rows[#rows + 1] = "W" .. string.rep(entry.floor or "H", w - 1) .. (r1 + i - 1 == doorRow and "E" or "W")
      end
      rows[#rows + 1] = string.rep("W", w + 1)
      for i, line in ipairs(entry.rows or {}) do
        assert(#line == w - 1 and i <= h, "data/interiors.lua " .. entry.region .. ": its floor is " .. (w - 1) .. " x " .. h)
        rows[i + 1] = "W" .. line .. rows[i + 1]:sub(-1)
      end
      -- a boat slip (the boathouse): a gap in the front wall where the water
      -- comes in, so a rowboat can go out onto the bay (src/boat.lua)
      if entry.slip then
        local front = rows[#rows]
        rows[#rows] = front:sub(1, entry.slip) .. "~" .. front:sub(entry.slip + 2)
        entry.slipOut = { col = c1 + entry.slip - 1, row = r2 + 1 }    -- the water just outside it
      end
    elseif entry.wholeFloor then
      -- the whole footprint is floor, walls just outside it all round, and
      -- the way out (E) is a floor tile right over the door (the lighthouse:
      -- too small to give up a row to the front wall)
      local doorCol = c1 + (entry.door or math.ceil(w / 2)) - 1
      place[r2] = place[r2]:sub(1, doorCol - 1) .. "D" .. place[r2]:sub(doorCol + 1)
      rows = { string.rep("W", w + 2) }
      for i, line in ipairs(entry.rows) do
        assert(#line == w and i <= h, "data/interiors.lua " .. entry.region .. ": its floor is " .. w .. " x " .. h)
        rows[#rows + 1] = "W" .. line .. "W"
      end
      local last = rows[#rows]
      local at = doorCol - c1 + 2
      rows[#rows] = last:sub(1, at - 1) .. "E" .. last:sub(at + 1)
      rows[#rows + 1] = string.rep("W", w + 2)
    else
      -- the door: one already in its front row (the farm's, drawn in Tiled),
      -- or the one data/interiors.lua asks for (the middle if it doesn't say)
      local front = place[r2]
      local doorCol = front:sub(c1, c2 + 1):find("D", 1, true)
      if doorCol then
        doorCol = c1 + doorCol - 1
      else
        doorCol = c1 + (entry.door or math.ceil(w / 2)) - 1
        place[r2] = front:sub(1, doorCol - 1) .. "D" .. front:sub(doorCol + 1)
      end
      -- the room's rows: the back wall, the floor, then the front wall with the way out (E)
      rows = { string.rep("W", w + 2) }
      for _ = 1, h - 1 do rows[#rows + 1] = "W" .. string.rep(entry.floor or "H", w) .. "W" end
      local exitAt = doorCol - c1 + 2
      rows[#rows + 1] = string.rep("W", exitAt - 1) .. "E" .. string.rep("W", w + 2 - exitAt)
      -- (rows = whole floor rows written out; a home's from its size)
      for i, line in ipairs(entry.home and interiors.homeRows(w, h - 1) or entry.rows or {}) do
        assert(#line == w and i < h, "data/interiors.lua " .. entry.region .. ": its floor is " .. w .. " x " .. (h - 1))
        rows[i + 1] = "W" .. line .. "W"
      end
    end
    -- (things: letter -> spots)
    for letter, spots in pairs(entry.things or {}) do
      for _, s in ipairs(spots) do
        local line = rows[s[2] + 1]
        rows[s[2] + 1] = line:sub(1, s[1]) .. letter .. line:sub(s[1] + 2)
      end
    end
    local outside = entry.place and require("data.places").places[entry.place].region or "village"
    if entry.farm then
      farmRooms[entry.region] = { rows = rows, entry = entry }
    else
      table.insert(townRooms, { region = entry.region, rows = rows, entry = entry, col = c1, row = r1, outside = outside })
      -- a floor above (the lighthouse's lamp room): the same shape of walls,
      -- its own floor rows, shown in place above the one below (src/liftoff.lua)
      local up = entry.upstairs
      if up then
        local upRows = {}
        for i, line in ipairs(rows) do
          upRows[i] = line:gsub("[^W]", up.floor or "H")
        end
        for i, line in ipairs(up.rows) do
          local old = upRows[i + 1]
          upRows[i + 1] = old:sub(1, 1) .. line .. old:sub(#line + 2)
        end
        table.insert(townRooms, { region = up.region, rows = upRows, entry = up, above = entry.region, outside = outside })
      end
    end
  end
end
-- the barn's and greenhouse's rooms come from data/interiors.lua too
BARN = farmRooms.barn and farmRooms.barn.rows or BARN
GREENHOUSE = farmRooms.greenhouse and farmRooms.greenhouse.rows or GREENHOUSE

local layout = {}
-- every row is as wide as the widest place (narrower ones are padded with "n")
local placesData = require("data.places")
local WIDTH = math.max(#FARM[1], #VILLAGE[1])
for _, place in pairs(placesData.places) do WIDTH = math.max(WIDTH, #place.ground[1]) end
local GAP = 16                  -- rows of nothing between two places
local bands = {}                -- name -> { first, last }, filled in by addBand
-- Add a place's rows at the bottom of the map (after a gap), and remember
-- which rows it has
local function addBand(name, rows, gap)
  for _ = 1, gap do table.insert(layout, string.rep("n", WIDTH)) end
  local first = #layout + 1
  for _, line in ipairs(rows) do
    assert(#line <= WIDTH, name .. ": a map row can't be wider than " .. WIDTH .. " letters")
    table.insert(layout, line .. string.rep("n", WIDTH - #line))
  end
  bands[name] = { first = first, last = #layout, cols = #rows[1] }
end
addBand("farm", FARM, 0)
addBand("house", HOUSE, 7)
addBand("village", VILLAGE, 10)

-- The places beyond the farm and the village (two neighbouring farms and two
-- wild areas, data/places.lua) are added below the village the same way:
-- 16 rows of nothing between each, so their woods never overlap, then the
-- place's own 20 rows. The order is fixed so rows never move between updates.
-- (new places go at the end of this list, so older places keep their rows)
local PLACE_ORDER = { "base.willowbend", "base.greystone", "base.heron_marsh", "base.sandbar_point",
                      "base.cedar_hollow", "base.gull_harbour", "base.cedar_crossing",
                      "base.north_woods", "base.saltwind", "base.applewood",
                      "base.scene_woods", "base.scene_farm",   -- (test scenes, Hans 2026-12-15)
                      "base.frostgate", "base.clover_hill", "base.purple_rise", "base.bramble_corners",
                      "base.ironwood", "base.whistling_dunes", "base.west_light", "base.east_light",
                      "base.sea_cave", "base.lookout_ridge" }
local extraRegions = {}
for _, id in ipairs(PLACE_ORDER) do
  local place = placesData.places[id]
  addBand(place.region, place.ground, GAP)
  local b = bands[place.region]
  extraRegions[place.region] = { first = b.first, last = b.last, cols = b.cols, outdoors = true, place = id, shore = place.shore,
                                  ring = place.ring, lift = place.lift, shade = place.shade, rows = place.rows, rocky = place.rocky, shorePainting = place.shorePainting, shoreWinter = place.shoreWinter, haze = place.haze, wild = place.wild, fossils = place.fossils, northShore = place.northShore, dunes = place.dunes, orchard = place.orchard, cave = place.cave, spring = place.spring, maxHeight = place.maxHeight }
end
-- The barn's and the greenhouse's insides go last, so nothing above moves
addBand("barn", BARN, GAP)
addBand("greenhouse", GREENHOUSE, GAP)
addBand("house_up", HOUSE_UP, GAP)        -- the farmhouse's upstairs (2026-12-09)
for _, t in ipairs(townRooms) do addBand(t.region, t.rows, 3) end   -- town rooms, in data/interiors.lua order (rooms draw only their own rows, so a small gap does)

map.cols = #layout[1]
map.rows = #layout
map.width = map.cols * map.TILE
map.height = map.rows * map.TILE
map.farmRows = #FARM                      -- the farm part (the house inside is below)
map.farmCols = #FARM[1]                   -- the farm's width (the grid itself is wider: the village)
map.farmWidth = map.farmCols * map.TILE
map.farmHeight = map.farmRows * map.TILE

-- The places in this one big grid, each a band of rows. They never see each
-- other: gaps of "n" sit between them, and walking between them is a zoom
-- (the front door, or the area map for the farm and the village).
-- outdoors = it has sky, weather, shadows and woods around it.
-- The neighbouring farms and wild areas (data/places.lua) are added the same
-- way, further down. (If the grid grows too big for the handheld, each place
-- can load on its own; for now it's about 250 x 60 letters, which is small.)
-- cols = how wide the place really is (the rest of its rows are "n").
-- place = the area-map place it belongs to (data/overworld.lua)
map.regions = {
  farm    = { first = bands.farm.first,    last = bands.farm.last,    cols = bands.farm.cols,    outdoors = true,
              shore = true },                     -- the lake lies along its south edge
  -- indoors = a room Thea walks into through a door (src/map.lua doorAt)
  house   = { first = bands.house.first,   last = bands.house.last,   cols = bands.house.cols,   outdoors = false,
              indoors = true },
  barn    = { first = bands.barn.first,    last = bands.barn.last,    cols = bands.barn.cols,    outdoors = false,
              indoors = true },
  greenhouse = { first = bands.greenhouse.first, last = bands.greenhouse.last, cols = bands.greenhouse.cols,
              outdoors = false, indoors = true },
  house_up = { first = bands.house_up.first, last = bands.house_up.last, cols = bands.house_up.cols,
              outdoors = false, indoors = true },
  village = { first = bands.village.first, last = bands.village.last, cols = bands.village.cols, outdoors = true,
              place = "base.village",
              shore = true,                       -- the bay lies along its south edge
              lift = require("data.village").lift },
}
-- the farms and wild areas from data/places.lua (further down)
for name, r in pairs(extraRegions) do map.regions[name] = r end
-- the barn and the greenhouse lift off too, when data/interiors.lua has them
for name, t in pairs(farmRooms) do
  local r = map.regions[name]
  r.liftoff, r.look, r.outside = true, t.entry, "farm"
end
-- the town rooms (above): indoors, and their roofs lift off (src/liftoff.lua)
for _, t in ipairs(townRooms) do
  local b = bands[t.region]
  map.regions[t.region] = { first = b.first, last = b.last, cols = b.cols, outdoors = false, indoors = true,
                            liftoff = true, look = t.entry, outside = t.outside, above = t.above }
end

-- Broken things on the farm at the start (data/repairs.lua): fence gaps and
-- the old dock, found by tile. map.isMended (filled in by src/farm.lua) says
-- which have been mended.
map.repairs = require("data.repairs")
local repairAt = {}                    -- "col,row" -> its entry in data/repairs.lua
for _, rep in ipairs(map.repairs) do
  for i, t in ipairs(rep.tiles) do
    repairAt[t[1] .. "," .. (map.regions.farm.first + t[2] - 1)] = { rep = rep, index = i }
  end
end
function map.isMended(id) return false end
-- The repair at this tile while it's still broken: its entry and which of its
-- tiles this is (1 = the first). nil if nothing broken is here.
function map.brokenAt(col, row)
  local hit = repairAt[col .. "," .. row]
  if hit and not map.isMended(hit.rep.id) then return hit.rep, hit.index end
end
-- (the same, mended or not)
function map.repairAt(col, row)
  local hit = repairAt[col .. "," .. row]
  return hit and hit.rep, hit and hit.index
end

-- The roads out, through the woods around each place: tiles beyond the edge
-- that are a road instead of trees (so the way out is easy to see)
map.roadsOut = {}
-- The farm's way out: the gap in its top fence (the "d" letters on row 1)
do
  local c1, c2
  for col = 1, map.cols do
    if layout[1]:sub(col, col) == "d" then c1 = c1 or col; c2 = col end
  end
  map.farmExit = { c1 = c1, c2 = c2 }
  for row = -17, 0 do                                                               -- north of the farm
    for col = c1, c2 do map.roadsOut[col .. "," .. row] = "path" end
  end
end
-- west of the village (cobbles) and of each farm and wild area (dirt): a road from each Z
for name, r in pairs(map.regions) do
  for row = r.first, r.last do
    if layout[row]:sub(1, 1) == "Z" then
      for col = -9, 0 do map.roadsOut[col .. "," .. row] = name == "village" and "cobble" or "path" end
    end
  end
end
-- (remembered by number after the first look: building "col,row" strings
-- every frame was slow on the handheld; the roads out never change)
local roadCache = {}
function map.roadOut(col, row)
  local key = (row + 1000) * 8192 + col + 1000
  local v = roadCache[key]
  if v == nil then v = map.roadsOut[col .. "," .. row] or false; roadCache[key] = v end
  return v or nil
end
-- Woods kept clear so the road out can be seen: a clearing either side of
-- the farm's road north (the village's road runs west, with nothing in front of it)
function map.clearOfTrees(col, row)
  -- (the trees' tall crowns reach up the screen, so trees just south of a
  -- road would hide it: keep three rows clear on that side, one on the other)
  if map.roadOut(col, row) or map.roadOut(col, row + 1) then return true end
  for d = 1, 3 do if map.roadOut(col, row - d) then return true end end
  return row <= 0 and col >= map.farmExit.c1 - 3 and col <= map.farmExit.c2 + 3
end

-- Which place a row belongs to (nil for the gaps between them)
-- (remembered per row after the first look; the places never move)
local regionCache = {}
function map.regionOfRow(row)
  local v = regionCache[row]
  if v == nil then
    v = false
    for name, r in pairs(map.regions) do
      if row >= r.first and row <= r.last then v = name end
    end
    regionCache[row] = v
  end
  return v or nil
end
function map.regionAt(col, row) return map.regionOfRow(row) end

-- Is this row on Thea's own farm, its buildings included? Farm tools and
-- building stay there (Hans, 2026-12-23).
local FARM_ROOMS = { farm = true, house = true, house_up = true, barn = true, greenhouse = true }
function map.onFarm(row)
  local name = map.regionOfRow(row)
  if not name then return true end
  return FARM_ROOMS[name] or map.regions[name].outside == "farm"
end

-- Where Thea starts (in pixels, at her feet): just outside the front door.
-- (A first guess here; the real spot is worked out from the farmhouse plan
-- further down, by the porch.)
map.startX, map.startY = 5.5 * map.TILE, 6.6 * map.TILE
-- just inside the farm's way in, where a new game begins after the intro
-- (the same spot as "place" in data/cutscenes.lua's intro)
map.gateX, map.gateY = 39 * map.TILE, 3.5 * map.TILE + (map.regions.farm.first - 1) * map.TILE
-- (Where she wakes up and where she comes in are worked out further down,
-- from where the bed and the way out are in the layout.)
-- Where the raccoon comes in: just outside the gap in the top fence
-- (worked out further down, from where the gap is in the layout)

-- The letter at a column and row (counting from 1). Outside the map = fence.
function map.letter(col, row)
  local line = layout[row]
  if not line or col < 1 or col > #line then return "f" end
  return line:sub(col, col)
end

-- The column and row of the tile under game pixel (x, y)
function map.tileOf(x, y)
  return math.floor(x / map.TILE) + 1, math.floor(y / map.TILE) + 1
end

-- Returns the letter for the tile under game pixel (x, y).
function map.tileAt(x, y)
  return map.letter(map.tileOf(x, y))
end

-- The hills of the wild places (data/places.lua "hills") and of the village
-- (data/village.lua "hills"), worked out once.
-- Each hill is a round mound that rises smoothly from its edge to its top
-- (no steps or square terraces: Hans, 2026-12-06). Hills that overlap add
-- up into ridges. Near water the ground flattens out, so creeks, ponds and
-- the beach stay down at the water's level. Heights are kept to one decimal.
local hillHeight = {}          -- (row * 4096 + col) -> height, only where it isn't 0
local function smooth(s) return s * s * (3 - 2 * s) end
local WATERY = { ["~"] = true, ["+"] = true, F = true, ["="] = true }
-- levels = flat shelves cut into the slopes: { col, row, how far they reach, height }
local function addHills(r, hills, extraWet, maxHeight, levels)
  maxHeight = maxHeight or 7       -- the tallest a hill may get (a place can allow more)
  -- how far each tile is from the nearest water, in tiles: two sweeps over
  -- the place (quick, even for the big village with its bay)
  local cols, rows = r.cols, r.last - r.first + 1
  local far = {}
  local function at(c, rr) return far[(rr - 1) * cols + c] end
  for rr = 1, rows do
    for c = 1, cols do
      local wet = WATERY[layout[r.first + rr - 1]:sub(c, c)] or (extraWet and extraWet[(r.first + rr - 1) * 4096 + c])
      far[(rr - 1) * cols + c] = wet and 0 or 999
    end
  end
  local D = 1.414
  for rr = 1, rows do                       -- top-left to bottom-right
    for c = 1, cols do
      local i, v = (rr - 1) * cols + c, far[(rr - 1) * cols + c]
      if c > 1 then v = math.min(v, at(c - 1, rr) + 1) end
      if rr > 1 then
        v = math.min(v, at(c, rr - 1) + 1)
        if c > 1 then v = math.min(v, at(c - 1, rr - 1) + D) end
        if c < cols then v = math.min(v, at(c + 1, rr - 1) + D) end
      end
      far[i] = v
    end
  end
  for rr = rows, 1, -1 do                   -- and back again
    for c = cols, 1, -1 do
      local i, v = (rr - 1) * cols + c, far[(rr - 1) * cols + c]
      if c < cols then v = math.min(v, at(c + 1, rr) + 1) end
      if rr < rows then
        v = math.min(v, at(c, rr + 1) + 1)
        if c < cols then v = math.min(v, at(c + 1, rr + 1) + D) end
        if c > 1 then v = math.min(v, at(c - 1, rr + 1) + D) end
      end
      far[i] = v
    end
  end
  for row = r.first, r.last do
    for col = 1, r.cols do
      local h = 0
      for _, hill in ipairs(hills) do
        -- hill rows count from the place's own top row
        local d = math.sqrt((col - hill[1]) ^ 2 + (row - (r.first - 1 + hill[2])) ^ 2)
        if d < hill[3] then h = h + hill[4] * smooth(1 - d / hill[3]) end
      end
      for _, l in ipairs(levels or {}) do
        local d = math.sqrt((col - l[1]) ^ 2 + (row - (r.first - 1 + l[2])) ^ 2)
        -- (flat over its inner half, then easing into the slope)
        if d < l[3] then h = h + (l[4] - h) * smooth(math.min(1, 2 * (1 - d / l[3]))) end
      end
      if h > 0 then
        local near = at(col, row - r.first + 1)
        h = h * smooth(math.max(0, math.min(1, (near - 1) / 3)))
        h = math.floor(math.min(h, maxHeight) * 10 + 0.5) / 10
        if h > 0 then hillHeight[row * 4096 + col] = h end
      end
    end
  end
end
for _, r in pairs(extraRegions) do
  local def = placesData.places[r.place]
  if def.hills then addHills(r, def.hills, nil, def.maxHeight, def.levels) end
end
addHills(map.regions.village, require("data.village").hills or {})
-- the farm's rolling hills (the "hills" circles in data/maps/farm.tmx); its ponds are plot heights,
-- not letters, so they're passed in as water too
do
  local terrain = require("data.terrain")
  local ponds = {}
  for _, t in ipairs(terrain.start) do
    if t[3] < 0 then ponds[t[2] * 4096 + t[1]] = true end
  end
  addHills(map.regions.farm, farmMap.hills or {}, ponds)
  map.regions.farm.lift = terrain.lift
  map.regions.farm.shade = terrain.shade
end
function map.groundHeight(col, row) return hillHeight[row * 4096 + col] or 0 end

-- How high the ground is at a tile: 0 = level, above = raised, below 0 =
-- water. src/farm.lua fills this in once the farm exists.
function map.heightAt(col, row) return map.groundHeight(col, row) end

-- How much of a tile's height is a man-made step (earth dug out or piled
-- up), which walking treats as a real step. Natural hills don't count:
-- they're smooth slopes anyone can walk up (src/player.lua). src/farm.lua
-- fills this in for the farm's plots.
function map.stepAt(col, row) return 0 end

-- Fences, the well, the house, trees, walls and furniture block walking,
-- but only the part of their tile they really fill: a tree blocks at its
-- trunk, a fence along its rails, a wall is a thin strip at the edge of
-- the room. Each shape is a list of boxes in pixels, measured from the
-- tile's top-left corner: { left, top, right, bottom }. A box may reach
-- past its own tile (below 0 or past 24), like the bed tucked into the corner.
local FULL = { { 0, 0, 24, 24 } }
local PLANT_TRUNK = { { 8, 8, 16, 16 } }   -- a tree from data/plants.lua
local PLANT_SHRUB = { { 5, 6, 19, 18 } }   -- a shrub: most of its tile
local plantOfTile = {}                     -- (row * 4096 + col) -> its plant (filled in further down)
local partShapes = {}     -- (row * 4096 + col) -> extra boxes from building parts (the porch railing, below)
-- Is this door locked? (src/town_doors.lua fills this in: shops' hours, homes)
function map.doorLocked(col, row) return false end
local SHAPES = {
  -- a front door: walk onto it to go in, unless it's locked
  D = function(col, row) if map.doorLocked(col, row) then return FULL end end,
  X = FULL, n = FULL,                       -- the house from outside, a cave's rock; nothing
  N = { { 6, 9, 18, 15 } },                 -- the village notice board
  G = { { 8, 8, 16, 16 } },                 -- a village gatepost
  M = { { 8, 8, 16, 16 } },                 -- tree trunks
  P = { { 8, 8, 16, 16 } },
  Y = { { 9, 9, 15, 15 } },                 -- the birch is slimmer
  O = { { 7, 7, 17, 17 } },                 -- the oak is stout
  w = { { 3, 3, 21, 21 } },                 -- the well
  ["~"] = FULL,                             -- open water in the wild places
  t = { { 8, 8, 16, 16 } },                 -- a wild tree's trunk
  ["*"] = { { 8, 8, 16, 16 } },             -- a shade tree in the village
  ["!"] = {},                               -- a market stall: bigger than its tile (data/town_things.lua "stall")
  ["-"] = { { 3, 8, 21, 16 } },             -- a bench and signpost
  ["^"] = { { 1, 3, 5, 7 }, { 1, 17, 5, 21 }, { 19, 3, 23, 7 }, { 19, 17, 23, 21 } },   -- the swings' legs
  ["/"] = { { 2, 6, 22, 13 } },             -- the slide
  ["["] = { { 3, 3, 21, 21 } },             -- the climbing frame
  ["]"] = {},                               -- the sandbox: step right in
  -- the farmhouse's bathroom (data/farmhouse.lua), and rotten boards upstairs
  ["{"] = function(col, row)                -- the bathtub (two tiles), along the back or the right wall
    if map.letter(col, row - 1) == "{" or map.letter(col, row + 1) == "{" then return { { 18, 1, 42, 23 } } end
    return { { 1, 4, 24, 21 } }
  end,
  ["}"] = { { 5, 3, 19, 19 } },             -- the toilet
  ["|"] = { { 6, 2, 20, 14 } },             -- the bathroom sink
  ["$"] = FULL,                             -- broken floorboards: roped off
  -- the flight of stairs, with a rail down its right side (against the wall:
  -- as wide as a doorway, so it's easy to walk into), and its top step
  ["`"] = function(col, row)
    if map.onWall(col, row) then return { { 0, 0, 3, 24 }, { 27, 0, 30, 24 } } end
    return { { 0, 0, 3, 24 } }
  end,
  ["<"] = function(col, row)
    if map.letter(col, row + 1) ~= "`" then return nil end
    if map.onWall(col, row) then return { { 0, 0, 3, 24 }, { 27, 0, 30, 24 }, { 0, 0, 27, 3 } } end
    return { { 0, 0, 3, 24 } }
  end,
  -- the stairwell upstairs: railed, but open at the back, where she steps in
  [">"] = function(col, row)
    if map.onWall(col, row) then return { { 0, 0, 3, 24 }, { 27, 0, 30, 24 }, { 0, 21, 27, 24 } } end
    return { { 0, 0, 3, 24 } }
  end,
  ['"'] = { { 2, 2, 22, 22 } },             -- the shower
  ["\\"] = { { 5, 5, 19, 19 } },            -- the lighthouse's great lamp
  ["("] = { { 3, 1, 19, 23 } },             -- a shop counter (data/interiors.lua)
  [")"] = { { 2, 2, 22, 13 } },             -- shelves of goods
  ["@"] = function(col, row)                 -- the fireplace, against the left or the back wall
    if map.backTo(col, row) == "back" then return { { 1, 0, 23, 14 } } end
    return { { 0, 1, 14, 23 } }
  end,
  k = { { 5, 7, 19, 17 } },                 -- a beehive
  J = { { 1, 3, 23, 21 } },                 -- a stopped tractor
  U = { { 3, 3, 21, 21 } },                 -- a grain bin
  L = { { 2, 9, 22, 15 } },                 -- a driftwood log
  e = { { 6, 7, 18, 17 } },                 -- a boulder (the North Woods)
  p = { { 2, 9, 22, 15 } },                 -- a mossy log
  V = { { 8, 8, 16, 16 } },                 -- an old dead snag
  I = { { 4, 4, 20, 18 } },                 -- the fox den's mound
  F = FULL,                                 -- the beaver lodge, out in the pond
  R = { { 3, 9, 21, 14 } },                 -- the tool rack
  Q = { { 9, 9, 15, 15 } },                 -- the mailbox post
  S = { { 2, 5, 22, 19 } },                 -- the farm stand
  T = { { 4, 4, 20, 20 } },                 -- the table
  K = { { 0, 3, 18, 21 } },                 -- the stove, against the kitchen's left wall
  u = { { 0, 2, 16, 22 } },                 -- the kitchen counter and sink
  i = { { 0, 3, 16, 21 } },                 -- the old fridge
  C = { { 8, 8, 16, 16 } },                 -- a chair
  o = { { 0, 5, 24, 19 } },                 -- the sofa (three tiles long)
  z = { { 3, 4, 21, 14 } },                 -- a bookshelf
  q = { { 3, 0, 21, 11 } },                 -- a dresser, against the back wall
  -- another bed, two tiles long (head at the top)
  y = function(col, row)
    if map.letter(col, row - 1) == "y" then return { { 3, 0, 21, 20 } } end
    return { { 3, 3, 21, 24 } }
  end,
  -- a box of junk, until Thea has sorted it out (src/house.lua)
  A = function(col, row)
    if map.boxGone(col, row) then return {} end
    return { { 3, 3, 21, 21 } }
  end,
  -- the bed is two tiles long, tucked into the corner of the room
  B = function(col, row)
    if map.letter(col, row - 1) == "B" then return { { -18, -24, 2, -2 } } end
    return { { -18, -18, 2, 0 } }
  end,
  -- a fence: a post in the middle, rails out to the fences beside it
  f = function(col, row)
    if map.brokenAt(col, row) then return {} end      -- a fallen span: walk right through
    local boxes = { { 9, 9, 15, 15 } }
    local function fence(c, r) return map.letter(c, r) == "f" and not map.brokenAt(c, r) end
    if fence(col - 1, row) then table.insert(boxes, { 0, 10, 12, 14 }) end
    if fence(col + 1, row) then table.insert(boxes, { 12, 10, 24, 14 }) end
    if fence(col, row - 1) then table.insert(boxes, { 10, 0, 14, 12 }) end
    if fence(col, row + 1) then table.insert(boxes, { 10, 12, 14, 24 }) end
    return boxes
  end,
  -- a wall: a thin strip on the room's outer edge, so the floor reaches
  -- most of the way into the wall's tile
  W = function(col, row) return map.wallStrips(col, row) end,
  -- inside the barn and the greenhouse
  ["%"] = { { 3, 5, 21, 21 } },             -- hay bales
  _ = { { 1, 6, 23, 18 } },                 -- the feed trough
  ["#"] = { { 2, 0, 22, 12 } },             -- nesting boxes, against the back wall
  [":"] = { { 1, 1, 23, 23 } },             -- a raised bed
  -- a dock: walk out along it, but a broken one only holds at its first plank
  ["="] = function(col, row)
    local rep, i = map.brokenAt(col, row)
    if rep and i > 1 then return FULL end
    return {}
  end,
  [";"] = { { 0, 3, 14, 21 } },             -- the potting bench, against the left wall
}

-- Is this building still a ruin (data/places.lua "ruin")? src/farm.lua
-- fills this in: it remembers which have been rebuilt.
function map.isRuined(def) return false end

-- Has this box of junk been sorted out? (src/house.lua fills this in)
function map.boxGone(col, row) return false end

-- Stairs that stand against a room's left wall, on the wall's own tile?
-- (Walls are thin, so there's just room for them; the wall is drawn too.)
function map.onWall(col, row)
  local ch = map.letter(col, row)
  if ch ~= "`" and ch ~= "<" and ch ~= ">" then return false end
  return col == map.roomAt(row).x / map.TILE + 1
end

-- Which wall is right behind this tile's furniture: "back", "left" or nil.
-- The farmhouse's walls are thin strips on the far edge of their tiles, so its
-- furniture stands ON the wall's tile (row 1, or column 1), right against the
-- wall, like the stairs above (Hans, 2026-12-22: the fridge stood out in the
-- room). second = true if so. The town's walls hug the floor (see below), so
-- there the furniture stands on the floor tile beside the wall.
function map.backTo(col, row)
  local ch, r = map.letter(col, row), map.roomAt(row)
  if ch ~= "W" and ch ~= "E" and map.isInside(col, row) then
    if row == r.y / map.TILE + 1 then return "back", true end
    if col == r.x / map.TILE + 1 then return "left", true end
  end
  if map.letter(col, row - 1) == "W" then return "back", false end
  if map.letter(col - 1, row) == "W" then return "left", false end
end

-- How far right a shower slides to stand snug in the farmhouse's back right
-- corner (Hans, 2026-12-22): the thin right wall leaves a gap past the last
-- floor tile. 0 for anything else.
function map.cornerSlide(col, row)
  local _, onTile = map.backTo(col, row)
  return onTile and map.letter(col, row) == '"' and map.letter(col + 1, row) == "W" and 19 or 0
end

-- The floor of a room, inside its walls, in world pixels: x0, y0, x1, y1
function map.floorOf(region)
  local r, look = map.rooms[region], map.regions[region].look
  local thin, hug = 6, look and map.TILE or 6        -- (a town room's back walls hug the floor)
  return r.x + hug, r.y + hug, r.x + r.w - thin, r.y + r.h - thin
end

-- The wall strips of a wall tile (a corner has two). Outer walls sit on
-- the house's edge; inner walls run through the middle of their tile,
-- joining up with the walls next to them.
function map.wallStrips(col, row)
  local r, T = map.roomAt(row), map.TILE
  local top, left = r.y / T + 1, r.x / T + 1
  local bottom, right = (r.y + r.h) / T, (r.x + r.w) / T
  local strips = {}
  -- A walk-in building's room (data/interiors.lua) is its footprint with a
  -- ring of wall tiles just outside it, so those walls hug the floor (the
  -- inner side of their tile), where the building's painted walls stand
  -- (Hans 2026-12-22: the boathouse didn't line up inside and out). Its
  -- front wall is on the footprint's front row (or, with a side door, its
  -- right wall is on the footprint's last column): those stay at the edge.
  local look = map.regions[map.regionOfRow(row) or ""]
  look = look and look.look
  if look then
    local side = look.side == "right"
    local snug = { top = true, left = true, bottom = side, right = not side }
    local c1, c2 = left + (snug.left and 1 or 0), right - (snug.right and 1 or 0)
    local r1, r2 = top + (snug.top and 1 or 0), bottom - (snug.bottom and 1 or 0)
    if row == top and col >= c1 and col <= c2 then table.insert(strips, { 0, 18, 24, 24, top = true }) end
    if row == bottom and col >= c1 and col <= c2 then
      table.insert(strips, snug.bottom and { 0, 0, 24, 6 } or { 0, 18, 24, 24 })
    end
    if col == left and row >= r1 and row <= r2 then table.insert(strips, { 18, 0, 24, 24, left = true }) end
    if col == right and row >= r1 and row <= r2 then
      table.insert(strips, snug.right and { 0, 0, 6, 24 } or { 18, 0, 24, 24 })
    end
    -- where two hugging walls meet, a small post fills the corner
    local function post(b) b.notch = true; table.insert(strips, b) end
    if row == top and col == left then post({ 18, 18, 24, 24, top = true }) end
    if row == top and col == right and snug.right then post({ 0, 18, 6, 24, top = true }) end
    if row == bottom and col == left and snug.bottom then post({ 18, 0, 24, 6, left = true }) end
    if row == bottom and col == right and snug.bottom and snug.right then post({ 0, 0, 6, 6 }) end
    return strips
  end
  if row == top then table.insert(strips, { 0, 0, 24, 6, top = true }) end
  if row == bottom then table.insert(strips, { 0, 18, 24, 24 }) end
  if col == left then table.insert(strips, { 0, 0, 6, 24, left = true }) end
  if col == right then table.insert(strips, { 18, 0, 24, 24 }) end
  if #strips == 0 then
    -- an inner wall: a thin strip from the middle toward each wall beside it
    local function wall(c, rr) return map.letter(c, rr) == "W" end
    if wall(col - 1, row) then table.insert(strips, { 0, 9, 15, 15 }) end
    if wall(col + 1, row) then table.insert(strips, { 9, 9, 24, 15 }) end
    if wall(col, row - 1) then table.insert(strips, { 9, 0, 15, 15 }) end
    if wall(col, row + 1) then table.insert(strips, { 9, 9, 15, 24 }) end
    for _, s in ipairs(strips) do s.inner = true end
  end
  return strips
end

-- How far furniture standing on a wall tile reaches into the room, wall included
local WALL_DEPTH = { K = 24, u = 21, i = 23, ["@"] = 30, q = 18, z = 18, ["}"] = 22, ["|"] = 19, ['"'] = 28 }

-- The boxes a tile blocks (an empty list if it can be walked through)
function map.shapeOf(col, row)
  if col < 1 or col > map.cols or row < 1 or row > map.rows then return FULL end   -- off the map
  local ch = map.letter(col, row)
  if ch:match("%d") or ch == "&" then                    -- a building
    -- a ruin is only its low foundation walls, round the edge of its footprint
    local b = map.buildingAt(col, row)
    if b and b.def and map.isRuined(b.def) and b.def.ruin == "burnt" then
      local walls = {}
      if col == b.col1 then walls[#walls + 1] = { 0, 0, 5, 24 } end
      if col == b.col2 then walls[#walls + 1] = { 19, 0, 24, 24 } end
      if row == b.row1 then walls[#walls + 1] = { 0, 0, 24, 5 } end
      if row == b.row2 then walls[#walls + 1] = { 0, 19, 24, 24 } end
      return walls
    end
    -- the open workshop: posts, the bench and the rack (data/workshop.lua), and floor to walk on
    if b and b.def and b.def.open and not map.isRuined(b.def) then
      return b.def.open.solid[(col - b.col1) .. "," .. (row - b.row1)] or {}
    end
    return FULL
  end
  local shape = SHAPES[ch]
  -- furniture on the farmhouse's wall tiles: the wall, and as far out as it stands
  if ch ~= "W" and WALL_DEPTH[ch] then
    local side, onTile = map.backTo(col, row)
    local slide = onTile and map.cornerSlide(col, row) or 0
    if slide > 0 then return { { 0, 0, 24, 6 }, { slide, 0, 42, WALL_DEPTH[ch] } } end
    if onTile then
      return side == "back" and { { 0, 0, 24, WALL_DEPTH[ch] } } or { { 0, 0, WALL_DEPTH[ch], 24 } }
    end
  end
  if type(shape) == "function" then shape = shape(col, row) end
  -- a tree or shrub from data/plants.lua: a trunk, or the shrub's stems
  local plant = plantOfTile[row * 4096 + col]
  if plant then shape = plant.def.form == "tree" and PLANT_TRUNK or PLANT_SHRUB end
  local extra = partShapes[row * 4096 + col]
  if extra then                                 -- a building part on this tile (the porch railing)
    local all = {}
    for _, b in ipairs(shape or {}) do all[#all + 1] = b end
    for _, b in ipairs(extra) do all[#all + 1] = b end
    return all
  end
  return shape or {}
end

-- Something the farm puts on a tile or takes away (src/farm.lua: rubble, the
-- pump): the boxes it blocks, or nil for none
function map.setPart(col, row, boxes) partShapes[row * 4096 + col] = boxes end

-- Makes a rectangle of the world solid, x1, y1 to x2, y2 in world pixels:
-- each tile it touches gets its piece. col, row = the tile it belongs to (so
-- facing any side of a market stall counts as facing the stall), if any.
function map.addSolid(x1, y1, x2, y2, col, row)
  local T = map.TILE
  for r = math.floor(y1 / T) + 1, math.ceil(y2 / T) do
    for c = math.floor(x1 / T) + 1, math.ceil(x2 / T) do
      local left, top = (c - 1) * T, (r - 1) * T
      local key = r * 4096 + c
      partShapes[key] = partShapes[key] or {}
      table.insert(partShapes[key], { math.max(x1 - left, 0), math.max(y1 - top, 0),
        math.min(x2 - left, T), math.min(y2 - top, T), col = col, row = row })
    end
  end
end

-- Which solid thing covers this point? Returns its tile (col, row), or
-- nothing. Shapes can spill into the tiles next door, so look there too.
function map.thingAt(x, y)
  local c0, r0 = map.tileOf(x, y)
  for row = r0 - 1, r0 + 1 do
    for col = c0 - 1, c0 + 1 do
      local lx, ly = x - (col - 1) * map.TILE, y - (row - 1) * map.TILE   -- where, from that tile's corner
      for _, b in ipairs(map.shapeOf(col, row)) do
        if lx >= b[1] and lx < b[3] and ly >= b[2] and ly < b[4] then return b.col or col, b.row or row end
      end
    end
  end
end

function map.isSolid(x, y)
  return map.thingAt(x, y) ~= nil
end

-- Is this tile indoors (the house, the barn or the greenhouse)?
function map.isInside(col, row)
  local r = map.regions[map.regionOfRow(row) or ""]
  return r ~= nil and r.indoors == true
end

-- The outline, in pixels, of every tile with one of these letters
-- (only in rows first to last, if given)
local function outline(letters, first, last)
  local c1, r1, c2, r2 = 99, 99999, 0, 0
  for row = first or 1, last or #layout do
    local line = layout[row]
    for col = 1, #line do
      if letters:find(line:sub(col, col), 1, true) then
        c1, r1 = math.min(c1, col), math.min(r1, row)
        c2, r2 = math.max(c2, col), math.max(r2, row)
      end
    end
  end
  return { x = (c1 - 1) * map.TILE, y = (r1 - 1) * map.TILE,
           w = (c2 - c1 + 1) * map.TILE, h = (r2 - r1 + 1) * map.TILE }
end
map.house = outline("X", 1, map.farmRows)      -- the house from outside (its door is set into it)

-- The farmhouse's porch railing (data/farmhouse.lua outside.porch): a thin
-- strip along the front of the porch, on the row in front of the house,
-- that blocks walking (Hans, 2026-12-09: "porch railing you can walk
-- through") except at the steps. A broken section (wear "rail") still
-- blocks: its rail hangs down across the gap.
do
  local porch = farmhouse.outside.porch
  local row = (map.house.y + map.house.h) / map.TILE + 1
  local edge = porch.depth - 3
  for col = porch.from, porch.to do
    if col < porch.steps or col > porch.stepsTo then
      partShapes[row * 4096 + col] = { { 0, edge, 24, edge + 3 } }
    end
  end
  -- and its two ends, so the porch can't be stepped onto from the side
  partShapes[row * 4096 + porch.from] = partShapes[row * 4096 + porch.from] or {}
  table.insert(partShapes[row * 4096 + porch.from], { 0, 0, 2, edge + 3 })
  partShapes[row * 4096 + porch.to] = partShapes[row * 4096 + porch.to] or {}
  table.insert(partShapes[row * 4096 + porch.to], { 22, 0, 24, edge + 3 })
  map.porchRow = row
  -- Where Thea starts a new farm (and where the intro leaves her): on the
  -- porch, just in front of the door. Worked out from the house plan, so it
  -- follows the house when its size changes (it was typed in by hand, and
  -- the smaller house of 2026-12-15 left her standing inside the walls).
  map.startX = (farmhouse.outside.door.col - 0.5) * map.TILE
  map.startY = map.house.y + map.house.h + porch.depth / 2
end

-- Is this world point up on the farmhouse porch (between the front wall and
-- the railing)? Thea and the animals stand on its floor there.
function map.onPorch(x, y)
  local porch = farmhouse.outside.porch
  local front = map.house.y + map.house.h
  return x >= (porch.from - 1) * map.TILE and x < porch.to * map.TILE
    and y >= front and y < front + porch.depth
end

-- Each indoor place's room, walls included (the house, the barn, the greenhouse)
map.rooms = {}
for name, r in pairs(map.regions) do
  if r.indoors then map.rooms[name] = outline("WE", r.first, r.last) end
end
map.room = map.rooms.house      -- the house's (older code asks for this one)
-- The room a row is in (the house's, if the row isn't indoors)
function map.roomAt(row)
  return map.rooms[map.regionOfRow(row) or ""] or map.room
end

-- Every tile with this letter, as a list of { col, row }
function map.find(letter)
  local found = {}
  for row, line in ipairs(layout) do
    for col = 1, #line do
      if line:sub(col, col) == letter then table.insert(found, { col = col, row = row }) end
    end
  end
  return found
end

-- Every tree on the farm: { col, row, def = its kind from data/trees.lua }
local treeKinds = require("data.trees")
map.trees = {}
for _, letter in ipairs({ "M", "P", "Y", "O" }) do   -- a fixed order, so branches fall the same way
  for _, t in ipairs(map.find(letter)) do
    t.def = treeKinds[letter]
    t.letter = letter                 -- which kind, for its picture (data/tree_art.lua)
    table.insert(map.trees, t)
  end
end
-- The trees and shrubs of data/plants.lua (nut trees, pawpaws, shrubs):
-- not letters in the rows, but a list of spots per region, put on the map
-- here. map.plants is every one of them, { col, row, id, def }; the trees
-- among them join map.trees too (so they're drawn, chopped and drop branches
-- like the others). The regions go in a fixed order, so both players agree.
local plantData = require("data.plants")
map.plants = {}
do
  local names = {}
  for name in pairs(plantData.places) do names[#names + 1] = name end
  table.sort(names)
  for _, name in ipairs(names) do
    local region = map.regions[name]
    for _, spot in ipairs(region and plantData.places[name] or {}) do
      local def = plantData.kinds[spot[1]]
      local p = { col = spot[2], row = region.first + spot[3] - 1, id = spot[1], def = def, region = name }
      table.insert(map.plants, p)
      plantOfTile[p.row * 4096 + p.col] = p
      if def.form == "tree" then
        -- (a tree def like data/trees.lua's: its id and name)
        table.insert(map.trees, { col = p.col, row = p.row, letter = p.id, plant = p,
                                  def = { id = p.id, name = def.name } })
      end
    end
  end
end
-- The plant (data/plants.lua) standing on this tile, if any
function map.plantAt(col, row) return plantOfTile[row * 4096 + col] end

-- Is there a tree at this tile? (stumps count: they're still a tree's place)
function map.isTree(col, row)
  local p = plantOfTile[row * 4096 + col]
  if p then return p.def.form == "tree" end
  return treeKinds[map.letter(col, row)] ~= nil
end
function map.treeDef(col, row)
  local p = plantOfTile[row * 4096 + col]
  if p then return p.def.form == "tree" and { id = p.id, name = p.def.name } or nil end
  return treeKinds[map.letter(col, row)]
end

-- The buildings (digits 1 to 9, and 0 for a tenth, in the layout): each one's outline in
-- tiles, and what it is. The digit is counted within each place, so the
-- village's 1 (the general store) and another town's 1 are different
-- buildings. What each is: data/village.lua for the village, and
-- data/places.lua for the farms and towns.
local villageData = require("data.village")
map.buildings = {}
local buildingOfTile = {}            -- (row * 4096 + col) -> its building
do
  -- Each building is one patch of the same letter: a digit, or "&" (the
  -- village's homes and other buildings). Two patches of the same digit are
  -- two buildings. They're found by spreading out from each new tile.
  local function rowSize(col, row)
    for _, m in ipairs(villageData.more) do
      if m.size and m.at[1] == col and m.at[2] == row - map.regions.village.first + 1 then return m.size end
    end
  end
  local function isBuilding(ch) return ch:match("%d") or ch == "&" end
  for row, line in ipairs(layout) do
    for col = 1, #line do
      local ch = line:sub(col, col)
      if isBuilding(ch) and not buildingOfTile[row * 4096 + col] then
        local region = map.regionOfRow(row)
        local b = { number = tonumber(ch) or ch, region = region, col1 = col, row1 = row, col2 = col, row2 = row }
        local todo = { { col, row } }
        buildingOfTile[row * 4096 + col] = b
        -- buildings wall to wall (the Harbour Street row) say how big each one
        -- is, or the whole row would count as one patch
        local size = region == "village" and ch == "&" and rowSize(col, row)
        if size then
          b.col2, b.row2, todo = col + size[1] - 1, row + size[2] - 1, {}
          for r = row, b.row2 do
            for c = col, b.col2 do buildingOfTile[r * 4096 + c] = b end
          end
        end
        while #todo > 0 do
          local c, r = todo[#todo][1], todo[#todo][2]
          todo[#todo] = nil
          b.col1, b.row1 = math.min(b.col1, c), math.min(b.row1, r)
          b.col2, b.row2 = math.max(b.col2, c), math.max(b.row2, r)
          for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
            local nc, nr = c + d[1], r + d[2]
            if map.letter(nc, nr) == ch and not buildingOfTile[nr * 4096 + nc] then
              buildingOfTile[nr * 4096 + nc] = b
              todo[#todo + 1] = { nc, nr }
            end
          end
        end
        -- what it is: data/village.lua for the village (the "&" ones are
        -- listed by their top-left tile), data/places.lua for the farms and towns
        local place = map.regions[region].place
        local own = placesData.places[place] and placesData.places[place].buildings
        if region == "village" and ch == "&" then
          local top = map.regions.village.first
          for _, m in ipairs(villageData.more) do
            if m.at[1] == b.col1 and m.at[2] == b.row1 - top + 1 then b.def = m end
          end
          b.def = b.def or villageData.home
        elseif region == "village" then
          b.def = villageData.buildings[b.number]
        elseif region == "farm" then
          b.def = placesData.farmBuildings[b.number]      -- the barn and the like
        else
          b.def = (own and own[b.number]) or placesData.buildings[b.number]
        end
        table.insert(map.buildings, b)
      end
    end
  end
end
function map.buildingAt(col, row) return buildingOfTile[row * 4096 + col] end
-- Each town room knows its building, and the building its room
for _, t in ipairs(townRooms) do
 if not t.above then
  local b = buildingOfTile[(map.regions[t.outside].first + t.row - 1) * 4096 + t.col]
  b.inside = t.region
  map.regions[t.region].building = b
 end
end

-- Buildings stand on level ground: on a hillside the ground under each one
-- is levelled to the height at its middle, easing back into the slope
-- around it (like a house dug into a bank). b.height = that level.
for _, b in ipairs(map.buildings) do
  local mid = hillHeight[math.floor((b.row1 + b.row2) / 2) * 4096 + math.floor((b.col1 + b.col2) / 2)] or 0
  b.height = mid
  do
    for row = b.row1 - 2, b.row2 + 2 do
      for col = b.col1 - 2, b.col2 + 2 do
        local key = row * 4096 + col
        -- how far outside the building (0 = under it, 1, 2 = around it)
        local out = math.max(b.col1 - col, col - b.col2, b.row1 - row, row - b.row2, 0)
        local h = hillHeight[key] or 0
        local k = out == 0 and 1 or (out == 1 and 0.6 or 0.25)
        h = h + (mid - h) * k
        h = math.floor(h * 10 + 0.5) / 10
        hillHeight[key] = h ~= 0 and h or nil
      end
    end
  end
end

-- Where Thea arrives in the village from the area map: on the road, just
-- in from the way out (Z); and on the farm: just inside the gap in the fence
do
  local z = map.find("Z")[1]
  map.villageEntryX, map.villageEntryY = (z.col + 1.5) * map.TILE, (z.row - 0.5) * map.TILE
  -- on the farm: on the lane, just inside the gap in the top fence
  map.farmEntryX, map.farmEntryY = map.farmExit.c1 * map.TILE, 2.5 * map.TILE
  -- and the raccoon comes and goes just outside it
  map.doorX, map.doorY = map.farmExit.c1 * map.TILE, -15
end
-- Where Thea arrives in any place with a road out (Z): just in from it,
-- facing in. (Two Z rows side by side: she arrives between them.)
function map.entryOf(regionName)
  local r = map.regions[regionName]
  for row = r.first, r.last do
    for col = 1, map.cols do
      if map.letter(col, row) == "Z" then
        local y = (row - 0.5) * map.TILE
        if map.letter(col, row + 1) == "Z" then y = row * map.TILE end
        return (col + 1.5) * map.TILE, y
      end
    end
  end
end

-- The doors between the farm and the rooms inside. Each farm door ("D" on
-- the farm) leads into the room of whatever it's set into: the house (X), or
-- a farm building whose data/places.lua entry says inside = "barn" and so on.
-- Each room has one way out (E). For each door: col, row = the door on the
-- farm; region = the room; exit = the E tile; inX, inY = where Thea stands
-- after coming in (just above the way out); outX, outY = where she stands
-- after coming out (just below the door).
map.doors = {}
do
  local exits = {}
  for name, r in pairs(map.regions) do
    if r.indoors then
      for row = r.first, r.last do
        local col = layout[row]:find("E", 1, true)
        if col then exits[name] = { col = col, row = row } end
      end
    end
  end
  for _, d in ipairs(map.find("D")) do
    do
      local region, b
      if d.row <= map.farmRows and map.letter(d.col, d.row - 1) == "X" then region = "house"
      else
        -- a farm building's (data/places.lua inside) or a town room's (data/interiors.lua)
        b = map.buildingAt(d.col, d.row - 1)
        region = b and (b.inside or (b.def and b.def.inside))
      end
      local e = region and exits[region]
      if e and map.regions[region].look and map.regions[region].look.side == "right" then
        -- a door in a right-hand wall: in to the left of the way out, out to the right of the door
        table.insert(map.doors, { col = d.col, row = d.row, region = region, exit = e, building = b, side = "right",
          inX = (e.col - 1.4) * map.TILE, inY = (e.row - 0.5) * map.TILE,
          outX = (d.col + 0.4) * map.TILE, outY = (d.row - 0.5) * map.TILE })
      elseif e then
        table.insert(map.doors, { col = d.col, row = d.row, region = region, exit = e, building = b,
          inX = (e.col - 0.5) * map.TILE, inY = (e.row - 1.4) * map.TILE,
          outX = (d.col - 0.5) * map.TILE, outY = (d.row + 0.6) * map.TILE })
      end
    end
  end
end
-- A boat slip works like a door too, but only a rowboat goes through it:
-- the gap in the boathouse's front wall pairs with the water just outside.
for name, r in pairs(map.regions) do
  local out = r.look and r.look.slipOut
  if out then
    local v = map.regions[r.outside or "village"]
    local gap = { col = r.look.slip + 1, row = r.last }
    table.insert(map.doors, { col = out.col, row = v.first + out.row - 1, region = name, exit = gap, boat = true,
      inX = (gap.col - 0.5) * map.TILE, inY = (gap.row - 1.5) * map.TILE,
      outX = (out.col - 0.5) * map.TILE, outY = (v.first + out.row - 0.5) * map.TILE })
  end
end

-- A cave's mouth works like a door too (data/places.lua "mouth"), though the
-- cave has no room to look into: the view zooms through (main.lua doorway).
for name, r in pairs(map.regions) do
  local mouth = r.place and placesData.places[r.place] and placesData.places[r.place].mouth
  if mouth then
    local cave, exit = map.regions[mouth.into], nil
    for row = cave.first, cave.last do
      local col = layout[row]:find("E", 1, true)
      if col then exit = { col = col, row = row } end
    end
    local row = r.first + mouth[2] - 1
    table.insert(map.doors, { col = mouth[1], row = row, region = mouth.into, exit = exit, cave = true,
      inX = (exit.col - 0.5) * map.TILE, inY = (exit.row - 1.4) * map.TILE,
      outX = (mouth[1] - 0.7) * map.TILE, outY = (row + 0.6) * map.TILE })
  end
end

-- The farmhouse's stairs work like a door. Thea walks up the flight (`)
-- and onto the top step (<): the attic takes over and she comes out just
-- above the stairwell (>). Stepping into the stairwell brings her back down,
-- onto the top of the flight, to walk down (src/world_draw.lua lifts her
-- as she goes, so the view doesn't jump).
do
  local up, down = map.find("<")[1], map.find(">")[1]
  if up and down then
    local flight = map.letter(up.col, up.row + 1) == "`"
    local along = map.onWall(up.col, up.row) and 15 or 12       -- the middle of the steps
    table.insert(map.doors, { col = up.col, row = up.row, region = "house_up", exit = down, stairs = true,
      inX = (down.col - 1) * map.TILE + along, inY = (down.row - 1.4) * map.TILE,
      outX = (up.col - 1) * map.TILE + along, outY = (up.row + (flight and 0.15 or 0.6)) * map.TILE })
  end
end

-- A spiral staircase (the lighthouse): stepping onto it ("?") goes up to
-- the floor above, coming out in front of its hatch ("'"); stepping into the
-- hatch comes back down, in front of the stairs.
for name, r in pairs(map.regions) do
  if r.above then
    local below = map.regions[r.above]
    local up, hatch
    for row = below.first, below.last do
      local c = layout[row]:find("?", 1, true)
      if c then up = { col = c, row = row } end
    end
    for row = r.first, r.last do
      local c = layout[row]:find("'", 1, true)
      if c then hatch = { col = c, row = row } end
    end
    if up and hatch then
      table.insert(map.doors, { col = up.col, row = up.row, region = name, exit = hatch, stairs = true,
        inX = (hatch.col - 0.5) * map.TILE, inY = (hatch.row + 0.5) * map.TILE,     -- just in front of each
        outX = (up.col - 0.5) * map.TILE, outY = (up.row + 0.5) * map.TILE })
    end
  end
end

-- How far up the flight of stairs a point is: 0 at the bottom to 1 at the
-- top, or nil off the stairs
function map.stairRise(x, y)
  local col, row = map.tileOf(x, y)
  local ch = map.letter(col, row)
  if ch == "<" then return 1 end
  if ch ~= "`" then return nil end
  return math.max(0, math.min(1, 1 - (y / map.TILE - (row - 1))))
end

-- Is there a door at this tile? Returns the door and whether walking onto
-- it goes in (true) or out (false)
function map.doorAt(col, row)
  for _, d in ipairs(map.doors) do
    -- (a ruin's doorway is just a gap in its foundation: nothing to go into)
    local ruin = d.building and map.isRuined(d.building.def)
    if d.col == col and d.row == row and not ruin then return d, true end
    if d.exit.col == col and d.exit.row == row then return d, false end
  end
end

-- Where she wakes up: beside the lower half of the bed
do
  local bed = map.find("B")[2]
  map.bedsideX, map.bedsideY = (bed.col + 0.5) * map.TILE, (bed.row - 0.4) * map.TILE
  -- Where she stands after coming in the front door: just above the way out
  local exit = map.find("E")[1]
  map.entryX, map.entryY = (exit.col - 0.5) * map.TILE, (exit.row - 1.4) * map.TILE
end


-- Which fence piece fits at (col, row)? It depends on whether its
-- neighbours are fences too, so rails join up and corners look right.
local function fenceTile(col, row)
  local function isFence(c, r) return layout[r] ~= nil and layout[r]:sub(c, c) == "f" end
  local up, down = isFence(col, row - 1), isFence(col, row + 1)
  local left, right = isFence(col - 1, row), isFence(col + 1, row)
  if right and down and not left and not up then return "fence_tl" end
  if left and down and not right and not up then return "fence_tr" end
  if right and up and not left and not down then return "fence_bl" end
  if left and up and not right and not down then return "fence_br" end
  if left or right then return "fence_h" end
  if up and down then return "fence_v" end
  if up then return "fence_end_up" end
  return "fence_end_down"
end

-- Draw the fence piece for one fence tile (at its flat world position)
function map.drawFence(col, row)
  sprites.drawTile(fenceTile(col, row), (col - 1) * map.TILE, (row - 1) * map.TILE)
end

-- Grass varies a little from tile to tile. The pattern is fixed (not random)
-- so the map looks the same every time, and on both players' handhelds.
local function grassTile(col, row)
  local n = (col * 7 + row * 13) % 11
  if n == 0 then return "grass_flower" end
  if n % 2 == 0 then return "grass_2" end
  return "grass_1"
end

-- Draw the tiles the camera can see. fieldTile(col, row) says which
-- sprite a field tile uses right now (fallow, mowed, loosened, raked...).
function map.draw(camX, camY, viewW, viewH, fieldTile)
  love.graphics.setColor(1, 1, 1)   -- white = draw tiles in their own colours
  local c1, r1 = map.tileOf(camX, camY)
  local c2, r2 = map.tileOf(camX + viewW - 1, camY + viewH - 1)
  for row = math.max(1, r1), math.min(map.rows, r2) do
    for col = math.max(1, c1), math.min(map.cols, c2) do
      local ch = map.letter(col, row)
      local name
      if ch == "w" then name = grassTile(col, row)
      elseif ch == "d" then name = "path"
      elseif ch == "g" or ch == "m" or ch == "h" then name = fieldTile(col, row, grassTile(col, row))
      elseif treeKinds[ch] then name = grassTile(col, row)     -- grass under a tree
      elseif ch == "X" or ch == "D" then name = grassTile(col, row)   -- under the house picture
      elseif ch == "W" then name = "wall"
      elseif ch == "H" or ch == "E" or ch == "B" or ch == "T" or ch == "K" then name = "floor"
      elseif ch == "n" then name = nil                                 -- nothing: stays dark
      else name = fenceTile(col, row) end
      if name then sprites.drawTile(name, (col - 1) * map.TILE, (row - 1) * map.TILE) end
    end
  end
end

-- The village's things to bump into (data/town_things.lua): the barrels and
-- crates standing about, the market stalls, and what's painted sticking out
-- of the buildings. map.townThings = the loose ones, for src/town_things.lua.
map.townThings = {}
do
  local data = require("data.town_things")
  local T, top = map.TILE, map.regions.village.first - 1
  for _, t in ipairs(data.list) do
    local kind = data.kinds[t[1]]
    local w, d = kind.w, kind.d
    if t.flip then w, d = d, w end
    local x, y = t[2] * T, (top + t[3]) * T
    local thing = { kind = kind, name = t[1], flip = t.flip, x = x, y = y, x2 = x + w / 2, y2 = y + d / 2 }
    map.townThings[#map.townThings + 1] = thing
    map.addSolid(x - w / 2, y - d / 2, x + w / 2, y + d / 2)
  end
  for _, t in ipairs(map.find("!")) do
    local x, y, s = (t.col - 1) * T, (t.row - 1) * T, data.stall
    map.addSolid(x + s[1], y + s[2], x + s[3], y + s[4], t.col, t.row)
  end
  for _, b in ipairs(map.buildings) do
    local out = b.row1 > top and b.row2 <= map.regions.village.last and b.def and data.painted[b.def.art]
    if out then
      local x1, y1, x2, y2 = (b.col1 - 1) * T, (b.row1 - 1) * T, b.col2 * T, b.row2 * T
      local size = (x2 - x1 + y2 - y1) / 10            -- (one "out" for this building's size)
      local front, side = out.front, out.side
      if b.def.art_flip then front, side = side, front end
      for _, p in ipairs(front or {}) do
        map.addSolid(x1 + p[1] * (x2 - x1), y2, x1 + p[2] * (x2 - x1), y2 + p[3] * size)
      end
      for _, p in ipairs(side or {}) do
        map.addSolid(x2, y1 + p[1] * (y2 - y1), x2 + p[3] * size, y1 + p[2] * (y2 - y1))
      end
    end
  end
end

return map
