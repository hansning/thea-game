-- tests/big_farm.lua: the farm is big, so a save only lists ground where
-- something was done (farm.saveData). Does the whole farm still come back?
-- Run from the repo folder with:  luajit tests/big_farm.lua
love = { graphics = {}, keyboard = { isDown = function() return false end },
         joystick = { getJoysticks = function() return {} end }, timer = { getDelta = function() return 0 end } }
package.path = "./?.lua;" .. package.path
require("data.testing").on = false
local farm = require("src.farm")
farm.setup()

local function look()                 -- every plot, as text
  local all = {}
  for i, p in ipairs(farm.plots) do
    all[i] = table.concat({ p.col, p.row, p.soil, p.wild, p.height, tostring(p.field), tostring(p.mowed), p.wet, tostring(p.crop), p.growth }, " ")
  end
  return all
end
local function same(a, b, when)
  for i = 1, #a do assert(a[i] == b[i], when .. ": " .. a[i] .. " came back as " .. b[i]) end
end
local fresh = look()
local grass, tall, bed
for _, p in ipairs(farm.plots) do
  if p.soil == "grass" and p.height == 0 then grass = p end
  if p.soil == "fallow" and p.height == 0 then tall = p end
  if p.field then bed = p end
end

for day = 1, 14 do
  farm.growWild(day > 11)             -- (the last few mornings are frozen)
  if day == 3 then farm.apply({ type = "mow", plot = tall.id }) end
  if day == 5 then
    bed.soil, bed.crop, bed.growth, bed.wet = "bed", "base.carrot", 3, 5
    farm.apply({ type = "rain" })
  end
  local before, data = look(), farm.saveData()
  assert(#data.plots < 200, "a short save: " .. #data.plots .. " plots")
  farm.loadData(data, false, 21)      -- over the farm as it is...
  same(before, look(), "day " .. day)
  farm.setup(); farm.loadData(data, false, 21)   -- ...and onto a new one
  same(before, look(), "day " .. day .. ", new farm")
  for _, p in ipairs(farm.plots) do   -- (the plots are new tables now)
    if p.col == tall.col and p.row == tall.row then tall = p end
    if p.col == bed.col and p.row == bed.row then bed = p end
  end
end
farm.loadData({ plots = {} }, false, 21)
same(fresh, look(), "an empty save is an untouched farm")
print("All big farm checks passed.")
