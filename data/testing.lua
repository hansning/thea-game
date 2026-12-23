-- data/testing.lua: a TESTING switch, so Hans can try things quickly.
--
-- While on = true: crops grow much faster, tools cost no energy, and the
-- money never drops below a big amount. The real play values elsewhere in
-- data/ are left untouched.
--
-- To go back to the real game: change on = true to on = false. That's all.

return {
  on = true,
  growthSpeed = 50,      -- crops grow this many times faster (winter is still frozen); a carrot in 2 to 3 hours
  freeEnergy = true,     -- tools and chopping cost no energy
  money = 5000,          -- money is topped up to at least this much each morning
  creatures = nil,  -- include the barn cat and fox for companion testing
  insects = false,       -- bees, monarchs and fireflies (false = none for now)
  -- Straight into the game, no title (Hans, 2026-12-10): the saved farm, or a
  -- new one with the head start below. The speed numbers show in the corner,
  -- and the pause menu (Select) has a sprite browser.
  -- Trees and shrubs give their nuts, berries and sap in every season, so
  -- picking and tapping can be tried without waiting a year (2026-12-10)
  allSeasons = true,
  quickStart = true,
  showInfo = true,

  -- A head start for a NEW game in testing mode (Hans, 2026-12-09: "give me
  -- all the tools, all the seeds, have a big garden well prepped"). Loading an
  -- older save doesn't add these: start a New Game to get them.
  -- skills Thea already has while testing (IDs from data/stats.lua)
  knows = { ["base.good_neighbours"] = true, ["base.seed_saver"] = true },
  allTools = true,       -- Thea carries every big tool at once (no tool rack swaps)
  seeds = 20,            -- packets of every crop's seed in the bag
  materials = 20,        -- wood, stone and fibre in the bag
  -- every bed on the farm map (the old field tiles) raked and ready to plant.
  -- (Hans, 2026-12-16: already planted; rows of every crop, some ready to
  -- pick and some still growing. 2026-12-22: the beds of the farm painting,
  -- instead of one big square)
  garden = { planted = true },
  -- the bed by the farm stand is planted with cut flowers instead (2026-12-22;
  -- columns and rows from the farm's top-left corner, as in data/maps/farm.tmx)
  flowerBed = { c1 = 33, c2 = 36, r1 = 22, r2 = 23 },
  -- Start where Thea stands in the farm painting, not on the porch (tiles
  -- from the farm's top-left corner)
  startAt = { col = 25, row = 22 },
  -- Skip the story at the start (Hans, 2026-12-16): no intro scene and no
  -- letters popping up. The tasks still show in the journal's To do page.
  -- ("Watch the intro" in the pause menu still plays it.)
  skipStory = true,
  -- Every time the game opens, start a fresh testing farm instead of
  -- carrying on the saved one (false = carry on the saved farm)
  freshStart = true,
  -- The farm stand starts full: this many of each of these crops (picked
  -- produce, before bunching), and they sell overnight as usual
  -- Seedlings (2026-12-22): trays take one night, and buyers have news every day. A
  -- ready tray and a growing one wait on the greenhouse's potting bench, and
  -- some pots are on the stand, so villagers buy them the first night.
  seedlings = { nights = 1, tellAfter = { 1, 2, 3 }, bench = { "base.tomato", "base.squash" },
                stand = { "base.tomato", "base.pepper", "base.bok_choy" } },
  stand = { count = 12, crops = { "base.tomato", "base.squash", "base.bok_choy", "base.corn", "base.green_bean", "base.shasta_daisy" } },
}
