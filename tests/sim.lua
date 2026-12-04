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
local farming = require("data.farming")
local def = animals["base.raccoon"]

farm.setup()

local function check(ok, msg)
  print((ok and "PASS " or "FAIL ") .. msg)
  if not ok then os.exit(1) end
end

local function act(t, plot, crop)
  return farm.apply({ type = t, plot = plot.id, crop = crop })
end

-- keepWet: water any planted bed that has dried out (like a careful player)
local function run(seconds, keepWet)
  local dt = 1 / 60
  for _ = 1, math.floor(seconds / dt) do
    if keepWet then
      for _, p in ipairs(farm.plots) do if p.crop and p.wet <= 0 then act("water", p) end end
    end
    farm.update(dt)
    raccoon.update(dt)
  end
end

check(#farm.plots == 40, "the field has 40 tiles (8 x 5)")
local plot = farm.plots[1]

-- 1. Soil stages: hard -> loose -> bed, in order only
check(plot.soil == "hard", "field starts hard")
check(not act("rake", plot), "can't rake hard ground")
check(not act("plant", plot, "base.carrot"), "can't plant in hard ground")
check(act("loosen", plot) and plot.soil == "loose", "broadfork loosens it")
check(not act("plant", plot, "base.carrot"), "can't plant before raking")
check(act("rake", plot) and plot.soil == "bed", "rake makes a bed")
check(act("plant", plot, "base.carrot"), "plant a carrot in the bed")
check(not act("plant", plot, "base.carrot"), "cannot plant twice")

-- 2. Crops only grow while wet
run(20)
check(plot.growth == 0, "a dry bed doesn't grow")
check(act("water", plot) and plot.wet == farming.wetTime, "watering makes the bed wet")
local before = plot.growth
farm.update(1)
check(plot.growth > before, "a wet bed grows")
farm.update(farming.wetTime + 1)
check(plot.wet == 0, "the bed dries out after a while")

-- 3. The raccoon eats an unguarded carrot, and the bed stays a bed (no-till)
run(60, true)
check(plot.crop == nil, "raccoon ate the unguarded carrot")
check(plot.soil == "bed", "the bed is still a bed afterwards")

-- 4. Shooing
run(30)
act("plant", plot, "base.carrot")
local t = 0
while raccoon.state ~= "eating" and t < 90 do run(0.1, true); t = t + 0.1 end
check(raccoon.state == "eating", "raccoon reaches the crop")
player.x, player.y = raccoon.x, raccoon.y + 20
check(raccoon.inReach(player), "raccoon is in reach from almost a tile away")
raccoon.startle("shoo", player.x)
run(5, true)
check(plot.crop ~= nil, "carrot survives after shooing")
check(raccoon.state == "away", "raccoon ran off the map")

-- 5. Grow to the end, shooing as needed, then pick
local shoos = 0
while not farm.isReady(plot) do
  run(0.5, true)
  if raccoon.isActive() then raccoon.startle("shoo"); shoos = shoos + 1 end
end
check(farm.stage(plot) == 3, "carrot reaches stage 3")
check(act("harvest", plot), "pick the ready carrot")
check(farm.carrots == 1 and plot.crop == nil, "carrot counter is 1, bed is empty")

-- 6. A broom sweep keeps the raccoon away longer than a shoo
run(25)
act("plant", plot, "base.carrot")
t = 0
while raccoon.state ~= "eating" and t < 120 do run(0.1, true); t = t + 0.1 end
player.x, player.y = raccoon.x, raccoon.y + 20
raccoon.startle("broom", player.x)
run(6)
check(raccoon.state == "away" and raccoon.timer > def.returnDelay, "after a sweep it stays away longer")

-- 7. The facing tile: standing below a field tile and facing up targets it
player.x, player.y = plot.x, plot.y + 24
player.facing = "up"
local fc, fr = player.facingTile()
check(fc == plot.col and fr == plot.row, "facing up from just below points at the tile")
player.facing = "down"
fc, fr = player.facingTile()
check(not (fc == plot.col and fr == plot.row), "facing away does not")

-- 8. The well blocks walking
local well = map.find("w")[1]
check(map.isSolid((well.col - 0.5) * map.TILE, (well.row - 0.5) * map.TILE), "the well is solid")

print("All checks passed (raccoon shooed " .. shoos .. " more times while growing)")
