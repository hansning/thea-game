-- tests/walking.lua: Thea's walking rules, without the game.
-- Hans, 2026-12-16: "getting stuck everywhere" in the woods. Natural hills
-- never block her, piled earth steps do, and she slips round a tree trunk
-- instead of stopping dead.
-- Run from the repo folder with:  luajit tests/walking.lua

love = {
  graphics = {},
  keyboard = { isDown = function() return false end },
  joystick = { getJoysticks = function() return {} end },
  timer = { getDelta = function() return 0 end },
}
package.path = "./?.lua;" .. package.path

local map = require("src.map")
local farm = require("src.farm")

local function check(ok, msg)
  print((ok and "PASS " or "FAIL ") .. msg)
  if not ok then os.exit(1) end
end

local player = require("src.player")
local r = map.regions.north_woods
-- the steepest natural slope in the North Woods: she walks straight up it
local best, bc, br, bdc = 0
for row = r.first + 2, r.last - 2 do
  for col = 3, r.cols - 3 do
    local h, h2 = map.heightAt(col, row), map.heightAt(col + 1, row)
    if h >= 0 and h2 >= 0 and h2 - h > best and not map.isSolid((col - 0.5) * map.TILE, (row - 0.5) * map.TILE)
       and not map.isSolid((col + 0.5) * map.TILE, (row - 0.5) * map.TILE)
       and #map.shapeOf(col, row - 1) == 0 and #map.shapeOf(col + 1, row - 1) == 0
       and #map.shapeOf(col, row + 1) == 0 and #map.shapeOf(col + 1, row + 1) == 0 then
      best, bc, br = h2 - h, col, row
    end
  end
end
check(best > 1, "the North Woods has a slope steeper than one level a tile (" .. best .. ")")
player.x, player.y = (bc - 0.5) * map.TILE, (br - 0.5) * map.TILE
for _ = 1, 30 do player.update(1 / 60, 1, 0) end
check(player.x > bc * map.TILE, "she walks up a steep natural slope (no invisible wall)")
-- piled earth: two levels up from level ground is too high a step
farm.setup()
local plot = farm.plotAt(20, 5)
farm.apply({ type = "pile", plot = plot.id }); farm.apply({ type = "pile", plot = plot.id })
check(plot.height == 2, "earth piled two high")
player.x, player.y = 18.5 * map.TILE, 4.5 * map.TILE
for _ = 1, 40 do player.update(1 / 60, 1, 0) end
check(player.x < 19 * map.TILE, "she can't step straight up onto a mound two levels high")
-- a tree trunk straight ahead, a little off her line: she slips past it
farm.setup()
local tree = map.trees[1]
local tx, ty = (tree.col - 0.5) * map.TILE, (tree.row - 0.5) * map.TILE
player.x, player.y = tx - 2 * map.TILE, ty + 5
local clear = true
for c = tree.col - 2, tree.col + 2 do
  if c ~= tree.col and (#map.shapeOf(c, tree.row) > 0 or #map.shapeOf(c, tree.row + 1) > 0) then clear = false end
end
if clear then
  for _ = 1, 90 do player.update(1 / 60, 1, 0) end
  check(player.x > tx + 12, "she slips round a tree trunk instead of stopping dead")
end

print("All walking checks passed.")
