-- research/crops.lua: real-world facts about each crop, gathered by Gemini.
-- Not loaded by the game. Claude turns these facts into game numbers in
-- data/crops.lua (see docs/DATA_GUIDE.md for every field and the rules).
-- Keys are the game IDs, so data, sprites and research all match.

return {
  -- An EXAMPLE entry to copy. Its sources must still be checked and filled in.
  ["base.carrot"] = {
    status = "example",              -- "example", "draft", "checked" or "used"
    name = "Carrot", latin = "Daucus carota subsp. sativus",
    sowing = "direct",               -- "direct" (seed in the ground) or "transplant"
    daysToHarvest = { 60, 80 },      -- from sowing (direct) or setting out (transplant)
    season = "cool",                 -- "cool" or "warm"
    frost = "hardy",                 -- "hardy", "half-hardy" or "tender"
    water = "medium",                -- "low", "medium" or "high"
    spacingCm = 5, heightCm = 30, spreadCm = 10,
    harvest = "once",                -- "once" or "repeat"
    harvestWeeks = nil,              -- for "repeat": how many weeks it keeps giving
    yieldPerPlant = "1 root, about 100 g",
    priceCAD = { 3, 5, "bunch of 6 to 8" },   -- low, high, unit: Ontario farmers' market
    habit = "Slow to germinate; keep the bed moist. Sweeter after light frost.",
    pests = { "base.cottontail" },   -- game IDs of animals that eat it (see wildlife.lua)
    friends = { "base.onion" },      -- companion plants (game IDs)
    looks = "Feathery bright-green tops; orange tapered root, shoulder shows at the soil.",
    sources = { "TODO: add the sources you used (title and link)" },
  },
}
