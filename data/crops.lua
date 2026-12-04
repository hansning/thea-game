-- data/crops.lua: every crop in the game, as plain numbers you can tweak.
-- Each crop has a stable ID (like "base.carrot") so add-on packs can add more later.

local farming = require("data.farming")

local crops = {
  ["base.carrot"] = {
    name = "Carrot",
    growHours = 24,  -- game hours of WET soil (at full speed) until it's ready to pick.
                     -- Watered twice a day in a raked bed, that's about a day and a half.
    stages = 3,      -- sprout, leafy, ready
    sprite = "assets/sprites/carrot.png",   -- one 24x24 frame per stage
  },
}

-- growTime: the same in real seconds, which is what the game counts in
for _, crop in pairs(crops) do crop.growTime = crop.growHours * farming.secondsPerHour end

return crops
