-- data/tools.lua: Thea's tools, in the order L and R cycle through them.
-- icon = which 16x16 picture in assets/sprites/tools.png (counting from 1).
-- verb = the word shown on the A button hint when the tool can be used.
-- action = the farm action it does (see farm.apply in src/farm.lua).

return {
  { id = "base.scythe", name = "Scythe", icon = 6, verb = "Mow", action = "mow",
    about = "Cuts tall fallow grass so you can work the ground." },
  { id = "base.broadfork", name = "Broadfork", icon = 1, verb = "Loosen", action = "loosen",
    about = "Opens the ground without turning it over, so the soil life stays put." },
  { id = "base.rake", name = "Rake", icon = 2, verb = "Rake", action = "rake",
    about = "Levels loosened soil into a smooth bed for seeds." },
  { id = "base.carrot_seeds", name = "Carrot seeds", icon = 3, verb = "Plant", action = "plant", crop = "base.carrot",
    about = "Plant anywhere. Better soil means more carrots." },
  { id = "base.watering_can", name = "Watering can", icon = 4, verb = "Water", action = "water",
    about = "Crops only grow while their ground is wet. Refill at the well." },
  { id = "base.mulch_spreader", name = "Straw mulch", icon = 7, verb = "Mulch", action = "mulch",
    item = "base.mulch", about = "Spread straw on a plot so it stays wet longer. Craft it from fibre (X)." },
}
