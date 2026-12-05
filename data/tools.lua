-- data/tools.lua: Thea's tools, in the order L and R cycle through them.
-- icon = which 16x16 picture in assets/sprites/tools.png (counting from 1).
-- verb = the word shown on the A button hint when the tool can be used.
-- action = the farm action it does (see farm.apply in src/farm.lua).
-- grip = how Thea carries it while walking: "shoulder", "side" or "front".

return {
  { id = "base.scythe", name = "Scythe", icon = 6, verb = "Mow", action = "mow", grip = "shoulder",
    about = "Cuts tall fallow grass so you can work the ground." },
  { id = "base.broadfork", name = "Broadfork", icon = 1, verb = "Loosen", action = "loosen", grip = "shoulder",
    about = "Opens the ground without turning it over, so the soil life stays put." },
  { id = "base.rake", name = "Rake", icon = 2, verb = "Rake", action = "rake", grip = "shoulder",
    about = "Levels loosened soil into a smooth bed for seeds." },
  { id = "base.carrot_seeds", name = "Carrot seeds", icon = 3, verb = "Plant", action = "plant", crop = "base.carrot", grip = "side",
    about = "Plant anywhere. Better soil means more carrots." },
  { id = "base.watering_can", name = "Watering can", icon = 4, verb = "Water", action = "water", grip = "side",
    about = "Crops only grow while their ground is wet. Refill at the well." },
  { id = "base.mulch_spreader", name = "Straw mulch", icon = 7, verb = "Mulch", action = "mulch", grip = "front",
    item = "base.mulch", about = "Spread straw on a plot so it stays wet longer. Craft it from fibre (X)." },
  { id = "base.shovel", name = "Shovel", icon = 15, verb = "Dig", action = "dig", grip = "shoulder",
    about = "Digs the ground one level down and gives you earth. Dig below level ground for a pond." },
  { id = "base.earth", name = "Earth", icon = 16, verb = "Pile up", action = "pile", item = "base.earth", grip = "front",
    about = "Piles earth one level up: fill in a pond, or build a mound or a little hill." },
  { id = "base.axe", name = "Axe", icon = 17, verb = "Chop", action = "chop", grip = "shoulder",
    about = "Three chops fell a tree for wood. The stump sprouts again in a few days." },
}
