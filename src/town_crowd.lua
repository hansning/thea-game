-- src/town_crowd.lua: people in for the weekend, so Bramblewick is busiest on
-- Fivesday (data/town_crowd.lua has the numbers, spots and lines).
--
-- They only exist while Thea is in the village: when she walks in, whoever
-- would be there by now is put at a spot straight away. So they cost
-- nothing on the farm and don't need saving. Who comes, and when, is worked
-- out from the day number.

local data = require("data.town_crowd")
local comeFrom = require("data.farmers_market").comeFrom
local map = require("src.map")
local day = require("src.day")
local villagers = require("src.villagers")

local crowd = { list = {} }     -- the visitors in the village now
local T = map.TILE
local plan, plannedDay = {}, nil   -- today's visitors, and when each comes and goes
local wasHere = false

-- A village tile (column, row from the village's top row) in world pixels
local function xy(spot) return (spot[1] - 0.5) * T, (map.regions.village.first - 1 + spot[2] - 0.5) * T end

-- Who comes on day n: fewer in winter and in the rain, nobody on weekdays
function crowd.plan(n, market, rainy)
  local out = {}
  if not day.isWeekend(n) then return out end
  local count = market and data.count or data.winter
  if rainy then count = math.floor(count * data.rain + 0.5) end
  local lines = market and { data.atMarket, data.inTown } or { data.inWinter }
  for i = 1, count do
    -- spread evenly over the hours, in a different order for coming and going
    local a, b = (i - 1) / count, ((i * 3 + n) % count) / count
    local look = data.looks[(i + n) % #data.looks + 1]
    out[i] = {
      id = "visitor" .. i, chats = i + n, talking = 0,
      arrives = data.arrive[1] + a * (data.arrive[2] - data.arrive[1]),
      leaves = data.leave[1] + b * (data.leave[2] - data.leave[1]),
      home = comeFrom[i % #comeFrom + 1],
      def = { name = "Visitor", townsfolk = true, painted = look.painted, sheet = look.sheet, wash = look.wash,
              look = { shirt = look.wash, trousers = "bark", skin = "skin", hair = "bark" },
              lines = lines[i % #lines + 1] },
    }
  end
  return out
end

-- A spot nobody else is at or heading for (or nil). The green's spots are
-- used all of a market day: people linger after the tables pack up.
local function freeSpot(market)
  local free = {}
  for _, list in ipairs(market and { data.market, data.shops } or { data.shops }) do
    for _, s in ipairs(list) do
      local taken = false
      for _, p in ipairs(crowd.list) do if p.goal == s then taken = true end end
      if not taken then free[#free + 1] = s end
    end
  end
  return #free > 0 and free[math.random(#free)] or nil
end

local function stay() return data.stay[1] + math.random() * (data.stay[2] - data.stay[1]) end

-- Each frame, after villagers.update. here = Thea is in the village;
-- market = the market is on today; dt is real seconds, like the villagers.
function crowd.update(dt, hour, here, market, rainy)
  if plannedDay ~= day.number or not here then
    crowd.list = {}
    if not here then wasHere = false; return end
    if plannedDay ~= day.number then plan, plannedDay, wasHere = crowd.plan(day.number, market, rainy), day.number, false end
  end
  if #plan == 0 then return end
  for _, p in ipairs(plan) do
    local inTown = false
    for _, q in ipairs(crowd.list) do if q == p then inTown = true end end
    if not inTown and hour >= p.arrives and hour < p.leaves then
      p.wait, p.talking, p.present, p.goal = stay(), 0, true, nil
      p.goal = freeSpot(market) or p.home
      -- already here when Thea walks in, or just arriving
      p.x, p.y = xy(wasHere and p.home or p.goal)
      crowd.list[#crowd.list + 1] = p
    end
  end
  wasHere = true
  for i = #crowd.list, 1, -1 do
    local p = crowd.list[i]
    p.talking = math.max(0, p.talking - dt)
    if p.talking > 0 then
      p.moving = false                    -- stops to chat
    else
      if hour >= p.leaves then p.goal = p.home end
      local x, y = xy(p.goal)
      if villagers.walkTo(p, x, y, dt) then
        p.moving = false
        if hour >= p.leaves then
          table.remove(crowd.list, i)
        else
          p.wait = p.wait - dt
          if p.wait <= 0 then p.goal, p.wait = freeSpot(market) or p.goal, stay() end
        end
      end
    end
  end
end

return crowd
