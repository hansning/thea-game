-- data/market.lua: money. Selling at the farm stand and buying seeds by mail.
--
-- The farm stand works like the honour-box stands along County roads: Thea
-- puts produce out, and overnight passers-by take what they want and leave
-- money in the box. For now everything on the stand sells each night.
--
-- Seeds come by mail order: order from the mailbox, and the packets arrive
-- the next morning. Prices are in dollars.
-- Prices come from the price formula below, then (Hans, 2026-12-06):
--   * worth $5 or more: sold one at a time at that price, to the nearest dollar
--     (a squash about $18, a bunch of carrots $8)
--   * worth less: bunched, so several make one $5 bunch, pint or quart
--     (two quarts' worth of beans sell together). Nobody plays for 50 cents.
--   unit   = what one is sold as ("bunch", "head", "quart", "basket", "each")
--   per    = how many picked crops make one (1 unless it's bunched). WORKED OUT;
--            write per = 3 on a crop to override it.
--   sell   = what one earns at the stand. WORKED OUT; write sell = 6 to override.
--   packet = what a seed packet costs, and seeds = how many seeds are in it

local crops = require("data.crops")
local farming = require("data.farming")

local market = {
  startMoney = 20,
  bunchPrice = 5,      -- anything worth less than this is bunched to this price
  startSeeds = { ["base.carrot"] = 10 },   -- a new farm starts with these

  crops = {
    ["base.carrot"]      = { unit = "bunch", packet = 3, seeds = 10 },
    ["base.bok_choy"]    = { unit = "head", packet = 4, seeds = 8 },
    ["base.cauliflower"] = { unit = "head", packet = 5, seeds = 6 },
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
    -- cut flowers (2026-12-22), sold in bunches
    ["base.shasta_daisy"]      = { unit = "bunch", packet = 4, seeds = 8 },
    ["base.black_eyed_susan"]  = { unit = "bunch", packet = 4, seeds = 8 },
    ["base.new_england_aster"] = { unit = "bunch", packet = 4, seeds = 8 },
  },

  -- Things that aren't crops but sell at the stand and the market, with a
  -- set price (no formula). They join market.crops below, so the stand and
  -- the market treat them like produce (customers name them by
  -- data/farmers_market.lua "say").
  goods = {
    -- beekeeping (2026-12-11): County honey goes for about $12 to $15 a 500 g jar
    ["base.honey"]   = { unit = "jar", per = 1, sell = 12 },
    ["base.beeswax"] = { unit = "block", per = 1, sell = 6 },
    -- Mum's walking onions and Dad's sunchokes (2026-12-25): no seeds to buy,
    -- so a set price like green onions and a basket of roots
    ["base.walking_onion"] = { unit = "bunch", per = 3, sell = 5 },
    ["base.sunchoke"]      = { unit = "basket", per = 3, sell = 5 },
  },
}

-- The price formula: a crop earns money for the TIME it takes up a tile, for
-- the WORK it needs, and pays back its seed. That total is shared out over
-- everything one plant gives in a raked bed. So a quick crop that gives a lot
-- sells cheap per piece, and a slow, fussy one sells dear. No crop should be
-- "the best": each earns about the same for the tile-hours and work it costs.
-- The full table, and real market prices to compare, are in docs/crops.md.
market.formula = {
  perHour = 0.15,     -- dollars per hour a plant holds its tile (wet-soil hours, after "pace")
  perWork = 0.40,     -- dollars per job: planting, each watering, each picking, care
  -- Crops take five times as long since 2026-12-22 (data/crops.lua HOURS_PER_REAL_DAY),
  -- but prices stayed put: hours are divided by this before they're priced.
  pace = 5,
  scale = 4,          -- everything x4, so a day's work feels worth it (Hans, 2026-12-06)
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
  local hours = (c.growHours + (picks - 1) * (c.regrowHours or 0)) / f.pace
  local habit = c.habit or {}
  local tiles = 1 + (habit.spreads or 0)        -- squash vines take more room
  local care = 0
  for name, extra in pairs(f.care) do if habit[name] then care = care + extra end end
  local waterings = hours / farming.wetHours * f.watering[c.water or "medium"]
  local work = 1 + waterings + picks + care     -- plant + water + pick + care
  local seed = p.packet / p.seeds
  local value = (f.perHour * hours * tiles + f.perWork * work + seed) * f.scale
  local pieces = farming.soils.bed.yield * picks  -- everything one plant gives
  return value / pieces, { hours = hours, tiles = tiles, work = work, value = value, pieces = pieces }
end

-- Bunch the cheap ones: enough to be worth about bunchPrice. The rest sell
-- one at a time, rounded to the nearest dollar.
for id, p in pairs(market.crops) do
  p.worth = market.priceFor(id)
  if p.worth >= market.bunchPrice then
    p.per = p.per or 1
    p.sell = p.sell or math.floor(p.worth + 0.5)
  else
    p.per = p.per or math.max(1, math.floor(market.bunchPrice / p.worth + 0.5))
    p.sell = p.sell or market.bunchPrice
  end
end

-- Seedlings are goods too (data/seedlings.lua)
for id, s in pairs(require("data.seedlings").kinds) do
  market.goods[id .. "_seedling"] = { unit = "pot", per = 1, sell = s.sell }
end

for id,egg in pairs(require("data.breeds").eggs) do
  market.goods[id] = {unit="each", per=1, sell=egg.sell}
end

-- The goods (honey...) sell like produce from here on
for id, g in pairs(market.goods) do market.crops[id] = g end

-- How it's sold, as text after the price: "$18 each", "$8 a bunch",
-- "$5 a quart (2 picked)"
function market.unitText(p)
  if p.unit == "each" then return "each" end
  if p.per == 1 then return "a " .. p.unit end
  return "a " .. p.unit .. " (" .. p.per .. " picked)"
end

-- Money as text: "$12" or "$12.75"
function market.dollars(x)
  if x == math.floor(x) then return "$" .. x end
  return string.format("$%.2f", x)
end

return market
