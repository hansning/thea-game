-- src/raccoon.lua: one raccoon that raids the crop plot.
--
-- It is always in one of these moods ("states"):
--   away      - off the map, waiting for night (it visits at most once a day)
--   sneaking  - walking toward the crop
--   eating    - at the crop; if it stays long enough, the crop is gone
--   startled  - Thea shooed it or swept at it: it jumps (or sees stars) for a moment
--   fleeing   - running off the map, fast
--   leaving   - strolling off the map after a snack (or when the crop is gone)
-- Gentle by design: the raccoon never gets hurt, it just runs home.

local animals = require("data.animals")
local farm = require("src.farm")
local map = require("src.map")
local palette = require("data.palette")
local sprites = require("src.sprites")
local deterrents = require("src.deterrents")
local deterrentDefs = require("data.deterrents")
local critters = require("src.critters")
local repairs = require("src.repairs")

local def = animals["base.raccoon"]

local raccoon = {
  id = "base.raccoon",
  state = "away",
  x = 0, y = 0,
  timer = 0,                    -- counts up while eating, down while startled
  visitedTonight = false,       -- it only comes once a night
  visitHour = 20.5,             -- when it sets out tonight (set by newDay)
  targetPlot = nil,            -- which plot it's after (chosen when it sets out)
  scare = "shoo",               -- how it was startled: "shoo", "swing" or "scarecrow" (any deterrent)
  night = 1,                    -- which day's night it is (for the deterrents)
  scaredBy = nil,               -- the deterrent guarding tonight's target, if one works
  passedBy = nil,               -- a deterrent it walked past because it's used to it
  lastNight = nil,              -- what happened while Thea slept: "ate", "scared" or nil
  inCrate = false,              -- Thea caught it in a crate (src/catching.lua)
  awayUntil = nil,              -- let go at the gate: it stays away until this day
}

-- Where the raccoon enters and leaves: the gap in the right-hand fence.
local DOOR_X, DOOR_Y = map.doorX, map.doorY

local function moveToward(tx, ty, speed, dt)
  local dx, dy = tx - raccoon.x, ty - raccoon.y
  local dist = math.sqrt(dx * dx + dy * dy)
  local step = speed * dt
  if dist <= step then
    raccoon.x, raccoon.y = tx, ty
    return true                -- arrived
  end
  raccoon.facingRight = dx > 0
  raccoon.x = raccoon.x + dx / dist * step
  raccoon.y = raccoon.y + dy / dist * step
  return false
end

local function goAway()
  raccoon.state = "away"
end

-- Pick a crop to go after: the one closest to the gate in the fence that no
-- working deterrent guards. If every crop is guarded, it still heads for the
-- closest one, and gets a fright when it comes near (scaredBy is set).
-- A tame fox on patrol (critters.nightGuard) guards every crop tonight.
local function chooseTarget()
  local best, bestDist, guarded, guardedDist, guardedBy
  local fox = critters.nightGuard(raccoon.night)
  for _, plot in ipairs(farm.cropPlots()) do
    local d = (plot.x - DOOR_X) ^ 2 + (plot.y - DOOR_Y) ^ 2
    local guard, stale
    if fox then
      guard = { id = fox.id, col = plot.col, row = plot.row, animal = true }
    else
      guard, stale = deterrents.guard(plot.col, plot.row, raccoon.night, raccoon.id)
    end
    if guard then
      if not guarded or d < guardedDist then guarded, guardedDist, guardedBy = plot, d, guard end
    elseif not best or d < bestDist then
      best, bestDist = plot, d
      raccoon.passedBy = stale
    end
  end
  if best then
    raccoon.scaredBy = nil
    return best
  end
  raccoon.scaredBy = guardedBy
  return guarded
end

-- A new day: pick tonight's visiting time. It comes from the day number,
-- not a random roll, so both handhelds in a two-player game agree.
-- sunset = tonight's sunset hour; weatherId = today's weather
-- nightPassed = true when a real night went by (Thea slept), not when a game loads
function raccoon.newDay(dayNumber, sunset, weatherId, nightPassed)
  -- last night: it gets more used to the kind of deterrent it met (a
  -- scarecrow that scared it, or one it walked past), and forgets the others
  local met = raccoon.scaredBy or raccoon.passedBy
  if met and not met.animal then met = deterrentDefs[met.id] and deterrentDefs[met.id].kind else met = nil end
  if nightPassed then deterrents.endNight(raccoon.id, met) end
  raccoon.state = "away"
  raccoon.night = dayNumber
  raccoon.scaredBy, raccoon.passedBy = nil, nil
  -- on snowy or frosty nights it stays curled up in its den
  raccoon.visitedTonight = def.staysHomeIn[weatherId or ""] == true
  -- some nights it's busy elsewhere (the first night it always comes)
  if (dayNumber - 1) % (def.comesEvery or 1) ~= 0 then raccoon.visitedTonight = true end
  -- in Thea's crate, or let go at the gate a few nights ago: it doesn't come
  if raccoon.inCrate or (raccoon.awayUntil and dayNumber < raccoon.awayUntil) then
    raccoon.visitedTonight = true
  end
  -- it can't always find a way in once the fence is mended
  if repairs.fenceHolds(dayNumber) then raccoon.visitedTonight = true end
  local a, b = def.visitAfterSunset[1], def.visitAfterSunset[2]
  local hour = (sunset or 20) + a + ((dayNumber * 37) % 10) / 10 * (b - a)
  raccoon.visitHour = math.min(hour, def.latestVisit)
end

-- Thea went to bed before the raccoon came: it sneaks one crop in the night,
-- unless a deterrent scares it off. Returns true if it ate something.
-- lastNight says what happened ("ate", "scared" or nil) for the morning message.
function raccoon.raidWhileAsleep()
  local wasHere = raccoon.isActive()   -- on its way, or already nibbling
  raccoon.state = "away"
  raccoon.lastNight = nil
  if raccoon.visitedTonight and not wasHere then return false end
  raccoon.visitedTonight = true
  local plot = chooseTarget()
  if not plot then return false end
  if raccoon.scaredBy then
    raccoon.lastNight = "scared"
    return false
  end
  raccoon.lastNight = "ate"
  return farm.apply({ type = "eaten", plot = plot.id, by = raccoon.id })
end

-- hour = the time of day from src/day.lua (21.5 = 9:30 PM)
function raccoon.update(dt, hour)
  local plot = raccoon.targetPlot

  if raccoon.state == "away" then
    -- Sets out once a night, at its time, and only if something tasty is growing
    if not raccoon.visitedTonight and hour >= raccoon.visitHour and #farm.cropPlots() > 0 then
      raccoon.visitedTonight = true
      raccoon.targetPlot = chooseTarget()
      raccoon.state = "sneaking"
      raccoon.x, raccoon.y = DOOR_X, DOOR_Y
    end

  elseif raccoon.state == "sneaking" then
    if not plot.crop then
      -- That crop was picked before it got there: try another, or give up
      raccoon.targetPlot = chooseTarget()
      if not raccoon.targetPlot then raccoon.state = "leaving" end
    elseif raccoon.scaredBy and (plot.x - raccoon.x) ^ 2 + (plot.y - raccoon.y) ^ 2 < def.spookDistance ^ 2 then
      -- close to a guarded crop: the scarecrow gives it a fright and it bolts
      local d = raccoon.scaredBy
      raccoon.startle("scarecrow", (d.col - 0.5) * map.TILE)
      raccoon.justScared = true   -- main.lua shows a message, then clears this
    elseif moveToward(plot.x, plot.y, def.walkSpeed, dt) then
      raccoon.state = "eating"
      raccoon.timer = 0
    end

  elseif raccoon.state == "eating" then
    if not plot.crop then
      raccoon.state = "leaving"
    else
      raccoon.timer = raccoon.timer + dt
      if raccoon.timer >= def.eatTime then
        farm.apply({ type = "eaten", plot = plot.id, by = raccoon.id })
        raccoon.justAte = true   -- main.lua shows a message, then clears this
        raccoon.state = "leaving"
      end
    end

  elseif raccoon.state == "startled" then
    -- frozen for a moment (jumping, or seeing stars), then it bolts
    raccoon.timer = raccoon.timer - dt
    if raccoon.timer <= 0 then raccoon.state = "fleeing" end

  elseif raccoon.state == "leaving" or raccoon.state == "fleeing" then
    local speed = raccoon.state == "fleeing" and def.runSpeed or def.walkSpeed
    if moveToward(DOOR_X, DOOR_Y, speed, dt) then
      goAway()   -- home until tomorrow night
    end
  end
end

-- Can it go in a crate? Only while it's busy nibbling (it doesn't notice Thea)
function raccoon.canCrate()
  return raccoon.state == "eating"
end

function raccoon.crate()
  raccoon.state, raccoon.inCrate = "away", true
  raccoon.visitedTonight = true
end

-- Is the raccoon on the map and up to mischief?
function raccoon.isActive()
  return raccoon.state == "sneaking" or raccoon.state == "eating"
end

-- Is it close enough for Thea to shoo or sweep at? (Distance from her feet.)
function raccoon.inReach(player)
  return raccoon.isActive() and player.distanceTo(raccoon.x, raccoon.y) <= def.reach
end

-- Kept for the rules check in tests/sim.lua
function raccoon.canBeShooed(player)
  return raccoon.inReach(player)
end

-- kind is "shoo" (A: a warning) or "swing" (B: a swing with what she holds, or a wave).
-- fromX is where Thea is, so the raccoon jumps away from her.
function raccoon.startle(kind, fromX)
  raccoon.scare = kind or "shoo"
  raccoon.state = "startled"
  raccoon.timer = raccoon.scare == "shoo" and 0.35 or 0.7   -- how long it freezes
  raccoon.startledFor = raccoon.timer
  if fromX then raccoon.facingRight = fromX < raccoon.x end
end

function raccoon.draw()
  if raccoon.state == "away" then return end
  local x, y = math.floor(raccoon.x + 0.5), math.floor(raccoon.y + 0.5)

  -- Which frame? Eating has its own frame; walking flips between two.
  local frame, hop = 1, 0
  if raccoon.state == "eating" then
    frame = (raccoon.timer % 0.6 < 0.3) and 3 or 1   -- nibble, look up, nibble
  elseif raccoon.state == "startled" then
    -- a little jump: up and back down over the startled time
    local t = 1 - raccoon.timer / raccoon.startledFor
    if raccoon.scare ~= "swing" then hop = math.floor(math.sin(t * math.pi) * 8) end
  else
    local speed = raccoon.state == "fleeing" and 0.08 or 0.2
    frame = (love.timer.getTime() % (speed * 2) < speed) and 1 or 2
  end

  love.graphics.setColor(palette.get("ink", 0.3))
  love.graphics.ellipse("fill", x, y + 7, 8, 2)
  -- The sprite faces left. To face right, draw it mirrored (scale x by -1).
  local sx = raccoon.facingRight and -1 or 1
  love.graphics.setColor(1, 1, 1)
  -- Gemini's painted raccoon (data/painted.lua): on all fours while it walks,
  -- sitting up when startled, and nibble / look up about once a second
  local pose = (raccoon.state == "startled" and "sit") or (raccoon.state == "eating" and "eat") or "prowl"
  if not sprites.drawPainted("base.raccoon_painted", pose, love.timer.getTime(), x, y + 8 - hop, sx > 0) then
    love.graphics.draw(sprites.raccoonImage, sprites.raccoon[frame], x, y - 4 - hop, 0, sx, 1, 12, 12)
  end

  if raccoon.state == "eating" then
    -- a small bar showing how close it is to finishing the crop
    local w = math.floor(20 * (raccoon.timer / def.eatTime))
    love.graphics.setColor(palette.get("ink"))
    love.graphics.rectangle("fill", x - 11, y - 21, 22, 5)
    love.graphics.setColor(palette.get("barn_red"))
    love.graphics.rectangle("fill", x - 10, y - 20, w, 3)
  elseif raccoon.state == "startled" and raccoon.scare ~= "swing" then
    -- a startled "!" above its head
    love.graphics.setColor(palette.get("ink"))
    love.graphics.rectangle("fill", x - 2, y - 28 - hop, 5, 12)
    love.graphics.setColor(palette.get("cream"))
    love.graphics.rectangle("fill", x - 1, y - 27 - hop, 3, 6)
    love.graphics.rectangle("fill", x - 1, y - 20 - hop, 3, 3)
  elseif raccoon.state == "startled" then
    -- startled by a swing: a ring of little stars spins over its head
    local t = love.timer.getTime() * 6
    for i = 0, 2 do
      local a = t + i * 2.1
      local sx2 = math.floor(x + math.cos(a) * 8)
      local sy2 = math.floor(y - 16 + math.sin(a) * 3)
      love.graphics.setColor(palette.get("ink"))
      love.graphics.rectangle("fill", sx2 - 2, sy2 - 1, 5, 3)
      love.graphics.rectangle("fill", sx2 - 1, sy2 - 2, 3, 5)
      love.graphics.setColor(palette.get("wheat_light"))
      love.graphics.rectangle("fill", sx2 - 1, sy2, 3, 1)
      love.graphics.rectangle("fill", sx2, sy2 - 1, 1, 3)
    end
  end
end

return raccoon
