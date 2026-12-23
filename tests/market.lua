-- tests/market.lua: checks the Fivesday farmers market (src/farmers_market.lua)
-- and freshness (src/freshness.lua) without opening a window.
-- Run from the repo folder with:  luajit tests/market.lua

love = {
  graphics = {},
  keyboard = { isDown = function() return false end },
  joystick = { getJoysticks = function() return {} end },
  timer = { getDelta = function() return 0 end, getTime = function() return 0 end },
}
package.path = "./?.lua;" .. package.path
require("data.testing").on = false
math.randomseed(7)

local function check(ok, msg)
  print((ok and "PASS " or "FAIL ") .. msg)
  if not ok then os.exit(1) end
end

local freshness = require("src.freshness")
local fm = require("src.farmers_market")
local data = require("data.farmers_market")
local crops = require("data.crops")
local prices = require("data.market")
local calendar = require("data.calendar")
local map = require("src.map")
local villagers = require("src.villagers")

-- 0. Every crop has a keeping time, and the cured ones keep as well out of the cold
for id, c in pairs(crops) do
  check(type(c.keeps) == "number" and c.keeps >= 1, id .. " has keeps")
  check(freshness.keepsOut(id) >= 1, id .. " keeps at least a day out of the cold")
end
check(freshness.keepsOut("base.onion") == crops["base.onion"].keeps, "cured onions keep as well in the bag")
check(freshness.keepsOut("base.cauliflower") < crops["base.cauliflower"].keeps, "cauliflower keeps less in the bag")

-- 1. Labels: pick Foursday, sell Fivesday
check(freshness.label("base.tomato", 5, 5) == "just picked", "tomato picked today is just picked")
check(freshness.label("base.tomato", 5, 6) == "just picked", "tomato picked yesterday is still just picked")
check(freshness.label("base.tomato", 5, 7) == "spoiled", "tomato two days old has spoiled")
check(freshness.label("base.carrot", 1, 5) == "fresh", "carrots four days old are fresh")
check(freshness.label("base.carrot", 1, 11) == "tired", "carrots ten days old are tired")

-- 2. The notebook follows the bag: oldest used first, new ones picked today
freshness.loadData(nil)
freshness.sync("base.tomato", 3, 1)
freshness.sync("base.tomato", 5, 2)
check(#freshness.batches["base.tomato"] == 2, "two batches of tomatoes")
freshness.sync("base.tomato", 4, 2)
check(freshness.batches["base.tomato"][1].n == 2, "the oldest is used first")
local lost = freshness.spoil(3)
check(lost["base.tomato"] == 2, "day-1 tomatoes spoil by day 3")
check(freshness.batches["base.tomato"][1].day == 2, "day-2 tomatoes are left")
local saved = freshness.saveData()
freshness.loadData(saved)
check(freshness.batches["base.tomato"][1].n == 2, "freshness saves and loads by crop ID")

-- 3. Market days: Fivesdays, not in winter
check(fm.isMarketDay(5), "day 5 (the first Fivesday) is market day")
check(not fm.isMarketDay(6), "Onesday isn't")
local winterMarket
for n = 3 * calendar.daysPerSeason + 1, 4 * calendar.daysPerSeason do
  if (n - 1) % #calendar.weekdays + 1 == data.marketDay then winterMarket = n end
end
check(winterMarket and not fm.isMarketDay(winterMarket), "no market on a winter Fivesday")

-- 4. A pretend bag, and a market morning
local bag = { ["base.carrot"] = 9, ["base.tomato"] = 4, ["base.squash"] = 2 }
local money = 0
fm.hooks = {
  count = function(id) return bag[id] or 0 end,
  take = function(id, n) bag[id] = bag[id] - n end,
  give = function(id, n) bag[id] = (bag[id] or 0) + n end,
  pay = function(d) money = money + d end,
}
freshness.loadData(nil)
for id, n in pairs(bag) do freshness.sync(id, n, 4) end
fm.loadData(nil)
local per = prices.crops["base.carrot"].per
check(fm.load("base.carrot", true), "load a bunch of carrots")
check(bag["base.carrot"] == 9 - per, "loading takes " .. per .. " carrots from the bag")
for _ = 1, 10 do fm.load("base.tomato", true) end
check(fm.inBarrow("base.tomato") == math.floor(4 / prices.crops["base.tomato"].per), "only whole quarts of tomatoes load")
check(not select(1, fm.load("base.tomato", true)), "no half quarts")
fm.load("base.squash", true); fm.load("base.squash", true)
local loaded = #fm.barrow
check(fm.setUp(5, true), "set up the stall on Fivesday")
check(fm.fullness() > 0, "the crates have produce")
check(#fm.barrow + fm.fullness() * data.crates * data.crateHolds == loaded, "nothing lost filling the crates")
check(fm.price("base.squash") >= prices.crops["base.squash"].sell, "market prices are at least the stand's")

-- customers come, line up and get served (the village must exist for walking)
local said = {}
local ctx = { day = 5, hour = data.opens, rainy = false, say = function(t) table.insert(said, t) end }
local served, guard = 0, 0
while served < 2 and guard < 20000 do
  guard = guard + 1
  villagers.update(0.05, 9)     -- (works out the ways through town, a bit each frame)
  ctx.hour = math.min(data.closes - 0.01, ctx.hour + 0.002)
  fm.update(0.05, ctx)
  if fm.front() then
    local words, paid = fm.serve(5)
    check(type(words) == "string", "served someone: " .. words)
    served = served + 1
  end
end
check(served == 2, "two customers came to the front of the line")
check(money == fm.stall.earned, "takings go in the money box")
local rep = fm.reputation
check(rep >= data.reputation.start, "fresh produce doesn't cost reputation")

-- a customer who waits too long wanders off, kindly
local before = fm.reputation
local waited = false
for _ = 1, 20000 do
  ctx.hour = math.min(data.closes - 0.01, ctx.hour + 0.0005)
  fm.update(0.05, ctx)
  if fm.front() then waited = true end
  if waited and not fm.front() then break end
end
check(fm.stall.wandered >= 1, "someone gave up waiting")
check(fm.reputation < before + 5, "waiting costs a little reputation")

-- 5. Saving with the stall up keeps the crates' produce (as barrow)
local s = fm.saveData()
local units = #fm.barrow
for _, c in ipairs(fm.stall.crates) do units = units + #c.units end
check(#s.barrow == units, "a save during market keeps everything")

-- 6. Pack up: leftovers go back in the bag with their picking day
local bagBefore = bag["base.carrot"] + bag["base.tomato"] + bag["base.squash"]
ctx.hour = data.closes
fm.update(0.05, ctx)
check(fm.stall == nil and fm.lastMarket == 5, "the market packs up at 1 PM")
check(#fm.barrow == 0, "the barrow is empty after market")
check(bag["base.carrot"] + bag["base.tomato"] + bag["base.squash"] >= bagBefore, "leftovers are back in the bag")
check(said[#said]:match("^Market's over"), "a few words about the morning: " .. said[#said])

-- 7. Without a wheelbarrow: an armful
fm.loadData(nil)
bag = { ["base.squash"] = 20 }
freshness.loadData(nil); freshness.sync("base.squash", 20, 5)
check(fm.setUp(5, false), "set up with an armful")
check(fm.fullness() * data.crates * data.crateHolds + #fm.barrow <= data.armful, "an armful is at most " .. data.armful)

print("All market checks passed.")
