-- tests/flowers.lua: the cut-flower bed (2026-12-22): planting, picking,
-- selling at the stand, and the raccoon leaving flowers alone.
-- Run from the repo folder with:  luajit tests/flowers.lua
love = { graphics = {}, timer = { getTime = function() return 0 end } }
package.path = "./?.lua;" .. package.path
local crops = require("data.crops")
local painted = require("data.painted")
local prices = require("data.market")
local farm = require("src.farm")
local market = require("src.market")
local bag = require("src.bag")

local function check(ok, msg)
  print((ok and "PASS " or "FAIL ") .. msg)
  if not ok then os.exit(1) end
end

require("data.testing").on = false      -- the real numbers
farm.setup()
market.reset()

-- every flower has a picture for each stage, and a price
local flowers = {}
for id, c in pairs(crops) do
  if c.flower then
    flowers[#flowers + 1] = id
    for stage = 1, c.stages do
      local f = c.flower[stage]
      check(f and painted.sheets[f[1]] and painted.sheets[f[1]].poses[f[2]], id .. " has a picture for stage " .. stage)
    end
    check(prices.crops[id].unit == "bunch" and prices.crops[id].sell >= 5, id .. " sells by the bunch")
  end
end
check(#flowers == 3, "three cut flowers")
table.sort(flowers)

-- the bed by the farm stand is farmland, ready to be worked
local bed = require("data.testing").flowerBed
for row = bed.r1, bed.r2 do
  for col = bed.c1, bed.c2 do
    local p = farm.plotAt(col, row)
    assert(p and p.field, "flower bed tile " .. col .. "," .. row)
  end
end
print("PASS the flower bed is farmland")

local plot = farm.plotAt(bed.c1, bed.r1)
local function act(t, crop) return farm.apply({ type = t, plot = plot.id, crop = crop }) end
for _, id in ipairs(flowers) do
  plot.soil = "bed"
  local before = #farm.cropPlots()
  check(act("plant", id), id .. " can be planted")
  check(#farm.cropPlots() == before, "the raccoon doesn't come for " .. id)
  local picked = 0
  for n = 1, crops[id].picks do
    check(not act("harvest"), "not in bloom yet")
    plot.growth = crops[id].growTime
    check(act("harvest") and farm.lastPickedCrop == id, "picking " .. n)
    picked = picked + farm.lastPicked
  end
  check(plot.crop == nil and picked == 3 * crops[id].picks, "a plant gives " .. picked .. " bunches, then it's done")
  market.stand, market.money = {}, 0
  market.putOut(id, picked)
  market.overnight()
  check(market.money == picked * prices.crops[id].sell, "they sell overnight for $" .. market.money)
end
print("All flower checks passed.")
