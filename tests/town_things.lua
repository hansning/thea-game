-- tests/town_things.lua: nobody stands inside a stall, barrel or porch.
-- Run from the repo folder: luajit tests/town_things.lua
package.path = "./?.lua;" .. package.path
local map = require("src.map")
local people = require("data.villagers").people
local market = require("data.farmers_market")
local things = require("data.town_things")
local T, top = map.TILE, map.regions.village.first - 1
local failed = 0
local function check(ok, what)
  if not ok then failed = failed + 1 end
  print((ok and "ok    " or "FAIL  ") .. what)
end
local function clear(col, row) return #map.shapeOf(col, row) == 0 end

-- everyone's spots: an open tile (villagers only walk on those)
local n, bad = 0, {}
for id, def in pairs(people) do
  for name, s in pairs(def.spots) do
    n = n + 1
    local col, row = map.tileOf(s[1] * T, (top + s[2]) * T)
    if not clear(col, row) and not (name == "home" and map.letter(col, row) == "D") then
      bad[#bad + 1] = id .. "." .. name
    end
  end
end
check(#bad == 0, n .. " villagers' spots are clear of solid things " .. table.concat(bad, ", "))
for i, q in ipairs(market.queue) do
  check(clear(market.stall[1] + q[1], top + market.stall[2] + q[2]), "market line, place " .. i .. " is clear")
end

-- every village door can still be walked up to
local blocked = {}
for _, d in ipairs(map.find("D")) do
  if d.row > top and d.row <= map.regions.village.last and map.doorAt(d.col, d.row) then
    local side = map.letter(d.col + 1, d.row)
    local sideDoor = not (side:match("%d") or side == "&")
    if not clear(d.col, d.row + 1) and not (sideDoor and clear(d.col + 1, d.row)) then
      blocked[#blocked + 1] = d.col .. "," .. (d.row - top)
    end
  end
end
check(#blocked == 0, "every door has a clear tile in front " .. table.concat(blocked, " "))

-- the loose things: solid, on dry land, and not inside a building
for i, t in ipairs(map.townThings) do
  local col, row = map.tileOf(t.x, t.y)
  local ch = map.letter(col, row)
  local w, d = t.x2 - t.x, t.y2 - t.y
  local inWall = false
  for _, c in ipairs({ { -w, -d }, { w, -d }, { -w, d }, { w, d } }) do
    local l = map.letter(map.tileOf(t.x + c[1] * 0.98, t.y + c[2] * 0.98))
    if l:match("[%d&D~*]") then inWall = l end
  end
  if inWall or not map.isSolid(t.x, t.y) then
    check(false, t.name .. " number " .. i .. " stands on '" .. tostring(inWall) .. "'")
  end
end
check(#map.townThings == #things.list, #things.list .. " things stand around town")

-- facing any side of a market stall is facing the stall
for _, m in ipairs(map.find("!")) do
  local c, r = map.thingAt((m.col - 2) * T + 5, (m.row - 1) * T + 5)
  check(c == m.col and r == m.row, "the stall at " .. m.col .. "," .. (m.row - top) .. " is solid all the way across")
end
-- every stall has a picture, and every seller stands right behind their own
local poses = require("data.painted").sheets["base.market_stalls"].poses
for _, m in ipairs(map.find("!")) do
  if m.row > top and m.row <= map.regions.village.last then
    local name = market.tables[m.col .. "," .. (m.row - top)]
    check(name and poses[name] and poses[name .. "_closed"] and poses[name .. "_snow"], "a picture for the stall at " .. m.col .. "," .. (m.row - top))
  end
end
for id, def in pairs(people) do
  local s = def.spots.stall
  if s then
    local c, r = map.thingAt((s[1] + market.stepIn[1]) * T, (top + s[2] + market.stepIn[2]) * T)
    check(c and market.tables[c .. "," .. (r - top)], id .. " steps in behind a counter")
  end
end

-- the Harbour Street row: wall to wall, but each its own building
for _, m in ipairs(require("data.village").more) do
  if m.size then
    local b = map.buildingAt(m.at[1] + m.size[1] - 1, top + m.at[2] + m.size[2] - 1)
    check(b and b.def == m and b.col1 == m.at[1], m.name .. " is its own building")
  end
end
os.exit(failed == 0 and 0 or 1)
