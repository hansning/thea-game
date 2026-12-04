-- data/crops.lua: every crop in the game, as plain numbers you can tweak.
-- Each crop has a stable ID (like "base.carrot") so add-on packs can add more later.

return {
  ["base.carrot"] = {
    name = "Carrot",
    growTime = 60,   -- seconds from planting until it's ready to harvest
    stages = 3,      -- sprout, leafy, ready
    -- Colours for each stage (red, green, blue from 0 to 1). Placeholder art.
    stageColours = {
      { 0.55, 0.80, 0.35 },  -- stage 1: tiny sprout
      { 0.30, 0.65, 0.25 },  -- stage 2: leafy
      { 0.95, 0.55, 0.15 },  -- stage 3: ready (carrot orange)
    },
  },
}
