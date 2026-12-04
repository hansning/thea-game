-- data/meals.lua: food. Cook at the stove in the house (face it, press A),
-- then eat from your bag (X) whenever you need energy, even out in the field.
--   carrots / water = what it takes to make (water comes from your can)
--   energy = how much eating it gives back (energy goes up to 100)
--   raw = true: no cooking needed, eat it straight from your harvest
-- Cooking is worth it: two raw carrots give 12 energy, roasted they give 30.

return {
  { id = "base.raw_carrot", name = "Raw carrot", raw = true, carrots = 1, energy = 6,
    about = "Crunchy, straight from the garden." },
  { id = "base.roast_carrots", name = "Roasted carrots", icon = 13, carrots = 2, energy = 30,
    about = "Sweet and golden from the wood stove." },
  { id = "base.carrot_soup", name = "Carrot soup", icon = 14, carrots = 3, water = 1, energy = 50,
    about = "Warming. Needs a splash of water from your can." },
}
