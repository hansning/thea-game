-- Run from the game root with Lua 5.1. Exercise the actual streets and
-- daily clock, including the Fivesday detour through the market.
love = {graphics={}}
math.randomseed(7)
local map = require("src.map")
local villagers = require("src.villagers")
local seconds = require("data.farming").secondsPerHour
local shifts = {
  { "base.marguerite", 9, 17 },
  { "base.owen", 12, 18 },
  { "base.paloma", 11, 16 },
  { "base.ambrose", 7, 15 },
  { "base.farida", 9, 17 },
}
local fps = 30
for _, fivesday in ipairs({false, true}) do
  villagers.reset()
  villagers.marketDay = fivesday
  -- Only the shopkeepers are needed for this route test.
  local keepers = {}
  for i, shift in ipairs(shifts) do keepers[i] = assert(villagers.get(shift[1])) end
  villagers.list = keepers
  local opened, wandered = {}, {}
  for frame=0,16*seconds*fps do
    local hour = 6 + frame/(seconds*fps)
    villagers.update(1/fps,hour)
    for i, v in ipairs(keepers) do
      local id, start, finish = shifts[i][1], shifts[i][2], shifts[i][3]
      local open = villagers.atWork(v)
      if v.present and v.arrived and not v.moving then
        assert(not map.isSolid(v.x, v.y), id.." stopped inside an obstacle")
      end
      if hour >= start and hour < finish then
        if open then opened[i] = true end
        assert(not opened[i] or open, id.." left the counter during work")
        assert(hour < start+1 or open, id.." did not reach work within an hour")
      else
        assert(not open, id.." open outside working hours")
        if v.roamX and v.spot=="square" then wandered[i] = true end
      end
      if fivesday and hour == start-0.5 and v.def.marketDay then
        assert(v.spot=="market",id.." missed Fivesday market")
      end
    end
  end
  for i,v in ipairs(keepers) do
    assert(opened[i] and not v.present, v.id.." failed to finish the day")
    if v.def.roam then assert(wandered[i], v.id.." never roamed off duty") end
  end
  print(fivesday and "Fivesday passed" or "Weekday passed")
end
