-- src/raccoon.lua: one raccoon that raids the crop plot.
--
-- It is always in one of four moods ("states"):
--   away      - off the map, waiting for a reason to visit
--   sneaking  - walking toward the crop
--   eating    - at the crop; if it stays long enough, the crop is gone
--   fleeing   - startled by Thea, running off the map
-- Gentle by design: the raccoon never gets hurt, it just runs home.

local animals = require("data.animals")
local farm = require("src.farm")
local palette = require("data.palette")

local def = animals["base.raccoon"]

local raccoon = {
  id = "base.raccoon",
  state = "away",
  x = 0, y = 0,
  timer = def.firstVisitDelay,  -- counts down while away, or up while eating
  targetPlot = 1,
}

-- Where the raccoon enters and leaves: the gap in the right-hand fence.
local DOOR_X, DOOR_Y = 375, 180

local function moveToward(tx, ty, speed, dt)
  local dx, dy = tx - raccoon.x, ty - raccoon.y
  local dist = math.sqrt(dx * dx + dy * dy)
  local step = speed * dt
  if dist <= step then
    raccoon.x, raccoon.y = tx, ty
    return true                -- arrived
  end
  raccoon.x = raccoon.x + dx / dist * step
  raccoon.y = raccoon.y + dy / dist * step
  return false
end

local function goAway(delay)
  raccoon.state = "away"
  raccoon.timer = delay
end

function raccoon.update(dt)
  local plot = farm.plots[raccoon.targetPlot]

  if raccoon.state == "away" then
    -- Only counts down while something tasty is growing
    if plot.crop then
      raccoon.timer = raccoon.timer - dt
      if raccoon.timer <= 0 then
        raccoon.state = "sneaking"
        raccoon.x, raccoon.y = DOOR_X, DOOR_Y
      end
    end

  elseif raccoon.state == "sneaking" then
    if not plot.crop then
      -- Crop was harvested before it got there: wander off calmly
      raccoon.state = "leaving"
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
        farm.apply({ type = "eaten", plot = raccoon.targetPlot, by = raccoon.id })
        raccoon.justAte = true   -- main.lua shows a message, then clears this
        raccoon.state = "leaving"
      end
    end

  elseif raccoon.state == "leaving" or raccoon.state == "fleeing" then
    local speed = raccoon.state == "fleeing" and def.runSpeed or def.walkSpeed
    if moveToward(DOOR_X, DOOR_Y, speed, dt) then
      goAway(def.returnDelay)
    end
  end
end

-- Is the raccoon on the map, close enough for Thea to shoo it?
function raccoon.canBeShooed(player)
  local onMap = raccoon.state == "sneaking" or raccoon.state == "eating"
  return onMap and player.distanceTo(raccoon.x, raccoon.y) <= def.startleDistance
end

function raccoon.startle()
  raccoon.state = "fleeing"
  raccoon.timer = 0.6   -- how long to show the "!" above its head
end

function raccoon.draw()
  if raccoon.state == "away" then return end
  -- Round to whole pixels so it stays crisp
  local left = math.floor(raccoon.x - def.width / 2 + 0.5)
  local top = math.floor(raccoon.y - def.height / 2 + 0.5)
  love.graphics.setColor(palette.get(def.colour))
  love.graphics.rectangle("fill", left, top, def.width, def.height)
  -- dark mask across the eyes, the raccoon's trademark
  love.graphics.setColor(palette.get("fur_dark"))
  love.graphics.rectangle("fill", left + 2, top + 4, def.width - 4, 4)
  -- striped tail
  love.graphics.rectangle("fill", left + def.width, top + 6, 3, 4)
  love.graphics.setColor(palette.get(def.colour))
  love.graphics.rectangle("fill", left + def.width + 3, top + 6, 3, 4)

  if raccoon.state == "eating" then
    -- a small bar showing how close it is to finishing the crop
    local w = math.floor(def.width * (raccoon.timer / def.eatTime))
    love.graphics.setColor(palette.get("barn_red"))
    love.graphics.rectangle("fill", left, top - 6, w, 3)
  elseif raccoon.state == "fleeing" then
    raccoon.timer = raccoon.timer - love.timer.getDelta()
    if raccoon.timer > 0 then
      love.graphics.setColor(palette.get("cream"))
      love.graphics.rectangle("fill", left + def.width / 2 - 1, top - 14, 3, 8)  -- "!"
      love.graphics.rectangle("fill", left + def.width / 2 - 1, top - 4, 3, 2)
    end
  end
end

return raccoon
