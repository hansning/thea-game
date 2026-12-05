-- data/catching.lua: the gear Thea uses to catch animals, and what each can hold.
-- Every animal and insect has a size (data/animals.lua, data/insects.lua):
--   tiny   = bugs (and small birds, once there are birds)
--   small  = cottontail, barn cat
--   medium = raccoon, red fox
--   large  = deer and other big animals (none on the farm yet)
-- Catching never hurts: bugs are looked at and let go; crated animals are
-- carried to the gate and let go, or let out on the farm to live there.

return {
  gear = {
    ["base.bug_net"] = { name = "Bug net", catches = { tiny = true } },
    ["base.crate"]   = { name = "Crate",   catches = { small = true, medium = true } },
    -- The lasso waits for the first large animal; it isn't craftable yet.
    ["base.lasso"]   = { name = "Lasso",   catches = { large = true }, notYet = true },
  },
  -- Nights a released animal stays away. In Ontario, wildlife you live-trap
  -- must be let go within 1 km of where it was caught, so it finds its way back.
  releaseNights = 3,
}
