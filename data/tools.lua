-- data/tools.lua: Thea's tools, in the order L and R cycle through them.
-- icon = which 16x16 picture in assets/sprites/tools.png (counting from 1).
-- verb = the word shown on the A button hint when the tool can be used.
-- action = the farm action it does (see farm.apply in src/farm.lua).
-- grip = how Thea carries it while walking: "shoulder", "side" or "front".
-- size = "big" (she can carry two big tools at a time; the rest wait on the
--   tool rack by the house), "small" (always with her: the watering can) or
--   "bag" (seeds and materials from her bag, always at hand).
-- from = where Thea gets it, if she doesn't start with it (Hans, 2026-12-09:
--   a new game starts with only the shovel and the watering can):
--   "shed" = hanging in the broken garden shed, hers once she clears its door;
--   "skill" = learned later (the stats and skills, docs/copilot/05). Until
--   skills exist, testing mode gives it; older saves keep it.
--   Tools with no "from" are hers from the start.

return {
  { id = "base.scythe", size = "big", from = "shed", name = "Scythe", icon = 6, verb = "Mow", action = "mow", grip = "shoulder",
    about = "Cuts tall fallow grass so you can work the ground." },
  { id = "base.broadfork", size = "big", from = "skill", name = "Broadfork",
    -- what Thea thinks when she needs it but hasn't learned it yet
    missing = "I remember Dad saying something about broadforking helping the soil structure... I'll have to learn how", icon = 1, verb = "Loosen", action = "loosen", grip = "shoulder",
    about = "Opens the ground without turning it over, so the soil life stays put." },
  { id = "base.rake", size = "big", from = "shed", name = "Rake", icon = 2, verb = "Rake", action = "rake", grip = "shoulder",
    about = "Levels loosened soil into a smooth bed for seeds." },
  -- (its ID stays carrot_seeds so older saves still find it)
  { id = "base.carrot_seeds", size = "bag", name = "Seed pouch", icon = 3, verb = "Plant", action = "plant", grip = "side",
    about = "Plant anywhere. Better soil means a bigger harvest. Pick the seed with X." },
  { id = "base.watering_can", size = "small", name = "Watering can", icon = 4, verb = "Water", action = "water", grip = "side",
    about = "Crops only grow while their ground is wet. Refill at the well." },
  { id = "base.mulch_spreader", size = "bag", name = "Straw mulch", icon = 7, verb = "Mulch", action = "mulch", grip = "front",
    item = "base.mulch", about = "Spread straw on a plot so it stays wet longer. Craft it from fibre (X)." },
  { id = "base.shovel", size = "big", name = "Shovel", icon = 15, verb = "Dig", action = "dig", grip = "shoulder",
    about = "Digs farmland over, or digs the ground down for earth and ponds." },
  { id = "base.earth", size = "bag", name = "Earth", icon = 16, verb = "Pile up", action = "pile", item = "base.earth", grip = "front",
    about = "Piles earth one level up: fill in a pond, or build a mound or a little hill." },
  { id = "base.axe", size = "big", from = "shed", name = "Axe", icon = 17, verb = "Chop", action = "chop", grip = "shoulder",
    about = "Three chops fell a tree for wood. Stumps sprout again." },
}
