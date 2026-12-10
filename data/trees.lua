-- data/trees.lua: the kinds of tree that grow on the farm, by their letter
-- on the map (src/map.lua). frames are pictures in assets/sprites/trees.png
-- for spring, summer, autumn and winter (all four the same for an evergreen).
-- Every tree chops the same way (data/farming.lua tree) and drops branches.
-- guide = its line in the field guide (src/field_guide.lua). Nut trees,
-- the pawpaw and the shrubs are in data/plants.lua; tapping is there too.

return {
  M = { id = "base.sugar_maple", name = "sugar maple", frames = { 1, 2, 3, 4 },
        guide = "Canada's national tree, blazing orange in autumn. Its sweet sap runs at the end of winter: 40 litres boil down to one of syrup." },
  P = { id = "base.white_pine",  name = "white pine",  frames = { 5, 5, 5, 5 },
        guide = "The tallest tree in the woods, with soft needles in bundles of five. Ontario's provincial tree." },
  Y = { id = "base.paper_birch", name = "paper birch", frames = { 6, 7, 8, 9 },
        guide = "White bark that peels like paper (peeling too much harms it). Its thin sap runs just after the maples'." },
  O = { id = "base.bur_oak",     name = "bur oak",     frames = { 10, 11, 12, 13 },
        guide = "A stout, craggy oak that shrugs off drought and fire. Its big fringed acorns feed deer, squirrels and jays." },
}
