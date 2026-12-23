-- src/town_doors.lua: is a town door locked right now, and why (Hans,
-- 2026-12-22). Shops, the café, the inn and other public places keep
-- opening hours; homes open only to friends, but a couple never lock.
-- Testing mode (data/testing.lua on) leaves every door open.
-- Leaving is never blocked: only the way in locks.
local map = require("src.map")
local data = require("data.doors")
local testing = require("data.testing")

local doors = {}

-- Hours as words: 9 -> "9 AM", 17 -> "5 PM", 24 -> "midnight"
local function clock(h)
  if h == 0 or h == 24 then return "midnight" end
  if h == 12 then return "noon" end
  return (h > 12 and h - 12 or h) .. (h >= 12 and " PM" or " AM")
end

-- Why the door into this room is locked now (a line for Thea to say), or
-- nil if it's open. region = the room's region name.
function doors.lockedWhy(region)
  if testing.on then return nil end
  local r = map.regions[region]
  if not r or not r.outside or r.outside == "farm" then return nil end      -- (the farm's own doors)
  local hours = data.hours[region]
  if hours then
    local hour = require("src.day").hour
    if hour >= hours[1] and hour < hours[2] then return nil end
    local name = r.building and r.building.def and r.building.def.name or "It"
    return name .. " is closed. Open " .. clock(hours[1]) .. " to " .. clock(hours[2]) .. ", the sign says"
  end
  if region:sub(1, 5) ~= "home_" then return nil end           -- public, always open
  if data.neverLocked[region] then return nil end
  local villagers = require("src.villagers")
  local who = data.homes[region] and villagers.get(data.homes[region])
  if who and villagers.level(who) >= data.friendlyLevel then return nil end
  if who then
    return who.def.name .. "'s house. Locked. Maybe once we know each other better"
  end
  return "Locked. Someone lives here I haven't met yet"
end

-- Is the door at this tile (an outside "D") locked? (map.lua uses this so a
-- locked door blocks walking, like the wall round it)
function doors.lockedAt(col, row)
  if testing.on then return false end
  local d, goingIn = map.doorAt(col, row)
  return d ~= nil and goingIn and not d.boat and doors.lockedWhy(d.region) ~= nil
end
map.doorLocked = doors.lockedAt

return doors
