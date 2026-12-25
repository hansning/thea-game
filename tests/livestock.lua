-- tests/livestock.lua: the neighbours' animals (data/livestock.lua) all find a
-- spot, keep to their field and off trees, fences and water, and can be greeted.
-- Run from the repo folder with:  luajit tests/livestock.lua
love = { graphics = {}, keyboard = { isDown = function() return false end },
  joystick = { getJoysticks = function() return {} end }, timer = { getDelta = function() return 0 end } }
package.path = "./?.lua;" .. package.path
local map = require("src.map")
local places = require("data.places").places
local data = require("data.livestock")
local poses = require("data.painted").sheets["base.livestock"].poses
local livestock = require("src.livestock")
local T = map.TILE
local bad = 0
local function check(ok, msg) if not ok then bad = bad + 1; print("FAIL " .. msg) end end

for id, k in pairs(data.kinds) do check(poses[k.pose] and #k.hello > 0, id .. " has a painting and something to say") end
local want = {}
for _, h in ipairs(data.herds) do
  check(places[h.place] and data.kinds[h.kind], "a herd's place and kind exist")
  want[h.place] = (want[h.place] or 0) + h.count
end
for place, count in pairs(want) do
  local name = places[place].region
  local player = { facingVector = function() return 0, 0 end }
  player.x, player.y = map.entryOf(name)
  livestock.update(0.1, name, player)
  check(#livestock.list == count, place .. ": every animal found a spot (" .. #livestock.list .. " of " .. count .. ")")
  local moved = 0
  for _, a in ipairs(livestock.list) do a.x0, a.y0 = a.x, a.y end
  for n = 1, 600 do
    -- (visit each of them in turn: far ones stand still)
    local a = livestock.list[n % #livestock.list + 1]
    player.x, player.y = a.x + 60, a.y + 60
    livestock.update(0.25, name, player)
    for _, b in ipairs(livestock.list) do
      local c, r = map.tileOf(b.x, b.y)
      if map.isSolid(b.x, b.y) or map.letter(c, r) == "~" then check(false, place .. ": a " .. b.kind.name .. " walked into something"); b.x, b.y = b.x0, b.y0 end
      if b.x < b.box[1] or b.x > b.box[3] or b.y < b.box[2] or b.y > b.box[4] then check(false, place .. ": a " .. b.kind.name .. " left its field") end
    end
  end
  for _, a in ipairs(livestock.list) do if math.abs(a.x - a.x0) + math.abs(a.y - a.y0) > T / 2 then moved = moved + 1 end end
  check(moved > count / 2, place .. ": they amble about (" .. moved .. " of " .. count .. ")")
  local a = livestock.list[1]
  player.x, player.y = a.x, a.y + 20
  check(livestock.inReach(player) ~= nil and type(livestock.hello(a)) == "string", place .. ": she can say hello")
end
livestock.update(0.1, nil, { x = 0, y = 0 })
check(#livestock.list == 0, "nobody is left on the area map")
print(bad == 0 and "All checks passed" or bad .. " checks failed")
os.exit(bad == 0 and 0 or 1)
