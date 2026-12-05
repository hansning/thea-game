-- data/overworld.lua: the area map, the county around the farm, seen from
-- far above. Thea walks across it to get from place to place. One letter is
-- one big square of land (not a farm tile):
--   ~ = the lake and the bay (can't walk on it)   b = sandy shore
--   g = open country   t = woods   f = neighbours' fields   = = the road
--   F = our farm (a block of squares: it shows a little picture of the real
--       farm, crops and all)   V = the village   (step on one to go there)
-- Like Prince Edward County, it's almost an island.

return {
  layout = {
    "~~~~~~~~~~~~~~~~~~~~~~~~~~",
    "~~~~~~~~~~~~~~~~~~~~~~~~~~",
    "~~~bbbb~~~~~~~~~~~~bbb~~~~",
    "~~bggttttgggg~~~~~bgggb~~~",
    "~bggtttttgggggbbbbggttgb~~",
    "~bgfffttgggggggggggggtttb~",
    "~bgfffgg===========ggtttb~",
    "~bttggggg=ggtttgg=gggggbb~",
    "~btFFFFFg=ggtttgg=ffffgb~~",
    "~bgFFFFFg=gtttggg=ffffgb~~",
    "~btFFFFF=====gggg==VVgggb~",
    "~btFFFFFggggg=ggggVVgtttb~",
    "~~gttgfffggg=gggfffgtttb~~",
    "~~ggggfffggg=gggffffgggb~~",
    "~bgtttggggg==ggggggggtt~~~",
    "~bgtttgggg=gggtttgggttb~~~",
    "~~bbggggg==gggttttggbb~~~~",
    "~~~~bbbbb~~~bbbbbbbbb~~~~~",
    "~~~~~~~~~~~~~~~~~~~~~~~~~~",
    "~~~~~~~~~~~~~~~~~~~~~~~~~~",
  },
  -- The places on the map. letter = its square; arrive = the square Thea
  -- stands on when she comes out of that place.
  places = {
    ["base.farm"]    = { letter = "F", name = "Home",        arrive = { col = 9,  row = 11 } },
    ["base.village"] = { letter = "V", name = "The village", arrive = { col = 18, row = 11 } },
  },
  speed = 60,          -- how fast Thea crosses the map (map pixels a second)
  roadSpeed = 1.4,     -- a little quicker on the road
}
