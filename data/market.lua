-- data/market.lua: money. Selling at the farm stand and buying seeds by mail.
--
-- The farm stand works like the honour-box stands along County roads: Thea
-- puts produce out, and overnight passers-by take what they want and leave
-- money in the box. For now everything on the stand sells each night.
--
-- Seeds come by mail order: order from the mailbox, and the packets arrive
-- the next morning. Prices are in dollars.
--   sell   = what one picked crop earns at the stand. WORKED OUT by the price
--            formula below, from how long the crop takes, how much work it is
--            and how much it gives (Hans, 2026-12-06). Write sell = 3 on a crop
--            to override the formula for that crop.
--   packet = what a seed packet costs, and seeds = how many seeds are in it
--
-- Prices are rounded to the nearest 25 cents. Quarters add up exactly in Lua
-- (unlike 10 cents), so money never shows long decimals.

local crops = require("data.crops")
local farming = require("data.farming")

local market = {
  startMoney = 20,
  startSeeds = { ["base.carrot"] = 10 },   -- a new farm starts with these

  crops = {
    ["base.carrot"]      = { packet = 3, seeds = 10 },
    ["base.bok_choy"]    = { packet = 4, seeds = 8 },
    ["base.cauliflower"] = { packet = 5, seeds = 6 },
    ["base.gai_lan"]     = { packet = 4, seeds = 8 },
    ["base.tomato"]      = { packet = 5, seeds = 6 },
    ["base.green_bean"]  = { packet = 4, seeds = 10 },
    ["base.snow_pea"]    = { packet = 4, seeds = 10 },
    ["base.pepper"]      = { packet = 5, seeds = 6 },
    ["base.onion"]       = { packet = 3, seeds = 10 },
    ["base.green_onion"] = { packet = 3, seeds = 10 },
    ["base.cilantro"]    = { packet = 3, seeds = 10 },
    ["base.corn"]        = { packet = 4, seeds = 10 },
    ["base.squash"]      = { packet = 4, seeds = 6 },
  },
}

-- The price formula: a crop earns money for the TIME it takes up a tile, for
-- the WORK it needs, and pays back its seed. That total is shared out over
-- everything one plant gives in a raked bed. So a quick crop that gives a lot
-- sells cheap per piece, and a slow, fussy one sells dear. No crop should be
-- "the best": each earns about the same for the tile-hours and work it costs.
-- The full table, and real market prices to compare, are in docs/crops.md.
market.formula = {
  perHour = 0.15,     -- dollars per game hour a plant holds its tile (wet-soil hours)
  perWork = 0.40,     -- dollars per job: planting, each watering, each picking, care
  -- how often it needs the can, compared with a medium crop (data/crops.lua water)
  watering = { low = 0.75, medium = 1, high = 1.25 },
  -- one-off extra work or attention for a crop's habits (data/crops.lua habit)
  care = { trellis = 3, tall = 1, block = 1, bolts = 1, needsBees = 1 },
}

-- Work out one crop's price. Returns the price and a breakdown (for docs/tests).
function market.priceFor(id)
  local c, p, f = crops[id], market.crops[id], market.formula
  local picks = c.harvest == "repeat" and c.picks or 1
  -- how long it holds its tile: growing, then regrowing between pickings
  local hours = c.growHours + (picks - 1) * (c.regrowHours or 0)
  local habit = c.habit or {}
  local tiles = 1 + (habit.spreads or 0)        -- squash vines take more room
  local care = 0
  for name, extra in pairs(f.care) do if habit[name] then care = care + extra end end
  local waterings = hours / farming.wetHours * f.watering[c.water or "medium"]
  local work = 1 + waterings + picks + care     -- plant + water + pick + care
  local seed = p.packet / p.seeds
  local value = f.perHour * hours * tiles + f.perWork * work + seed
  local pieces = farming.soils.bed.yield * picks  -- everything one plant gives
  local price = math.max(0.25, math.floor(value / pieces * 4 + 0.5) / 4)
  return price, { hours = hours, tiles = tiles, work = work, value = value, pieces = pieces }
end

for id, p in pairs(market.crops) do
  p.sell = p.sell or market.priceFor(id)
end

-- Money as text: "$12" or "$12.75"
function market.dollars(x)
  if x == math.floor(x) then return "$" .. x end
  return string.format("$%.2f", x)
end

return market
