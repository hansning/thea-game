-- data/overworld.lua: the area map, Harrowmere seen from far above.
-- Thea walks across it to get from place to place. It's shaped like Prince
-- Edward County turned upside down (rotated 180 degrees): the long point
-- reaches out to the north-west, the sand dunes are on the north-east
-- shore, a broken bridge in the south-east used to reach the mainland (the
-- map is the peninsula only: Hans, 2026-12-21), and the bay
-- runs along the south. Thea's farm is west of the middle, on
-- the bay at the foot of the biggest mountain; the main town is just east of
-- it, across the gorge at the head of the bay.
--
-- The shape and the heights are traced from Hans's topographical picture
-- (2026-12-21): data/area_land.lua, one letter for every 2 x 2 squares, made
-- by tools/make_area_map.py. src/chunks.lua fills in the detail (wiggly
-- shores, woods, fields, bare rock up high) from a fixed seed, a chunk at a
-- time as Thea gets near.
--
-- On the finished map, one letter is one square:
--   ~ = water (can't walk on it)   b = sandy shore   g = open country
--   t = woods   f = ploughed fields   h = hay and pasture   m = rocky hills
--   r = marsh   = = a road   k = bare rock (high up, and the gorge walls)
--   w = the white mountain tops
--   F = our farm (a block of squares with a little picture of the real farm)
--   V = Bramblewick, the main town   A = Gull Harbour   C = Cedar Crossing
--   W = Willowbend Farm   G = Greystone Acres   K = Saltwind Farm
--   Q = Applewood Orchard   (the neighbours' farms)
--   H = Heron Marsh   P = Sandbar Point   O = Cedar Hollow   (wild areas)
--   Y = Frostgate Vineyard   D = Clover Hill Dairy   U = Purple Rise Farm
--   B = Bramble Corners   I = Ironwood Bluffs   (2026-12-22)
--   (step onto a place to go there)
-- Names are suggestions (Hans's lore doc); change them in data/places.lua.

local places = require("data.places")

local overworld = {
  land = require("data.area_land"),
  landScale = 2,       -- squares per letter of it

  -- Gorges: deep, narrow cuts with a river at the bottom, along lines of
  -- { col, row, width }. rim = how high their edges stand (levels); roads
  -- cross them on bridges at that height.
  gorges = {
    -- the long one, from the north bay down to the head of the home bay
    { rim = 4, { 218, 130, 1.6 }, { 216, 143, 1.3 }, { 210, 154, 1.2 }, { 209, 164, 1.2 }, { 214, 173, 1.2 }, { 218, 179, 1.3 } },
    { rim = 3, { 218, 179, 1.3 }, { 216, 186, 1.2 }, { 209, 194, 1.2 }, { 205, 200, 1.2 }, { 199, 203, 1.3 } },
    -- its arm to the lake in the north-east
    { rim = 3, { 218, 179, 1.3 }, { 225, 172, 1.2 }, { 234, 169, 1.2 }, { 243, 162, 1.2 }, { 257, 160, 1.2 }, { 269, 155, 1.3 }, { 276, 151, 1.5 } },
    -- the great cleft in from the west, between the two summits of the big mountain
    { rim = 6, { 125, 141, 3.5 }, { 141, 139, 2.6 }, { 154, 144, 2 }, { 165, 151, 1.7 }, { 174, 148, 1.5 }, { 181, 146, 1.2 }, { 183, 141, 1 } },
  },
  -- Reedy marsh with pools: { col, row, how far it reaches }
  marshes = { { 273, 241, 13 } },

  -- Rocky shores, bare limestone instead of sand: { col, row, how far it reaches }
  rockyShores = { { 189, 312, 15 } },

  -- The places. letter = its letter on the map; block = the squares it
  -- covers (col, row of its top-left square, and its width and height).
  -- Thea comes out of a place onto the road beside it.
  -- region = its rows in src/map.lua; arrive / leave = what she notices.
  -- (The farms, towns and wild areas get their name and words from data/places.lua.)
  places = {
    ["base.farm"]    = { letter = "F", name = "Home", block = { col = 170, row = 214, w = 5, h = 4 },
                         leave = "Harrowmere opens out. The road east leads to Bramblewick, at the head of the bay." },
    ["base.village"] = { letter = "V", name = "Bramblewick", block = { col = 203, row = 210, w = 8, h = 5 },
                         region = "village",
                         arrive = "Bramblewick, the main town, at the head of the bay.",
                         leave = "Back on the road. Home is a short walk west along the bay." },
    ["base.willowbend"]     = { letter = "W", block = { col = 69, row = 225, w = 2, h = 2 } },
    ["base.greystone"]      = { letter = "G", block = { col = 252, row = 139, w = 2, h = 2 } },
    ["base.heron_marsh"]    = { letter = "H", block = { col = 273, row = 240, w = 2, h = 2 } },
    ["base.sandbar_point"]  = { letter = "P", block = { col = 410, row = 141, w = 2, h = 2 } },
    ["base.cedar_hollow"]   = { letter = "O", block = { col = 297, row = 200, w = 2, h = 2 } },
    ["base.gull_harbour"]   = { letter = "A", block = { col = 336, row = 138, w = 2, h = 2 } },
    ["base.cedar_crossing"] = { letter = "C", block = { col = 351, row = 290, w = 2, h = 2 } },
    -- the woods just north of home (Hans, 2026-12-08), up a short lane from the gate
    ["base.north_woods"]    = { letter = "N", block = { col = 182, row = 192, w = 4, h = 4 } },
    -- two nearer neighbours (Hans, 2026-12-09): west of home above the bay, and north of town
    ["base.saltwind"]       = { letter = "K", block = { col = 139, row = 211, w = 2, h = 2 } },
    ["base.applewood"]      = { letter = "Q", block = { col = 228, row = 190, w = 2, h = 2 } },
    -- crop = a little painted plant shown on the fields around it (sheet, pose, scale: 0.6 if left out)
    -- four farms further out and a rocky shore (Hans, 2026-12-22: more variety)
    ["base.frostgate"]       = { letter = "Y", block = { col = 204, row = 252, w = 2, h = 2 }, crop = { "base.farm_rows", "vine_grapes", 0.36 } },
    ["base.clover_hill"]     = { letter = "D", block = { col = 200, row = 82, w = 2, h = 2 } },
    ["base.purple_rise"]     = { letter = "U", block = { col = 336, row = 173, w = 2, h = 2 }, crop = { "base.farm_rows", "lavender" } },
    ["base.bramble_corners"] = { letter = "B", block = { col = 318, row = 250, w = 2, h = 2 }, crop = { "base.crops", "base.squash/3" } },
    ["base.ironwood"]        = { letter = "I", block = { col = 188, row = 309, w = 2, h = 2 } },
    -- the trail up the big mountain, to the hot spring between its summits
    ["base.lookout_ridge"]   = { letter = "M", block = { col = 193, row = 138, w = 2, h = 2 }, wild = true },
    ["base.whistling_dunes"] = { letter = "J", block = { col = 418, row = 124, w = 2, h = 2 }, wild = true },
    -- the two lighthouses, at the far west and east ends (Hans, 2026-12-22)
    ["base.west_light"]      = { letter = "L", block = { col = 36, row = 130, w = 2, h = 2 }, wild = true },
    ["base.east_light"]      = { letter = "E", block = { col = 468, row = 161, w = 2, h = 2 }, wild = true },
  },

  -- The roads, each a list of turning points { col, row }. Straight lines
  -- join the points. A road over water is a bridge. They keep to the gentle
  -- ground: tools/make_area_map.py works the routes out from the heights.
  roads = {
    -- the long highway: from the broken bridge past Cedar Crossing, round
    -- the south-east mountain and up to Bramblewick
    { { 353, 304 }, { 353, 300 }, { 350, 296 }, { 350, 289 }, { 348, 289 }, { 348, 281 }, { 342, 281 }, { 327, 265 }, { 324, 258 }, { 292, 226 }, { 290, 226 }, { 228, 227 },
      { 218, 221 }, { 211, 215 }, { 211, 209 }, { 206, 209 },
      -- over the gorge, past home's north side, and west along the shore
      { 204, 202 }, { 198, 196 }, { 195, 196 }, { 182, 209 }, { 177, 213 }, { 172, 213 }, { 167, 213 }, { 165, 215 }, { 151, 215 },
      { 143, 209 }, { 115, 214 }, { 109, 218 }, { 105, 218 }, { 96, 225 }, { 75, 225 }, { 71, 224 } },
    -- the mountain road: past the North Woods just up from home, then north between the big mountain and the gorge, then
    -- west along the long point to Lighthouse Point
    { { 184, 207 }, { 184, 196 }, { 187, 196 }, { 203, 179 }, { 203, 159 }, { 201, 157 }, { 212, 145 }, { 214, 131 }, { 221, 126 }, { 234, 113 },
      { 234, 111 }, { 235, 99 }, { 227, 91 }, { 221, 91 }, { 214, 84 }, { 188, 84 }, { 182, 83 }, { 169, 96 }, { 158, 101 },
      { 151, 108 }, { 135, 110 }, { 125, 120 }, { 119, 120 }, { 112, 124 }, { 111, 123 }, { 69, 124 }, { 62, 131 }, { 38, 131 } },
    { { 212, 145 }, { 204, 141 }, { 195, 139 } },                 -- the trail up to Lookout Ridge
    -- south from Bramblewick to the south shore
    { { 211, 215 }, { 206, 225 }, { 206, 273 }, { 190, 289 }, { 190, 304 }, { 189, 308 } },
    -- north from Bramblewick, over the gorge and east to the dunes
    { { 211, 209 }, { 216, 204 }, { 222, 187 }, { 237, 174 }, { 293, 168 }, { 312, 168 }, { 316, 172 }, { 325, 175 }, { 348, 175 },
      { 378, 146 }, { 401, 146 }, { 409, 143 } },
    { { 350, 289 }, { 352, 289 } },                               -- into Cedar Crossing
    -- side roads and lanes to the neighbours and wild places
    { { 237, 174 }, { 238, 157 }, { 238, 155 }, { 250, 142 }, { 251, 140 } },   -- over the gorge to Greystone Acres
    { { 293, 168 }, { 295, 171 }, { 296, 200 } },                 -- Cedar Hollow
    { { 290, 226 }, { 275, 239 } },                               -- Heron Marsh
    { { 218, 197 }, { 228, 192 } },                               -- Applewood Orchard
    { { 409, 143 }, { 412, 143 }, { 412, 128 }, { 417, 125 } },   -- north through the sand to Whistling Dunes
    { { 366, 158 }, { 352, 144 }, { 342, 139 }, { 338, 139 } },   -- off the dunes road to Gull Harbour (Hans moved it to the north shore)
    { { 409, 143 }, { 424, 152 }, { 432, 158 }, { 455, 161 }, { 467, 162 } },   -- and on along the shore to the East Light
  },

  -- The bridge that used to reach the mainland. The road stops at its broken
  -- end ("at"), and a few posts still stand in the water beyond. Nobody can cross.
  brokenBridge = { at = { 353, 304 }, posts = { { 353, 306 }, { 353, 308 }, { 353, 311 } }, near = 4,
                   note = "The old bridge is down. Nobody's getting across here" },

  -- Smaller rivers with soft banks could go here: lines of { col, row, width }.
  waters = {},

  -- The whole area map, in squares (counted from 1)
  world = {
    cols = 512, rows = 384,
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
  -- young = the colour of a ploughed lot whose crop is up
  -- scale = the painting's size (smaller = finer: the map's squares stand
  -- for whole fields, so furrows are drawn small)
  -- (road squares show the land beside them; roads are drawn on top as
  -- smooth ribbons, roadPaint below)
  paintedGround = {
    { letters = "bPJ", file = "sand" },                     -- the shore
    { letters = "AC", file = "cobbles" },                      -- the other towns
    { letters = "gFVmYDUBILE", file = "short_grass" },                -- open grass, home, the main town
    { letters = "r", file = "meadow" },                        -- marsh
    { letters = "k", file = "rock", scale = 0.55 },                          -- bare rock
    { letters = "w", file = "peak", scale = 0.55 },                          -- the white tops
    { letters = "tN", file = "forest_floor" },                 -- woods
    { letters = "f", file = "loose_soil", wide = 0.45, scale = 0.5, tint = { 1.4, 1.27, 1.14 },
      young = { 1.2, 1.5, 0.95 } },   -- ploughed lots
    { letters = "h", file = "mowed", wide = 0.45, scale = 0.6, tint = { 1.12, 1.02, 0.78 } },      -- hay and pasture lots
  },
  -- the roads' ribbons: painting, width in screen pixels, colour over land,
  -- and over water (a bridge's planks)
  roadPaint = { file = "packed_soil", width = 6, tint = { 0.95, 0.82, 0.66 }, bridge = { 0.7, 0.55, 0.42 } },
  clock = 2,           -- time passes this many times faster out here (Hans, 2026-12-24)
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
