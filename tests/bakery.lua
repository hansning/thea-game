-- tests/bakery.lua: the bakery's shelf, what Ambrose buys, and saving it.
-- Run from the repo folder with:  luajit tests/bakery.lua
love = { graphics = {} }
package.path = "./?.lua;" .. package.path
require("data.testing").on = false
local bakery, data = require("src.bakery"), require("data.bakery")
local bag, day, market = require("src.bag"), require("src.day"), require("src.market")
local items = require("data.items")

local function check(ok, msg)
  print((ok and "PASS " or "FAIL ") .. msg)
  if not ok then os.exit(1) end
end

local carrots = 0
bag.carrots = { count = function() return carrots end, take = function(n) carrots = carrots - n end }

local rows = bakery.rows(0)
check(#rows == #data.breads, "with no vegetables, only the food is listed")
for _, row in ipairs(rows) do
  check(row.meal and row.meal.baked and items[row.meal.id], row.bread.meal .. " is a meal and an item")
end

market.money = 5
check(not bakery.buy(data.breads[2]) and market.money == 5, "too dear: nothing changes")
check(bakery.buy(data.breads[1]) and market.money == 1 and bag.count("base.butter_tart") == 1, "a tart goes in the bag")

for _, id in ipairs(data.buys) do
  check(bakery.pays(id) > market.price(id).sell, "he pays more than the stand for " .. id)
end
day.number = 4
local per = market.price("base.carrot").per
carrots = per - 1
local paid, why = bakery.sell("base.carrot")
check(per == 1 or (not paid and why == "few" and carrots == per - 1), "part of a bunch isn't taken")
carrots, market.money = per * 5, 0
for _ = 1, data.perDay do check(bakery.sell("base.carrot"), "he buys a bunch") end
check(carrots == per * (5 - data.perDay) and market.money == data.perDay * bakery.pays("base.carrot"), "bunches out, money in")
paid, why = bakery.sell("base.carrot")
check(not paid and why == "full" and carrots == per * (5 - data.perDay), "then he's full for the day")

local saved = bakery.saveData()
bakery.loadData(nil)
check(bakery.room() == data.perDay, "older saves: he has room")
bakery.loadData(saved)
check(bakery.room() == 0, "loading remembers he's full")
day.number = 5
check(bakery.room() == data.perDay, "the next day he buys again")
print("All bakery checks passed.")
