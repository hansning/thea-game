-- tests/shy_animals.lua: the shy animals (data/shy_animals.lua) stand on open ground,
-- can run between their spots, can be reached and watched, and finish their tasks.
-- Run from the repo folder with:  luajit tests/shy_animals.lua
love = { graphics = {}, keyboard = { isDown = function() return false end },
  joystick = { getJoysticks = function() return {} end }, timer = { getDelta = function() return 0 end } }
package.path = "./?.lua;" .. package.path
local map = require("src.map")
local places = require("data.places").places
local shy = require("src.shy_animals")
local quests = require("src.quests")
local T = map.TILE
local bad = 0
local function check(ok, msg) if not ok then bad = bad + 1; print("FAIL " .. msg) end end
local function open(x, y) local c, r = map.tileOf(x, y); return not map.isSolid(x, y) and map.letter(c, r) ~= "~" and map.letter(c, r) ~= "Z" end

local player = { x = 0, y = 0, facingVector = function() return 0, 0 end }
quests.reset()
for _, def in ipairs(require("data.shy_animals")) do
  local place = places[def.place]
  local region = map.regions[place.region]
  -- where Thea can walk to from the way in
  local x0, y0 = map.entryOf(place.region)
  if place.cave then for _, d in ipairs(map.doors) do if d.region == place.region then x0, y0 = d.inX, d.inY end end end
  local reached, queue = {}, { { map.tileOf(x0, y0) } }
  reached[queue[1][1] .. "," .. queue[1][2]] = true
  local i = 1
  while queue[i] do
    for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
      local c, r = queue[i][1] + d[1], queue[i][2] + d[2]
      if not reached[c .. "," .. r] and c >= 1 and c <= region.cols and r >= region.first and r <= region.last and open((c - 0.5) * T, (r - 0.5) * T) then
        reached[c .. "," .. r] = true; queue[#queue + 1] = { c, r }
      end
    end
    i = i + 1
  end
  local px, py
  for n = 1, #def.spots + (def.each and 0 or 1) do
    local s = def.spots[(n - 1) % #def.spots + 1]
    local x, y = (s[1] - 0.5) * T, (region.first + s[2] - 1.5) * T
    check(open(x, y), def.name .. " spot " .. n .. " is on open ground")
    check(reached[s[1] .. "," .. region.first + s[2] - 1], def.name .. " spot " .. n .. " can be reached")
    if px and not def.each then
      for k = 0, 60 do
        if not open(px + (x - px) * k / 60, py + (y - py) * k / 60) then check(false, def.name .. ": something stands between spots " .. n - 1 .. " and " .. n); break end
      end
    end
    px, py = x, y
  end
  -- walk in, watch every one, and run at one
  shy.update(0.1, place.region, player, 20)
  local st
  for id, q in pairs(quests.byId) do if q.at == def.place then st = quests.status[id] end end
  check(st and st.state == "active", def.name .. ": the task begins on arriving")
  for _, a in ipairs(shy.list) do
    player.x, player.y = a.x + 60, a.y
    check(shy.inReach(player) == a, def.name .. " can be watched from a little way off")
    check(type(shy.watch(a)) == "string", def.name .. " has something to say")
    quests.event("watch", a.key, 1, a.place)
    check(not a.go, def.name .. " doesn't mind quiet company")
    player.running = true; shy.update(0.1, place.region, player, 20); player.running = false
    check(a.go and shy.inReach(player) ~= a, def.name .. " bolts from a run")
    for _ = 1, 400 do shy.update(0.1, place.region, player, 20) end
    check(not a.go, def.name .. " settles again")
  end
  quests.event("look", "e", 1, def.place); quests.event("look", "-", 1, def.place); quests.event("look", "r", 1, def.place); quests.event("soak")
  check(st and st.state == "done", def.name .. ": the task can be finished")
end
check(not shy.isOut({ def = { hours = { 17, 30 } } }, 12) and shy.isOut({ def = { hours = { 17, 30 } } }, 3), "the mouse sleeps by day")
print(bad == 0 and "PASS shy animals" or bad .. " failed")
os.exit(bad == 0 and 0 or 1)
