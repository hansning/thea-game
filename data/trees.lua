-- data/trees.lua: the kinds of tree that grow on the farm, by their letter
-- on the map (src/map.lua). frames are pictures in assets/sprites/trees.png
-- for spring, summer, autumn and winter (all four the same for an evergreen).
-- Every tree chops the same way (data/farming.lua tree) and drops branches.
-- guide = its line in the field guide (src/field_guide.lua). Nut trees,
-- the pawpaw and the shrubs are in data/plants.lua; tapping is there too.

return {
  M = { id = "base.sugar_maple", name = "sugar maple", frames = { 1, 2, 3, 4 },
        guide = "A drop of sap landed on my mitten. Sugar maple sap runs best when frosty nights give way to warm days." },
  P = { id = "base.white_pine",  name = "white pine",  frames = { 5, 5, 5, 5 },
        guide = "I counted five soft needles in a bundle. That's how I know an eastern white pine." },
  Y = { id = "base.paper_birch", name = "paper birch", frames = { 6, 7, 8, 9 },
        guide = "The white bark curls like the corner of a letter. I leave it on the tree because peeling it can hurt the birch." },
  O = { id = "base.bur_oak",     name = "bur oak",     frames = { 10, 11, 12, 13 },
        guide = "I found an acorn wearing a woolly hat. Jays and squirrels love these fringed acorns." },
}
