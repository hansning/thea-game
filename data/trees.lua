-- data/trees.lua: the kinds of tree that grow on the farm, by their letter
-- on the map (src/map.lua). frames are pictures in assets/sprites/trees.png
-- for spring, summer, autumn and winter (all four the same for an evergreen).
-- Every tree chops the same way (data/farming.lua tree) and drops branches.

return {
  M = { id = "base.sugar_maple", name = "sugar maple", frames = { 1, 2, 3, 4 } },
  P = { id = "base.white_pine",  name = "white pine",  frames = { 5, 5, 5, 5 } },
  Y = { id = "base.paper_birch", name = "paper birch", frames = { 6, 7, 8, 9 } },
  O = { id = "base.bur_oak",     name = "bur oak",     frames = { 10, 11, 12, 13 } },
}
