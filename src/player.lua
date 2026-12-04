-- src/player.lua: Thea. For now she is a coloured square.

local map = require("src.map")

local player = {
  x = 120, y = 180,   -- centre position in game pixels
  size = 10,
  speed = 60,         -- pixels per second
}

-- Can a square of this size stand at (x, y) without touching a fence?
local function fits(x, y, half)
  return not (map.isSolid(x - half, y - half) or map.isSolid(x + half - 1, y - half)
    or map.isSolid(x - half, y + half - 1) or map.isSolid(x + half - 1, y + half - 1))
end

function player.update(dt, dx, dy)
  local half = player.size / 2
  -- Move sideways and up/down separately, so Thea slides along fences
  local nx = player.x + dx * player.speed * dt
  if fits(nx, player.y, half) and nx > half and nx < map.width - half then player.x = nx end
  local ny = player.y + dy * player.speed * dt
  if fits(player.x, ny, half) and ny > half and ny < map.height - half then player.y = ny end
end

function player.distanceTo(x, y)
  return math.sqrt((player.x - x) ^ 2 + (player.y - y) ^ 2)
end

function player.draw()
  local half = player.size / 2
  love.graphics.setColor(0.85, 0.30, 0.45)   -- Thea's colour: raspberry
  love.graphics.rectangle("fill", player.x - half, player.y - half, player.size, player.size)
  love.graphics.setColor(1, 0.85, 0.70)      -- a little face so you can find her
  love.graphics.rectangle("fill", player.x - 3, player.y - 3, 6, 4)
end

return player
