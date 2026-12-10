-- data/testing.lua: a TESTING switch, so Hans can try things quickly.
--
-- While on = true: crops grow much faster, tools cost no energy, and the
-- money never drops below a big amount. The real play values elsewhere in
-- data/ are left untouched.
--
-- To go back to the real game: change on = true to on = false. That's all.

return {
  on = true,
  growthSpeed = 10,      -- crops grow this many times faster (winter is still frozen)
  freeEnergy = true,     -- tools and chopping cost no energy
  money = 5000,          -- money is topped up to at least this much each morning
  -- Only these animals come to the farm (Hans, 2026-12-08: just two for now,
  -- while the painted art goes in). nil = all of them.
  creatures = { "base.raccoon", "base.cottontail" },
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
  allTools = true,       -- Thea carries every big tool at once (no tool rack swaps)
  seeds = 20,            -- packets of every crop's seed in the bag
  materials = 20,        -- wood, stone and fibre in the bag
  -- a field of raked beds, ready to plant: its top-left tile, counted from the
  -- farm's top-left corner (just below the old field), and its size in tiles
  garden = { col = 8, row = 18, w = 16, h = 9 },   -- beside the little pond (fills the can)
}
