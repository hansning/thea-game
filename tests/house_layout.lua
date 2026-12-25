-- tests/house_layout.lua: the farmhouse's furniture makes sense (Hans,
-- 2026-12-22: "fridge should be against the wall"). Thea can walk to every
-- piece and face it, and the things that belong against a wall are.
-- Run: luajit tests/house_layout.lua
love = {
  graphics = {},
  keyboard = { isDown = function() return false end },
  joystick = { getJoysticks = function() return {} end },
  timer = { getDelta = function() return 0 end },
}
package.path = "./?.lua;" .. package.path
local map = require("src.map")
local player = require("src.player")
local floors = require("data.farmhouse").floors
local T = map.TILE

local function fits(x, y)
  local w, h = player.footW / 2 - 0.5, player.footH / 2 - 0.5
  return not (map.isSolid(x - w, y - h) or map.isSolid(x + w, y - h) or map.isSolid(x - w, y + h) or map.isSolid(x + w, y + h)
    or map.isSolid(x, y - h) or map.isSolid(x, y + h))
end

-- Walk everywhere she can from a starting point; returns every tile she can
-- face, and every tile her feet can reach ("col,row" -> true)
local function explore(x0, y0)
  local first = map.regionAt(map.tileOf(x0, y0))
  local seen, todo, faced, stood = {}, { { x0, y0 } }, {}, {}
  assert(fits(x0, y0), "she can stand where she comes in")
  while #todo > 0 do
    local x, y = unpack(table.remove(todo))
    local key = x .. "," .. y
    local col, row = map.tileOf(x, y)
    if not seen[key] and fits(x, y) and map.regionAt(col, row) == first then
      seen[key], stood[col .. "," .. row] = true, true
      player.x, player.y = x, y
      for _, way in ipairs({ "up", "down", "left", "right" }) do
        player.facing, player.aim = way, nil
        local c, r = player.facingTile()
        faced[c .. "," .. r] = true
      end
      for _, d in ipairs({ { 3, 0 }, { -3, 0 }, { 0, 3 }, { 0, -3 } }) do todo[#todo + 1] = { x + d[1], y + d[2] } end
    end
  end
  return faced, stood
end

local house = require("src.house")
local starts = { ground = { map.entryX, map.entryY }, upstairs = { map.bedsideX, map.bedsideY } }
local AGAINST = { i = true, u = true, K = true, ["@"] = true, q = true, z = true, ["}"] = true, ["|"] = true, ['"'] = true }
for name, floor in pairs(floors) do
  local top = map.regions[floor.region].first - 1
  local faced, stood = explore(unpack(starts[name]))
  -- (a box may stand behind another: sort the ones in reach, and look again)
  local inReach = {}
  for _ = 1, #(floor.things.A or {}) do
    for _, p in ipairs(floor.things.A) do
      if faced[p[1] .. "," .. top + p[2]] then
        inReach[p] = true
        house.sort(p[1], top + p[2])
      end
    end
    faced = explore(unpack(starts[name]))
  end
  for ch, places in pairs(floor.things) do
    local reached = false
    for _, p in ipairs(places) do
      local ok = faced[p[1] .. "," .. top + p[2]]
      reached = reached or ok
      -- a box is sorted one by one, so each must be in reach
      if ch == "A" then ok = inReach[p]; reached = reached or ok; assert(ok, name .. ": can't reach the box at " .. p[1] .. "," .. p[2]) end
      if AGAINST[ch] then
        assert(select(2, map.backTo(p[1], top + p[2])), name .. ": " .. ch .. " should stand against a wall")
      end
    end
    assert(reached, name .. ": Thea can't get to " .. ch)
  end
  if name == "ground" then
    assert(stood[floor.flight[1] .. "," .. top + floor.flight[2]], "she can walk up the stairs")
  else
    assert(stood[floor.down[1] .. "," .. top + floor.down[2]], "she can step into the stairwell")
  end
end

-- Every fireplace in town is on a wall
for name, r in pairs(map.regions) do
  if r.indoors then
    for row = r.first, r.last do for col = 1, r.cols do
      if map.letter(col, row) == "@" then assert(map.backTo(col, row), name .. ": a fireplace needs a wall behind it") end
    end end
  end
end
-- The lighthouse: past the bookshelf to the spiral stairs
for _, d in ipairs(map.doors) do
  if d.region == "in_lighthouse" and not d.stairs then
    local faced = explore(d.inX, d.inY)
    local r, found = map.regions.in_lighthouse, false
    for row = r.first, r.last do for col = 1, r.cols do
      if map.letter(col, row) == "?" and faced[col .. "," .. row] then found = true end
    end end
    assert(found, "the lighthouse stairs are in reach")
  end
end
print("PASS farmhouse layout: every piece in reach, the right ones against a wall")
