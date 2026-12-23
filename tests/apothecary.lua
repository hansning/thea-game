-- tests/apothecary.lua: what Farida buys, her daily limit, and saving it.
-- Run from the repo folder with:  luajit tests/apothecary.lua
love = { graphics = {} }
package.path = "./?.lua;" .. package.path
require("data.testing").on = false
local shop, data = require("src.apothecary"), require("data.apothecary")
local bag, day, market = require("src.bag"), require("src.day"), require("src.market")
local villagers = require("src.villagers")
local items = require("data.items")

local function check(ok, msg)
  print((ok and "PASS " or "FAIL ") .. msg)
  if not ok then os.exit(1) end
end

-- every plant she wants is something Thea can really pick
local grows = {}
for _, p in pairs(require("data.plants")) do
  if type(p) == "table" then
    for _, kind in pairs(p) do if type(kind) == "table" and kind.gives then grows[kind.gives.item] = true end end
    if p.gives then grows[p.gives.item] = true end
  end
end
for _, herb in ipairs(data.buys) do
  check(items[herb.item] and grows[herb.item], herb.item .. " is an item that grows wild")
end
check(villagers.keeperOf("base.apothecary").id == "base.farida", "Farida keeps the apothecary")
check(#shop.rows() == 0, "nothing in the bag: nothing to sell")

day.number, market.money = 4, 0
local sumac = data.buys[2]
bag.add(sumac.item, data.perDay + 2)
check(#shop.rows() == 1 and shop.rows()[1].have == data.perDay + 2, "her list shows what Thea has")
local ok, why = shop.sell(data.buys[1])
check(not ok and why == "none" and market.money == 0, "nothing sold without the plant")
for _ = 1, data.perDay do check(shop.sell(sumac), "she buys one") end
check(bag.count(sumac.item) == 2 and market.money == data.perDay * sumac.price, "plants out, money in")
ok, why = shop.sell(sumac)
check(not ok and why == "full" and bag.count(sumac.item) == 2, "then her jars are full")

local saved = shop.saveData()
shop.loadData(nil)
check(shop.room() == data.perDay, "older saves: she has room")
shop.loadData(saved)
check(shop.room() == 0, "loading remembers she's full")
day.number = 5
check(shop.room() == data.perDay, "the next day she buys again")
print("All apothecary checks passed.")
