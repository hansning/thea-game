-- tests/climb.lua: every stepped crag can be climbed and left again (src/climb.lua),
-- and Thea always lands somewhere she can stand.
-- Run from the repo folder with:  luajit tests/climb.lua
love = { graphics = {}, keyboard = { isDown = function() return false end },
  joystick = { getJoysticks = function() return {} end }, timer = { getDelta = function() return 0 end } }
package.path = "./?.lua;" .. package.path
local map = require("src.map")
local input = require("src.input")
input.wasPressed = function() return false end
local player = require("src.player")
local cave = require("src.cave")
local climb = require("src.climb")
local T = map.TILE
local bad, climbed = 0, 0
local function check(ok, msg) if not ok then bad = bad + 1; print("FAIL " .. msg) end end
local function run(dx, dy) for _ = 1, 60 do climb.update(1 / 30, dx, dy) end end

for name, r in pairs(map.regions) do
  if r.place and not r.indoors then
    for row = r.first, r.last do
      for col = 1, r.cols do
        local shape = cave.crag(r, col, row)
        if shape == 2 or shape == 3 then
          -- somewhere near it to stand, facing it
          local found
          for _, s in ipairs({ { 0, 2, "up" }, { 2, 0, "left" }, { -2, 0, "right" }, { 0, -2, "down" } }) do
            local x, y = (col - 0.5 + s[1]) * T, (row - 0.5 + s[2]) * T
            player.x, player.y, player.facing, player.aim = x, y, s[3], nil
            if player.canStand(x, y) then found = { x, y }; break end
          end
          if found then
            local where = name .. " " .. col .. "," .. (row - r.first + 1)
            local t = climb.target()
            check(t and t.kind == "climb", where .. " offers a climb")
            climb.up(col, row); run(0, 0)
            check(player.isBusy() and player.perch and not player.perch.hops and player.perch.lift > 20, where .. ": she's on top")
            climb.down(); run(0, 0)
            check(not player.perch and player.x == found[1] and player.y == found[2], where .. ": A brings her back")
            -- off every side: onto another crag, or onto ground she can stand on
            for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, -1 } }) do
              climb.up(col, row); run(0, 0); climb.update(0.01, d[1], d[2]); run(0, 0)
              check(player.perch and not player.perch.hops or player.canStand(player.x, player.y), where .. ": she lands well")
              climb.leave()
              player.x, player.y = found[1], found[2]
            end
            climbed = climbed + 1
          end
        end
      end
    end
  end
end
check(climbed >= 8, "there are crags to climb")
print(bad == 0 and "PASS " .. climbed .. " crags can be climbed" or bad .. " failed")
os.exit(bad == 0 and 0 or 1)
