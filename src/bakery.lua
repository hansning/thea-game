-- src/bakery.lua: buying food from Ambrose, and selling him vegetables
-- (data/bakery.lua has the food, the prices and what he bakes with).

local data = require("data.bakery")
local prices = require("data.market")
local bag = require("src.bag")
local day = require("src.day")
local market = require("src.market")
local stats = require("src.stats")      -- the shops' prices (Haggler)

local bakery = {
  day = 0,       -- the day he last bought something
  bought = 0,    -- how many bunches he bought that day
}

local mealById = {}
for _, meal in ipairs(require("data.meals")) do mealById[meal.id] = meal end

-- How many more bunches he'll take today
function bakery.room()
  if bakery.day ~= day.number then return data.perDay end
  return math.max(0, data.perDay - bakery.bought)
end

-- What he pays for one bunch, to the nearest dollar
function bakery.pays(cropId)
  return math.floor(prices.crops[cropId].sell * data.pay + 0.5)
end

function bakery.cost(bread) return stats.shopPrice(bread.price) end

-- The menu's rows: the food, then whichever of his vegetables Thea has.
-- carrots = how many carrots she has (they aren't counted in the bag)
function bakery.rows(carrots)
  local rows = {}
  for _, bread in ipairs(data.breads) do
    rows[#rows + 1] = { kind = "bread", bread = bread, meal = mealById[bread.meal] }
  end
  for _, id in ipairs(data.buys) do
    local have = id == "base.carrot" and carrots or bag.count(id)
    if have > 0 then rows[#rows + 1] = { kind = "baker", crop = id, have = have } end
  end
  return rows
end

-- Buy one thing to eat: it goes in the bag. Returns true if it worked.
function bakery.buy(bread)
  local cost = bakery.cost(bread)
  if market.money < cost then return false end
  market.money = market.money - cost
  bag.add(bread.meal)
  return true
end

-- Sell him one bunch. Returns what he paid, or nil and why ("full" for
-- today, or "few" when it isn't a whole bunch).
function bakery.sell(cropId)
  if bakery.room() == 0 then return nil, "full" end
  local per = prices.crops[cropId].per
  if bag.have(cropId) < per then return nil, "few" end
  if cropId == "base.carrot" then bag.carrots.take(per) else bag.take(cropId, per) end
  if bakery.day ~= day.number then bakery.day, bakery.bought = day.number, 0 end
  bakery.bought = bakery.bought + 1
  local paid = bakery.pays(cropId)
  market.money = market.money + paid
  return paid
end

function bakery.saveData() return { day = bakery.day, bought = bakery.bought } end
-- data is nil for a new farm and for saves made before the bakery opened
function bakery.loadData(saved)
  bakery.day, bakery.bought = saved and saved.day or 0, saved and saved.bought or 0
end

return bakery
