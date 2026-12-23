-- data/hardware.lua: the hardware store in town (village building 0).
-- Thea can buy materials and the things she'd otherwise craft. It's open
-- set hours; nobody minds it by name yet (a clerk stands in).
--
-- Why it's dear (the town's own economics, after the shutdown):
--   * Nothing is made by machine any more. Every board is sawn at the mill,
--     every can is hammered at the forge, and it all comes in by wagon.
--   * So a shop price pays for the material, then for someone's hands:
--       material price = about twice what gathering it yourself costs you
--       made thing     = its materials at shop price x handMarkup
--   * That means crafting always wins: buying the wood and stone and making a
--     can yourself costs a fifth of buying the can. The shop is for
--     when you're short of time, not money.
-- Prices aren't balanced yet (Hans, 2026-12-06: economics come later), so
-- change any number here freely. Write price = 30 on a line to override.

local recipes = require("data.recipes")

local hardware = {
  open = 8, close = 18,         -- opening hours (game hours)
  handMarkup = 5,               -- labour is dear: made things cost 5x their materials (Hans)
  roundTo = 5,                  -- made things are priced to the nearest $5

  -- Loose materials, sold one at a time
  materials = {
    { id = "base.wood",  price = 4 },   -- sawn and hauled from the mill
    { id = "base.stone", price = 3 },   -- field stone, carted in
    { id = "base.fibre", price = 2 },   -- baled straw
  },

  -- Things she could craft instead (recipe IDs in data/recipes.lua)
  made = { "base.mulch", "base.scarecrow", "base.wind_chime", "base.big_can", "base.bee_hotel", "base.beehive",
           "base.bug_net", "base.crate", "base.cold_frame", "base.tunnel", "base.insect_net", "base.poly_tunnel",
           "base.push_mower", "base.wheel_hoe", "base.push_seeder" },
}

local materialPrice = {}
for _, m in ipairs(hardware.materials) do materialPrice[m.id] = m.price end

-- A made thing's price: its materials at shop price, times handMarkup,
-- rounded to the nearest $5
function hardware.priceOf(recipe)
  if recipe.price then return recipe.price end
  local cost = 0
  for _, need in ipairs(recipe.needs) do cost = cost + (materialPrice[need[1]] or 0) * need[2] end
  local p = cost * hardware.handMarkup
  return math.max(hardware.roundTo, math.floor(p / hardware.roundTo + 0.5) * hardware.roundTo)
end

-- The shelf: every row with its price, in the order shown
hardware.stock = {}
for _, m in ipairs(hardware.materials) do
  table.insert(hardware.stock, { item = m.id, price = m.price })
end
for _,id in ipairs(require("data.paints").order) do
  table.insert(hardware.stock, {item=id, price=10})
end
local byId = {}
for _, r in ipairs(recipes) do byId[r.id] = r end
for _, id in ipairs(hardware.made) do
  local r = assert(byId[id], "data/hardware.lua: no recipe " .. id)
  table.insert(hardware.stock, { recipe = r, price = hardware.priceOf(r) })
end

return hardware
