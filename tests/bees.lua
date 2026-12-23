-- tests/bees.lua: checks the beehive rules (src/bees.lua, data/bees.lua)
-- without the game. Run from the repo folder with:  luajit tests/bees.lua

love = {
  graphics = {},
  keyboard = { isDown = function() return false end },
  joystick = { getJoysticks = function() return {} end },
  timer = { getDelta = function() return 0 end },
}
package.path = "./?.lua;" .. package.path
require("data.testing").on = false

local bees = require("src.bees")
local data = require("data.bees")
local prices = require("data.market")
local items = require("data.items")
local recipes = require("data.recipes")
local freshness = require("src.freshness")

local function check(ok, msg)
  print((ok and "PASS " or "FAIL ") .. msg)
  if not ok then os.exit(1) end
end

-- A pretend farm: a meadow everywhere, or nothing at all
local meadow = { soil = "meadow" }
local field = {
  plotAt = function() return meadow end,
  plantAt = function() return nil end,
  growth = function() return 0 end,
}
local bare = {
  plotAt = function() return { soil = "grass" } end,
  plantAt = function() return nil end,
  growth = function() return 0 end,
}

-- 1. No hive, no bees, nothing to order
bees.reset()
check(not bees.canOrder("spring", 1), "no hive: no colony to order")
bees.hive = { col = 10, row = 10 }
check(bees.canOrder("spring", 1) and bees.canOrder("summer", 15), "a hive set down: bees can be ordered in spring and early summer")
check(not bees.canOrder("summer", 16) and not bees.canOrder("autumn", 1) and not bees.canOrder("winter", 3),
  "no bees for sale from mid-summer to winter")
check(bees.newDay(field, "spring", false) == nil and bees.honey == 0, "an empty hive makes no honey")

-- 2. The bees arrive the next morning
bees.ordered = true
check(bees.newDay(field, "spring", false) ~= nil and bees.colony and not bees.ordered, "the ordered bees arrive the next morning")
check(not bees.canOrder("spring", 2), "a hive with bees can't be ordered more")

-- 3. Honey comes from flowers in reach, by season and weather
local side = data.reach * 2 + 1
check(bees.flowers(field, "summer") == side * side, "every meadow tile in reach counts")
check(bees.flowers(bare, "summer") == 0, "mown grass has no flowers")
check(bees.dayHoney(100, "summer", false) == data.maxPerDay, "a sea of flowers is capped")
check(bees.dayHoney(100, "summer", true) == 0, "no honey on a rainy day")
check(bees.dayHoney(100, "winter", false) == 0, "no honey in winter")
check(bees.dayHoney(20, "spring", false) < bees.dayHoney(20, "summer", false), "summer is the honey flow")

-- 4. Thea takes only what's above the bees' share
bees.honey = data.share - 0.5
check(bees.ready() == 0, "nothing to take below the bees' share")
bees.honey = data.share + 9.7
check(bees.ready() == 9, "whole jars above the share can be taken")
local jars, wax = bees.take()
check(jars == 9 and wax == 1 and bees.honey >= data.share, "9 jars and a block of wax; the share stays")
check(bees.take() == 0, "nothing more to take")
for _ = 1, 30 do bees.newDay(field, "summer", false) end
check(bees.honey == data.holds, "a full hive stops at " .. data.holds .. " jars")

-- 5. Winter: the bees eat their share but never run out
for _ = 1, 100 do bees.newDay(field, "winter", false) end
check(bees.colony and bees.honey >= 1, "the colony lives through a long winter")

-- 6. Pollination: the hive's bees and the bee hotel's wild bees
check(bees.pollinates(10 + data.reach, 10, nil), "the hive's bees reach " .. data.reach .. " tiles")
check(not bees.pollinates(10 + data.reach + 1, 10, nil), "but no further")
bees.colony = false
check(not bees.pollinates(11, 10, nil), "an empty hive pollinates nothing")
check(bees.pollinates(31, 30, { col = 30, row = 30 }), "the bee hotel's wild bees help close by")
check(not bees.pollinates(30 + data.hotelReach + 1, 30, { col = 30, row = 30 }), "but only close by")

-- 7. Saving and loading
bees.reset()
bees.hive, bees.colony, bees.honey, bees.waxLeft = { col = 3, row = 4 }, true, 12.5, 3
local saved = bees.saveData()
bees.reset()
bees.loadData(saved)
check(bees.hive.col == 3 and bees.colony and bees.honey == 12.5 and bees.waxLeft == 3, "the hive saves and loads")
bees.loadData(nil)
check(bees.hive == nil and not bees.colony, "older saves start without a hive")

-- 8. The data joins up: a recipe, items, prices, never spoiling
local found
for _, r in ipairs(recipes) do if r.id == "base.beehive" then found = r end end
check(found and found.once, "the beehive is a one-off recipe")
check(items["base.honey"] and items["base.beeswax"] and items["base.honey_carrots"], "honey, wax and the meal are items")
check(prices.crops["base.honey"].sell == 12 and prices.crops["base.beeswax"].per == 1, "honey and wax sell at the stand")
check(freshness.label("base.honey", 1, 900) ~= "spoiled", "honey never spoils")

-- 9. A squash near bees gives more (src/farm.lua farm.yield)
local farm = require("src.farm")
local plot = { col = 5, row = 5, soil = "bed", crop = "base.squash", vines = 1 }
farm.pollinated = nil
local alone = farm.yield(plot)
farm.pollinated = function() return true end
check(farm.yield(plot) == alone + data.pollinated, "a squash near bees gives " .. data.pollinated .. " more")
plot.crop = "base.carrot"
local withBees = farm.yield(plot)
farm.pollinated = nil
check(farm.yield(plot) == withBees, "crops that don't need bees are unchanged")

print("All bee checks passed.")
