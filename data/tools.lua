-- data/tools.lua: Thea's tools, in the order L and R cycle through them.
-- icon = which 16x16 picture in assets/sprites/tools.png (counting from 1).
-- verb = the word shown on the A button hint when the tool can be used.
-- action = the farm action it does (see farm.apply in src/farm.lua).
-- grip = how Thea carries it while walking: "shoulder", "side" or "front".
-- size = "big" (she can carry two big tools at a time; the rest wait on the
--   tool rack by the house), "small" (always with her: the watering can) or
--   "bag" (seeds and materials from her bag, always at hand).

return {
  { id = "base.scythe", size = "big", name = "Scythe", icon = 6, verb = "Mow", action = "mow", grip = "shoulder",
    about = "Cuts tall fallow grass so you can work the ground." },
  { id = "base.broadfork", size = "big", name = "Broadfork", icon = 1, verb = "Loosen", action = "loosen", grip = "shoulder",
    about = "Opens the ground without turning it over, so the soil life stays put." },
  { id = "base.rake", size = "big", name = "Rake", icon = 2, verb = "Rake", action = "rake", grip = "shoulder",
    about = "Levels loosened soil into a smooth bed for seeds." },
  -- (its ID stays carrot_seeds so older saves still find it)
  { id = "base.carrot_seeds", size = "bag", name = "Seed pouch", icon = 3, verb = "Plant", action = "plant", grip = "side",
    about = "Plant anywhere. Better soil means a bigger harvest. Pick the seed with X." },
  { id = "base.watering_can", size = "small", name = "Watering can", icon = 4, verb = "Water", action = "water", grip = "side",
    about = "Crops only grow while their ground is wet. Refill at the well." },
  { id = "base.mulch_spreader", size = "bag", name = "Straw mulch", icon = 7, verb = "Mulch", action = "mulch", grip = "front",
    item = "base.mulch", about = "Spread straw on a plot so it stays wet longer. Craft it from fibre (X)." },
  { id = "base.shovel", size = "big", name = "Shovel", icon = 15, verb = "Dig", action = "dig", grip = "shoulder",
    about = "Digs the ground down a level for earth. Dig deep for a pond." },
  { id = "base.earth", size = "bag", name = "Earth", icon = 16, verb = "Pile up", action = "pile", item = "base.earth", grip = "front",
    about = "Piles earth one level up: fill in a pond, or build a mound or a little hill." },
  { id = "base.axe", size = "big", name = "Axe", icon = 17, verb = "Chop", action = "chop", grip = "shoulder",
    about = "Three chops fell a tree for wood. Stumps sprout again." },
}
