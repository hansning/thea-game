-- tests/sim.lua: a quick check of the game rules without opening a window.
-- Run from the repo folder with:  luajit tests/sim.lua
-- It fakes the few LÖVE functions the rules use, then plays scenarios.

love = { graphics = {}, timer = { getDelta = function() return 0 end } }
package.path = "./?.lua;" .. package.path

local map = require("src.map")
local farm = require("src.farm")
local raccoon = require("src.raccoon")
local player = require("src.player")
local animals = require("data.animals")

local px, py = map.findPlot()
farm.addPlot(px, py)
local plot = farm.plots[1]

local function run(seconds)
  local dt = 1 / 60
  for _ = 1, math.floor(seconds / dt) do
    farm.update(dt)
    raccoon.update(dt)
  end
end

local function check(ok, msg)
  print((ok and "PASS " or "FAIL ") .. msg)
  if not ok then os.exit(1) end
end

-- 1. Planting works, and the raccoon eats an unguarded carrot
check(farm.apply({ type = "plant", plot = 1, crop = "base.carrot" }), "plant a carrot")
check(not farm.apply({ type = "plant", plot = 1, crop = "base.carrot" }), "cannot plant twice")
run(40)
check(plot.crop == nil, "raccoon ate the unguarded carrot")
check(raccoon.state == "leaving" or raccoon.state == "away", "raccoon leaves after eating")

-- 2. Shooing: plant again, wait for the raccoon, stand next to it and startle it
run(30)
farm.apply({ type = "plant", plot = 1, crop = "base.carrot" })
local def = animals["base.raccoon"]
local t = 0
while raccoon.state ~= "eating" and t < 60 do run(0.1); t = t + 0.1 end
check(raccoon.state == "eating", "raccoon reaches the crop")
player.x, player.y = raccoon.x, raccoon.y + 10
check(raccoon.canBeShooed(player), "Thea is close enough to shoo it")
raccoon.startle("shoo", player.x)
run(3)
check(plot.crop ~= nil, "carrot survives after shooing")
check(raccoon.state == "away", "raccoon ran off the map")

-- 3. Harvest: keep shooing until the carrot is ready
local shoos = 0
while not farm.isReady(plot) do
  run(0.5)
  if raccoon.state == "eating" or raccoon.state == "sneaking" then raccoon.startle("shoo"); shoos = shoos + 1 end
end
check(farm.stage(plot) == 3, "carrot reaches stage 3")
check(farm.apply({ type = "harvest", plot = 1 }), "harvest the ready carrot")
check(farm.carrots == 1 and plot.crop == nil, "carrot counter is 1, plot is empty")
-- 4. A broom sweep keeps the raccoon away longer than a shoo
farm.apply({ type = "plant", plot = 1, crop = "base.carrot" })
t = 0
while raccoon.state ~= "eating" and t < 90 do run(0.1); t = t + 0.1 end
player.x, player.y = raccoon.x, raccoon.y + 20
check(raccoon.inReach(player), "raccoon is in reach from almost a tile away")
raccoon.startle("broom", player.x)
run(4)
check(raccoon.state == "away" and raccoon.timer > def.returnDelay, "after a sweep it stays away longer")

-- 5. The facing tile: standing below the plot and facing up targets the plot
local pc, pr = math.floor(plot.x / map.TILE) + 1, math.floor(plot.y / map.TILE) + 1
player.x, player.y = plot.x, plot.y + 24
player.facing = "up"
local fc, fr = player.facingTile()
check(fc == pc and fr == pr, "facing up from just below the plot points at the plot")
player.facing = "down"
fc, fr = player.facingTile()
check(not (fc == pc and fr == pr), "facing away does not point at the plot")

print("All checks passed (raccoon shooed " .. shoos .. " more times while growing)")
