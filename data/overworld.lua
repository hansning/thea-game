-- data/overworld.lua: the area map, Harrowmere seen from far above.
-- Thea walks across it to get from place to place. It's shaped like Prince
-- Edward County turned upside down (rotated 180 degrees): the long point
-- reaches out to the north-west, the sand dunes are on the north-east
-- shore, the narrow neck to the mainland is in the south-east, and the bay
-- runs along the south. Thea's farm is a little north-west of the middle;
-- the main town is a little south-east of it.
--
-- The map is 512 x 512 squares. That's too many to write out by hand, so
-- the shape is drawn below as a rough sketch, one letter for every 8 x 8
-- squares, and src/chunks.lua fills in the detail (wiggly shores, woods,
-- fields) from a fixed seed, a chunk at a time as Thea gets near.
--
-- The sketch:  . = lake   # = land   T = mostly woods   S = sand dunes
--              M = marsh
-- On the finished map, one letter is one square:
--   ~ = water (can't walk on it)   b = sandy shore   g = open country
--   t = woods   f = ploughed fields   h = hay and pasture   m = rocky hills
--   r = marsh   = = a road
--   F = our farm (a block of squares with a little picture of the real farm)
--   V = Bramblewick, the main town   A = Gull Harbour   C = Cedar Crossing
--   W = Willowbend Farm   G = Greystone Acres   K = Saltwind Farm
--   Q = Applewood Orchard   (the neighbours' farms)
--   H = Heron Marsh   P = Sandbar Point   O = Cedar Hollow   (wild areas)
--   (step onto a place to go there)
-- Names are suggestions (Hans's lore doc); change them in data/places.lua.

local places = require("data.places")

local overworld = {
  sketch = {
    "................................................................",
    "................................................................",
    "................................................................",
    "................................................................",
    ".....#..........................................................",
    "....###.........................................................",
    "...#####........................................................",
    "....#####......................................S................",
    "....######................................##SSSSSS..............",
    ".....######..............................###SSSSSSSSS...........",
    ".....###TTT#................#...........#####SSSSSSSSS..........",
    "......#TTTTT#.............#######.......#####SSSSSSSSS..........",
    ".......TTTTT##..........##########.....######SSS...SSSS.........",
    ".......TTTTT###.......#############...########S.....SSSS........",
    "........TTT#####....###########################.....SSSS........",
    ".........#########.#############################...SSSSSS.......",
    "..........#######################################SSSSSSSS.......",
    "...........#######################################SSS..SS.......",
    "............#######################################S....S.......",
    "............#######################################S....SS......",
    ".............#########################TTTTT#########S..SSS......",
    ".............########################TTTTTTT#########SSSSS......",
    "............########################TTTTTTTTT#############......",
    "............#######################TTTTTTTTTTT#############.....",
    ".......##..#######################TTTTTTTTTTTTT############.....",
    "......####.#######################TTTTTTTTTTTTT############.....",
    "......####.#######################TTTTTTTTTTTTT###########......",
    ".......##.##########TTT###########TTTTTTTTTTTTT##########.......",
    "..........########TTTTTTT#########TTTTTTTTTTTTT#########........",
    "...........#######TTTTTTT##########TTTTTTTTTTT#########.........",
    "............#####TTTTTTTTT##########TTTTTTTTT##########.........",
    ".............####TTTTTTTTT###########TTTTTTT###########.........",
    "..............###TTTTTTTTT############TTTTT############.........",
    "..............####TTTTTTT###############################........",
    ".............#####TTTTTTT################################.......",
    ".............#######TTT###################################......",
    ".............###########.######################TTT########......",
    "............###########...###TTT#############TTTTTTT######......",
    "............#########......#TTTTT############TTTTTTT######......",
    ".............#######.....##TTTTTTT##########TTTTTTTTT######.....",
    ".............#####......###TTTTTTT##########TTTTTTTTT######.....",
    "..............###.....#####TTTTTTT##########TTTTTTTTT######.....",
    ".....................#######TTTTT############TTTTTTT######......",
    "...................########MMMMT#############TTTTTTT######......",
    "..................#######MMMMMMMM##############TTT########......",
    "..................######MMMMMMMMMM########################......",
    "...................#####MMMMMMMMMM#######################.......",
    ".....................###MMMMMMMMMM#######################.......",
    "......................###MMMMMMMM#######################........",
    ".........................##MMMM#####.....###############........",
    "............................######..........############........",
    "................................................########........",
    "..................................................######........",
    ".....................................####.........######........",
    "....................................######.......########.......",
    "....................................######.......########.......",
    ".....................................####........########.......",
    ".................................................########.......",
    "################################################################",
    "################################################################",
    "################################################################",
    "################################################################",
    "################################################################",
    "################################################################",
  },
  sketchScale = 8,     -- squares per sketch letter
  -- a steep limestone ridge (like the cliff at Lake on the Mountain): the
  -- land on one side of this line, from { col, row } to { col, row }, sits
  -- two levels higher
  ridge = { 60, 300, 180, 260 },

  -- The places. letter = its letter on the map; block = the squares it
  -- covers (col, row of its top-left square, and its width and height).
  -- Thea comes out of a place onto the road beside it.
  -- region = its rows in src/map.lua; arrive / leave = what she notices.
  -- (The farms, towns and wild areas get their name and words from data/places.lua.)
  places = {
    ["base.farm"]    = { letter = "F", name = "Home", block = { col = 236, row = 236, w = 5, h = 4 },
                         leave = "Harrowmere opens out. The road east leads to Bramblewick, at the head of the bay." },
    ["base.village"] = { letter = "V", name = "Bramblewick", block = { col = 259, row = 244, w = 8, h = 5 },
                         region = "village",
                         arrive = "Bramblewick, the main town, at the head of the bay.",
                         leave = "Back on the road. Home is a short walk west along the bay." },
    ["base.willowbend"]     = { letter = "W", block = { col = 100, row = 240, w = 2, h = 2 } },
    ["base.greystone"]      = { letter = "G", block = { col = 312, row = 118, w = 2, h = 2 } },
    ["base.heron_marsh"]    = { letter = "H", block = { col = 228, row = 372, w = 2, h = 2 } },
    ["base.sandbar_point"]  = { letter = "P", block = { col = 428, row = 116, w = 2, h = 2 } },
    ["base.cedar_hollow"]   = { letter = "O", block = { col = 324, row = 212, w = 2, h = 2 } },
    ["base.gull_harbour"]   = { letter = "A", block = { col = 132, row = 140, w = 2, h = 2 } },
    ["base.cedar_crossing"] = { letter = "C", block = { col = 420, row = 388, w = 2, h = 2 } },
    -- the woods just north of home (Hans, 2026-12-08), up a short lane from the gate
    ["base.north_woods"]    = { letter = "N", block = { col = 236, row = 224, w = 4, h = 4 } },
    -- two nearer neighbours (Hans, 2026-12-09): west of home above the bay, and north of town
    ["base.saltwind"]       = { letter = "K", block = { col = 219, row = 239, w = 2, h = 2 } },
    ["base.applewood"]      = { letter = "Q", block = { col = 261, row = 220, w = 2, h = 2 } },
  },

  -- The roads, each a list of turning points { col, row }. Straight lines
  -- join the points. A road over water is a bridge. They follow the
  -- pattern of the County's main roads, turned around with the map:
  roads = {
    -- the long highway (like the Loyalist Parkway, Highway 33): in over the
    -- neck from the mainland, through Cedar Crossing, Bramblewick and past
    -- home, then out along the long point to a ferry landing at its tip
    { { 424, 505 }, { 424, 430 }, { 422, 389 }, { 422, 387 }, { 420, 387 }, { 370, 355 },
      { 267, 249 }, { 258, 249 }, { 258, 243 },                    -- around Bramblewick
      { 248, 243 }, { 242, 235 }, { 235, 235 },                    -- west along the bay to home's north side
      { 200, 200 }, { 160, 155 },
      { 134, 141 }, { 134, 139 }, { 132, 139 }, { 88, 100 }, { 52, 64 }, { 40, 50 } },
    -- the bridge road (like Highway 62): south from Bramblewick across the bay
    { { 263, 249 }, { 330, 380 }, { 332, 470 } },
    -- north from Bramblewick through the woods to the dunes (like the roads
    -- to the Sandbanks)
    { { 258, 243 }, { 267, 243 }, { 267, 249 } },                  -- the rest of the ring round town
    { { 267, 243 }, { 326, 230 }, { 326, 214 }, { 326, 211 }, { 380, 160 }, { 427, 117 } },
    -- side roads: west to the marsh, and lanes to the neighbours' farms
    { { 258, 249 }, { 235, 330 }, { 229, 371 } },
    { { 326, 211 }, { 316, 150 }, { 313, 120 } },
    { { 200, 200 }, { 150, 225 }, { 102, 240 } },
    { { 238, 235 }, { 238, 227 } },          -- the lane north from home's gate to the North Woods
    { { 228, 228 }, { 221, 238 } },          -- the lane down to Saltwind Farm, off the highway
    { { 262, 243 }, { 262, 222 } },          -- the lane north from town to Applewood Orchard
  },

  -- Bays and rivers, on top of the sketch: lines of { col, row, width }.
  -- (Hans, 2026-12-07: the farm's south edge is on the water, and the town
  -- sits at the head of a bay, like a much smaller Picton.)
  waters = {
    -- the bay: in from the big lake to the south-west, along the bottom of
    -- the farm, narrowing to its head just below Bramblewick
    { { 205, 305, 5 }, { 225, 262, 4 }, { 238, 243, 3 }, { 255, 251, 2.5 }, { 266, 254, 2 } },
  },

  -- The whole area map, in squares (counted from 1)
  world = {
    cols = 512, rows = 512,
    seed = 2026,          -- change it for different detail (the shape stays)
    chunk = 16,           -- squares along each side of a chunk
    keep = 2,             -- chunks kept loaded around Thea, each way (5 x 5)
    reveal = 5,           -- how far Thea sees, in squares: the fog lifts
    known = 5,            -- she already knows home and the main town, and this many squares round them
                          -- (Hans, 2026-12-09: start with only the farm and town revealed)
  },
  -- Painted ground on the map (2026-12-09): letter -> one of the big repeating
  -- ground paintings (data/painted.lua groundWorld), so the land joins into
  -- one painting with soft, ragged edges between kinds. Letters not listed
  -- (the little farm and wild-area blocks) keep the old tile pictures.
  -- Listed in drawing order: later ones fade over the edges of earlier ones.
  -- wide = how far its soft edge reaches (2.2 if not given; smaller = crisper,
  -- so fields and roads keep their shape from far above: Hans, 2026-12-09)
  -- tint = a colour multiplied over the painting ({ r, g, b }, 1 = as painted)
  -- scale = the painting's size (smaller = finer: the map's squares stand
  -- for whole fields, so furrows are drawn small)
  -- (road squares show the land beside them; roads are drawn on top as
  -- smooth ribbons, roadPaint below)
  paintedGround = {
    { letters = "b", file = "dirt_path" },                     -- the shore
    { letters = "AC", file = "cobbles" },                      -- the other towns
    { letters = "gFVm", file = "short_grass" },                -- open grass, home, the main town
    { letters = "r", file = "meadow" },                        -- marsh
    { letters = "tN", file = "forest_floor" },                 -- woods
    { letters = "f", file = "loose_soil", wide = 0.45, scale = 0.5, tint = { 1.12, 1.05, 0.98 } },   -- ploughed lots
    { letters = "h", file = "mowed", wide = 0.45, scale = 0.6, tint = { 1.1, 1.02, 0.72 } },      -- hay and pasture lots
  },
  -- the roads' ribbons: painting, width in screen pixels, colour over land,
  -- and over water (a bridge's planks)
  roadPaint = { file = "packed_soil", width = 6, tint = { 0.95, 0.82, 0.66 }, bridge = { 0.7, 0.55, 0.42 } },
  speed = 60,          -- how fast Thea crosses the map (map pixels a second)
  roadSpeed = 1.4,     -- a little quicker on the road
}

-- The farms, towns and wild areas: name, rows and words from data/places.lua
for id, p in pairs(overworld.places) do
  local more = places.places[id]
  if more then
    p.name, p.region, p.arrive, p.leave = more.name, more.region, more.arrive, more.leave
  end
end

return overworld
