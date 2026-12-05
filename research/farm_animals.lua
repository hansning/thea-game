-- research/farm_animals.lua: real-world facts about farm animals and pets,
-- gathered by Gemini. Not loaded by the game; Claude turns these into game
-- data when there's a coop and pasture. See docs/DATA_GUIDE.md.

return {
  -- An EXAMPLE entry to copy. Its sources must still be checked and filled in.
  ["base.hen_brown"] = {
    status = "example",
    name = "Brown-egg hen", breeds = { "Rhode Island Red", "Barred Rock" },
    heightCm = { 40, 50 }, weightKg = { 2.5, 3.5 },
    produce = { item = "egg", perWeek = { 4, 6 }, notes = "Fewer in winter and while moulting." },
    feed = "Layer feed, kitchen scraps, foraged insects and greens.",
    housing = "Coop with roosts and nest boxes; safe from foxes and raccoons at night.",
    temperament = "Calm and friendly.",
    priceCAD = { 25, 40, "point-of-lay pullet" },
    predators = { "base.red_fox", "base.raccoon" },
    looks = "Rusty red-brown feathers, red comb and wattles, yellow legs.",
    sources = { "TODO: add the sources you used (title and link)" },
  },
}
