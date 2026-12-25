-- src/villagers.lua: the people of the village (data/villagers.lua).
-- Each one follows a daily routine: in from the road (or out of their own
-- front door) in the morning, to the square, to work outside their
-- building, back to the square, and home in the evening. They find their
-- way along the streets (see "Finding the way" below). Thea can talk to
-- them (A), and the first chat each day makes them a little more of a
-- friend. Townsfolk (data/villagers.lua "townsfolk") just say hello: no
-- friendship, and they're not in the journal.

local data = require("data.villagers")
local marketData = require("data.farmers_market")
local map = require("src.map")
local day = require("src.day")

local villagers = {
  list = {},
  marketDay = false,   -- main.lua sets this on Fivesdays: some people follow "marketDay" instead of "day"
}
local T = map.TILE

-- ------------------------------------------------------------ finding the way
-- The village is big (96 x 64 tiles) with buildings, a pond and hills in the
-- way, so walking in a straight line won't do. For each place someone walks
-- to, we work out once how far every tile is from it, going around things
-- and preferring streets (a "flow field"). Then walking is easy: step to
-- whichever tile next door is closer. Worked out the first time someone
-- heads there, then kept.
local COST = { c = 1, Z = 1, s = 1, N = 1, ["="] = 1, b = 1.6, l = 2.2 }   -- streets are quickest
local fields = {}
local function vr() return map.regions.village end
local function index(col, row) local r = vr(); return (row - r.first) * r.cols + col end
-- What each village tile is like, looked up once, the first time it's asked
-- about (the flow fields ask about every tile many times): can someone stand
-- there, how high is it, and how costly is it to cross
local openA, heightA, costA = {}, {}, {}
local function learn(col, row, i)
  openA[i] = #map.shapeOf(col, row) == 0
  heightA[i] = map.heightAt(col, row)
  costA[i] = COST[map.letter(col, row)] or 3
  return openA[i]
end
-- can a villager stand on this tile?
local function open(col, row)
  local r = vr()
  if col < 1 or col > r.cols or row < r.first or row > r.last then return false end
  local i = index(col, row)
  if openA[i] == nil then return learn(col, row, i) end
  return openA[i]
end
local NEXT = { { 1, 0, 1 }, { -1, 0, 1 }, { 0, 1, 1 }, { 0, -1, 1 },
               { 1, 1, 1.41 }, { -1, 1, 1.41 }, { 1, -1, 1.41 }, { -1, -1, 1.41 } }
-- may a villager step from (c, r) by (dc, dr)? Not into anything, not more
-- than one level up or down, and diagonals only past open corners
local function canStep(c, r, dc, dr)
  local nc, nr = c + dc, r + dr
  if not open(nc, nr) or not open(c, r) then return false end
  if math.abs(heightA[index(c, r)] - heightA[index(nc, nr)]) > 1 then return false end
  if dc ~= 0 and dr ~= 0 and not (open(c + dc, r) and open(c, r + dr)) then return false end
  return true
end
-- Working out a whole flow field takes far too long for one frame on the
-- handheld, so it's done a bit at a time (a coroutine: a function that can
-- stop partway and carry on later). One field at a time; villagers.update
-- does a few milliseconds each frame, and whoever is waiting stands still.
-- (It used to do 600 tiles a frame, however long they took: about a tenth of
-- a second on the R36, for 15 frames in a row. Hans, 2026-12-25.)
local TIME = 0.003               -- seconds a frame
local seconds = love and love.timer and love.timer.getTime or os.clock
local job, jobKey                -- the field being worked out, and its place in fields
local stopAt = 0
-- All of one field: a list of distances by tile (a street tile straight ahead is 10)
local RING = 64                  -- more than the dearest single step (3 * 14.1, rounded)
local function buildField(gc, gr, slowly)
  local r = vr()
  local cols, first, last = r.cols, r.first, r.last
  local dist, done = {}, {}
  local goal = index(gc, gr)
  open(gc, gr)
  dist[goal] = 0
  -- Dijkstra's way: always grow from the closest tile found so far. The tiles
  -- waiting are kept in one list per distance (in a ring: no step is longer
  -- than RING), so the closest are simply the next list along.
  local waiting = {}
  for d = 0, RING - 1 do waiting[d] = {} end
  waiting[0][1] = goal
  local left, d, looked = 1, 0, 0
  while left > 0 do
    local list = waiting[d % RING]
    local n = #list
    while n > 0 do
      local i = list[n]
      list[n] = nil
      left = left - 1
      if not done[i] then
        done[i] = true
        looked = looked + 1
        if slowly and looked % 16 == 0 and seconds() > stopAt then coroutine.yield() end
        local c = (i - 1) % cols + 1
        local row = first + (i - c) / cols
        local high = heightA[i]
        for k = 1, 8 do
          local step = NEXT[k]
          local dc, dr = step[1], step[2]
          local nc, nr = c + dc, row + dr
          if nc >= 1 and nc <= cols and nr >= first and nr <= last then
            local j = i + dc + dr * cols
            if not done[j] then
              local isOpen = openA[j]
              if isOpen == nil then isOpen = learn(nc, nr, j) end
              -- (the same rules as canStep, which is the same both ways)
              if isOpen and heightA[j] - high <= 1 and high - heightA[j] <= 1
                  and (k <= 4 or open(nc, row) and open(c, nr)) then
                local far = d + math.floor(step[3] * costA[j] * 10 + 0.5)
                if not dist[j] or far < dist[j] then
                  dist[j] = far
                  local to = waiting[far % RING]
                  to[#to + 1] = j
                  left = left + 1
                end
              end
            end
          end
        end
      end
      n = #list
    end
    d = d + 1
  end
  return dist
end
-- The flow field toward tile (gc, gr), or nil while it isn't ready yet
-- (now = true: work it all out at once, for the tests)
local function fieldTo(gc, gr, now)
  local key = gr * 4096 + gc
  if not fields[key] then
    if now then
      fields[key] = buildField(gc, gr)
    elseif not job then
      jobKey = key
      job = coroutine.create(function() return buildField(gc, gr, true) end)
    end
  end
  return fields[key]
end
-- One more slice of the field being worked out
local function workOnField()
  if not job then return end
  stopAt = seconds() + TIME
  local ok, dist = coroutine.resume(job)
  assert(ok, dist)
  if dist then fields[jobKey] = dist; job = nil end
end
villagers.fieldTo = function(c, r) return fieldTo(c, r, true) end     -- (for tests/sim.lua)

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

-- Where a villager wants to be at this hour: "work", "square" or "home".
-- On market days, vendors (data/villagers.lua "marketDay") keep that routine instead.
function villagers.spotAt(def, hour)
  local routine = (villagers.marketDay and def.marketDay) or def.day
  for _, part in ipairs(routine) do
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

-- The villager who looks after building n (its number, or its id), or nil
function villagers.keeperOf(n)
  for _, v in ipairs(villagers.list) do if v.def.building == n then return v end end
end

-- Walk toward (tx, ty) along the streets: step to the tile next door
-- that's closest to the goal, and straight to it once in the last tile.
-- Returns true on arrival.
-- straight = nothing is in the way (a little wander: roamTarget)
local function walk(v, tx, ty, dt, straight)
  local c, r = map.tileOf(v.x, v.y)
  local gc, gr = map.tileOf(tx, ty)
  if not straight and (c ~= gc or r ~= gr) and map.regionOfRow(r) == "village" then
    local dist = fieldTo(gc, gr)
    if not dist then v.moving = false; return false end   -- being worked out
    local best, bc, br = dist[index(c, r)] or math.huge, nil, nil
    for _, n in ipairs(NEXT) do
      local d = dist[index(c + n[1], r + n[2])]
      if d and d < best and canStep(c, r, n[1], n[2]) then best, bc, br = d, c + n[1], r + n[2] end
    end
    if bc then tx, ty = (bc - 0.5) * T, (br - 0.5) * T end
  end
  local dx, dy = tx - v.x, ty - v.y
  local d = math.sqrt(dx * dx + dy * dy)
  local step = data.speed * dt
  v.moving = d > 1
  if d <= step then v.x, v.y = tx, ty; return true end
  v.x, v.y = v.x + dx / d * step, v.y + dy / d * step
  -- facing right on screen when walking toward the east corner
  v.facingRight = dx - dy > 0
  v.facingUp = dx + dy < 0        -- heading up the screen: we see their back
  return false
end
-- (market customers walk the same way: src/farmers_market.lua)
villagers.walkTo = walk

-- Where someone comes in from in the morning and goes at night: their own
-- front door if they live in the village, else the road out
local function homeXY(v)
  if v.def.spots.home then return spotXY(v.def.spots.home) end
  return exitPoint()
end

-- Can someone walk straight from one place to another?
local function clearWay(x1, y1, x2, y2)
  local steps = math.ceil(math.max(math.abs(x2 - x1), math.abs(y2 - y1)) / 6)
  local c, r = map.tileOf(x1, y1)
  for i = 1, steps do
    local nc, nr = map.tileOf(x1 + (x2 - x1) * i / steps, y1 + (y2 - y1) * i / steps)
    if (nc ~= c or nr ~= r) and not canStep(c, r, nc - c, nr - r) then return false end
    c, r = nc, nr
  end
  return true
end

-- Someone who likes to wander a little (def.roam = tiles) picks a new
-- open spot near their spot every few seconds, one they can walk straight to
-- (finding a way round things for each little wander kept the R36 busy all day)
local function roamTarget(v, x, y, dt)
  local roam = v.def.roam
  if not roam then return x, y end
  v.roamWait = (v.roamWait or 0) - dt
  if v.roamWait <= 0 or not v.roamX then
    v.roamWait = 3 + math.random() * 5
    for _ = 1, 6 do
      local rx, ry = x + (math.random() * 2 - 1) * roam * T, y + (math.random() * 2 - 1) * roam * T
      local c, r = map.tileOf(rx, ry)
      if open(c, r) and clearWay(v.x, v.y, rx, ry) then v.roamX, v.roamY = rx, ry; break end
    end
  end
  return v.roamX or x, v.roamY or y
end

-- A market seller steps in behind the counter from their spot behind the
-- stall, or back out when dt is negative. The stall is solid, so this short
-- step doesn't go through walk(). v.stepped = how far in, 0 to 1.
local function stepIn(v, dt)
  local by, was = marketData.stepIn, v.stepped or 0
  v.stepped = math.max(0, math.min(1, was + dt * 1.5))
  local d = v.stepped - was
  v.x, v.y = v.x + by[1] * T * d, v.y + by[2] * T * d
  v.moving = d ~= 0
  if d ~= 0 then v.facingUp = d < 0 else v.facingUp, v.facingRight = false, false end
end

-- Where their routine has them at this hour, without the walk there
local function settleOne(v, hour)
  v.spot = villagers.spotAt(v.def, hour)
  v.present = v.spot ~= "home"
  v.arrived, v.moving, v.stepped, v.roamX = v.present, false, 0, nil
  if v.present then v.x, v.y = spotXY(v.def.spots[v.spot]) else v.x, v.y = homeXY(v) end
end

-- hour = the time of day. Everyone keeps to their routine even while Thea
-- is away on the farm (away = nobody can see them: then they don't walk,
-- they're simply where they should be, which is no work at all).
local wasAway = false
function villagers.update(dt, hour, away)
  if away then
    for _, v in ipairs(villagers.list) do
      if not wasAway or v.spot ~= villagers.spotAt(v.def, hour) then settleOne(v, hour) end
      v.talking = 0
    end
    wasAway = true
    return
  end
  wasAway = false
  workOnField()
  for _, v in ipairs(villagers.list) do
    local before = v.spot
    v.spot = villagers.spotAt(v.def, hour)
    if v.spot ~= before then v.roamX, v.arrived = nil, false end
    v.talking = math.max(0, (v.talking or 0) - dt)
    local hx, hy = homeXY(v)
    if (v.stepped or 0) > 0 and v.spot ~= "stall" then
      stepIn(v, -dt)                        -- out from behind the counter first
    elseif v.spot == "stall" and v.arrived and v.talking <= 0 then
      stepIn(v, dt)
    elseif v.spot == "home" then
      if v.present and walk(v, hx, hy, dt) then v.present = false end
    elseif v.talking > 0 then
      v.moving = false                      -- stops to chat
    else
      if not v.present then v.present, v.x, v.y = true, hx, hy end   -- out of the door, or in from the road
      local x, y = spotXY(v.def.spots[v.spot])
      -- Shops check the keeper's actual position. Stay at the counter
      -- during a shift, just as vendors stay behind their market tables.
      local onDuty = v.spot == "stall" or (v.spot == "work" and v.def.building)
      local roaming = v.arrived and v.def.roam and not onDuty
      if roaming then x, y = roamTarget(v, x, y, dt) end
      if walk(v, x, y, dt, roaming) then v.arrived = true end
    end
  end
end

-- After a rest in the armchair (src/rest.lua): everyone is already where
-- their routine has them at this hour. Only call it while Thea is at home.
function villagers.settle(hour)
  for _, v in ipairs(villagers.list) do settleOne(v, hour) end
end

-- After sleeping: everyone starts the day at home
function villagers.newDay()
  for _, v in ipairs(villagers.list) do
    v.present, v.arrived, v.stepped = false, false, 0
    v.x, v.y = homeXY(v)
  end
end

-- The villager Thea is facing, close enough to talk to, or nil
-- (list = other people to look through: the weekend's visitors, src/town_crowd.lua)
function villagers.inReach(player, list)
  local fx, fy = player.facingVector()
  local best, bestD
  for _, v in ipairs(list or villagers.list) do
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
-- news = what they say about a seedling they bought (src/seedlings.lua), if
-- Thea asked after one: it takes the place of the usual line and adds a bit more.
function villagers.talk(v, today, news)
  local dialogue = v.def.lines
  -- Keep the first introduction for named neighbours.
  if day.farmDay(today) <= require("data.calendar").daysPerSeason
      and (v.def.townsfolk or v.chats > 0) then
    dialogue = v.def.firstSpring or dialogue
  end
  local later = v.def.later          -- (someone a task has changed)
  local task = later and require("src.quests").status[later.task]
  if task and task.state == "done" then dialogue = later.lines end
  v.talking = 4                      -- seconds they stop and chat (their talking picture)
  if v.def.townsfolk then
    if news then return news, false end
    -- townsfolk just say hello: a line each time, taking turns
    local line = dialogue[v.chats % #dialogue + 1]
    v.chats = v.chats + 1
    return line, false
  end
  local before = villagers.level(v)
  if v.talkedDay ~= today then
    v.talkedDay = today
    v.friendship = v.friendship + 1
  end
  if news then
    v.friendship = v.friendship + require("data.seedlings").friendship
    return news, villagers.level(v) > before
  end
  local lines = dialogue[villagers.level(v)]
  local line = lines[v.chats % #lines + 1]
  v.chats = v.chats + 1
  return line, villagers.level(v) > before
end

-- Saved by villager ID: { ["base.owen"] = { friendship = 4, talkedDay = 12, chats = 6 } }
function villagers.saveData()
  local out = {}
  for _, v in ipairs(villagers.list) do
    if not v.def.townsfolk then out[v.id] = { friendship = v.friendship, talkedDay = v.talkedDay, chats = v.chats } end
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
