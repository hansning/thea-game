love = { graphics = {} }
local bag = require("src.bag")
for _, recipe in ipairs(bag.recipes) do
  if recipe.id == "base.bug_net" then
    for _, need in ipairs(recipe.needs) do bag.add(need[1],need[2]) end
    assert(bag.craft(recipe) and bag.built[recipe.id])
    assert(bag.craftedMessage(recipe) == "Made bug net!")
    assert(not bag.canCraft(recipe))
    print("PASS bug net crafting confirmation")
    return
  end
end
error("Missing bug net recipe")
