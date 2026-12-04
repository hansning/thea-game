-- src/bag.lua: what Thea is carrying (wood, stone, fibre, mulch) and what
-- she has built. Crafting (data/recipes.lua) happens here too.

local recipes = require("data.recipes")

local bag = {
  items = {},    -- item id -> how many, e.g. items["base.wood"] = 3
  built = {},    -- recipe id -> true, for things built once
}

function bag.count(id) return bag.items[id] or 0 end

function bag.add(id, n)
  bag.items[id] = bag.count(id) + (n or 1)
end

function bag.take(id, n)
  if bag.count(id) < (n or 1) then return false end
  bag.items[id] = bag.count(id) - (n or 1)
  return true
end

-- Can this recipe be made right now? (enough of everything, not built yet)
function bag.canCraft(recipe)
  if recipe.once and bag.built[recipe.id] then return false end
  for _, need in ipairs(recipe.needs) do
    if bag.count(need[1]) < need[2] then return false end
  end
  return true
end

-- Make it: use up the materials, then add the result. Returns true if it worked.
function bag.craft(recipe)
  if not bag.canCraft(recipe) then return false end
  for _, need in ipairs(recipe.needs) do bag.take(need[1], need[2]) end
  if recipe.makes then bag.add(recipe.makes[1], recipe.makes[2]) end
  if recipe.once then bag.built[recipe.id] = true end
  return true
end

bag.recipes = recipes
return bag
