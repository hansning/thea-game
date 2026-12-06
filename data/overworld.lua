-- data/overworld.lua: the area map, the county around the farm, seen from
-- far above. Thea walks across it to get from place to place. One letter is
-- one big square of land (not a farm tile):
--   ~ = the lake and the bay (can't walk on it)   b = sandy shore
--   g = open country   t = woods   f = neighbours' fields   = = the road
--   F = our farm (a block of squares: it shows a little picture of the real
--       farm, crops and all)   V = the village
--   W = Willowbend Farm   G = Greystone Acres   (the neighbours' farms)
--   H = Heron Marsh       P = Sandbar Point     (wild areas)
--   (step on a place to go there)
-- Like Prince Edward County, it's almost an island: the road east past the
-- village crosses a narrow neck of land to the mainland.
--
-- The hand-made county above is only the middle of the map. All around it,
-- the rest of the world is made up as Thea gets near (src/chunks.lua), from
-- a fixed seed so it's the same every time. It's placeholder land for now,
-- to test loading the map in pieces and the fog of war.

local places = require("data.places")

local overworld = {
  layout = {
    "~~~~~~~~~~~~~~~~~~~~~~~~~~",
    "~~~~~~~~~~~~~~~~~~~~~~~~~~",
    "~~~bbbb~~~~~~~~~~~~bbb~~~~",
    "~~bggttttgggg~~~~~bgggb~~~",
    "~bggtttttgggggbbbbggttgb~~",
    "~bgWWfttgggggggggggggtttb~",
    "~bgWWf=============ggtttb~",
    "~bttggggg=ggtttgg=gggggbb~",
    "~btFFFFFg=ggtttgg=ffffgb~~",
    "~bgFFFFFg=gtttggg=ffffgb~~",
    "~btFFFFF=====gggg==VV=====",
    "~btFFFFFggggg=ggggVVgtttb~",
    "~~gttgfGGggg=gggfffgtttb~~",
    "~~ggggfGGggg=gggffffgggb~~",
    "~bgHHtggggg==ggggggggtt~~~",
    "~bgHHtgggg=gggtttgggttb~~~",
    "~~bbggggg==gggttttggbb~~~~",
    "~~~~bbbPP~~~bbbbbbbbb~~~~~",
    "~~~~~~~~~~~~~~~~~~~~~~~~~~",
    "~~~~~~~~~~~~~~~~~~~~~~~~~~",
  },
  -- The places on the map. letter = its square; arrive = the square Thea
  -- stands on when she comes out of that place.
  -- square = where Thea stands on the map when she comes out of that place.
  -- region = its rows in src/map.lua; arrive / leave = what she notices.
  -- (The farms and wild areas get their name and words from data/places.lua.)
  places = {
    ["base.farm"]    = { letter = "F", name = "Home", square = { col = 9, row = 11 },
                         leave = "The county opens out. The road east leads to the village." },
    ["base.village"] = { letter = "V", name = "The village", square = { col = 18, row = 11 }, region = "village",
                         arrive = "The village.", leave = "Back on the road. Home is to the west." },
    ["base.willowbend"]    = { letter = "W", square = { col = 7,  row = 7 } },
    ["base.greystone"]     = { letter = "G", square = { col = 10, row = 13 } },
    ["base.heron_marsh"]   = { letter = "H", square = { col = 7,  row = 16 } },
    ["base.sandbar_point"] = { letter = "P", square = { col = 10, row = 17 } },
  },
  -- The whole area map, in squares, counted the same way as the county
  -- (the county is columns 1-26, rows 1-20; the rest can be negative).
  -- 512 x 512 squares: about three and a half minutes to walk across.
  world = {
    firstCol = -40, lastCol = 471, firstRow = -245, lastRow = 266,
    seed = 2026,          -- change it for a different made-up world
    chunk = 16,           -- squares along each side of a chunk
    keep = 2,             -- chunks kept loaded around Thea, each way (5 x 5)
    reveal = 5,           -- how far Thea sees, in squares: the fog lifts
    lake = 34,            -- open water this far around the county...
    neck = 60,            -- ...except the neck of land east of the village (to this column)
  },
  speed = 60,          -- how fast Thea crosses the map (map pixels a second)
  roadSpeed = 1.4,     -- a little quicker on the road
}

-- The farms and wild areas: name, rows and words from data/places.lua
for id, p in pairs(overworld.places) do
  local more = places.places[id]
  if more then
    p.name, p.region, p.arrive, p.leave = more.name, more.region, more.arrive, more.leave
  end
end

return overworld
