-- tests/far_places.lua: the neighbours' farms, wild places and smaller towns
-- (data/places.lua) and their spots on the area map (data/overworld.lua).
-- Run from the repo folder with:  luajit tests/far_places.lua
love = { graphics = {}, keyboard = { isDown = function() return false end },
  joystick = { getJoysticks = function() return {} end }, timer = { getDelta = function() return 0 end } }
package.path = "./?.lua;" .. package.path
local map = require("src.map")
local chunks = require("src.chunks")
local data = require("data.overworld")
local places = require("data.places")
local T = map.TILE
local bad = 0
local function check(ok, msg)
  if not ok then bad = bad + 1; print("FAIL " .. msg) end
end

-- 1. Walking in from the road, can Thea get about? (Half-tile steps.)
local names = {}
for name, r in pairs(map.regions) do
  if r.place and name ~= "village" and not places.places[r.place].test then names[#names + 1] = name end
end
table.sort(names)
for _, name in ipairs(names) do
  local r = map.regions[name]
  local x, y
  if r.cave then            -- (no road: she comes in through its mouth)
    for _, d in ipairs(map.doors) do if d.region == name then x, y = d.inX, d.inY end end
    check(x, name .. ": no mouth leads in")
  else x, y = map.entryOf(name) end
  local seen, todo, tiles = {}, { { math.floor(x / 12), math.floor(y / 12) } }, {}
  local n, knocks = 0, {}
  while #todo > 0 do
    local p = table.remove(todo)
    local k = p[2] * 100000 + p[1]
    local px, py = p[1] * 12 + 6, p[2] * 12 + 6
    local col, row = map.tileOf(px, py)
    if not seen[k] and col >= 1 and col <= r.cols and row >= r.first and row <= r.last and not map.isSolid(px, py) then
      seen[k] = true
      if not tiles[row * 4096 + col] then tiles[row * 4096 + col] = true; n = n + 1 end
      for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
        local b = map.buildingAt(map.tileOf(px + d[1] * 12, py + d[2] * 12))
        if b then knocks[b] = true end
        todo[#todo + 1] = { p[1] + d[1], p[2] + d[2] }
      end
    end
  end
  -- every open tile she can't reach
  local open, shut = 0, 0
  for row = r.first, r.last do
    for col = 1, r.cols do
      if #map.shapeOf(col, row) == 0 then
        open = open + 1
        if not tiles[row * 4096 + col] then shut = shut + 1 end
      end
    end
  end
  check(shut <= open * 0.02, name .. ": she can't reach " .. shut .. " of " .. open .. " open tiles")
  for _, b in ipairs(map.buildings) do
    if b.region == name then
      check(knocks[b], name .. ": she can't walk up to building " .. b.number)
      check(b.def and b.def.closed, name .. ": building " .. b.number .. " has no words")
    end
  end
end

-- 2. Every place on the area map can be walked to from home, by road
local from = data.places["base.farm"].block
local todo, seen, found = { { from.col + 2, from.row - 1 } }, {}, {}
local letters = {}
for id, p in pairs(data.places) do
  check(not letters[p.letter], id .. " shares its letter " .. p.letter); letters[p.letter] = id
end
while #todo > 0 do
  local p = table.remove(todo)
  local k = p[2] * 4096 + p[1]
  if not seen[k] then
    seen[k] = true
    local ch = chunks.letter(p[1], p[2])
    if letters[ch] and not found[letters[ch]] then
      local b = data.places[letters[ch]].block       -- (this letter may be land, so check the spot)
      if p[1] >= b.col and p[1] < b.col + b.w and p[2] >= b.row and p[2] < b.row + b.h then found[letters[ch]] = true end
    elseif ch == "=" then
      for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do todo[#todo + 1] = { p[1] + d[1], p[2] + d[2] } end
    end
  end
end
for id, p in pairs(data.places) do
  -- (Cedar Hollow, Heron Marsh and the like may sit a step or two off the lane's end)
  local near = found[id]
  local b = p.block
  for row = b.row - 2, b.row + b.h + 1 do for col = b.col - 2, b.col + b.w + 1 do
    if seen[row * 4096 + col] and chunks.letter(col, row) == "=" then near = true end
  end end
  check(near, id .. ": no road from home comes near it")
end
print(bad == 0 and "PASS " .. #names .. " places can be walked into and round, and reached by road" or bad .. " failed")
os.exit(bad == 0 and 0 or 1)
