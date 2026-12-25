-- data/keepsakes.lua: old things left standing around the farm, one for each of the
-- memories that needed something to look at (data/farm_memories.lua). They're only
-- scenery: nobody can walk through the big ones, and the ground under them stays as it is.
-- Rows count from the top of the farm. A thing isn't there if its tiles are already
-- worked (an older farm). How they work: src/keepsakes.lua.
--   pose  = its picture (data/painted.lua "base.farm_more")
--   tiles = the tiles it stands on; its picture stands on the first one
--   down  = how far below that tile's middle the picture's lowest point is (screen units)
--   solid = the part of each tile she can't walk through (nil = she can step over it)
return {
  -- Mum's clothesline, along a column: a post at each end, and room to walk between them
  { pose = "clothesline", tiles = { { 23, 4 }, { 23, 3 }, { 23, 5 } }, down = 13, solid = { nil, { 9, 6, 15, 12 }, { 9, 12, 15, 18 } } },
  { pose = "trough", tiles = { { 44, 17 } }, down = 10, solid = { { 5, 0, 19, 24 } } },
  { pose = "hay_rake", tiles = { { 86, 60 }, { 87, 60 }, { 86, 59 }, { 87, 59 } }, down = 12,
    solid = { { 6, 0, 24, 18 }, { 0, 0, 18, 18 }, { 6, 6, 24, 24 }, { 0, 6, 18, 24 } } },
  { pose = "bench", tiles = { { 114, 25 } }, down = 9, solid = { { 7, 0, 17, 24 } } },
  { pose = "kite", tiles = { { 44, 63 } }, down = 5 },
  { pose = "chopping_stump", tiles = { { 18, 61 } }, down = 6, solid = { { 5, 5, 19, 19 } } },
}
