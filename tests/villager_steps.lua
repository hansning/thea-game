-- tests/villager_steps.lua: villagers cost next to nothing to keep going
-- (run: luajit tests/villager_steps.lua from the project folder)
package.path = "./?.lua;" .. package.path
love = love or {}
love.math = love.math or { random = math.random, newRandomGenerator = function() return { random = function(_, ...) return math.random(...) end } end }
love.filesystem = love.filesystem or { getInfo = function() end, read = function(p) local f = io.open(p, "rb"); if not f then return end local s = f:read("*a"); f:close(); return s end }
local now, looks = 0, 0
love.timer = { getTime = function() looks = looks + 1; now = now + 0.0001; return now end }      -- (each look at the clock: 0.1 ms)
local villagers = require("src.villagers")
local map = require("src.map")

-- While Thea is away nobody walks: they're where their routine has them, and no way is worked out
villagers.update(1 / 30, 10, true)
looks = 0
for i = 1, 3000 do villagers.update(1 / 30, 10 + i / 1000, true) end
assert(looks == 0, "away: no ways through town are worked out")
for _, v in ipairs(villagers.list) do
  assert(v.spot == villagers.spotAt(v.def, 13) and v.present == (v.spot ~= "home"), v.id .. " keeps to their routine")
end

-- With Thea in town they wander a little, straight to where they're going, never into anything
local moved = {}
for i = 1, 3000 do
  local before = looks
  villagers.update(1 / 30, 13)
  assert(looks - before < 60, "a few milliseconds a frame at most")
  for _, v in ipairs(villagers.list) do
    if v.present and v.def.roam and v.moving then
      moved[v.id] = true
      if v.arrived and (v.stepped or 0) == 0 then
        local c, r = map.tileOf(v.x, v.y)
        assert(map.regionOfRow(r) == "village" and #map.shapeOf(c, r) == 0, v.id .. " walked into something")
      end
    end
  end
end
assert(next(moved), "someone wanders")

-- Going home when it's time still works, a bit of the way worked out each frame
for i = 1, 30 * 240 do villagers.update(1 / 30, 23.5) end
for _, v in ipairs(villagers.list) do assert(not v.present, v.id .. " went home") end
print("villager steps: all good")
