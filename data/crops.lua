-- data/crops.lua: every crop in the game, as plain numbers you can tweak.
-- Each crop has a stable ID (like "base.carrot") so add-on packs can add more later.

return {
  ["base.carrot"] = {
    name = "Carrot",
    growTime = 60,   -- seconds from planting until it's ready to harvest
    stages = 3,      -- sprout, leafy, ready
    -- Colour names from data/palette.lua for each stage. Placeholder art.
    stageColours = {
      "sprout",   -- stage 1: tiny sprout
      "leaf",     -- stage 2: leafy
      "carrot",   -- stage 3: ready (carrot orange)
    },
  },
}
