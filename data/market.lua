-- data/market.lua: money. Selling at the farm stand and buying seeds by mail.
--
-- The farm stand works like the honour-box stands along County roads: Thea
-- puts produce out, and overnight passers-by take what they want and leave
-- money in the box. For now everything on the stand sells each night.
--
-- Seeds come by mail order: order from the mailbox, and the packets arrive
-- the next morning. Prices are in dollars.
-- Everything sells bunched, at one price: $5 a bunch, pint, quart or basket
-- (Hans, 2026-12-06: nobody wants to play for 50 cents). The price formula
-- below decides how many picked crops go into one: a slow, fussy crop like
-- squash sells one at a time, quick plentiful beans go ten to a quart.
--   unit   = what Thea sells it in ("bunch", "pint", "quart", "basket", "each")
--   per    = how many picked crops make one unit. WORKED OUT from the formula;
--            write per = 4 on a crop to override it.
--   sell   = what one unit earns at the stand (bunchPrice unless written here)
--   packet = what a seed packet costs, and seeds = how many seeds are in it

local crops = require("data.crops")
local farming = require("data.farming")

local market = {
  startMoney = 20,
  bunchPrice = 5,      -- every bunch, pint, quart or basket sells for this
  startSeeds = { ["base.carrot"] = 10 },   -- a new farm starts with these

  crops = {
    ["base.carrot"]      = { unit = "bunch", packet = 3, seeds = 10 },
    ["base.bok_choy"]    = { unit = "bunch", packet = 4, seeds = 8 },
    ["base.cauliflower"] = { unit = "basket", packet = 5, seeds = 6 },
    ["base.gai_lan"]     = { unit = "bunch", packet = 4, seeds = 8 },
    ["base.tomato"]      = { unit = "quart", packet = 5, seeds = 6 },
    ["base.green_bean"]  = { unit = "quart", packet = 4, seeds = 10 },
    ["base.snow_pea"]    = { unit = "pint", packet = 4, seeds = 10 },
    ["base.pepper"]      = { unit = "quart", packet = 5, seeds = 6 },
    ["base.onion"]       = { unit = "basket", packet = 3, seeds = 10 },
    ["base.green_onion"] = { unit = "bunch", packet = 3, seeds = 10 },
    ["base.cilantro"]    = { unit = "bunch", packet = 3, seeds = 10 },
    ["base.corn"]        = { unit = "basket", packet = 4, seeds = 10 },
    ["base.squash"]      = { unit = "each", packet = 4, seeds = 6 },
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

-- Work out what one picked crop is worth. Returns the value and a breakdown
-- (for docs/tests). The stand sells them bunched (see below).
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
  return value / pieces, { hours = hours, tiles = tiles, work = work, value = value, pieces = pieces }
end

-- How many go in one bunch: enough to be worth about bunchPrice, at least one
for id, p in pairs(market.crops) do
  p.worth = market.priceFor(id)
  p.per = p.per or math.max(1, math.floor(market.bunchPrice / p.worth + 0.5))
  p.sell = p.sell or market.bunchPrice
end

-- "a quart of 10", "a bunch of 3", "one at a time"
function market.unitText(p)
  if p.per == 1 then return "one at a time" end
  return "a " .. p.unit .. " of " .. p.per
end

-- Money as text: "$12" or "$12.75"
function market.dollars(x)
  if x == math.floor(x) then return "$" .. x end
  return string.format("$%.2f", x)
end

return market
