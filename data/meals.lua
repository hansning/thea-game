-- data/meals.lua: food. Cook at the stove in the house (face it, press A),
-- then eat from your bag (X) whenever you need energy, even out in the field.
--   carrots / water = what it takes to make (water comes from your can)
--   energy = how much eating it gives back (energy goes up to 100)
--   raw = true: no cooking needed, eat it straight from your harvest
--   found = true: foraged food (data/plants.lua), eaten as it's picked
--   baked = true: only from the bakery in the village (data/bakery.lua)
--   needs = other things from the bag it takes, { { item id, how many } }
-- Cooking is worth it: two raw carrots give 12 energy, roasted they give 30.

return {
  { id = "base.raw_carrot", name = "Raw carrot", raw = true, carrots = 1, energy = 6,
    about = "Crunchy, straight from the garden." },
  { id = "base.roast_carrots", name = "Roasted carrots", icon = 13, carrots = 2, energy = 30,
    about = "Sweet and golden from the wood stove." },
  { id = "base.carrot_soup", name = "Carrot soup", icon = 14, carrots = 3, water = 1, energy = 50,
    about = "Warming. Needs a splash of water from your can." },

  -- From the trees and shrubs (data/plants.lua, 2026-12-10).
  -- found = true: eaten as it's picked, never cooked.
  -- needs = other things from the bag a recipe takes: { item, how many }.
  { id = "base.serviceberries", name = "Serviceberries", icon = 105, found = true, energy = 5,
    about = "A sweet handful." },
  { id = "base.hazelnuts", name = "Hazelnuts", icon = 103, found = true, energy = 6,
    about = "Crack and munch." },
  { id = "base.hickory_nuts", name = "Hickory nuts", icon = 101, found = true, energy = 8,
    about = "Sweet and buttery." },
  { id = "base.black_walnuts", name = "Black walnuts", icon = 102, found = true, energy = 8,
    about = "Strong and rich." },
  { id = "base.pawpaw_fruit", name = "Pawpaw", icon = 104, found = true, energy = 15,
    about = "Custardy and tropical." },
  -- boiled down at the stove: about 40 litres of maple sap make a litre of
  -- syrup, and 100 litres of birch (one pail is 2 litres: data/plants.lua)
  { id = "base.maple_syrup", name = "Maple syrup", icon = 111, needs = { { "base.maple_sap", 20 } }, energy = 40,
    about = "Boil 20 pails of maple sap all day on the wood stove." },
  { id = "base.birch_syrup", name = "Birch syrup", icon = 112, needs = { { "base.birch_sap", 50 } }, energy = 50,
    about = "Birch sap is thinner: 50 pails for one bottle." },
  { id = "base.sumac_ade", name = "Sumac-ade", icon = 114, needs = { { "base.sumac_heads", 2 } }, water = 1, energy = 15,
    about = "Steep sumac heads in cool water." },
  { id = "base.peppery_carrots", name = "Peppery carrots", icon = 115, carrots = 2,
    needs = { { "base.prickly_ash_berries", 1 } }, energy = 40,
    about = "Roast carrots with crushed prickly ash." },
  -- from the beehive (src/bees.lua, 2026-12-11)
  { id = "base.honey_carrots", name = "Honey-glazed carrots", icon = 119, carrots = 2,
    needs = { { "base.honey", 1 } }, energy = 45,
    about = "Roast carrots with a spoon of honey." },
  -- from Ambrose's bakery (data/bakery.lua has the prices, 2026-12-22)
  { id = "base.butter_tart", name = "Butter tart", icon = "base.butter_tart", baked = true, energy = 20,
    about = "Runny in the middle, the proper way." },
  { id = "base.rye_loaf", name = "Rye loaf", icon = "base.rye_loaf", baked = true, energy = 30,
    about = "Dark, chewy and still warm." },
  { id = "base.onion_pie", name = "Onion pie", icon = "base.onion_pie", baked = true, energy = 60,
    about = "A whole supper in a crust." },
}
