-- research/wildlife.lua: real-world facts about wild animals on and around
-- the farm, gathered by Gemini. Not loaded by the game; Claude turns these
-- into data/animals.lua. See docs/DATA_GUIDE.md.

return {
  -- An EXAMPLE entry to copy. Its sources must still be checked and filled in.
  ["base.raccoon"] = {
    status = "example",
    name = "Raccoon", latin = "Procyon lotor",
    lengthCm = { 60, 95 },           -- nose to tail tip
    weightKg = { 4, 10 },
    active = { "night" },            -- any of "dawn", "day", "dusk", "night"
    seasons = "All year; sleeps through cold snaps in winter (not true hibernation).",
    diet = "Omnivore: fruit, corn, insects, eggs, garbage, small animals.",
    eatsCrops = { "base.corn", "base.tomato" },   -- game IDs from crops.lua
    behaviour = "Clever and curious; uses its hands; returns to reliable food.",
    deterredBy = { "motion lights", "secure fencing", "removing food sources" },
    habituates = true,               -- gets used to scare devices over time
    trustFoods = { "fruit" },        -- what a gentle player could offer (game only)
    habitat = "Woodland edges near water, barns, culverts.",
    looks = "Grey fur, black mask over the eyes, ringed bushy tail, hand-like front paws.",
    sources = { "TODO: add the sources you used (title and link)" },
  },
}
