-- data/tools.lua: Thea's tools, in the order L and R cycle through them.
-- icon = which 16x16 picture in assets/sprites/tools.png (counting from 1).
-- verb = the word shown on the A button hint when the tool can be used.
-- action = the farm action it does (see farm.apply in src/farm.lua).
-- held = how she holds it (data/held_tools.lua); nil = the entry named like its action.
-- row = how many tiles one push does (nil = 1).
-- size = "big" (she can carry two big tools at a time; the rest wait on the
--   tool rack by the house), "small" (always with her: the watering can) or
--   "bag" (seeds and materials from her bag, always at hand).
-- from = where Thea gets it, if she doesn't start with it (Hans, 2026-12-09:
--   a new game starts with only the shovel and the watering can):
--   "shed" = hanging in the broken garden shed, hers once she clears its door;
--   "made" = made or bought (data/recipes.lua);
--   "skill" = learned later (the stats and skills, docs/copilot/05). Until
--   skills exist, testing mode gives it; older saves keep it.
--   Tools with no "from" are hers from the start.
-- defence = it can come along to the wild places and be used in a fight (Hans, 2026-12-23), with
--   X: a swing stops a rushing animal and tires it. It's never shown landing, and nobody is hurt.
--   reach = how near the animal has to be (pixels), tire = stamina it loses, wait = seconds
--   before she can swing again, rest = extra seconds the animal stops for. Away from home
--   these tools still can't dig, chop or lift.

return {
  { id = "base.scythe", size = "big", from = "shed", name = "Scythe", icon = 6, verb = "Mow", action = "mow",
    about = "Cuts tall fallow grass so you can work the ground." },
  { id = "base.broadfork", size = "big", from = "skill", name = "Broadfork",
    -- what Thea thinks when she needs it but hasn't learned it yet
    missing = "I remember Dad saying something about broadforking helping the soil structure... I'll have to learn how", icon = 1, verb = "Loosen", action = "loosen", defence = { reach = 84, tire = 2, wait = 9, rest = 0.5 },
    about = "Opens the ground without turning it over, so the soil life stays put." },
  { id = "base.rake", size = "big", from = "shed", name = "Rake", icon = 2, verb = "Rake", action = "rake",
    about = "Levels loosened soil into a smooth bed for seeds." },
  -- (its ID stays carrot_seeds so older saves still find it)
  { id = "base.carrot_seeds", size = "bag", name = "Seed pouch", icon = 3, verb = "Plant", action = "plant",
    about = "Plant anywhere. Better soil means a bigger harvest. Pick the seed with X." },
  { id = "base.watering_can", size = "small", name = "Watering can", icon = 4, verb = "Water", action = "water",
    about = "Crops only grow while their ground is wet. Refill at the well." },
  { id = "base.mulch_spreader", size = "bag", name = "Straw mulch", icon = 7, verb = "Mulch", action = "mulch",
    item = "base.mulch", about = "Spread straw on a plot so it stays wet longer. Craft it from fibre (X)." },
  { id = "base.shovel", size = "big", name = "Shovel", icon = 15, verb = "Dig", action = "dig", defence = { reach = 72, tire = 1, wait = 5, rest = 0 },
    about = "Digs farmland over, or digs the ground down for earth and ponds." },
  { id = "base.earth", size = "bag", name = "Earth", icon = 16, verb = "Pile up", action = "pile", item = "base.earth",
    about = "Piles earth one level up: fill in a pond, or build a mound or a little hill." },
  { id = "base.axe", size = "big", from = "shed", name = "Axe", icon = 17, verb = "Chop", action = "chop", defence = { reach = 60, tire = 1, wait = 5, rest = 0.6 },
    about = "Three chops fell a tree for wood. Stumps sprout again." },
  -- (the broadfork opens new ground; this one only lifts what's grown. Hans, 2026-12-22)
  { id = "base.garden_fork", size = "big", from = "shed", name = "Garden fork", icon = 23, verb = "Lift", action = "fork", defence = { reach = 84, tire = 1, wait = 6, rest = 0 },
    about = "Lifts carrots and onions whole, so none snap off in the ground: one more from every patch." },
  -- Push tools (Hans, 2026-12-22): each does a hand tool's job on a short row,
  -- walking away from her: the tile she faces and the next ones, until something's
  -- in the way. She has one once it's made or bought (data/recipes.lua, same ID).
  { id = "base.push_mower", size = "big", from = "made", name = "Push mower", icon = 20, verb = "Mow a row", action = "mow",
    held = "push_mower", row = 3, about = "A rotary mower with no engine: cuts three patches at a push. Meadows are too thick for it." },
  { id = "base.wheel_hoe", size = "big", from = "made", name = "Wheel hoe", icon = 21, verb = "Rake a row", action = "rake",
    held = "wheel_hoe", row = 3, about = "Smooths three loosened patches into beds at a push." },
  { id = "base.push_seeder", size = "big", from = "made", name = "Push seeder", icon = 22, verb = "Sow a row", action = "plant",
    held = "push_seeder", row = 3, about = "Sows three patches at a push, on loosened soil or beds. Pick the seed with X." },
}
