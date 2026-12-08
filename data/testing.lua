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
}
