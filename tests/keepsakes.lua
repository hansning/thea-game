-- tests/keepsakes.lua: the farm's old things (src/keepsakes.lua) and the pictures for
-- each part of the year. Run from the repo folder with: luajit tests/keepsakes.lua
package.path = "./?.lua;" .. package.path
love = { graphics = {}, math = { random = math.random } }
local farm, map, day = require("src.farm"), require("src.map"), require("src.day")
local keepsakes, list, painted = require("src.keepsakes"), require("data.keepsakes"), require("data.painted")
local function check(ok, msg) print((ok and "PASS " or "FAIL ") .. msg) if not ok then os.exit(1) end end

farm.setup()
local top = map.regions.farm.first - 1
for _, k in ipairs(list) do
  check(keepsakes.stands(farm, k), k.pose .. " stands on a new farm")
  check(painted.sheets["base.farm_more"].poses[k.pose], k.pose .. " has a picture")
  local solid = false
  for i, t in ipairs(k.tiles) do
    check(farm.standingOn(farm.plotAt(t[1], top + t[2])), "nobody digs under it")
    local b = k.solid and k.solid[i]
    if b then solid = solid or map.isSolid((t[1] - 1) * map.TILE + (b[1] + b[3]) / 2, (top + t[2] - 1) * map.TILE + (b[2] + b[4]) / 2) end
  end
  check(solid == (k.solid ~= nil), k.solid and "she can't walk through it" or "she can step over it")
end
-- an older farm with beds there keeps its beds
local t = list[1].tiles[1]
farm.plotAt(t[1], top + t[2]).soil = "tilled"
check(not keepsakes.stands(farm, list[1]), "a thing makes way for a bed")

-- the year's looks
local function look(n) day.number = n return day.look() end
check(look(1) == "early" and look(15) == "early", "Mudpril is early spring")
check(look(16) == "spring" and look(31) == "summer" and look(61) == "autumn" and look(91) == "winter", "then the seasons")
local function size(file)
  local f = assert(io.open("assets/sprites/painted/" .. file, "rb"), file .. " is there")
  local s = f:read(24) f:close()
  return s:sub(17, 24)
end
for id, files in pairs(painted.looks) do
  for _, file in pairs(files) do check(size(file) == size(painted.sheets[id].file), file .. " is laid out like its sheet") end
end
