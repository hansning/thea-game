-- src/bag.lua: what Thea is carrying (wood, stone, fibre, mulch) and what
-- she has built. Crafting (data/recipes.lua) happens here too.

local recipes = require("data.recipes")
local stats = require("src.stats")
local day = require("src.day")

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

-- Picked carrots are counted by the farm, not in the bag. main.lua fills these in.
bag.carrots = { count = function() return 0 end, take = function(n) end }
-- How many Thea has to craft with, carrots included
function bag.have(id) return id == "base.carrot" and bag.carrots.count() or bag.count(id) end

-- Can this recipe be made right now? (enough of everything, not built yet)
function bag.canCraft(recipe)
  if recipe.once and bag.built[recipe.id] then return false end
  if recipe.skill and not stats.has(recipe.skill) then return false end
  if not day.reached(recipe.year) then return false end
  for _, need in ipairs(recipe.needs) do
    if bag.have(need[1]) < need[2] then return false end
  end
  return true
end

-- Make it: use up the materials, then add the result. Returns true if it worked.
function bag.craft(recipe)
  if not bag.canCraft(recipe) then return false end
  for _, need in ipairs(recipe.needs) do
    if need[1] == "base.carrot" then bag.carrots.take(need[2]) else bag.take(need[1], need[2]) end
  end
  if recipe.makes then bag.add(recipe.makes[1], recipe.makes[2]) end
  if recipe.once then bag.built[recipe.id] = true end
  return true
end

-- One-off equipment such as the bug net lives in built, without a stack.
function bag.craftedMessage(recipe)
  local message = "Made " .. recipe.name:lower() .. "!"
  if not recipe.makes then return message end
  return message .. " I have " .. bag.count(recipe.makes[1]) .. "."
end

bag.recipes = recipes
-- The recipes Thea knows (some take a skill)
function bag.known()
  local list = {}
  for _, r in ipairs(recipes) do
    if (not r.skill or stats.has(r.skill)) and day.reached(r.year) then list[#list + 1] = r end
  end
  return list
end
return bag
