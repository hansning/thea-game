-- tests/farm_tools.lua: farm tools stay on Thea's farm (Hans, 2026-12-23): her own
-- land and buildings count as the farm, everywhere else doesn't.
-- Run from the repo folder with:  luajit tests/farm_tools.lua
love = { graphics = {}, keyboard = { isDown = function() return false end },
  joystick = { getJoysticks = function() return {} end }, timer = { getDelta = function() return 0 end } }
package.path = "./?.lua;" .. package.path
local map = require("src.map")
local bad = 0
local home = { farm = true, house = true, house_up = true, barn = true, greenhouse = true }
for name, r in pairs(map.regions) do
  local want = home[name] or r.outside == "farm" or false
  for _, row in ipairs({ r.first, r.last }) do
    if (map.onFarm(row) or false) ~= want then bad = bad + 1; print("FAIL " .. name .. " should " .. (want and "" or "not ") .. "be the farm") end
  end
end
print(bad == 0 and "PASS farm tools stay on the farm" or bad .. " failed")
