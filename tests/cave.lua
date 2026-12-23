-- tests/cave.lua: every cave (data/places.lua "cave = true") has a mouth that
-- leads in and back out, and its lights are inside it.
-- Run from the repo folder with:  luajit tests/cave.lua
love = { graphics = {}, keyboard = { isDown = function() return false end },
  joystick = { getJoysticks = function() return {} end }, timer = { getDelta = function() return 0 end } }
package.path = "./?.lua;" .. package.path
local map = require("src.map")
local places = require("data.places").places
local bad, caves = 0, 0
local function check(ok, msg) if not ok then bad = bad + 1; print("FAIL " .. msg) end end
for id, p in pairs(places) do
  if p.cave then
    caves = caves + 1
    local r, door = map.regions[p.region], nil
    for _, d in ipairs(map.doors) do if d.region == p.region then door = d end end
    check(door and door.cave, id .. " has a mouth")
    if door then
      check(select(2, map.doorAt(door.col, door.row)) == true, id .. ": the mouth leads in")
      check(select(2, map.doorAt(door.exit.col, door.exit.row)) == false, id .. ": the E leads out")
      check(not map.isSolid(door.inX, door.inY) and not map.doorAt(map.tileOf(door.inX, door.inY)), id .. ": she lands clear of the way out")
      check(not map.isSolid(door.outX, door.outY) and not map.doorAt(map.tileOf(door.outX, door.outY)), id .. ": she lands clear of the mouth")
      check(map.regionOfRow(door.row) ~= p.region, id .. ": the mouth is outside")
    end
    for _, l in ipairs(p.lights or {}) do
      check(l[1] >= 1 and l[1] <= r.cols and l[2] >= 1 and l[2] <= r.last - r.first + 1, id .. ": a light is out of the cave")
    end
  end
end
check(caves > 0, "there is a cave")
print(bad == 0 and "PASS " .. caves .. " cave can be walked into and out of" or bad .. " failed")
os.exit(bad == 0 and 0 or 1)
