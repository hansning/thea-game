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

-- 3. Seasons: on(year, season, part) = the first day of that tenth of the season (data/calendar.lua)
local calendar = require("data.calendar")
local function on(year, season, part)
  return ((year - 1) * 4 + season - 1) * calendar.daysPerSeason + calendar.partStart(part)
end
local SPRING, SUMMER, WINTER = 1, 2, 4
local service
for _, p in ipairs(map.plants) do if p.id == "base.serviceberry" then service = p; break end end
check(not plants.inSeason(service, 1), "no serviceberries on the first of spring")
check(plants.inSeason(service, on(1, SUMMER, 1)) ~= nil, "serviceberries on the first of summer")
check(plants.inSeason(service, on(2, SUMMER, 1)) ~= nil, "and again next year ")
check(plants.canPick(service, on(1, SUMMER, 1)), "can pick them")
local item, n = plants.pick(service, on(1, SUMMER, 1))
check(item == "base.serviceberries" and n > 0, "picking gives serviceberries")
check(not plants.canPick(service, on(1, SUMMER, 1)), "not again the same day")
check(plants.canPick(service, on(1, SUMMER, 1) + 2), "again two days later")

-- 4. Sap: maples from late winter into early spring; birches just after
check(plants.sapRunning("base.sugar_maple", on(1, WINTER, 7)), "maple sap runs late in winter")
check(plants.sapRunning("base.sugar_maple", on(2, SPRING, 1)), "and on the first of spring, year 2 (over the new year)")
check(not plants.sapRunning("base.sugar_maple", on(1, SUMMER, 10)), "not in summer")
check(plants.sapRunning("base.paper_birch", on(2, SPRING, 3)), "birch sap runs in early spring")
check(not plants.sapRunning("base.white_pine", on(1, WINTER, 7)), "pines aren't tapped")
plants.setTap(5, 5, "base.sugar_maple")
plants.newDay(on(1, WINTER, 7), { id = "base.mild" })
plants.newDay(on(1, WINTER, 8), { id = "base.snow", snow = true })
local tap = plants.tapAt(5, 5)
check(tap.sap == plantData.taps["base.sugar_maple"].perDay * 1.5, "sap drips in, less on a snowy day (" .. tap.sap .. ")")
for d = on(1, WINTER, 9), on(2, SPRING, 3) do plants.newDay(d, { id = "base.mild" }) end
check(plants.tapAt(5, 5).sap == plantData.pailHolds, "a full pail stops filling")
local sapItem, pails = plants.collect(5, 5)
check(sapItem == "base.maple_sap" and pails == plantData.pailHolds, "collecting empties the pail")

-- 5. Saving keeps what was picked and tapped; the field guide keeps what's found
local saved = plants.saveData()
plants.loadData(nil)
check(next(plants.taps) == nil, "a new farm has no taps")
plants.loadData(saved)
check(plants.tapAt(5, 5) ~= nil, "taps come back from a save")
-- when a neighbour's farm grows, the North Woods move down the grid: what was
-- picked there moves too, and the farm's own stays put
local woods = map.regions.north_woods.first
for version, first in pairs({[20]=446, [21]=494, [22]=494, [23]=494, [24]=494}) do
  -- Early review builds through v24 also lacked region starts.
  local old = {picked={["20,"..(first+4)]=61, ["5,5"]=3},
               taps={["30,"..(first+6)]={tree="base.sugar_maple",sap=2}}}
  plants.loadData(old, version)
  for pass=1,2 do
    check(plants.picked["20,"..(woods+4)]==61 and plants.picked["5,5"]==3, "hazelnut and home history v"..version)
    check(plants.tapAt(30,woods+6).sap==2, "sap follows woods v"..version)
    plants.loadData(plants.saveData(), version)
  end
end
plants.loadData({ picked = { ["20,504"] = 7, ["5,5"] = 3 }, taps = { ["30,500"] = { tree = "base.sugar_maple", sap = 2 } } })
check(plants.picked["20," .. (woods + 10)] == 7 and plants.picked["5,5"] == 3, "an older save's picked shrubs are in the right place")
check(plants.tapAt(30, woods + 6) ~= nil, "and so are its taps")
local again = plants.saveData()
again.starts = { farm = 1, north_woods = woods - 50 }
again.picked = { ["20," .. (woods - 40)] = 9 }
plants.loadData(again)
check(plants.picked["20," .. (woods + 10)] == 9, "a save that says where the woods were follows them")
guide.see("base.lilac")
local g = guide.saveData()
guide.loadData(nil)
check(not guide.has("base.lilac"), "a new farm's guide is empty")
guide.loadData(g)
check(guide.has("base.lilac"), "the guide comes back from a save")
check(#guide.plants() == 4 + 10, "the guide lists the 4 farm trees and 10 kinds of plant (the willow too)")

print("All plant checks passed.")
