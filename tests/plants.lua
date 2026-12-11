-- tests/plants.lua: checks the trees and shrubs of data/plants.lua, picking,
-- sap taps and the field guide, without the game.
-- Run from the repo folder with:  luajit tests/plants.lua

love = {
  graphics = {},
  keyboard = { isDown = function() return false end },
  joystick = { getJoysticks = function() return {} end },
  timer = { getDelta = function() return 0 end },
}
package.path = "./?.lua;" .. package.path
require("data.testing").on = false        -- real seasons, not "always in season"

local map = require("src.map")
local plantData = require("data.plants")
local plants = require("src.plants")
local guide = require("src.field_guide")
local items = require("data.items")
local meals = require("data.meals")

local function check(ok, msg)
  print((ok and "PASS " or "FAIL ") .. msg)
  if not ok then os.exit(1) end
end

-- 1. Every spot is on open ground in a real region, one plant per tile
local OPEN = { m = true, g = true, [","] = true, a = true, l = true }
local seen = {}
for region, list in pairs(plantData.places) do
  local r = map.regions[region]
  check(r ~= nil, region .. " is a real region")
  for _, spot in ipairs(list) do
    local def = plantData.kinds[spot[1]]
    check(def ~= nil, spot[1] .. " is a kind in data/plants.lua")
    local col, row = spot[2], r.first + spot[3] - 1
    local k = col .. "," .. row
    check(not seen[k], spot[1] .. " at " .. region .. " " .. spot[2] .. "," .. spot[3] .. " has its own tile")
    seen[k] = true
    check(OPEN[map.letter(col, row)] == true, spot[1] .. " at " .. region .. " " .. spot[2] .. "," .. spot[3]
      .. " stands on open ground (" .. map.letter(col, row) .. ")")
    check(map.plantAt(col, row) and map.plantAt(col, row).id == spot[1], "map.plantAt finds it")
    check(#map.shapeOf(col, row) > 0, "it blocks walking")
  end
end

-- 2. Every kind's items exist, with an icon; the trees are trees on the map
for id, def in pairs(plantData.kinds) do
  check(def.guide and #def.guide > 0, id .. " has a field guide line")
  if def.gives then check(items[def.gives.item] and items[def.gives.item].icon, id .. " gives a real item with an icon") end
end
for treeId, tap in pairs(plantData.taps) do check(items[tap.item] ~= nil, treeId .. " sap is a real item") end
for _, m in ipairs(meals) do
  if not m.raw then check(items[m.id] ~= nil, m.id .. " (a meal) is an item") end
  for _, need in ipairs(m.needs or {}) do check(items[need[1]] ~= nil, m.id .. " needs a real item " .. need[1]) end
end
local treesOnMap = 0
for _, t in ipairs(map.trees) do if t.plant then treesOnMap = treesOnMap + 1 end end
check(treesOnMap > 0, "the nut trees and pawpaws joined map.trees (" .. treesOnMap .. ")")

-- 3. Seasons: day 1 is Spring 1; 10-day seasons (data/calendar.lua)
local service
for _, p in ipairs(map.plants) do if p.id == "base.serviceberry" then service = p; break end end
check(not plants.inSeason(service, 1), "no serviceberries on Spring 1")
check(plants.inSeason(service, 11) ~= nil, "serviceberries on Summer 1 (day 11)")
check(plants.inSeason(service, 51) ~= nil, "and again next year (day 51)")
check(plants.canPick(service, 11), "can pick them")
local item, n = plants.pick(service, 11)
check(item == "base.serviceberries" and n > 0, "picking gives serviceberries")
check(not plants.canPick(service, 11), "not again the same day")
check(plants.canPick(service, 13), "again two days later")

-- 4. Sap: maples from late winter into early spring; birches just after
check(plants.sapRunning("base.sugar_maple", 37), "maple sap runs on Winter 7")
check(plants.sapRunning("base.sugar_maple", 41), "and on Spring 1 of year 2 (over the new year)")
check(not plants.sapRunning("base.sugar_maple", 20), "not in summer")
check(plants.sapRunning("base.paper_birch", 43), "birch sap runs on Spring 3 of year 2")
check(not plants.sapRunning("base.white_pine", 37), "pines aren't tapped")
plants.setTap(5, 5, "base.sugar_maple")
plants.newDay(37, { id = "base.mild" })
plants.newDay(38, { id = "base.snow", snow = true })
local tap = plants.tapAt(5, 5)
check(tap.sap == plantData.taps["base.sugar_maple"].perDay * 1.5, "sap drips in, less on a snowy day (" .. tap.sap .. ")")
for d = 39, 60 do plants.newDay(d, { id = "base.mild" }) end
check(plants.tapAt(5, 5).sap == plantData.pailHolds, "a full pail stops filling")
local sapItem, pails = plants.collect(5, 5)
check(sapItem == "base.maple_sap" and pails == plantData.pailHolds, "collecting empties the pail")

-- 5. Saving keeps what was picked and tapped; the field guide keeps what's found
local saved = plants.saveData()
plants.loadData(nil)
check(next(plants.taps) == nil, "a new farm has no taps")
plants.loadData(saved)
check(plants.tapAt(5, 5) ~= nil, "taps come back from a save")
guide.see("base.lilac")
local g = guide.saveData()
guide.loadData(nil)
check(not guide.has("base.lilac"), "a new farm's guide is empty")
guide.loadData(g)
check(guide.has("base.lilac"), "the guide comes back from a save")
check(#guide.plants() == 4 + 10, "the guide lists the 4 farm trees and 10 kinds of plant (the willow too)")

print("All plant checks passed.")
