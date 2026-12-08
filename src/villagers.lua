-- src/villagers.lua: the people of the village (data/villagers.lua).
-- Each one follows a daily routine: in from the road in the morning, to the
-- square, to work outside their building, back to the square, and home
-- along the road in the evening. Thea can talk to them (A), and the first
-- chat each day makes them a little more of a friend.

local data = require("data.villagers")
local map = require("src.map")

local villagers = { list = {} }
local T = map.TILE

-- The way in and out of the village (the road on the left)
-- (found once: searching the whole map every frame was slow on the handheld)
local exitX, exitY
local function exitPoint()
  if not exitX then
    local z = map.find("Z")[1]
    exitX, exitY = (z.col - 0.5) * T, (z.row - 0.5) * T
  end
  return exitX, exitY
end

-- A fixed order (saves use IDs, never positions)
local ORDER = {}
for id in pairs(data.people) do table.insert(ORDER, id) end
table.sort(ORDER)

function villagers.reset()
  villagers.list = {}
  local ex, ey = exitPoint()
  for _, id in ipairs(ORDER) do
    table.insert(villagers.list, {
      id = id, def = data.people[id],
      friendship = 0,        -- points: a chat a day adds one
      talkedDay = 0,         -- the day of the last chat
      chats = 0,             -- how many chats so far (to take turns with lines)
      present = false,       -- in the village right now
      x = ex, y = ey,
      spot = nil,            -- where they're heading ("work", "square" or "home")
    })
  end
end
villagers.reset()

function villagers.get(id)
  for _, v in ipairs(villagers.list) do if v.id == id then return v end end
end

-- Where a villager wants to be at this hour: "work", "square" or "home"
function villagers.spotAt(def, hour)
  for _, part in ipairs(def.day) do
    if hour >= part[1] and hour < part[2] then return part[3] end
  end
  return "home"
end

-- 1 = just met, 2 = friendly, 3 = friends
function villagers.level(v)
  if v.friendship >= data.friends then return 3 end
  if v.friendship >= data.friendly then return 2 end
  return 1
end
local LEVEL_NAMES = { "just met", "friendly", "friends" }
function villagers.levelName(v) return LEVEL_NAMES[villagers.level(v)] end

-- A spot from data/villagers.lua in world pixels (its row counts from the
-- village's top row)
local function spotXY(s)
  return s[1] * T, (s[2] + map.regions.village.first - 1) * T
end

-- Is this villager at work outside their building right now?
function villagers.atWork(v)
  local x, y = spotXY(v.def.spots.work)
  return v.present and v.spot == "work" and math.abs(v.x - x) < 4 and math.abs(v.y - y) < 4
end

-- The villager who looks after building number n, or nil
function villagers.keeperOf(n)
  for _, v in ipairs(villagers.list) do if v.def.building == n then return v end end
end

local function walk(v, tx, ty, dt)
  local dx, dy = tx - v.x, ty - v.y
  local d = math.sqrt(dx * dx + dy * dy)
  local step = data.speed * dt
  v.moving = d > 1
  if d <= step then v.x, v.y = tx, ty; return true end
  v.x, v.y = v.x + dx / d * step, v.y + dy / d * step
  v.facingRight = dx > 0
  return false
end

-- hour = the time of day. Everyone keeps to their routine even while Thea
-- is away on the farm.
function villagers.update(dt, hour)
  local ex, ey = exitPoint()
  for _, v in ipairs(villagers.list) do
    v.spot = villagers.spotAt(v.def, hour)
    if v.spot == "home" then
      if v.present and walk(v, ex, ey, dt) then v.present = false end
    else
      if not v.present then v.present, v.x, v.y = true, ex, ey end   -- in from the road
      local x, y = spotXY(v.def.spots[v.spot])
      walk(v, x, y, dt)
    end
  end
end

-- After sleeping: everyone starts the day at home
function villagers.newDay()
  local ex, ey = exitPoint()
  for _, v in ipairs(villagers.list) do v.present, v.x, v.y = false, ex, ey end
end

-- The villager Thea is facing, close enough to talk to, or nil
function villagers.inReach(player)
  local fx, fy = player.facingVector()
  local best, bestD
  for _, v in ipairs(villagers.list) do
    if v.present then
      local dx, dy = v.x - player.x, v.y - player.y
      local d = math.sqrt(dx * dx + dy * dy)
      local ahead = dx * fx + dy * fy
      if d <= 34 and ahead > 2 and (not best or d < bestD) then best, bestD = v, d end
    end
  end
  return best
end

-- Talk: returns what they say. The first chat of the day adds a friendship
-- point (today = the day number). Returns the line, and true if a new
-- friendship level was reached.
function villagers.talk(v, today)
  local before = villagers.level(v)
  if v.talkedDay ~= today then
    v.talkedDay = today
    v.friendship = v.friendship + 1
  end
  local lines = v.def.lines[villagers.level(v)]
  local line = lines[v.chats % #lines + 1]
  v.chats = v.chats + 1
  return line, villagers.level(v) > before
end

-- Saved by villager ID: { ["base.owen"] = { friendship = 4, talkedDay = 12, chats = 6 } }
function villagers.saveData()
  local out = {}
  for _, v in ipairs(villagers.list) do
    out[v.id] = { friendship = v.friendship, talkedDay = v.talkedDay, chats = v.chats }
  end
  return out
end

-- data = what saveData gave, or nil for older saves (nobody met yet)
function villagers.loadData(data)
  villagers.reset()
  for _, v in ipairs(villagers.list) do
    local saved = data and (data[v.id] or (v.def.was and data[v.def.was]))
    if saved then
      v.friendship = saved.friendship or 0
      v.talkedDay = saved.talkedDay or 0
      v.chats = saved.chats or 0
    end
  end
end

return villagers
