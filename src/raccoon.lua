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
local sprites = require("src.sprites")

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
  raccoon.facingRight = dx > 0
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
  raccoon.alertTime = 0.6   -- how long to show the "!" above its head
end

function raccoon.draw()
  if raccoon.state == "away" then return end
  local x, y = math.floor(raccoon.x + 0.5), math.floor(raccoon.y + 0.5)

  -- Which frame? Eating has its own frame; walking flips between two.
  local frame
  if raccoon.state == "eating" then
    frame = (raccoon.timer % 0.6 < 0.3) and 3 or 1   -- nibble, look up, nibble
  else
    local speed = raccoon.state == "fleeing" and 0.08 or 0.2
    frame = (love.timer.getTime() % (speed * 2) < speed) and 1 or 2
  end

  love.graphics.setColor(palette.get("ink", 0.3))
  love.graphics.ellipse("fill", x, y + 7, 8, 2)
  -- The sprite faces left. To face right, draw it mirrored (scale x by -1).
  local sx = raccoon.facingRight and -1 or 1
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(sprites.raccoonImage, sprites.raccoon[frame], x, y - 4, 0, sx, 1, 12, 12)

  if raccoon.state == "eating" then
    -- a small bar showing how close it is to finishing the crop
    local w = math.floor(20 * (raccoon.timer / def.eatTime))
    love.graphics.setColor(palette.get("ink"))
    love.graphics.rectangle("fill", x - 11, y - 21, 22, 5)
    love.graphics.setColor(palette.get("barn_red"))
    love.graphics.rectangle("fill", x - 10, y - 20, w, 3)
  elseif raccoon.state == "fleeing" then
    raccoon.alertTime = raccoon.alertTime - love.timer.getDelta()
    if raccoon.alertTime > 0 then
      -- a startled "!" above its head
      love.graphics.setColor(palette.get("ink"))
      love.graphics.rectangle("fill", x - 2, y - 26, 5, 12)
      love.graphics.setColor(palette.get("cream"))
      love.graphics.rectangle("fill", x - 1, y - 25, 3, 6)
      love.graphics.rectangle("fill", x - 1, y - 18, 3, 3)
    end
  end
end

return raccoon
