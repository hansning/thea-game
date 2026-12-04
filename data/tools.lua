-- data/tools.lua: Thea's tools, in the order L and R cycle through them.
-- icon = which 16x16 picture in assets/sprites/tools.png (counting from 1).
-- verb = the word shown on the A button hint when the tool can be used.

return {
  { id = "base.broadfork", name = "Broadfork", icon = 1, verb = "Loosen",
    about = "Opens hard ground without turning it over, so the soil life stays put." },
  { id = "base.rake", name = "Rake", icon = 2, verb = "Rake",
    about = "Levels loosened soil into a smooth bed for seeds." },
  { id = "base.carrot_seeds", name = "Carrot seeds", icon = 3, verb = "Plant", crop = "base.carrot",
    about = "Plant in a raked bed." },
  { id = "base.watering_can", name = "Watering can", icon = 4, verb = "Water",
    about = "Crops only grow while their bed is wet. Refill at the well." },
}
